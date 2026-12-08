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
| Fase | Cenário | Medo | Inimigos | Chefe |
|---|---|---|---|---|
| 1 | Dentro da Pirâmide | claustrofobia, corredores, armadilhas | múmias, esqueletos (espada, arqueiro, templário) | Anúbis |
| 2 | Cabana abandonada | silêncio, sustos | fantasmas, capa flutuante, zumbi mulher, goblin palhaço, fada má | Bruxa (+ "Dama de Branco": fantasma, modelo `elfa`) |
| 3 | Floresta amaldiçoada | lugar aberto, neblina, se perder | duendes, goblin templário, monstro aranha, ogro, monstros | Druida Corrompido (modelo `druida`) |
| 4 | Vilarejo amaldiçoado | clímax; muitos moradores (NPCs) e poucos inimigos | alguns zumbis, vampiro, cavaleiros negros | Feiticeiro sem Cabeça (gigante antes: titã/khali) |

Aliados: fadas (luzes que guiam no escuro). Monstros "monstro 1–14": ver as imagens antes de decidir.

## Heróis jogáveis (tela de escolha; só o escolhido é carregado no jogo)
| Estilo | Herói (arquivo) |
|---|---|
| Corpo a corpo | Cavaleiro (`guerreiro_6`), Assassina da katana (`guerreira`), Espartano (`sparta`) |
| À distância | Elfa arqueira (`elfa_4`), Caçador com arco (`guerreiro_3`), Ágil das facas (`guerreira_2`) |
| Magia | Mago de fogo (`Elfo`), Paladino da luz (`Guerreiro`) |

Mesma base de animação (Mixamo: andar, correr, pular); muda o ataque e um poder especial por herói.
Ordem de montagem: guerreiro_6 → elfa_4 → Elfo (um de cada estilo); os outros 5 depois que o jogo estiver jogável.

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
| `NPC 1–13`, `npc monge`, `guarda` (ainda a analisar) | moradores, monge (conta a história do feiticeiro), guardas |

Os NPCs ficam leves (10–15 mil triângulos); só os que andam ganham esqueleto, os outros ficam numa pose.
Na história, a expedição é contada por lembranças/diários na pirâmide (sem personagens lá dentro).

## Observações técnicas (dos 16 modelos de heróis analisados)
- Todos sem esqueleto; quase todos pesados (0,4–5 milhões de triângulos) → reduzir para ~30 mil (heróis) e
  10–15 mil (NPCs); `guerreiro_6` já vem com 10 mil.
- Alguns arquivos usam compressão meshopt (abrir com gltf-transform) e todos Draco/WebP.
- Armas fundidas na mão (guerreira, sparta) acompanham a mão; capas e mantos acompanham o tronco.
- Evitar nomes/visuais de personagens de outras obras (ex.: "aragorn", "Dementador", "Colossus").
