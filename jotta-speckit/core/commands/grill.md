---
description: Força a skill de grilling do jotta-speckit sobre a demanda ou documento atual — perguntas objetivas, workflow pausado até respostas.
---

# /grill

Ative o agente **jotta-griller** sobre: $ARGUMENTS (se vazio, sobre a demanda/documento em andamento).

Regras: proibido assumir premissas; máx. 5 perguntas por rodada, múltipla escolha quando possível; workflow **pausado** até as respostas; registre perguntas e respostas na seção **[P]** do documento em andamento; encerre apenas com o confidence check confirmado (demanda reescrita em 1 parágrafo + confirmação do usuário).
