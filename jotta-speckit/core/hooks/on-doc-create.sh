#!/usr/bin/env bash
# on-doc-create — cria ADR/PRD/SPEC/TASK a partir do template PREVC, numera sequencialmente
# e valida frontmatter + mínimo de 2 seções PREVC + lint de termos proibidos (RNF-07).
# Uso: on-doc-create.sh <adr|prd|spec|task> "<titulo>" [NNN.NN p/ task] [repo_root]
set -u
TYPE="${1:?uso: on-doc-create.sh <adr|prd|spec|task> <titulo> [num] [root]}"
TITLE="${2:?titulo obrigatório}"
NUMARG="${3:-}"
ROOT="${4:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }

BASE=".jotta-speckit"
TPL="$BASE/templates/${TYPE}.md"
DIR="$BASE/docs/${TYPE}"
[ "$TYPE" = "task" ] && DIR="$BASE/docs/tasks"
[ -f "$TPL" ] || { printf '{"ok":false,"error":"template %s ausente"}\n' "$TYPE"; exit 0; }
mkdir -p "$DIR"

slug=$(printf '%s' "$TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[áàâã]/a/g; s/[éê]/e/g; s/í/i/g; s/[óôõ]/o/g; s/ú/u/g; s/ç/c/g; s/[^a-z0-9]/-/g; s/--*/-/g; s/^-//; s/-$//')

upper=$(printf '%s' "$TYPE" | tr '[:lower:]' '[:upper:]')
if [ "$TYPE" = "task" ]; then
  [ -n "$NUMARG" ] || { echo '{"ok":false,"error":"task exige numero NNN.NN"}'; exit 0; }
  num="$NUMARG"
  file="$DIR/TASK-${num}-${slug}.md"
else
  last=$(ls "$DIR" 2>/dev/null | grep -o "^${upper}-[0-9]\{3\}" | sort | tail -1 | grep -o '[0-9]\{3\}')
  num=$(printf '%03d' $(( ${last:-0} + 1 )))
  file="$DIR/${upper}-${num}-${slug}.md"
fi

today=$(date +%Y-%m-%d)
author=$(git config user.name 2>/dev/null || echo "dev")
nnn=$(printf '%s' "$num" | cut -d. -f1)
nn=$(printf '%s' "$num" | cut -d. -f2)
sed -e "s/{{NNN}}/$nnn/g" -e "s/{{NN}}/$nn/g" -e "s/{{TITULO}}/$TITLE/g" \
    -e "s/{{DATA}}/$today/g" -e "s/{{AUTOR}}/$author/g" -e "s/{{PRD}}/$nnn/g" \
    "$TPL" > "$file"

# --- Lint de template ---
errors=""
head -1 "$file" | grep -q '^---$' || errors="frontmatter ausente"
prevc_count=$(grep -c '^## \[[PREVC]\]' "$file")
[ "$prevc_count" -ge 2 ] || errors="$errors; menos de 2 seções PREVC"

# RNF-07: termos de referência proibidos em artefatos (remove o nome do produto antes de checar)
banned=$(sed 's/jotta-speckit//g' "$file" | grep -Ein 'spec[ _-]?kit|dotcontext|vinilana' | head -3 | tr '\n' '|' | sed 's/"/\\"/g')
[ -n "$banned" ] && errors="$errors; termos proibidos (RNF-07): $banned"

if [ -n "$errors" ]; then
  printf '{"ok":false,"file":"%s","lint":"FAIL","errors":"%s"}\n' "$file" "${errors#; }"
else
  printf '{"ok":true,"file":"%s","id":"%s-%s","lint":"PASS"}\n' "$file" "$upper" "$num"
fi
exit 0
