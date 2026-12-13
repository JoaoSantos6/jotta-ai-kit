#!/usr/bin/env bash
# on-task-start — cria branch da TASK e atualiza workflow.json / tasks-board.md.
# Uso: on-task-start.sh <TASK-NNN.NN> <slug> [next_task] [difficulty] [repo_root]
set -u
TASK="${1:?uso: on-task-start.sh <TASK-NNN.NN> <slug> [next] [dificuldade] [root]}"
SLUG="${2:?slug obrigatório}"
NEXT="${3:-}"
DIFF="${4:-medio}"
ROOT="${5:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }

STATE=".jotta-speckit/state"
mkdir -p "$STATE"

num=$(printf '%s' "$TASK" | sed 's/^TASK-//')
branch="task/${num}-${SLUG}"
warn=""
if git rev-parse --git-dir >/dev/null 2>&1; then
  if git rev-parse --verify "$branch" >/dev/null 2>&1; then
    git checkout "$branch" >/dev/null 2>&1 || warn="checkout falhou"
  else
    git checkout -b "$branch" >/dev/null 2>&1 || warn="criação de branch falhou"
  fi
else
  warn="sem git — branch não criada"
fi

spec="SPEC-$(printf '%s' "$num" | cut -d. -f1)"
# plan_judge é por SPEC (Juiz roda antes do desenvolvimento): preserva o veredito existente
pj=$(grep -o '"plan_judge": *"[^"]*"' "$STATE/workflow.json" 2>/dev/null | sed 's/.*: *"//; s/"$//')
cat > "$STATE/workflow.json" <<EOF
{
  "spec": "$spec",
  "current_task": "$TASK",
  "next_task": $( [ -n "$NEXT" ] && printf '"%s"' "$NEXT" || printf 'null' ),
  "prevc_phase": "E",
  "difficulty": "$DIFF",
  "plan_judge": "${pj:-n/a}",
  "gates": { "qa": "pending", "perf": "$( [ "$DIFF" = "dificil" ] && echo pending || echo n/a )", "security": "$( [ "$DIFF" = "dificil" ] && echo pending || echo n/a )" }
}
EOF

printf '{"ok":true,"task":"%s","branch":"%s","phase":"E","warning":"%s"}\n' "$TASK" "$branch" "$warn"
exit 0
