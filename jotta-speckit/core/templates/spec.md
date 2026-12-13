---
id: SPEC-{{NNN}}
titulo: "{{TITULO}}"
prd: PRD-{{PRD}}
status: rascunho            # rascunho | aprovado | em-execucao | concluido
data: {{DATA}}
dificuldade: medio          # facil | medio | dificil
refatoracao: false
prevc: [P, R, E]
---

# SPEC-{{NNN}} — {{TITULO}}

## [P] Planning

### Objetivo Técnico
<!-- O que será construído, derivado de qual PRD/RF -->

### Escopo
- **Dentro:**
- **Fora:**

### Arquitetura / Design
<!-- Componentes, fluxos, contratos. Se houver mudança arquitetural, referencie a ADR -->

## [R] Review

### Riscos Técnicos
| Risco | Mitigação |
|-------|-----------|
|       |           |

### Dependências
-

### Veredito do Juiz
<!-- Preenchido pelo subagent Juiz após o /to-tasks, antes de qualquer código.
     Avalia esta SPEC + ADR/PRD + todas as TASKs. APPROVED | APPROVED_WITH_SUGGESTIONS | REJECTED -->

## [E] Execution — Plano de Execução

### Divisão em Tarefas
| TASK | Título | Depende de |
|------|--------|------------|
| TASK-{{NNN}}.01 | | — |
| TASK-{{NNN}}.02 | | TASK-{{NNN}}.01 |

### perf_thresholds
<!-- OBRIGATÓRIO para SPECs de nível difícil ou refatoração.
     O hook on-perf-gate lê este bloco. Sem ele, o gate falha por erro de template. -->
```yaml
perf_thresholds:
  p95_ms: null          # ex.: 300
  throughput_rps: null  # ex.: 100
  error_rate_max: null  # ex.: 0.01
```

## [V] Validation (opcional)
<!-- Estratégia de validação global do SPEC -->

## [C] Conclusion (opcional)
<!-- Preenchido ao final: resultado, aprendizados -->
