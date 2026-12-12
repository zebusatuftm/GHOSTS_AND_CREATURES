# Créditos de assets

- `assets/animacoes/andar_correr.glb` — animações "Walking" e "Running" do Mixamo (Adobe, uso gratuito em jogos),
  reaproveitadas do projeto ENERGIA ZERO.
- Modelos em `assets/modelos/` — enviados pelo autor do jogo (reduzidos com `tools/modelos/reduzir.py`).
- `assets/texturas/` (exceto `folhas/` e `capim/`, geradas pelo projeto), `assets/props/` e `assets/ceus/` —
  Poly Haven (polyhaven.com), licença **CC0**: texturas damaged_plaster, rough_wood, roof_slates_02, red_brick_03,
  old_stone_wall, stone_wall_04, cobblestone_floor_08, brown_mud, leafy_grass, weathered_brown_planks,
  bark_brown_02, rough_linen, bark_willow, mossy_rock, forest_leaves_02, mud_forest, dark_rock; modelos wine_barrel_01, wooden_crate_01/02, wooden_bucket_01, wicker_basket_01,
  wooden_lantern_01, tree_stump_01, shrub_03, wooden_stool_01, round_wooden_table_01, wooden_ladder,
  stone_fire_pit; céus kloofendal_48d_partly_cloudy_puresky, qwantani_dusk_2_puresky, qwantani_night_puresky.
- `assets/cenario/vilarejo/` — peças geradas pelo projeto em Blender (`tools/cenario/vilarejo_pecas.py`).
- `assets/cenario/floresta/` — peças geradas pelo projeto em Blender (`tools/cenario/floresta_pecas.py`).
- Poly Haven (CC0): texturas dark_wooden_planks e wood_floor_worn (Cabana).
- `assets/cenario/cabana/` — peças geradas pelo projeto em Blender (`tools/cenario/cabana_pecas.py`); `assets/texturas/teia/teia.png` desenhada pelo projeto (CC0).
- Poly Haven (CC0): modelos lantern_chandelier_01, wine_bottles_01, jug_01, wooden_bowl_01, kite_shield,
  wooden_barrels_01, wooden_table_02, painted_wooden_bench, wooden_display_shelves_01, carved_wooden_plate, wooden_axe
  (interior da taverna; baixados por `tools/cenario/baixar_polyhaven.py`).
- `assets/audio/ambiente/igreja.ogg` e `igreja_noite.ogg` — sintetizados pelo projeto (órgão, coro, vento; `tools/audio/gerar_interiores.py`, CC0).
- `assets/audio/ambiente/casa.ogg` e `casa_noite.ogg` — sintetizados pelo projeto (`tools/audio/gerar_interiores.py`, CC0).
  Vitrais da igreja, tapetes e tapeçarias das casas desenhados por código (`scripts/fases/interior.gd`, CC0).
- `assets/audio/ambiente/taverna.ogg` — gerado pelo projeto (`tools/audio/gerar_interiores.py`) com as falas dos moradores
  (Kokoro, do próprio projeto) abafadas e sobrepostas, lareira e canecas sintetizadas (CC0).
- Poly Haven (CC0): texturas dense_sand e large_sandstone_blocks_01 (Pirâmide).
- `assets/cenario/piramide/` — peças geradas pelo projeto em Blender (`tools/cenario/piramide_pecas.py`); `assets/texturas/hieroglifos/hieroglifos.png` desenhada pelo projeto (CC0).

## Estátuas egípcias (Pirâmide, Prompt 5.2) — Sketchfab, CC0 Public Domain (escaneamentos de museus)
Reduzidas para 12 mil faces (16 mil a tampa) e altura de 1 m pelo projeto; ficam em `assets/cenario/estatuas/`.
- `thoth.glb` — "Thoth, c. 644 BCE - 30 CE", Minneapolis Institute of Art (artsmia), sketchfab.com/3d-models/394a94722862460e8cefab54b4bed7bf
- `sekhmet.glb` — "Goddess Sekhmet, 1320-656 BCE", artsmia, sketchfab.com/3d-models/160b5a18fa994fcdb4bef96e5c1f1c4a
- `osiris.glb` — "God Osiris, 644-30 BCE", artsmia, sketchfab.com/3d-models/b765d64e642f4c09aeec8c4da384efca
- `isis.glb` — "Goddess Isis, c. 664 BCE - 30 CE", artsmia, sketchfab.com/3d-models/8cd1f63c87a143c7b6c8cda8cf6b644f
- `horus.glb` — "Horus, c. 2000-1570 BCE", artsmia, sketchfab.com/3d-models/839a29d2f176467991d6f5f2ccb6a410
- `apis.glb` — "Apis Bull, c. 664 BCE - 30 CE", artsmia, sketchfab.com/3d-models/8f3c2abe63754b1cbb0f4010c4215538
- `tampa_sarcofago.glb` — "Sarcophagus lid", danielpett, sketchfab.com/3d-models/d7fe1122c51941f59b81e96c2be341ed

## Música
- `assets/audio/musica/the_room_that_isnt_there.mp3` — "The Room That Isn't There", enviada pelo autor do jogo
  (menu principal e cena final).

## Músicas das fases, ambientes e efeitos sonoros
- `assets/audio/musica/{vilarejo,floresta,cabana,piramide,chefe}.ogg`, `assets/audio/ambiente/` (8 ambientes) e
  `assets/audio/sfx/` (52 efeitos) — feitos pelo próprio projeto por síntese de som (`tools/audio/gerar_sons.py`,
  numpy/scipy, conversão com ffmpeg). Sem gravações de terceiros. Licença: CC0 (domínio público).
- `assets/audio/sfx/sussurro_*.ogg` — frases ditas pelo Kokoro-82M (Apache 2.0) e transformadas em sussurro pelo
  projeto (`tools/audio/gerar_sussurros.py`).

## Vozes
- `assets/audio/vozes/` — falas geradas pelo projeto com o Kokoro-82M (hexgrad, licença Apache 2.0), versão ONNX
  (kokoro-onnx, thewh1teagle, MIT), vozes pf_dora, pm_alex e pm_santa; fonética pelo espeak-ng.

## Ferramentas (8.2)
- Versões leves dos moradores (`assets/modelos/lod/`) geradas a partir dos próprios modelos do jogo com Blender e
  PyMeshLab (GPL, só usado como ferramenta; nada dele vai no jogo).

## Fonte do HUD
- `assets/fontes/Cinzel.ttf` — fonte Cinzel, de Natanael Gama (Google Fonts), licença SIL Open Font License 1.1
  (texto em `assets/fontes/OFL_Cinzel.txt`). Usada nos nomes, números e avisos do HUD e na barra dos chefes.

## Baú das Almas (ponto de salvamento)
- `assets/modelos/bau_almas/bau_almas.glb` — "Treasure Chest", Poly Haven (polyhaven.com/a/treasure_chest), licença
  CC0. Reduzido de 103 mil para 12 mil triângulos pelo projeto (Blender); as almas e o brilho azul são efeitos do jogo.
