extends Node
## Cena principal. Por enquanto só a tela de título provisória; os blocos seguintes trocam isto pelo menu e as fases.
func _ready() -> void:
	Engine.max_fps = 30
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest="):
			var t: Node = load("res://scripts/tests/autotest.gd").new()
			t.args = args; add_child(t)
