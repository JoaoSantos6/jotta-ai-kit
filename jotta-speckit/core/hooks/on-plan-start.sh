#!/usr/bin/env bash
# on-plan-start — coleta estrutura do repo, stack e testes e injeta resumo compacto (JSON).
# Uso: on-plan-start.sh [repo_root]
# Princípio: a LLM decide, os hooks executam. Falha de infra vira warning, nunca trava.
set -u
ROOT="${1:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }

json_escape() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' '; }

# Diretórios de topo (ignora ruído)
dirs=$(ls -d */ 2>/dev/null | grep -Ev '^(node_modules|\.git|dist|build|target|vendor|__pycache__)/' | tr -d '/' | head -20 | paste -sd, -)

# Manifests → stack
stack=""
[ -f package.json ]     && stack="$stack,node"
[ -f tsconfig.json ]    && stack="$stack,typescript"
[ -f go.mod ]           && stack="$stack,go"
[ -f pom.xml ]          && stack="$stack,java-maven"
[ -f build.gradle ] || [ -f build.gradle.kts ] && stack="$stack,java-gradle"
[ -f Cargo.toml ]       && stack="$stack,rust"
[ -f pyproject.toml ] || [ -f requirements.txt ] && stack="$stack,python"
[ -f composer.json ]    && stack="$stack,php"
[ -f Gemfile ]          && stack="$stack,ruby"
stack="${stack#,}"

# Testes existentes
tests=""
for d in test tests spec __tests__ src/test; do [ -d "$d" ] && tests="$tests,$d"; done
[ -f package.json ] && grep -q '"test"' package.json 2>/dev/null && tests="$tests,npm-test-script"
tests="${tests#,}"

branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "no-git")
files_count=$(git ls-files 2>/dev/null | wc -l | tr -d ' ')

printf '{"ok":true,"branch":"%s","tracked_files":%s,"top_dirs":"%s","stack":"%s","tests":"%s"}\n' \
  "$(json_escape "$branch")" "${files_count:-0}" "$(json_escape "$dirs")" \
  "$(json_escape "$stack")" "$(json_escape "$tests")"
exit 0
