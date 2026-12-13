---
description: Inicia o planejamento jotta-speckit — gate de skills, classificação de dificuldade, grilling se ambíguo e geração da cadeia documental conforme o nível.
---

# /plan — Planejamento de demanda

Demanda do usuário: $ARGUMENTS

Siga EXATAMENTE esta sequência:

## 1. Gate de skills (bloqueante)
Rode `bash .jotta-speckit/hooks/on-skills-check.sh`. Se `pause: true`, **pare aqui**: apresente as lacunas e ofereça, por categoria: **add** (usuário fornece doc), **generate** (você cria draft a partir do codebase) ou **waive** (dispensa com justificativa registrada no manifest). Nada avança com lacunas em categorias exigidas.

## 2. Contexto do repo
Rode `bash .jotta-speckit/hooks/on-plan-start.sh` e use o JSON como contexto compacto (não faça dumps do repo).

## 3. Detecção de ambiguidade
Se a demanda for vaga, tiver múltiplas interpretações ou faltar informação: ative o agente **jotta-griller** (proibido assumir premissas; máx. 5 perguntas por rodada; pausa até resposta; registre P&R na seção P do documento).

## 4. Classificação de dificuldade
Rode `bash .jotta-speckit/hooks/on-difficulty-check.sh` e proponha o nível (fácil/médio/difícil) com base no score. **Refatoração é sempre ≥ médio.** O usuário pode sobrescrever. Se `adr_required: true`, ADR é obrigatória mesmo em nível médio.

## 5. Cadeia documental (via hook `on-doc-create.sh`)
| Nível | Gerar |
|-------|-------|
| Fácil | 1 TASK direta (E→V) |
| Médio | SPEC + TASKs (P→E→V→C) |
| Difícil | ADR + PRD + SPEC + TASKs (P→R→E→V→C) — a SPEC DEVE declarar `perf_thresholds` |

Preencha as etapas PREVC mínimas de cada documento (ADR: P+C; PRD: P+R; SPEC: P+R+E; TASK: E+V).

Nos níveis médio e difícil, as TASKs são geradas seguindo `/to-tasks <SPEC>` (fatias verticais, dependências e critérios de aceite aprovados pelo usuário) — não as escreva por fora desse fluxo.

## 6. Juiz do plano (médio/difícil)
Com a cadeia documental e as TASKs prontas, rode o **`/judge`**: o Juiz avalia SPEC + ADR/PRD + TASKs com contexto isolado, uma única vez. `REJECTED` ⇒ corrija os documentos e rode de novo. Nível fácil pula esta etapa.

## 7. Estado
Atualize `state/tasks-board.md` (atual/próxima/backlog) e, **só após a aprovação do Juiz** (ou direto, no nível fácil), rode `bash .jotta-speckit/hooks/on-task-start.sh <TASK> <slug> [next] [nivel]` para a primeira TASK.

Ao final, mostre um resumo: nível, documentos criados, veredito do Juiz, tarefa atual e próxima.
