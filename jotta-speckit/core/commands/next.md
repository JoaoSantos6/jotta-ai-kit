---
description: Avança para a próxima TASK do jotta-speckit — bloqueado se houver gates pendentes (QA/perf/segurança).
---

# /next

1. Leia `.jotta-speckit/state/workflow.json`.
2. **Verifique os gates da tarefa atual**: `qa` deve ser pass/warn e, quando aplicáveis, `perf` e `security` devem estar pass. Qualquer gate pendente ou reprovado ⇒ **bloqueie** e explique o que falta (`FAIL` do QA exige correção e nova rodada V). Se `plan_judge` estiver `pending`/`rejected` (plano alterado após a aprovação), bloqueie e peça `/judge`.
3. Com gates ok: rode `bash .jotta-speckit/hooks/on-task-complete.sh <TASK_atual> "<titulo>"` — ele conclui a TASK, promove a próxima e sugere a mensagem de commit. Só promova uma TASK cujas `dependencias` estejam todas `concluida` (regra da fronteira do `/to-tasks`); se nenhuma estiver liberada, informe o bloqueio.
4. Reorganize `state/tasks-board.md` (próxima do backlog vira "Próxima Tarefa") e rode `bash .jotta-speckit/hooks/on-task-start.sh <nova_TASK> <slug> [proxima] [nivel]`.
5. Mostre o novo status.
