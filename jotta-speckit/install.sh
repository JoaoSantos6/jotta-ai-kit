#!/usr/bin/env bash
# jotta-speckit — instalador multiplataforma (Linux, macOS, Windows via Git Bash/WSL).
#
#   Global:            curl -fsSL <raw-url>/install.sh | bash        (ou ./install.sh)
#   Por repositório:   ./install.sh --local
#   Ferramentas:       ./install.sh --tools=claude,cursor,codex
#   Simulação:         ./install.sh --dry-run
#
# Idempotente: re-rodar atualiza core/ sem tocar em user/ nem em customizações.
set -eu

REPO_URL="${JOTTA_SPECKIT_REPO:-https://github.com/JoaoSantos6/jotta-ai-kit.git}"
JHOME="${JOTTA_SPECKIT_HOME:-$HOME/.jotta-speckit}"
MODE="global"; TOOLS=""; DRY=0

for arg in "$@"; do
  case "$arg" in
    --local)    MODE="local";;
    --tools=*)  TOOLS="${arg#--tools=}";;
    --dry-run)  DRY=1;;
    -h|--help)  grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 0;;
    *) echo "argumento desconhecido: $arg"; exit 1;;
  esac
done

log() { printf '%s\n' "$*"; }
run() { if [ "$DRY" = 1 ]; then log "[dry-run] $*"; else "$@"; fi; }

# ---------- detecção de ambiente ----------
UNAME=$(uname -s 2>/dev/null || echo unknown)
case "$UNAME" in
  Linux*|Darwin*) : ;;                       # bash nativo (inclui WSL)
  MINGW*|MSYS*|CYGWIN*)
    log "ambiente Windows detectado via Git Bash — ok";;
  *)
    cat <<'EOF'
❌ Ambiente incompatível.

No Windows, o jotta-speckit v1 funciona exclusivamente via Git Bash ou WSL:
  • Git Bash: instale o Git for Windows (https://git-scm.com/download/win)
    e rode este script no terminal "Git Bash";
  • WSL: `wsl --install` no PowerShell (admin), depois rode dentro do Linux.
EOF
    exit 1;;
esac

command -v git >/dev/null 2>&1 || { log "❌ git é obrigatório (bash + git são as únicas dependências)"; exit 1; }

# ---------- localizar payload (core/ + bin/) ----------
SCRIPT_DIR=$(cd "$(dirname "${0:-.}")" 2>/dev/null && pwd || pwd)
CLEANUP=""
if [ -d "$SCRIPT_DIR/core" ] && [ -f "$SCRIPT_DIR/bin/jotta-speckit" ]; then
  PAYLOAD="$SCRIPT_DIR"
else
  # execução via curl | bash → clonar
  TMP="${TMPDIR:-/tmp}/jotta-install-$$"; CLEANUP="$TMP"
  log "baixando jotta-speckit de $REPO_URL ..."
  git clone --depth 1 "$REPO_URL" "$TMP" >/dev/null 2>&1 || { log "❌ clone falhou"; exit 1; }
  if   [ -d "$TMP/core" ]; then PAYLOAD="$TMP"
  elif [ -d "$TMP/jotta-speckit/core" ]; then PAYLOAD="$TMP/jotta-speckit"
  else log "❌ payload não encontrado no repositório"; exit 1; fi
fi

VERSION=$(cat "$PAYLOAD/core/VERSION" 2>/dev/null || echo dev)
log "jotta-speckit v$VERSION — instalação $MODE"

# ---------- instalação global: motor em ~/.jotta-speckit ----------
if [ "$MODE" = "global" ]; then
  run mkdir -p "$JHOME/bin" "$JHOME/user" "$JHOME/cache" "$JHOME/logs"
  # core/ é substituído (atualizável); user/ NUNCA é tocado
  [ "$DRY" = 1 ] || rm -rf "$JHOME/core"
  run cp -r "$PAYLOAD/core" "$JHOME/core"
  run cp "$PAYLOAD/bin/jotta-speckit" "$JHOME/bin/jotta-speckit"
  run chmod +x "$JHOME/bin/jotta-speckit"
  [ "$DRY" = 1 ] || chmod +x "$JHOME"/core/hooks/*.sh "$JHOME"/core/adapters/*/generate.sh 2>/dev/null || true
  [ "$DRY" = 1 ] || printf '%s\n' "$REPO_URL" > "$JHOME/.source"

  # semeia config do usuário (preservada em upgrades)
  if [ ! -f "$JHOME/user/config.toml" ]; then
    run cp "$PAYLOAD/core/templates/config.default.toml" "$JHOME/user/config.toml"
  fi
  if [ -n "$TOOLS" ] && [ "$DRY" = 0 ]; then
    tools_toml=$(printf '%s' "$TOOLS" | sed 's/,/", "/g; s/^/["/; s/$/"]/')
    sed -i.bak "s/^tools = .*/tools = $tools_toml/" "$JHOME/user/config.toml" && rm -f "$JHOME/user/config.toml.bak"
  fi

  # PATH (.bashrc/.zshrc; Git Bash usa .bash_profile)
  PATH_LINE='export PATH="$HOME/.jotta-speckit/bin:$PATH"'
  for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.bash_profile"; do
    case "$UNAME" in MINGW*|MSYS*|CYGWIN*) : ;; *) [ "$rc" = "$HOME/.bash_profile" ] && continue;; esac
    [ -f "$rc" ] || [ "$rc" = "$HOME/.bashrc" ] || continue
    if ! grep -qF '.jotta-speckit/bin' "$rc" 2>/dev/null; then
      run sh -c "printf '\n# jotta-speckit\n%s\n' '$PATH_LINE' >> '$rc'"
      [ "$DRY" = 1 ] || log "PATH adicionado em $rc"
    fi
  done

  # superfícies nas pastas GLOBAIS das ferramentas (~/.claude, ~/.cursor, ~/.codex)
  if [ "$DRY" = 0 ]; then
    ACTIVE=$(grep '^tools' "$JHOME/user/config.toml" | head -1 | grep -o '"[a-z]*"' | tr -d '"')
    SRC_STAGE="$JHOME/core"
    for t in $ACTIVE; do
      [ -f "$JHOME/core/adapters/$t/generate.sh" ] && bash "$JHOME/core/adapters/$t/generate.sh" global "$SRC_STAGE" "$HOME"
    done
  else
    log "[dry-run] adapters escreveriam em ~/.claude ~/.cursor ~/.codex"
  fi

  [ "$DRY" = 1 ] || printf '%s | v%s | global\n' "$(date)" "$VERSION" >> "$JHOME/logs/install.log"
  log ""
  log "✅ instalação global concluída. Abra um novo terminal e rode:"
  log "   jotta-speckit init      # dentro de qualquer repo"
  log "   jotta-speckit doctor    # diagnóstico"
else
  # ---------- instalação local: fonte no repo + superfícies do repo ----------
  if [ "$DRY" = 1 ]; then
    log "[dry-run] criaria ./.jotta-speckit e superfícies .claude/ .cursor/ .codex/ AGENTS.md"
  else
    # usa o core deste payload, nunca um ~/.jotta-speckit/core antigo de instalação global
    JOTTA_SPECKIT_CORE="$PAYLOAD/core" JOTTA_SPECKIT_HOME="$JHOME" bash "$PAYLOAD/bin/jotta-speckit" init "$(pwd)"
  fi
  log "✅ instalação local concluída (tudo versionável no git do repo)."
fi

[ -n "$CLEANUP" ] && rm -rf "$CLEANUP"
exit 0
