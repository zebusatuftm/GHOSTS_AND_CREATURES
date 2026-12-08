#!/bin/bash
# Executa um comando com TEMPO LIMITE (padrão 10 min = 600 s; mude com GC_LIMITE=<segundos>).
# - Mostra a saída do jogo em tempo real (sem as mensagens de áudio do servidor).
# - Se o script de teste não carregar (erro de sintaxe), encerra na hora: sem isso o jogo ficaria parado no menu.
# - Se passar do limite, encerra o jogo e todos os processos filhos (Xvfb incluso) e informa o erro.
# Uso (pelas outras ferramentas): tools/limite.sh "<rótulo>" <comando...>
# Códigos de saída: o do comando; 124 = tempo limite; 125 = script de teste com erro.
ROT=$1; shift
LIM=${GC_LIMITE:-600}
LOG=$(mktemp)
FILTRO="ALSA lib|audio_driver_alsa|All audio drivers failed|dummy driver|init_output_device|servers/audio_server"
setsid "$@" > "$LOG" 2>&1 &
PID=$!
tail -n +1 -f --pid=$PID "$LOG" 2>/dev/null | grep --line-buffered -vE "$FILTRO" &
TAILPID=$!
T0=$SECONDS; RC=""
encerra() { kill -TERM -- -$PID 2>/dev/null; sleep 5; kill -KILL -- -$PID 2>/dev/null; }
while kill -0 $PID 2>/dev/null; do
  if (( SECONDS - T0 >= LIM )); then
    encerra; RC=124
    echo "ERRO: TEMPO LIMITE — \"$ROT\" não terminou em $((LIM / 60)) min e foi encerrado (últimas linhas acima)."
    break
  fi
  if grep -qE 'Failed to load script "res://scripts/tests/|Parse Error' "$LOG"; then
    encerra; RC=125
    echo "ERRO: o script de teste não carregou (erro de sintaxe) — \"$ROT\" encerrado:"
    grep -E "SCRIPT ERROR|Parse Error" "$LOG" | head -5
    break
  fi
  sleep 2
done
if [ -z "$RC" ]; then wait $PID; RC=$?; fi
sleep 1; kill $TAILPID 2>/dev/null; wait $TAILPID 2>/dev/null
echo "[limite] \"$ROT\": $((SECONDS - T0)) s, código $RC"
rm -f "$LOG"
exit $RC
