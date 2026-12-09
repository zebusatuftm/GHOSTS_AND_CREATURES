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
		"modelos": await _modelos()
		_: check(false, "suíte desconhecida: " + suite)
	print("RESULTADO: %d verificações, %d falhas" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _base() -> void:
	await get_tree().process_frame
	check(get_parent().name == "Main", "cena principal carregou")
	check(Engine.has_singleton("Events") or get_node_or_null("/root/Events") != null, "Events (autoload) presente")
	check(Engine.max_fps == 30, "limite de 30 FPS ativo")
	await shot("base_titulo")

## Carrega todos os modelos reduzidos, confere triângulos e desenha cada pasta numa grade (captura por pasta).
func _modelos() -> void:
	get_parent().get_node("Titulo").visible = false
	var limites := {"herois": 31000, "npcs": 12500, "criaturas": 26000, "chefes": 51000}
	var total := 0
	for pasta in ["herois", "npcs", "criaturas", "chefes"]:
		var dir := "res://assets/modelos/%s/" % pasta
		var nomes: Array = []
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".glb"): nomes.append(f)
		nomes.sort()
		var cena := Node3D.new(); get_parent().add_child(cena)
		var cols := 8; var passo := 2.4
		var maior := 0
		for i in nomes.size():
			var ps: PackedScene = load(dir + nomes[i])
			if ps == null: check(false, "carregou " + nomes[i]); continue
			var m: Node3D = ps.instantiate(); cena.add_child(m)
			m.position = Vector3((i % cols) * passo, 0, -(i / cols) * passo * 1.3)
			var tris := 0
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				for s in mi.mesh.get_surface_count():
					var arr = mi.mesh.surface_get_arrays(s)
					tris += (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] else arr[Mesh.ARRAY_VERTEX].size()) / 3
			maior = maxi(maior, tris); total += 1
			if tris > limites[pasta]: check(false, "%s/%s tem %d triângulos (limite %d)" % [pasta, nomes[i], tris, limites[pasta]])
		check(nomes.size() > 0 and maior <= limites[pasta], "%s: %d modelos carregados, maior = %d triângulos" % [pasta, nomes.size(), maior])
		var linhas := ceili(nomes.size() / float(cols))
		var cam := Camera3D.new(); cena.add_child(cam)
		cam.position = Vector3((cols - 1) * passo / 2.0, 1.2 + linhas * 1.4, 4.0 + linhas * 2.2)
		cam.look_at(Vector3((cols - 1) * passo / 2.0, 0.9, -(linhas - 1) * passo * 0.65)); cam.fov = 50; cam.current = true
		var luz := DirectionalLight3D.new(); cena.add_child(luz); luz.rotation_degrees = Vector3(-40, 20, 0)
		var env := WorldEnvironment.new(); env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.12, 0.12, 0.13)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.5, 0.5, 0.5)
		cena.add_child(env)
		for k in 3: await get_tree().process_frame
		await shot("modelos_" + pasta)
		cena.queue_free(); await get_tree().process_frame
	print("  total de modelos: ", total)
