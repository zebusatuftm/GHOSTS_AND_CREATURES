# STATUS — Ghosts and Creatures

## FEITO
- 2026-12-08 — Idealização: 9 heróis, 22 NPCs (6 casais), 58 criaturas, 4 fases (Vilarejo → Floresta → Cabana →
  Pirâmide), Anúbis chefe final, Feiticeiro sem Cabeça seu servo; referências visuais das 4 fases.
- 2026-12-08 — **Prompt 0.1**: projeto Godot 4.3 (Forward+, 30 FPS), cena principal provisória, autotest `base`
  (3/3 OK), ferramentas `limite.sh` e `run_tests.sh`, documentos `CLAUDE.md`, `REGRAS_PADRAO.md` (com autocrítica
  visual), `GAME_DESIGN.md`, `PROMPTS_BLOCOS.md`.

- 2026-12-09 — **Prompt 0.3**: 88 modelos reduzidos e guardados em `assets/modelos/` (`tools/modelos/reduzir.py`):
  heróis 9 × 30 mil, NPCs 23 × 12 mil, criaturas 50 × 25 mil, chefes 6 × 50 mil (minotauro_3 40 mil); texturas
  1024 JPEG; 108 MB no total (antes ~1,8 GB). Teste `modelos` no Godot: 88 carregam, todos dentro do limite (4/4 OK).
  Comparação antes × depois em `docs/capturas/modelos/` (aparência preservada). Fichas em `docs/fichas/`.
- 2026-12-09 — Heróis: `apartano` (Gladiador) no lugar do `sparta` (que virou o prisioneiro do vilarejo) e `viking_2` virou o 10º herói.
- 2026-12-09 — **Prompt 0.2**: configurações herdadas do ENERGIA ZERO (`settings.gd`): 30 FPS com F4 → 60, menus a
  20 FPS e fora de foco a 5; presets Baixo/Médio/Alto com FSR (59/67/77%), FXAA, sombras e névoa por preset; volumes
  (geral, música, efeitos, vozes, ambiente) com a música baixando nas falas; teclas editáveis; controle PS5/PS4/Xbox
  (mapa fixo: R2 ataca, ✕ pula, ○ esquiva, □ interage, △ cura, R1 poder, L1 lanterna, L2 trava no inimigo);
  dificuldade; menu principal provisório (fundo = referência da floresta). Teste `menu` 18/18 OK; `base` e `modelos` OK.
- 2026-12-10 — **Prompt 1.1**: esqueleto de 17 ossos e pesos do Cavaleiro (`guerreiro_6`) com
  `tools/modelos/esqueleto.py` (juntas em `tools/modelos/juntas/guerreiro_6.json`): braços baixados da pose em A,
  ombreiras presas ao tronco, saia/tabardo seguindo o quadril, sem "espinhos". Andar e correr do Mixamo
  (`assets/animacoes/andar_correr.glb`); `scripts/personagens/` (Personagem, SkinnedRig, HumanoidAnimator).
  Teste `poses` 4/4 OK (10 poses capturadas em `docs/capturas/personagens/`); `base`, `menu`, `modelos` OK.
- 2026-12-10 — **Prompt 1.2**: herói jogável em 3ª pessoa (`scripts/jogador/heroi.gd`): câmera com braço de mola
  que encosta nas paredes sem atravessar, andar (4,2 m/s), correr (7 m/s, gasta fôlego; sem fôlego não corre),
  pular, esquiva com cambalhota (invulnerável no começo, gasta fôlego), vida e poções (+40), lanterna de óleo na
  cintura (facho para onde a câmera olha, dura 2,5 min, vacila com pouco óleo, apaga quando acaba), combo de 3
  golpes de espada (espada provisória em `scripts/personagens/equipamento.gd`), travar no alvo, morte e volta.
  HUD com Vida, Fôlego, Óleo e Poções. "Novo jogo" abre a **arena de treino** (pátio à noite com bonecos);
  Esc volta ao menu. Teste `controle` 24/24 OK (141 chamadas de desenho, 188 mil primitivas); demais testes OK.
- 2026-12-10 — **Prompt 1.3 (Bloco 1 completo)**: tela de escolha de herói (`scripts/interface/escolha_heroi.gd`)
  com 10 cartas (retrato, nome, estilo e descrição); só o Cavaleiro disponível, os outros 9 "em breve" (Bloco 6).
  Retratos gerados no Godot (`tools/run_tests.sh retratos` → `assets/retratos/`); dados em `scripts/data/herois_data.gd`.
  Novo jogo → escolha → arena de treino. Teste `escolha` 7/7 OK; todos os outros testes OK.
- 2026-12-10 — **Prompt 2.1**: cenário do Vilarejo (`scripts/fases/vilarejo.gd`) montado pela referência:
  16 peças geradas em Blender (`tools/cenario/vilarejo_pecas.py` → `assets/cenario/vilarejo/`: casas de enxaimel,
  igreja com torre e rosácea, poço, barraca, carroça, cercas, placa da taverna, moinho, árvores), texturas e props
  CC0 do Poly Haven (`scripts/fases/materiais.gd`), chão de pedra com lama e poças (`shaders/chao_vilarejo.gdshader`),
  morros com floresta (MultiMesh), capim, fumaça das chaminés, céu HDR. Escolher o herói agora abre o Vilarejo.
  Teste `vilarejo` 3/3 OK (máx. 612 chamadas / 394 mil primitivas). Autocrítica 6,5/10 em
  `docs/capturas/vilarejo/AUTOCRITICA_2.1.md`. Nova ferramenta `tools/capturar.sh` (capturas em Vulkan).
- 2026-12-10 — **Prompt 2.2**: 21 moradores no vilarejo (`scripts/data/moradores_data.gd`, `scripts/npcs/morador.gd`).
  Os 13 de braços abertos ganharam esqueleto automático (`tools/modelos/juntas_auto.py` mede as juntas sozinho;
  `esqueleto.py` agora também prende mangas largas da pose T) e andam por rotas, casais lado a lado; os outros 8 ficam
  na pose e "respiram". Chegando perto, o morador para e olha o herói; [E] conversa (caixa de fala com texto
  aparecendo, herói parado). Missões (`scripts/systems/missoes.gd`): treino (Capitão), floresta (Irmão Bento, só depois
  do treino), ferro antigo (ferreiro), prisioneiro (depois da floresta). Quadro de avisos ao lado do poço lista as
  missões e aceita. Moradores longe não fazem sombra (economia). Teste `moradores` 13/13 OK (Médio e Baixo);
  vilarejo com moradores: 616 chamadas / 607 mil primitivas no Baixo. Capturas em `docs/capturas/moradores/`.
- 2026-12-10 — **Prompt 2.3**: luta de treino com os saqueadores (`scripts/inimigos/saqueador.gd`). Campo de treino
  cercado a sudeste (depois da taverna), sem árvores dentro. `bandido` e `bandida` com esqueleto (juntas dos braços
  medidas à mão; foices presas às mãos; casaco longo segue o quadril — novas opções `_braco_raio`, `_braco_x_todo`,
  `_saia_raio` no `esqueleto.py`). Com a missão do Capitão, entrar no campo solta os dois: chegam perto, rodeiam,
  um ataca por vez com aviso (10 de dano, golpe lento dá para esquivar), cambaleiam ao levar golpe; com a vida zerada
  ajoelham e se rendem (pose nova "rendido"), ninguém morre. Os dois rendidos → missão concluída e floresta liberada;
  se o herói cair, o treino recomeça. Teste `treino` 8/8 OK; demais testes OK.
- 2026-12-10 — **Prompt 2.4 (Bloco 2 completo)**: climas do vilarejo (`Vilarejo.CLIMAS`): dia, entardecer (sol
  baixo laranja, primeira neblina), noite (lua, janelas acesas, 4 luzes quentes sem sombra que tremem), maldição
  (neblina verde, cor doente) e amanhecer (final, sol de volta). À noite só guardas, monge, taverna e alguns ficam na
  rua; a Ana some a partir do entardecer; falas novas por clima (`MoradoresData.FALAS_CLIMA`). Autocrítica em
  `docs/capturas/vilarejo/AUTOCRITICA_2.4.md` (notas 6,5–7,5). Baixo: noite 530 chamadas / 416 mil; maldição 547 / 439 mil.
  Todos os testes OK (vilarejo nos 5 climas, moradores, treino, controle, escolha, menu, base).

- 2026-12-10 — **Prompt 3.1**: cenário da Floresta (`scripts/fases/floresta.gd`, peças em `tools/cenario/floresta_pecas.py`):
  trilha principal com desvios (cruz, ninho, sem saída), clareiras (duendes, ninho, Druida), riacho com ponte de
  tábuas, árvores mortas retorcidas (perto com colisão, longe em MultiMesh por blocos), trechos de mata fechada,
  árvore entalhada, cruz com trapos, crânios, céu de lua cheia, poças que refletem a lua, névoa leve só rente ao chão
  (ajuste pedido pelo usuário). Entra pela placa "Trilha da floresta" ao norte do vilarejo (com a missão) e volta
  pela placa da entrada. Autocrítica 6,5/10 em `docs/capturas/floresta/AUTOCRITICA_3.1.md`. Teste `floresta` 10/10
  (Médio 945 mil primitivas no pior ponto; Baixo 651 mil); demais testes OK.
- 2026-12-10 — **Prompt 3.2**: inimigos comuns da floresta (`scripts/inimigos/criatura.gd`, classe `Criatura`): duendes
  (`duende_2` pequeno), goblin templário (líder do bando), aranha guerreira (`monstro_aranha`), caçador da escuridão
  (`monstro_8`) e ogro (`ogro_3`), com esqueleto automático. 13 no mapa: 2 duendes na trilha, bando de 4 duendes +
  goblin na clareira, caçador no desvio da cruz e depois da ponte, 3 aranhas no ninho, ogro antes do Druida.
  Dormem até o herói chegar perto; o bando acorda junto; avisam antes do golpe e um ataca por vez; morrem, caem e
  somem; se o herói foge para longe, voltam para casa e se curam. Ao cair, o herói volta no último ponto seguro
  (depois da clareira, da ponte e do ninho) e os inimigos vivos se curam. `duende` e `monstro_5` ficaram de fora
  (curvados demais para o esqueleto humano). Árvore de fundo mais leve (960 → 336 triângulos). Teste
  `floresta_inimigos` 9/9 (luta: Médio 847 mil, Baixo 616 mil primitivas; inimigos sem sombra no Baixo); demais OK.
- 2026-12-10 — **Prompt 3.3**: Lira, a fada guia (`scripts/npcs/fada.gd`): flutua ao lado do herói com luz
  verde, voa à frente para mostrar a trilha quando ele fica parado e dá dicas de cada trecho no [E] (fora de luta).
  Troll da ponte (`colo`, 320 de vida, bloqueia a ponte até ser vencido), gigante (`minotauro_3`, invencível: ronda
  antes do Druida, persegue, bate 35 e desiste quando o herói foge) e rainha-aranha (`khali`, no ninho, chama duas
  aranhas com metade da vida). Os três usam o novo `AnimShader` + `shaders/corpo_animado.gdshader` (anda, golpeia e
  cai deformando a malha inteira; o esqueleto rasgava as armas e as 8 patas). Ogro foi para o desvio sem saída.
  Teste `floresta_especiais` 15/15 (Médio 839 mil, Baixo 547 mil primitivas); demais OK.
- 2026-12-10 — **Prompt 3.4 (Bloco 3 completo)**: chefe Druida Corrompido (`druida`, sem esqueleto, com brilho verde)
  na clareira do norte: golpes de cajado com aviso; raízes que brotam do chão (anel verde de aviso de 1,2 s, depois
  espinhos: 20 de dano, a esquiva escapa) — `scripts/inimigos/raizes.gd`; com metade da vida chama dois duendes e
  lança mais raízes. Barra de vida de chefe no topo (troll, rainha e Druida). Vencido: missão "floresta" concluída,
  placa de volta na clareira → vilarejo no entardecer (chegando pelo norte). Corrigido o degradê da névoa (as manchas
  surgem e somem suavemente). Teste `floresta_druida` 12/12 (Médio 562 mil, Baixo 481 mil); todos os testes OK.

- 2026-12-10 — **Prompt 4.1**: cenário da Cabana (`scripts/fases/cabana.gd`, peças em `tools/cenario/cabana_pecas.py`):
  casa de tábuas com sala, cozinha, corredor, quarto, banheiro e escada para o porão (arena da Bruxa); sofá, mesas,
  cadeiras, lareira com brasas, crânio de cervo, quadros, teias, janelas com tábuas; luar frio entrando pelas janelas
  (névoa volumétrica no Médio/Alto). Missão "A noiva desaparecida" (Lucas, depois da floresta) e placa "Caminho da
  cabana" ao lado da trilha da floresta; placa de volta. Teste `cabana` 9/9 (Médio e Baixo); autocrítica 5,5/10 em
  `docs/capturas/cabana/`. Desempenho: Médio 367 chamadas / 553 mil; Baixo 482 / 573 mil.

- 2026-12-10 — **Prompt 4.2**: inimigos e sustos da Cabana. Zumbis (`zumbi_velho`, `zumbi_mulher`) saem da terra
  no quintal; fantasmas (`fantasma`, `fantasma_3`, `capa_flutuante`, `phantom`, `fada_ma`) aparecem nos cômodos,
  flutuam e atravessam paredes — **modelo original intacto** (pedido do usuário) com um véu de luz azulada
  translúcida (`shaders/corpo_fantasma.gdshader`, next_pass) e luz azul fraca; goblin palhaço na cozinha e cria do
  porão (`monstro_7`), que não acorda pelo piso de cima. Sustos: a porta bate ao entrar, a mulher de branco
  (`fantasma_4`) surge no fim do corredor e some, a lareira apaga perto da escada. Ao cair, volta na sala ou no alto
  da escada. Teste `cabana_inimigos` 19/19 (Médio e Baixo); luta no porão: Médio 297 / 546 mil, Baixo 292 / 384 mil.

- 2026-12-10 — **Prompt 4.3 (Bloco 4 completo)**: chefe A Bruxa (`bruxa`, modelo original com brilho roxo) no
  porão: golpes de cajado; magia com aviso (ergue os braços e a mão brilha) que lança uma bola roxa
  (`scripts/inimigos/feitico.gd`, 16 de dano; desvia-se andando de lado ou com a esquiva; a escada bloqueia);
  some numa fumaça roxa e reaparece em outro canto; com metade da vida chama dois fantasmas e lança 3 bolas em leque.
  A Ana fica presa no porão; vencida a Bruxa, ela fica livre, conta do Feiticeiro sem cabeça e da pirâmide, e a placa
  leva de volta ao vilarejo à noite, com a Ana de volta (falas novas do Lucas e da Ana). Missão "cabana" concluída.
  Teste `cabana_bruxa` 18/18; luta: Médio 534 chamadas / 844 mil, Baixo 407 / 562 mil.

- 2026-12-10 — **Prompt 5.1**: fase da Pirâmide, parte de fora (`scripts/fases/piramide.gd`): deserto à noite com
  dunas, lua atrás da pirâmide (arenito, entrada com hieróglifos, obeliscos e braseiros). No caminho, o acampamento do
  exército do Feiticeiro: tendas, fogueiras que tremulam, estandartes vermelhos, jaula arrombada, caixas e ruínas.
  Inimigos novos: guardas (`cavaleiro_negro_2`), lutadores, carrasco, carcereiro, o General (chefe com barra), o
  Touro infernal (raspa o chão como aviso e investe em linha reta) e o Titã de lava (`titan`, só ganhou um brilho de
  lava; não pode ser vencido, ronda o meio do caminho e desiste quando o herói passa). Missão "A cabeça do
  Feiticeiro" com o Sir Aurélio (depois da cabana) e placa "Estrada do deserto" no vilarejo. Teste `piramide` 18/18
  (Médio e Baixo); pior ponto: Médio 409 chamadas / 127 mil, Baixo 213 / 82 mil.
  Capturas: `docs/capturas/piramide/acampamento_5.1.jpg`.

- 2026-12-10 — **Prompt 5.2**: o túmulo dentro da pirâmide (entrada "Entrar na pirâmide": o deserto, a lua e o
  acampamento somem e o túmulo aparece, só com luz de braseiros). Sete salas em fila: corredor da entrada (armadilha
  de lanças que sobem do piso, com aviso, e dois comedores de cadáveres que saem da areia), salão das múmias (múmias,
  múmia de elite e o sacerdote de Anúbis, que levanta as múmias caídas até ser derrubado), corredor dos esqueletos
  (mais lanças, esqueletos e o guardião templário), galeria do Faraó (esqueletos arqueiros que atiram flechas com
  aviso e o Faraó guardião, chefe com barra), salão do Feiticeiro (vazio até o 5.3), corredor do cão de três cabeças
  (chefe) e a sala do trono (teto inclinado, pilares grossos, trono com escada, estátuas, braseiros, sarcófago
  caído). Estátuas egípcias CC0 escaneadas de museus (Thoth, Ísis, Osíris, Sekhmet, Hórus, touro Ápis, tampa de
  sarcófago), reduzidas no Blender. Cair no túmulo volta no começo da última sala alcançada. Teste
  `piramide_tumulo` 19/19 (Médio e Baixo); pior ponto: Médio 413 chamadas / 241 mil, Baixo 318 / 152 mil.
  Autocrítica da sala do trono: 6/10 (`docs/capturas/piramide/AUTOCRITICA_5.2.md`).

- 2026-12-10 — **Prompt 5.3**: o Feiticeiro sem Cabeça (`feiticeiro_sem_cabeca`, modelo original com brilho verde)
  no salão dele, com o guarda-costas (`cavaleiro_negro`). Fala ao acordar, magia verde com aviso (ergue os braços e
  a mão brilha; 3 bolas em leque na segunda metade), some numa fumaça e reaparece em outro canto do salão, e com
  metade da vida invoca um demônio (`monstro_2`). Um selo verde fecha a porta do corredor do trono até ele cair;
  vencido, o demônio e o guarda-costas caem junto e o selo se quebra. Teste `piramide_feiticeiro` 13/13; luta: Médio
  172 chamadas / 186 mil, Baixo 114 / 115 mil. Capturas: `docs/capturas/inimigos/feiticeiro_5.3.jpg`.

- 2026-12-10 — **Prompt 5.4 (Bloco 5 completo)**: Anúbis, o chefe final (`anubis`, modelo original com brilho
  dourado), espera de pé no nicho do trono como se fosse estátua e acorda quando o herói chega perto, com fala.
  Golpes pesados, magia dourada com aviso; com metade da vida chama duas múmias e fica mais rápido. Vencido: as
  múmias desabam, a missão "A cabeça do Feiticeiro" é concluída e aparece a saída "Sair da pirâmide", que leva ao
  vilarejo ao amanhecer, com a cena final (o sol volta, a maldição acabou, agradecimento). Teste `piramide_anubis`
  14/14; luta: Médio 249 chamadas / 194 mil, Baixo 76 / 139 mil. Todos os testes antigos passaram de novo.
  Capturas: `docs/capturas/inimigos/anubis_5.4.jpg`, `docs/capturas/piramide/referencia_x_jogo_anubis.jpg`.

- 2026-12-10 — **Prompt 6.1**: Elfa Arqueira (`elfa_4`) e Mago de Fogo (`Elfo`) liberados na escolha, com esqueleto
  automático (a túnica do mago segue o quadril, sem rasgar). Novo sistema de classes no herói (`HeroisData`: ataque,
  vida, poder; o Cavaleiro continua igual): a Elfa atira flechas (arco na mão esquerda, 85 de vida); o Mago lança
  bolas de fogo que explodem e queimam quem está do lado (cajado com pedra acesa, 75 de vida). Mira no alvo travado
  ou no inimigo à frente; sem alvo, para onde a câmera olha. Poder especial na tecla F (`scripts/jogador/poderes.gd`,
  com recarga mostrada no HUD): Visão élfica (marca por 10 s as criaturas por perto, até escondidas, vista através
  das paredes) e Muralha de chamas (6 m, queima por 6 s). Teste `herois` 19/19 (Médio e Baixo); luta: até 140
  chamadas / 190 mil no Baixo. Capturas: `docs/capturas/herois/`.

- 2026-12-10 — **Prompt 6.2 (Bloco 6 completo)**: os outros 7 heróis liberados, cada um com esqueleto automático,
  arma, ataque e poder (tecla F): Assassina (katana rápida; Corte relâmpago: atravessa 6 m cortando todos),
  Gladiador (lança de longo alcance; Escudo: 5 s recebendo 1/5 do dano), Templário (espada pesada do próprio modelo;
  Bênção: onda que fere tudo em volta, o dobro nos mortos-vivos), Viking (machado pesado; Grito de guerra: atordoa
  3 s quem está a até 7 m), Caçador (arco de tiro rápido; Armadilha: prende 4 s e fere), Ágil das Facas (3 facas em
  leque; Chuva de facas: 8 para todos os lados) e Paladino da Luz (raio de luz, o dobro nos fantasmas; Luz sagrada:
  cura 40 e fere em volta). Criaturas presas pelo grito/armadilha não atacam nem conjuram (chefes ficam a metade do
  tempo). Teste `herois` com os 8 heróis que têm poder: 74/74 no Médio (até 353 chamadas / 378 mil) e OK no Baixo
  (até 203 / 186 mil); escolha, controle, treino, menu, piramide_anubis e cabana_bruxa passaram de novo.
  Capturas: `docs/capturas/herois/poderes_6.2.jpg` e `rigs_6.2.jpg`.

- 2026-12-10 — **Correção dos esqueletos (6.2)**: o usuário viu heróis "desmanchando" (pedaços soltos, capa e manto
  subindo com o braço, dedos parados no quadril). Causa: a medição automática dos braços errou em vários modelos
  (braço indo até o chão, mão terminando no punho, modelos não simétricos). Braços e pernas medidos à mão em
  `tools/modelos/juntas/` (Ágil das Facas, Mago, Paladino, Templário, Viking, Gladiador, Caçador, Assassina), e o
  `esqueleto.py` ganhou: lados L/R separados para modelos assimétricos, cada perna pega o que está mais perto dela,
  bota não vai mais para o quadril, "caixas" e "tubos" que prendem peças rígidas a um osso (escudo do Templário firme
  no corpo; espada do Templário e katana da Assassina, que já vêm no modelo, presas à mão). Nova suíte
  `herois_poses` (cada herói de perto em 6 poses). Teste `herois` 74/74 no Médio e no Baixo; escolha, controle,
  treino, menu e herois_rig OK. Capturas: `docs/capturas/herois/antes_depois_esqueletos_6.2.jpg`.

- 2026-12-10 — **Revisão 1 a 1 dos 10 heróis** (pedido: "nada desfigurado, sem pedaço faltando, sem 3 braços").
  Cada herói foi testado no Blender (ossos desenhados por cima, braços erguidos, braços à frente, joelho alto) e no
  jogo (10 poses), com autocrítica e nota:
  Cavaleiro 8,5 (abas sob o braço erguido removidas; sobra um pedacinho da ombreira na axila) ·
  Assassina 9 (coluna, pernas e braço esquerdo estavam fora do corpo — re-medidos; aba sob o braço, lado da cintura
  preso ao braço e ponta do cabo da katana solta corrigidos) · Gladiador 9 · Templário 8,5 (túnica estica um pouco com o
  joelho alto) · Viking 9 · Elfa 9 (enfeite do quadril "voava" no peito ao erguer o braço) · Caçador 8,5, Ágil das Facas
  8,5 e Paladino 8,5 (o **braço direito não se mexia** em nenhum golpe: o osso estava 10–15 cm à frente do braço;
  polegar da Ágil solto) · Mago 8 (mão esquerda cruza o peito e não era achada; dedos e manga presos ao braço).
  `esqueleto.py` ganhou `_braco_caixas`, `_braco_cruza` e `_braco_semente_dx`. Teste `herois` 82/82 no Médio (até
  362 chamadas / 379 mil) e no Baixo; herois_rig, escolha, controle, treino e menu OK.
  Captura: `docs/capturas/herois/revisao_1a1_herois.jpg` (antes × depois).

- 2026-12-11 — **Prompt 7.1**: cenas de cinema (`scripts/interface/cinematica.gd`): barras pretas, câmera que
  desliza ou gira, legenda com nome, letreiro grande, narração em tela preta; [E] avança, [Esc] pula; o herói fica
  parado, o HUD some e as criaturas param durante a cena. **Abertura** (Novo jogo: a lenda de Anúbis e do Feiticeiro,
  o vilarejo visto do alto, o herói chegando). **Voltas ao vilarejo**: entardecer (neblina, o Lucas pede ajuda) e
  noite (Lucas e Ana se reencontram, a torre da igreja, Sir Aurélio). **Chefes**: chegada com nome e fala (Druida,
  Bruxa, Feiticeiro, Anúbis) e letreiro rápido para os mini-chefes (troll, rainha-aranha, gigante, general, titã,
  faraó, cão); queda dos 4 chefes com a câmera girando. Cada cena aparece uma vez por jogo. **Final**: o sol nasce,
  o sino balança na torre (o campanário da igreja agora é aberto, com o sino à vista), os moradores se juntam na praça
  e pulam de alegria, Sir Aurélio, Ana e Irmão Bento agradecem, "FIM" e os créditos sobem; depois o jogador pode andar
  pelo vilarejo. **Música** "The Room That Isn't There" (enviada pelo autor) no menu principal e no final, com entrada
  e saída suaves. Teste `cenas` 65/65 no Médio (pior 1.063 chamadas / 931 mil) e no Baixo (654 / 578 mil); menu,
  escolha, vilarejo, moradores, treino, controle, floresta_druida, floresta_especiais, cabana_bruxa,
  piramide_feiticeiro e piramide_anubis passaram de novo. Capturas: `docs/capturas/cenas/cenas_7.1.jpg`.

- 2026-12-11 — **Prompt 7.2**: dublagem local de todas as falas com o **Kokoro** (kokoro-onnx, só processador, voz em
  português do Brasil): 140 falas, 10 minutos de voz, 3,8 MB em `assets/audio/vozes/` (`tools/vozes/gerar_vozes.py`
  lê as falas direto do código: moradores, conversas, placas, Lira, cenas, chefes e avisos da Lira). O Kokoro só tem
  3 vozes em português (Dora, Alex, Santa); cada um dos 27 personagens ganhou tom, velocidade e mistura próprios, e os
  chefes ganharam eco (Anúbis e o Feiticeiro bem graves). A voz toca junto com a caixa de fala, com a legenda das
  cenas (a tomada espera a fala acabar) e nos avisos da Lira; a música abaixa enquanto alguém fala. Teste `vozes` 6/6;
  cenas, moradores, floresta_especiais, cabana_bruxa, menu e escolha passaram de novo. Amostra:
  `docs/audio/amostra_vozes_7.2.mp3`.

- 2026-12-11 — **Vozes dos heróis** (pedido do usuário): os 10 heróis falam com voz própria
  (`scripts/data/falas_herois.gd`, 88 frases, cada um com seu jeito: Cavaleiro honrado, Assassina fria, Gladiador
  orgulhoso, Templário solene, Viking barulhento, Elfa calma, Caçador rústico, Ágil brincalhona, Mago intenso,
  Paladino protetor). Falam ao usar o poder (às vezes), ao levar golpe forte ou com pouca vida (no máximo a cada
  10 s), ao cair, e nas cenas dos chefes: respondem ao chefe na chegada e comentam a vitória na queda (câmera no
  rosto do herói). Total: 228 falas dubladas (13 min). Teste `vozes` 9/9; cenas 65/65; cabana_bruxa e herois OK.
  Amostra: `docs/audio/amostra_vozes_herois.mp3`.
- 2026-12-11 — **Prompt 7.3 (Bloco 7 completo)**: músicas, ambientes e efeitos feitos pelo projeto por síntese
  (`tools/audio/gerar_sons.py`, CC0): 5 músicas em loop (vilarejo, floresta, cabana, pirâmide e luta com chefe),
  8 ambientes (vilarejo de dia/entardecer/noite/maldição, floresta, cabana, pirâmide, túmulo) e 52 efeitos (passos em
  pedra/terra/madeira/areia, golpes, acertos, flecha, faca, fogo, explosão, luz, poderes, escudo, poção, dano,
  lanterna, cliques, missão, rugidos, chefes, fantasma, conjuro, feitiço, raízes, lanças, porta da cabana, lareira,
  sino do final). Cada fase toca sua música e ambiente; chefes trocam para a música de luta e voltam. Sons 3D de
  criaturas e armadilhas (mais baixos de longe), no máximo 14 ao mesmo tempo. A pedido do autor, mais terror:
  vilarejo com dança medieval (ré dórico, 6/8: flauta doce, alaúde, viela com bordão e pandeiro); cabana com música
  pesada (bordão grave distorcido, tambor enorme, cordas dissonantes, metal raspado), 8 sussurros com palavras
  ("Saia daqui...", "Não olhe para trás"..., feitos com o Kokoro e transformados em sopro por
  `tools/audio/gerar_sussurros.py`) bem perto do jogador e gritos de mulher ao longe; floresta com corvos, corujas
  e rajadas de vento vindos de direções aleatórias. Teste novo `sons` 15/15; amostra `docs/audio/amostra_sons_7.3b.mp3`.
- 2026-12-11 — **Vilões reorganizados (pedido do autor)**: vilarejo à noite com o padre amaldiçoado (`monstro_10`, na
  frente da igreja) e o nobre vampiro (`vampiro`, mini-chefe com barra de vida, música de luta e letreiro: some numa
  fumaça e reaparece em outro canto da praça); vencidos, não voltam. Cabana só com assombrações (fantasma, alma penada,
  capa, espectro) e a Bruxa. Floresta recebeu os 6 zumbis (cruz e brejo), a cria das sombras, o goblin palhaço e a fada
  sombria. Pirâmide sem zumbis. Testes: `viloes` novo 23/23 (capturas em `docs/capturas/viloes/`); testes da cabana e do túmulo
  atualizados; todos passam. Na cena "VENCIDO" de um chefe, os ajudantes que caíram com ele somem na hora (a cena da
  Bruxa passava do limite do Baixo: 747 → 447 mil primitivas).

- 2026-12-11 — **V.1 (vilarejo explorável)**: a taverna tem porta ("[E] Entrar na taverna") e interior próprio
  (`scripts/fases/interior.gd`), montado pela referência `referencias/interior_taverna.jpg`: salão alto de pedra com
  tesouras de madeira no telhado, mezanino em L com guarda-corpo e escada que dá para subir, balcão com prateleiras
  e garrafas, barris, presuntos e ervas pendurados, lareira com fogo que tremula, 3 mesas compridas com bancos,
  mesa redonda, 2 lustres de velas, estandartes, escudos, quadro de avisos, janelas com grade de chumbo e luz do dia.
  Dona Clara fica atrás do balcão e Ragnar numa mesa (à noite o coveiro Gaspar também). Entrar/sair com tela preta;
  o vilarejo lá fora fica escondido e parado (não pesa), os vilões da noite também; vida e fôlego não mudam.
  Som ambiente novo (murmúrio abafado, lareira, canecas, risadas). 11 props CC0 do Poly Haven.
  Ajuste pequeno: a rota da Dona Clara começava em cima da porta, agora começa 2 m ao lado.
  Teste `interiores` 16/16 OK (Médio: pior 403 chamadas, 203 mil primitivas); `vilarejo`, `moradores`, `treino`,
  `sons` e `viloes` OK. Capturas em `docs/capturas/interiores/`; amostra do som em `docs/audio/amostra_taverna.mp3`.

- 2026-12-11 — **V.2 (igreja por dentro)**: porta da igreja ("[E] Entrar na igreja") e interior gótico pela
  referência `referencias/interior_igreja.jpg`: nave alta com abóbada pontuda e nervuras, arcadas de colunas para os
  dois corredores laterais, galeria de arquinhos, vitrais coloridos com santos (desenhados por código) nas laterais,
  no clerestório e no fundo, duas rosáceas, presbitério elevado com degraus, altar com toalha, cruz dourada, velas e
  castiçais, grade de madeira, púlpito, pia batismal, nichos com dezenas de velas, 18 bancos, 7 lustres,
  estandartes e feixes de luz do dia entrando pelas janelas. De dia: Irmão Bento no altar (conversa e cura, como
  lá fora), Henrique e Marta rezando nas velas. À noite: só o Irmão Bento, à luz de velas e vitrais azulados.
  Som ambiente novo: órgão e coro distantes com eco (dia) e vento, órgão desafinado e sussurros (noite)
  (`tools/audio/gerar_interiores.py`, que agora gera também o da taverna).
  Ajuste pequeno: o Irmão Bento ficava em cima da porta da igreja; agora fica ao lado da escadaria (2,3 m).
  Teste `igreja` 15/15 OK (Médio: pior 462 chamadas, 272 mil primitivas; Baixo: 277 / 269 mil); `interiores`,
  `vilarejo`, `moradores`, `treino`, `viloes`, `sons` e `cenas` OK. Capturas em `docs/capturas/interiores/`
  (`igreja_resumo.jpg`); amostra do som em `docs/audio/amostra_igreja.mp3`.

- 2026-12-11 — **V.3 (casas dos moradores) — Bloco V completo**: 5 casas com porta e interior de 4 cômodos pela
  referência `referencias/interior_casas.jpg`: **sala** (lareira com fogo, poltronas com pele, mesa com tabuleiro,
  velas e lustre, tapete e tapeçaria desenhados por código, baú, escudo e machado), **quarto** (cama de dossel,
  baú no pé, criados-mudos com vela e livro, guarda-roupa, lavatório com jarra, bacia e espelho, janela de vitral),
  **cozinha** (fogão a lenha com caldeirão, forno de pão de tijolo, prateleiras com pratos, pães e jarras, mesa de
  preparo com legumes, alho e ervas pendurados, barril, sacos) e **banheiro** (tina de madeira com vapor, biombo
  de treliça, braseiro com pedras quentes, toalhas, bacia de cobre, espelho, lanterna). Cada família tem cores
  próprias e algo seu: pães (Dona Rosa e Pedro), sacos de farinha (Seu Joaquim), escada e cestos (Davi e Tiago),
  cruzes e velas no chão (Henrique e Marta, que têm medo do cemitério), grinalda e vestido na cama (Lucas e Ana).
  De dia as casas ficam vazias (os donos estão na rua); à noite, quem já "ia para casa" está lá dentro e conversa.
  Som ambiente novo: lareira, vento abafado e tábuas rangendo (noite: mais vento e coruja).
  Teste `casas` 15/15 OK (as 5 casas: porta, entrar, passar por todos os vãos, sair; noite) — Médio: pior 222
  chamadas, 75 mil primitivas; demais testes do vilarejo, `viloes`, `sons` e `cenas` OK.
  Capturas `docs/capturas/interiores/casas_resumo.jpg`; amostra `docs/audio/amostra_casas.mp3`.

- 2026-12-11 — **Prompt 8.1**: teste rápido `tools/teste_rapido.sh` (suíte `rapido`, 16/16, ~30 s; Baixo: vilarejo
  dia 649 chamadas / 651 mil, noite 601 / 501 mil, igreja 277 / 242 mil, floresta 118 / 494 mil, cabana 488 / 590
  mil, pirâmide 226 / 87 mil, túmulo 367 / 177 mil). Suíte `percurso` (10/10): o herói anda sozinho por todas as
  fases — vilarejo até as 7 portas, placas e trilha (rotas por A*), floresta (trilha e 3 desvios), cabana até o
  porão, pirâmide até o portal e túmulo — sem ficar preso. **Dificuldades**: Fácil (dano recebido ×0,6, inimigos com
  75% da vida, 5 poções, óleo dura mais, ataques mais espaçados), Normal (igual a antes), Difícil (dano ×1,4, vida
  ×1,3, 2 poções, óleo ×1,25, ataques mais rápidos). Suíte `dificuldade` 13/13.

- 2026-12-11 — **Prompt 8.2**: otimização final. Diagnóstico (suíte `perfil`: o que pesa em cada fase, desligando
  um grupo de cada vez): no vilarejo os 21 moradores custavam ~300 mil primitivas (o LOD automático do Godot quase
  não reduz os modelos do Meshy por causa das costuras de UV). **Versões leves dos moradores** (`tools/modelos/lod.py`,
  pymeshlab respeitando a textura + pesos do esqueleto copiados do original; ~3–4,5 mil triângulos, mesmo esqueleto e
  materiais): o Godot troca sozinho a partir de 14 m da câmera (`scripts/personagens/lod.gd`). Cada versão leve passa
  por uma conferência automática de forma (distância de Hausdorff); guarda e elfa foram recusadas e ficam só com o
  original. Comparação perto × longe em `docs/capturas/otimizacao/moradores_perto_longe.jpg` (suíte `lod`).
  **Sombra do sol/lua no Baixo** alcança 60% da distância (Médio/Alto iguais). Resultado (teste rápido, Baixo):
  vilarejo dia 651 → 551 mil primitivas, noite 501 → 431 mil, cabana 590 → 562 mil; Médio: vilarejo 680 → 635 mil.
  Todas as fases com folga nos dois presets.

- 2026-12-11 — **Prompt 8.3**: executável para Windows, versão 1.0 — `build/GhostsAndCreatures_v1.0_Windows.7z.001`
  (380 MB) + `.002` (350 MB), feito por `tools/empacotar.sh` (exporta, junta LEIAME e créditos, comprime). Dentro:
  `GhostsAndCreatures.exe` + `.pck` (860 MB) + `LEIAME.txt` (como abrir, controles, dificuldades, onde fica o
  salvamento) + `CREDITOS_ASSETS.txt`. Ícone novo (fantasma e lua, `assets/icone/`) na janela e barra de tarefas.
  Pacote testado fora do projeto (o .pck exportado): `rapido` 16/16, `menu` 18/18, `cenas` 65/65, `viloes` 23/23;
  arquivo .7z conferido (7z t: OK).

- 2026-12-11 — **HUD novo + correções pedidas pelo usuário**: HUD redesenhado por código (`scripts/interface/hud.gd`):
  medalhão de bronze com o retrato do herói (pisca vermelho ao levar dano), nome em fonte Cinzel (OFL), barra de
  Vida com moldura dupla, degradê, marcas de 10%, número "72 / 100" e "rastro" do dano que desce devagar (pulsa
  abaixo de 25%); Fôlego e Óleo finas (fôlego pisca quando cansado); espaços de Poção (×quantidade), Lanterna (acende)
  e Poder (recarga em fatia com os segundos), cada um com a tecla; alvo travado com 4 cantos girando; ajuda de teclas
  num painel discreto. Barra dos chefes no mesmo estilo (`scripts/interface/barra_chefe.gd`, nas 4 fases) e aviso
  "[E] ..." com faixa escura. **Carroça** saiu da porta da Dona Rosa (agora ao lado da casa, a 5,6 m da porta).
  **Baús das casas**: colisão do tamanho real do baú (antes um quadrado de 1,1 m), baú do quarto encostado na parede
  e da sala no canto; mesa, bancos e tapete da sala afastados da passagem. **Paredes invisíveis**: a colisão das
  paredes da igreja continuava ligada dentro das casas e da taverna (todos os interiores ficam no mesmo lugar do
  mapa) — agora só o interior em que o herói está tem colisão. Novo percurso automático `interiores` (anda até todos
  os cômodos da taverna, da igreja e das 5 casas, de dia e de noite). Capturas em `docs/capturas/hud/` (suíte `hud`).
  Executável refeito com o HUD novo (mesmos 2 volumes .7z); o .pck exportado passou em `rapido` 16/16, `menu` 18/18
  e `hud` 4/4; 7z t: OK.

- 2026-12-12 — **Baú das Almas (salvar o jogo) + câmera junto de paredes** (pedidos do usuário). Antes o jogo **não
  tinha salvamento** (o botão Continuar nunca funcionava; só as configurações eram guardadas). Agora há um **Baú das
  Almas** em cada fase (vilarejo, ao lado do quadro de avisos; floresta, na entrada da trilha; cabana, no quintal;
  pirâmide, na chegada ao deserto): baú antigo (Poly Haven, CC0, reduzido para 12 mil triângulos) com almas azuis em
  volta e luz fria que pulsa; ao abrir [E], a tampa levanta, sai um brilho azul de dentro e o jogo é salvo
  (`scripts/fases/bau_almas.gd`, `scripts/systems/salvamento.gd`, arquivo `user://save.json`). **Só salva assim, nada
  automático.** Guarda herói, missões, vilões vencidos, cenas vistas e poções. "Continuar" (mostra a fase e a hora do
  jogo salvo) abre a fase do último baú com o herói na frente dele; "Novo jogo" com jogo salvo pede confirmação.
  **Câmera:** o braço da câmera saía do ombro direito (0,55 m); com esse ombro encostado na parede, o ponto de
  partida ficava do outro lado e a câmera atravessava. Agora o ombro se aproxima do centro quando há parede, e a base
  da câmera (que segue com atraso) não passa para o outro lado de paredes. Teste novo `camera` (herói encostado em
  paredes de casa, taverna, igreja e vilarejo, 8 direções × 2 alturas): de 84 posições ruins em 2.304 (3,6%) para 15
  (0,7%); as que sobram são pilares ou batentes de porta passando na frente, não a câmera atravessando parede.
  Teste novo `salvar` 24/24 (salvar em cada fase, fechar, continuar e conferir). LEIAME explica o baú.
  Capturas em `docs/capturas/salvar/`. Regressões (18 suítes, incluindo percurso completo): 0 falhas.

## PENDENTE
- Casas (V.3): as 5 casas têm a mesma planta (muda cor e objetos); por dentro são maiores que por fora; de dia
  estão vazias; os sacos da cozinha são lisos demais; o espelho é só um vidro cinza; as outras casas do vilarejo
  (6) continuam fechadas.
- Igreja (V.2): os arcos são mais redondos que os da referência e a abóbada não tem as nervuras em X; sem estátuas
  de santos; os vitrais são desenhos simples (losangos e uma figura); a pedra ainda puxa para o marrom.
- Taverna (V.1): as portas do andar de cima são só enfeite; os raios de sol pelas janelas quase não aparecem;
  a lareira é menor que a da referência; os moradores lá dentro ficam parados (sem animação de beber/servir).
- Heróis à distância usam as animações de golpe para atirar (não há animação de puxar o arco nem de conjurar).
- Vozes (7.2): só 3 vozes-base em português (os personagens se diferenciam por tom e velocidade); não deu para
  conferir a pronúncia por reconhecimento de fala aqui (o modelo Whisper não baixa nesta rede) nem ouvir: falta o
  usuário escutar. Cenas (7.1): os chefes caídos não têm animação própria de
  queda (usam a de derrota); no final os moradores pulam no lugar (sem dança/aplausos). O Anúbis fica de pé no
  trono (o modelo não tem pose sentada) e as lutas de chefe da pirâmide podem precisar de ajuste de dificuldade.
- Pirâmide: sala do trono sem areia na frente, sem lajes no piso e com o chão alaranjado demais (autocrítica 5.2);
  as estátuas de museu são pequenas e escuras de perto.
- Climas: o jogo ainda começa sempre de dia (as voltas das fases chegam nos Blocos 3–5, que chamam
  `iniciar_vilarejo(heroi, clima)`); sem lua visível no céu e sem chama nas luzes da noite.
- Sons (7.3): todos sintetizados por programa (não são gravações reais); não pude ouvi-los aqui, só medir; falta o
  usuário escutar e dizer o que trocar. Sem som de passos das criaturas nem de abrir baús/portas comuns.
- Vilarejo à noite: o Irmão Bento fica parado na porta da igreja ao lado do padre amaldiçoado (o padre não ataca
  moradores). O padre e o vampiro não têm cena/fala própria (só o letreiro do vampiro).
- Saqueadores: a bandida ajoelhada mostra as foices um pouco tortas.
- Cabana: falta sujeira da arte (manchas, sangue, poças, teias grossas); sala maior que a da referência.
- Moradores: jaula do prisioneiro, ferraria, cemitério e fazenda ainda não existem como cenário (ele fica na pose ao lado).
- Moradores andam por rotas fixas (atravessam caixotes se algo mudar de lugar).
- Vilarejo: faltam frutas e pano gasto na barraca, luz mais dourada, chão mais escuro, desgaste na igreja.
- Heróis 6.2: armas novas feitas de caixas (lança, machado, faca); a bolha do Escudo é simples; o Cavaleiro ainda não
  tem poder. Esqueletos: o Mago fica na pose de magia (braços erguidos, como no modelo); o braço do escudo do Templário
  não se mexe; o Caçador segura uma pecinha de pele na mão (é do modelo); capas e túnicas longas esticam um pouco com o
  joelho alto; resta um fiapo fino na sola de alguns heróis ao correr e uma tira fina na mão do Templário no golpe.
- Golpes, cambalhota e pulo são animações feitas por código (não do Mixamo); a espada é provisória (caixas).
- Versões leves: guarda e elfa sem versão leve (a redução mudava a forma); heróis e criaturas ainda não têm
  (não pesam tanto nas fases). Medição feita sem placa de vídeo (no Iris Xe real pode variar).
- Executável: o .exe não pôde ser aberto aqui (sem Windows/Wine), só o .pck pelo Godot do Linux; o ícone do arquivo
  .exe no Explorer fica o do Godot (gravar ícone no .exe exige o rcedit, programa do Windows); sem assinatura digital
  (o Windows pode avisar na primeira vez). O pacote leva todos os recursos do projeto (860 MB).
- Dificuldade: só muda números (dano, vida, poções, óleo, ritmo dos ataques); chefes não ganham golpes novos.
- Salvamento: um único jogo salvo; ao continuar, a fase recomeça da frente do baú (inimigos já vencidos naquela
  fase voltam, como já acontecia ao voltar para uma fase). As almas do baú ficam claras demais de dia.
- Câmera: pilares e batentes ainda podem passar na frente do herói por um instante (a câmera não atravessa,
  mas o herói fica coberto).
- HUD: os ícones (poção, lanterna, estrela do poder) são desenhos simples feitos por código; o poder não tem
  ícone próprio para cada herói; o Cavaleiro não tem poder, então não mostra o terceiro espaço.
- Arena de treino é provisória (sai quando o Vilarejo ficar pronto).
- O Cavaleiro fica com as pernas um pouco abertas quando parado.
- Floresta: `duende` (pequeno com rabo) e `monstro_5` ficaram de fora (curvados demais para o esqueleto); aranha e
  caçador andam com pequenos pedaços soltos nos pés; gigante/troll/rainha/Druida andam por deformação (sem dobrar o
  joelho de verdade). Missão "ferreiro" (ferro antigo na floresta) ainda sem os itens no mapa.

## PRÓXIMOS PASSOS
1. Todos os blocos concluídos. Aguardando o teste do executável no notebook do usuário (FPS real no Iris Xe,
   controle físico) e as respostas pendentes (Bento à noite, falas do padre e do vampiro, moradores na igreja à noite).
