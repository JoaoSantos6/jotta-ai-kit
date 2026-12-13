---
description: Ativa o subagent QA do jotta-speckit sobre a TASK atual (critérios de aceite, testes e gates de perf/segurança quando difícil/refatoração).
---

# /qa

1. Leia `.jotta-speckit/state/workflow.json` para identificar a `current_task`; sem TASK ativa, informe e pare.
2. Rode `bash .jotta-speckit/hooks/on-pre-validate.sh` e capture o JSON.
3. Ative o agente **jotta-qa** passando: o arquivo da TASK atual, o diff (`git diff`) e a saída do hook.
4. Ao receber o relatório, garanta que foi anexado à seção "Relatório do QA" da TASK e que `gates.qa` foi atualizado no `workflow.json`.
