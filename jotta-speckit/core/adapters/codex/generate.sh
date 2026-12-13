#!/usr/bin/env bash
# Adapter Codex — escreve prompts em ~/.codex (global) ou repo/.codex + bloco em AGENTS.md (local).
# Uso: generate.sh <global|local> <source_dir> <target_root>
set -eu
MODE="${1:?global|local}"; SRC="${2:?source}"; TGT="${3:?target root}"
HERE=$(cd "$(dirname "$0")/.." && pwd)
. "$HERE/common.sh"

CODEX="$TGT/.codex"
echo "[codex] superfícies em $CODEX (modo $MODE)"

# Comandos e agents viram prompts (agents com prefixo jotta- para não colidir com o comando homônimo)
for f in "$SRC"/commands/*.md; do
  [ -f "$f" ] || continue
  install_managed "$f" "$CODEX/prompts/$(basename "$f")"
done
for f in "$SRC"/agents/*.md; do
  [ -f "$f" ] || continue
  install_managed "$f" "$CODEX/prompts/jotta-$(basename "$f")"
done

# Bloco gerenciado no AGENTS.md (apenas local — no global as instruções vivem em ~/.codex)
if [ "$MODE" = "local" ]; then
  TMP="$CODEX/.agents-block.tmp"
  cat > "$TMP" <<'EOF'
## jotta-speckit — Spec-Driven Development

Este repositório usa o jotta-speckit (cadeia ADR→PRD→SPEC→TASK com metodologia PREVC).

- **Estado**: `.jotta-speckit/state/workflow.json` (fase, gates) e `state/tasks-board.md` (tarefa atual/próxima). Leia antes de qualquer ação;
- **Comandos**: os prompts em `.codex/prompts/` implementam /plan, /to-tasks, /execute, /qa, /judge, /grill, /status, /next, /adr e /skills;
- **Hooks determinísticos**: `bash .jotta-speckit/hooks/<hook>.sh` — a LLM decide, os hooks executam e medem (saída JSON);
- **Skills do projeto**: `.jotta-speckit/skills/` — convenções obrigatórias deste codebase; carregue só as relevantes à tarefa;
- **Juiz isolado do plano**: o Juiz roda uma vez por SPEC, antes do desenvolvimento — forneça SOMENTE a constituição, ADR/PRD, a SPEC e as TASKs (nunca o histórico, código ou diffs). Cada TASK é validada só pelo QA;
- **Ambiguidade**: proibido assumir premissas — use o prompt de grilling e pause até obter respostas.
EOF
  merge_block "$TGT/AGENTS.md" "$TMP"
  rm -f "$TMP"
fi
