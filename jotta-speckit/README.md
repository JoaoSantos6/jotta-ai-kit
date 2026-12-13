# jotta-speckit

Framework próprio de **Spec-Driven Development (SDD)** com metodologia **PREVC** (Planning, Review, Execution, Validation, Conclusion), três pilares:

1. **Subagents especializados** — o Juiz avalia o plano (uma vez, antes do código) e o QA valida cada TASK, ambos com contexto isolado;
2. **Cadeia documental completa** — ADR → PRD → SPEC → TASKs, com controle de tarefa atual/próxima;
3. **Workflow adaptativo** — classificação fácil/médio/difícil roteia fases, documentos e gates.

Funciona em **Claude Code, Cursor e Codex**. Windows é suportado via **Git Bash ou WSL**.

## Instalação

Requisitos: **bash + git**. No Windows, use **Git Bash** (vem com o [Git for Windows](https://git-scm.com/download/win)) ou **WSL** — veja [Windows](#windows).

```bash
# Global (todos os projetos da máquina)
curl -fsSL https://raw.githubusercontent.com/JoaoSantos6/jotta-ai-kit/master/jotta-speckit/install.sh | bash

# Por repositório: rode DE DENTRO do repo alvo, apontando para o install.sh do jotta-speckit
cd /caminho/do/meu-repo
bash /caminho/do/jotta-ai-kit/jotta-speckit/install.sh --local

# Escolher ferramentas / simular
bash /caminho/do/jotta-ai-kit/jotta-speckit/install.sh --tools=claude,cursor --dry-run
```

A instalação global escreve o **motor** em `~/.jotta-speckit/` (core atualizável + user preservado) e as **superfícies** nas pastas globais das ferramentas (`~/.claude/`, `~/.cursor/`, `~/.codex/`). A instalação local materializa tudo no repo — o projeto nunca depende do home em runtime. O `--local` sempre usa o `core/` do `install.sh` que você executou, mesmo que exista uma instalação global antiga.

> As pastas `.claude/`, `.cursor/` e `.codex/` pertencem às ferramentas; o jotta-speckit apenas deposita e mantém seus arquivos lá (prefixados/demarcados), nunca o contrário.

### Windows

1. **Abra o terminal "Git Bash"** (menu Iniciar → Git Bash). PowerShell e CMD **não** executam `install.sh`.
2. Navegue até o repo alvo. Discos viram `/c/`, `/d/`… e caminhos com espaço ou acento vão **entre aspas**:
   ```bash
   cd "/c/Users/Fulano/Documents/meu-repo"
   bash "/c/Users/Fulano/Documents/jotta-ai-kit/jotta-speckit/install.sh" --local
   ```
3. Confira: devem existir `.jotta-speckit/`, `.claude/`, `.cursor/`, `.codex/` e o bloco jotta-speckit no `AGENTS.md`.

Preferindo ficar no PowerShell, chame o bash do Git explicitamente (de dentro do repo alvo):

```powershell
& "C:\Program Files\Git\bin\bash.exe" "/c/Users/Fulano/Documents/jotta-ai-kit/jotta-speckit/install.sh" --local
```

| Sintoma | Causa | Solução |
|---------|-------|---------|
| `$'\r': command not found` ou `set: -: invalid option` | scripts com fim de linha CRLF (`core.autocrlf=true`) | o `.gitattributes` força LF; num clone antigo rode `git add --renormalize . && git checkout -- .` ou clone de novo |
| `❌ Ambiente incompatível` | script executado fora do Git Bash/WSL | abra o Git Bash (passo 1) |
| `No such file or directory` em `./install.sh` | rodou `./install.sh` dentro do repo alvo, onde ele não existe | use o caminho completo do `install.sh` do jotta-speckit |
| comandos novos (ex.: `/to-tasks`) não aparecem | instalação antiga | rode o `--local` de novo, ou `jotta-speckit update` + `jotta-speckit sync .` na global |
| `jotta-speckit: command not found` após instalação global | PATH só é recarregado em terminal novo | feche e reabra o Git Bash (o PATH vai no `~/.bash_profile`) |

## CLI

| Comando | Ação |
|---------|------|
| `jotta-speckit init` | Inicializa `.jotta-speckit/` no repo + superfícies das ferramentas |
| `jotta-speckit sync <path\|--all>` | Regenera só os arquivos de posse do framework (ignora `skills/`, `docs/`, `state/`) |
| `jotta-speckit update` | Atualiza `core/`; `user/` é preservado integralmente |
| `jotta-speckit doctor` | Valida PATH, git/node/k6 e integridade do core |
| `jotta-speckit uninstall` | Remove o motor e os arquivos `jotta-*` das ferramentas |

## Comandos na ferramenta de IA

`/plan` `/to-tasks` `/execute` `/qa` `/judge` `/grill` `/status` `/next` `/adr` `/skills`

- `/plan <demanda>` — gate de skills → classificação de dificuldade → grilling (se ambíguo) → cadeia documental;
- `/to-tasks [SPEC]` — quebra a SPEC em TASKs numeradas (fatias verticais), cada uma com dependências e critérios de aceite que definem quando está entregue; valida a quebra com o usuário antes de gravar;
- `/execute` — age conforme o estágio do `workflow.json`; sem workflow ativo, comporta-se como init;
- `/judge` — avalia a cadeia documental (SPEC + ADR/PRD + TASKs) uma única vez, antes do desenvolvimento; `REJECTED` bloqueia o início da execução;
- `/next` — avança para a próxima TASK; bloqueado se gates pendentes (QA `FAIL`, perf/segurança).

## Workflow adaptativo

| Nível | Fases PREVC | Docs | Agents | Gates |
|-------|-------------|------|--------|-------|
| Fácil | E→V | 1 TASK | QA leve | Testes |
| Médio | P→E→V→C | SPEC + TASKs | Juiz (plano) + QA | Juiz APPROVED antes do código; QA PASS por TASK |
| Difícil | P→R→E→V→C | ADR + PRD + SPEC + TASKs | Griller + Juiz (plano) + QA completo | Juiz APPROVED antes do código; QA PASS + perf (k6) + segurança por TASK |

Refatorações são sempre ≥ médio e ativam perf/segurança. Os thresholds de performance são declarados **por SPEC** (seção E); sem eles, o gate falha por erro de template.

## Hooks determinísticos

Princípio: **a LLM decide, os hooks executam e medem.** Todos retornam JSON compacto e degradam graciosamente (falha de infra vira warning).

`on-plan-start` · `on-task-start` · `on-pre-validate` · `on-task-complete` · `on-doc-create` · `on-difficulty-check` · `on-skills-check` · `on-perf-gate`

## Gate de skills (por projeto)

Antes de qualquer planejamento, o hook `on-skills-check` detecta a stack e exige skills por categoria (`lang-*`, `architecture`, `backend`, `frontend`, `testing`, `security`). Lacunas pausam o workflow com três saídas: **add** (doc próprio), **generate** (draft a partir do codebase, aprovado via `/skills review`) ou **waive** (dispensa justificada). Skills vivem **só no repo** (`.jotta-speckit/skills/`) — nunca são sincronizadas entre projetos.

## Estrutura no repo

```
.jotta-speckit/
├── memory/constitution.md      # Princípios imutáveis
├── docs/{adr,prd,spec,tasks}/  # Cadeia documental (PREVC, ≥2 etapas por arquivo)
├── state/{workflow.json,tasks-board.md}
├── agents/  skills/  hooks/  templates/
```

O estado (`state/`) vive exclusivamente no repo, versionado no git do projeto — o home guarda ferramenta, não trabalho.
