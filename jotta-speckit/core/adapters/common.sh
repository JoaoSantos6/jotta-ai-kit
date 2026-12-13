#!/usr/bin/env bash
# Funções compartilhadas dos adapters. A regra de ouro: mesclar, nunca sobrescrever
# arquivos do usuário. Arquivos de posse do framework carregam o marcador abaixo.
MARKER="jotta-speckit:managed"
BLOCK_BEGIN="<!-- >>> jotta-speckit >>> NÃO EDITAR: bloco gerenciado, regenerado por 'jotta-speckit sync' -->"
BLOCK_END="<!-- <<< jotta-speckit <<< -->"

# install_managed <src> <dst>
# - dst inexistente          → copia + marcador (posse do framework)
# - dst existente COM marcador → regenera (é nosso)
# - dst existente SEM marcador → não toca; escreve versão com prefixo jotta- ao lado
install_managed() {
  local src="$1" dst="$2" dir base alt
  dir=$(dirname "$dst"); base=$(basename "$dst")
  mkdir -p "$dir"
  if [ -f "$dst" ] && ! grep -q "$MARKER" "$dst"; then
    alt="$dir/jotta-$base"
    cp "$src" "$alt"; printf '\n<!-- %s -->\n' "$MARKER" >> "$alt"
    echo "  ~ preservado $dst (do usuário); instalado como $alt"
  else
    cp "$src" "$dst"; printf '\n<!-- %s -->\n' "$MARKER" >> "$dst"
    echo "  + $dst"
  fi
}

# merge_block <dst> <conteudo_via_arquivo>
# Insere/substitui o bloco delimitado em arquivos compartilhados (AGENTS.md etc.).
merge_block() {
  local dst="$1" content_file="$2" tmp
  mkdir -p "$(dirname "$dst")"
  tmp="${dst}.jotta-tmp"
  if [ -f "$dst" ] && grep -qF "$BLOCK_BEGIN" "$dst"; then
    awk -v b="$BLOCK_BEGIN" -v e="$BLOCK_END" -v f="$content_file" '
      $0==b {print b; while ((getline line < f) > 0) print line; print e; skip=1; next}
      $0==e {skip=0; next}
      !skip {print}' "$dst" > "$tmp" && mv "$tmp" "$dst"
  else
    { [ -f "$dst" ] && cat "$dst"; printf '\n%s\n' "$BLOCK_BEGIN"; cat "$content_file"; printf '%s\n' "$BLOCK_END"; } > "$tmp"
    mv "$tmp" "$dst"
  fi
  echo "  ± bloco jotta-speckit atualizado em $dst"
}

# remove_managed <dir> — usado pelo uninstall: apaga arquivos com marcador e jotta-*
remove_managed() {
  local dir="$1" f
  [ -d "$dir" ] || return 0
  for f in "$dir"/*; do
    [ -f "$f" ] || continue
    if grep -q "$MARKER" "$f" 2>/dev/null || [ "$(basename "$f" | cut -c1-6)" = "jotta-" ]; then
      rm -f "$f"; echo "  - removido $f"
    fi
  done
}
