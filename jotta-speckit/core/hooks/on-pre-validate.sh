#!/usr/bin/env bash
# on-pre-validate — roda lint, typecheck e testes; devolve resultado estruturado para o QA.
# Uso: on-pre-validate.sh [repo_root]
set -u
ROOT="${1:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }

run_step() { # nome, comando... → "nome":"pass|fail|skip"
  local name="$1"; shift
  if "$@" >/tmp/jotta-prevalidate-$$.log 2>&1; then echo "\"$name\":\"pass\"";
  else echo "\"$name\":\"fail\""; fi
}

lint="\"lint\":\"skip\""; type="\"typecheck\":\"skip\""; test="\"tests\":\"skip\""

if [ -f package.json ] && command -v npm >/dev/null 2>&1; then
  grep -q '"lint"'      package.json && lint=$(run_step lint npm run lint --silent)
  grep -q '"typecheck"' package.json && type=$(run_step typecheck npm run typecheck --silent)
  grep -q '"test"'      package.json && test=$(run_step tests npm test --silent)
elif [ -f go.mod ] && command -v go >/dev/null 2>&1; then
  type=$(run_step typecheck go build ./...)
  test=$(run_step tests go test ./...)
elif [ -f Cargo.toml ] && command -v cargo >/dev/null 2>&1; then
  type=$(run_step typecheck cargo check --quiet)
  test=$(run_step tests cargo test --quiet)
elif { [ -f pyproject.toml ] || [ -f requirements.txt ]; } && command -v python >/dev/null 2>&1; then
  command -v pytest >/dev/null 2>&1 && test=$(run_step tests pytest -q)
fi

tail_log=$(tail -n 15 /tmp/jotta-prevalidate-$$.log 2>/dev/null | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' '|')
rm -f /tmp/jotta-prevalidate-$$.log
printf '{"ok":true,%s,%s,%s,"last_output":"%s"}\n' "$lint" "$type" "$test" "$tail_log"
exit 0
