# PLANO DE TRABALHO EM BLOCOS

Cada item é um "prompt" (fazer, testar, commit). Desde 2026-12-10 o trabalho é por **bloco inteiro**: todos os
prompts do bloco em sequência e o resultado mostrado no fim do bloco. Ordem pensada para ter algo **jogável
cedo** (herói andando no vilarejo) e depois crescer fase por fase.

## Bloco 0 — Base técnica
- **0.1** Projeto Godot, ferramentas de teste com limite de 10 min, documentos (CLAUDE, REGRAS, GAME_DESIGN, STATUS). ✅
- **0.2** Configurações herdadas do ENERGIA ZERO: 30 FPS/F4, presets Baixo/Médio/Alto com FSR, volumes,
  controle de PS5 e teclado; menu principal provisório (Novo jogo, Continuar, Configurações, Sair). ✅
- **0.3** Preparar os modelos: reduzir TODOS os 100+ modelos enviados (heróis ~30 mil, criaturas 15–30 mil, NPCs ✅
  10–15 mil, texturas 1024) e guardar no repositório — os originais só existem neste servidor temporário.

## Bloco 1 — Primeiro herói jogável
- **1.1** Esqueleto e pesos do `guerreiro_6` (Cavaleiro) com o método da LUMA; andar/correr do Mixamo; teste de poses. ✅
- **1.2** Controle em 3ª pessoa: câmera que não atravessa paredes, andar, correr, esquiva, vida e estamina,
  lanterna (recurso limitado), ataque corpo a corpo. ✅
- **1.3** Tela de escolha de herói (10 cartas; os ainda não montados aparecem "em breve"). ✅

## Bloco 2 — Fase 1: Vilarejo (base)
- **2.1** Cenário do vilarejo pela referência (casas de enxaimel, igreja, poço, feira, moinho) + **autocrítica**. ✅
- **2.2** NPCs no vilarejo (os de braços abertos andam; os outros em pose), conversas e quadro de missões. ✅
- **2.3** Luta de treino com os bandidos (combate básico, inimigo simples). ✅
- **2.4** Clima por visita: dia → entardecer → noite → noite de maldição (+ autocrítica de cada clima). ✅

## Bloco 3 — Fase 2: Floresta
- **3.1** Cenário pela referência + autocrítica. ✅ **3.2** Inimigos comuns (duendes, aranhas, monstros). ✅
- **3.3** Fada guia (companheira), gigante de quem fugir (`minotauro_3`), troll da ponte, rainha-aranha. ✅
- **3.4** Chefe: Druida Corrompido. ✅ (Bloco 3 completo)

## Bloco 4 — Fase 3: Cabana
- **4.1** Cenário pela referência + autocrítica. ✅ **4.2** Fantasmas, sustos e zumbis. ✅ **4.3** Chefe: Bruxa. ✅ (Bloco 4 completo)

## Bloco 5 — Fase 4: Pirâmide
- **5.1** Acampamento do Feiticeiro (por fora) + titã. ✅ **5.2** Túmulo (múmias, esqueletos, armadilhas) + autocrítica
  com a sala do trono. ✅ **5.3** Feiticeiro sem Cabeça. ✅ **5.4** Anúbis (chefe final) e final no vilarejo ensolarado. ✅ (Bloco 5 completo)

## Bloco 6 — Os outros 8 heróis
- **6.1** `elfa_4` (arqueira) e `Elfo` (mago). ✅ **6.2** os outros 6, cada um com ataque e poder próprios. ✅ (Bloco 6 completo)

## Bloco 7 — História, cenas e som
- **7.1** Cenas (abertura, voltas ao vilarejo, chefes, final). ✅ **7.2** Dublagem local (Kokoro) de todas as falas. ✅
- **7.3** Músicas, ambiente por fase e efeitos (CC0). ✅ (Bloco 7 completo)

## Bloco V — Vilarejo explorável (pedido do usuário, antes do Bloco 8)
- **V.1** Portas que levam para dentro + Taverna (balcão, lareira, mezanino, moradores lá dentro). ✅
- **V.2** Igreja por dentro (nave, bancos, altar, vitrais). ✅ **V.3** Casas dos moradores (sala, quarto, cozinha, banheiro). ✅ (Bloco V completo)

## Bloco 8 — Acabamento e entrega
- **8.1** Teste rápido e testes de percurso de todas as fases; dificuldades. ✅ **8.2** Otimização final. ✅
- **8.3** Executável (.7z em volumes de 380 MB) + LEIAME. ✅ (Bloco 8 completo)
