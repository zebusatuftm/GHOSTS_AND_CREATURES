# CLAUDE.md — instruções do projeto GHOSTS AND CREATURES

## No início de TODA sessão
0. Siga o `REGRAS_PADRAO.md` (regras de trabalho, autocrítica visual, teste rápido e desempenho).
1. Leia `GAME_DESIGN.md` (história, fases, heróis, NPCs e criaturas).
2. Leia `referencias/REFERENCIAS.md` e as imagens da pasta (norte da direção de arte de cada fase).
3. Veja em `STATUS.md` o que está feito e o próximo passo; a lista completa de tarefas está em `PROMPTS_BLOCOS.md`.
   **Trabalho por BLOCOS inteiros** (pedido do usuário em 2026-12-10): fazer todos os prompts de um bloco em
   sequência (com testes, autocrítica, commit e push a cada prompt), mostrar o resultado do bloco completo e seguir
   para o próximo bloco.
4. Lições do jogo anterior: `LICOES_PARA_NOVO_JOGO.md` no repositório `zebusatuftm/ENERGIA_ZERO`.

## Regras de trabalho
- Responda sempre em **português simples**; o usuário não programa.
- Godot 4.3, Forward+, GDScript. Não mude a jogabilidade já aprovada sem pedido explícito.
- Commit e `git push` (repositório `zebusatuftm/GHOSTS_AND_CREATURES`, ramo `main`) antes e depois de cada etapa:
  o servidor da nuvem é temporário.
- Só ferramentas e assets gratuitos (CC0 ou compatível), com crédito em `CREDITOS_ASSETS.md`.
- **Tempo limite de 10 minutos em todo teste, captura e medição** (`tools/limite.sh`); uma execução do Godot por vez.
- **Notebook do usuário: Intel Core i5-1334U + Iris Xe.** Meta: 30 FPS em 1080p no preset Médio com FSR.
  Médio ≤ 1.500 chamadas de desenho e ≤ 1 milhão de primitivas por ponto; Baixo ≤ 1.400 e ≤ 700 mil.
- **Cenários: autocrítica obrigatória** comparando a captura do jogo com a imagem de referência (ver `REGRAS_PADRAO.md`).
- Ao final de TODA tarefa, atualize o `STATUS.md` (FEITO com data, PENDENTE, PRÓXIMOS PASSOS).
- **Quando o usuário disser "próximo":** execute o primeiro item de PRÓXIMOS PASSOS do `STATUS.md` e pare para aprovação.
