extends Node
## Cena principal: menu (por enquanto). As fases entram a partir do Bloco 1.
enum Modo { MENU, JOGANDO, PAUSA }
var modo := Modo.MENU
var menus: Control

func _ready() -> void:
	var camada := CanvasLayer.new(); add_child(camada)
	menus = load("res://scripts/interface/menus.gd").new(); menus.name = "Menus"; camada.add_child(menus)
	menus.novo_jogo.connect(func(): Events.toast.emit("A escolha de herói chega no Prompt 1.3.", "info"))
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest="):
			var t: Node = load("res://scripts/tests/autotest.gd").new(); t.args = args; add_child(t)

func em_menu() -> bool:
	return modo != Modo.JOGANDO
