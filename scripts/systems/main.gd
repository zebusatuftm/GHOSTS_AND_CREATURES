extends Node
## Cena principal: menu e, por enquanto, a arena de treino (Prompt 1.2). As fases entram a partir do Bloco 2.
enum Modo { MENU, JOGANDO, PAUSA }
var modo := Modo.MENU
var menus: Control
var fase: Node3D = null

func _ready() -> void:
	var camada := CanvasLayer.new(); camada.layer = 10; add_child(camada)
	menus = load("res://scripts/interface/menus.gd").new(); menus.name = "Menus"; camada.add_child(menus)
	menus.novo_jogo.connect(func(): iniciar_treino("guerreiro_6"))
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest="):
			var t: Node = load("res://scripts/tests/autotest.gd").new(); t.args = args; add_child(t)

func em_menu() -> bool:
	return modo != Modo.JOGANDO

## Provisório até a escolha de herói (Prompt 1.3): entra direto na arena de treino com o Cavaleiro.
func iniciar_treino(heroi: String) -> ArenaTreino:
	if fase: fase.queue_free()
	fase = ArenaTreino.new(heroi); add_child(fase)
	menus.visible = false; modo = Modo.JOGANDO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return fase

func voltar_menu() -> void:
	if fase: fase.queue_free(); fase = null
	menus.visible = true; menus.mostrar_principal(); modo = Modo.MENU
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(e: InputEvent) -> void:
	if modo == Modo.JOGANDO and e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		voltar_menu()
	elif modo == Modo.JOGANDO and e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
