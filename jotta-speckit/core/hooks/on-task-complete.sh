#!/usr/bin/env bash
# on-task-complete — após aprovação do QA (e perf/segurança quando aplicáveis): conclui a TASK, promove a próxima e sugere commit.
# Uso: on-task-complete.sh <TASK-NNN.NN> "<titulo>" [repo_root]
set -u
TASK="${1:?uso: on-task-complete.sh <TASK-NNN.NN> <titulo> [root]}"
TITLE="${2:-}"
ROOT="${3:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }

STATE=".jotta-speckit/state"
BOARD="$STATE/tasks-board.md"
WF="$STATE/workflow.json"
today=$(date +%Y-%m-%d)
warn=""

# workflow.json: promove next → current (preserva plan_judge, que é por SPEC)
pj=$(grep -o '"plan_judge": *"[^"]*"' "$WF" 2>/dev/null | sed 's/.*: *"//; s/"$//')
next=$(grep -o '"next_task": *"[^"]*"' "$WF" 2>/dev/null | sed 's/.*: *"//; s/"$//')
if [ -n "${next:-}" ]; then
  spec="SPEC-$(printf '%s' "$next" | sed 's/^TASK-//' | cut -d. -f1)"
  cat > "$WF" <<EOF
{
  "spec": "$spec",
  "current_task": "$next",
  "next_task": null,
  "prevc_phase": "P",
  "difficulty": null,
  "plan_judge": "${pj:-n/a}",
  "gates": { "qa": "pending", "perf": "n/a", "security": "n/a" }
}
EOF
else
  warn="sem next_task no workflow.json"
fi

# tasks-board.md: move a TASK para Concluídas (append; a LLM reorganiza o board via /next)
if [ -f "$BOARD" ]; then
  printf -- '- [x] %s — %s (aprovada pelo QA em %s)\n' "$TASK" "$TITLE" "$today" >> "$BOARD"
else
  warn="$warn; tasks-board.md ausente"
fi

# Mensagem de commit convencional sugerida
slug=$(printf '%s' "$TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9 ]//g')
commit_msg="feat(${TASK}): ${slug:-conclusao da task}"

printf '{"ok":true,"completed":"%s","promoted":"%s","suggested_commit":"%s","warning":"%s"}\n' \
  "$TASK" "${next:-}" "$commit_msg" "$warn"
exit 0
