# PRD — Context Hub (fork interno do dotcontext)

> **Status:** rascunho v0.5 — em escopo
> **Público:** time que vai construir (1 dono + 1–2 devs) e a LLM que vai implementar
> **Upstream:** https://github.com/vinilana/dotcontext (licença MIT)

---

## 0. Premissas (inegociáveis)

1. **Sem infraestrutura nova e sem ferramentas de terceiros:** nada de subir pod, servidor ou serviço hospedado, e nenhum SaaS novo. Tudo roda na máquina do dev ou nos runners do GitLab. As únicas ferramentas externas são as de IA que a empresa já licencia (Claude Code, Cursor, Codex).
2. **Distribuição por CLI/MCP:** o dev não copia documentação de um lugar para outro. Ele roda um comando, e o CLI traz e mantém os padrões no repo.
3. **GitLab corporativo ao máximo:** código, conteúdo, pacotes, imagens, automações e governança ficam no GitLab.

### Como cada premissa é atendida

| Necessidade | Solução | Recurso do GitLab |
|---|---|---|
| Fonte dos padrões | Repo `context-hub` | Repositório + tags protegidas |
| Quem aprova mudança em cada camada | Cada área é dona da sua pasta | CODEOWNERS + approval rules em MR |
| Código do fork | Repo `context-cli` (fork interno do upstream) | Repositório; upstream sincronizado por mirror/pull |
| Distribuir o CLI | Pacote npm privado `@<grupo>/context` | Package Registry |
| Rodar no CI | Imagem com o CLI | Container Registry |
| Padronizar o job | `include:` de um template/componente | CI/CD components / templates |
| Propagar nova versão do hub | Pipeline agendado no hub que abre MR nos repos de serviço atualizando a tag no `context.yaml` | Scheduled pipelines + API do GitLab (sem Renovate/bots externos) |
| Documentação do hub para humanos | Site estático gerado do próprio hub | GitLab Pages (opcional) |
| Feedback e backlog | Issues e labels no repo do hub | Issues |
| MCP | Processo local via stdio, aberto pela ferramenta de IA; **sem servidor** | — |

## 1. Contexto

A empresa tem muitos desenvolvedores por área, e os microserviços estão perdendo duas coisas:

- **Padronização de código:** cada time escreve do seu jeito. Os padrões estão em Confluence/Notion/wiki ou só na cabeça das pessoas.
- **Contexto do repositório para IA:** cada repo tem (ou não tem) seu `AGENTS.md`, rules e skills. O conteúdo é escrito à mão, diverge entre repos e fica desatualizado.

Já existe uma automação de **harness score** no GitLab CI. Ela roda quando o repo entra no ciclo da pipeline, **só reporta** (não bloqueia o merge) e hoje avalia:

- presença e conteúdo do `AGENTS.md`;
- docs (skills, rules).

O score vai passar a avaliar também a **aderência ao padrão da área** e as **docs desatualizadas em relação ao código**.

Também já existe um **spec-kit próprio** da empresa, que é o workflow padrão de desenvolvimento orientado a especificação (ver seção 7).

## 2. Problema

Não há uma fonte única dos padrões, nem uma forma automática de levá-los para cada repo no formato que cada ferramenta de IA entende. O resultado: harness score baixo ou inconsistente, agentes de IA gerando código fora do padrão e muito retrabalho em review.

## 3. Objetivos

1. **Fonte única** dos padrões, em camadas: **empresa → área → stack → repo**.
2. **Distribuição automática** desses padrões para o `.context/` de cada microserviço e para os formatos de cada ferramenta de IA (Claude Code, Cursor, Codex).
3. **Repos dentro do padrão:** todo repo que adota a ferramenta deve atender aos critérios do harness score sem trabalho manual.
4. **Contexto vivo:** detectar e facilitar a atualização das docs quando o código muda.
5. **Referenciar o spec-kit** da empresa sem duplicar regras: mudanças no spec-kit exigem merge só no repo dele.

### Não-objetivos (MVP)

- Calcular o harness score ou gerar relatórios: a automação atual continua sendo a dona disso.
- Bloquear merges.
- Suportar linguagens além de **Go** e **Python**.
- Suportar ferramentas de IA além de **Claude Code, Cursor e Codex**.
- Reescrever o runtime do dotcontext (sessions, sensors, replay).
- Chamar LLM a partir do CLI ou do CI (ver 6.4).
- Rodar qualquer servidor, pod ou serviço hospedado (inclusive MCP central).
- Usar serviços ou bots de terceiros (ex.: Renovate SaaS) para propagar atualizações.

## 4. Usuários

| Persona | Necessidade |
|---|---|
| Dev de microserviço | Rodar 1 comando e ter o contexto do repo pronto e no padrão; agente de IA que já "conhece" as regras |
| Tech lead / guardião da área | Editar os padrões da área em um só lugar e propagar para todos os repos |
| Time de plataforma | Manter a camada global e a integração com GitLab CI e harness score |

## 5. Escopo do MVP

- **Piloto:** 1 time, 2–5 repositórios (Go e/ou Python).
- **Prazo:** ~4 semanas, 1 dono + 1–2 devs.
- **Pipeline:** GitLab CI.

## 6. Arquitetura

```
┌───────────────────────── context-hub (repo GitLab, versionado por tags) ─────────────────────────┐
│ global/      rules, skills, agents, templates (AGENTS.md, docs), constitution base               │
│ areas/<x>/   rules, skills e trechos de constitution da área                                     │
│ stacks/go/   rules e skills de Go         stacks/python/   rules e skills de Python              │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
        (o spec-kit da empresa fica no repositório dele; o hub não guarda nada do spec-kit — ver seção 7)
                     │  compose (fork do dotcontext)
                     ▼
┌──────────────────────── microserviço ────────────────────────┐
│ context.yaml          área, stack, versão do hub, overrides  │
│ .context/             resultado composto + contexto local    │
│ .context/hub.lock     versões e hashes de cada camada        │
│ AGENTS.md / CLAUDE.md / .cursor/rules/ ...  (via sync)       │
│ .specify/  instalado pelo próprio spec-kit (ver seção 7)     │
└──────────────────────────────────────────────────────────────┘
```

### 6.1 Princípio do fork

**Fork mínimo.** Toda funcionalidade nova fica em um módulo/comando novo. O código do upstream é alterado só onde for inevitável, e cada alteração fica registrada em `FORK_CHANGES.md`. Meta: conseguir rebase com o upstream todo mês sem conflitos grandes.

### 6.2 `context.yaml` (no repo do microserviço)

```yaml
cli_version: ">=1.0 <2.0"     # versão do CLI aceita por este repo
hub:
  url: git@gitlab.empresa/plataforma/context-hub.git
  version: v1.2.0            # tag; nunca "latest" na pipeline
area: pagamentos             # opcional: inferida do grupo do GitLab (ver 6.5)
stack: go                    # opcional: detectada pelos arquivos (ver 6.5)
workflow: speckit            # speckit | prevc | none
speckit:                     # só quando workflow: speckit
  repo: git@gitlab.empresa/plataforma/spec-kit.git
  version: v2.3.0            # tag fixada; atualizar é decisão do repo
tools: [claude-code, cursor, codex]
docs_map:                    # usado para detectar docs desatualizadas
  - code: internal/billing/**
    docs: .context/docs/billing.md
overrides:
  disable_rules: []          # só regras marcadas como "opcional" na camada de origem
```

### 6.3 Regras de composição

- Ordem de precedência: `global` < `areas/<x>` < `stacks/<y>` < repo local.
- Cada rule tem front-matter com `id`, `level: obrigatoria | recomendada | opcional` e `owner`.
- Uma camada inferior **não** pode remover nem sobrescrever uma rule `obrigatoria`; só pode acrescentar.
- Arquivos gerados levam um cabeçalho `<!-- gerado pelo context-hub vX — não editar; edite em ... -->`.
- O contexto local do repo (docs do serviço, decisões) fica em arquivos/pastas próprios que o `compose` nunca sobrescreve.

### 6.4 Uso de LLM: o CLI nunca autentica em um modelo

O trabalho que precisa de LLM (adaptar rules ao repo, preencher docs, atualizar docs desatualizadas, bootstrap de conteúdo) roda **dentro da ferramenta de IA que o dev já usa** (Claude Code, Cursor, Codex). Ela usa a assinatura que a empresa já paga, via MCP e skills, como o upstream já faz (`init`/`fill` são MCP-first).

- O CLI é **determinístico**: `compose`, `--check`, detecção de drift e instalação. Não tem chave de API, login de LLM nem SDK de modelo.
- O servidor MCP expõe tools e prompts (ex.: `context.fill`, `context.update-stale`) que o agente do dev executa na sessão interativa dele.
- O CLI **não** chama `claude -p`, `codex exec` nem similares por baixo, porque o uso programático/headless pode cair em outra cota ou outro tipo de cobrança.
- O CI do MVP **não usa LLM**. Se algum dia usar (ex.: bot que abre MR), passa pelo gateway/conta corporativa de API, com orçamento próprio e aprovado à parte.

### 6.5 Detecção determinística e os três níveis do contexto

**Princípio:** tudo o que dá para descobrir com certeza, o CLI descobre sem LLM. A LLM só preenche o que exige interpretar o código.

**O que o CLI detecta**

| Item | Como | Exemplo |
|---|---|---|
| Stack | Arquivos de manifesto | `go.mod` → `go`; `pyproject.toml`/`requirements.txt`/`setup.py` → `python` |
| Área | Caminho do grupo no GitLab (`git remote` ou `CI_PROJECT_NAMESPACE`), mapeado por uma tabela no hub (`areas/map.yaml`) | `pagamentos/billing-api` → `pagamentos` |
| Versão da linguagem | `go` directive do `go.mod`; `requires-python` / `.python-version` | Go 1.23, Python 3.12 |
| Dependências relevantes | Leitura de `go.mod` / `pyproject.toml` / `requirements*.txt` | gRPC, Kafka, Postgres, Redis, FastAPI |
| Comandos | Alvos do `Makefile`, scripts do `pyproject`, `Taskfile` | `make test`, `make run`, `make lint` |
| Pipeline | Jobs e stages do `.gitlab-ci.yml` | `test`, `deploy-prod` |
| Runtime | `Dockerfile`, manifests de deploy presentes no repo | imagem base, porta exposta |
| Layout | Pastas conhecidas | `cmd/`, `internal/`, `pkg/`, `src/`, `tests/` |

Valores explícitos no `context.yaml` sempre têm precedência sobre a detecção.

**Camadas condicionais:** rules e skills do hub podem declarar no front-matter quando se aplicam, e o `compose` só as inclui quando a condição bate.

```yaml
# areas/pagamentos/skills/mensageria-kafka/SKILL.md (front-matter)
applies_when:
  stack: [go, python]
  deps_any: [github.com/IBM/sarama, confluent-kafka, aiokafka]
```

**Os três níveis de cada arquivo gerado (ex.: `AGENTS.md`)**

1. **Copiado do hub:** padrões globais, da área e da stack.
2. **Preenchido com fatos detectados:** stack, versões, dependências, comandos, pipeline.
3. **Lacuna para a LLM:** propósito do serviço, regras de domínio, fluxos principais, armadilhas. Marcada como `<!-- context:fill id="..." ler="..." instrucoes="..." -->`.

```markdown
## Stack
Go 1.23 · gRPC · Kafka (sarama) · Postgres          ← nível 2

## Como rodar e testar
`make run` · `make test` · `make lint`              ← nível 2

## O que este serviço faz
<!-- context:fill id="proposito" ler="cmd/,internal/handler/,README.md" -->   ← nível 3
```

**Regras:**
- O `compose` reescreve os níveis 1 e 2 a cada execução; o texto do nível 3, depois de preenchido, é preservado (fica entre marcadores `context:fill:start/end` com o mesmo `id`).
- `context plan --json` lista as lacunas abertas do nível 3, com os arquivos a ler e as instruções; é o insumo da skill que guia o agente.
- `context check` falha se restar lacuna obrigatória aberta.

## 7. Workflow: spec-kit da empresa vs PREVC

O dotcontext traz o workflow **PREVC** (Planning, Review, Execution, Validation, Confirmation), com gates de evidência. A empresa já tem um **spec-kit próprio** como workflow padrão. Usar os dois ao mesmo tempo confunde devs e agentes (dois jeitos de planejar, dois lugares de spec), então cada repo terá **um** workflow ativo.

### Opções avaliadas

| | **A. Referenciar (decidido)** | **B. Englobar** | **C. Híbrido** |
|---|---|---|---|
| O que é | O fork só sabe **onde** está o spec-kit e **qual versão** usar; o spec-kit é dono das próprias regras | spec-kit vira parte do fork (templates, comandos, scripts dentro dele) | spec-kit executa, mas o hub gera a constitution e os templates |
| Onde se muda uma regra do spec-kit | Só no repo do spec-kit (1 merge) | No fork (release nova) | No hub/gerador **e** às vezes no spec-kit (2 merges) |
| Acoplamento do fork com as regras do spec-kit | Nenhum: agnóstico | Total | Médio: o gerador precisa conhecer a estrutura do spec-kit |
| Tamanho do fork | Mínimo | Grande | Pequeno/médio |
| Risco principal | Sobreposição de assunto entre rules do hub e constitution | Fork vira produto grande, com dois upstreams | Merges duplicados e adapter frágil |

### Decisão: **A — Referenciar**

O spec-kit evolui no repositório dele, com um merge só, e o fork continua agnóstico às regras dele. Para isso funcionar sem drift, a fronteira de responsabilidades é explícita:

| Dono | Responsável por |
|---|---|
| **Repo do spec-kit** | Workflow (fases, comandos, scripts), templates de spec/plan/tasks, constitution e princípios de processo |
| **context-hub** | Padrões de código (global, área, stack), template de `AGENTS.md`, skills técnicas, contexto do serviço |

**Regra de fronteira:** um assunto tem um único dono. O hub não repete princípios da constitution, e a constitution não repete padrões de código: se precisar, um **referencia** o outro.

Comportamento do fork quando `workflow: speckit`:

1. O `compose` **não** gera nem altera nada do spec-kit. O spec-kit é instalado pelo CLI dele **na máquina do dev** (pastas do Claude, conexões etc. na raiz do usuário), não no repo. O fork só avisa, localmente, se o spec-kit não estiver instalado ou estiver numa versão diferente da do `context.yaml`.
2. O `AGENTS.md` gerado tem uma seção "Workflow" que aponta para o spec-kit (onde fica, versão, comandos de entrada), sem copiar as regras dele.
3. O PREVC fica desligado: as tools `workflow-*` do MCP respondem indicando o spec-kit.
4. O `compose --check` no CI valida só que a referência existe no `context.yaml` e no `AGENTS.md`. Ele não verifica a instalação, porque ela fica na máquina do dev.
5. Os artefatos do spec-kit (`specs/<feature>/...`) podem ser lidos como fonte na detecção de docs desatualizadas (RF-08), sem que o fork dependa do formato interno deles.

> ⚠️ A confirmar: se existem princípios específicos por área que hoje moram na constitution.

## 8. Requisitos funcionais

| ID | Requisito | Prioridade |
|---|---|---|
| RF-01 | Comando `compose`: lê `context.yaml`, baixa o hub na tag informada, aplica as camadas e escreve o `.context/` | Must |
| RF-02 | Gerar `hub.lock` com a versão do hub e o hash de cada arquivo composto | Must |
| RF-03 | Após o `compose`, rodar o `sync`/`export-rules` do upstream para gerar os arquivos de Claude Code, Cursor e Codex | Must |
| RF-04 | Gerar `AGENTS.md` a partir de um template do hub, com seções obrigatórias (visão do serviço, stack, como rodar/testar, padrões, workflow) | Must |
| RF-05 | Quando `workflow: speckit`: referenciar o spec-kit no `AGENTS.md` (onde fica, versão, comandos) e avisar localmente se ele não estiver instalado na máquina na versão do `context.yaml`, sem gerar ou alterar nada do spec-kit | Must |
| RF-06 | Desativar o PREVC quando `workflow: speckit` | Must |
| RF-07 | `compose --check`: retorna código ≠ 0 se o `.context/` estiver diferente do que o hub geraria, se uma rule obrigatória tiver sido removida/editada se o lock estiver atrás da tag do `context.yaml` ou se a referência ao spec-kit estiver ausente | Must |
| RF-08 | Detectar docs desatualizadas: a partir do `docs_map` e do diff do MR, listar docs cujo código mudou e a doc não | Should |
| RF-09 | Skill "atualizar contexto" (via MCP) que guia o agente a atualizar as docs listadas no RF-08 | Should |
| RF-10 | Template de job do GitLab CI (`include:`) que roda `compose --check` e o RF-08, com `allow_failure: true` e saída legível no log do job | Should |
| RF-11 | Comando `init`: cria o `context.yaml` com stack e área já detectadas (6.5), perguntando só o que não conseguir inferir | Should |
| RF-15 | Detectar stack, versão da linguagem, dependências, comandos, jobs de CI, runtime e layout (6.5) e expor como fatos para os templates | Must |
| RF-16 | Inferir a área pelo grupo do GitLab usando `areas/map.yaml` do hub; `context.yaml` sobrescreve | Must |
| RF-17 | Camadas condicionais: incluir rules/skills cujo `applies_when` bate com os fatos detectados | Should |
| RF-18 | Templates com três níveis (copiado, fatos, lacunas `context:fill`); preservar o texto já preenchido entre execuções; `context plan --json` lista as lacunas abertas | Must |
| RF-19 | Skill "preencher contexto" (para Claude Code, Cursor e Codex) que roda `context plan --json`, preenche as lacunas e roda `context check` até passar | Must |
| RF-13 | Pipeline de release do CLI: tag → build → testes → publish no GitLab Package Registry + imagem Docker no Container Registry | Must |
| RF-14 | Pipeline agendado no `context-hub` que, a cada nova tag, abre MR nos repos de serviço inscritos atualizando `hub.version` e rodando `compose` | Should |
| RF-12 | Bootstrap de conteúdo: script/prompt que converte páginas exportadas do Confluence/Notion em rules/skills com front-matter | Could |

## 9. Requisitos não-funcionais

- Node.js ≥ 20 e TypeScript, seguindo o upstream.
- `compose` idempotente: rodar duas vezes sem mudanças no hub não altera nenhum arquivo.
- `compose` em menos de 10 s em um repo típico (sem contar o clone do hub).
- Funciona offline com um hub já em cache.
- Nenhum segredo no hub ou nos arquivos gerados; acesso ao hub pelas credenciais Git que já existem.
- Testes com Jest; fixtures com um repo Go e um repo Python.

## 9.1 Distribuição e instalação (sem publicar na web)

O CLI **não** é publicado no npmjs.com. Tudo fica dentro do GitLab da empresa.

**Canal principal — GitLab Package Registry (npm privado):**
- Pacote com escopo do grupo: `@<grupo>/context`.
- Publicado por um job de CI no repo do fork, disparado por tag (`v1.2.0`), usando `CI_JOB_TOKEN`.
- O dev configura o registry uma vez no `~/.npmrc` (escopo → URL do registry do grupo + token pessoal ou de grupo, com permissão `read_api`).

**Alternativa sem registry (bom para a semana 1):** instalar direto do Git, por exemplo `npm i -g git+ssh://git@gitlab.empresa/plataforma/context-cli.git#v1.2.0`, com script `prepare` fazendo o build.

**Futuro (Could):** binário único por SO (Linux/macOS/Windows) publicado no GitLab Releases, para devs Go/Python não precisarem de Node 20.

### Onde cada coisa fica

| O quê | Onde | Como |
|---|---|---|
| CLI `context` | Máquina do dev (global), como o spec-kit | `npm i -g @<grupo>/context` ou, para um uso só, `npx @<grupo>/context@<versão>` |
| Servidor MCP | Config de cada ferramenta de IA (nível usuário) | `context mcp:install` do upstream, apontando para o CLI instalado |
| `context.yaml`, `.context/`, `hub.lock`, `AGENTS.md`, rules geradas | Cada repositório (versionados) | `context compose` |
| Versão do CLI exigida pelo repo | Cada repositório | Campo `cli_version` no `context.yaml`; o CLI avisa se a versão instalada for incompatível |
| CI | Imagem Docker no GitLab Container Registry + componente/template de CI | `include:` no `.gitlab-ci.yml` |

Os repos são Go/Python: **não** adicionar `package.json` nem `node_modules` neles.

## 10. Conteúdo inicial do hub (piloto)

- `global/`: commits/MR, logging, tratamento de erros, segurança básica, observabilidade, template de `AGENTS.md`.
- `stacks/go/`: layout de projeto, erros, contexto/cancelamento, testes (table-driven), lint (`golangci-lint`).
- `stacks/python/`: layout, tipagem, testes (`pytest`), lint/format (definir: `ruff`?).
- `areas/<área piloto>/`: padrões específicos extraídos do Confluence/Notion + entrevistas com o time.

## 11. Plano

| Semana | Entregas |
|---|---|
| 1 | Estrutura do hub; conteúdo de `global/`, `stacks/go`, `stacks/python` e da área piloto (RF-12 como apoio); acordar a fronteira hub × spec-kit com o dono dele |
| 2 | Fork + RF-01 a RF-06, RF-11, RF-15, RF-16, RF-18 e RF-19; aplicar nos repos piloto |
| 3 | RF-07 a RF-10, RF-17; job no GitLab CI dos repos piloto |
| 4 | Comparar harness score antes/depois, coletar feedback dos devs, ajustar conteúdo e regras |

## 12. Métricas de sucesso

- Harness score dos repos piloto: antes vs depois (meta a definir).
- 100% dos repos piloto passando no `compose --check`.
- Tempo para colocar um repo novo no padrão: meta < 15 min.
- Feedback qualitativo dos devs sobre a qualidade do código gerado pelos agentes.

## 13. Riscos

| Risco | Mitigação |
|---|---|
| Fork diverge do upstream | Fork mínimo, `FORK_CHANGES.md`, rebase mensal |
| Conteúdo genérico demais ("rules que ninguém lê") | Começar com poucas regras, específicas e com exemplos de código; dono por rule |
| Devs editam arquivos gerados | Cabeçalho "não editar" + RF-07 no CI |
| Sobreposição de assunto entre rules do hub e constitution do spec-kit | Fronteira da seção 7 + review cruzado entre os donos ao criar regras novas |
| Critérios do harness score mudam | Template de `AGENTS.md` e rules obrigatórias alinhados com o dono do score |

## 14. Questões em aberto

1. Onde está o repo do spec-kit e quem é o dono? Há princípios por área na constitution?
2. Qual área/time será o piloto?
3. Quais critérios exatos o harness score usa para "aderência ao padrão da área" e "docs desatualizadas"? Precisamos da regra para alinhar RF-07/RF-08.
4. Nome do produto e do pacote interno (registry npm interno?).
5. Regras de lint/format oficiais de Python e Go já existem ou serão definidas no piloto?

## 15. Instruções para a LLM que vai implementar

1. Antes de codar, leia o código do upstream (`@dotcontext/cli`, `@dotcontext/mcp`, `@dotcontext/harness`) e proponha **onde** plugar o `compose` e o adapter de workflow com o menor diff possível. Peça aprovação dessa proposta.
2. Implemente por ordem de ID e prioridade (Must → Should → Could), um RF por MR, cada um com testes.
3. Não altere o comportamento do upstream quando o repo não tiver `context.yaml`.
4. Registre cada alteração em código do upstream em `FORK_CHANGES.md`.
5. Quando algo neste PRD for ambíguo, pare e pergunte em vez de assumir.
