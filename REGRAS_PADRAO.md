# REGRAS PADRÃO — GHOSTS AND CREATURES

## Trabalho
- O usuário não programa: todo o trabalho técnico é do Claude. Explicações curtas e simples, em português.
- Trabalho por **blocos inteiros**: todos os prompts do bloco em sequência; no fim do bloco, mostrar o resultado
  (capturas, autocríticas, testes) e seguir para o próximo bloco.
- Commit + push antes e depois de cada etapa. `STATUS.md` atualizado ao fim de cada tarefa.
- Honestidade nos resultados: dizer o que não deu para testar aqui (FPS real, som, controle físico).

## Autocrítica visual (toda tarefa de cenário ou de personagem)
1. Capturar o jogo com a câmera no mesmo enquadramento da imagem de referência (`referencias/`).
2. Montar a comparação **lado a lado** (referência × jogo) em `docs/capturas/`.
3. Escrever a autocrítica, item por item: **composição** (o que está onde), **luz** (cor, direção, contraste,
   escuridão), **cor/paleta**, **materiais e texturas**, **objetos que faltam ou sobram**, **clima** (neblina,
   partículas) e **sensação** (dá medo? parece o lugar?). Dar uma nota de 0 a 10 de semelhança.
4. Corrigir o que for possível dentro do orçamento de desempenho e repetir a captura. Mostrar ao usuário a última
   comparação + a autocrítica + o que ficou de fora e por quê.

## Tempo limite
Todo teste, captura e medição: **10 minutos** (`tools/limite.sh`). Estourou: encerrar, investigar e informar.

## Testes
- `tools/run_tests.sh <suíte> [pasta_capturas]` — suítes automáticas (renderização por software, 640×360;
  `GC_RES=1280x720` para capturas).
- **Teste rápido**: `tools/teste_rapido.sh` (~30 s): abre todas as fases (vilarejo dia/noite, igreja por dentro,
  floresta, cabana, pirâmide fora e túmulo), confere o herói no chão e mede chamadas de desenho e primitivas contra
  o limite do preset (`GC_QUALITY=medio tools/teste_rapido.sh` para o Médio). Rodar depois de toda mudança.
- **Percurso**: `tools/run_tests.sh percurso` (`GC_FASES=vilarejo,floresta` escolhe as fases): o herói anda sozinho
  pelos caminhos de cada fase (rotas achadas por A* no vilarejo) e acusa onde fica preso.
- **Dificuldade**: `tools/run_tests.sh dificuldade` confere Fácil/Normal/Difícil.
- **Executável**: `tools/empacotar.sh` (Windows, `.7z` em volumes de 380 MB em `build/`). Depois de exportar, testar
  o `.pck` fora do projeto (`godot --main-pack build/GhostsAndCreatures/GhostsAndCreatures.pck -- --autotest=rapido`).
- **Perfil de desempenho**: `tools/run_tests.sh perfil` mostra o que pesa em cada fase (custo de cada grupo de
  objetos e da sombra do sol). Morador novo: gerar a versão leve com `tools/modelos/lod.py` (ver `lod.gd`) e conferir
  com `tools/run_tests.sh lod <pasta>` (perto × longe).

## Desempenho (notebook i5-1334U + Iris Xe)
- 30 FPS com sincronia vertical (F4 → 60); preset Médio com FSR; FPS mínimo em menus (20) e fora de foco (5).
- Sem iluminação global em tempo real; sombras só na luz principal; FXAA; neblina e escuridão escondem distância.
- Personagens reduzidos: heróis ~30 mil triângulos, criaturas 15–30 mil, chefes até ~50 mil, NPCs 10–15 mil.
- Este servidor não tem placa de vídeo: aqui valem as contagens (chamadas de desenho e primitivas), não o FPS.
