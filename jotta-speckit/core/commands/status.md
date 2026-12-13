---
description: Mostra o status do workflow jotta-speckit — tarefa atual, próxima, fase PREVC e gates pendentes.
---

# /status

1. Leia `.jotta-speckit/state/workflow.json` e `.jotta-speckit/state/tasks-board.md`.
2. Apresente de forma compacta:
   - SPEC ativo, tarefa atual e próxima;
   - Fase PREVC atual e dificuldade;
   - Juiz do plano (`plan_judge`): pendente, aprovado, rejeitado ou n/a;
   - Gates da TASK: qa / perf / security (pendente, pass, fail, n/a);
   - Backlog resumido (contagem) e últimas concluídas.
3. Se não houver workflow ativo, informe e sugira `/plan <demanda>` ou `/execute`.
Não modifique nenhum arquivo.
