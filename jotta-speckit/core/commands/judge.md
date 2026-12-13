---
description: Ativa o subagent Juiz do jotta-speckit (contexto isolado, modelo premium) sobre a cadeia documental da SPEC, antes do desenvolvimento. REJECTED bloqueia o início da execução.
---

# /judge

O Juiz roda **uma vez por SPEC, antes de qualquer código** — nunca por TASK. A validação de cada TASK é do QA.

1. Leia `.jotta-speckit/state/workflow.json` para identificar a `spec`; sem SPEC ativa, informe e pare. Nível fácil não tem Juiz (`plan_judge: "n/a"`).
2. Confirme que as TASKs da SPEC já foram geradas (`/to-tasks`); sem TASKs, informe e pare.
3. **Modelo obrigatório: Claude Opus ou GPT Sol** (`judge.model_tier = "premium"`). Se o modelo ativo na ferramenta for outro, **pare e alerte o usuário** para trocar de modelo antes de prosseguir — a economia do framework vem dos hooks e de o Juiz rodar uma única vez, nunca de um julgamento mais fraco.
4. Ative o agente **jotta-judge** com **SOMENTE**: a constituição, a ADR e o PRD referenciados (se existirem), a SPEC e todos os arquivos de TASK da SPEC. **Não** passe histórico da conversa, código ou diffs — o isolamento é por construção (RNF-04).
5. Registre o veredito na seção "Veredito do Juiz" da SPEC e atualize `plan_judge` no `workflow.json`.
   - `APPROVED` / `APPROVED_WITH_SUGGESTIONS` ⇒ libere a execução: rode `bash .jotta-speckit/hooks/on-task-start.sh <primeira_TASK> <slug> [proxima] [nivel]`;
   - `REJECTED` ⇒ corrija os documentos conforme o veredito e rode `/judge` de novo. Nada é implementado antes da aprovação.

Qualquer alteração na SPEC ou nas TASKs depois da aprovação (TASK nova, critério alterado, dependência mudada) volta `plan_judge` para `"pending"` e exige nova rodada do `/judge` antes de seguir.
