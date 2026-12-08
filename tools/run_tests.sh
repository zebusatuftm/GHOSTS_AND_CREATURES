#!/bin/bash
# Executa os testes automatizados com renderização (Xvfb + OpenGL). Uso: tools/run_tests.sh <suite> [pasta_capturas]
# A renderização aqui é por software (sem GPU): por padrão os testes rodam com qualidade "baixo" (GC_QUALITY)
# para manter o ritmo de quadros; use GC_QUALITY=medio ou alto para capturas com o acabamento visual completo.
export GC_QUALITY=${GC_QUALITY:-baixo}
cd "$(dirname "$0")/.."
SUITE=${1:-all}; SHOTS=${2:-}
GC_LIMITE=300 tools/limite.sh importar ${GODOT:-godot} --headless --path . --import >/dev/null
ARGS="--autotest=$SUITE"; [ -n "$SHOTS" ] && mkdir -p "$SHOTS" && ARGS="$ARGS --shots=$SHOTS"
# tempo limite de 10 min por execução (tools/limite.sh); o jogo também tem um limite interno (GC_LIMITE)
export GC_LIMITE=${GC_LIMITE:-600}
RES=${GC_RES:-640x360}   # resolução baixa: testes de gameplay ficam 2x mais rápidos (capturas e medição seguem em 1280x720)
tools/limite.sh "teste $SUITE" xvfb-run -a -s "-screen 0 ${RES}x24" ${GODOT:-godot} --rendering-driver opengl3 --path . --resolution $RES -- $ARGS
