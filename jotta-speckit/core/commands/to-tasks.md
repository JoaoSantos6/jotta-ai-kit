---
description: Quebra uma SPEC em TASKs numeradas e pequenas (fatias verticais), cada uma com dependências e critérios de aceite que definem quando ela está entregue e a próxima pode começar.
---

# /to-tasks — SPEC → TASKs entregáveis

Alvo: $ARGUMENTS
<!-- ID ou caminho da SPEC (ex.: SPEC-003). Vazio ⇒ use `spec` de `.jotta-speckit/state/workflow.json`. -->

> Adaptado de `to-tickets` (github.com/mattpocock/skills) — MIT © 2026 Matt Pocock.

## 1. Reunir contexto
- Leia a SPEC completa (seções P, R, E) e, se referenciados, o PRD e as ADRs.
- Leia `.jotta-speckit/memory/constitution.md` e só as skills de `.jotta-speckit/skills/` relevantes à área tocada.
- Sem SPEC resolvível ⇒ **pare** e peça o alvo. Ambiguidade na SPEC ⇒ ative o **jotta-griller** antes de quebrar (proibido assumir premissas).

## 2. Explorar o código
Entenda o estado atual da área impactada. Títulos e textos das TASKs usam o vocabulário de domínio do projeto e respeitam as ADRs.
Procure **prefactorings** que facilitem a implementação: "torne a mudança fácil, depois faça a mudança fácil".

## 3. Rascunhar fatias verticais (tracer bullets)

<regras-fatia-vertical>
- Cada TASK corta um caminho estreito mas **COMPLETO** por todas as camadas que a demanda toca (schema, API, UI, testes) — vertical, NUNCA uma fatia horizontal de uma camada só.
- Uma TASK concluída é **demonstrável ou verificável sozinha**.
- Cada TASK cabe numa única janela de contexto limpa (uma sessão de E→V).
- Prefactoring vem primeiro, em TASK(s) próprias.
</regras-fatia-vertical>

Dê a cada TASK suas **dependências**: as TASKs que precisam estar concluídas antes que ela comece. Sem dependências ⇒ pode começar imediatamente.

**Refatorações amplas são a exceção.** Uma mudança mecânica cujo raio de impacto atravessa o codebase (renomear coluna, retipar símbolo compartilhado) não cabe numa fatia verde. Sequencie como **expand–contract**:
1. **expand** — adicione a forma nova ao lado da antiga, nada quebra;
2. **migrate** — migre os call sites em lotes dimensionados pelo raio (por pacote/diretório), cada lote uma TASK dependente do expand, CI verde a cada lote;
3. **contract** — remova a forma antiga numa TASK dependente de todos os lotes.

Se nem os lotes ficam verdes sozinhos, mantenha a sequência numa branch de integração comum e termine com uma TASK de integrar-e-verificar; o verde só é prometido nela.

### Critérios de aceite = definição de entregue
Cada TASK tem de 2 a 6 critérios que, juntos, dizem **quando ela está pronta para o `/next`**:
- **binários e observáveis** — passa/não passa, sem "melhorar", "otimizar", "adequado";
- **verificáveis pelo QA** — cada critério aponta como checar (teste, comando, comportamento visível, endpoint e resposta);
- **escopo fechado** — só o que esta TASK entrega; comportamento das próximas TASKs não entra;
- quando a SPEC exigir (difícil/refatoração), inclua o critério de perf/segurança que se aplica à fatia.

## 4. Validar a quebra com o usuário
Apresente uma lista numerada. Para cada TASK:
- **ID / Título** — `TASK-NNN.NN` + nome curto;
- **Depende de** — IDs que a bloqueiam, ou "nenhuma";
- **Entrega** — o comportamento ponta a ponta que passa a funcionar;
- **Critérios de aceite** — a lista do passo 3.

Pergunte:
- A granularidade está certa? (grossa demais / fina demais)
- As dependências estão corretas — cada TASK depende só do que realmente a bloqueia?
- Alguma TASK deve ser fundida ou quebrada?

Itere até aprovação explícita. **Nada é escrito antes disso.**

## 5. Materializar
Numere a partir de `.01` em **ordem de dependência** (bloqueadoras primeiro), com o `NNN` da SPEC.

Para cada TASK aprovada, em ordem:
1. `bash .jotta-speckit/hooks/on-doc-create.sh task "<titulo>" <NNN.NN>` — um arquivo por TASK, nunca um arquivo combinado. Lint `FAIL` ⇒ corrija antes de seguir.
2. Preencha o arquivo gerado:
   - frontmatter `dependencias: [TASK-NNN.NN, ...]` e `dificuldade` herdada da SPEC;
   - **[E] Objetivo** — a entrega ponta a ponta, do ponto de vista de quem usa, não uma lista camada a camada;
   - **[E] Passos** — curtos; **Arquivos Impactados** é estimativa (caminhos envelhecem rápido — evite snippets de código, salvo um protótipo que fixe uma decisão melhor que prosa: schema, máquina de estados, shape de tipo);
   - **[V] Critérios de Aceite** — os aprovados no passo 4, como checkboxes.

Depois:
- Atualize a tabela **Divisão em Tarefas** da seção E da SPEC com ID, título e "Depende de".
- Atualize `state/tasks-board.md`: a primeira TASK da **fronteira** (todas as dependências concluídas) vira "Tarefa Atual", a seguinte da fronteira vira "Próxima", o resto vai para o backlog na ordem numérica.
- Níveis médio e difícil: marque `"plan_judge": "pending"` em `workflow.json` e siga para o **`/judge`** — a primeira TASK só começa (via `on-task-start.sh`) depois da aprovação do plano. Nível fácil não tem Juiz: rode `bash .jotta-speckit/hooks/on-task-start.sh <primeira_TASK> <slug> [proxima] [nivel]` direto.

**Regra da fronteira:** só pode ser promovida a TASK cujas dependências estão todas `concluida`. Numa cadeia linear, isso é de cima para baixo.

## 6. Resumo
Mostre: total de TASKs, grafo de dependências (lista `A → B`), fronteira inicial, tarefa atual e próxima, e se o plano aguarda o `/judge`.
