# GHOSTS AND CREATURES — Game Design (aprovado para começar em 2026-12-08)

Jogo 3D de terror em Godot 4.3, feito com as lições do ENERGIA ZERO
(ver `LICOES_PARA_NOVO_JOGO.md` no repositório `zebusatuftm/ENERGIA_ZERO`).

## Estilo
**Misto:** há combate, mas é arriscado — recursos limitados e alguns inimigos (gigantes) que só dá para evitar ou
fugir. Clima de terror: escuridão, neblina, sustos, silêncio. Notebook fraco (Iris Xe): 30 FPS, preset Médio.

## História (ideia)
Há séculos, **Anúbis** foi selado no fundo de uma pirâmide além da floresta. Um feiticeiro que buscava a
imortalidade foi decapitado e, em troca de uma nova vida, virou servo de Anúbis: o **FEITICEIRO SEM CABEÇA**.
Quando uma expedição (liderada por `guerreiro_bonito`) abriu o túmulo por engano, o Feiticeiro foi libertado e
começou a espalhar a maldição para juntar o poder que vai despertar seu mestre: corrompeu o Druida da floresta,
aliou-se à Bruxa da cabana e cercou a pirâmide com seu exército.

O herói chega a um **vilarejo** ainda tranquilo, ouve as histórias dos moradores e recebe as missões. A cada missão
cumprida ele volta ao vilarejo — que está **cada vez mais escuro e amaldiçoado** — até a viagem final à pirâmide.

**Vilão principal:** ANÚBIS (chefe final). **Servo/vilão secundário:** Feiticeiro sem Cabeça (penúltima luta).

## Fases
| Fase | Cenário | Medo | Chefe |
|---|---|---|---|
| 1 | **Vilarejo** (base: histórias, NPCs, missões) | calmo no início, depois a maldição chega | — (luta de treino com os bandidos) |
| 2 | Floresta amaldiçoada | lugar aberto, neblina, se perder | Druida Corrompido (`druida`) |
| 3 | Cabana abandonada | silêncio, sustos | Bruxa (`bruxa`) |
| 4 | Pirâmide (por fora: acampamento do Feiticeiro; por dentro: túmulo) | claustrofobia, corredores, armadilhas | Feiticeiro sem Cabeça (`feiticeiro_sem_cabeca`) e, no trono, **Anúbis** (`anubis`) |

**O vilarejo escurece a cada volta:**
| Visita | Clima | O que acontece |
|---|---|---|
| Início | dia (como a imagem de referência) | histórias, apresentação dos NPCs, treino com os bandidos, missão da floresta |
| Volta da floresta | entardecer, primeira neblina | moradores com medo; a filha `npc_3` some; missão da cabana |
| Volta da cabana | noite | zumbis rondam o cemitério, o padre amaldiçoado surge na igreja; missão da pirâmide |
| (final) | noite de maldição / amanhecer | depois de vencer Anúbis, o vilarejo volta a ter sol (cena final) |

## Criaturas por fase (58 modelos)
> **Reorganização pedida pelo autor (2026-12-11), vale sobre as tabelas abaixo:** vilarejo à noite = padre
> amaldiçoado (porta da igreja) e nobre vampiro (rua do lado leste, mini-chefe); cabana = só fantasma, alma penada,
> capa assombrada, espectro e a Bruxa; floresta recebe os 6 zumbis (3 na cruz, 3 no brejo antes da ponte), a cria das
> sombras (desvio da cruz), o goblin palhaço (começo da trilha) e a fada sombria (depois do gigante); a pirâmide
> fica sem zumbis.

**Fase 1 — Vilarejo** (pouquíssimos inimigos; aparecem conforme escurece)
| Papel | Modelo | Quando |
|---|---|---|
| dupla de saqueadores (luta de treino) | `bandido`, `bandida` | início, de dia |
| moradores zumbificados | `zumbi_3` | voltas à noite |
| padre amaldiçoado da igreja | `monstro_10` | volta da cabana |
| nobre vampiro (espião do Feiticeiro, mini-chefe) | `vampiro` | volta da cabana |

**Fase 2 — Floresta**
| Papel | Modelo |
|---|---|
| duendes em bando / líder do bando | `duende` / `duende_2` |
| goblin templário | `goblin_templario` |
| guerreiro do pântano | `sapo` |
| aranha guerreira / rainha-aranha (mini-chefe do ninho) | `monstro_aranha` / `khali` |
| árvore viva (emboscada) | `monstro_4` |
| sombra da floresta | `monstro_5` |
| caçador da escuridão | `monstro_8` |
| besta da noite | `monstro_6` |
| fera com chifres | `monstro_14` |
| retalhador (lâminas) | `monstro` |
| ogro | `ogro_3` |
| troll da ponte | `colo` |
| **gigante imbatível (fugir)** | `minotauro_3` |
| rainha das fadas corrompida (aliada do Druida) | `fada_2` |
| **chefe** | `druida` |
| *aliada:* fada guia (luz no escuro) — acompanha o herói daqui em diante | `fada` |

**Fase 3 — Cabana**
| Papel | Modelo |
|---|---|
| fantasma principal (some e aparece) | `fantasma_4` |
| Dama de Branco (flutua) | `fantasma_3` |
| fantasma do poço/banheiro (susto forte) | `fantasma` |
| fantasma comum (atravessa paredes) | `fantasma_2` |
| capa flutuante | `capa_flutuante` |
| antigo dono da cabana (zumbi lento) | `zumbi_velho` |
| zumbi mulher (engatinha) | `zumbi_mulher` |
| goblin palhaço | `goblin_palhaco` |
| fada má (pequena, voa) | `fada_ma` |
| espectro que apaga a lanterna (nome próprio, não "Dementador") | `phantom` |
| forma final da Bruxa / espectro do porão | `monstro_7` |
| **chefe** | `bruxa` |

**Fase 4 — Pirâmide** (a maior fase, em duas partes)
*Parte A — por fora: acampamento do exército do Feiticeiro*
| Papel | Modelo |
|---|---|
| guardas comuns | `cavaleiro_negro_2` |
| carrasco | `monstro_13` |
| lutador | `monstro_11` |
| carcereiro (jaula de prisioneiros da expedição) | `monstro_3` |
| general (chefe de área) | `monstro_guerreiro` |
| touro infernal (investidas) | `minotauro` (é um touro) |
| **gigante imbatível (fugir)** | `titan` (gigante de lava) |

*Parte B — por dentro: o túmulo*
| Papel | Modelo |
|---|---|
| múmia comum (a mais frequente) | `mumia_2` |
| múmia de elite (faraó listrado) | `mumia_3` |
| Faraó guardião (mini-chefe dourado) | `mumia` |
| sacerdote de Anúbis (ressuscita múmias) | `monstro_12` |
| guardião esqueleto (cavaleiro) | `esqueleto_templario` |
| esqueletos de espada / arqueiros | `esqueleto_espada`, `esqueleto_arqueiro`, `esqueleto_arqueiro_2` |
| comedor de cadáveres das tumbas | `zumbi` |
| cão de três cabeças (guarda a porta do trono) | `monstro_3_cabecas` |
| guarda-costas do Feiticeiro (mini-chefe) | `cavaleiro_negro` |
| **penúltimo chefe** | `feiticeiro_sem_cabeca` (invoca o demônio `monstro_2`) |
| **chefe final** (sala do trono, como na referência) | `anubis` |

Retirado: `fada_4` (lembrava personagem famosa). Reserva: `elfa`.

## Heróis jogáveis (10 na tela de escolha; só o escolhido é carregado no jogo)
| Estilo | Herói (arquivo) |
|---|---|
| Corpo a corpo | Cavaleiro (`guerreiro_6`), Assassina da katana (`guerreira`), Gladiador (`apartano`), Templário (`templario`), Viking (`viking_2`) |
| À distância | Elfa arqueira (`elfa_4`), Caçador com arco (`guerreiro_3`), Ágil das facas (`guerreira_2`) |
| Magia | Mago de fogo (`Elfo`), Paladino da luz (`Guerreiro`) |

Mesma base de animação (Mixamo: andar, correr, pular); muda o ataque e um poder especial por herói.
Ordem de montagem: guerreiro_6 → elfa_4 → Elfo (um de cada estilo); os outros 7 depois que o jogo estiver jogável.

## NPCs — todos no vilarejo (Fase 1, a base)
NPCs **só no vilarejo**: pirâmide, cabana e floresta ficam só com o herói e as criaturas (mais solidão, mais medo).
No vilarejo eles dão volume e vida (moradores assustados, conversas, quem pedir ajuda); por isso o vilarejo tem
**pouquíssimos inimigos** — só os bandidos do treino e, conforme escurece, zumbis, o padre amaldiçoado e o vampiro.

| NPC (arquivo) | Papel no vilarejo |
|---|---|
| `guerreiro_bonito` | líder da expedição que abriu o túmulo e trouxe a maldição; voltou arrependido |
| `viking` | mercenário sobrevivente da expedição, assustado; dá dicas |
| `guerreiro_5` | ferreiro (melhora as armas do herói) |
| `GUERREIRO_2` | guarda do vilarejo (portões, explica a maldição) |
| `sparta` | prisioneiro amaldiçoado nas celas (resgate, missão extra) |
| `cavaleiro_8` | capitão da guarda (chefe dos guardas; defende o portão com o herói) |
| `cavaleiro` | guarda do portão (leve, braços abertos) |
| `cavaleiro_r` + `guarda` | **casal** de guardas: patrulham a praça e a prisão juntos; dão missões de caça |
| `npc_monge` | monge da igreja: conta a história do Feiticeiro e protege os moradores dentro da igreja |
| `npc_13` + `npc_10` | **casal**: ela é dona da taverna (comida que cura, boatos); ele é o coveiro (chave do cemitério; "meu marido foi ao cemitério e não voltou" → missão) |
| `npc_12` + `npc_11` | **casal** da fazenda na saída do vilarejo: um cuida da fazenda, o outro é o mensageiro |
| `npc_1` | moleiro (do moinho no morro), senhor mais velho |
| `npc_7` + `npc_4` | **casal** da padaria / barraca da feira |
| `npc_2` + `npc_3` | **casal** jovem: ela some durante a maldição e ele pede ao herói para encontrá-la (missão) |
| `npc_5` + `npc_6` | **casal** que mora perto do cemitério e da igreja; viram a maldição chegar primeiro |

Os NPCs ficam leves (10–15 mil triângulos); só os que andam ganham esqueleto, os outros ficam numa pose.
Vários vieram de braços abertos (npc_1–6, 11–13, cavaleiro, cavaleiro_8): pose ideal para pôr esqueleto.
Total: 21 NPCs (5 heróis reserva + 16 NPCs próprios). Em 2026-12-09: `sparta` virou NPC (no lugar do `apartano`, que virou
herói) e o `viking_2` passou a ser herói.
A expedição: `guerreiro_bonito` e `viking` contam no vilarejo o que aconteceu; na pirâmide há diários e a jaula com
outros membros da expedição (resgate).

## Observações técnicas (16 heróis + 58 criaturas analisados)
- Todos sem esqueleto; quase todos pesados (0,4–5 milhões de triângulos) → reduzir para ~30 mil (heróis) e
  10–15 mil (NPCs); `guerreiro_6` já vem com 10 mil.
- Alguns arquivos usam compressão meshopt (abrir com gltf-transform) e todos Draco/WebP.
- Armas fundidas na mão (guerreira, sparta) acompanham a mão; capas e mantos acompanham o tronco.
- Nenhuma criatura tem esqueleto; vão de 10 mil (`capa_flutuante`) a 5,4 milhões (`minotauro_3`) → reduzir para
  15–30 mil (comuns) e até ~50 mil (chefes). Criaturas de 4+ pernas (aranhas, touro, cão) precisam de esqueleto próprio.
- Evitar nomes/visuais de personagens de outras obras (ex.: "aragorn", "Dementador", "Colossus").
