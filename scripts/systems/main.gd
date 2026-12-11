extends Node
## Cena principal: menu e, por enquanto, a arena de treino (Prompt 1.2). As fases entram a partir do Bloco 2.
enum Modo { MENU, JOGANDO, PAUSA }
var modo := Modo.MENU
var menus: Control
var fase: Node3D = null
var escolha: Control

func _ready() -> void:
	var camada := CanvasLayer.new(); camada.layer = 10; add_child(camada)
	menus = load("res://scripts/interface/menus.gd").new(); menus.name = "Menus"; camada.add_child(menus)
	escolha = load("res://scripts/interface/escolha_heroi.gd").new(); escolha.name = "EscolhaHeroi"; escolha.visible = false
	camada.add_child(escolha)
	menus.novo_jogo.connect(func(): menus.visible = false; escolha.mostrar())
	escolha.cancelado.connect(func(): escolha.visible = false; menus.visible = true; menus.mostrar_principal())
	escolha.escolhido.connect(func(id): escolha.visible = false; Missoes.reiniciar(); iniciar_vilarejo(id, "dia", "sul", true))
	Audio.tocar_tema(2.5)   # música do menu (Bloco 7)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest="):
			var t: Node = load("res://scripts/tests/autotest.gd").new(); t.args = args; add_child(t)

func em_menu() -> bool:
	return modo != Modo.JOGANDO

## Fase 1: o herói escolhido chega ao vilarejo.
func iniciar_vilarejo(heroi: String, clima := "dia", chegada := "sul", abertura := false) -> Vilarejo:
	if fase: fase.queue_free()
	fase = Vilarejo.new(heroi, clima, chegada); fase.abertura = abertura; add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Audio.stop_music(2.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

## Fase 2: a floresta amaldiçoada (pela trilha ao norte do vilarejo).
func iniciar_floresta(heroi: String) -> Floresta:
	if fase: fase.queue_free()
	fase = Floresta.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Audio.stop_music(2.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

## Fase 3: a cabana abandonada da Bruxa (pela placa ao lado da trilha da floresta).
func iniciar_cabana(heroi: String) -> Cabana:
	if fase: fase.queue_free()
	fase = Cabana.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Audio.stop_music(2.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

func iniciar_piramide(heroi: String) -> Piramide:
	if fase: fase.queue_free()
	fase = Piramide.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Audio.stop_music(2.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

## Arena de treino (usada nos testes de controle).
func iniciar_treino(heroi: String) -> ArenaTreino:
	if fase: fase.queue_free()
	fase = ArenaTreino.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Audio.stop_music(2.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

func voltar_menu() -> void:
	if fase: fase.queue_free(); fase = null
	menus.visible = true; menus.mostrar_principal(); modo = Modo.MENU
	Audio.tocar_tema()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(e: InputEvent) -> void:
	if modo == Modo.JOGANDO and e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		voltar_menu()
	elif modo == Modo.JOGANDO and e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
