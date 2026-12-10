class_name Vilarejo
extends Node3D
## Fase 1 — Vilarejo (Bloco 2). Montado pela referência `referencias/fase1_vilarejo.webp`: rua de pedra e lama que
## sobe do sul (onde o herói chega) até a igreja com a torre do sino ao norte; casa grande de enxaimel com varanda e
## barraca de feira à esquerda, poço com telhadinho à direita, morros com o moinho ao fundo.
## Godot: +Z = sul (câmera da referência), -Z = norte (igreja). Peças em assets/cenario/vilarejo (Blender).

const PECAS := "res://assets/cenario/vilarejo/%s.glb"
const PROPS := "res://assets/props/%s/%s.gltf"

var heroi: Heroi
var hud: Control
var clima := "dia"
var sol: DirectionalLight3D
var ambiente: WorldEnvironment
var chao: MeshInstance3D
var _cenas := {}
var limites := Rect2(-30, -42, 60, 78)   # área andável (x, z)
var conversa: Conversa
var moradores := {}                      # id -> Morador
var quadro: StaticBody3D                 # quadro de avisos (missões)
var _perto: Node3D                       # com quem dá para interagir agora
const CAMPO_TREINO := Vector3(17, 0, 27)   # campo de treino (a sudeste, depois da taverna)
const CAMPO_RAIO := 6.0
var saqueadores: Array = []
var luta_treino := false

var chegada := "sul"                     # "sul" (estrada) ou "norte" (volta da floresta)
var placa_trilha: StaticBody3D           # trilha para a floresta (norte)
var placa_cabana: StaticBody3D           # caminho da cabana, pelo pântano (Bloco 4)
var placa_deserto: StaticBody3D          # estrada do deserto, até a pirâmide (Bloco 5)

func _init(nome_heroi := "guerreiro_6", clima_inicial := "dia", chegada_ := "sul") -> void:
	name = "Vilarejo"
	clima = clima_inicial; chegada = chegada_
	heroi = Heroi.new(); heroi.nome_heroi = nome_heroi; heroi.name = "Heroi"

func _ready() -> void:
	seed(42)   # mesma disposição de cercas e arbustos sempre
	_ambiente()
	_chao()
	_morros()
	_construcoes()
	_props()
	_arvores()
	_limites_invisiveis()
	var n_fumaca := 0
	for marca in find_children("fumaca*", "Node3D", true, false):
		if n_fumaca % 2 == 0: _fumaca(marca.global_position)   # metade das chaminés acesas
		n_fumaca += 1
	_capim()
	add_child(heroi)
	if chegada == "norte": heroi.spawn(Vector3(-2.0, 0.1, -34.0), PI)
	else: heroi.spawn(Vector3(0.5, 0.1, 22), 0.0)
	heroi.morreu.connect(func():
		if luta_treino: get_tree().create_timer(2.5, false).timeout.connect(_reiniciar_treino)
		Events.toast.emit("Você caiu... voltando em 3 segundos.", "aviso")
		get_tree().create_timer(3.0, false).timeout.connect(func(): if is_instance_valid(heroi): heroi.spawn(Vector3(0.5, 0.1, 22), 0.0)))
	var camada := CanvasLayer.new(); camada.name = "Interface"; add_child(camada)
	hud = load("res://scripts/interface/hud.gd").new(); hud.heroi = heroi; camada.add_child(hud)
	conversa = Conversa.new(); conversa.heroi = heroi; camada.add_child(conversa)
	_moradores()
	_quadro_avisos(Vector3(6.55, 0, 4.6), -90)
	_campo_treino()
	placa_trilha = _placa_trilha(Vector3(-0.6, 0, -37.5))
	placa_cabana = _placa_trilha(Vector3(-5.2, 0, -36.8), "Caminho da cabana", 200.0)
	placa_deserto = _placa_trilha(Vector3(3.6, 0, -37.2), "Estrada do deserto", 140.0)
	aplicar_clima(clima)
	if clima == "amanhecer" and Missoes.de("piramide") == "concluida" and not Missoes.final_visto: _final.call_deferred()

## Final do jogo (Prompt 5.4): o herói volta da pirâmide e o sol nasce sobre o vilarejo.
func _final() -> void:
	Missoes.final_visto = true
	conversa.falar("Fim", ["O sol nasce sobre o vilarejo pela primeira vez em muito tempo.",
		"Anúbis voltou a dormir no fundo da pirâmide, e o Feiticeiro sem Cabeça não existe mais. A maldição acabou.",
		"Os moradores saem das casas. Alguém toca o sino da igreja.",
		"Obrigado por jogar Ghosts and Creatures!"])

# ------------------------------------------------------------------ PEÇAS
func _cena(caminho: String) -> PackedScene:
	if not _cenas.has(caminho): _cenas[caminho] = load(caminho)
	return _cenas[caminho]

## Coloca uma peça. colisao: "malha" (exata, prédios), "caixa" (contorno), "tronco" (árvore) ou "" (nenhuma).
func colocar(nome: String, pos: Vector3, rot_graus := 0.0, colisao := "malha", escala := 1.0, prop := false) -> Node3D:
	var caminho := (PROPS % [nome, nome]) if prop else (PECAS % nome)
	var n: Node3D = _cena(caminho).instantiate()
	n.position = pos; n.rotation.y = deg_to_rad(rot_graus); n.scale = Vector3.ONE * escala
	add_child(n)
	if not prop: Materiais.aplicar(n)
	if colisao != "":
		var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.collision_mask = 0
		n.add_child(corpo)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var f := CollisionShape3D.new()
			if colisao == "malha":
				f.shape = m.mesh.create_trimesh_shape()
				f.transform = corpo.global_transform.affine_inverse() * m.global_transform
			elif colisao == "tronco":
				var c := CylinderShape3D.new(); c.radius = 0.4; c.height = 4.0; f.shape = c; f.position.y = 2.0
			else:
				var bb := m.get_aabb(); var bs := BoxShape3D.new(); bs.size = bb.size
				f.shape = bs; f.transform = corpo.global_transform.affine_inverse() * m.global_transform * Transform3D(Basis(), bb.get_center())
			corpo.add_child(f)
			if colisao == "tronco": break
	return n

func _construcoes() -> void:
	# lado esquerdo (frente virada para a rua = +X): casa grande com varanda, barraca da feira na frente
	colocar("casa_grande", Vector3(-8.2, 0, 12.0), 90)
	colocar("casa_media", Vector3(-7.5, 0, -2.5), 35)
	colocar("casa_pequena", Vector3(-9.5, 0, 26), 100)
	colocar("casa_media_b", Vector3(-13, 0, -12), 55)
	colocar("casa_pequena_b", Vector3(-18, 0, 3), 90)
	# lado direito (frente para -X): casa da taverna com a placa (beirando a câmera), casas ao fundo
	colocar("casa_media_b", Vector3(9.6, 0, 16.5), -90)
	colocar("casa_pequena_b", Vector3(11.5, 0, -3.5), -95)
	colocar("casa_media", Vector3(13.5, 0, -14.5), -60)
	colocar("casa_pequena", Vector3(18, 0, 6), -90)
	# fundo: igreja ao norte, virada para o sul (para a câmera)
	colocar("igreja", Vector3(2.0, 0, -21.5), 0)
	colocar("casa_pequena_b", Vector3(-8, 0, -31), 15)
	colocar("casa_grande", Vector3(-18, 0, -27), 35)
	colocar("casa_pequena", Vector3(14, 0, -30), -20)
	# praça
	colocar("poco", Vector3(3.8, 0, 10.5), 0)
	colocar("barraca", Vector3(-3.2, 0, 11.4), 125, "caixa")
	colocar("carroca", Vector3(-4.3, 0, 15.8), 200, "caixa")
	colocar("carroca", Vector3(-2.5, 0, -8.5), 80, "caixa")
	var placa := colocar("placa", Vector3(6.25, 4.7, 13.4), -90, "")
	placa.name = "PlacaTaverna"
	colocar("moinho", Vector3(34, altura_morro(34, -118) - 0.8, -118), -15, "")
	# cercas: frente da igreja, horta à direita e a da frente à direita (como na referência)
	for i in 4: colocar("cerca" if i % 2 == 0 else "cerca_b", Vector3(-7.4 + i * 2.6, 0, -11.6), randf_range(-3, 3), "caixa")
	for i in 4: colocar("cerca_b" if i % 2 == 0 else "cerca", Vector3(5.8 + i * 2.6, 0, -11.4), randf_range(-3, 3), "caixa")
	for i in 3: colocar("cerca", Vector3(7.4, 0, 8.0 - i * 2.6), 90 + randf_range(-4, 4), "caixa")
	for i in 3: colocar("cerca_b", Vector3(3.4 + i * 2.45, 0, 17.2 - i * 0.9), 20 + randf_range(-4, 4), "caixa")

func _props() -> void:
	# barris, caixotes, cestos e baldes como na referência (perto da barraca, do poço e das casas)
	var lista := [
		["wine_barrel_01", Vector3(-2.6, 0, 16.6), 0], ["wine_barrel_01", Vector3(-3.0, 0, 18.0), 40], ["wine_barrel_01", Vector3(-4.2, 0, 13.2), 10],
		["wooden_crate_01", Vector3(-3.0, 0, 8.4), 15], ["wooden_crate_02", Vector3(-2.5, 0, 13.4), -10], ["wooden_crate_01", Vector3(-3.6, 0.0, 13.9), 30],
		["wicker_basket_01", Vector3(-3.0, 0.9, 10.4), 0], ["wicker_basket_01", Vector3(-3.0, 0.9, 11.8), 40],
		["wooden_bucket_01", Vector3(2.4, 0, 12.0), 0], ["wine_barrel_01", Vector3(1.7, 0, 10.0), 0], ["wine_barrel_01", Vector3(2.2, 0, 9.0), 70],
		["wooden_bucket_01", Vector3(3.8, 1.0, 9.7), 0], ["wooden_crate_02", Vector3(6.0, 0, 9.5), 5], ["wine_barrel_01", Vector3(6.3, 0, 20.4), 0],
		["wooden_ladder", Vector3(-4.9, 0, 6.6), 90], ["tree_stump_01", Vector3(-15, 0, 24), 0], ["wooden_stool_01", Vector3(-2.9, 0, 7.3), 0],
		["round_wooden_table_01", Vector3(5.6, 0, 22.5), 0], ["wooden_stool_01", Vector3(4.8, 0, 21.8), 50],
		["wooden_lantern_01", Vector3(-3.0, 0.9, 9.7), 0], ["stone_fire_pit", Vector3(16, 0, -6), 0],
	]
	for item in lista:
		colocar(item[0], item[1], item[2], "caixa" if item[1].y < 0.1 else "", 1.0, true)
	for pos in [Vector3(-13, 0, 18), Vector3(8, 0, -10), Vector3(-1.5, 0, -13.5), Vector3(-6.5, 0, -13.0), Vector3(16, 0, 9), Vector3(5.6, 0, 12.4), Vector3(0.5, 0, -14.0)]:
		colocar("shrub_03", pos, randf() * 360, "", randf_range(1.0, 1.6), true)

func _arvores() -> void:
	# árvores grandes perto das casas (a da esquerda emoldura a cena, como na referência)
	for d in [["arvore_c", Vector3(-12.5, 0, 17.5)], ["arvore", Vector3(-6, 0, -26)], ["arvore_b", Vector3(10, 0, -24)],
			["arvore", Vector3(-15, 0, -6)], ["arvore_b", Vector3(19, 0, -4)], ["arvore_c", Vector3(22, 0, 18)], ["arvore", Vector3(-22, 0, 26)],
			["arvore_b", Vector3(18, 0, -22)], ["arvore_c", Vector3(-12, 0, -36)], ["arvore_b", Vector3(-24, 0, -18)], ["arvore", Vector3(5, 0, -32)]]:
		colocar(d[0], d[1], randf() * 360, "tronco", randf_range(0.9, 1.25))
	# mata nos morros: MultiMesh (poucas chamadas de desenho para muitas árvores)
	var malha: Mesh = null
	var n0: Node3D = _cena(PECAS % "arvore_b").instantiate()
	Materiais.aplicar(n0)
	malha = (n0.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	n0.free()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha
	var pos: Array = []
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	while pos.size() < 380:
		var a := rng.randf_range(-PI, PI); var r := rng.randf_range(44, 120)
		var p := Vector3(sin(a) * r, 0, cos(a) * r - 20)
		if p.z > 30 and abs(p.x) < 40: continue   # deixa livre a estrada do sul
		if Vector2(p.x - CAMPO_TREINO.x, p.z - CAMPO_TREINO.z).length() < CAMPO_RAIO + 3.0: continue   # campo de treino livre
		p.y = altura_morro(p.x, p.z) - 0.3
		pos.append(p)
	mm.instance_count = pos.size()
	for i in pos.size():
		var s := rng.randf_range(1.2, 2.2)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), pos[i]))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.name = "MataDosMorros"; add_child(mmi)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ CHÃO E MORROS
func _chao() -> void:
	chao = MeshInstance3D.new(); chao.name = "Chao"
	var pm := PlaneMesh.new(); pm.size = Vector2(110, 120); chao.mesh = pm; chao.position = Vector3(0, 0, -4)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/chao_vilarejo.gdshader")
	var t := func(id, k): return load("res://assets/texturas/%s/%s_%s.jpg" % [id, id, k])
	sm.set_shader_parameter("pedra_cor", t.call("cobblestone_floor_08", "diff")); sm.set_shader_parameter("pedra_nor", t.call("cobblestone_floor_08", "nor"))
	sm.set_shader_parameter("pedra_arm", t.call("cobblestone_floor_08", "arm"))
	sm.set_shader_parameter("lama_cor", t.call("brown_mud", "diff")); sm.set_shader_parameter("lama_nor", t.call("brown_mud", "nor"))
	sm.set_shader_parameter("grama_cor", t.call("leafy_grass", "diff")); sm.set_shader_parameter("grama_nor", t.call("leafy_grass", "nor"))
	var ruido := NoiseTexture2D.new(); ruido.width = 256; ruido.height = 256; ruido.seamless = true
	var fn := FastNoiseLite.new(); fn.frequency = 0.012; fn.fractal_octaves = 3; ruido.noise = fn
	sm.set_shader_parameter("ruido", ruido)
	sm.set_shader_parameter("centro", Vector2(0, 0)); sm.set_shader_parameter("meio_tamanho", Vector2(15, 26))
	chao.material_override = sm
	add_child(chao)
	var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO
	var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(110, 1, 120); f.shape = b; f.position = Vector3(0, -0.5, -4)
	corpo.add_child(f); add_child(corpo)

## Altura dos morros em volta (0 dentro do vilarejo). O morro do moinho fica ao nordeste.
func altura_morro(x: float, z: float) -> float:
	var d := Vector2(x, (z + 6.0) * 0.85).length()
	var base := smoothstep(44.0, 100.0, d) * 26.0
	var moinho := 14.0 * exp(-(Vector2(x - 34, z + 118).length_squared()) / 1100.0)
	var ondas := (sin(x * 0.045) * cos(z * 0.038) + sin(x * 0.11 + 1.3) * 0.4) * 5.0 * smoothstep(42.0, 80.0, d)
	return base + moinho + ondas

func _morros() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72; var tam := 320.0
	for i in n:
		for j in n:
			var q := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for v in q:
				var x: float = -tam / 2 + tam * v.x / n; var z: float = -tam / 2 + tam * v.y / n - 20.0
				st.set_uv(Vector2(x, z) * 0.12)
				st.add_vertex(Vector3(x, altura_morro(x, z) - 0.05, z))
	st.generate_normals()
	var malha := st.commit()
	var m := MeshInstance3D.new(); m.name = "Morros"; m.mesh = malha
	var mat := ORMMaterial3D.new()
	mat.albedo_texture = load("res://assets/texturas/leafy_grass/leafy_grass_diff.jpg")
	mat.normal_enabled = true; mat.normal_texture = load("res://assets/texturas/leafy_grass/leafy_grass_nor.jpg")
	mat.albedo_color = Color(0.55, 0.72, 0.38)
	mat.roughness = 1.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

## Tufos de capim no pé das paredes, cercas e nas bordas da rua (um MultiMesh = uma chamada de desenho).
func _capim() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:   # três planos cruzados
		var a := k * PI / 3.0; var d := Vector3(cos(a), 0, sin(a)) * 0.45
		var v := [-d, d, d + Vector3(0, 0.7, 0), -d + Vector3(0, 0.7, 0)]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP); st.set_uv(uv[i]); st.add_vertex(v[i])
	var malha := st.commit()
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/texturas/capim/capim.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.62, 0.62, 0.46); malha.surface_set_material(0, m)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	var pts: Array = []
	# perto das construções e cercas (procura por pontos com algo sólido por perto) e nas bordas
	var espaco := get_world_3d().direct_space_state
	var tentativas := 0
	while pts.size() < 900 and tentativas < 9000:
		tentativas += 1
		var p := Vector3(rng.randf_range(-24, 24), 0, rng.randf_range(-36, 32))
		var perto := false
		var q := PhysicsShapeQueryParameters3D.new(); var esf := SphereShape3D.new(); esf.radius = 1.2
		q.shape = esf; q.transform = Transform3D(Basis(), p + Vector3(0, 0.6, 0)); q.collision_mask = Camadas.MUNDO
		perto = not espaco.intersect_shape(q, 1).is_empty()
		var borda: bool = absf(p.x) > 14.0 or p.z < -30.0
		if not (perto or (borda and rng.randf() < 0.35)): continue
		if absf(p.x) < 2.5 and p.z > -10.0: continue   # meio da rua livre
		pts.append(p)
	mm.instance_count = pts.size()
	for i in pts.size():
		var s := rng.randf_range(0.35, 0.8)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.3), s)), pts[i]))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.name = "Capim"; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

## Fumaça leve saindo de uma chaminé (partículas baratas, sem sombra).
func _fumaca(pos: Vector3) -> void:
	var p := GPUParticles3D.new(); p.position = pos; p.amount = int(14 * Settings.particle_scale()) + 4; p.lifetime = 6.0
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 14, 8))
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0.3, 1, 0.1); pm.spread = 12.0
	pm.initial_velocity_min = 0.6; pm.initial_velocity_max = 1.0; pm.gravity = Vector3(0.25, 0.12, 0)
	pm.scale_min = 0.8; pm.scale_max = 1.4
	var curva := CurveTexture.new(); var c := Curve.new(); c.add_point(Vector2(0, 0.4)); c.add_point(Vector2(1, 2.6)); curva.curve = c
	pm.scale_curve = curva
	var g := Gradient.new(); g.set_color(0, Color(0.8, 0.78, 0.76, 0.7)); g.set_color(1, Color(0.9, 0.9, 0.9, 0.0))
	var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(1.2, 1.2)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	tx.gradient = Gradient.new(); tx.gradient.set_color(0, Color(1, 1, 1, 1)); tx.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = tx; q.material = m; _fumacas.append(m)
	p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.preprocess = 6.0
	add_child(p)

func _limites_invisiveis() -> void:
	var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.name = "Limites"; add_child(corpo)
	var r := limites
	for par in [[Vector3(r.position.x - 0.5, 3, r.get_center().y), Vector3(1, 6, r.size.y)], [Vector3(r.end.x + 0.5, 3, r.get_center().y), Vector3(1, 6, r.size.y)],
			[Vector3(r.get_center().x, 3, r.position.y - 0.5), Vector3(r.size.x, 6, 1)], [Vector3(r.get_center().x, 3, r.end.y + 0.5), Vector3(r.size.x, 6, 1)]]:
		var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = par[1]; f.shape = b; f.position = par[0]; corpo.add_child(f)

# ------------------------------------------------------------------ CLIMA (2.4 acrescenta entardecer, noite e maldição)
func _ambiente() -> void:
	ambiente = WorldEnvironment.new(); ambiente.environment = Environment.new(); add_child(ambiente)
	sol = DirectionalLight3D.new(); sol.name = "Sol"; sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 60.0; sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sol)

## Climas por visita (Prompt 2.4): dia (1ª visita, como a referência) → entardecer (volta da floresta, primeira
## neblina) → noite (volta da cabana) → maldição (neblina verde) → amanhecer (final: o sol volta).
## Luz baixa e neblina escondem a distância (barato no Iris Xe); à noite poucas luzes, sem sombra, e janelas acesas.
const CLIMAS := {
	"dia": {"ceu": "kloofendal_48d_partly_cloudy_puresky", "ceu_luz": 1.0, "amb": 0.45, "exp": 0.92,
		"sol_rot": Vector3(-34, 38, 0), "sol_cor": Color(1.0, 0.84, 0.62), "sol": 2.1,
		"nevoa_cor": Color(0.72, 0.74, 0.78), "nevoa": 0.0015, "nevoa_alt": 0.0, "nevoa_ceu": 0.0,
		"sat": 1.12, "contraste": 1.1, "janela": 0.0, "luzes": 0.0, "fumaca": Color(1, 1, 1)},
	"entardecer": {"ceu": "qwantani_dusk_2_puresky", "ceu_luz": 0.75, "amb": 0.22, "exp": 0.98,
		"sol_rot": Vector3(-11, 28, 0), "sol_cor": Color(1.0, 0.63, 0.38), "sol": 2.2,
		"nevoa_cor": Color(0.68, 0.48, 0.32), "nevoa": 0.0035, "nevoa_alt": 0.05, "nevoa_ceu": 0.08,
		"sat": 1.03, "contraste": 1.14, "janela": 0.8, "luzes": 0.5, "fumaca": Color(0.85, 0.66, 0.52)},
	"noite": {"ceu": "qwantani_night_puresky", "ceu_luz": 0.32, "amb": 0.0, "amb_cor": Color(0.1, 0.13, 0.22), "exp": 1.15,
		"sol_rot": Vector3(-38, -140, 0), "sol_cor": Color(0.55, 0.66, 1.0), "sol": 0.32,
		"nevoa_cor": Color(0.05, 0.07, 0.12), "nevoa": 0.012, "nevoa_alt": 0.03, "nevoa_ceu": 0.15,
		"sat": 0.85, "contraste": 1.15, "janela": 2.6, "luzes": 1.0, "fumaca": Color(0.2, 0.21, 0.25)},
	"maldicao": {"ceu": "qwantani_night_puresky", "ceu_luz": 0.22, "amb": 0.0, "amb_cor": Color(0.07, 0.14, 0.09), "exp": 1.15,
		"sol_rot": Vector3(-30, -150, 0), "sol_cor": Color(0.55, 0.95, 0.62), "sol": 0.28,
		"nevoa_cor": Color(0.13, 0.26, 0.15), "nevoa": 0.022, "nevoa_alt": 0.25, "nevoa_ceu": 0.75,
		"sat": 0.7, "contraste": 1.22, "janela": 1.3, "luzes": 0.7, "fumaca": Color(0.18, 0.3, 0.2)},
	"amanhecer": {"ceu": "kloofendal_48d_partly_cloudy_puresky", "ceu_luz": 0.85, "amb": 0.38, "exp": 0.96,
		"sol_rot": Vector3(-13, 18, 0), "sol_cor": Color(1.0, 0.74, 0.55), "sol": 2.2,
		"nevoa_cor": Color(0.95, 0.82, 0.7), "nevoa": 0.004, "nevoa_alt": 0.09, "nevoa_ceu": 0.1,
		"sat": 1.1, "contraste": 1.06, "janela": 0.0, "luzes": 0.0, "fumaca": Color(1, 0.95, 0.9)},
}
## Quem fica na rua à noite (os outros estão em casa) e quem some (Ana desaparece na volta da floresta).
const NOITE_NA_RUA := ["cavaleiro_8", "cavaleiro", "GUERREIRO_2", "cavaleiro_r", "guarda", "npc_monge", "npc_13", "viking",
	"guerreiro_bonito", "guerreiro_5", "sparta", "npc_2", "npc_10"]
## Luzes da noite: [posição, cor, alcance] — placa da taverna, lampião da barraca, porta da igreja, forja do ferreiro.
const LUZES_NOITE := [[Vector3(6.4, 2.7, 14.6), Color(1.0, 0.62, 0.3), 8.0], [Vector3(-3.0, 1.35, 9.7), Color(1.0, 0.7, 0.35), 6.0],
	[Vector3(2.0, 3.0, -13.4), Color(1.0, 0.66, 0.36), 6.5], [Vector3(16.0, 0.9, -6.0), Color(1.0, 0.45, 0.18), 7.0]]
var _luzes: Array = []
var _fumacas: Array = []

func aplicar_clima(nome: String) -> void:
	if not CLIMAS.has(nome): nome = "dia"
	clima = nome
	var c: Dictionary = CLIMAS[nome]
	var e := ambiente.environment
	var ceu := Sky.new(); var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/ceus/%s.hdr" % c.ceu); pm.energy_multiplier = c.ceu_luz; ceu.sky_material = pm
	e.background_mode = Environment.BG_SKY; e.sky = ceu
	if c.has("amb_cor"):
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = c.amb_cor; e.ambient_light_energy = 1.0
	else:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = c.amb
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = c.exp; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = c.nevoa_cor; e.fog_density = c.nevoa
	e.fog_aerial_perspective = 0.6 if nome == "dia" else 0.2; e.fog_sky_affect = c.nevoa_ceu
	e.fog_height = 1.2; e.fog_height_density = c.nevoa_alt   # neblina baixa, junto ao chão
	e.adjustment_enabled = true; e.adjustment_saturation = c.sat; e.adjustment_contrast = c.contraste
	sol.rotation_degrees = c.sol_rot; sol.light_color = c.sol_cor; sol.light_energy = c.sol
	# janelas acesas
	var vidro := Materiais.pegar("Vidro") as StandardMaterial3D
	vidro.emission_enabled = c.janela > 0.0; vidro.emission = Color(1.0, 0.62, 0.28); vidro.emission_energy_multiplier = c.janela
	# luzes da noite (sem sombra)
	if _luzes.is_empty():
		for l in LUZES_NOITE:
			var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.omni_range = l[2]
			o.shadow_enabled = false; o.omni_attenuation = 1.4; add_child(o); _luzes.append(o)
	for o in _luzes: o.visible = c.luzes > 0.0; o.light_energy = 2.2 * c.luzes; o.set_meta("base", 2.2 * c.luzes)
	for m in _fumacas: (m as StandardMaterial3D).albedo_color = c.fumaca
	# moradores: à noite só alguns na rua; Ana some depois da 1ª volta
	for id in moradores:
		var mo: Morador = moradores[id]
		var fora := true
		if nome in ["noite", "maldicao"]: fora = id in NOITE_NA_RUA
		if id == "npc_3": fora = nome in ["dia", "amanhecer"] or Missoes.de("cabana") == "concluida"   # salva na cabana
		mo.visible = fora; mo.process_mode = Node.PROCESS_MODE_INHERIT if fora else Node.PROCESS_MODE_DISABLED
		if fora: mo.add_to_group("interagiveis")
		elif mo.is_in_group("interagiveis"): mo.remove_from_group("interagiveis")

# ------------------------------------------------------------------ MORADORES, CONVERSAS E MISSÕES (Prompt 2.2)
func _moradores() -> void:
	if Missoes.estado.is_empty(): Missoes.reiniciar()
	for d in MoradoresData.LISTA:
		var m := Morador.new(d); m.heroi = heroi; add_child(m); moradores[d.id] = m
	for d in MoradoresData.LISTA:
		if d.has("junto"):
			var m: Morador = moradores[d.id]; m.par = moradores[d.junto]
			m.global_position = m.par.global_position + Vector3(-0.85, 0, 0)

## Quadro de avisos: dois postes, tábuas e papéis pregados. Interagir abre a lista de missões.
func _quadro_avisos(pos: Vector3, rot: float) -> void:
	quadro = StaticBody3D.new(); quadro.name = "QuadroAvisos"; quadro.collision_layer = Camadas.MUNDO
	quadro.set_meta("titulo", "Ler o quadro de avisos"); quadro.add_to_group("interagiveis")
	add_child(quadro); quadro.position = pos; quadro.rotation_degrees.y = rot
	var st := SurfaceTool.new()
	var pecas := [[Vector3(-0.85, 1.05, 0), Vector3(0.12, 2.1, 0.12), "Madeira"], [Vector3(0.85, 1.05, 0), Vector3(0.12, 2.1, 0.12), "Madeira"],
		[Vector3(0, 1.45, 0.02), Vector3(1.6, 1.0, 0.05), "Tabua"], [Vector3(0, 2.08, 0.05), Vector3(2.0, 0.08, 0.32), "Madeira"],
		[Vector3(0, 0.92, 0.04), Vector3(1.7, 0.07, 0.08), "Madeira"]]
	var papel := StandardMaterial3D.new(); papel.albedo_color = Color(0.86, 0.8, 0.64); papel.roughness = 0.95
	var mi := MeshInstance3D.new(); quadro.add_child(mi)
	var malha := ArrayMesh.new()
	for mat in ["Madeira", "Tabua"]:
		var b := BoxMesh.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pc in pecas:
			if pc[2] != mat: continue
			b.size = pc[1]; st.append_from(b, 0, Transform3D(Basis(), pc[0]))
		st.set_material(Materiais.pegar(mat)); st.commit(malha)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[Vector3(-0.45, 1.62, 0.06), 4.0], [Vector3(0.1, 1.55, 0.06), -3.0], [Vector3(0.52, 1.66, 0.06), 6.0], [Vector3(-0.2, 1.2, 0.06), -5.0], [Vector3(0.45, 1.2, 0.06), 2.0]]:
		var q := BoxMesh.new(); q.size = Vector3(0.36, 0.44, 0.01)
		st.append_from(q, 0, Transform3D(Basis(Vector3.BACK, deg_to_rad(f[1])), f[0]))
	st.set_material(papel); st.commit(malha)
	mi.mesh = malha
	var forma := CollisionShape3D.new(); var cx := BoxShape3D.new(); cx.size = Vector3(2.0, 2.1, 0.35)
	forma.shape = cx; forma.position.y = 1.05; quadro.add_child(forma)

## Campo de treino (Prompt 2.3): cerca em roda com entrada a oeste, caixotes, e os dois saqueadores presos.
## Com a missão "treino" ativa, entrar na roda solta os dois: vencer (eles se rendem) conclui a missão.
func _campo_treino() -> void:
	var n := 14
	for i in n:
		var a := i * TAU / n
		if absf(wrapf(rad_to_deg(a) - 180.0, -180.0, 180.0)) < 20.0: continue   # entrada (oeste)
		var pos := CAMPO_TREINO + Vector3(cos(a), 0, sin(a)) * CAMPO_RAIO
		colocar("cerca" if i % 2 == 0 else "cerca_b", pos, -(rad_to_deg(a) + 90.0), "caixa")
	for item in [["wooden_crate_01", Vector3(4.2, 0, -2.6), 20], ["wooden_crate_02", Vector3(4.6, 0, -1.6), -15],
			["wine_barrel_01", Vector3(3.8, 0, 3.0), 0], ["wooden_stool_01", Vector3(-3.6, 0, 3.8), 30]]:
		colocar(item[0], CAMPO_TREINO + item[1], item[2], "caixa", 1.0, true)
	for d in [["bandido", "Saqueador Brutus", Vector3(1.8, 0, -1.2)], ["bandida", "Saqueadora Vespa", Vector3(2.2, 0, 1.4)]]:
		var s := Saqueador.new(d[0], d[1]); s.heroi = heroi
		s.casa = CAMPO_TREINO + d[2]; s.casa_yaw = deg_to_rad(-90)   # olhando para a entrada
		add_child(s); saqueadores.append(s)
		s.rendeu.connect(_saqueador_rendeu)

## Placa da trilha para a floresta (ao norte, depois da igreja).
func _placa_trilha(pos: Vector3, titulo := "Trilha da floresta", rot := 160.0) -> StaticBody3D:
	var c := StaticBody3D.new(); c.name = "PlacaTrilha"; c.collision_layer = Camadas.MUNDO
	c.set_meta("titulo", titulo); c.add_to_group("interagiveis")
	add_child(c); c.position = pos; c.rotation_degrees.y = rot
	var st := SurfaceTool.new(); var malha := ArrayMesh.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pc in [[Vector3(0, 1.0, 0), Vector3(0.14, 2.0, 0.14)], [Vector3(0.4, 1.65, 0.08), Vector3(1.2, 0.32, 0.05)]]:
		var b := BoxMesh.new(); b.size = pc[1]; st.append_from(b, 0, Transform3D(Basis(Vector3.BACK, deg_to_rad(8)), pc[0]))
	st.set_material(Materiais.pegar("Madeira")); st.commit(malha)
	var mi := MeshInstance3D.new(); mi.mesh = malha; c.add_child(mi)
	var f := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.3, 2.0, 0.3); f.shape = bx; f.position.y = 1.0; c.add_child(f)
	return c

func _checar_treino() -> void:
	if luta_treino or Missoes.de("treino") != "ativa" or heroi.morto: return
	var d := heroi.global_position - CAMPO_TREINO; d.y = 0
	if d.length() < CAMPO_RAIO - 1.0:
		luta_treino = true
		for s in saqueadores: s.lutar()
		Events.toast.emit("Os saqueadores foram soltos! Vença sem matar.", "aviso")

func _saqueador_rendeu() -> void:
	for s in saqueadores:
		if s.estado != "rendido": return
	luta_treino = false
	Missoes.concluir("treino")

func _reiniciar_treino() -> void:
	if Missoes.de("treino") != "ativa": return
	luta_treino = false
	for s in saqueadores: s.reiniciar()

func _titulo(no: Node3D) -> String:
	return (no as Morador).titulo_interacao() if no is Morador else String(no.get_meta("titulo", ""))

func _physics_process(_dt: float) -> void:
	if conversa == null or heroi == null: return
	hud.visible = not (conversa.caixa.visible or conversa.quadro.visible) and hud.get_meta("mostrar", true)
	_checar_treino()
	if conversa.ocupada() or heroi.morto: _perto = null; conversa.mostrar_dica(""); return
	var melhor: Node3D = null; var md := 2.4
	for n in get_tree().get_nodes_in_group("interagiveis"):
		var d := (n as Node3D).global_position.distance_to(heroi.global_position)
		if d < md: md = d; melhor = n
	_perto = melhor
	conversa.mostrar_dica(_titulo(melhor) if melhor else "")
	if melhor and Input.is_action_just_pressed("interact"): interagir(melhor)

func interagir(no: Node3D) -> void:
	if no == quadro: conversa.abrir_quadro(); return
	if no == placa_trilha:
		if Missoes.de("floresta") in ["ativa", "concluida"]:
			var main := get_parent()
			if main and main.has_method("iniciar_floresta"): main.iniciar_floresta.call_deferred(heroi.nome_heroi)
		else:
			conversa.falar("Placa", ["\"Floresta — não entre depois do anoitecer.\"", "Melhor falar com o Irmão Bento antes de seguir por aqui."])
		return
	if no == placa_cabana:
		if Missoes.de("cabana") in ["ativa", "concluida"]:
			var main := get_parent()
			if main and main.has_method("iniciar_cabana"): main.iniciar_cabana.call_deferred(heroi.nome_heroi)
		else:
			conversa.falar("Placa", ["\"Cabana — pelo pântano.\" Alguém riscou embaixo: NÃO VÁ.", "Sem um motivo, melhor não seguir por aqui."])
		return
	if no == placa_deserto:
		if Missoes.de("piramide") in ["ativa", "concluida"]:
			var main := get_parent()
			if main and main.has_method("iniciar_piramide"): main.iniciar_piramide.call_deferred(heroi.nome_heroi)
		else:
			conversa.falar("Placa", ["\"Deserto — três dias de caminhada.\" Embaixo, um desenho de uma pirâmide.", "Sir Aurélio, o líder da expedição, sabe o caminho. Fale com ele antes."])
		return
	var m := no as Morador
	if m == null: return
	var missao: String = m.dados.get("missao", "")
	var est := Missoes.de(missao) if missao != "" else ""
	if est == "disponivel": conversa.falar(m.nome, m.falas(clima), func(): Missoes.aceitar(missao))
	elif est == "ativa": conversa.falar(m.nome, m.dados.get("fala_missao", m.falas(clima)))
	else: conversa.falar(m.nome, m.falas(clima))

func _process(_dt: float) -> void:
	# placa da taverna balançando de leve
	var placa := get_node_or_null("PlacaTaverna")
	if placa: placa.rotation.z = sin(Time.get_ticks_msec() * 0.0012) * 0.03
	var tm := Time.get_ticks_msec() * 0.001
	for i in _luzes.size():   # chama tremendo de leve
		var o: OmniLight3D = _luzes[i]
		if o.visible: o.light_energy = float(o.get_meta("base", 0.0)) * (0.9 + 0.1 * sin(tm * (7.0 + i * 1.7)) * sin(tm * (3.1 + i)))
