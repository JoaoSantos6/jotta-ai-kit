#!/usr/bin/env bash
# on-skills-check — gate de skills (RF-10): detecta stack, compara com skills/manifest.json
# e retorna lacunas em JSON. Lacuna em categoria exigida => "pause": true.
# Uso: on-skills-check.sh [repo_root]
set -u
ROOT="${1:-.}"
cd "$ROOT" 2>/dev/null || { echo '{"ok":false,"warning":"repo_root inacessível"}'; exit 0; }

MANIFEST=".jotta-speckit/skills/manifest.json"

# 1) Categorias exigidas conforme stack detectada
req="architecture testing"
langs=""
[ -f package.json ]  && langs="$langs lang-javascript"
[ -f tsconfig.json ] && langs="lang-typescript $(printf '%s' "$langs" | sed 's/lang-javascript//')"
[ -f go.mod ]        && langs="$langs lang-go"
[ -f pom.xml ] || [ -f build.gradle ] && langs="$langs lang-java"
[ -f Cargo.toml ]    && langs="$langs lang-rust"
[ -f pyproject.toml ] || [ -f requirements.txt ] && langs="$langs lang-python"
[ -f composer.json ] && langs="$langs lang-php"
[ -f Gemfile ]       && langs="$langs lang-ruby"
req="$req $langs"

# backend: sinais de server-side
if ls src/server server api backend cmd controllers routes 2>/dev/null | grep -q . \
   || grep -Eq '"(express|fastify|koa|nestjs|@nestjs/core)"' package.json 2>/dev/null; then
  req="$req backend"
fi
# frontend: sinais de UI
if [ -d public ] || [ -d src/components ] || [ -d src/pages ] || ls ./*.html src/*.html 2>/dev/null | grep -q . \
   || grep -Eq '"(react|vue|svelte|angular|next|nuxt)"' package.json 2>/dev/null; then
  req="$req frontend"
fi
# security: paths sensíveis presentes no repo
if git ls-files 2>/dev/null | grep -Eiq 'auth|payment|billing|checkout'; then
  req="$req security"
fi

# 2) Inventário existente (skills válidas ou dispensadas)
have=""
if [ -f "$MANIFEST" ]; then
  have=$(grep -o '"category" *: *"[^"]*"' "$MANIFEST" | sed 's/.*: *"//; s/"//')
  have="$have $(grep -o '"waived" *: *\[[^]]*\]' "$MANIFEST" | grep -o '"[a-z-]*"' | tr -d '"' | grep -v waived || true)"
fi

# 3) Lacunas
gaps=""
for cat in $req; do
  [ -z "$cat" ] && continue
  printf '%s\n' $have | grep -qx "$cat" || gaps="$gaps,\"$cat\""
done
gaps="${gaps#,}"

pause=$([ -n "$gaps" ] && echo true || echo false)
req_json=$(printf '%s\n' $req | sed 's/^/"/; s/$/"/' | paste -sd, -)
printf '{"ok":true,"required":[%s],"gaps":[%s],"pause":%s,"actions":"add | generate | waive (via /skills)"}\n' \
  "$req_json" "$gaps" "$pause"
exit 0
