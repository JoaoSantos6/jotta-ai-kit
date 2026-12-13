---
description: Gerencia as skills do projeto jotta-speckit — inventário, lacunas do gate, add, generate, waive e review.
---

# /skills

Argumentos: $ARGUMENTS (vazio = listar | `add <categoria>` | `generate [categoria|--all]` | `waive <categoria> <justificativa>` | `review`)

Base: `.jotta-speckit/skills/` (fonte única; vive SÓ no repo, nunca no home — `sync` ignora este diretório).

- **listar** — rode `bash .jotta-speckit/hooks/on-skills-check.sh` e apresente: inventário do `manifest.json` (categoria, source, status) + lacunas exigidas pela stack.
- **add** — peça ao usuário o documento/convenções existentes, normalize para o template `.jotta-speckit/templates/skill.md` (frontmatter: `category`, `applies_to`, `updated_at`, `source: manual`, `status: approved`), salve como `<categoria>.skill.md` e registre no `manifest.json`.
- **generate** — analise o codebase real (código, configs, testes) e produza a skill como **rascunho** (`source: generated`, `status: draft`). Drafts NÃO valem para o gate até aprovação via `review`. Com `--all`, gere drafts para todas as lacunas de uma vez.
- **waive** — registre a categoria em `waived` no `manifest.json` com a justificativa e data; o gate não perguntará de novo por ela.
- **review** — liste os drafts, mostre cada um ao usuário e, se aprovado, mude `status: approved` no arquivo e no manifest.

Após qualquer mudança, rode o hook novamente e mostre o estado do gate. Lembre: skills aprovadas são exportadas para as superfícies das ferramentas pelo `jotta-speckit sync` (ex.: `.claude/skills/`), sempre a partir da fonte no repo.
