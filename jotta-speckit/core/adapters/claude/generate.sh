#!/usr/bin/env bash
# Adapter Claude Code — escreve comandos, subagents e (se aplicável) skills
# nas pastas DA FERRAMENTA: ~/.claude (global) ou repo/.claude (local).
# Uso: generate.sh <global|local> <source_dir(.jotta-speckit ou core mesclado)> <target_root(~ ou repo)>
set -eu
MODE="${1:?global|local}"; SRC="${2:?source}"; TGT="${3:?target root}"
HERE=$(cd "$(dirname "$0")/.." && pwd)
. "$HERE/common.sh"

CLAUDE="$TGT/.claude"
echo "[claude] superfícies em $CLAUDE (modo $MODE)"

for f in "$SRC"/commands/*.md; do
  [ -f "$f" ] || continue
  install_managed "$f" "$CLAUDE/commands/$(basename "$f")"
done

for f in "$SRC"/agents/*.md; do
  [ -f "$f" ] || continue
  install_managed "$f" "$CLAUDE/agents/$(basename "$f")"
done

# Skills do projeto (apenas modo local — skills vivem só no repo, RF-10)
if [ "$MODE" = "local" ] && [ -d "$SRC/skills" ]; then
  for f in "$SRC"/skills/*.skill.md; do
    [ -f "$f" ] || continue
    grep -q 'status: *approved' "$f" || continue
    name=$(basename "$f" .skill.md)
    mkdir -p "$CLAUDE/skills/jotta-$name"
    cp "$f" "$CLAUDE/skills/jotta-$name/SKILL.md"
    echo "  + $CLAUDE/skills/jotta-$name/SKILL.md"
  done
fi

# settings.json: nunca sobrescrever o do usuário — se ausente, cria o mínimo;
# se presente, deposita snippet para merge manual/pela ferramenta.
SETTINGS="$CLAUDE/settings.json"
SNIPPET='{ "permissions": { "allow": [ "Bash(bash .jotta-speckit/hooks/*)" ] } }'
if [ ! -f "$SETTINGS" ]; then
  printf '%s\n' "$SNIPPET" > "$SETTINGS"
  echo "  + $SETTINGS"
elif ! grep -q 'jotta-speckit/hooks' "$SETTINGS"; then
  printf '%s\n' "$SNIPPET" > "$CLAUDE/jotta-settings.snippet.json"
  echo "  ~ $SETTINGS existente preservado; snippet em jotta-settings.snippet.json (mescle a permissão dos hooks)"
fi
