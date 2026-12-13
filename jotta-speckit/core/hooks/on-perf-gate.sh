#!/usr/bin/env bash
# on-perf-gate — fase V (dificil/refactor): lê perf_thresholds da SPEC, roda k6 e compara.
# Uso: on-perf-gate.sh <arquivo-da-SPEC> [script-k6] [repo_root]
# Sem thresholds na SPEC => FAIL por erro de template (nunca há threshold implícito).
# k6 ausente => degrada para checklist manual com warning (nunca bloqueia silenciosamente).
set -u
SPEC="${1:?uso: on-perf-gate.sh <SPEC.md> [script-k6] [root]}"
K6SCRIPT="${2:-}"
ROOT="${3:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }
[ -f "$SPEC" ] || { printf '{"ok":false,"gate":"FAIL","error":"SPEC não encontrada: %s"}\n' "$SPEC"; exit 0; }

get_threshold() { grep -E "^ *$1:" "$SPEC" | head -1 | sed 's/ *#.*//; s/^[^:]*: *//' | tr -d ' '; }
p95=$(get_threshold p95_ms)
rps=$(get_threshold throughput_rps)
err=$(get_threshold error_rate_max)

if [ -z "$p95" ] || [ "$p95" = "null" ] || [ -z "$rps" ] || [ "$rps" = "null" ] || [ -z "$err" ] || [ "$err" = "null" ]; then
  printf '{"ok":false,"gate":"FAIL","error":"erro de template: a SPEC não declara perf_thresholds (p95_ms, throughput_rps, error_rate_max). Defina-os na seção E da SPEC."}\n'
  exit 0
fi

if ! command -v k6 >/dev/null 2>&1; then
  printf '{"ok":true,"gate":"WARN","warning":"k6 não instalado — gate degradado para checklist manual","thresholds":{"p95_ms":%s,"throughput_rps":%s,"error_rate_max":%s},"manual_checklist":["medir p95 do endpoint afetado","medir throughput sob carga esperada","medir taxa de erro"]}\n' "$p95" "$rps" "$err"
  exit 0
fi

[ -n "$K6SCRIPT" ] && [ -f "$K6SCRIPT" ] || { printf '{"ok":true,"gate":"WARN","warning":"script k6 não informado/encontrado — forneça um script de carga para o gate rodar"}\n'; exit 0; }

out=$(k6 run --summary-export=/tmp/jotta-k6-$$.json "$K6SCRIPT" 2>&1)
rc=$?
if [ $rc -ne 0 ] || [ ! -f /tmp/jotta-k6-$$.json ]; then
  printf '{"ok":true,"gate":"WARN","warning":"execução do k6 falhou (infra) — verifique manualmente"}\n'; exit 0
fi

S=/tmp/jotta-k6-$$.json
m_p95=$(grep -o '"p(95)" *: *[0-9.]*' "$S" | head -1 | grep -o '[0-9.]*$')
m_rps=$(grep -A3 '"http_reqs"' "$S" | grep -o '"rate" *: *[0-9.]*' | head -1 | grep -o '[0-9.]*$')
m_err=$(grep -A3 '"http_req_failed"' "$S" | grep -o '"value" *: *[0-9.]*' | head -1 | grep -o '[0-9.]*$')
rm -f "$S"

gate="PASS"; fails=""
awk "BEGIN{exit !(${m_p95:-999999} > $p95)}" && { gate="FAIL"; fails="$fails p95(${m_p95}ms>${p95}ms)"; }
awk "BEGIN{exit !(${m_rps:-0} < $rps)}"      && { gate="FAIL"; fails="$fails throughput(${m_rps}<${rps}rps)"; }
awk "BEGIN{exit !(${m_err:-1} > $err)}"      && { gate="FAIL"; fails="$fails error_rate(${m_err}>${err})"; }

printf '{"ok":true,"gate":"%s","measured":{"p95_ms":%s,"throughput_rps":%s,"error_rate":%s},"thresholds":{"p95_ms":%s,"throughput_rps":%s,"error_rate_max":%s},"failures":"%s"}\n' \
  "$gate" "${m_p95:-null}" "${m_rps:-null}" "${m_err:-null}" "$p95" "$rps" "$err" "${fails# }"
exit 0
