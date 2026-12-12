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
	menus.continuar.connect(continuar_jogo)
	escolha.escolhido.connect(func(id): escolha.visible = false; Missoes.reiniciar(); iniciar_vilarejo(id, "dia", "sul", true))
	Audio.tocar_tema(2.5)   # música do menu (Bloco 7)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest="):
			var t: Node = load("res://scripts/tests/autotest.gd").new(); t.args = args; add_child(t)

## "Continuar": lê o jogo salvo, põe o progresso de volta e abre a fase do último Baú das Almas aberto,
## com o herói na frente dele.
func continuar_jogo() -> bool:
	var d := Salvamento.ler()
	if d.is_empty(): return false
	Salvamento.restaurar(d)
	var h := String(d.heroi)
	var f: Node3D
	match String(d.fase):
		"floresta": f = iniciar_floresta(h)
		"cabana": f = iniciar_cabana(h)
		"piramide": f = iniciar_piramide(h)
		_: f = iniciar_vilarejo(h, Missoes.clima_vilarejo())
	var b: BauAlmas = f.get("bau")
	var heroi: Heroi = f.get("heroi")
	if b and heroi:
		heroi.spawn(b.ponto_frente(), b.yaw_frente())
		if "volta" in f: f.set("volta", b.ponto_frente())
	if heroi and d.has("pocoes"): heroi.pocoes = int(d.pocoes)
	Events.toast.emit("Jogo carregado.", "aviso")
	return true

func em_menu() -> bool:
	return modo != Modo.JOGANDO

## Fase 1: o herói escolhido chega ao vilarejo.
func iniciar_vilarejo(heroi: String, clima := "dia", chegada := "sul", abertura := false) -> Vilarejo:
	if fase: fase.queue_free()
	fase = Vilarejo.new(heroi, clima, chegada); fase.abertura = abertura; add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

## Fase 2: a floresta amaldiçoada (pela trilha ao norte do vilarejo).
func iniciar_floresta(heroi: String) -> Floresta:
	if fase: fase.queue_free()
	fase = Floresta.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

## Fase 3: a cabana abandonada da Bruxa (pela placa ao lado da trilha da floresta).
func iniciar_cabana(heroi: String) -> Cabana:
	if fase: fase.queue_free()
	fase = Cabana.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

func iniciar_piramide(heroi: String) -> Piramide:
	if fase: fase.queue_free()
	fase = Piramide.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

## Arena de treino (usada nos testes de controle).
func iniciar_treino(heroi: String) -> ArenaTreino:
	if fase: fase.queue_free()
	fase = ArenaTreino.new(heroi); add_child(fase)
	Audio.trilha("", "vilarejo_noite")
	menus.visible = false; modo = Modo.JOGANDO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

func voltar_menu() -> void:
	if fase: fase.queue_free(); fase = null
	menus.visible = true; menus.mostrar_principal(); modo = Modo.MENU
	Audio.parar_ambiente(); Audio.musica_fase = ""
	Audio.tocar_tema()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(e: InputEvent) -> void:
	if modo == Modo.JOGANDO and e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		voltar_menu()
	elif modo == Modo.JOGANDO and e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
