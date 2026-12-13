# Constituição do Projeto

> Princípios imutáveis. Todo documento, tarefa e decisão gerados pelo jotta-speckit
> devem respeitar o que está aqui. Alterações nesta constituição exigem ADR.

## Princípios

1. **Especificação antes de código** — nenhuma implementação começa sem TASK derivada de um SPEC (exceto nível fácil, que exige ao menos a TASK direta).
2. **A LLM decide, os hooks executam** — passos mecânicos são scripts determinísticos; a LLM nunca executa manualmente o que um hook cobre.
3. **Julgamento independente do plano** — antes de qualquer código, o Juiz avalia a cadeia documental com contexto isolado e seu `REJECTED` bloqueia o início da execução; cada TASK é validada pelo QA.
4. **Proibido assumir premissas** — ambiguidade dispara grilling; perguntas ficam registradas na seção P do documento.
5. **Skills do projeto são lei** — o código segue as skills de `.jotta-speckit/skills/`, não o conhecimento genérico do modelo.

## Convenções do Projeto
<!-- Preencha: idioma dos docs, convenção de commits, padrões específicos -->

## Restrições
<!-- Ex.: stack fixa, compliance, limites de dependências -->
