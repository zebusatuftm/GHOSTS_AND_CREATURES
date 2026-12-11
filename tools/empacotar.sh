#!/bin/bash
# 8.3 — exporta o jogo para Windows e monta o pacote .7z em volumes de 380 MB (build/), com LEIAME e créditos.
# Precisa dos modelos de exportação do Godot 4.3 (só o de Windows) em ~/.local/share/godot/export_templates/4.3.stable
# e do 7-Zip (p7zip-full). Uso: tools/empacotar.sh
set -e
cd "$(dirname "$0")/.."
NOME=GhostsAndCreatures; VER=v1.0
rm -rf build/$NOME build/${NOME}_${VER}_Windows.7z.*; mkdir -p build/$NOME
GC_LIMITE=600 tools/limite.sh exportar ${GODOT:-godot} --headless --path . --export-release "Windows Desktop" build/$NOME/$NOME.exe
cp tools/pacote/LEIAME.txt build/$NOME/LEIAME.txt
cp CREDITOS_ASSETS.md build/$NOME/CREDITOS_ASSETS.txt
# texto do Windows com quebra de linha CRLF
for f in build/$NOME/*.txt; do sed -i 's/\r\?$/\r/' "$f"; done
(cd build && 7z a -t7z -mx=7 -v380m ${NOME}_${VER}_Windows.7z $NOME >/dev/null)
ls -la build/${NOME}_${VER}_Windows.7z.*
