#!/usr/bin/env bash
# Adapter Cursor — escreve regras e comandos em ~/.cursor (global) ou repo/.cursor (local).
# No Cursor não há subagents nativos: QA/Juiz/Griller viram comandos que instruem
# execução em sessão/contexto limpo (ver Riscos do PRD).
# Uso: generate.sh <global|local> <source_dir> <target_root>
set -eu
MODE="${1:?global|local}"; SRC="${2:?source}"; TGT="${3:?target root}"
HERE=$(cd "$(dirname "$0")/.." && pwd)
. "$HERE/common.sh"

CURSOR="$TGT/.cursor"
echo "[cursor] superfícies em $CURSOR (modo $MODE)"

# Regra principal do workflow
RULE="$CURSOR/rules/jotta-speckit.mdc"
mkdir -p "$CURSOR/rules"
{
cat <<'EOF'
---
description: Workflow jotta-speckit (SDD + PREVC) — cadeia ADR→PRD→SPEC→TASK, gates de QA/Juiz e skills do projeto
alwaysApply: true
---

Este projeto usa o jotta-speckit. Regras:
- Estado do workflow em `.jotta-speckit/state/workflow.json` e `tasks-board.md` — leia antes de agir;
- Nenhuma implementação sem TASK ativa; siga a fase PREVC atual;
- Skills do projeto em `.jotta-speckit/skills/` são lei — carregue as relevantes à tarefa;
- Passos mecânicos são dos hooks (`bash .jotta-speckit/hooks/<hook>.sh`) — não os reproduza manualmente;
- QA e Juiz devem rodar em contexto limpo (nova sessão/composer sem histórico). O Juiz roda uma vez por SPEC, antes do desenvolvimento, e recebe SOMENTE constituição, ADR/PRD, SPEC e TASKs; cada TASK é validada só pelo QA;
- Ambiguidade ⇒ grilling: proibido assumir premissas; máx. 5 perguntas objetivas por rodada e pausa até resposta.
EOF
} > "$RULE.tmp"
install_managed "$RULE.tmp" "$RULE"; rm -f "$RULE.tmp"

# Comandos (mesma fonte canônica)
for f in "$SRC"/commands/*.md; do
  [ -f "$f" ] || continue
  install_managed "$f" "$CURSOR/commands/$(basename "$f")"
done

# Agents viram comandos de contexto isolado no Cursor (prefixo jotta- evita colidir com o comando homônimo)
for f in "$SRC"/agents/*.md; do
  [ -f "$f" ] || continue
  install_managed "$f" "$CURSOR/commands/jotta-$(basename "$f")"
done
