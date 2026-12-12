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
	Cinematica.desligada = suite != "cenas"   # as cenas de cinema só rodam na suíte delas (Prompt 7.1)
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
		"menu": await _menu()
		"poses": await _poses()
		"npcs_rig": await _npcs_rig()
		"controle": await _controle()
		"retratos": await _retratos()
		"escolha": await _escolha()
		"vilarejo": await _vilarejo()
		"moradores": await _moradores()
		"treino": await _treino()
		"criaturas_rig": await _npcs_rig(CRIATURAS_RIG)
		"herois_rig": await _npcs_rig(HEROIS_RIG)
		"herois_poses": await _heroi_poses(OS.get_environment("GC_HEROIS").split(",") if OS.has_environment("GC_HEROIS") else HEROIS_RIG)
		"herois": await _herois(OS.get_environment("GC_HEROIS").split(",") if OS.has_environment("GC_HEROIS") else HeroisData.LISTA.filter(func(x): return x.has("poder")).map(func(x): return x.id))
		"floresta": await _floresta()
		"floresta_inimigos": await _floresta_inimigos()
		"floresta_especiais": await _floresta_especiais()
		"floresta_druida": await _floresta_druida()
		"cabana": await _cabana()
		"cabana_inimigos": await _cabana_inimigos()
		"cabana_bruxa": await _cabana_bruxa()
		"piramide": await _piramide()
		"piramide_tumulo": await _piramide_tumulo()
		"piramide_feiticeiro": await _piramide_feiticeiro()
		"piramide_anubis": await _piramide_anubis()
		"cenas": await _cenas()
		"vozes": await _vozes()
		"sons": await _sons()
		"viloes": await _viloes()
		"interiores": await _interiores()
		"igreja": await _igreja()
		"casas": await _casas()
		"mapa": await _mapa()
		"hud": await _hud()
		"salvar": await _salvar()
		"camera": await _camera_paredes()
		"dificuldade": await _dificuldade()
		"rapido": await _rapido()
		"perfil": await _perfil()
		"lod": await _lod()
		"percurso": await _percurso(OS.get_environment("GC_FASES").split(",") if OS.has_environment("GC_FASES") else ["vilarejo", "interiores", "floresta", "cabana", "piramide"])
		_: check(false, "suíte desconhecida: " + suite)
	print("RESULTADO: %d verificações, %d falhas" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _base() -> void:
	await get_tree().process_frame
	check(get_parent().name == "Main", "cena principal carregou")
	for n in ["Events", "Settings", "Audio"]: check(get_node_or_null("/root/" + n) != null, n + " (autoload) presente")
	await shot("base_titulo")

## Carrega todos os modelos reduzidos, confere triângulos e desenha cada pasta numa grade (captura por pasta).
func _modelos() -> void:
	get_parent().menus.visible = false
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

## Menu e configurações: botões, FPS (30/60, menu 20), presets, volumes, troca de tecla, controle e salvar/carregar.
func _menu() -> void:
	var m: Control = get_parent().menus
	await get_tree().process_frame
	for b in ["Novo jogo", "Continuar", "Configurações", "Sair"]: check(m.principal.get_node_or_null(b) != null, "botão " + b)
	await shot("menu_principal")
	check(m.size.x > 1000 and m.get_node("Fundo").size.x > 1000, "menu ocupa a tela inteira (%s)" % m.size)
	# FPS: com o limite forçado (como no jogo de verdade) o menu fica a 20; jogando, 30; F4 → 60
	Settings.forcar_limite = true
	await get_tree().process_frame; await get_tree().process_frame
	check(Engine.max_fps == Settings.FPS_MENU, "menu a %d FPS (agora: %d)" % [Settings.FPS_MENU, Engine.max_fps])
	get_parent().modo = get_parent().Modo.JOGANDO
	await get_tree().process_frame; await get_tree().process_frame
	check(Engine.max_fps == 30, "jogando a 30 FPS (agora: %d)" % Engine.max_fps)
	var f4 := InputEventKey.new(); f4.physical_keycode = KEY_F4; f4.pressed = true; Input.parse_input_event(f4)
	await get_tree().process_frame; await get_tree().process_frame
	check(Settings.fps_limit == 60 and Engine.max_fps == 60, "F4 troca para 60 FPS")
	Settings.toggle_fps(); await get_tree().process_frame
	check(Settings.fps_limit == 30, "F4 de novo volta a 30")
	get_parent().modo = get_parent().Modo.MENU; Settings.forcar_limite = false
	# configurações
	m.mostrar_config(); await get_tree().process_frame; await get_tree().process_frame
	var r: Rect2 = m.config.get_global_rect()
	check(get_viewport().get_visible_rect().encloses(r), "configurações dentro da tela (%s)" % r)
	check(m.config.visible and m.abas.get_tab_count() == 4, "configurações com 4 abas (Vídeo, Áudio, Controles, Jogo)")
	await shot("config_video")
	for i in [1, 2, 3]:
		m.abas.current_tab = i; await get_tree().process_frame; await shot("config_" + ["video", "audio", "controles", "jogo"][i])
	var q: OptionButton = m.abas.get_node("Vídeo").find_child("Qualidade", true, false)
	q.select(0); q.item_selected.emit(0); await get_tree().process_frame
	check(Settings.quality == "baixo" and is_equal_approx(get_viewport().scaling_3d_scale, 0.59), "preset Baixo: 3D a 59%% (agora %.2f)" % get_viewport().scaling_3d_scale)
	q.select(1); q.item_selected.emit(1); await get_tree().process_frame
	check(Settings.quality == "medio" and is_equal_approx(get_viewport().scaling_3d_scale, 0.67), "preset Médio: 3D a 67%")
	var sl: HSlider = m.abas.get_node("Áudio").find_child("music", true, false)
	sl.value = 0.3
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - linear_to_db(0.3)) < 0.5, "volume da música muda o canal Música")
	# trocar tecla pelo menu: clicar e apertar J
	m.abas.current_tab = 2; await get_tree().process_frame
	var bt: Button = m._botoes_teclas["move_forward"]
	check(r.encloses(bt.get_global_rect()), "botões das teclas cabem no painel")
	m._botoes_teclas["heal"].pressed.emit()
	var j := InputEventKey.new(); j.physical_keycode = KEY_J; j.pressed = true; Input.parse_input_event(j)
	await get_tree().process_frame; await get_tree().process_frame
	check(Settings.binds.heal == "key:J" and Input.is_action_pressed("heal") == false and InputMap.action_has_event("heal", j), "trocar a tecla de Usar cura para J")
	# controle PS5: R2 ataca, ✕ pula
	var r2 := InputEventJoypadMotion.new(); r2.axis = JOY_AXIS_TRIGGER_RIGHT; r2.axis_value = 1.0
	var x := InputEventJoypadButton.new(); x.button_index = JOY_BUTTON_A; x.pressed = true
	check(InputMap.event_is_action(r2, "attack") and InputMap.event_is_action(x, "jump"), "controle: R2 = atacar, ✕ = pular")
	# salvar e recarregar
	Settings.save_settings(); Settings.binds.heal = "key:R"; Settings.music = 0.9
	Settings.load_settings()
	check(Settings.binds.heal == "key:J" and is_equal_approx(Settings.music, 0.3), "configurações salvas e recarregadas")
	Settings.reset_binds(); Settings.music = 0.6; Settings.save_settings()
	m.mostrar_principal()

## Poses do personagem com esqueleto (Prompt 1.1): parado, andar, correr (Mixamo) e as poses do jogo, de frente e de
## lado. Uso: GC_HEROI=guerreiro_6 tools/run_tests.sh poses <pasta>
func _poses() -> void:
	get_parent().menus.visible = false
	var nome := OS.get_environment("GC_HEROI") if OS.has_environment("GC_HEROI") else "guerreiro_6"
	var cena := Node3D.new(); get_parent().add_child(cena)
	var chao := MeshInstance3D.new(); chao.mesh = PlaneMesh.new(); (chao.mesh as PlaneMesh).size = Vector2(60, 60)
	var mc := StandardMaterial3D.new(); mc.albedo_color = Color(0.18, 0.17, 0.16); chao.material_override = mc; cena.add_child(chao)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-45, 30, 0); sol.shadow_enabled = true; cena.add_child(sol)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.08, 0.08, 0.1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	cena.add_child(env)
	var p := Personagem.criar(nome)
	check(p.rig.skel != null and p.rig.skel.get_bone_count() == 17, "%s: esqueleto com 17 ossos" % nome)
	check(p.rig.joint_of.size() == 17, "todos os ossos ligados às articulações do jogo (%d)" % p.rig.joint_of.size())
	check(p.rig.clips.has("Walking") and p.rig.clips.has("Running"), "andar e correr do Mixamo carregados")
	var root: Node3D = p.root; cena.add_child(root)
	Equipamento.espada(p.rig.skel)
	var cam := Camera3D.new(); cena.add_child(cam); cam.fov = 40; cam.current = true
	var anim: HumanoidAnimator = p.anim
	var lista := [["parado", "idle", "", 0.0], ["andar", "walk", "", 1.5], ["correr", "run", "", 5.0],
		["golpe1_prep", "idle", "golpe1", 0.0, 0.33], ["golpe1_corte", "idle", "golpe1", 0.0, 0.58],
		["golpe2_prep", "idle", "golpe2", 0.0, 0.33], ["golpe2_corte", "idle", "golpe2", 0.0, 0.58],
		["golpe3_prep", "idle", "golpe3", 0.0, 0.33], ["golpe3_corte", "idle", "golpe3", 0.0, 0.58],
		["rolar_25", "idle", "rolar", 0.0, 0.3], ["rolar_50", "idle", "rolar", 0.0, 0.5], ["recuar", "idle", "recuar", 0.0, 0.5], ["pular", "jump", "", 0.0],
		["cair", "fall", "", 0.0], ["dano", "idle", "hurt", 0.0], ["interagir", "interact", "", 0.0], ["vitoria", "victory", "", 0.0]]
	var x := 0.0
	for item in lista:
		anim.set_state(item[1]); anim.one_shot = ""
		var dur := 0.5
		var tempo := 1.2
		if item[2] != "": anim.play(item[2], dur); tempo = dur * (item[4] if item.size() > 4 else 0.5)
		var t := 0.0
		while t < tempo:
			var dt := 1.0 / 30.0
			x += item[3] * dt; root.position = Vector3(0, 0, x)   # anda para a frente (+Z = frente do modelo)
			anim.update(dt, item[3] / 5.2)
			p.rig._process(dt)
			await get_tree().process_frame
			t += dt
		for vista in [["frente", Vector3(0, 1.05, 4.2)], ["lado", Vector3(4.2, 1.05, 0)]]:
			cam.position = root.position + vista[1]; cam.look_at(root.position + Vector3(0, 0.95, 0))
			await get_tree().process_frame
			await shot("pose_%s_%s" % [item[0], vista[0]])
	check(true, "%d poses capturadas" % lista.size())
	cena.queue_free()

## Moradores com esqueleto (Prompt 2.2): todos lado a lado, parados e andando, de frente e de lado.
const NPCS_RIG := ["npc_1", "npc_2", "npc_3", "npc_4", "npc_5", "npc_6", "npc_11", "npc_12", "npc_13",
	"cavaleiro", "GUERREIRO_2", "viking", "guerreiro_bonito", "bandido", "bandida"]
const HEROIS_RIG := ["guerreiro_6", "guerreira", "apartano", "templario", "viking_2", "elfa_4", "guerreiro_3", "guerreira_2", "Elfo", "Guerreiro"]
const CRIATURAS_RIG := ["duende_2", "goblin_templario", "minotauro_3", "colo", "ogro_3"]
func _npcs_rig(lista: Array = NPCS_RIG) -> void:
	get_parent().menus.visible = false
	var cena := Node3D.new(); get_parent().add_child(cena)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-40, 20, 0); cena.add_child(sol)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.1, 0.1, 0.12)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	cena.add_child(env)
	var ps := []
	for i in lista.size():
		var p := Personagem.criar(lista[i]); cena.add_child(p.root)
		p.root.position = Vector3((i - (lista.size() - 1) / 2.0) * (1.2 if lista.size() > 8 else 2.0), 0, 0); ps.append(p)
	check(ps.size() == lista.size(), "%d moradores com esqueleto carregados" % ps.size())
	var cam := Camera3D.new(); cena.add_child(cam); cam.fov = 40; cam.current = true
	var estados := [["parado", "idle", 0.0], ["andar", "walk", 1.5], ["rendido", "rendido", 0.0]]
	if lista != NPCS_RIG:   # heróis: também o meio dos golpes e da cambalhota (procura pedaços que se soltam)
		estados[2] = ["correr", "run", 5.0]
		estados += [["golpe1", "golpe1", 0.0, 0.55], ["golpe3", "golpe3", 0.0, 0.8], ["rolar", "rolar", 0.0, 0.55]]
	for estado in estados:
		for p in ps:
			(p.anim as HumanoidAnimator).set_state("idle" if estado.size() > 3 else estado[1])
			if estado.size() > 3: p.anim.play(estado[1], estado[3])
		for f in (int(estado[3] * 30.0 * 0.5) if estado.size() > 3 else 36):
			for p in ps: p.anim.update(1.0 / 30.0, estado[2] / 5.2); p.rig._process(1.0 / 30.0)
			await get_tree().process_frame
		for terco in 3:
			var lx := (terco - 1) * (5.8 if lista.size() > 8 else 3.6)
			cam.position = Vector3(lx, 1.0, 6.4 if lista.size() > 8 else 4.6); cam.look_at(Vector3(lx, 0.95, 0))
			await get_tree().process_frame
			await shot("npcs_%s_%d" % [estado[0], terco])
	cena.queue_free()

## Um herói por vez, de perto e de frente, em várias poses (para achar pedaços do modelo que se soltam).
func _heroi_poses(lista: Array) -> void:
	get_parent().menus.visible = false
	var cena := Node3D.new(); get_parent().add_child(cena)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-40, 20, 0); cena.add_child(sol)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.35, 0.37, 0.4)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	cena.add_child(env)
	var cam := Camera3D.new(); cena.add_child(cam); cam.fov = 40; cam.current = true
	cam.position = Vector3(0, 1.0, 4.2); cam.look_at(Vector3(0, 0.95, 0))
	var estados := [["parado", "idle", 0.0], ["andar", "walk", 1.5], ["correr", "run", 5.0], ["golpe1", "golpe1", 0.0, 0.55],
		["golpe2", "golpe2", 0.0, 0.55], ["golpe3", "golpe3", 0.0, 0.8], ["rolar", "rolar", 0.0, 0.55], ["lado", "run", 5.0],
		["costas", "walk", 1.5], ["hurt", "hurt", 0.0, 0.35]]
	for id in lista:
		var p := Personagem.criar(id); cena.add_child(p.root)
		for estado in estados:
			p.root.rotation.y = {"lado": PI / 2, "costas": PI}.get(estado[0], 0.0)
			(p.anim as HumanoidAnimator).set_state("idle" if estado.size() > 3 else estado[1])
			if estado.size() > 3: p.anim.play(estado[1], estado[3])
			for f in (int(estado[3] * 30.0 * 0.5) if estado.size() > 3 else 30):
				p.anim.update(1.0 / 30.0, estado[2] / 5.2); p.rig._process(1.0 / 30.0)
				await get_tree().process_frame
			await shot("pose_%s_%s" % [id, estado[0]])
		p.root.queue_free(); await get_tree().process_frame
	check(true, "%d heróis fotografados" % lista.size())
	cena.queue_free()

# ------------------------------------------------------------------ CONTROLE (Prompt 1.2)
func _fisica(seg: float) -> void:
	for i in int(ceil(seg * Engine.physics_ticks_per_second)): await get_tree().physics_frame

func _apertar(acao: String) -> void:
	Input.action_press(acao); await get_tree().physics_frame; await get_tree().physics_frame
	Input.action_release(acao)

## Controle em 3ª pessoa na arena de treino: andar, correr (gasta fôlego), cansar, esquivar (invulnerável),
## combo de ataque nos bonecos, lanterna com óleo, dano e cura, câmera contra o muro, morte e volta, desempenho.
func _controle() -> void:
	var main := get_parent()
	var arena: ArenaTreino = main.iniciar_treino("guerreiro_6")
	await _fisica(0.5)
	var h: Heroi = arena.heroi
	check(h.is_on_floor() and h.camera.current and main.modo == main.Modo.JOGANDO, "arena de treino carregou; herói no chão e câmera ativa")
	await shot("controle_inicio")
	# andar para a frente (W): vai para -Z, longe da câmera
	h.spawn(Vector3(-5, 0.1, 6), 0.0); await _fisica(0.3)   # corredor livre (sem bonecos à frente)
	var z0 := h.global_position.z
	Input.action_press("move_forward"); await _fisica(1.5)
	var andou := z0 - h.global_position.z
	var vel_andar := Vector2(h.velocity.x, h.velocity.z).length()
	check(andou > 4.0 and h.anim.state == "walk", "andar: %.1f m em 1,5 s (estado %s)" % [andou, h.anim.state])
	# correr
	var est0 := h.estamina
	Input.action_press("run"); await _fisica(1.0)
	var vel_correr := Vector2(h.velocity.x, h.velocity.z).length()
	check(vel_correr > vel_andar + 2.0 and h.estamina < est0 - 8.0 and h.anim.state == "run",
		"correr: %.1f m/s (andando %.1f), fôlego %.0f → %.0f" % [vel_correr, vel_andar, est0, h.estamina])
	await shot("controle_correndo")
	Input.action_release("move_forward"); Input.action_release("run")
	# cansar: fôlego zerado não deixa correr
	h.spawn(Vector3(0, 0.1, 4), 0.0); await _fisica(0.2)
	h.estamina = 3.0
	Input.action_press("move_back"); Input.action_press("run"); await _fisica(0.8)
	var vel_cansado := Vector2(h.velocity.x, h.velocity.z).length()
	check(h.cansado and vel_cansado < vel_andar + 0.5, "sem fôlego não corre (%.1f m/s, cansado=%s)" % [vel_cansado, h.cansado])
	Input.action_release("move_back"); Input.action_release("run")
	await _fisica(2.5)
	check(not h.cansado and h.estamina > 40.0, "fôlego volta descansando (%.0f)" % h.estamina)
	# esquiva: rola para o lado, gasta fôlego, fica invulnerável no começo
	h.spawn(Vector3(0, 0.1, 4), 0.0); await _fisica(0.3)
	var x0 := h.global_position.x; est0 = h.estamina
	Input.action_press("move_right"); await get_tree().physics_frame
	await _apertar("dodge")
	await _fisica(0.1)
	var levou := h.receber_dano(30.0, h.global_position + Vector3(1, 0, 0))
	check(not levou and h.vida == h.vida_max, "esquivando não leva dano")
	await shot("controle_esquiva")
	await _fisica(0.5)
	Input.action_release("move_right")
	check(h.global_position.x - x0 > 2.5 and h.estamina < est0 - 15.0, "esquiva: %.1f m para o lado, fôlego −%.0f" % [h.global_position.x - x0, est0 - h.estamina])
	# ataque: combo de 3 golpes no boneco da frente
	var b: BonecoTreino = arena.bonecos[1]
	h.spawn(b.global_position + Vector3(0, 0.1, 1.6), 0.0); await _fisica(0.4)
	var vida_b := b.vida; h.acertos = 0
	await _apertar("attack"); await _fisica(0.25)
	await shot("controle_golpe1")
	await _fisica(0.1)
	await _apertar("attack"); await _fisica(0.35)
	await _apertar("attack"); await _fisica(0.3)
	await shot("controle_golpe3")
	await _fisica(1.2)
	check(h.acertos == 3 and b.vida < vida_b - 70.0, "combo de 3 golpes acertou o boneco (%d acertos, vida %.0f → %.0f)" % [h.acertos, vida_b, b.vida])
	check(not b.vivo(), "boneco tombou com o combo")
	await _fisica(4.5)
	check(b.vivo(), "boneco voltou de pé")
	# travar no alvo
	h.spawn(Vector3(6, 0.1, 2), 0.0); await _fisica(0.3)
	await _apertar("lock_target"); await _fisica(1.0)
	check(h.alvo_travado != null, "travar no boneco mais próximo à frente")
	await shot("controle_travado")
	await _apertar("lock_target")
	check(h.alvo_travado == null, "destravar")
	# lanterna: acende, gasta óleo, apaga quando acaba
	h.spawn(Vector3(0, 0.1, 4), 0.0); h.cam_pitch = -0.15; await _fisica(0.3)
	await _apertar("flashlight"); await _fisica(1.0)
	check(h.lanterna_ligada and h.lanterna_luz.visible and h.oleo < h.oleo_max, "lanterna acesa gasta óleo (%.1f)" % h.oleo)
	await shot("controle_lanterna")
	h.oleo = 0.3; await _fisica(1.0)
	check(not h.lanterna_ligada and not h.lanterna_luz.visible, "sem óleo a lanterna apaga")
	await _apertar("flashlight")
	check(not h.lanterna_ligada, "não acende sem óleo")
	h.recarregar_oleo(50.0); await _apertar("flashlight")
	check(h.lanterna_ligada and h.oleo > 49.0, "recarregar óleo e acender de novo")
	await _apertar("flashlight")
	# dano e cura
	await _fisica(0.6)
	h.receber_dano(50.0)
	var vida_d := h.vida
	await _fisica(0.6)
	await _apertar("heal"); await _fisica(1.0)
	check(vida_d == 50.0 and h.vida == 90.0 and h.pocoes == 2, "dano 50 e poção cura 40 (vida %.0f → %.0f, poções %d)" % [vida_d, h.vida, h.pocoes])
	# câmera contra o muro: herói de costas para o muro, a câmera encurta e não atravessa
	var muro := arena.muro_teste
	h.spawn(muro.global_position + Vector3(0, -1.9, -1.4), 0.0); h.cam_pitch = -0.2; await _fisica(0.6)
	var dist_cam := h.camera.global_position.distance_to(h.cam_base.global_position)
	var muro_z: float = muro.global_position.z - 0.5
	check(dist_cam < 2.0 and h.camera.global_position.z < muro_z, "câmera encosta no muro sem atravessar (%.2f m do herói)" % dist_cam)
	await shot("controle_muro")
	h.spawn(Vector3(0, 0.1, 4), 0.0); await _fisica(0.6)
	dist_cam = h.camera.global_position.distance_to(h.cam_base.global_position)
	check(dist_cam > 3.5, "longe de paredes a câmera volta à distância normal (%.2f m)" % dist_cam)
	# pulo e queda nos caixotes
	h.spawn(Vector3(-13, 0.1, -1.5), 0.0); await _fisica(0.3)
	var y0 := h.global_position.y
	Input.action_press("jump"); await _fisica(0.3)
	Input.action_release("jump")
	check(h.global_position.y > y0 + 0.8, "pular (%.1f m de altura)" % (h.global_position.y - y0))
	await _fisica(1.0)
	# morte e volta
	h.receber_dano(999.0)
	await _fisica(0.8)
	check(h.morto and h.anim.state == "defeat", "vida zerada: herói cai")
	await shot("controle_derrota")
	await _fisica(3.0)
	check(not h.morto and h.vida == h.vida_max, "volta depois de 3 s")
	# desempenho com tudo aceso
	h.spawn(Vector3(0, 0.1, 6), 0.0); h.alternar_lanterna(); await _fisica(0.5)
	await get_tree().process_frame; await get_tree().process_frame
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var pr := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	check(dc <= 1500 and pr <= 1000000, "desempenho: %d chamadas de desenho, %d mil primitivas" % [dc, pr / 1000])
	# Esc volta ao menu
	var esc := InputEventKey.new(); esc.physical_keycode = KEY_ESCAPE; esc.pressed = true
	main._unhandled_input(esc); await get_tree().process_frame
	check(main.modo == main.Modo.MENU and main.fase == null and main.menus.visible, "Esc volta ao menu")

# ------------------------------------------------------------------ RETRATOS E ESCOLHA DE HERÓI (Prompt 1.3)
## Gera os retratos das cartas (assets/retratos/<id>.png): busto em 3/4, fundo escuro, luz quente de lado e
## contraluz fria. Rodar de novo só quando um modelo de herói mudar.
func _retratos() -> void:
	get_parent().menus.visible = false
	var vp := SubViewport.new(); vp.size = Vector2i(400, 520); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.transparent_bg = false
	add_child(vp)
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.05, 0.035, 0.035)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.45, 0.42, 0.45); e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var chave := DirectionalLight3D.new(); chave.rotation_degrees = Vector3(-25, 35, 0); chave.light_color = Color(1, 0.82, 0.62); chave.light_energy = 1.6
	vp.add_child(chave)
	var contra := DirectionalLight3D.new(); contra.rotation_degrees = Vector3(-15, 200, 0); contra.light_color = Color(0.55, 0.65, 1.0); contra.light_energy = 1.4
	vp.add_child(contra)
	var cam := Camera3D.new(); cam.fov = 30; vp.add_child(cam); cam.current = true
	var feitos := 0
	for h in HeroisData.LISTA:
		var ps: PackedScene = load("res://assets/modelos/herois/%s.glb" % h.id)
		if ps == null: check(false, "modelo de " + h.id); continue
		var m: Node3D = ps.instantiate(); vp.add_child(m)
		var caixa := AABB(); var primeiro := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			caixa = bb if primeiro else caixa.merge(bb); primeiro = false
		m.position -= Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)   # pés no chão, centro em 0
		m.rotation.y = deg_to_rad(-20)
		var alt := caixa.size.y
		var foco := Vector3(0, alt * 0.76, 0)
		cam.position = foco + Vector3(0.75, 0.08, 2.6) * (alt / 1.9)
		cam.look_at(foco)
		for k in 4: await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://assets/retratos/%s.png" % h.id))
		feitos += 1
		m.queue_free(); await get_tree().process_frame
	check(feitos == HeroisData.LISTA.size(), "%d retratos gerados" % feitos)
	vp.queue_free()

## Tela de escolha: 10 cartas, só o Cavaleiro disponível, os outros "em breve"; escolher abre a arena.
func _escolha() -> void:
	var main := get_parent()
	main.menus.novo_jogo.emit()
	await get_tree().process_frame; await get_tree().process_frame
	var tela = main.escolha
	check(tela != null and tela.visible and not main.menus.visible, "Novo jogo abre a escolha de herói")
	check(tela.cartas.size() == 10, "10 cartas (%d)" % tela.cartas.size())
	var prontos := 0; var breve := 0
	for c in tela.cartas:
		if c.disabled: breve += 1
		else: prontos += 1
	var n_prontos := HeroisData.LISTA.filter(func(x): return x.pronto).size()
	check(prontos == n_prontos and breve == 10 - n_prontos, "%d heróis disponíveis e %d \"em breve\"" % [prontos, breve])
	check(tela.cartas[0].has_focus(), "o Cavaleiro já vem selecionado (teclado e controle)")
	tela.cartas[5].grab_focus(); await get_tree().process_frame
	check(tela.detalhe.text.contains("Elfa"), "selecionar uma carta mostra a descrição")
	await shot("escolha_heroi")
	tela.cartas[0].grab_focus(); await get_tree().process_frame
	await shot("escolha_heroi_cavaleiro")
	tela.voltar.pressed.emit(); await get_tree().process_frame
	check(main.menus.visible and not tela.visible, "Voltar retorna ao menu")
	main.menus.novo_jogo.emit(); await get_tree().process_frame
	tela.cartas[0].pressed.emit()
	await get_tree().process_frame; await get_tree().physics_frame
	check(main.fase is Vilarejo and main.fase.heroi.nome_heroi == "guerreiro_6" and not tela.visible, "escolher o Cavaleiro começa no vilarejo")
	main.voltar_menu()

# ------------------------------------------------------------------ VILAREJO (Bloco 2)
## Pontos de câmera do vilarejo: [nome, posição, alvo]. "referencia" = mesmo enquadramento de fase1_vilarejo.webp.
const VISTAS_VILAREJO := [
	["referencia", Vector3(0.0, 1.75, 21.0), Vector3(2.0, 4.4, -14.0)],
	["praca_poco", Vector3(-3.0, 1.75, 12.0), Vector3(8.0, 1.6, 2.0)],
	["igreja", Vector3(2.0, 1.75, -6.0), Vector3(3.5, 7.0, -24.0)],
	["rua_sul", Vector3(2.0, 1.75, -12.0), Vector3(0.0, 2.0, 25.0)],
	["alto", Vector3(-30.0, 26.0, 40.0), Vector3(0.0, 0.0, -8.0)],
]

func _medir(nome: String) -> Vector2i:
	for k in 3: await get_tree().process_frame
	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var pr := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	print("  [medida] %s: %d chamadas de desenho, %d mil primitivas" % [nome, dc, pr / 1000])
	return Vector2i(dc, pr)

func _vilarejo() -> void:
	var main := get_parent()
	var clima := OS.get_environment("GC_CLIMA") if OS.has_environment("GC_CLIMA") else "dia"
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", clima)
	await _fisica(0.6)
	var h := v.heroi
	check(h.is_on_floor(), "herói chegou ao vilarejo e está no chão")
	var m0 := await _medir("câmera do herói")
	await shot("vilarejo_%s_heroi" % clima)
	# andar pela rua até a praça (sem ficar preso)
	var z0 := h.global_position.z
	Input.action_press("move_forward"); await _fisica(2.5); Input.action_release("move_forward")
	check(z0 - h.global_position.z > 8.0, "andar pela rua principal (%.1f m)" % (z0 - h.global_position.z))
	# vistas fixas
	v.hud.set_meta("mostrar", false); v.hud.visible = false; h.visible = false; v.conversa.visible = false
	var cam := Camera3D.new(); cam.fov = 50; cam.far = 400; v.add_child(cam); cam.current = true
	var pior := Vector2i.ZERO
	for vista in VISTAS_VILAREJO:
		cam.global_position = vista[1]; cam.look_at(vista[2])
		var m := await _medir(vista[0])
		if vista[0] != "alto": pior = Vector2i(maxi(pior.x, m.x), maxi(pior.y, m.y))
		await shot("vilarejo_%s_%s" % [clima, vista[0]])
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(pior.x <= lim.x and pior.y <= lim.y and m0.x <= lim.x, "desempenho (%s): pior ponto %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	main.voltar_menu()

## Moradores, conversas e quadro de missões (Prompt 2.2).
func _conversar_ate_fim(v: Node) -> int:   # Vilarejo ou Floresta (têm .conversa)
	var n := 0
	while (v.conversa.caixa.visible or v.conversa.quadro.visible) and n < 40:
		await _apertar("interact"); await _fisica(0.1); n += 1
	return n

func _moradores() -> void:
	var main := get_parent()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6")
	Missoes.reiniciar()
	await _fisica(0.5)
	var h := v.heroi
	check(v.moradores.size() == MoradoresData.LISTA.size(), "%d moradores no vilarejo" % v.moradores.size())
	var antes := {}
	for id in v.moradores: antes[id] = v.moradores[id].global_position
	await _fisica(4.0)
	var andaram := 0
	for id in v.moradores:
		if (v.moradores[id] as Morador).dados.anda and v.moradores[id].global_position.distance_to(antes[id]) > 0.5: andaram += 1
	check(andaram >= 8, "moradores com esqueleto andando pela rota (%d)" % andaram)
	var m0 := await _medir("câmera do herói com moradores")
	await shot("moradores_chegada")
	# conversa com o capitão: entrega a missão do treino
	var cap: Morador = v.moradores["cavaleiro_8"]
	h.spawn(cap.global_position + Vector3(0.5, 0.1, 1.7), 0.0); await _fisica(0.6)
	check(v._perto == cap and v.conversa.dica.visible and "Capitão" in v.conversa.dica.text, "dica para conversar com o capitão aparece")
	await _apertar("interact"); await _fisica(0.3)
	check(v.conversa.caixa.visible and h.congelado, "conversa abre e o herói fica parado")
	await shot("moradores_conversa")
	var n := await _conversar_ate_fim(v)
	await _fisica(0.5)
	check(not v.conversa.ocupada() and not h.congelado, "conversa termina apertando E (%d toques) e não reabre" % n)
	check(Missoes.de("treino") == "ativa", "capitão entregou a missão do treino")
	# monge: missão da floresta ainda bloqueada
	var monge: Morador = v.moradores["npc_monge"]
	h.spawn(monge.global_position + Vector3(0, 0.1, 1.6), 0.0); await _fisica(0.4)
	await _apertar("interact"); await _fisica(0.2); await _conversar_ate_fim(v)
	check(Missoes.de("floresta") == "bloqueada", "floresta só libera depois do treino")
	# quadro de avisos
	h.spawn(v.quadro.global_position + Vector3(-1.4, 0.1, 0), 0.0); await _fisica(0.4)
	check(v._perto == v.quadro, "dica para ler o quadro de avisos")
	await _apertar("interact"); await _fisica(0.3)
	check(v.conversa.quadro.visible, "quadro de missões abre")
	await shot("moradores_quadro")
	var botoes := v.conversa.lista.find_children("*", "Button", true, false)
	if botoes.size() > 0: (botoes[0] as Button).pressed.emit()
	await _fisica(0.2)
	check(Missoes.de("ferreiro") == "ativa", "aceitar a missão do ferreiro pelo quadro")
	await _apertar("interact"); await _fisica(0.5)
	check(not v.conversa.ocupada() and not h.congelado, "quadro fecha com E")
	Missoes.concluir("treino")
	check(Missoes.de("floresta") == "disponivel", "treino concluído libera a missão da floresta")
	# vista da praça com os moradores
	v.hud.set_meta("mostrar", false); h.visible = false
	var cam := Camera3D.new(); cam.fov = 50; cam.far = 400; v.add_child(cam); cam.current = true
	cam.global_position = Vector3(-0.5, 2.2, 17.0); cam.look_at(Vector3(2.5, 1.2, 2.0))
	var m1 := await _medir("praça com moradores")
	await shot("moradores_praca")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m0.x <= lim.x and m0.y <= lim.y and m1.x <= lim.x and m1.y <= lim.y, "desempenho (%s): %d/%d chamadas, %d/%d mil primitivas" % [Settings.quality, m0.x, m1.x, m0.y / 1000, m1.y / 1000])
	main.voltar_menu()

## Luta de treino com os saqueadores (Prompt 2.3).
func _treino() -> void:
	var main := get_parent()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6")
	Missoes.reiniciar()
	await _fisica(0.5)
	var h := v.heroi
	check(v.saqueadores.size() == 2 and not v.saqueadores[0].is_in_group("alvos"), "dois saqueadores presos no campo (ainda não são alvo)")
	var entrada := Vilarejo.CAMPO_TREINO + Vector3(-4.8, 0.1, 0)
	h.spawn(Vilarejo.CAMPO_TREINO + Vector3(-1.5, 0.1, 0), -PI / 2); await _fisica(0.6)
	check(not v.luta_treino, "sem a missão, a luta não começa")
	h.spawn(entrada, -PI / 2); await _fisica(0.3)
	await shot("treino_campo")
	Missoes.aceitar("treino")
	Input.action_press("move_forward"); await _fisica(1.0); Input.action_release("move_forward")
	check(v.luta_treino and v.saqueadores[0].vivo() and v.saqueadores[1].vivo(), "entrar no campo com a missão solta os saqueadores")
	await _fisica(5.0)
	check(h.vida < h.vida_max, "saqueadores atacam o herói (vida %.0f)" % h.vida)
	await shot("treino_luta")
	# luta automática: trava no mais perto e ataca (vida do herói reposta para o teste não depender de sorte)
	var t := 0.0
	var golpes := 0
	while t < 60.0 and v.luta_treino:
		h.vida = h.vida_max; h.estamina = h.estamina_max
		if h.alvo_travado == null or not h.alvo_travado.vivo():
			h.alvo_travado = null
			var melhor: Node3D = null
			for s in v.saqueadores:
				if s.vivo() and (melhor == null or s.global_position.distance_to(h.global_position) < melhor.global_position.distance_to(h.global_position)): melhor = s
			h.alvo_travado = melhor
		if h.alvo_travado:
			var d: Vector3 = h.alvo_travado.global_position - h.global_position; d.y = 0
			h.cam_yaw = atan2(-d.x, -d.z)
			if d.length() > 2.0: Input.action_press("move_forward")
			else: Input.action_release("move_forward"); await _apertar("attack"); golpes += 1
		await _fisica(0.2); t += 0.25
	Input.action_release("move_forward")
	if golpes > 0 and t > 1.0 and v.saqueadores.any(func(s): return s.estado == "rendido"): await shot("treino_rendidos")
	check(v.saqueadores.all(func(s): return s.estado == "rendido"), "os dois se renderam, ninguém morreu (%.0f s, %d golpes)" % [t, golpes])
	check(Missoes.de("treino") == "concluida" and Missoes.de("floresta") == "disponivel", "missão do treino concluída; floresta liberada")
	await _fisica(0.5)
	v.hud.set_meta("mostrar", false); h.visible = false
	var cam := Camera3D.new(); cam.fov = 50; v.add_child(cam); cam.current = true
	cam.global_position = Vilarejo.CAMPO_TREINO + Vector3(-7.5, 2.6, 5.0); cam.look_at(Vilarejo.CAMPO_TREINO + Vector3(1.5, 0.8, 0))
	var m := await _medir("campo de treino")
	await shot("treino_fim")
	# morrer na luta reinicia o treino
	h.spawn(Vector3(0.5, 0.1, 22), 0.0); h.visible = true
	Missoes.estado["treino"] = "ativa"; v._reiniciar_treino(); await _fisica(0.3)
	check(v.saqueadores.all(func(s): return s.estado == "parado" and s.vida == s.vida_max) and not v.luta_treino, "treino reinicia (se o herói cair)")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m.x <= lim.x and m.y <= lim.y, "desempenho no campo: %d chamadas, %d mil primitivas" % [m.x, m.y / 1000])
	main.voltar_menu()

## Floresta (Prompt 3.1): chegada pela trilha do vilarejo, andar, limites (mata e riacho), ponte, volta, vistas.
const VISTAS_FLORESTA := [["referencia", Vector3(3.4, 1.7, -11.0), Vector3(2.6, 3.2, -42.0)],
	["clareira_duendes", Vector3(-1.0, 3.0, -58.0), Vector3(-5.0, 0.5, -72.0)],
	["ponte", Vector3(4.0, 2.0, -84.0), Vector3(1.0, 0.0, -97.0)],
	["ninho", Vector3(30.0, 2.5, -121.0), Vector3(42.0, 0.5, -132.0)],
	["druida", Vector3(0.0, 3.0, -150.0), Vector3(0.0, 0.5, -178.0)],
	["cruz", Vector3(-30.0, 2.0, -64.0), Vector3(-43.0, 1.0, -61.0)]]

## Cabana (Prompt 4.1): placa no vilarejo (precisa da missão do Lucas), chegada, entrar pela porta, descer a escada
## ao porão, vistas fixas (a 1ª repete o enquadramento da referência), desempenho e volta pela placa.
const VISTAS_CABANA := [["referencia", Vector3(-2.6, 1.25, 7.4), Vector3(-3.0, 1.05, -4.0)],
	["sala_mesa", Vector3(-3.0, 1.6, 5.0), Vector3(3.6, 0.9, 0.6)],
	["corredor", Vector3(-2.0, 1.6, 0.5), Vector3(-2.0, 1.4, -10.0)],
	["quarto", Vector3(-3.6, 1.7, -3.0), Vector3(-6.5, 0.6, -9.0)],
	["escada", Vector3(0.0, 1.7, -2.6), Vector3(5.5, -2.0, -4.0)],
	["porao", Vector3(7.2, -1.8, 1.2), Vector3(1.0, -3.2, -8.0)],
	["fachada", Vector3(-6.0, 2.2, 19.0), Vector3(-1.0, 2.0, 6.0)]]

func _cabana() -> void:
	var main := get_parent()
	Missoes.reiniciar(); Missoes.estado["floresta"] = "concluida"; Missoes._atualizar()
	check(Missoes.de("cabana") == "disponivel", "missão da cabana libera depois da floresta")
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "entardecer", "norte")
	await _fisica(0.4)
	v.heroi.spawn(v.placa_cabana.global_position + Vector3(0.5, 0.1, 1.3), PI); await _fisica(0.3)
	check(v._perto == v.placa_cabana, "placa do caminho da cabana no vilarejo")
	await _apertar("interact"); await _fisica(0.3)
	check(main.fase == v and v.conversa.caixa.visible, "sem a missão, a placa só avisa")
	await _conversar_ate_fim(v)
	Missoes.estado["cabana"] = "ativa"
	await _fisica(0.4)
	await _apertar("interact"); await _fisica(0.6)
	var c = main.fase
	check(c is Cabana, "com a missão, a placa leva à cabana")
	if not (c is Cabana): return
	await _fisica(0.8)
	var h: Heroi = c.heroi
	check(h.is_on_floor(), "herói chegou à clareira da cabana e está no chão")
	var m0 := await _medir("cabana: câmera do herói")
	await shot("cabana_heroi")
	# entrar pela porta da frente (x -2.5) e chegar à sala
	Input.action_press("move_forward"); await _fisica(4.5); Input.action_release("move_forward")
	check(h.global_position.z < 6.5 and h.global_position.y > -0.2, "entrar pela porta da frente (z %.1f)" % h.global_position.z)
	h.alternar_lanterna(); await _fisica(0.3)
	await shot("cabana_heroi_sala")
	# descer a escada até o porão
	h.spawn(Vector3(0.8, 0.2, -4.0), -PI / 2); await _fisica(0.4)
	Input.action_press("move_forward"); await _fisica(3.2); Input.action_release("move_forward"); await _fisica(0.4)
	check(h.global_position.y < Cabana.PORAO_Y + 0.6 and h.is_on_floor(), "descer a escada até o porão (y %.1f)" % h.global_position.y)
	# vistas fixas
	c.hud.visible = false; c.conversa.visible = false; h.visible = false
	var cam := Camera3D.new(); cam.fov = 66; cam.far = 120; c.add_child(cam); cam.current = true
	var pior := Vector2i.ZERO
	for vista in VISTAS_CABANA:
		cam.global_position = vista[1]; cam.look_at(vista[2])
		var m := await _medir(vista[0])
		pior = Vector2i(maxi(pior.x, m.x), maxi(pior.y, m.y))
		await shot("cabana_%s" % vista[0])
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(pior.x <= lim.x and pior.y <= lim.y and m0.x <= lim.x and m0.y <= lim.y, "desempenho (%s): pior ponto %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	cam.current = false; h.visible = true; c.conversa.visible = true
	h.spawn(c.placa_volta.global_position + Vector3(-0.8, 0.5, -1.0), 0.0); await _fisica(0.4)
	await _apertar("interact"); await _fisica(0.6)
	check(main.fase is Vilarejo and (main.fase as Vilarejo).chegada == "norte", "placa da cabana volta ao vilarejo")
	main.voltar_menu()

## Fantasmas, sustos e zumbis da cabana (Prompt 4.2): zumbis saem da terra, fantasmas aparecem e atravessam
## paredes, inimigos do porão não acordam pelo piso de cima, sustos da porta/corredor/escada, luta real, volta ao cair.
func _cabana_inimigos() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var c: Cabana = main.iniciar_cabana("guerreiro_6")
	await _fisica(0.8)
	var h: Heroi = c.heroi
	var tipos := {}
	for cr in c.criaturas: tipos[(cr as Criatura).tipo] = true
	check(tipos.keys().all(func(t): return t in ["fantasma", "fantasma_2", "capa", "espectro", "bruxa"]) and tipos.size() == 5,
		"na cabana só fantasmas, capa, espectro e a Bruxa (%s)" % str(tipos.keys()))
	var f1: Criatura = c.criaturas.filter(func(x): return x.tipo == "fantasma")[0]
	check(not f1.modelo.visible and f1.estado == "dormindo", "fantasma invisível até acordar")
	# sustos: a porta bate ao entrar; os fantasmas da sala aparecem
	h.spawn(Vector3(-2.5, 0.1, 8.6), 0.0); await _fisica(0.3)
	Input.action_press("move_forward"); await _fisica(1.0); Input.action_release("move_forward"); await _fisica(0.3)
	check(c.sustos.has("porta"), "susto: a porta bate ao entrar")
	check(f1.estado == "luta" and f1.modelo.visible, "fantasma aparece na sala (%s, %s, %.1f m)" % [f1.tipo, f1.estado, f1.global_position.distance_to(h.global_position)])
	if not h.lanterna_ligada: h.alternar_lanterna()
	await _fisica(1.0)
	await shot("cabana_fantasmas")
	var sala: Array = c.criaturas.filter(func(x): return x.bando == "sala")
	var tl := await _lutar(h, sala, 60.0)
	check(sala.all(func(x): return x.estado == "morto"), "vencer os fantasmas da sala lutando (%.0f s)" % tl)
	# fantasma atravessa parede: a capa (flutua) puxada para o outro lado da parede da sala
	var capa: Criatura = c.criaturas.filter(func(x): return x.tipo == "capa")[0]
	h.vida = h.vida_max; capa.acordar(); capa.global_position = Vector3(-5.0, 0.4, -1.2); capa.velocity = Vector3.ZERO
	h.spawn(Vector3(-5.0, 0.1, -6.8), 0.0); await _fisica(0.8)
	check(capa.global_position.z < -1.8, "assombração atravessa a parede atrás do herói (z %.1f)" % capa.global_position.z)
	for cr in c.criaturas: if (cr as Criatura).tipo in ["capa", "espectro"]: (cr as Criatura).receber_dano(9999.0)
	await _fisica(1.6)
	check(not capa.is_in_group("alvos") and capa.estado == "morto", "assombração vencida se desfaz")
	# corredor: a mulher de branco aparece e some
	h.vida = h.vida_max; h.spawn(Vector3(-1.75, 0.1, -1.0), 0.0); await _fisica(0.2)
	Input.action_press("move_forward"); await _fisica(0.9); Input.action_release("move_forward")
	check(c.sustos.has("corredor") and c.mulher_branco.raiz.visible, "susto: mulher de branco no fim do corredor")
	await _fisica(0.5)
	await shot("cabana_mulher_branco")
	await _fisica(3.5)
	check(not c.mulher_branco.raiz.visible, "a aparição some")
	# porão: a Bruxa não acorda com o herói no andar de cima
	var bx: Criatura = c.bruxa
	h.spawn(Vector3(2.0, 0.1, -8.0), 0.0); await _fisica(0.5)
	check(bx.estado == "dormindo", "a Bruxa não acorda pelo piso de cima")
	h.spawn(Vector3(0.8, 0.2, -4.0), -PI / 2); await _fisica(0.2)
	check(c.sustos.has("escada"), "susto: a lareira apaga ao chegar na escada")
	Input.action_press("move_forward"); await _fisica(3.0); Input.action_release("move_forward"); await _fisica(0.6)
	check(bx.estado == "luta", "no porão, a Bruxa acorda")
	await shot("cabana_porao_luta")
	var m := await _medir("cabana: luta no porão")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m.x <= lim.x and m.y <= lim.y, "desempenho na luta (%s): %d chamadas, %d mil primitivas" % [Settings.quality, m.x, m.y / 1000])
	# cair no porão: volta ao pé da escada e os inimigos voltam para casa
	h.invulneravel = 0.0; h.receber_dano(9999.0); check(h.morto, "o herói cai na luta"); await _fisica(3.6)
	check(not h.morto and h.global_position.distance_to(Cabana.ESCADA) < 1.8, "ao cair no porão, volta no alto da escada")
	check(bx.estado == "dormindo", "inimigos voltam ao lugar quando o herói cai")
	main.voltar_menu()

## Chefe da cabana (Prompt 4.3): a Bruxa no porão — magia com aviso que dá para desviar, some na fumaça e reaparece,
## chama fantasmas na metade da vida, luta real até o fim; Ana libertada; volta ao vilarejo à noite com a Ana lá.
func _cabana_bruxa() -> void:
	var main := get_parent()
	Missoes.reiniciar(); Missoes.estado["floresta"] = "concluida"; Missoes._atualizar(); Missoes.estado["cabana"] = "ativa"
	var c: Cabana = main.iniciar_cabana("guerreiro_6")
	await _fisica(0.8)
	var h: Heroi = c.heroi
	var bx: Criatura = c.bruxa
	check(bx != null and bx.estado == "dormindo", "a Bruxa espera no porão")
	check(c.ana != null and not c.ana.is_in_group("interagiveis"), "a Ana está presa no porão")
	for cr in c.criaturas:   # deixa só a Bruxa (os outros já têm teste próprio)
		if cr != bx: (cr as Criatura).receber_dano(9999.0)
	c.sustos["porta"] = true; c.sustos["corredor"] = true
	h.spawn(Vector3(1.2, Cabana.PORAO_Y + 0.2, 0.8), 0.0); await _fisica(0.3)
	if not h.lanterna_ligada: h.alternar_lanterna()
	await _fisica(0.3)
	check(bx.estado == "luta", "no porão, a Bruxa acorda")
	check(c.barra_chefe.visible and c._barra_nome.text == "A Bruxa", "barra de vida da Bruxa no topo")
	# magia: braços erguidos (aviso) e depois a bola roxa voa até onde o herói estava
	bx._tele_t = 99.0; bx._feitico_t = 0.0; h.vida = h.vida_max
	await _fisica(0.4)
	check(bx._conjuro >= 0.0, "a Bruxa ergue os braços antes da magia (aviso)")
	await shot("bruxa_conjura")
	await _fisica(0.6)
	var fs := get_tree().get_nodes_in_group("feiticos")
	check(fs.size() >= 1, "a bola de magia é lançada")
	await _fisica(0.25)
	await shot("bruxa_feitico")
	await _fisica(1.2)
	check(h.vida < h.vida_max, "parado, o herói leva a magia (%.0f de vida)" % h.vida)
	# desviar: a esquiva dá invulnerabilidade e a bola passa
	h.vida = h.vida_max; bx._feitico_t = 0.0
	for k in 16:
		h.invulneravel = 0.3; await _fisica(0.1)
	check(h.vida == h.vida_max, "na esquiva a magia passa sem ferir")
	bx._feitico_t = 99.0
	# some na fumaça e reaparece em outro canto
	var p0 := bx.global_position
	bx._tele_t = 0.0
	for k in 20:
		await _fisica(0.1)
		if bx.global_position.distance_to(p0) > 2.0: break
	check(bx.global_position.distance_to(p0) > 2.0, "a Bruxa some na fumaça e reaparece longe (%.1f m)" % bx.global_position.distance_to(p0))
	await shot("bruxa_fumaca")
	bx._tele_t = 99.0
	# metade da vida: chama fantasmas
	var antes := c.criaturas.size()
	bx.receber_dano(bx.dados.vida * 0.55, h.global_position); await _fisica(0.3)
	var novos: Array = c.criaturas.slice(antes)
	check(novos.size() == 2 and novos.all(func(x): return x.dados.get("flutua", false)), "com metade da vida, chama dois fantasmas")
	await _fisica(1.0)
	var m := await _medir("luta com a Bruxa")
	await shot("bruxa_fase2")
	for n in novos: (n as Criatura).receber_dano(9999.0)
	bx._feitico_t = 4.0; bx._tele_t = 9.0
	var tt := await _lutar(h, [bx], 120.0)
	check(bx.estado == "morto", "o herói vence a Bruxa (%.0f s)" % tt)
	check(Missoes.de("cabana") == "concluida", "missão da cabana concluída")
	await _fisica(2.8)
	check(c.ana.is_in_group("interagiveis") and c.placa_fim != null and not c.barra_chefe.visible, "Ana livre, placa de volta, barra some")
	h.spawn(c.ana.global_position + Vector3(-1.2, 0.3, 1.0), 0.0); await _fisica(0.4)
	check(c._perto == c.ana, "dá para falar com a Ana")
	await shot("bruxa_ana_livre")
	await _apertar("interact"); await _fisica(0.3)
	check(c.conversa.caixa.visible, "a Ana agradece e conta da pirâmide")
	await _conversar_ate_fim(c)
	h.spawn(c.placa_fim.global_position + Vector3(-0.8, 0.5, 1.2), 0.0); await _fisica(0.5)
	await _apertar("interact"); await _fisica(0.8)
	var v = main.fase
	check(v is Vilarejo and v.clima == "noite", "volta ao vilarejo, agora à noite")
	if v is Vilarejo: check(v.moradores["npc_3"].visible, "a Ana está de volta no vilarejo")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m.x <= lim.x and m.y <= lim.y, "desempenho na luta com a Bruxa (%s): %d chamadas, %d mil primitivas" % [Settings.quality, m.x, m.y / 1000])
	main.voltar_menu()

func _floresta() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	# do vilarejo para a floresta pela placa da trilha (precisa da missão)
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6")
	await _fisica(0.4)
	v.heroi.spawn(v.placa_trilha.global_position + Vector3(0.6, 0.1, 1.4), PI); await _fisica(0.3)
	check(v._perto == v.placa_trilha, "placa da trilha da floresta ao norte do vilarejo")
	await _apertar("interact"); await _fisica(0.3)
	check(main.fase == v and v.conversa.caixa.visible, "sem a missão, a placa só avisa")
	await _conversar_ate_fim(v)
	Missoes.estado["floresta"] = "ativa"
	await _fisica(0.5)
	await _apertar("interact"); await _fisica(0.5)
	var f = main.fase
	check(f is Floresta, "com a missão, a placa leva à floresta")
	if not (f is Floresta): return
	await _fisica(0.8)
	var h: Heroi = f.heroi
	check(h.is_on_floor(), "herói chegou à floresta e está no chão")
	var m0 := await _medir("floresta: câmera do herói")
	await shot("floresta_heroi")
	h.alternar_lanterna(); await _fisica(0.3)
	await shot("floresta_heroi_lanterna")
	var z0 := h.global_position.z
	Input.action_press("move_forward"); await _fisica(3.0); Input.action_release("move_forward")
	check(z0 - h.global_position.z > 9.0, "andar pela trilha (%.1f m)" % (z0 - h.global_position.z))
	# limite: andar para dentro da mata não deixa sair da trilha
	h.spawn(Vector3(-4, 1.0, -8), PI / 2); await _fisica(0.3)
	Input.action_press("move_forward"); await _fisica(4.0); Input.action_release("move_forward")
	var d: float = f.dist_trilha(Vector2(h.global_position.x, h.global_position.z))
	check(d <= Floresta.ANDAVEL + 0.6, "a mata fechada segura o herói perto da trilha (%.1f m do meio)" % d)
	# riacho só pela ponte
	h.spawn(Vector3(6.5, 1.0, -86), 0.0); await _fisica(0.3)
	Input.action_press("move_forward"); await _fisica(3.0); Input.action_release("move_forward")
	check(h.global_position.z > Floresta.RIO_Z + 5.0 or absf(h.global_position.x - Floresta.PONTE.x) <= 1.05, "longe da ponte não se atravessa o riacho")
	for c in f.criaturas: if c.tipo == "troll": c.receber_dano(9999.0)   # o troll (Prompt 3.3) bloquearia a ponte
	h.spawn(Vector3(1.0, 1.0, -87), 0.0); await _fisica(0.3)
	Input.action_press("move_forward"); await _fisica(4.0); Input.action_release("move_forward")
	check(h.global_position.z < Floresta.RIO_Z - 4.0 and h.global_position.y > -0.8, "atravessar pela ponte (z %.0f, y %.1f)" % [h.global_position.z, h.global_position.y])
	# vistas fixas
	f.hud.visible = false; f.conversa.visible = false; h.visible = false
	var cam := Camera3D.new(); cam.fov = 55; cam.far = 200; f.add_child(cam); cam.current = true
	var pior := Vector2i.ZERO
	for vista in VISTAS_FLORESTA:
		cam.global_position = vista[1]; cam.look_at(vista[2])
		var m := await _medir(vista[0])
		pior = Vector2i(maxi(pior.x, m.x), maxi(pior.y, m.y))
		await shot("floresta_%s" % vista[0])
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(pior.x <= lim.x and pior.y <= lim.y and m0.x <= lim.x and m0.y <= lim.y, "desempenho (%s): pior ponto %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	# volta ao vilarejo pela placa da entrada
	cam.current = false; h.visible = true; f.conversa.visible = true
	h.spawn(f.placa_volta.global_position + Vector3(-0.8, 0.5, -1.2), 0.0); await _fisica(0.4)
	await _apertar("interact"); await _fisica(0.6)
	check(main.fase is Vilarejo and (main.fase as Vilarejo).chegada == "norte", "placa da entrada volta ao vilarejo (chegando pelo norte)")
	main.voltar_menu()

## Inimigos comuns da floresta (Prompt 3.2): acordam perto, atacam com aviso, morrem; bando acorda junto; desistem
## e voltam para casa; ponto de volta quando o herói cai; desempenho na luta; retrato de cada tipo.
func _floresta_inimigos() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var f: Floresta = main.iniciar_floresta("guerreiro_6")
	await _fisica(0.8)
	var h: Heroi = f.heroi
	var tipos := {}
	for c in f.criaturas: tipos[(c as Criatura).tipo] = true
	check(f.criaturas.size() == Floresta.CRIATURAS.size() and tipos.size() == 14 and f.criaturas.all(func(c): return c.estado == "dormindo" and (c.is_on_floor() or c.dados.get("flutua", false))),
		"%d inimigos de %d tipos, dormindo e no chão" % [f.criaturas.size(), tipos.size()])
	var trilha: Array = f.criaturas.filter(func(c): return c.bando == "trilha")
	# chegar perto acorda; eles vêm e batem (herói parado)
	h.spawn(Vector3(3, 0.6, -32), 0.0); await _fisica(0.4)
	if not h.lanterna_ligada: h.alternar_lanterna()
	check(trilha.all(func(c): return c.estado == "luta"), "chegar perto acorda os duendes da trilha")
	var v0 := h.vida
	await _fisica(4.0)
	check(h.vida < v0, "os duendes chegam e atacam (vida %.0f → %.0f)" % [v0, h.vida])
	await shot("inimigos_duendes_trilha")
	var m_luta := await _medir("luta com 2 duendes")
	# lutar de verdade: travar e atacar até os dois caírem
	var t0 := Time.get_ticks_msec()
	while trilha.any(func(c): return c.estado != "morto") and Time.get_ticks_msec() - t0 < 25000:
		h.vida = h.vida_max
		var vivos: Array = trilha.filter(func(c): return c.estado != "morto")
		vivos.sort_custom(func(a, b): return a.global_position.distance_to(h.global_position) < b.global_position.distance_to(h.global_position))
		h.alvo_travado = vivos[0]
		var d: Vector3 = vivos[0].global_position - h.global_position
		if Vector2(d.x, d.z).length() > 1.8:
			Input.action_press("move_forward"); await _fisica(0.2); Input.action_release("move_forward")
		else:
			await _apertar("attack"); await _fisica(0.25)
	check(trilha.all(func(c): return c.estado == "morto" and not c.is_in_group("alvos")), "o herói derrota os dois duendes no combate (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _fisica(7.5)
	check(trilha.all(func(c): return not c.visible), "os corpos afundam e somem")
	# bando: acordar um acorda todos
	var clareira: Array = f.criaturas.filter(func(c): return c.bando == "clareira")
	h.alvo_travado = null
	h.spawn(Vector3(-3, 0.6, -50), 0.0); await _fisica(0.3)
	clareira[0].receber_dano(1.0, h.global_position); await _fisica(0.2)
	check(clareira.all(func(c): return c.estado == "luta"), "o bando da clareira (4 duendes + goblin) acorda junto")
	Input.action_press("move_forward"); await _fisica(1.2); Input.action_release("move_forward")
	await _fisica(1.5)
	var m_bando := await _medir("luta com o bando da clareira")
	await shot("inimigos_bando_clareira")
	# fugir para longe: desistem, voltam para casa e se curam
	h.spawn(Vector3(5, 0.6, -18), 0.0)
	var t1 := Time.get_ticks_msec()
	while clareira.any(func(c): return c.estado != "dormindo") and Time.get_ticks_msec() - t1 < 20000: await _fisica(0.5)
	check(clareira.all(func(c): return c.estado == "dormindo" and c.vida == c.dados.vida and c.global_position.distance_to(c.casa) < 1.0), "longe de casa eles desistem, voltam e se curam")
	# ponto de volta: depois da ponte, cair volta para lá (e não para a entrada)
	h.spawn(Vector3(1, 0.6, -105.5), 0.0); await _fisica(0.4)
	h.receber_dano(999.0); await _fisica(3.6)
	check(not h.morto and h.global_position.distance_to(Vector3(1, 0, -103)) < 2.0, "ao cair, volta no último ponto seguro (depois da ponte)")
	# retratos de cada tipo na floresta (câmera fixa, sem interface)
	f.hud.visible = false; f.conversa.visible = false; h.visible = false
	h.spawn(Vector3(0, 0.6, 9), 0.0); await _fisica(0.3)
	var cam := Camera3D.new(); cam.fov = 50; f.add_child(cam); cam.current = true
	var lanterna := OmniLight3D.new(); lanterna.light_color = Color(1.0, 0.75, 0.45); lanterna.light_energy = 1.6; lanterna.omni_range = 7.0; f.add_child(lanterna)
	var feitos := {}
	for c in f.criaturas:
		if feitos.has(c.tipo) or c.estado == "morto": continue
		feitos[c.tipo] = true
		var frente := Vector3(sin(c.casa_yaw), 0, cos(c.casa_yaw))
		var alt: float = 1.1 * c.dados.escala
		cam.global_position = c.global_position + frente * (3.2 * c.dados.escala) + Vector3(0, alt + 0.3, 0)
		cam.look_at(c.global_position + Vector3(0, alt * 0.85, 0))
		lanterna.global_position = cam.global_position + Vector3(0.8, 0.2, 0)
		await _fisica(0.3)
		await shot("inimigo_%s" % c.tipo)
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	var pior := Vector2i(maxi(m_luta.x, m_bando.x), maxi(m_luta.y, m_bando.y))
	check(pior.x <= lim.x and pior.y <= lim.y, "desempenho na luta (%s): %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	main.voltar_menu()

## Luta de verdade (trava e ataca) até todos da lista caírem; cura o herói para o teste não depender de sorte.
func _lutar(h: Heroi, lista: Array, limite := 30.0) -> float:
	var t0 := Time.get_ticks_msec()
	while lista.any(func(c): return c.estado != "morto") and Time.get_ticks_msec() - t0 < limite * 1000.0:
		h.vida = h.vida_max; h.estamina = h.estamina_max
		var vivos: Array = lista.filter(func(c): return c.estado != "morto")
		vivos.sort_custom(func(a, b): return a.global_position.distance_to(h.global_position) < b.global_position.distance_to(h.global_position))
		h.alvo_travado = vivos[0]
		var d: Vector3 = vivos[0].global_position - h.global_position
		if Vector2(d.x, d.z).length() > 1.6 + vivos[0].dados.raio:
			var antes := h.global_position
			Input.action_press("move_forward"); await _fisica(0.2); Input.action_release("move_forward")
			if h.global_position.distance_to(antes) < 0.15:   # preso num pilar: recua e dá a volta (lado alternado)
				var lado := "move_right" if (Time.get_ticks_msec() / 2000) % 2 == 0 else "move_left"
				Input.action_press("move_back"); await _fisica(0.3); Input.action_release("move_back")
				Input.action_press(lado); await _fisica(0.7); Input.action_release(lado)
		else:
			await _apertar("attack"); await _fisica(0.25)
	h.alvo_travado = null
	return (Time.get_ticks_msec() - t0) / 1000.0

## Prompt 3.3: fada guia, troll da ponte, gigante de quem fugir, rainha-aranha.
func _floresta_especiais() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var f: Floresta = main.iniciar_floresta("guerreiro_6")
	await _fisica(0.8)
	var h: Heroi = f.heroi
	var de_tipo := func(tp): return f.criaturas.filter(func(c): return c.tipo == tp)
	# fada: acompanha, mostra o caminho com o herói parado, dá dica no E
	var fa: Fada = f.fada
	Input.action_press("move_forward"); await _fisica(3.0); Input.action_release("move_forward")
	check(fa.global_position.distance_to(h.global_position) < 2.5, "a fada acompanha o herói (%.1f m)" % fa.global_position.distance_to(h.global_position))
	await shot("especial_fada_acompanha")
	var z_h := h.global_position.z
	await _fisica(7.0)
	check(fa.global_position.z < z_h - 4.0, "parado, a fada voa à frente para mostrar o caminho (%.0f m adiante)" % (z_h - fa.global_position.z))
	await shot("especial_fada_mostra")
	await _fisica(4.0)
	check(f._perto == fa, "perto e parado, dá para falar com a fada")
	await _apertar("interact"); await _fisica(0.3)
	check(f.conversa.caixa.visible, "[E] a fada dá uma dica")
	await _conversar_ate_fim(f)
	# troll da ponte: bloqueia a passagem até ser vencido
	var troll: Criatura = de_tipo.call("troll")[0]
	h.spawn(Vector3(1, 0.6, -84), 0.0); await _fisica(0.3)
	if not h.lanterna_ligada: h.alternar_lanterna()
	Input.action_press("move_forward"); await _fisica(3.0); Input.action_release("move_forward")
	check(troll.estado == "luta" and h.global_position.z > Floresta.RIO_Z + 1.0, "o troll acorda e bloqueia a ponte (herói em z %.0f)" % h.global_position.z)
	await shot("especial_troll")
	var m_troll := await _medir("luta com o troll")
	var tt := await _lutar(h, [troll], 60.0)
	check(troll.estado == "morto", "o herói vence o troll (%.0f s)" % tt)
	await _fisica(7.5)
	h.spawn(Vector3(1, 0.6, -88), 0.0); await _fisica(0.3)
	Input.action_press("move_forward"); await _fisica(4.0); Input.action_release("move_forward")
	check(h.global_position.z < Floresta.RIO_Z - 5.0, "com o troll vencido, a ponte fica livre")
	# gigante: não leva dano, persegue, bate forte, desiste quando o herói foge
	var gig: Criatura = de_tipo.call("gigante")[0]
	h.spawn(gig.global_position + Vector3(0, 0.5, 10), 0.0); await _fisica(0.5)
	check(gig.estado == "luta", "o gigante vê o herói e vem atrás")
	gig.receber_dano(80.0, h.global_position)
	check(gig.vida == gig.dados.vida, "golpes não fazem nada no gigante")
	var v0 := h.vida
	await _fisica(4.0)
	check(h.vida < v0 or h.morto, "o gigante alcança e bate forte (vida %.0f → %.0f)" % [v0, h.vida])
	await shot("especial_gigante")
	h.vida = h.vida_max
	h.spawn(gig.global_position + Vector3(0, 0.5, 30), 0.0); await _fisica(1.0)
	check(gig.estado != "luta", "longe o bastante, o gigante desiste")
	# rainha-aranha: chama duas filhas com metade da vida; cai
	var rainha: Criatura = de_tipo.call("rainha")[0]
	var antes := f.criaturas.size()
	h.spawn(Vector3(33, 0.6, -124), 0.0); await _fisica(0.6)
	check(rainha.estado == "luta", "a rainha-aranha acorda no ninho (com as aranhas)")
	await _fisica(1.5)
	var m_ninho := await _medir("luta no ninho")
	await shot("especial_ninho")
	rainha.receber_dano(150.0, h.global_position); await _fisica(0.3)
	check(f.criaturas.size() == antes + 2, "com metade da vida, a rainha chama duas aranhas")
	rainha.receber_dano(200.0, h.global_position); await _fisica(0.3)
	check(rainha.estado == "morto", "a rainha-aranha cai")
	# retrato da fada
	f.hud.visible = false; f.conversa.visible = false
	var cam := Camera3D.new(); cam.fov = 40; f.add_child(cam); cam.current = true
	h.spawn(Vector3(0, 0.6, -10), 0.0); await _fisica(1.5)
	cam.global_position = fa.global_position + Vector3(0.2, 0.15, -1.3); cam.look_at(fa.global_position)
	await _fisica(0.1); await shot("especial_fada_retrato")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	var pior := Vector2i(maxi(m_troll.x, m_ninho.x), maxi(m_troll.y, m_ninho.y))
	check(pior.x <= lim.x and pior.y <= lim.y, "desempenho (%s): %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	main.voltar_menu()

## Prompt 3.4: chefe Druida Corrompido — acorda na clareira, barra de vida, raízes com aviso (esquivável), metade da
## vida chama duendes, combate até cair, missão concluída, placa de volta → vilarejo no entardecer.
func _floresta_druida() -> void:
	var main := get_parent()
	Missoes.reiniciar(); Missoes.estado["treino"] = "concluida"; Missoes.estado["floresta"] = "ativa"
	var f: Floresta = main.iniciar_floresta("guerreiro_6")
	await _fisica(0.8)
	var h: Heroi = f.heroi
	var dr: Criatura = f.druida
	check(dr != null and dr.estado == "dormindo", "o Druida espera na clareira do norte")
	h.spawn(Vector3(0, 0.6, -158), 0.0); await _fisica(0.3)
	if not h.lanterna_ligada: h.alternar_lanterna()
	Input.action_press("move_forward"); await _fisica(2.8); Input.action_release("move_forward")
	check(dr.estado == "luta", "chegando na clareira, o Druida acorda")
	await _fisica(0.2)
	check(f.barra_chefe.visible and f._barra_nome.text == "Druida Corrompido", "barra de vida do chefe aparece no topo")
	await shot("druida_chega")
	# raízes: aviso antes; quem fica dentro leva dano, quem sai a tempo não
	for r in get_tree().get_nodes_in_group("raizes"): r.queue_free()
	await _fisica(0.1)
	h.vida = h.vida_max; dr._raiz_t = 99.0
	dr.lancar_raizes(); await _fisica(0.4)
	var rs := get_tree().get_nodes_in_group("raizes")
	check(rs.size() >= 3, "o Druida lança raízes (%d círculos de aviso)" % rs.size())
	await shot("druida_raizes_aviso")
	var v0 := h.vida
	var central: Raizes = rs[0]
	h.global_position = central.global_position + Vector3(0, 0.3, 0); await _fisica(1.2)
	check(h.vida < v0, "quem fica no círculo leva dano das raízes")
	await shot("druida_raizes")
	await _fisica(2.0); h.vida = h.vida_max
	dr.lancar_raizes(); await _fisica(0.3)
	var c2: Raizes = get_tree().get_nodes_in_group("raizes")[0]
	h.global_position = c2.global_position + Vector3(6.0, 0.3, 0)   # sai do círculo a tempo
	var v1 := h.vida; await _fisica(1.2)
	var outros_perto := get_tree().get_nodes_in_group("raizes").any(func(r): return r.global_position.distance_to(h.global_position) < Raizes.RAIO + 0.4)
	check(h.vida >= v1 or outros_perto, "quem sai do círculo a tempo escapa")
	dr._raiz_t = 4.0
	# metade da vida: chama duendes
	var antes := f.criaturas.size()
	dr.receber_dano(dr.dados.vida * 0.55, h.global_position); await _fisica(0.3)
	check(f.criaturas.size() == antes + 2, "com metade da vida, o Druida chama dois duendes")
	await _fisica(1.5)
	var m_chefe := await _medir("luta com o Druida")
	await shot("druida_fase2")
	# combate de verdade até o fim
	var tt := await _lutar(h, [dr], 90.0)
	check(dr.estado == "morto", "o herói vence o Druida (%.0f s)" % tt)
	check(Missoes.de("floresta") == "concluida", "missão da floresta concluída")
	await _fisica(3.0)
	await shot("druida_vencido")
	check(f.placa_fim != null and not f.barra_chefe.visible, "placa de volta aparece na clareira; barra some")
	for r in get_tree().get_nodes_in_group("raizes"): r.queue_free()
	h.spawn(f.placa_fim.global_position + Vector3(0, 0.5, 1.4), 0.0); await _fisica(0.5)
	await _apertar("interact"); await _fisica(0.8)
	var v = main.fase
	check(v is Vilarejo and v.clima == "entardecer" and v.chegada == "norte", "volta ao vilarejo, agora no entardecer")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m_chefe.x <= lim.x and m_chefe.y <= lim.y, "desempenho na luta com o chefe (%s): %d chamadas, %d mil primitivas" % [Settings.quality, m_chefe.x, m_chefe.y / 1000])
	main.voltar_menu()


## Pirâmide, parte de fora (Prompt 5.1): placa no vilarejo (missão do Sir Aurélio), chegada ao deserto, andar,
## acampamento acorda, touro avisa e investe, titã não pode ser vencido e desiste, entrada, vistas, desempenho e volta.
const VISTAS_PIRAMIDE := [["chegada", Vector3(0.0, 2.2, 44.0), Vector3(0.0, 6.0, -60.0)],
	["acampamento", Vector3(6.0, 2.0, 28.0), Vector3(-8.0, 0.5, 12.0)],
	["general", Vector3(2.0, 2.4, -2.0), Vector3(-14.0, 1.0, -11.0)],
	["tita", Vector3(4.0, 3.0, -20.0), Vector3(-10.0, 4.0, -34.0)],
	["entrada", Vector3(0.0, 1.8, -42.0), Vector3(0.0, 3.0, -61.0)],
	["alto", Vector3(-24.0, 18.0, 42.0), Vector3(0.0, 2.0, -30.0)]]

func _piramide() -> void:
	var main := get_parent()
	Missoes.reiniciar(); Missoes.estado["floresta"] = "concluida"; Missoes.estado["cabana"] = "concluida"; Missoes._atualizar()
	check(Missoes.de("piramide") == "disponivel", "missão da pirâmide libera depois da cabana")
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "noite", "norte")
	await _fisica(0.4)
	v.heroi.spawn(v.placa_deserto.global_position + Vector3(0.0, 0.1, 1.4), PI); await _fisica(0.3)
	check(v._perto == v.placa_deserto, "placa da estrada do deserto no vilarejo")
	await _apertar("interact"); await _fisica(0.3)
	check(main.fase == v and v.conversa.caixa.visible, "sem a missão, a placa só avisa")
	await _conversar_ate_fim(v)
	Missoes.estado["piramide"] = "ativa"
	await _fisica(0.4)
	await _apertar("interact"); await _fisica(0.6)
	var p = main.fase
	check(p is Piramide, "com a missão, a placa leva ao deserto")
	if not (p is Piramide): return
	await _fisica(0.8)
	var h: Heroi = p.heroi
	check(h.is_on_floor(), "herói chegou ao deserto e está no chão")
	var tipos := {}
	for cr in p.criaturas: tipos[(cr as Criatura).tipo] = true
	check(tipos.size() >= 7, "%d tipos de inimigo no acampamento" % tipos.size())
	var m0 := await _medir("piramide: câmera do herói")
	await shot("piramide_heroi")
	var z0 := h.global_position.z
	Input.action_press("move_forward"); await _fisica(2.0); Input.action_release("move_forward")
	check(z0 - h.global_position.z > 6.0, "andar pela areia (%.1f m)" % (z0 - h.global_position.z))
	# o primeiro acampamento acorda junto
	var acamp: Array = p.criaturas.filter(func(x): return x.bando == "acamp1")
	h.spawn(Vector3(0, 0.1, 22), PI); await _fisica(0.4)
	check(acamp.all(func(x): return x.estado == "luta"), "o bando do acampamento acorda junto")
	h.alternar_lanterna(); h.alvo_travado = acamp[0]; await _fisica(0.6)
	await shot("piramide_acampamento")
	var tl := await _lutar(h, acamp, 60.0)
	check(acamp.all(func(x): return x.estado == "morto"), "vencer o acampamento lutando (%.0f s)" % tl)
	# touro: avisa (para e treme) e depois investe em linha reta
	var touro: Criatura = p.criaturas.filter(func(x): return x.tipo == "touro")[0]
	for cr in p.criaturas: if (cr as Criatura).bando in ["jaula", "general"]: (cr as Criatura).receber_dano(9999.0)
	await _fisica(0.3); Criatura.atacante = null; touro._espera_ataque = 0.0
	h.vida = h.vida_max; h.spawn(touro.global_position + Vector3(0, 0, 7.0), PI); await _fisica(0.1)
	var vida0 := h.vida; var viu_aviso := false; var viu_carga := false
	for k in 90:
		await _fisica(1.0 / 30.0)
		if touro._carga >= 0.0 and touro._carga < 0.7: viu_aviso = true
		if touro._carga >= 0.7: viu_carga = true
		if viu_carga and h.vida < vida0: break
	check(viu_aviso and viu_carga, "touro raspa o chão (aviso) e investe")
	check(h.vida < vida0, "a investida acerta quem fica parado")
	await shot("piramide_touro")
	touro.receber_dano(9999.0); await _fisica(0.5)
	# titã: não pode ser vencido, desiste quando o herói passa
	var tita: Criatura = p.criaturas.filter(func(x): return x.tipo == "tita")[0]
	h.vida = h.vida_max; h.invulneravel = 99.0
	h.spawn(tita.global_position + Vector3(0, 0, 8.0), PI); await _fisica(0.6)
	check(tita.estado == "luta", "o titã persegue o herói")
	await shot("piramide_tita")
	tita.receber_dano(9999.0); await _fisica(0.2)
	check(tita.estado != "morto", "o titã não pode ser vencido")
	h.spawn(Vector3(0, 0.1, -52), PI); await _fisica(1.0)
	check(tita.estado != "luta", "o titã desiste quando o herói passa (%s)" % tita.estado)
	h.invulneravel = 0.0
	check(p.volta.z < -15.0, "depois do acampamento, cair volta perto da pirâmide")
	# entrada da pirâmide
	for cr in p.criaturas: if (cr as Criatura).bando == "portal": (cr as Criatura).receber_dano(9999.0)
	h.spawn(Piramide.PORTAL + Vector3(0, 0.1, 2.2), PI); await _fisica(0.4)
	check(p._perto == p.portal_entrada, "entrada da pirâmide com hieróglifos")
	# vistas fixas
	p.hud.visible = false; p.conversa.visible = false; h.visible = false
	var cam := Camera3D.new(); cam.fov = 60; cam.far = 300; p.add_child(cam); cam.current = true
	var pior := Vector2i.ZERO
	for vista in VISTAS_PIRAMIDE:
		cam.global_position = vista[1]; cam.look_at(vista[2])
		var m := await _medir(vista[0])
		pior = Vector2i(maxi(pior.x, m.x), maxi(pior.y, m.y))
		await shot("piramide_%s" % vista[0])
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(pior.x <= lim.x and pior.y <= lim.y and m0.x <= lim.x and m0.y <= lim.y, "desempenho (%s): pior ponto %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	cam.current = false; h.visible = true; p.conversa.visible = true; p.hud.visible = true
	h.spawn(p.placa_volta.global_position + Vector3(-0.8, 0.5, -1.0), 0.0); await _fisica(0.4)
	await _apertar("interact"); await _fisica(0.6)
	check(main.fase is Vilarejo and (main.fase as Vilarejo).chegada == "norte", "placa do deserto volta ao vilarejo")
	main.voltar_menu()


## Túmulo (Prompt 5.2): entrar pela porta da pirâmide, armadilha de lanças, zumbis, múmias que o sacerdote ergue,
## esqueletos e arqueiros (flechas), Faraó guardião, cão de três cabeças, sala do trono (vista da referência),
## desempenho e volta dentro do túmulo ao cair.
const VISTAS_TUMULO := [["referencia", Vector3(0.0, 1.3, -109.6), Vector3(0.0, 2.9, -127.0)],
	["trono_perto", Vector3(0.0, 1.8, -117.5), Vector3(0.0, 2.6, -127.0)],
	["estatuas", Vector3(0.5, 2.0, -26.5), Vector3(-7.2, 1.9, -28.5)],
	["corredor", Vector3(0.0, 1.6, -1.0), Vector3(0.0, 1.2, -18.0)],
	["mumias", Vector3(-1.5, 2.2, -19.0), Vector3(2.0, 0.8, -38.0)],
	["esqueletos", Vector3(0.0, 1.6, -41.0), Vector3(0.0, 1.0, -58.0)],
	["galeria", Vector3(2.0, 2.0, -59.0), Vector3(-1.0, 0.8, -77.0)],
	["feiticeiro", Vector3(-3.0, 2.4, -79.0), Vector3(2.0, 1.5, -99.0)],
	["trono_lado", Vector3(-4.5, 2.0, -111.0), Vector3(3.0, 2.0, -125.0)]]

func _piramide_tumulo() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var p: Piramide = main.iniciar_piramide("guerreiro_6")
	await _fisica(0.8)
	var h: Heroi = p.heroi
	for cr in p.inimigos_fora: if (cr as Criatura).bando == "portal": (cr as Criatura).receber_dano(9999.0)
	h.spawn(Piramide.PORTAL + Vector3(0, 0.1, 2.2), 0.0); await _fisica(0.4)
	check(p._perto == p.portal_entrada, "chegar à entrada da pirâmide")
	await _apertar("interact"); await _fisica(0.6)
	check(p.dentro and not p.lua.visible and p.ambiente.environment == p.amb_dentro, "entrar: túmulo escuro, sem lua")
	check(h.global_position.distance_to(Piramide.INT + Piramide.ENTRADA_TUMULO) < 1.0 and h.is_on_floor(), "herói no começo do túmulo, no chão")
	var m0 := await _medir("tumulo: câmera do herói")
	h.alternar_lanterna(); await _fisica(0.2)
	await shot("tumulo_heroi")
	Input.action_press("move_forward"); await _fisica(1.2); Input.action_release("move_forward")
	check(h.global_position.z < Piramide.INT.z - 4.0, "andar pelo corredor (z %.1f)" % (h.global_position.z - Piramide.INT.z))
	# armadilha: ficar parado em cima das lanças machuca quando elas sobem
	h.vida = h.vida_max; h.spawn(Piramide.INT + Vector3(-1.05, 0.1, -9.0), 0.0)
	var v0 := h.vida
	for k in 120:
		await _fisica(1.0 / 30.0)
		if h.vida < v0: break
	check(h.vida < v0, "armadilha de lanças fere quem fica em cima (%.0f)" % (v0 - h.vida))
	await shot("tumulo_lancas")
	# os zumbis foram para a floresta (reorganização): o corredor fica vazio
	var de := func(b): return p.criaturas.filter(func(x): return x.bando == b)
	check(p.criaturas.filter(func(x): return x.tipo.begins_with("zumbi")).is_empty(), "nenhum zumbi na pirâmide")
	var tl := 0.0
	# salão das múmias: o sacerdote ergue uma múmia derrubada
	var mum: Array = de.call("mumias")
	var sac: Criatura = mum.filter(func(x): return x.tipo == "sacerdote")[0]
	h.spawn(Piramide.INT + Vector3(0, 0.1, -20.0), 0.0); await _fisica(0.4)
	check(mum.all(func(x): return x.estado == "luta"), "as múmias e o sacerdote acordam juntos")
	h.alvo_travado = mum[0]; await _fisica(0.6)
	await shot("tumulo_mumias")
	h.alvo_travado = null
	var m1: Criatura = mum[0]
	m1.receber_dano(9999.0)
	var ergueu := false
	for k in 40:
		await _fisica(0.25)
		h.vida = h.vida_max
		if m1.estado == "luta": ergueu = true; break
	check(ergueu, "o sacerdote ergue a múmia caída")
	var ordem: Array = [sac]; ordem.append_array(mum.filter(func(x): return x != sac))
	h.invulneravel = 0.0
	tl = await _lutar(h, [sac], 40.0)
	check(sac.estado == "morto", "derrubar o sacerdote (%.0f s)" % tl)
	tl = await _lutar(h, mum, 90.0)
	check(mum.all(func(x): return x.estado == "morto"), "vencer as múmias (%.0f s)" % tl)
	_relatar(mum)
	# esqueletos
	var esq: Array = de.call("esqueletos")
	h.vida = h.vida_max; h.spawn(Piramide.INT + Vector3(0, 0.1, -42.0), 0.0); await _fisica(0.3)
	tl = await _lutar(h, esq, 60.0)
	check(esq.all(func(x): return x.estado == "morto"), "vencer os esqueletos e o guardião (%.0f s)" % tl)
	# galeria: arqueiros atiram flechas de longe
	var gal: Array = de.call("galeria")
	for x in gal: if not x.tipo.begins_with("arqueiro"): x.set_physics_process(false)
	h.vida = h.vida_max; h.spawn(Piramide.INT + Vector3(0, 0.1, -56.5), 0.0)
	var viu_flecha := false
	for k in 150:
		await _fisica(1.0 / 30.0)
		for f in get_tree().get_nodes_in_group("feiticos"): if f.flecha: viu_flecha = true
		if viu_flecha: break
	check(viu_flecha, "esqueletos arqueiros atiram flechas")
	await _fisica(0.15)
	await shot("tumulo_flecha")
	for x in gal: x.set_physics_process(true)
	var farao: Criatura = gal.filter(func(x): return x.tipo == "farao")[0]
	h.alvo_travado = farao; await _fisica(0.3)
	tl = await _lutar(h, gal, 120.0)
	check(gal.all(func(x): return x.estado == "morto"), "vencer a galeria e o Faraó guardião (%.0f s)" % tl)
	_relatar(gal)
	check(p.volta.z - Piramide.INT.z < -50.0, "cair volta no começo da última sala alcançada (z %.0f)" % (p.volta.z - Piramide.INT.z))
	# cão de três cabeças guarda a porta do trono
	var cao: Array = de.call("cao")
	h.vida = h.vida_max; h.spawn(Piramide.INT + Vector3(0, 0.1, -99.0), 0.0); await _fisica(0.6)
	check(cao[0].estado == "luta" and p.barra_chefe.visible, "o cão de três cabeças acorda (barra de chefe)")
	h.alvo_travado = cao[0]; await _fisica(0.4)
	await shot("tumulo_cao")
	tl = await _lutar(h, cao, 90.0)
	check(cao[0].estado == "morto", "vencer o cão de três cabeças (%.0f s)" % tl)
	# subir a escada do trono
	h.spawn(Piramide.INT + Vector3(0, 0.1, Piramide.TRONO_Z + 7.5), 0.0); await _fisica(0.2)
	Input.action_press("move_forward"); await _fisica(1.5); Input.action_release("move_forward"); await _fisica(0.3)
	check(h.global_position.y > 0.8, "subir os degraus do trono (y %.1f)" % h.global_position.y)
	# vistas fixas
	p.hud.visible = false; p.conversa.visible = false; h.visible = false
	var cam := Camera3D.new(); cam.fov = 68; cam.far = 120; p.add_child(cam); cam.current = true
	var pior := Vector2i.ZERO
	for vista in VISTAS_TUMULO:
		cam.global_position = Piramide.INT + vista[1]; cam.look_at(Piramide.INT + vista[2])
		var m := await _medir(vista[0])
		pior = Vector2i(maxi(pior.x, m.x), maxi(pior.y, m.y))
		await shot("tumulo_%s" % vista[0])
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(pior.x <= lim.x and pior.y <= lim.y and m0.x <= lim.x and m0.y <= lim.y, "desempenho (%s): pior ponto %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	cam.current = false; h.visible = true; p.conversa.visible = true; p.hud.visible = true
	# cair dentro do túmulo: volta dentro
	h.invulneravel = 0.0; h.receber_dano(9999.0); await _fisica(3.6)
	check(not h.morto and h.global_position.x > 250.0, "cair no túmulo volta dentro do túmulo")
	main.voltar_menu()

func _relatar(lista: Array) -> void:
	for x in lista:
		if x.estado != "morto": print("    vivo: %s %s %s vida %.0f" % [x.tipo, x.estado, x.global_position - Piramide.INT, x.vida])

## Feiticeiro sem Cabeça (Prompt 5.3): selo verde fecha o caminho do trono; Feiticeiro e guarda-costas acordam juntos;
## magia verde com aviso; some e reaparece; com metade da vida invoca um demônio; vencido, o selo se quebra.
func _piramide_feiticeiro() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var p: Piramide = main.iniciar_piramide("guerreiro_6")
	await _fisica(0.6)
	var h: Heroi = p.heroi
	p._entrar(); await _fisica(0.4)
	for cr in p.criaturas:   # as salas de antes já foram vencidas
		if not (cr as Criatura).bando in ["feiticeiro", "cao"]: (cr as Criatura).receber_dano(99999.0)
	await _fisica(0.3)
	var fe: Criatura = p.feiticeiro
	var gc: Criatura = p.criaturas.filter(func(x): return x.tipo == "guarda_costas")[0]
	check(fe != null and fe.estado == "dormindo", "Feiticeiro sem Cabeça espera no salão dele")
	# o selo não deixa passar (mesmo pelo lado do corredor do cão, com o Feiticeiro dormindo)
	fe.set_physics_process(false); gc.set_physics_process(false)
	h.spawn(Piramide.INT + Vector3(0, 0.1, -103.0), PI); await _fisica(0.2)
	Input.action_press("move_forward"); await _fisica(1.5); Input.action_release("move_forward")
	check(h.global_position.z < Piramide.INT.z - 100.2, "o selo verde fecha a porta do trono (z %.1f)" % (h.global_position.z - Piramide.INT.z))
	fe.set_physics_process(true); gc.set_physics_process(true)
	# entrar no salão: os dois acordam
	h.alternar_lanterna()
	h.vida = h.vida_max; h.spawn(Piramide.INT + Vector3(0, 0.1, -80.5), 0.0); await _fisica(0.6)
	check(fe.estado == "luta" and gc.estado == "luta", "Feiticeiro e guarda-costas acordam juntos")
	check(p.barra_chefe.visible and p._barra_nome.text == fe.nome, "barra do chefe: %s" % p._barra_nome.text)
	# magia verde com aviso (o herói fica invulnerável para o teste não depender de sorte)
	h.invulneravel = 99.0
	var viu_conjuro := false; var viu_bola := false
	for k in 180:
		await _fisica(1.0 / 30.0)
		if fe._conjuro >= 0.0: viu_conjuro = true
		for f in get_tree().get_nodes_in_group("feiticos"):
			if not f.flecha and f.cor.g > 0.8: viu_bola = true
		if viu_bola: break
	check(viu_conjuro and viu_bola, "magia verde com aviso (ergue os braços antes)")
	await shot("feiticeiro_magia")
	# some na fumaça e reaparece num dos cantos
	fe._tele_t = 0.0; fe._conjuro = -1.0; fe._feitico_t = 5.0
	var antes := fe.global_position; var tele := false
	for k in 60:
		await _fisica(1.0 / 30.0)
		if fe.global_position.distance_to(antes) > 2.5: tele = true; break
	check(tele, "some na fumaça e reaparece em outro canto")
	# metade da vida: invoca o demônio
	var n0 := p.criaturas.size()
	fe.receber_dano(fe.dados.vida * 0.55); await _fisica(0.4)
	var dem: Array = p.criaturas.filter(func(x): return x.tipo == "demonio")
	check(p.criaturas.size() == n0 + 1 and dem.size() == 1 and dem[0].estado == "luta", "com metade da vida invoca um demônio")
	h.alvo_travado = dem[0]; await _fisica(0.8)
	await shot("feiticeiro_demonio")
	h.alvo_travado = null
	# luta de verdade: guarda-costas primeiro, depois o Feiticeiro
	h.invulneravel = 0.0
	var tl := await _lutar(h, [gc], 60.0)
	check(gc.estado == "morto", "vencer o guarda-costas (%.0f s)" % tl)
	var m_luta := await _medir("luta com o Feiticeiro")
	tl = await _lutar(h, [fe], 120.0)
	check(fe.estado == "morto", "vencer o Feiticeiro sem Cabeça (%.0f s)" % tl)
	_relatar([fe, gc] + dem)
	await _fisica(1.2)
	check(dem[0].estado == "morto", "o demônio cai junto com o mestre")
	check(not is_instance_valid(p.selo), "o selo verde se quebra")
	await shot("feiticeiro_vencido")
	h.vida = h.vida_max; h.spawn(Piramide.INT + Vector3(0, 0.1, -98.0), 0.0); await _fisica(0.2)
	p.criaturas.filter(func(x): return x.tipo == "cao")[0].set_physics_process(false)
	Input.action_press("move_forward"); await _fisica(1.2); Input.action_release("move_forward")
	check(h.global_position.z < Piramide.INT.z - 101.0, "o caminho do trono fica aberto (z %.1f)" % (h.global_position.z - Piramide.INT.z))
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m_luta.x <= lim.x and m_luta.y <= lim.y, "desempenho na luta (%s): %d chamadas, %d mil primitivas" % [Settings.quality, m_luta.x, m_luta.y / 1000])
	main.voltar_menu()

## Anúbis e final (Prompt 5.4): espera de pé no trono, acorda com fala, magia dourada com aviso, chama múmias com
## metade da vida e fica mais rápido; vencido, missão concluída, saída da pirâmide e vilarejo ao amanhecer com o final.
func _piramide_anubis() -> void:
	var main := get_parent()
	Missoes.reiniciar(); Missoes.estado["piramide"] = "ativa"
	var p: Piramide = main.iniciar_piramide("guerreiro_6")
	await _fisica(0.6)
	var h: Heroi = p.heroi
	p._entrar(); await _fisica(0.3)
	for cr in p.criaturas: if (cr as Criatura).bando != "trono": (cr as Criatura).receber_dano(99999.0)
	await _fisica(1.0)
	var an: Criatura = p.anubis
	check(an != null and an.estado == "dormindo" and an.global_position.y > 0.9, "Anúbis espera de pé no alto do trono (y %.1f)" % an.global_position.y)
	# vista da referência, agora com Anúbis no trono
	h.alternar_lanterna()
	p.hud.visible = false; h.visible = false
	var cam := Camera3D.new(); cam.fov = 68; cam.far = 120; p.add_child(cam); cam.current = true
	cam.global_position = Piramide.INT + Vector3(0.0, 1.3, -109.6); cam.look_at(Piramide.INT + Vector3(0.0, 2.9, -127.0))
	await _medir("referencia com Anúbis")
	await shot("anubis_trono")
	cam.current = false; p.hud.visible = true; h.visible = true
	# chegar perto: ele acorda e desce
	h.spawn(Piramide.INT + Vector3(0, 0.1, -112.0), 0.0); await _fisica(0.3)
	check(an.estado == "dormindo", "de longe ele parece só mais uma estátua")
	h.spawn(Piramide.INT + Vector3(0, 0.1, -116.0), 0.0); await _fisica(0.5)
	check(an.estado == "luta" and p.barra_chefe.visible and p._barra_nome.text == "Anúbis", "Anúbis acorda (barra de chefe)")
	h.invulneravel = 99.0
	var viu_conjuro := false; var viu_bola := false
	for k in 210:
		await _fisica(1.0 / 30.0)
		if an._conjuro >= 0.0: viu_conjuro = true
		for f in get_tree().get_nodes_in_group("feiticos"):
			if not f.flecha and f.cor.r > 0.9 and f.cor.b < 0.4: viu_bola = true
		if viu_bola: break
	check(viu_conjuro and viu_bola, "magia dourada com aviso")
	h.alvo_travado = an; await _fisica(0.5)
	await shot("anubis_luta")
	h.alvo_travado = null
	var n0 := p.criaturas.size()
	an.receber_dano(an.dados.vida * 0.55); await _fisica(0.5)
	var mumias: Array = p.criaturas.slice(n0)
	check(mumias.size() == 2 and mumias.all(func(x): return x.tipo == "mumia" and x.estado == "luta"), "com metade da vida chama duas múmias")
	check(an._invocou, "fica furioso (mais rápido) na segunda metade")
	await shot("anubis_mumias")
	h.invulneravel = 0.0
	var m_luta := await _medir("luta com Anúbis")
	var tl := await _lutar(h, [an], 150.0)
	_relatar([an])
	check(an.estado == "morto", "vencer Anúbis (%.0f s)" % tl)
	await _fisica(1.0)
	check(mumias.all(func(x): return x.estado == "morto"), "as múmias desabam junto")
	check(Missoes.de("piramide") == "concluida" and Missoes.clima_vilarejo() == "amanhecer", "missão concluída: o vilarejo vai amanhecer")
	check(p.placa_fim != null, "aparece a saída da pirâmide")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m_luta.x <= lim.x and m_luta.y <= lim.y, "desempenho na luta (%s): %d chamadas, %d mil primitivas" % [Settings.quality, m_luta.x, m_luta.y / 1000])
	h.vida = h.vida_max; h.spawn(p.placa_fim.global_position + Vector3(0, 0.1, 1.2), 0.0); await _fisica(0.4)
	check(p._perto == p.placa_fim, "chegar à saída")
	await _apertar("interact"); await _fisica(0.8)
	var v = main.fase
	check(v is Vilarejo and v.clima == "amanhecer", "volta ao vilarejo ao amanhecer")
	if not (v is Vilarejo): return
	await _fisica(0.6)
	check(v.conversa.caixa.visible and Missoes.final_visto, "cena final: o sol voltou")
	await shot("final_vilarejo")
	await _conversar_ate_fim(v)
	v.conversa.visible = false; v.hud.visible = false
	var cam2 := Camera3D.new(); cam2.fov = 55; cam2.far = 400; v.add_child(cam2); cam2.current = true
	cam2.global_position = Vector3(-3.0, 1.75, 12.0); cam2.look_at(Vector3(8.0, 1.6, 2.0))
	await _fisica(0.3)
	await shot("final_vilarejo_sol")
	main.voltar_menu()


## Heróis do Bloco 6: cada um com a arma certa, o ataque (tiro ou golpe) acerta, o poder funciona e tem recarga,
## e luta de verdade no acampamento da pirâmide. Lista pela variável GC_HEROIS (padrão: todos os heróis com ataque).
func _herois(lista: Array) -> void:
	var main := get_parent()
	for id in lista:
		var dados := HeroisData.por_id(id)
		check(dados.get("pronto", false), "%s: liberado na escolha" % dados.nome)
		Missoes.reiniciar()
		var p: Piramide = main.iniciar_piramide(id)
		await _fisica(0.6)
		var h: Heroi = p.heroi
		check(h.is_on_floor() and h.vida_max == dados.get("vida", 100.0), "%s: entra no jogo (vida %d)" % [dados.nome, h.vida_max])
		var arma: String = {"espada": "Espada", "flecha": "Arco", "flecha_curta": "Arco", "fogo": "Cajado", "luz": "Cajado",
			"katana": "Katana", "lanca": "Lanca", "machado": "Machado", "faca": "Faca", "espadao": "Espadao"}.get(h.ataque, "?")
		check(h.espada != null and h.espada.name == arma, "%s: carrega %s" % [dados.nome, arma])
		# alvo parado a 10 m (guarda acordado, sem se mexer)
		var g: Criatura = p.criaturas.filter(func(x): return x.bando == "acamp1")[0]
		var outro: Criatura = p.criaturas.filter(func(x): return x.bando == "acamp1")[1]
		for x in p.criaturas: if x != g and x != outro: (x as Criatura).set_physics_process(false)
		g.acordar(); g.set_physics_process(false); outro.set_physics_process(false)
		g.global_position = Vector3(0, 0.1, 18); outro.global_position = Vector3(1.4, 0.1, 18.3)
		h.spawn(Vector3(0, 0.1, 28), 0.0); await _fisica(0.3)
		h.alvo_travado = g
		var v0 := g.vida; var v1 := outro.vida; var corpo := Heroi.COMBOS.has(h.ataque); var viu_tiro := corpo
		if corpo: h.spawn(Vector3(0, 0.1, 19.8), 0.0)
		await _apertar("attack")
		for k in 60:
			await _fisica(1.0 / 30.0)
			if not get_tree().get_nodes_in_group("projeteis_heroi").is_empty(): viu_tiro = true
			if k == 12: await shot("heroi_%s_ataque" % id)
			if g.vida < v0 and k > 14: break
		check(viu_tiro and g.vida < v0, "%s: o ataque acerta (%.0f de dano)" % [dados.nome, v0 - g.vida])
		if h.ataque == "fogo": check(outro.vida < v1, "%s: a bola de fogo explode e queima quem está do lado" % dados.nome)
		h.alvo_travado = null
		# poder especial
		if h.poder != "":
			v0 = g.vida
			var v_outro := outro.vida
			match h.poder:
				"muralha", "bencao", "grito", "chuva", "luz_sagrada": h.spawn(Vector3(0, 0.1, 21.0), 0.0)
				"corte": h.spawn(Vector3(0, 0.1, 23.0), 0.0)
				"armadilha": h.spawn(Vector3(0, 0.1, 19.6), 0.0)
			if h.poder == "grito": outro.acordar()
			await _fisica(0.2)
			if h.poder == "luz_sagrada": h.vida = 30.0
			var x0 := h.global_position.z
			await _apertar("special")
			var facas := get_tree().get_nodes_in_group("projeteis_heroi").size()
			await _fisica(0.3)
			check(h.poder_recarga > 0.0 and p.hud.rotulo_poder.visible, "%s: poder especial usado (recarga %.0f s)" % [dados.nome, h.poder_recarga])
			match h.poder:
				"visao":
					var marcas := get_tree().get_nodes_in_group("visao_elfica").size()
					check(marcas >= 5, "%s: Visão élfica marca as criaturas por perto (%d)" % [dados.nome, marcas])
				"muralha":
					await _fisica(1.6)
					check(get_tree().get_nodes_in_group("muralhas").size() == 1 and g.vida < v0, "%s: a muralha de chamas queima (%.0f)" % [dados.nome, v0 - g.vida])
				"corte":
					check(x0 - h.global_position.z > 4.5 and g.vida < v0, "%s: Corte relâmpago avança %.1f m e corta (%.0f)" % [dados.nome, x0 - h.global_position.z, v0 - g.vida])
				"escudo":
					var vh := h.vida; h.invulneravel = 0.0; h.receber_dano(20.0)
					check(h.escudo_t > 0.0 and vh - h.vida < 5.0, "%s: com o escudo, um golpe de 20 tira só %.0f" % [dados.nome, vh - h.vida])
				"bencao":
					check(g.vida < v0 and outro.vida < v_outro, "%s: a Bênção fere todos em volta (%.0f e %.0f)" % [dados.nome, v0 - g.vida, v_outro - outro.vida])
				"grito":
					check(g._atordoado > 2.0 and outro._atordoado > 2.0, "%s: o grito atordoa as criaturas (%.1f s)" % [dados.nome, g._atordoado])
				"armadilha":
					check(g._atordoado > 3.0 and g.vida < v0, "%s: a armadilha prende (%.1f s) e fere (%.0f)" % [dados.nome, g._atordoado, v0 - g.vida])
				"chuva":
					await _fisica(0.4)
					check(facas >= 8 and g.vida < v0, "%s: Chuva de facas lança %d facas e acerta (%.0f)" % [dados.nome, facas, v0 - g.vida])
				"luz_sagrada":
					check(h.vida >= 69.0 and g.vida < v0, "%s: Luz sagrada cura (vida %.0f) e fere (%.0f)" % [dados.nome, h.vida, v0 - g.vida])
			await shot("heroi_%s_poder" % id)
			check(not h.usar_poder(), "%s: o poder precisa recarregar" % dados.nome)
		# luta de verdade contra o acampamento
		for x in p.criaturas: (x as Criatura).set_physics_process(true)
		var acamp: Array = p.criaturas.filter(func(x): return x.bando == "acamp1")
		h.vida = h.vida_max; h.spawn(Vector3(0, 0.1, 25), PI); await _fisica(0.3)
		var tl := await _lutar(h, acamp, 90.0)
		check(acamp.all(func(x): return x.estado == "morto"), "%s: vence o acampamento lutando (%.0f s)" % [dados.nome, tl])
		var m := await _medir("%s em luta" % id)
		var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
		check(m.x <= lim.x and m.y <= lim.y, "%s: desempenho (%s) %d chamadas, %d mil primitivas" % [dados.nome, Settings.quality, m.x, m.y / 1000])
		main.voltar_menu(); await _fisica(0.2)


## Cenas de cinema (Prompt 7.1): abertura, voltas ao vilarejo (entardecer e noite), chegada e queda dos 4 chefes e o
## final com o sino, os moradores e os créditos. Em cada tomada: captura e desempenho; no fim, o controle volta.
var _pior_cena := Vector2i.ZERO
func _ver_cena(c: Cinematica, nome: String, pular_no := -1) -> void:
	check(c != null and Cinematica.ativa == c, "cena \"%s\" começa" % nome)
	if c == null: return
	var h = c.fase.get("heroi")
	check(h == null or h.congelado, "%s: herói parado durante a cena" % nome)
	var n := c.tomadas.size()
	for i in n:
		if not is_instance_valid(c) or c._saindo: break
		if pular_no == i: c.pular(); break
		c._t = c._dur * (0.5 if c.tomada().get("creditos", false) else 0.7); c._letras = 9999.0
		await _fisica(0.25)
		var m := await _medir("%s %d" % [nome, i + 1])
		_pior_cena = Vector2i(maxi(_pior_cena.x, m.x), maxi(_pior_cena.y, m.y))
		await shot("cena_%s_%d" % [nome, i + 1])
		if i < n - 1: c._proxima()
		else: c.avancar(); c.avancar()
	await _fisica(1.2)
	check(Cinematica.ativa == null, "%s: a cena termina" % nome)
	if h: check(not h.congelado and h.camera.current, "%s: o controle e a câmera voltam ao herói" % nome)

func _cenas() -> void:
	var main := get_parent()
	# 1) abertura (Novo jogo)
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia", "sul", true)
	await _fisica(0.5)
	check(v.cena != null, "Novo jogo abre com a cena de abertura")
	await _ver_cena(v.cena, "abertura")
	check(v.hud.get_meta("mostrar", true) == true, "o HUD volta depois da abertura")
	# Esc pula a cena inteira
	v = main.iniciar_vilarejo("guerreiro_6", "dia", "sul", true); await _fisica(0.5)
	var ev := InputEventAction.new(); ev.action = "ui_cancel"; ev.pressed = true; Input.parse_input_event(ev)
	await _fisica(1.2)
	check(Cinematica.ativa == null and not v.heroi.congelado and main.fase == v, "[Esc] pula a cena (sem voltar ao menu)")
	# 2) voltas ao vilarejo
	Missoes.estado["treino"] = "concluida"; Missoes.estado["floresta"] = "concluida"; Missoes._atualizar()
	v = main.iniciar_vilarejo("guerreiro_6", "entardecer", "norte"); await _fisica(0.5)
	await _ver_cena(v.cena, "volta_entardecer")
	v = main.iniciar_vilarejo("guerreiro_6", "entardecer", "norte"); await _fisica(0.5)
	check(Cinematica.ativa == null, "a volta do entardecer só aparece uma vez")
	Missoes.estado["cabana"] = "concluida"; Missoes._atualizar()
	v = main.iniciar_vilarejo("guerreiro_6", "noite", "norte"); await _fisica(0.5)
	await _ver_cena(v.cena, "volta_noite")
	var lucas: Morador = v.moradores["npc_2"]
	check(not lucas._rota.is_empty() or lucas.par != null or lucas.dados.has("pos"), "Lucas volta à rota dele depois da cena")
	# 3) chefes: Druida
	Missoes.reiniciar(); Missoes.estado["treino"] = "concluida"; Missoes.estado["floresta"] = "ativa"
	var f: Floresta = main.iniciar_floresta("guerreiro_6"); await _fisica(0.8)
	var h: Heroi = f.heroi
	h.spawn(Vector3(0, 0.6, -158), 0.0); await _fisica(0.3)
	Input.action_press("move_forward"); await _fisica(2.8); Input.action_release("move_forward")
	var vida0 := h.vida
	check(f.druida.estado == "luta", "Druida acorda")
	var c := Cinematica.ativa
	if c: await _fisica(1.0)
	check(h.vida == vida0, "durante a cena o chefe não ataca")
	await _ver_cena(c, "druida")
	f.druida.receber_dano(99999.0); await _fisica(0.3)
	await _ver_cena(Cinematica.ativa, "druida_queda")
	# Bruxa
	Missoes.reiniciar(); Missoes.estado["floresta"] = "concluida"; Missoes._atualizar(); Missoes.estado["cabana"] = "ativa"
	var cb: Cabana = main.iniciar_cabana("guerreiro_6"); await _fisica(0.8)
	cb.heroi.spawn(Vector3(1.2, Cabana.PORAO_Y + 0.2, 0.8), 0.0); await _fisica(0.2)
	for cr in cb.criaturas:
		if cr != cb.bruxa: (cr as Criatura).receber_dano(9999.0)
	cb.sustos["porta"] = true; cb.sustos["corredor"] = true
	await _fisica(0.3)
	cb.heroi.spawn(Vector3(1.2, Cabana.PORAO_Y + 0.2, 0.8), 0.0); await _fisica(0.3)
	if not cb.heroi.lanterna_ligada: cb.heroi.alternar_lanterna()
	Input.action_press("move_forward"); await _fisica(1.5); Input.action_release("move_forward")
	check(cb.bruxa.estado == "luta", "Bruxa acorda")
	await _ver_cena(Cinematica.ativa, "bruxa")
	cb.bruxa.receber_dano(99999.0); await _fisica(0.3)
	await _ver_cena(Cinematica.ativa, "bruxa_queda")
	# Feiticeiro e Anúbis
	Missoes.reiniciar(); Missoes.estado["piramide"] = "ativa"
	var p: Piramide = main.iniciar_piramide("guerreiro_6"); await _fisica(0.6)
	p._entrar(); await _fisica(0.4)
	for t in ["farao", "cao", "general", "tita", "troll", "rainha", "gigante"]: Cinematica.vistas[t] = true
	for cr in p.criaturas:
		if not (cr as Criatura).bando in ["feiticeiro", "trono"]: (cr as Criatura).receber_dano(99999.0)
	await _fisica(0.3)
	p.heroi.alternar_lanterna()
	p.heroi.spawn(Piramide.INT + Vector3(0, 0.1, -80.5), 0.0); await _fisica(0.6)
	check(p.feiticeiro.estado == "luta", "Feiticeiro acorda")
	await _ver_cena(Cinematica.ativa, "feiticeiro")
	p.feiticeiro.receber_dano(99999.0); await _fisica(0.3)
	await _ver_cena(Cinematica.ativa, "feiticeiro_queda")
	await _fisica(1.0)
	p.heroi.spawn(Piramide.INT + Vector3(0, 0.1, -116.0), 0.0); await _fisica(0.6)
	check(p.anubis.estado == "luta", "Anúbis acorda")
	await _ver_cena(Cinematica.ativa, "anubis")
	p.anubis.receber_dano(99999.0); await _fisica(0.3)
	await _ver_cena(Cinematica.ativa, "anubis_queda")
	# 4) final
	check(Missoes.de("piramide") == "concluida", "pirâmide concluída")
	v = main.iniciar_vilarejo("guerreiro_6", "amanhecer", "norte"); await _fisica(0.6)
	check(v.cena != null and Missoes.final_visto, "cena final começa")
	check(v.sino != null, "sino na torre da igreja")
	check(Audio.tocando_musica() != null, "música do tema toca no final")
	await _ver_cena(v.cena, "final")
	check(not v.moradores["npc_2"]._rota.is_empty() or v.moradores["npc_2"].par != null, "moradores voltam às rotas depois do final")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(_pior_cena.x <= lim.x and _pior_cena.y <= lim.y, "desempenho nas cenas (%s): pior %d chamadas, %d mil primitivas" % [Settings.quality, _pior_cena.x, _pior_cena.y / 1000])
	main.voltar_menu(); await _fisica(0.3)
	check(Audio.tocando_musica() != null, "música do tema toca no menu")


## Dublagem (Prompt 7.2): toda fala de morador, da Lira e dos chefes tem gravação; a conversa e a cena tocam a voz;
## a música abaixa enquanto alguém fala.
func _vozes() -> void:
	var faltam: Array = []
	var total := 0
	var textos: Array = []
	for d in MoradoresData.LISTA:
		for k in d.falas: textos.append_array(d.falas[k])
		textos.append_array(d.get("fala_missao", []))
	for id in MoradoresData.FALAS_CLIMA:
		for k in MoradoresData.FALAS_CLIMA[id]: textos.append_array(MoradoresData.FALAS_CLIMA[id][k])
	var n_herois := 0
	for hid in FalasHerois.FALAS:
		for k in FalasHerois.FALAS[hid]: textos.append_array(FalasHerois.FALAS[hid][k]); n_herois += FalasHerois.FALAS[hid][k].size()
	check(FalasHerois.FALAS.size() == 10, "os 10 heróis têm falas (%d frases)" % n_herois)
	for t in Cinematica.CHEFES:
		var c: Dictionary = Cinematica.CHEFES[t]
		if c.has("fala"): textos.append(c.fala)
		if c.has("queda"): textos.append(c.queda)
	for t in textos:
		if not (t as String).strip_edges().trim_prefix(".").is_empty() and t != "...":
			total += 1
			if not ResourceLoader.exists(Audio.PASTA_VOZES % (t as String).md5_text()): faltam.append(t)
	check(faltam.is_empty(), "todas as %d falas de moradores, heróis e chefes têm voz (faltam %d: %s)" % [total, faltam.size(), str(faltam.slice(0, 3))])
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/vozes/vozes.json"))
	var ruins := 0; var dur := 0.0
	for ch in man:
		var st: AudioStream = load(Audio.PASTA_VOZES % ch)
		if st == null or st.get_length() < 0.6: ruins += 1
		else: dur += st.get_length()
	check(ruins == 0, "%d gravações carregam no Godot (%.0f s de fala no total)" % [man.size(), dur])
	# conversa no vilarejo toca a voz do morador
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6"); await _fisica(0.5)
	var bento: Morador = v.moradores["npc_monge"]
	v.heroi.spawn(bento.global_position + Vector3(0, 0.1, 1.5), 0.0); await _fisica(0.4)
	v.interagir(bento); await _fisica(0.3)
	check(v.conversa.caixa.visible and Audio.falando(), "falar com o Irmão Bento toca a voz dele")
	await _conversar_ate_fim(v); await _fisica(0.2)
	check(not Audio.falando(), "a voz para quando a conversa fecha")
	# herói fala ao usar o poder e ao levar um golpe forte (Elfa: poder Visão élfica)
	var tr: ArenaTreino = main.iniciar_treino("elfa_4"); await _fisica(0.5)
	FalasHerois._ultima.clear(); seed(1)
	var ok_poder := false
	for k in 6:
		tr.heroi.poder_recarga = 0.0; FalasHerois._ultima.clear(); Audio.parar_voz()
		tr.heroi.usar_poder(); await _fisica(0.2)
		if Audio.falando(): ok_poder = true; break
	check(ok_poder, "a Elfa fala ao usar o poder")
	await _fisica(3.5); Audio.parar_voz()
	var ok_dor := false
	for k in 6:
		tr.heroi.invulneravel = 0.0; tr.heroi.vida = tr.heroi.vida_max; FalasHerois._ultima.clear(); Audio.parar_voz()
		tr.heroi.receber_dano(20.0); await _fisica(0.2)
		if Audio.falando(): ok_dor = true; break
	check(ok_dor, "a Elfa reclama ao levar um golpe forte")
	Audio.parar_voz()
	# cena de abertura: a narração é falada e a tomada espera a fala acabar
	Missoes.reiniciar()
	Cinematica.desligada = false
	v = main.iniciar_vilarejo("guerreiro_6", "dia", "sul", true); await _fisica(0.5)
	var c: Cinematica = v.cena
	check(c != null and Audio.falando(), "a narração da abertura é falada")
	if c:
		var st: AudioStream = Audio._voice.stream
		check(st and c._dur >= st.get_length(), "a tomada dura o tempo da fala (%.1f s ≥ %.1f s)" % [c._dur, st.get_length() if st else 0.0])
		c.pular(); await _fisica(1.0)
	Cinematica.desligada = true
	main.voltar_menu()

# ------------------------------------------------------------------ SONS (Prompt 7.3)
func _sons() -> void:
	var nomes := ["passo_pedra", "passo_terra", "passo_madeira", "passo_areia", "golpe_ar", "acerto", "acerto_metal",
		"esquiva", "flecha", "faca", "bola_fogo", "explosao", "raio_luz", "poder", "escudo", "pocao", "dano_heroi",
		"lanterna", "ui_clique", "missao", "rugido", "rugido_chefe", "morte_criatura", "fantasma", "conjuro", "feitico",
		"porta_bate", "raizes", "lancas", "sino", "fumaca", "sussurro", "grito", "corvo", "coruja", "rajada"]
	var faltam: Array = []
	for n in nomes: if Audio._sons_de(n).is_empty(): faltam.append(n)
	check(faltam.is_empty(), "os %d efeitos usados no jogo carregam (faltam: %s)" % [nomes.size(), str(faltam)])
	var curtos: Array = []
	for m in ["vilarejo", "floresta", "cabana", "piramide", "chefe"]:
		var st: AudioStream = load("res://assets/audio/musica/%s.ogg" % m)
		if st == null or st.get_length() < 20.0: curtos.append(m)
	for a in ["vilarejo_dia", "vilarejo_entardecer", "vilarejo_noite", "vilarejo_maldicao", "floresta", "cabana", "piramide_fora", "tumulo"]:
		var st: AudioStream = load("res://assets/audio/ambiente/%s.ogg" % a)
		if st == null or st.get_length() < 20.0: curtos.append(a)
	check(curtos.is_empty(), "5 músicas e 8 ambientes carregam e duram mais de 20 s (%s)" % str(curtos))
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.5)
	check(Audio.musica_fase == "vilarejo" and Audio._amb.stream.resource_path.ends_with("vilarejo_dia.ogg"), "vilarejo de dia: música do vilarejo e ambiente de dia")
	var antes := Audio._tocando.size()
	v.heroi._passos(2.0, 2.0, false)
	check(Audio._tocando.size() > antes, "andar no vilarejo toca passo na pedra")
	v = main.iniciar_vilarejo("guerreiro_6", "noite"); await _fisica(0.5)
	check(Audio._amb.stream.resource_path.ends_with("vilarejo_noite.ogg"), "vilarejo à noite troca o ambiente")
	var f: Floresta = main.iniciar_floresta("guerreiro_6"); await _fisica(0.5)
	check(Audio.musica_fase == "floresta" and f.piso == "terra", "floresta: música da floresta e passos na terra")
	var nomes_f: Array = Audio._soltos.map(func(x): return x[0])
	check("corvo" in nomes_f and "coruja" in nomes_f and "rajada" in nomes_f, "floresta: corvos, corujas e rajadas de vento soltos")
	Audio.modo_luta(true)
	check(Audio.tocando_musica().resource_path.ends_with("chefe.ogg"), "luta com chefe troca para a música de luta")
	Audio.modo_luta(false); await _fisica(0.2)
	check(Audio.tocando_musica().resource_path.ends_with("floresta.ogg"), "depois da luta volta a música da fase")
	var c: Cabana = main.iniciar_cabana("guerreiro_6"); await _fisica(0.5)
	check(Audio.musica_fase == "cabana" and c.piso == "madeira", "cabana: música própria e passos na madeira")
	var nomes_c: Array = Audio._soltos.map(func(x): return x[0])
	check("sussurro" in nomes_c and "grito" in nomes_c and Audio._sons_de("sussurro").size() >= 8, "cabana: sussurros (%d frases) e gritos soltos" % Audio._sons_de("sussurro").size())
	Audio._solto_t = 0.0; var n0 := Audio._tocando.filter(func(x): return is_instance_valid(x)).size(); await _fisica(0.1)
	check(Audio._tocando.filter(func(x): return is_instance_valid(x)).size() > n0, "um som solto toca em volta do jogador")
	var p: Piramide = main.iniciar_piramide("guerreiro_6"); await _fisica(0.5)
	check(Audio.musica_fase == "piramide" and p.piso == "areia", "pirâmide: música própria e passos na areia")
	for i in 30: Audio.sfx("acerto", Vector3(0, 1, 0))
	await _fisica(0.05)
	check(Audio._tocando.filter(func(x): return is_instance_valid(x)).size() <= Audio.MAX_SONS, "no máximo %d efeitos ao mesmo tempo" % Audio.MAX_SONS)
	main.voltar_menu(); await _fisica(0.3)
	check(Audio.tocando_musica() != null and Audio.tocando_musica().resource_path.ends_with("the_room_that_isnt_there.mp3"), "voltar ao menu toca o tema")

# ------------------------------------------------------------------ REORGANIZAÇÃO DOS VILÕES (pedido do autor)
## Vampiro e padre no vilarejo à noite (não de dia); cabana só com assombrações; zumbis e os outros na floresta.
func _viloes() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.4)
	check(v.criaturas.is_empty(), "de dia não há vilões no vilarejo")
	Missoes.estado["floresta"] = "concluida"; Missoes.estado["cabana"] = "concluida"; Missoes._atualizar()
	v = main.iniciar_vilarejo("guerreiro_6", "noite"); await _fisica(0.8)
	var tipos: Array = v.criaturas.map(func(c): return c.tipo)
	check("vampiro" in tipos and "padre" in tipos, "à noite: o padre amaldiçoado e o nobre vampiro (%s)" % str(tipos))
	check(v.criaturas.all(func(c): return c.estado == "dormindo" and c.is_on_floor()), "os dois esperam parados, no chão")
	# cantos onde o vampiro reaparece: livres (sem casa, cerca ou carroça)
	var esp := v.get_world_3d().direct_space_state
	var livres := 0
	for pt in v.pontos_bruxa:
		var q := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.45; cap.height = 1.7
		q.shape = cap; q.transform = Transform3D(Basis(), (pt as Vector3) + Vector3(0, 1.0, 0)); q.collision_mask = Camadas.MUNDO
		if esp.intersect_shape(q, 1).is_empty(): livres += 1
		else: print("  canto ocupado: ", pt, " por ", esp.intersect_shape(q, 1)[0].collider.name)
	check(livres == v.pontos_bruxa.size(), "cantos de reaparição do vampiro livres (%d de %d)" % [livres, v.pontos_bruxa.size()])
	var padre: Criatura = v.criaturas.filter(func(c): return c.tipo == "padre")[0]
	var vamp: Criatura = v.criaturas.filter(func(c): return c.tipo == "vampiro")[0]
	var h := v.heroi
	# retratos (câmera fixa, sem interface)
	var cam := Camera3D.new(); cam.fov = 50; v.add_child(cam); cam.current = true
	var luz := OmniLight3D.new(); luz.light_color = Color(1.0, 0.75, 0.45); luz.light_energy = 1.6; luz.omni_range = 7.0; v.add_child(luz)
	v.hud.visible = false
	for c in [padre, vamp]:
		var frente := Vector3(sin(c.casa_yaw), 0, cos(c.casa_yaw))
		cam.global_position = c.global_position + frente * 3.2 + Vector3(0, 1.4, 0); cam.look_at(c.global_position + Vector3(0, 0.95, 0))
		luz.global_position = cam.global_position + Vector3(0.8, 0.2, 0)
		await _fisica(0.3); await shot("retrato_%s" % c.tipo)
	cam.queue_free(); luz.queue_free(); v.hud.visible = true; await _fisica(0.1)
	h.spawn(padre.global_position + Vector3(0, 0.1, 4.0), PI); await _fisica(0.4)
	if not h.lanterna_ligada: h.alternar_lanterna()
	check(padre.estado == "luta", "chegar perto da igreja acorda o padre")
	h.alvo_travado = padre; await _fisica(0.8); await shot("viloes_padre"); h.alvo_travado = null
	var tl := await _lutar(h, [padre], 60.0)
	check(padre.estado == "morto", "vencer o padre lutando (%.0f s)" % tl)
	h.vida = h.vida_max; h.spawn(vamp.global_position + Vector3(-3.5, 0.1, 0), PI / 2); await _fisica(0.5)
	check(vamp.estado == "luta" and v.barra_chefe.visible, "o vampiro acorda e aparece a barra de vida dele")
	check(Audio.tocando_musica() != null and Audio.tocando_musica().resource_path.ends_with("chefe.ogg"), "toca a música de luta")
	h.alvo_travado = vamp; await _fisica(0.6); await shot("viloes_vampiro"); h.alvo_travado = null
	var m := await _medir("vilarejo à noite: luta com o vampiro")
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(m.x <= lim.x and m.y <= lim.y, "desempenho (%s): %d chamadas, %d mil primitivas" % [Settings.quality, m.x, m.y / 1000])
	var p0 := vamp.global_position; var sumiu := false
	for k in 60:
		await _fisica(0.25); h.vida = h.vida_max
		if vamp.global_position.distance_to(p0) > 4.0: sumiu = true; break
	check(sumiu, "o vampiro some na fumaça e reaparece em outro canto")
	# cair: os vilões vivos voltam ao lugar
	h.invulneravel = 0.0; h.receber_dano(9999.0); await _fisica(3.6)
	check(vamp.estado == "dormindo" and vamp.global_position.distance_to(vamp.casa) < 0.5, "ao cair, o vampiro volta ao lugar")
	h.vida = h.vida_max; h.spawn(vamp.global_position + Vector3(-3.5, 0.1, 0), PI / 2); await _fisica(0.4)
	tl = await _lutar(h, [vamp], 120.0)
	check(vamp.estado == "morto", "vencer o vampiro lutando (%.0f s)" % tl)
	await _fisica(0.5)
	v = main.iniciar_vilarejo("guerreiro_6", "noite"); await _fisica(0.5)
	check(v.criaturas.is_empty(), "vencidos, não voltam na próxima visita")
	# floresta: os que vieram da cabana e da pirâmide
	var f: Floresta = main.iniciar_floresta("guerreiro_6"); await _fisica(0.8)
	var tf: Array = f.criaturas.map(func(c): return c.tipo)
	check(["zumbi", "zumbi_mulher", "cria", "palhaco", "fada_ma"].all(func(t): return t in tf), "na floresta: zumbis, cria, palhaço e fada sombria")
	check(tf.count("zumbi") + tf.count("zumbi_mulher") == 6, "6 zumbis na floresta (%d)" % (tf.count("zumbi") + tf.count("zumbi_mulher")))
	var cruz: Array = f.criaturas.filter(func(c): return c.bando == "cruz")
	h = f.heroi; h.spawn(Vector3(-36, 0.6, -61), -PI / 2); await _fisica(0.3)
	if not h.lanterna_ligada: h.alternar_lanterna()
	check(cruz.all(func(c): return c.estado == "luta"), "perto da cruz, os zumbis saem da terra juntos")
	await _fisica(2.0); h.alvo_travado = cruz[0]; await _fisica(0.4); await shot("viloes_zumbis_floresta"); h.alvo_travado = null
	tl = await _lutar(h, cruz, 90.0)
	check(cruz.all(func(c): return c.estado == "morto"), "vencer os zumbis da cruz (%.0f s)" % tl)
	for t in ["palhaco", "fada_ma", "cria"]:
		var cr: Criatura = f.criaturas.filter(func(c): return c.tipo == t)[0]
		h.vida = h.vida_max; h.spawn(cr.casa + Vector3(0, 0.6, 3.0), 0.0); await _fisica(0.5)
		if cr.estado == "dormindo": h.spawn(cr.casa + Vector3(0, 0.6, 1.8), 0.0); await _fisica(0.5)
		check(cr.estado == "luta", "%s acorda na floresta" % cr.nome)
		if t == "palhaco": await shot("viloes_palhaco_floresta")
		tl = await _lutar(h, [cr], 45.0)
		check(cr.estado == "morto", "vencer %s (%.0f s)" % [cr.nome, tl])
	main.voltar_menu()

# ------------------------------------------------------------------ VILAREJO EXPLORÁVEL (interiores)
func _interiores() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.6)
	var h := v.heroi
	var porta: Node3D = v.get_node("Porta_taverna")
	var f: Vector3 = Vilarejo.PORTAS.taverna.frente
	h.spawn(Vilarejo.PORTAS.taverna.porta + f * 1.3 + Vector3(0, 0.1, 0), atan2(f.x, f.z)); await _fisica(0.4)
	check(v._perto == porta, "na frente da taverna aparece [E] Entrar na taverna (%s)" % (v._titulo(v._perto) if v._perto else "nada"))
	var clara: Morador = v.moradores["npc_13"]
	var clara_fora := clara.global_position
	h.vida = 55.0
	v.interagir(porta); await _fisica(1.2)
	var it := v.dentro
	check(it != null and it.tipo == "taverna" and h.global_position.distance_to(it.to_global(it.entrada)) < 1.0, "entrar: o herói aparece dentro da taverna")
	check(absf(h.vida - 55.0) < 0.1, "entrar não cura nem muda a vida (%.0f)" % h.vida)
	var casa: Node3D = v.find_children("*", "Node3D", false, false).filter(func(n): return n is MeshInstance3D or n.name.begins_with("casa") or n.scene_file_path.contains("casa_"))[0]
	check(not v.get_node("Lua").visible if v.has_node("Lua") else not casa.visible, "lá dentro, o vilarejo fica escondido")
	check(clara.visible and clara.global_position.distance_to(it.to_global(it.lugares[0][0])) < 0.3, "Dona Clara está atrás do balcão")
	check(v.moradores["viking"].visible and v.moradores["viking"].global_position.distance_to(h.global_position) < 15.0, "Ragnar bebe numa mesa")
	await _fisica(0.5); await shot("taverna_heroi")
	var m0 := await _medir("taverna: câmera do herói")
	# vistas da taverna (câmera fixa, sem interface)
	v.hud.set_meta("mostrar", false); h.visible = false; h.spawn(it.to_global(Vector3(0, 0.1, 0)), 0.0)   # longe das portas: sem dica na tela
	var cam := Camera3D.new(); cam.fov = 62; it.add_child(cam); cam.current = true
	var vistas := [["taverna_geral", Vector3(5.6, 1.8, 5.4), Vector3(-2.0, 2.6, -4.0)], ["taverna_balcao", Vector3(1.0, 1.7, 1.2), Vector3(-2.0, 1.4, -5.0)],
		["taverna_lareira", Vector3(1.0, 1.8, 2.5), Vector3(6.5, 1.2, -0.8)], ["taverna_mezanino", Vector3(-5.6, 4.9, -1.5), Vector3(3.0, 1.0, 3.0)],
		["taverna_entrada", Vector3(-3.0, 4.6, -4.6), Vector3(4.5, 1.2, 5.0)]]
	var pior := m0
	for vs in vistas:
		cam.position = vs[1]; cam.look_at(it.to_global(vs[2]))
		await _fisica(0.3); await shot(vs[0])
		var mm := await _medir(vs[0])
		pior = Vector2i(maxi(pior.x, mm.x), maxi(pior.y, mm.y))
	cam.queue_free(); v.hud.set_meta("mostrar", true); h.visible = true
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(pior.x <= lim.x and pior.y <= lim.y, "desempenho na taverna (%s): pior %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	# conversar com a Dona Clara lá dentro
	h.spawn(clara.global_position + Vector3(0, 0.05, 1.6), 0.0); await _fisica(0.4)
	check(v._perto == clara, "dá para falar com a Dona Clara no balcão")
	v.interagir(clara); await _fisica(0.3)
	check(v.conversa.caixa.visible, "conversa com a Dona Clara abre")
	await _conversar_ate_fim(v); await _fisica(0.2)
	# subir a escada até o mezanino
	h.spawn(it.to_global(Vector3(-Interior.TAV.x + 0.75, 0.1, 5.6)), 0.0); await _fisica(0.3)
	Input.action_press("move_forward"); await _fisica(3.5); Input.action_release("move_forward"); await _fisica(0.3)
	var y_rel := h.global_position.y - it.global_position.y
	check(y_rel > 2.9, "subir a escada até o mezanino (altura %.1f m)" % y_rel)
	# sair pela porta
	h.spawn(it.to_global(it.entrada), PI); await _fisica(0.3)
	check(v._perto == it.saida, "perto da porta aparece [E] Sair da taverna")
	h.vida = 55.0
	v.interagir(it.saida); await _fisica(1.2)
	check(v.dentro == null and h.global_position.distance_to(Vilarejo.PORTAS.taverna.porta) < 2.0, "sair: o herói volta para a rua, na porta da taverna")
	check(absf(h.vida - 55.0) < 0.1 and v.ambiente.environment != it.ambiente and not it.visible, "o vilarejo volta como estava")
	await _fisica(0.4)
	check(clara.global_position.distance_to(clara_fora) < 3.0, "Dona Clara volta para a rua (%.1f m)" % clara.global_position.distance_to(clara_fora))
	await shot("taverna_saida")
	# à noite: o coveiro também está lá
	Missoes.estado["floresta"] = "concluida"; Missoes.estado["cabana"] = "concluida"; Missoes._atualizar()
	v = main.iniciar_vilarejo("guerreiro_6", "noite"); await _fisica(0.6)
	h = v.heroi
	h.spawn(Vilarejo.PORTAS.taverna.porta + f * 1.3 + Vector3(0, 0.1, 0), atan2(f.x, f.z)); await _fisica(0.3)
	v.interagir(v.get_node("Porta_taverna")); await _fisica(1.2)
	check(v.dentro != null and v.moradores["npc_10"].global_position.distance_to(h.global_position) < 15.0, "à noite, o coveiro Gaspar também está na taverna")
	check(v.criaturas.all(func(c): return c.process_mode == Node.PROCESS_MODE_DISABLED), "os vilões da noite ficam parados lá fora")
	v.hud.set_meta("mostrar", false); h.visible = false; h.spawn(v.dentro.to_global(Vector3(0, 0.1, 0)), 0.0)
	var cam2 := Camera3D.new(); cam2.fov = 62; v.dentro.add_child(cam2); cam2.current = true
	cam2.position = Vector3(5.6, 1.8, 5.4); cam2.look_at(v.dentro.to_global(Vector3(-2.0, 2.6, -4.0)))
	await _fisica(0.3); await shot("taverna_noite")
	main.voltar_menu()

## V.2: igreja por dentro (entrar, Irmão Bento no altar, subir os degraus do altar, sair, vistas e desempenho, noite).
func _igreja() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.6)
	var h := v.heroi
	var porta: Node3D = v.get_node("Porta_igreja")
	var f: Vector3 = Vilarejo.PORTAS.igreja.frente
	h.spawn(Vilarejo.PORTAS.igreja.porta + f * 1.3 + Vector3(0, 0.1, 0), atan2(f.x, f.z)); await _fisica(0.5)
	check(v._perto == porta, "na frente da igreja aparece [E] Entrar na igreja (%s)" % (v._titulo(v._perto) if v._perto else "nada"))
	await shot("igreja_porta_fora")
	h.vida = 60.0
	v.interagir(porta); await _fisica(1.2)
	var it := v.dentro
	check(it != null and it.tipo == "igreja" and h.global_position.distance_to(it.to_global(it.entrada)) < 1.0, "entrar: o herói aparece dentro da igreja")
	check(absf(h.vida - 60.0) < 0.1 and h.is_on_floor(), "entrar: vida igual e herói no chão (y %.2f)" % (h.global_position.y - it.global_position.y))
	var bento: Morador = v.moradores["npc_monge"]
	check(bento.visible and bento.global_position.distance_to(it.to_global(it.lugares[0][0])) < 0.3, "Irmão Bento está no altar")
	check(v.moradores["npc_5"].visible and v.moradores["npc_6"].visible, "Henrique e Marta rezam no nicho de velas")
	await _fisica(0.4); await shot("igreja_heroi")
	var pior := await _medir("igreja: câmera do herói")
	# andar pelo corredor até o altar (sobe os degraus)
	Input.action_press("move_forward"); await _fisica(4.6); Input.action_release("move_forward"); await _fisica(0.3)
	var rel := it.to_local(h.global_position)
	check(rel.z < -7.0 and rel.y > Interior.IGR_PRESB - 0.15, "andar pelo corredor e subir os degraus do altar (z %.1f, altura %.2f)" % [rel.z, rel.y])
	v.interagir(bento); await _fisica(0.3)
	check(v.conversa.caixa.visible, "conversa com o Irmão Bento abre")
	await _conversar_ate_fim(v); await _fisica(0.2)
	# vistas (câmera fixa, sem interface)
	v.hud.set_meta("mostrar", false); h.visible = false; h.spawn(it.to_global(Vector3(0, 0.1, 0)), 0.0)
	var cam := Camera3D.new(); cam.fov = 64; it.add_child(cam); cam.current = true
	var vistas := [["igreja_nave", Vector3(0, 1.7, 11.0), Vector3(0, 4.0, -12.0)], ["igreja_altar", Vector3(1.6, 1.8, -5.0), Vector3(-0.5, 2.0, -11.5)],
		["igreja_corredor", Vector3(5.6, 1.7, 10.0), Vector3(4.6, 2.4, -10.0)], ["igreja_abobada", Vector3(0, 1.6, 4.0), Vector3(0, 12.0, -6.0)],
		["igreja_entrada", Vector3(-1.0, 2.2, -7.0), Vector3(0.0, 4.0, 12.0)], ["igreja_pulpito", Vector3(1.5, 1.7, 1.0), Vector3(-3.0, 2.2, -4.0)]]
	for vs in vistas:
		cam.position = vs[1]; cam.look_at(it.to_global(vs[2]))
		await _fisica(0.3); await shot(vs[0])
		var mm := await _medir(vs[0])
		pior = Vector2i(maxi(pior.x, mm.x), maxi(pior.y, mm.y))
	cam.queue_free(); v.hud.set_meta("mostrar", true); h.visible = true
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	check(pior.x <= lim.x and pior.y <= lim.y, "desempenho na igreja (%s): pior %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	# sair
	h.spawn(it.to_global(it.entrada), PI); await _fisica(0.3); h.vida = 60.0   # (conversar com o Irmão Bento cura)
	check(v._perto == it.saida, "perto da porta aparece [E] Sair da igreja")
	v.interagir(it.saida); await _fisica(1.2)
	check(v.dentro == null and h.global_position.distance_to(Vilarejo.PORTAS.igreja.porta) < 2.2, "sair: o herói volta para a frente da igreja")
	check(not it.visible and absf(h.vida - 60.0) < 0.1, "a igreja some e a vida continua igual (visível %s, vida %.0f)" % [it.visible, h.vida])
	# entrar na taverna depois da igreja também funciona (dois interiores)
	h.spawn(Vilarejo.PORTAS.taverna.porta + Vilarejo.PORTAS.taverna.frente * 1.3 + Vector3(0, 0.1, 0), 0.0); await _fisica(0.3)
	v.interagir(v.get_node("Porta_taverna")); await _fisica(1.2)
	check(v.dentro != null and v.dentro.tipo == "taverna" and not it.visible, "depois da igreja, a taverna abre normalmente")
	v.interagir(v.dentro.saida); await _fisica(1.2)
	# à noite: só o Irmão Bento, à luz de velas
	Missoes.estado["floresta"] = "concluida"; Missoes.estado["cabana"] = "concluida"; Missoes._atualizar()
	v = main.iniciar_vilarejo("guerreiro_6", "noite"); await _fisica(0.6)
	h = v.heroi
	h.spawn(Vilarejo.PORTAS.igreja.porta + f * 1.3 + Vector3(0, 0.1, 0), atan2(f.x, f.z)); await _fisica(0.3)
	v.interagir(v.get_node("Porta_igreja")); await _fisica(1.2)
	check(v.dentro != null and v.dentro.tipo == "igreja" and v.moradores["npc_monge"].visible, "à noite dá para entrar e o Irmão Bento está lá")
	check(v.criaturas.all(func(c): return c.process_mode == Node.PROCESS_MODE_DISABLED), "o padre e o vampiro ficam parados lá fora")
	v.hud.set_meta("mostrar", false); h.visible = false; h.spawn(v.dentro.to_global(Vector3(0, 0.1, 0)), 0.0)
	var cam2 := Camera3D.new(); cam2.fov = 64; v.dentro.add_child(cam2); cam2.current = true
	cam2.position = Vector3(0, 1.7, 11.0); cam2.look_at(v.dentro.to_global(Vector3(0, 4.0, -12.0)))
	await _fisica(0.3); await shot("igreja_noite")
	var mn := await _medir("igreja_noite")
	check(mn.x <= lim.x and mn.y <= lim.y, "desempenho à noite: %d chamadas, %d mil primitivas" % [mn.x, mn.y / 1000])
	main.voltar_menu()

## V.3: casas dos moradores (5 casas): porta, entrar, passar por todos os cômodos, sair; à noite os donos estão em casa.
func _andar_ate(h: Heroi, de: Vector3, yaw: float, seg: float) -> void:
	h.spawn(de, yaw); await _fisica(0.2)
	Input.action_press("move_forward"); await _fisica(seg); Input.action_release("move_forward"); await _fisica(0.2)

## HUD novo (pedido do usuário): capturas de tela inteira na porta da Dona Rosa (carroça fora da porta), dentro da
## casa, com vida baixa e recarga de poder, e numa luta de chefe (alvo travado + barra do chefe).
func _hud() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.8)
	var h := v.heroi
	var pr: Dictionary = Vilarejo.PORTAS.casa_rosa
	var f: Vector3 = pr.frente
	check(v.hud != null and v.hud.rotulo_poder != null, "HUD criado")
	# de frente para a porta da Dona Rosa, de longe (a câmera fica atrás do herói)
	h.spawn(pr.porta + f * 7.0 + Vector3(0, 0.2, 0), atan2(-f.x, -f.z)); await _fisica(0.8)
	await shot("hud_porta_rosa_longe")
	h.spawn(pr.porta + f * 1.3 + Vector3(0, 0.2, 0), atan2(f.x, f.z)); await _fisica(0.6)
	await shot("hud_porta_rosa")
	var dmin := 999.0
	for c in v.find_children("carroca*", "Node3D", true, false): dmin = minf(dmin, (c as Node3D).global_position.distance_to(pr.porta))
	check(dmin > 4.0, "a carroça não fica na porta da Dona Rosa (a mais perto está a %.1f m)" % dmin)
	v.interagir(v.get_node("Porta_casa_rosa")); await _fisica(1.2)
	var it := v.dentro
	h.spawn(it.to_global(Vector3(-0.6, 0.1, 3.4)), PI * 0.85); await _fisica(0.6)
	await shot("hud_dentro_casa")
	h.vida = h.vida_max * 0.2; h.estamina = h.estamina_max * 0.3; h.oleo = h.oleo_max * 0.45; h.pocoes = 1
	if h.poder != "": h.poder_recarga = 7.0
	if not h.lanterna_ligada: h.alternar_lanterna()
	await _fisica(0.4); await shot("hud_vida_baixa")
	check(h.poder == "" or p_hud_ok(v), "rótulo do poder segue o estado do herói")
	# luta de chefe: Druida, com alvo travado
	Missoes.estado["treino"] = "concluida"; Missoes.estado["floresta"] = "ativa"
	var com_poder: String = HeroisData.LISTA.filter(func(x): return x.has("poder"))[0].id
	var fl: Floresta = main.iniciar_floresta(com_poder); await _fisica(0.8)
	var h2: Heroi = fl.heroi
	var dr: Criatura = fl.druida
	h2.spawn(Vector3(0, 0.6, -158), 0.0); await _fisica(0.3)
	if not h2.lanterna_ligada: h2.alternar_lanterna()
	Input.action_press("move_forward"); await _fisica(2.8); Input.action_release("move_forward")
	dr.vida = dr.dados.vida * 0.62; h2.alvo_travado = dr; h2.vida = h2.vida_max * 0.7
	if h2.poder != "": h2.poder_recarga = 6.0
	await _fisica(0.6)
	check(fl.barra_chefe.visible, "barra do chefe aparece no topo")
	await shot("hud_chefe")

func p_hud_ok(v: Vilarejo) -> bool:
	return v.hud.rotulo_poder.visible

## Baú das Almas (pedido do usuário): só salva ao abrir o baú (um por fase); "Continuar" volta na frente do último
## baú aberto, com missões, cenas vistas e poções daquele momento. Nada é salvo sozinho.
func _salvar() -> void:
	var main := get_parent()
	Salvamento.apagar()
	main.voltar_menu(); await get_tree().process_frame
	check(main.menus.principal.get_node("Continuar").disabled, "sem jogo salvo, o Continuar fica desativado")
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.8)
	check(v.bau != null, "o vilarejo tem um Baú das Almas")
	await _fisica(3.0)
	check(not Salvamento.existe(), "andar pelo vilarejo não salva nada sozinho")
	var h := v.heroi
	h.spawn(v.bau.ponto_frente(), v.bau.yaw_frente()); await _fisica(0.5)
	check(v._perto == v.bau and v._titulo(v.bau).contains("Baú das Almas"), "perto do baú aparece \"Abrir o Baú das Almas\" (perto: %s)" % (v._perto.name if v._perto else "ninguém"))
	await shot("bau_vilarejo")
	await _foto_bau(v.bau, "bau_vilarejo_perto")
	Input.action_press("interact"); await _fisica(0.1); Input.action_release("interact"); await _fisica(0.4)
	check(Salvamento.existe() and Salvamento.ler().get("fase") == "vilarejo", "abrir o baú [E] salva o jogo (fase: vilarejo)")
	await _foto_bau(v.bau, "bau_vilarejo_aberto", false)
	# progresso + salvar em cada uma das outras fases, e continuar de cada uma
	Missoes.concluir("treino"); Missoes.aceitar("floresta")
	var fases := [["floresta", func(): return main.iniciar_floresta("guerreiro_6")], ["cabana", func(): return main.iniciar_cabana("guerreiro_6")],
		["piramide", func(): return main.iniciar_piramide("guerreiro_6")]]
	for par in fases:
		var f: Node3D = par[1].call(); await _fisica(0.8)
		var b: BauAlmas = f.get("bau")
		var hf: Heroi = f.get("heroi")
		check(b != null, "%s: tem um Baú das Almas" % par[0])
		if b == null: continue
		hf.spawn(b.ponto_frente(), b.yaw_frente()); await _fisica(0.5)
		check(f.get("_perto") == b, "%s: o herói consegue chegar e interagir com o baú" % par[0])
		await shot("bau_" + par[0]); await _foto_bau(b, "bau_%s_perto" % par[0])
		hf.pocoes = 1
		check(b.abrir(hf) and Salvamento.ler().get("fase") == par[0], "%s: abrir o baú salva" % par[0])
		await _foto_bau(b, "bau_%s_aberto" % par[0], false)
		# simula fechar o jogo: zera o progresso da memória, volta ao menu e usa o Continuar
		Missoes.reiniciar(); Cinematica.vistas.clear()
		main.voltar_menu(); await get_tree().process_frame
		var cont: Button = main.menus.principal.get_node("Continuar")
		check(not cont.disabled and cont.text.contains(par[0].capitalize().replace("Piramide", "Pirâmide")), "%s: no menu, Continuar fica ativo (\"%s\")" % [par[0], cont.text])
		cont.pressed.emit(); await _fisica(1.0)
		var f2: Node3D = main.fase
		var h2: Heroi = f2.get("heroi")
		var b2: BauAlmas = f2.get("bau")
		check(f2.name.to_lower().begins_with(par[0].substr(0, 4)) and h2.global_position.distance_to(b2.ponto_frente()) < 0.8,
			"%s: Continuar abre a fase certa com o herói na frente do baú (%s, %.1f m)" % [par[0], f2.name, h2.global_position.distance_to(b2.ponto_frente())])
		check(Missoes.de("treino") == "concluida" and Missoes.de("floresta") == "ativa" and h2.pocoes == 1,
			"%s: progresso e poções voltam como estavam (treino %s, floresta %s, poções %d)" % [par[0], Missoes.de("treino"), Missoes.de("floresta"), h2.pocoes])
	# Novo jogo com jogo salvo pede confirmação (e não apaga o salvo)
	main.voltar_menu(); await get_tree().process_frame
	main.menus.principal.get_node("Novo jogo").pressed.emit(); await get_tree().process_frame
	var conf: Control = main.menus.get("_confirmar")
	check(conf != null and conf.visible and Salvamento.existe(), "Novo jogo com jogo salvo pede confirmação (o salvo continua lá)")
	await shot("menu_confirmar_novo")
	main.menus.mostrar_principal(); await get_tree().process_frame
	await shot("menu_continuar")
	Salvamento.apagar()

## Foto de perto do baú (câmera própria de lado, sem o HUD). esperar=false: tira logo (tampa aberta).
func _foto_bau(b: BauAlmas, nome: String, esperar := true) -> void:
	if shots_dir == "": return
	var cam := Camera3D.new(); cam.fov = 55.0; b.get_parent().add_child(cam)
	cam.global_position = b.global_position + b.global_basis.z * 2.4 + b.global_basis.x * 1.3 + Vector3(0, 1.35, 0)
	cam.look_at(b.global_position + Vector3(0, 0.45, 0)); cam.current = true
	var hud: Control = b.get_parent().get("hud")
	if hud: hud.visible = false
	await _fisica(0.5 if esperar else 0.35)
	await shot(nome)
	cam.queue_free()
	if hud: hud.visible = true

## Câmera x paredes (pedido do usuário): coloca o herói em muitos pontos encostados nas paredes (casas, taverna,
## igreja, vilarejo, cabana), gira a câmera em 8 direções e 2 alturas e confere se ela ficou dentro de uma parede ou
## do outro lado dela (vendo através). GC_CAM_FOTOS=1 salva fotos dos piores casos.
func _camera_paredes() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.8)
	var h := v.heroi
	var lugares := []
	for id in ["casa_rosa", "taverna", "igreja"]: lugares.append(["interior", id])
	lugares.append(["vilarejo", ""])
	var total_ruins := 0; var total := 0
	for lg in lugares:
		var area: Rect2; var y0: float
		if lg[0] == "interior":
			var pt: Dictionary = Vilarejo.PORTAS[lg[1]]
			h.spawn(pt.porta + (pt.frente as Vector3) * 1.3 + Vector3(0, 0.2, 0), 0.0); await _fisica(0.3)
			v.entrar(lg[1]); await _fisica(1.3)
			var o := v.dentro.to_global(Vector3.ZERO)
			area = Rect2(o.x - 9, o.z - 14, 18, 28); y0 = o.y
		else:
			area = Rect2(-14, -6, 24, 30); y0 = 0.0
		var pontos := _pontos_parede(v, area, y0, 36)
		var ruins := 0; var n := 0; var fotos := 0
		for pnt in pontos:
			for yi in 8:
				for pitch in [-0.95, 0.3]:
					h.global_position = pnt; h.velocity = Vector3.ZERO
					h.cam_yaw = yi * TAU / 8.0; h.cam_pitch = pitch; h._ajustar_camera_ja()
					await get_tree().physics_frame; await get_tree().physics_frame; await get_tree().physics_frame
					n += 1
					var r := _cam_ruim(h)
					if r != "":
						ruins += 1
						if OS.has_environment("GC_CAM_FOTOS") and fotos < 4:
							fotos += 1; print("    ruim (%s) em %s yaw %d pitch %.2f" % [r, pnt, yi, pitch]); await shot("cam_%s_%d" % [lg[1] if lg[1] != "" else "vilarejo", fotos])
		print("  câmera em %s: %d de %d posições ruins (%d pontos)" % [lg[1] if lg[1] != "" else "vilarejo", ruins, n, pontos.size()])
		total_ruins += ruins; total += n
		if lg[0] == "interior":
			h.spawn(v.dentro.to_global(v.dentro.entrada), PI); await _fisica(0.3)
			v.interagir(v.dentro.saida); await _fisica(1.3)
	check(total > 0 and total_ruins * 100 <= total, "câmera não entra nem atravessa paredes (%d de %d posições ruins; tolerância 1%%)" % [total_ruins, total])

## Pontos onde o herói cabe e há parede a menos de ~0,9 m (os casos difíceis para a câmera).
func _pontos_parede(fase: Node3D, area: Rect2, y0: float, maximo: int) -> Array:
	var esp := fase.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new(); q.collision_mask = Camadas.MUNDO
	var cabe := SphereShape3D.new(); cabe.radius = 0.42
	var perto := SphereShape3D.new(); perto.radius = 0.95
	var achados := []
	var x := area.position.x
	while x < area.end.x:
		var z := area.position.y
		while z < area.end.y:
			var chao := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y0 + 2.2, z), Vector3(x, y0 - 0.6, z), Camadas.MUNDO))
			if not chao.is_empty() and absf(chao.position.y - y0) < 0.35:
				var base: Vector3 = chao.position
				q.shape = cabe; q.transform = Transform3D(Basis(), base + Vector3(0, 0.95, 0))
				if esp.intersect_shape(q, 1).is_empty():
					q.shape = perto; q.transform = Transform3D(Basis(), base + Vector3(0, 1.3, 0))
					if not esp.intersect_shape(q, 1).is_empty(): achados.append(base + Vector3(0, 0.05, 0))
			z += 0.7
		x += 0.7
	# espalha: pega no máximo `maximo` pontos, distribuídos
	if achados.size() <= maximo: return achados
	var res := []; var passo := float(achados.size()) / maximo
	for i in maximo: res.append(achados[int(i * passo)])
	return res

## "" se a câmera está boa; "dentro" se está enfiada numa parede; "atrás" se há parede entre ela e o herói.
func _cam_ruim(h: Heroi) -> String:
	var esp := h.get_world_3d().direct_space_state
	var c := h.camera.global_position
	var q := PhysicsShapeQueryParameters3D.new(); q.collision_mask = Camadas.MUNDO
	var s := SphereShape3D.new(); s.radius = 0.07; q.shape = s; q.transform = Transform3D(Basis(), c); q.exclude = [h.get_rid()]
	if not esp.intersect_shape(q, 1).is_empty(): return "dentro"
	var cabeca := h.global_position + Vector3(0, 1.6, 0)
	var rq := PhysicsRayQueryParameters3D.create(cabeca, c, Camadas.MUNDO, [h.get_rid()])
	rq.hit_from_inside = false
	if not esp.intersect_ray(rq).is_empty(): return "atrás"
	return ""

func _casas() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.6)
	var h := v.heroi
	var lim := Vector2i(1400, 700000) if Settings.quality == "baixo" else Vector2i(1500, 1000000)
	var pior := Vector2i.ZERO
	for id in ["casa_rosa", "casa_ana", "casa_davi", "casa_joaquim", "casa_henrique"]:
		var pt: Dictionary = Vilarejo.PORTAS[id]
		var f: Vector3 = pt.frente
		h.spawn(pt.porta + f * 1.3 + Vector3(0, 0.2, 0), atan2(f.x, f.z)); await _fisica(0.5)
		var porta: Node3D = v.get_node("Porta_" + id)
		var ok_porta := v._perto == porta
		v.interagir(porta); await _fisica(1.2)
		var it := v.dentro
		var dentro_ok: bool = it != null and it.tipo == id and h.global_position.distance_to(it.to_global(it.entrada)) < 1.0 and h.is_on_floor()
		# passar pelos vãos: sala -> quarto, sala -> cozinha, cozinha -> banheiro
		await _andar_ate(h, it.to_global(Vector3(-2.6, 0.1, 1.0)), 0.0, 1.0)
		var quarto := it.to_local(h.global_position).z < -0.4
		await _andar_ate(h, it.to_global(Vector3(-0.6, 0.1, 2.0)), -PI / 2, 1.0)
		var cozinha := it.to_local(h.global_position).x > 1.0
		await _andar_ate(h, it.to_global(Vector3(3.6, 0.1, 1.0)), 0.0, 1.0)
		var banheiro := it.to_local(h.global_position).z < -0.4
		var mm := await _medir(id + ": câmera do herói")
		pior = Vector2i(maxi(pior.x, mm.x), maxi(pior.y, mm.y))
		check(ok_porta and dentro_ok and quarto and cozinha and banheiro, "%s: porta (%s), entra (%s), quarto/cozinha/banheiro (%s/%s/%s)" % [id, ok_porta, dentro_ok, quarto, cozinha, banheiro])
		h.spawn(it.to_global(it.entrada), PI); await _fisica(0.3)
		v.interagir(it.saida); await _fisica(1.2)
		check(v.dentro == null and h.global_position.distance_to(pt.porta) < 2.2 and not it.visible, "%s: sair volta para a rua" % id)
	# vistas dos 4 cômodos (casa da Dona Rosa, de dia)
	var pr: Dictionary = Vilarejo.PORTAS.casa_rosa
	h.spawn(pr.porta + pr.frente * 1.3 + Vector3(0, 0.2, 0), atan2(pr.frente.x, pr.frente.z)); await _fisica(0.4)
	await shot("casa_porta_fora")
	v.interagir(v.get_node("Porta_casa_rosa")); await _fisica(1.2)
	var it2 := v.dentro
	await _fisica(0.3); await shot("casa_heroi")
	v.hud.set_meta("mostrar", false); h.visible = false; h.spawn(it2.to_global(Vector3(-2.6, 0.1, -1.5)), 0.0)
	var cam := Camera3D.new(); cam.fov = 70; it2.add_child(cam); cam.current = true
	var vistas := [["casa_sala", Vector3(0.1, 1.7, 4.6), Vector3(-5.5, 0.9, 1.6)], ["casa_quarto", Vector3(0.0, 1.7, -0.6), Vector3(-4.6, 0.9, -4.2)],
		["casa_cozinha", Vector3(0.9, 1.7, 0.5), Vector3(5.5, 0.8, 4.0)], ["casa_banheiro", Vector3(1.0, 1.7, -0.4), Vector3(5.0, 0.5, -4.2)]]
	for vs in vistas:
		cam.position = vs[1]; cam.look_at(it2.to_global(vs[2]))
		await _fisica(0.3); await shot(vs[0])
		var m2 := await _medir(vs[0])
		pior = Vector2i(maxi(pior.x, m2.x), maxi(pior.y, m2.y))
	cam.queue_free(); v.hud.set_meta("mostrar", true); h.visible = true
	check(pior.x <= lim.x and pior.y <= lim.y, "desempenho nas casas (%s): pior %d chamadas, %d mil primitivas" % [Settings.quality, pior.x, pior.y / 1000])
	h.spawn(it2.to_global(it2.entrada), PI); await _fisica(0.3); v.interagir(it2.saida); await _fisica(1.2)
	# à noite: os donos estão em casa; ao sair, voltam a ficar "em casa" (escondidos na rua)
	Missoes.estado["floresta"] = "concluida"; Missoes.estado["cabana"] = "concluida"; Missoes._atualizar()
	v = main.iniciar_vilarejo("guerreiro_6", "noite"); await _fisica(0.6)
	h = v.heroi
	var rosa: Morador = v.moradores["npc_4"]
	check(not rosa.visible, "à noite a Dona Rosa não está na rua")
	h.spawn(pr.porta + pr.frente * 1.3 + Vector3(0, 0.2, 0), atan2(pr.frente.x, pr.frente.z)); await _fisica(0.3)
	v.interagir(v.get_node("Porta_casa_rosa")); await _fisica(1.2)
	var it3 := v.dentro
	check(it3 != null and rosa.visible and v.moradores["npc_7"].visible and rosa.global_position.distance_to(h.global_position) < 8.0, "à noite a Dona Rosa e o Pedro estão em casa")
	var pedro: Morador = v.moradores["npc_7"]
	h.spawn(pedro.global_position + Vector3(0, 0.05, 1.0), 0.0); await _fisica(0.3)
	check(v._perto == pedro, "dá para conversar com o Pedro na cozinha (%s)" % (v._titulo(v._perto) if v._perto else "nada"))
	v.hud.set_meta("mostrar", false); h.visible = false; h.spawn(it3.to_global(Vector3(-2.6, 0.1, -1.5)), 0.0)
	var cam2 := Camera3D.new(); cam2.fov = 70; it3.add_child(cam2); cam2.current = true
	cam2.position = Vector3(0.1, 1.7, 4.6); cam2.look_at(it3.to_global(Vector3(-5.5, 0.9, 1.6)))
	await _fisica(0.3); await shot("casa_noite")
	cam2.queue_free(); v.hud.set_meta("mostrar", true); h.visible = true
	h.spawn(it3.to_global(it3.entrada), PI); await _fisica(0.3); v.interagir(it3.saida); await _fisica(1.2)
	check(v.dentro == null and not rosa.visible, "saindo, a Dona Rosa continua em casa (não aparece na rua)")
	main.voltar_menu()

# ------------------------------------------------------------------ 8.1 PERCURSOS
## Andador: o herói anda DE VERDADE (teclas de andar e correr, câmera virada para o próximo ponto) por uma lista de
## pontos. Se ficar 2 s sem sair do lugar, ou demorar demais, anota "preso" e é posto no ponto seguinte para continuar.
## Os inimigos ficam parados e escondidos e o herói não toma dano: aqui só importa se o caminho dá passagem.
func _sem_inimigos(fase: Node) -> void:
	for c in fase.find_children("*", "Criatura", true, false):
		c.process_mode = Node.PROCESS_MODE_DISABLED; c.visible = false; (c as CollisionObject3D).collision_layer = 0

func _percorrer(h: Heroi, pontos: Array, nome: String, raio := 1.3) -> Array:
	var problemas: Array = []
	var dt := 1.0 / Engine.physics_ticks_per_second
	for i in pontos.size():
		var alvo: Vector3 = pontos[i]
		var t := 0.0; var marco := h.global_position; var t_marco := 0.0
		var limite := 12.0 + Vector2(alvo.x - h.global_position.x, alvo.z - h.global_position.z).length() / 2.0
		Input.action_press("move_forward"); Input.action_press("run")
		while true:
			h.invulneravel = 999.0; h.estamina = h.estamina_max
			var d := alvo - h.global_position; d.y = 0.0
			if d.length() < raio: break
			h.cam_yaw = atan2(-d.x, -d.z)
			await get_tree().physics_frame
			t += dt; t_marco += dt
			if t_marco > 2.0:
				if h.global_position.distance_to(marco) < 0.6:
					problemas.append("%s: preso em (%.1f, %.1f, %.1f) indo para o ponto %d (%.1f, %.1f)" % [nome, h.global_position.x, h.global_position.y, h.global_position.z, i, alvo.x, alvo.z])
					break
				marco = h.global_position; t_marco = 0.0
			if t > limite:
				problemas.append("%s: não chegou ao ponto %d (%.1f, %.1f) em %.0f s; parou em (%.1f, %.1f)" % [nome, i, alvo.x, alvo.z, limite, h.global_position.x, h.global_position.z])
				break
			if h.morto:
				problemas.append("%s: herói morreu (caiu?) indo para o ponto %d" % [nome, i]); break
		Input.action_release("move_forward"); Input.action_release("run")
		var d2 := alvo - h.global_position; d2.y = 0.0
		if d2.length() >= raio:   # continua do ponto seguinte (para achar todos os problemas de uma vez)
			h.spawn(alvo + Vector3(0, 0.6, 0), h.cam_yaw); await _fisica(0.3)
	return problemas

## Mapa de passagem: varre o chão a cada `passo` m (raio para achar o chão + cápsula do tamanho do herói) e acha a rota
## com A*. Devolve os pontos da rota (a cada ~2 m) ou [] se não houver caminho.
var _grade: AStarGrid2D
var _grade_area: Rect2
var _grade_alt := {}
func _montar_grade(fase: Node3D, area: Rect2, passo := 0.5, y_topo := 30.0, y_fundo := -10.0, y_max := INF) -> void:
	var esp := fase.get_world_3d().direct_space_state
	_grade = AStarGrid2D.new(); _grade_area = area
	_grade.region = Rect2i(0, 0, int(area.size.x / passo), int(area.size.y / passo)); _grade.cell_size = Vector2(passo, passo)
	_grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; _grade.update()
	var forma := CapsuleShape3D.new(); forma.radius = 0.4; forma.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = forma; q.collision_mask = Camadas.MUNDO
	_grade_alt.clear()
	for gx in _grade.region.size.x:
		for gz in _grade.region.size.y:
			var x := area.position.x + (gx + 0.5) * passo; var z := area.position.y + (gz + 0.5) * passo
			var r := PhysicsRayQueryParameters3D.create(Vector3(x, y_topo, z), Vector3(x, y_fundo, z), Camadas.MUNDO)
			var hit := esp.intersect_ray(r)
			if hit.is_empty(): _grade.set_point_solid(Vector2i(gx, gz)); continue
			var y: float = hit.position.y
			if y > y_max: _grade.set_point_solid(Vector2i(gx, gz)); continue   # tampo de mesa, cama: não é chão
			_grade_alt[Vector2i(gx, gz)] = y
			q.transform = Transform3D(Basis(), Vector3(x, y + 0.2 + 0.75, z))   # cápsula de 0,2 m a 1,7 m acima do chão
			if not esp.intersect_shape(q, 1).is_empty() or hit.normal.y < 0.7: _grade.set_point_solid(Vector2i(gx, gz))
	# degraus altos (caixotes baixos, base das casas): um salto de mais de 25 cm entre vizinhos vira parede
	for c in _grade_alt:
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if _grade_alt.has(n) and absf(float(_grade_alt[n]) - float(_grade_alt[c])) > 0.25:
				_grade.set_point_solid(c if float(_grade_alt[c]) > float(_grade_alt[n]) else n)

func _livre_perto(b: Vector2i, raio := 4) -> Vector2i:
	if not _grade.is_point_solid(b): return b
	var melhor := b; var md := 99.0
	for dx in range(-raio, raio + 1):
		for dz in range(-raio, raio + 1):
			var c := b + Vector2i(dx, dz)
			if _grade.is_in_boundsv(c) and not _grade.is_point_solid(c) and Vector2(dx, dz).length() < md: md = Vector2(dx, dz).length(); melhor = c
	return melhor

func _rota(de: Vector3, ate: Vector3) -> Array:
	var passo := _grade.cell_size.x
	var a := Vector2i(int((de.x - _grade_area.position.x) / passo), int((de.z - _grade_area.position.y) / passo))
	var b := Vector2i(int((ate.x - _grade_area.position.x) / passo), int((ate.z - _grade_area.position.y) / passo))
	for p0 in [a, b]:
		if not _grade.is_in_boundsv(p0): return []
	# ponto de chegada dentro de algo (porta, placa): usa a célula livre mais perto
	b = _livre_perto(b)
	a = _livre_perto(a, 2)   # saída: só se o herói estiver encostado em algo (até 2 células)
	var cam := _grade.get_id_path(a, b)
	if cam.is_empty(): return []
	var pts: Array = []
	for i in range(0, cam.size(), 4):
		var c2: Vector2i = cam[i]
		pts.append(Vector3(_grade_area.position.x + (c2.x + 0.5) * passo, 0, _grade_area.position.y + (c2.y + 0.5) * passo))
	var ult: Vector2i = cam[cam.size() - 1]
	pts.append(Vector3(_grade_area.position.x + (ult.x + 0.5) * passo, 0, _grade_area.position.y + (ult.y + 0.5) * passo))
	return pts

## Percurso dentro de cada construção: da porta até cada cômodo e de volta (móveis e moradores não podem fechar a
## passagem). De noite há moradores dentro das casas.
func _percurso_interiores(clima_i: String) -> void:
	var main := get_parent()
	var v2: Vilarejo = main.iniciar_vilarejo("guerreiro_6", clima_i); await _fisica(0.6)
	_sem_inimigos(v2)
	for m in v2.moradores.values(): (m as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var comodos := {"taverna": [Vector3(0, 0, 0), Vector3(-3, 0, -3), Vector3(3, 0, -3)], "igreja": [Vector3(0, 0, 0), Vector3(0, 0, -8.5), Vector3(-5.0, 0, -5.8)]}
	for id in Vilarejo.PORTAS:
		if not comodos.has(id): comodos[id] = [Vector3(-3.4, 0, 2.0), Vector3(3.2, 0, 2.5), Vector3(-1.6, 0, -2.5), Vector3(3.2, 0, -2.5)]   # sala, cozinha, quarto, banheiro
		v2.entrar(id); await _fisica(1.3)
		var it: Interior = v2.dentro
		var o := it.global_position
		_montar_grade(v2, Rect2(o.x - 9, o.z - 14, 18, 28), 0.25, o.y + 1.9, o.y - 1.0, o.y + (0.3 if id.begins_with("casa_") else INF))
		if OS.has_environment("GC_MAPA_GRADE"):
			# depuração: vista de cima (sem o teto) + grade de caminho em texto, para sobrepor depois
			var cam2 := Camera3D.new(); cam2.projection = Camera3D.PROJECTION_ORTHOGONAL; cam2.size = 14.0
			cam2.near = 0.05; cam2.far = 10.0; v2.add_child(cam2)
			cam2.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), o + Vector3(0, 2.05, 0))
			cam2.current = true; v2.hud.visible = false; await _fisica(0.3); await shot("grade_" + id)
			cam2.queue_free(); v2.heroi.camera.current = true; v2.hud.visible = true
			var txt := ""
			for gz in _grade.region.size.y:
				var ln := ""
				for gx in _grade.region.size.x: ln += "#" if _grade.is_point_solid(Vector2i(gx, gz)) else "."
				txt += ln + "\n"
			if shots_dir != "":
				var fa := FileAccess.open(shots_dir.path_join("grade_%s.txt" % id), FileAccess.WRITE); fa.store_string(txt); fa.close()
		var probs2: Array = []; var n2 := 0
		var pts: Array = []
		for c in comodos[id]: pts.append(it.to_global(c))
		pts.append(it.to_global(it.entrada))
		var de2 := v2.heroi.global_position
		for alvo in pts:
			var rota2 := _rota(de2, alvo)
			if rota2.is_empty(): probs2.append("%s: sem caminho livre até %s" % [id, str((alvo - o).snapped(Vector3.ONE * 0.1))]); continue
			n2 += rota2.size()
			probs2.append_array(await _percorrer(v2.heroi, rota2, id, 0.45))
			de2 = v2.heroi.global_position
		_relatar_percurso("dentro (%s): %s" % [clima_i, id], probs2, n2)
		v2.sair(); await _fisica(1.3)

func _relatar_percurso(nome: String, problemas: Array, pontos: int) -> void:
	for pr in problemas: print("    ", pr)
	check(problemas.is_empty(), "percurso %s: %d pontos, %d problemas" % [nome, pontos, problemas.size()])

func _percurso(fases: Array) -> void:
	var main := get_parent()
	Missoes.reiniciar()
	for fz in fases:
		match fz:
			"vilarejo":
				var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.6)
				_sem_inimigos(v)
				for m in v.moradores.values(): (m as Node).process_mode = Node.PROCESS_MODE_DISABLED   # moradores parados (quem anda mudaria o caminho)
				_montar_grade(v, Rect2(-26, -42, 52, 76))
				# destinos: a trilha da floresta (norte), as placas da cabana e do deserto e a porta de cada construção
				var alvos: Array = [["trilha da floresta", v.placa_trilha.global_position + Vector3(0, 0, 1.6)],
					["placa da cabana", v.placa_cabana.global_position + Vector3(0.5, 0, 1.3)], ["placa do deserto", v.placa_deserto.global_position + Vector3(0, 0, 1.5)]]
				for id in Vilarejo.PORTAS:
					var pt: Dictionary = Vilarejo.PORTAS[id]
					alvos.append([id, pt.porta + pt.frente * 1.3])
				var probs: Array = []; var n_pts := 0
				var de := v.heroi.global_position
				for al in alvos:
					var rota := _rota(de, al[1])
					if rota.is_empty(): probs.append("vilarejo: sem caminho livre até %s" % al[0]); continue
					n_pts += rota.size()
					var pr := await _percorrer(v.heroi, rota, "vilarejo → " + al[0], 0.8)
					probs.append_array(pr)
					de = v.heroi.global_position
				_relatar_percurso("vilarejo (rotas pelas ruas até a trilha, as placas e as %d portas)" % Vilarejo.PORTAS.size(), probs, n_pts)
			"interiores":
				for clima_i in ["dia", "noite"]: await _percurso_interiores(clima_i)
			"floresta":
				var f: Floresta = main.iniciar_floresta("guerreiro_6"); await _fisica(0.8)
				_sem_inimigos(f)
				var pts2: Array = []
				for q in Floresta.TRILHAS[0]: pts2.append(Vector3(q.x, 0, q.y))
				var pr2 := await _percorrer(f.heroi, pts2, "floresta")
				_relatar_percurso("floresta (vilarejo → ponte → Druida)", pr2, pts2.size())
				for k in [1, 2, 3]:   # desvios: ida e volta
					var ida: Array = []
					for q in Floresta.TRILHAS[k]: ida.append(Vector3(q.x, 0, q.y))
					if k == 3: ida[ida.size() - 1] = Vector3(22.0, 0, -41.6)   # fim do desvio sem saída: para diante do tronco caído (de propósito)
					f.heroi.spawn(ida[0] + Vector3(0, 0.8, 0), 0.0); await _fisica(0.3)
					var volta := ida.duplicate(); volta.reverse()
					var pr3 := await _percorrer(f.heroi, ida + volta.slice(1), "floresta desvio %d" % k)
					_relatar_percurso("floresta desvio %d (ida e volta)" % k, pr3, ida.size() * 2 - 1)
			"cabana":
				var c: Cabana = main.iniciar_cabana("guerreiro_6"); await _fisica(0.8)
				_sem_inimigos(c)
				var pts4: Array = [Vector3(-2.5, 0, 11), Vector3(-2.5, 0, 6), Vector3(-2.0, 0, 0.5), Vector3(-1.8, 0, -4.0), Vector3(0.6, 0, -4.0),
					Vector3(6.3, Cabana.PORAO_Y, -4.0), Vector3(4.0, Cabana.PORAO_Y, -6.5), Vector3(6.4, Cabana.PORAO_Y, -8.6)]
				var pr4 := await _percorrer(c.heroi, pts4, "cabana", 0.9)
				var y_fim: float = c.heroi.global_position.y
				if y_fim > Cabana.PORAO_Y + 0.6: pr4.append("cabana: terminou fora do porão (altura %.1f)" % y_fim)
				_relatar_percurso("cabana (quintal → sala → corredor → escada → porão)", pr4, pts4.size())
			"piramide":
				var p: Piramide = main.iniciar_piramide("guerreiro_6"); await _fisica(0.8)
				_sem_inimigos(p)
				var pts5: Array = [Vector3(0, 0, 28), Vector3(0, 0, 10), Vector3(0, 0, -10), Vector3(0, 0, -30), Vector3(0, 0, -45), Piramide.PORTAL + Vector3(0, 0, 2.2)]
				var pr5 := await _percorrer(p.heroi, pts5, "pirâmide (fora)")
				pr5.append_array(await _percorrer(p.heroi, [Piramide.PORTAL + Vector3(0, 0, 2.2)], "pirâmide (portal)", 0.5))
				_relatar_percurso("pirâmide por fora (acampamento → portal)", pr5, pts5.size())
				await _fisica(0.3)
				var perto_portal: bool = p._perto == p.portal_entrada
				if not perto_portal: p.heroi.spawn(Piramide.PORTAL + Vector3(0, 0.1, 2.2), 0.0); await _fisica(0.4)
				if p._perto == p.portal_entrada: await _apertar("interact"); await _fisica(0.8)
				check(perto_portal, "pirâmide: andando, chega a [E] Entrar na pirâmide")
				check(p.dentro, "pirâmide: entra pelo portal no fim do percurso")
				var I := Piramide.INT
				var pts6: Array = []
				for z in [-12.0, -24.0, -36.0, -48.0, -60.0, -72.0]: pts6.append(I + Vector3(0, 0, z))
				pts6.append(I + Vector3(3.2, 0, -75.0)); pts6.append(I + Vector3(3.2, 0, -79.0))   # contorna o sarcófago do meio
				for z in [-86.0, -96.0, -105.0, -114.0, -122.0]: pts6.append(I + Vector3(0, 0, z))
				p._feiticeiro_vencido(null); await _fisica(1.2)   # o selo verde só abre quando o Feiticeiro cai (de propósito)
				var pr6 := await _percorrer(p.heroi, pts6, "túmulo")
				_relatar_percurso("túmulo (entrada → múmias → galeria → feiticeiro → cão → trono)", pr6, pts6.size())
	main.voltar_menu()

## Foto de cima (ortográfica, norte para cima) para planejar percursos: vilarejo inteiro e o fim do desvio da floresta.
func _mapa() -> void:
	var main := get_parent()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.6)
	v.hud.set_meta("mostrar", false); v.heroi.visible = false
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 74.0; v.add_child(cam)
	cam.position = Vector3(0, 70, -4); cam.look_at(Vector3(0, 0, -4), Vector3(0, 0, -1)); cam.current = true
	await _fisica(0.5); await shot("mapa_vilarejo")
	cam.size = 16.0; cam.position = Vector3(-4, 70, 16); cam.look_at(Vector3(-4, 0, 16), Vector3(0, 0, -1))
	await _fisica(0.3); await shot("mapa_casa_rosa")
	var f: Floresta = main.iniciar_floresta("guerreiro_6"); await _fisica(0.8)
	f.heroi.visible = false
	var cam2 := Camera3D.new(); cam2.projection = Camera3D.PROJECTION_ORTHOGONAL; cam2.size = 24.0; f.add_child(cam2)
	cam2.position = Vector3(18, 60, -42); cam2.look_at(Vector3(18, 0, -42), Vector3(0, 0, -1)); cam2.current = true
	await _fisica(0.5); await shot("mapa_floresta_desvio")
	main.voltar_menu()

## 8.1: dificuldades. Normal fica exatamente como antes; Fácil e Difícil mudam dano recebido, vida dos inimigos,
## poções, gasto do óleo e o ritmo dos ataques.
func _dificuldade() -> void:
	var main := get_parent()
	var antes := Settings.difficulty
	for d in ["normal", "facil", "dificil"]:
		Settings.difficulty = d
		var tb: Dictionary = Settings.DIFICULDADE[d]
		var f: Floresta = main.iniciar_floresta("guerreiro_6"); await _fisica(0.6)
		var h := f.heroi
		var cr: Criatura = f.find_children("*", "Criatura", true, false)[0]
		var base: float = Criatura.TIPOS[cr.tipo].vida
		check(h.pocoes == int(tb.pocoes), "%s: começa com %d poções (%d)" % [d, int(tb.pocoes), h.pocoes])
		check(absf(cr.dados.vida - base * float(tb.vida)) < 0.01 and absf(cr.vida - cr.dados.vida) < 0.01, "%s: %s com %.0f de vida (base %.0f)" % [d, cr.nome, cr.dados.vida, base])
		h.vida = 100.0; h.invulneravel = 0.0; h.receber_dano(10.0); await _fisica(0.1)
		check(absf((100.0 - h.vida) - 10.0 * float(tb.dano)) < 0.01, "%s: golpe de 10 tira %.1f de vida" % [d, 100.0 - h.vida])
		h.oleo = 100.0; h.alternar_lanterna(); await _fisica(3.0); if h.lanterna_ligada: h.alternar_lanterna()
		var gasto := 100.0 - h.oleo
		check(absf(gasto - Heroi.OLEO_GASTO * float(tb.oleo) * 3.0) < 0.35, "%s: lanterna gasta %.2f de óleo em 3 s" % [d, gasto])
	check(Criatura.TIPOS["duende"].vida == 40.0, "a tabela original dos inimigos não muda")
	Settings.difficulty = antes
	main.voltar_menu()

## 8.1: teste rápido (~1-2 min). Abre cada fase, confere se o herói está no chão, sem cair, e mede chamadas de
## desenho e primitivas contra o limite do preset em uso (Baixo: 1.400 / 700 mil; Médio e Alto: 1.500 / 1 milhão).
func _rapido() -> void:
	var main := get_parent()
	var baixo := OS.get_environment("GC_QUALITY") in ["", "baixo"]
	var lim := Vector2i(1400, 700000) if baixo else Vector2i(1500, 1000000)
	var pior := {}
	var conferir := func(nome: String, h: Heroi) -> void:
		await _fisica(0.8)
		var m: Vector2i = await _medir(nome)
		check(h.is_on_floor() and h.vida > 0.0, "%s: herói no chão e vivo" % nome)
		check(m.x <= lim.x and m.y <= lim.y, "%s: %d chamadas e %d mil primitivas (limite %d / %d mil)" % [nome, m.x, m.y / 1000, lim.x, lim.y / 1000])
		pior[nome] = m
	Missoes.reiniciar()
	for clima in ["dia", "noite"]:
		var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", clima)
		await conferir.call("vilarejo (%s)" % clima, v.heroi)
		if clima == "dia":
			v.entrar("igreja"); await _fisica(1.2)
			await conferir.call("igreja por dentro", v.heroi)
			v.sair(); await _fisica(1.2)
			check(v.dentro == null and v.heroi.is_on_floor(), "sair da igreja de volta à rua")
	var f: Floresta = main.iniciar_floresta("guerreiro_6")
	await conferir.call("floresta", f.heroi)
	var c: Cabana = main.iniciar_cabana("guerreiro_6")
	await conferir.call("cabana", c.heroi)
	var p: Piramide = main.iniciar_piramide("guerreiro_6")
	await conferir.call("pirâmide (fora)", p.heroi)
	for cr in p.inimigos_fora: if (cr as Criatura).bando == "portal": (cr as Criatura).receber_dano(9999.0)
	p.heroi.spawn(Piramide.PORTAL + Vector3(0, 0.1, 2.2), 0.0); await _fisica(0.4)
	await _apertar("interact"); await _fisica(0.6)
	check(p.dentro, "entrar no túmulo")
	await conferir.call("túmulo", p.heroi)
	main.voltar_menu()

## 8.2: o que pesa em cada fase (triângulos por grupo de objetos, sombras, luzes). Só diagnóstico.
func _tri(gi: GeometryInstance3D) -> int:
	var mesh: Mesh = null; var n := 1
	if gi is MeshInstance3D: mesh = (gi as MeshInstance3D).mesh
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh:
		var mm := (gi as MultiMeshInstance3D).multimesh; mesh = mm.mesh
		n = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	if mesh == null: return 0
	var t := 0
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var idx = a[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t * n

func _perfil_fase(nome: String, raiz: Node, cam_pos: Vector3) -> void:
	var grupos := {}; var sombra := {}; var qtd := {}; var total := 0; var tsombra := 0; var nobj := 0
	for gi: GeometryInstance3D in raiz.find_children("*", "GeometryInstance3D", true, false):
		if not gi.is_visible_in_tree(): continue
		var t := _tri(gi); if t == 0: continue
		if gi.visibility_range_end > 0.0 and gi.global_position.distance_to(cam_pos) > gi.visibility_range_end: continue
		var caminho := str(raiz.get_path_to(gi)).split("/")
		var g := "/".join(caminho.slice(0, mini(2, caminho.size() - 1))) if caminho.size() > 1 else caminho[0]
		g += " [" + gi.get_class().replace("Instance3D", "") + "]"
		var mr: Resource = (gi as MeshInstance3D).mesh if gi is MeshInstance3D else (gi as MultiMeshInstance3D).multimesh.mesh
		var rn := mr.resource_path.get_file() if mr.resource_path != "" else mr.resource_name
		if rn == "": rn = mr.get_class() + (" " + str(mr.get_aabb().size.snapped(Vector3.ONE * 0.1)) if mr is ArrayMesh else "")
		g = rn + " [" + gi.get_class().replace("Instance3D", "") + "]"
		qtd[g] = qtd.get(g, 0) + 1
		grupos[g] = grupos.get(g, 0) + t; total += t; nobj += 1
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			sombra[g] = sombra.get(g, 0) + t; tsombra += t
	var ks := grupos.keys(); ks.sort_custom(func(a, b): return grupos[a] > grupos[b])
	print("  [perfil] %s: %d objetos, %d mil triângulos (%d mil fazem sombra)" % [nome, nobj, total / 1000, tsombra / 1000])
	for k in ks.slice(0, 25): print("    %7d  sombra %7d  x%-3d %s" % [grupos[k], sombra.get(k, 0), qtd[k], k])
	var luzes := raiz.find_children("*", "Light3D", true, false).filter(func(l): return l.is_visible_in_tree())
	print("    luzes visíveis: %d (com sombra: %d)" % [luzes.size(), luzes.filter(func(l): return l.shadow_enabled).size()])

func _perfil() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.8)
	await _medir("vilarejo dia"); _perfil_fase("vilarejo", v, v.heroi.global_position)
	await _perfil_deltas(v)
	var f: Floresta = main.iniciar_floresta("guerreiro_6"); await _fisica(0.8)
	await _medir("floresta"); _perfil_fase("floresta", f, f.heroi.global_position)
	var c: Cabana = main.iniciar_cabana("guerreiro_6"); await _fisica(0.8)
	await _medir("cabana"); _perfil_fase("cabana", c, c.heroi.global_position)
	check(true, "perfil impresso")
	main.voltar_menu()


## Desliga um grupo de cada vez e mede quanto ele custa (chamadas e primitivas).
func _perfil_deltas(fase: Node) -> void:
	var filhos := fase.get_children().filter(func(n): return n is Node3D)
	var grupos := {
		"moradores": filhos.filter(func(n): return n is Morador),
		"saqueadores/criaturas": filhos.filter(func(n): return n is Criatura or n.get_class() == "CharacterBody3D" and not n is Heroi and not n is Morador),
		"props (Poly Haven)": filhos.filter(func(n): return "assets/props" in n.scene_file_path),
		"peças (casas, cercas, árvores)": filhos.filter(func(n): return n.scene_file_path != "" and not "assets/props" in n.scene_file_path and not n is Morador),
		"mata/capim/morros/chão": filhos.filter(func(n): return n.name in ["MataDosMorros", "Capim", "Morros", "Chao"]),
		"resto": filhos.filter(func(n): return n.scene_file_path == "" and not n is Morador and not n is Heroi and not n.name in ["MataDosMorros", "Capim", "Morros", "Chao"] and not n is Light3D and not n is Camera3D),
	}
	var base: Vector2i = await _medir("tudo ligado")
	var vp := get_viewport(); var lt := vp.mesh_lod_threshold
	vp.mesh_lod_threshold = 0.0; await _medir("LOD desligado (limiar 0)")
	vp.mesh_lod_threshold = 200.0; await _medir("LOD exagerado (limiar 200)")
	vp.mesh_lod_threshold = lt
	for n in fase.get_children(): if n is Node3D and not n is Morador and not n is Heroi and not n is Light3D: n.visible = false
	vp.mesh_lod_threshold = 0.0; await _medir("só moradores, LOD 0")
	vp.mesh_lod_threshold = 200.0; await _medir("só moradores, LOD 200")
	vp.mesh_lod_threshold = lt
	for n in fase.get_children(): if n is Node3D: n.visible = true
	print("    renderizador: ", RenderingServer.get_video_adapter_name(), " / ", ProjectSettings.get_setting("rendering/renderer/rendering_method"), " / GL? ", RenderingServer.get_rendering_device() == null)
	for g in grupos:
		for n in grupos[g]: n.visible = false
		var m: Vector2i = await _medir("sem " + g)
		print("    [custo] %-32s %3d objetos: %4d chamadas, %4d mil primitivas" % [g, grupos[g].size(), base.x - m.x, (base.y - m.y) / 1000])
		for n in grupos[g]: n.visible = true
	var sol: DirectionalLight3D = fase.get("sol")
	if sol:
		sol.shadow_enabled = false
		var m: Vector2i = await _medir("sem sombra do sol")
		print("    [custo] sombra do sol: %d chamadas, %d mil primitivas" % [base.x - m.x, (base.y - m.y) / 1000])
		sol.shadow_enabled = true

## 8.2: versão leve dos moradores longe da câmera. Mesma moldura de perto (original) e de longe (leve, com zoom),
## para comparar a forma; confere que a troca acontece e que o modelo leve anima com o mesmo esqueleto.
func _lod() -> void:
	var main := get_parent()
	Missoes.reiniciar()
	var v: Vilarejo = main.iniciar_vilarejo("guerreiro_6", "dia"); await _fisica(0.6)
	v.hud.visible = false; v.heroi.visible = false
	for s2 in v.saqueadores: s2.visible = false
	var cam := Camera3D.new(); cam.far = 300; v.add_child(cam); cam.current = true
	var com_lod := 0
	for m: Morador in v.moradores.values():
		if m.modelo.find_children("*_lod", "MeshInstance3D", true, false).size() > 0: com_lod += 1
	# guarda e elfa ficam sem: a versão leve mudava a forma (tools/modelos/lod.py recusa)
	check(com_lod >= v.moradores.size() - 3, "moradores com versão leve: %d de %d" % [com_lod, v.moradores.size()])
	for id in v.moradores.keys():
		if not v.moradores.has(id): continue
		var m: Morador = v.moradores[id]
		m.process_mode = Node.PROCESS_MODE_DISABLED
		for o: Morador in v.moradores.values(): o.visible = o == m
		m.global_position = Vector3(0.5, 0, 4.0); m._yaw = 0.0; m.modelo.rotation.y = 0.0
		var alvo := m.global_position + Vector3(0, 0.95, 0)
		var dir := Vector3(0.3, 0.12, 1).normalized()
		for d in [[6.0, 24.0, "perto"], [20.0, 7.2, "longe"]]:
			cam.fov = d[1]; cam.global_position = alvo + dir * d[0]; cam.look_at(alvo)
			await _fisica(0.3)
			var lods := m.modelo.find_children("*_lod", "MeshInstance3D", true, false)
			await shot("lod_%s_%s" % [id, d[2]])
		for o: Morador in v.moradores.values(): o.visible = true
		m.process_mode = Node.PROCESS_MODE_INHERIT
	# medida com a câmera do herói
	cam.current = false; v.heroi.camera.current = true; v.heroi.visible = true; v.hud.visible = true
	await _fisica(0.5); await _medir("vilarejo dia, câmera do herói")
	main.voltar_menu()
