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

## PENDENTE
- Nenhum modelo tem esqueleto ainda (feito por personagem nos blocos 1–6).

## PRÓXIMOS PASSOS
1. Prompt 1.1 — esqueleto e pesos do Cavaleiro (`guerreiro_6`), andar/correr do Mixamo, teste de poses.
2. Prompt 1.2 — controle em 3ª pessoa, câmera, lanterna e ataque.
