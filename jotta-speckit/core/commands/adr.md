---
description: Cria uma ADR avulsa do jotta-speckit (template PREVC, numeração sequencial, lint automático).
---

# /adr — Nova decisão arquitetural

Título: $ARGUMENTS

1. Rode `bash .jotta-speckit/hooks/on-doc-create.sh adr "$ARGUMENTS"` — o hook aplica o template, numera e valida.
2. Abra o arquivo criado e preencha com o usuário as seções obrigatórias: **[P]** contexto e opções consideradas (com prós/contras) e **[C]** decisão e consequências.
3. Se o contexto da decisão for ambíguo, ative o **jotta-griller** antes de registrar a decisão.
