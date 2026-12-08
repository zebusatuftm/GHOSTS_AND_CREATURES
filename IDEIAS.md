# GHOSTS AND CREATURES — idealização (rascunho, ainda não aprovado para começar)

Jogo 3D de terror em Godot 4.3, feito com as lições do ENERGIA ZERO
(ver `LICOES_PARA_NOVO_JOGO.md` no repositório `zebusatuftm/ENERGIA_ZERO`).

## Estilo
**Misto:** há combate, mas é arriscado — recursos limitados e alguns inimigos (gigantes) que só dá para evitar ou
fugir. Clima de terror: escuridão, neblina, sustos, silêncio. Notebook fraco (Iris Xe): 30 FPS, preset Médio.

## História (ideia)
Um feiticeiro que buscava a imortalidade foi decapitado e selado dentro de uma pirâmide. Uma expedição abre o túmulo
e liberta a maldição, que se espalha pela cabana, pela floresta e chega ao vilarejo, onde acontece o confronto final.

**Vilão principal:** FEITICEIRO SEM CABEÇA (chefe final, Fase 4).

## Fases
| Fase | Cenário | Medo | Chefe |
|---|---|---|---|
| 1 | Dentro da Pirâmide | claustrofobia, corredores, armadilhas | Anúbis (`anubis`) |
| 2 | Cabana abandonada | silêncio, sustos | Bruxa (`bruxa`) |
| 3 | Floresta amaldiçoada | lugar aberto, neblina, se perder | Druida Corrompido (`druida`) |
| 4 | Vilarejo amaldiçoado | clímax; muitos NPCs e poucos inimigos | Feiticeiro sem Cabeça (`feiticeiro_sem_cabeca`) |

## Criaturas por fase (58 modelos analisados — sugestão, ainda a aprovar)
**Fase 1 — Pirâmide**
| Papel | Modelo |
|---|---|
| múmia comum (a mais frequente) | `mumia_2` |
| múmia de elite (faraó listrado) | `mumia_3` |
| Faraó guardião (mini-chefe dourado) | `mumia` |
| sacerdote de Anúbis (ressuscita múmias) | `monstro_12` |
| guardião esqueleto (cavaleiro) | `esqueleto_templario` |
| esqueletos de espada / arqueiros | `esqueleto_espada`, `esqueleto_arqueiro`, `esqueleto_arqueiro_2` |
| comedor de cadáveres das tumbas | `zumbi` |
| **chefe** | `anubis` |

**Fase 2 — Cabana**
| Papel | Modelo |
|---|---|
| fantasma principal (some e aparece) | `fantasma_4` |
| Dama de Branco (flutua) | `fantasma_3` (substitui a `elfa`) |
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

**Fase 3 — Floresta**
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
| *aliada:* fada guia (luz no escuro) | `fada` |

**Fase 4 — Vilarejo** (poucos inimigos, muitos NPCs)
| Papel | Modelo |
|---|---|
| moradores zumbificados | `zumbi_3` |
| guarda comum | `cavaleiro_negro_2` |
| guarda-costas do Feiticeiro (mini-chefe) | `cavaleiro_negro` |
| general / chefe de uma área do vilarejo | `monstro_guerreiro` |
| carrasco | `monstro_13` |
| lutador do Feiticeiro | `monstro_11` |
| carcereiro (prisão do `apartano`) | `monstro_3` |
| padre amaldiçoado da igreja | `monstro_10` |
| nobre vampiro (chefe secundário) | `vampiro` |
| dupla de saqueadores | `bandido`, `bandida` |
| cão de três cabeças (portão) | `monstro_3_cabecas` |
| touro infernal (investidas) | `minotauro` (é um touro) |
| demônio invocado na luta final | `monstro_2` |
| **gigante imbatível antes do chefe** | `titan` (gigante de lava) |
| **chefe final** | `feiticeiro_sem_cabeca` |

Retirado: `fada_4` (lembrava personagem famosa). Reserva: `elfa`.

## Heróis jogáveis (9 na tela de escolha; só o escolhido é carregado no jogo)
| Estilo | Herói (arquivo) |
|---|---|
| Corpo a corpo | Cavaleiro (`guerreiro_6`), Assassina da katana (`guerreira`), Espartano (`sparta`), Templário (`templario`) |
| À distância | Elfa arqueira (`elfa_4`), Caçador com arco (`guerreiro_3`), Ágil das facas (`guerreira_2`) |
| Magia | Mago de fogo (`Elfo`), Paladino da luz (`Guerreiro`) |

Mesma base de animação (Mixamo: andar, correr, pular); muda o ataque e um poder especial por herói.
Ordem de montagem: guerreiro_6 → elfa_4 → Elfo (um de cada estilo); os outros 6 depois que o jogo estiver jogável.

## NPCs — todos no vilarejo (Fase 4)
NPCs **só no vilarejo**: pirâmide, cabana e floresta ficam só com o herói e as criaturas (mais solidão, mais medo).
No vilarejo eles dão volume e vida (moradores assustados, conversas, quem pedir ajuda); por isso a Fase 4 tem
**poucos inimigos** — o perigo vem do chefe final e de alguns zumbis/cavaleiros negros que surgem aos poucos.

| NPC (arquivo) | Papel no vilarejo |
|---|---|
| `guerreiro_bonito` | líder da expedição que abriu o túmulo e trouxe a maldição; voltou arrependido |
| `viking` | mercenário sobrevivente da expedição, assustado; dá dicas |
| `viking_2` | lenhador grandalhão; ajuda a bloquear uma rua |
| `guerreiro_5` | ferreiro (melhora as armas do herói) |
| `GUERREIRO_2` | guarda do vilarejo (portões, explica a maldição) |
| `apartano` | prisioneiro amaldiçoado nas celas (resgate, missão extra) |
| `cavaleiro_8` | capitão da guarda (chefe dos guardas; defende o portão com o herói) |
| `cavaleiro_r` | cavaleiro andarilho que chegou atrás da maldição; dá missões de caça |
| `cavaleiro` | guarda do portão (leve, braços abertos) |
| `guarda` | guarda com alabarda (vigia a praça/prisão) |
| `npc_monge` | monge da igreja: conta a história do Feiticeiro e protege os moradores dentro da igreja |
| `npc_13` + `npc_10` | **casal**: ela é dona da taverna (comida que cura, boatos); ele é o coveiro (chave do cemitério; "meu marido foi ao cemitério e não voltou" → missão) |
| `npc_12` + `npc_11` | **casal** da fazenda na saída do vilarejo: um cuida da fazenda, o outro é o mensageiro |
| `npc_1` | moleiro (do moinho no morro), senhor mais velho |
| `npc_4` | padeira / vendedora da feira |
| `npc_3` | filha da padeira; some durante a maldição (missão de encontrá-la) |
| `npc_6` | viúva de luto, perto do cemitério / da igreja |
| `npc_7` | rapaz órfão, ajudante da taverna; corre com recados |
| `npc_5` | morador comum (anda pelas ruas) |
| `npc_2` | camponês jovem (anda pelas ruas); bem leve |

Os NPCs ficam leves (10–15 mil triângulos); só os que andam ganham esqueleto, os outros ficam numa pose.
Vários vieram de braços abertos (npc_1–6, 11–13, cavaleiro, cavaleiro_8): pose ideal para pôr esqueleto.
Total: 22 NPCs (6 heróis reserva + 16 NPCs próprios).
Na história, a expedição é contada por lembranças/diários na pirâmide (sem personagens lá dentro).

## Observações técnicas (16 heróis + 58 criaturas analisados)
- Todos sem esqueleto; quase todos pesados (0,4–5 milhões de triângulos) → reduzir para ~30 mil (heróis) e
  10–15 mil (NPCs); `guerreiro_6` já vem com 10 mil.
- Alguns arquivos usam compressão meshopt (abrir com gltf-transform) e todos Draco/WebP.
- Armas fundidas na mão (guerreira, sparta) acompanham a mão; capas e mantos acompanham o tronco.
- Nenhuma criatura tem esqueleto; vão de 10 mil (`capa_flutuante`) a 5,4 milhões (`minotauro_3`) → reduzir para
  15–30 mil (comuns) e até ~50 mil (chefes). Criaturas de 4+ pernas (aranhas, touro, cão) precisam de esqueleto próprio.
- Evitar nomes/visuais de personagens de outras obras (ex.: "aragorn", "Dementador", "Colossus").
