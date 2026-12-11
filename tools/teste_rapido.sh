#!/bin/bash
# Teste rápido (1-2 min): abre todas as fases, confere o herói no chão e o desempenho (chamadas de desenho e
# primitivas) contra o limite do preset. Falha se algum teste falhar ou se aparecer erro de script.
# Uso: tools/teste_rapido.sh            (preset Baixo)   |   GC_QUALITY=medio tools/teste_rapido.sh
cd "$(dirname "$0")/.."
SAIDA=$(mktemp); tools/run_tests.sh rapido 2>&1 | tee "$SAIDA"; COD=${PIPESTATUS[0]}
if grep -q "SCRIPT ERROR\\|Parse Error" "$SAIDA"; then echo "TESTE RÁPIDO: ERRO DE SCRIPT"; COD=1; fi
grep -q "RESULTADO: .*, 0 falhas" "$SAIDA" || COD=1
[ $COD -eq 0 ] && echo "TESTE RÁPIDO: OK" || echo "TESTE RÁPIDO: FALHOU"
rm -f "$SAIDA"; exit $COD
