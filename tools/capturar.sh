#!/bin/bash
# Capturas com o renderizador do jogo (Forward+/Vulkan). Sem placa de vídeo, usa Vulkan por software (lavapipe):
# lento, mas com a mesma imagem que o notebook. Uso: tools/capturar.sh <suíte> <pasta> [resolução]
# (instalar o lavapipe uma vez: apt-get install -y mesa-vulkan-drivers)
export GC_QUALITY=${GC_QUALITY:-medio}
cd "$(dirname "$0")/.."
SUITE=${1:?suíte}; SHOTS=${2:?pasta}; RES=${3:-1280x720}
mkdir -p "$SHOTS"
GC_LIMITE=300 tools/limite.sh importar ${GODOT:-godot} --headless --path . --import >/dev/null
export GC_LIMITE=${GC_LIMITE:-600}
LVP=/usr/share/vulkan/icd.d/lvp_icd.json
[ -f "$LVP" ] && [ -z "$GC_GPU" ] && export VK_ICD_FILENAMES=$LVP
tools/limite.sh "captura $SUITE" xvfb-run -a -s "-screen 0 ${RES}x24" ${GODOT:-godot} --rendering-driver vulkan --path . --resolution $RES -- --autotest=$SUITE --shots=$SHOTS
