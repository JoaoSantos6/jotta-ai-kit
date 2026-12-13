#!/usr/bin/env bash
# on-difficulty-check — calcula heurísticas objetivas e entrega score pronto à LLM.
# Uso: on-difficulty-check.sh [base_ref] [repo_root]   (default: diff contra HEAD ou working tree)
# Saída: score + sinais. A LLM decide o nível final (o usuário pode sobrescrever).
set -u
BASE="${1:-HEAD}"
ROOT="${2:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo '{"ok":false,"warning":"sem git — classificação manual necessária"}'; exit 0
fi

files=$(git diff --name-only "$BASE" 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null)
files=$(printf '%s\n' "$files" | grep -v '^$' | grep -Ev '^(\.jotta-speckit|\.claude|\.cursor|\.codex)/' | sort -u)
n_files=$(printf '%s\n' "$files" | grep -c . || true)

sensitive=0
printf '%s\n' "$files" | grep -Eiq 'auth|login|password|token|secret|payment|billing|checkout|migration|schema' && sensitive=1

arch=0
printf '%s\n' "$files" | grep -Eiq 'docker|compose|package\.json|go\.mod|pom\.xml|cargo\.toml|pyproject|\.proto$|openapi|swagger' && arch=1

score=0
[ "$n_files" -gt 3 ]  && score=$((score+1))
[ "$n_files" -gt 10 ] && score=$((score+2))
[ "$sensitive" -eq 1 ] && score=$((score+2))
[ "$arch" -eq 1 ]      && score=$((score+2))

if   [ "$score" -le 1 ]; then suggestion="facil"
elif [ "$score" -le 3 ]; then suggestion="medio"
else                          suggestion="dificil"; fi

# ADR obrigatória se mudança arquitetural detectada (RF-05), em qualquer nível
adr_required=$([ "$arch" -eq 1 ] && echo true || echo false)

printf '{"ok":true,"files_impacted":%s,"sensitive_paths":%s,"architectural_change":%s,"score":%s,"suggestion":"%s","adr_required":%s,"note":"refatoracoes sao sempre nivel >= medio com gates de perf/seguranca"}\n' \
  "${n_files:-0}" "$sensitive" "$arch" "$score" "$suggestion" "$adr_required"
exit 0
