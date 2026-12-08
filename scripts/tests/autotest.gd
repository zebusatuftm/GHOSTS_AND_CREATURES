extends Node
## Testes automáticos. Uso: godot --path . -- --autotest=<suíte> [--shots=<pasta>]
var args: Array = []
var shots_dir := ""
var suite := "base"
var failures := 0
var checks := 0

func _ready() -> void:
	for a in args:
		if a.begins_with("--autotest="): suite = a.substr(11)
		if a.begins_with("--shots="): shots_dir = a.substr(8)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lim := float(OS.get_environment("GC_LIMITE")) if OS.has_environment("GC_LIMITE") else 600.0
	get_tree().create_timer(maxf(30.0, lim - 20.0), true, false, true).timeout.connect(func():
		print("ERRO: TEMPO LIMITE INTERNO — suíte \"%s\" (verificações: %d, falhas: %d)" % [suite, checks, failures])
		get_tree().quit(3))
	call_deferred("_run")

func check(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  [OK] ", what)
	else: failures += 1; print("  [FALHOU] ", what)

func shot(name: String) -> void:
	if shots_dir == "": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))
	print("  [captura] ", name)

func _run() -> void:
	print("-- TESTE ", suite)
	match suite:
		"base": await _base()
		_: check(false, "suíte desconhecida: " + suite)
	print("RESULTADO: %d verificações, %d falhas" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _base() -> void:
	await get_tree().process_frame
	check(get_parent().name == "Main", "cena principal carregou")
	check(Engine.has_singleton("Events") or get_node_or_null("/root/Events") != null, "Events (autoload) presente")
	check(Engine.max_fps == 30, "limite de 30 FPS ativo")
	await shot("base_titulo")
