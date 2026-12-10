class_name Piramide
extends Node3D
## Fase 4 — Pirâmide (Bloco 5). Parte de fora (Prompt 5.1): deserto à noite, acampamento do exército do Feiticeiro
## (tendas, fogueiras, jaula arrombada, estandartes vermelhos) no caminho do sul até a entrada da pirâmide, ao norte;
## o Titã de lava ronda o meio do caminho (não dá para vencer: é preciso passar por ele). A entrada leva ao túmulo
## (parte de dentro, Prompts 5.2–5.4). Godot: +Z = sul (chegada), -Z = norte (pirâmide).

const PECAS := "res://assets/cenario/piramide/%s.glb"
const SPAWN := Vector3(0, 0.1, 40)
const PIR_CENTRO := Vector3(0, 0, -92)
const PIR_MEIA := 32.0          # meia largura da base
const PIR_ALTURA := 42.0
const PORTAL := Vector3(0, 0, -60.5)
## Inimigos de fora: [tipo, posição, bando]
const CRIATURAS_FORA := [
	["guarda", Vector3(-5, 0, 15), "acamp1"], ["guarda", Vector3(4, 0, 13), "acamp1"], ["lutador", Vector3(-8, 0, 19), "acamp1"],
	["carcereiro", Vector3(10, 0, 5.5), "jaula"], ["lutador", Vector3(13, 0, 1), "jaula"],
	["general", Vector3(-10, 0, -9), "general"], ["guarda", Vector3(-6, 0, -6), "general"], ["carrasco", Vector3(-4.5, 0, -13), "general"],
	["touro", Vector3(9, 0, -17), ""],
	["tita", Vector3(-17, 0, -33), ""],
	["guarda", Vector3(-4, 0, -49), "portal"], ["guarda", Vector3(4, 0, -49), "portal"],
]

var heroi: Heroi
var hud: Control
var conversa: Conversa
var lua: DirectionalLight3D
var ambiente: WorldEnvironment
var placa_volta: StaticBody3D
var portal_entrada: StaticBody3D
var criaturas: Array = []
var volta := SPAWN
var barra_chefe: VBoxContainer
var _barra_nome: Label
var _barra_vida: ProgressBar
var _fogos: Array = []           # luzes das fogueiras e braseiros (tremulam)
var _cenas := {}
var _perto: Node3D
var _t := 0.0
var dentro := false              # herói dentro do túmulo (Prompt 5.2)

func _init(nome_heroi := "guerreiro_6") -> void:
	name = "Piramide"
	heroi = Heroi.new(); heroi.nome_heroi = nome_heroi; heroi.name = "Heroi"

func _ready() -> void:
	seed(21)
	_ambiente()
	_deserto()
	_piramide()
	_acampamento()
	add_child(heroi)
	heroi.spawn(SPAWN, 0.0)
	heroi.morreu.connect(_heroi_caiu)
	var camada := CanvasLayer.new(); camada.name = "Interface"; add_child(camada)
	hud = load("res://scripts/interface/hud.gd").new(); hud.heroi = heroi; camada.add_child(hud)
	conversa = Conversa.new(); conversa.heroi = heroi; camada.add_child(conversa)
	_barra_do_chefe(camada)
	_criaturas(CRIATURAS_FORA)
	placa_volta = _placa(Vector3(2.2, 0, 42.5), 200.0, "Voltar ao vilarejo")
	Events.toast.emit("O deserto da pirâmide. O exército do Feiticeiro acampou na frente da entrada.", "aviso")

# ------------------------------------------------------------------ PEÇAS
func _cena(caminho: String) -> PackedScene:
	if not _cenas.has(caminho): _cenas[caminho] = load(caminho)
	return _cenas[caminho]

func colocar(nome: String, pos: Vector3, rot_graus := 0.0, colisao := "", escala := 1.0, caminho := PECAS) -> Node3D:
	var n: Node3D = _cena(caminho % nome).instantiate()
	n.position = pos; n.rotation.y = deg_to_rad(rot_graus); n.scale = Vector3.ONE * escala
	add_child(n)
	Materiais.aplicar(n)
	if colisao == "caixa":
		var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.collision_mask = 0
		n.add_child(corpo)
		var caixa := AABB(); var primeiro := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = AnimShader._rel(mi, n) * (mi as MeshInstance3D).get_aabb()
			caixa = a if primeiro else caixa.merge(a); primeiro = false
		var bs := BoxShape3D.new(); bs.size = caixa.size
		var f := CollisionShape3D.new(); f.shape = bs; f.position = caixa.get_center(); corpo.add_child(f)
	return n

func bloco(centro: Vector3, tam: Vector3, mat: Material, colide := true, sombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = tam; mi.mesh = b
	mi.material_override = mat; mi.position = centro
	if not sombra: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if colide: parede_invisivel(centro, tam)
	return mi

func parede_invisivel(centro: Vector3, tam: Vector3) -> void:
	var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; c.position = centro
	var f := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = tam; f.shape = s; c.add_child(f); add_child(c)

## Fogo (chama de partículas + luz laranja que tremula). Usado nas fogueiras e nos braseiros.
func fogo(pos: Vector3, forca := 1.0, alcance := 9.0) -> OmniLight3D:
	var p := CPUParticles3D.new(); p.amount = 14; p.lifetime = 0.7; p.local_coords = false
	var q := QuadMesh.new(); q.size = Vector2(0.45, 0.6) * forca; p.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.vertex_color_use_as_albedo = true
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.6); tx.fill_to = Vector2(1.0, 0.6)
	var gt := Gradient.new(); gt.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	gt.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)]); tx.gradient = gt
	m.albedo_texture = tx; q.material = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.15 * forca
	p.direction = Vector3.UP; p.spread = 12.0; p.gravity = Vector3(0, 2.2, 0)
	p.initial_velocity_min = 0.3; p.initial_velocity_max = 0.8
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.2
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.85, 0.4, 0.0), Color(1.0, 0.6, 0.15, 1.0), Color(0.9, 0.25, 0.05, 0.6), Color(0.3, 0.05, 0.0, 0.0)])
	p.color_ramp = g
	add_child(p); p.position = pos
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.55, 0.22); l.light_energy = 1.6 * forca; l.omni_range = alcance
	l.omni_attenuation = 1.3; l.shadow_enabled = false; l.position = pos + Vector3(0, 0.4, 0); add_child(l)
	l.set_meta("base", l.light_energy); l.set_meta("fase", randf() * 10.0); _fogos.append(l)
	return l

func _placa(pos: Vector3, rot: float, titulo: String) -> StaticBody3D:
	var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO
	c.set_meta("titulo", titulo); c.add_to_group("interagiveis")
	add_child(c); c.position = pos; c.rotation_degrees.y = rot
	var st := SurfaceTool.new(); var malha := ArrayMesh.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pc in [[Vector3(0, 1.0, 0), Vector3(0.14, 2.0, 0.14)], [Vector3(0.35, 1.65, 0.08), Vector3(1.2, 0.32, 0.05)]]:
		var b := BoxMesh.new(); b.size = pc[1]; st.append_from(b, 0, Transform3D(Basis(Vector3.BACK, deg_to_rad(-6)), pc[0]))
	st.set_material(Materiais.pegar("Madeira")); st.commit(malha)
	var mi := MeshInstance3D.new(); mi.mesh = malha; c.add_child(mi)
	var f := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.3, 2.0, 0.3); f.shape = bx; f.position.y = 1.0; c.add_child(f)
	return c

# ------------------------------------------------------------------ DESERTO E PIRÂMIDE
func _deserto() -> void:
	var areia := Materiais.triplanar("Areia", 4.0)
	var chao := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(260, 260); chao.mesh = pm
	chao.material_override = areia; chao.position = Vector3(0, 0, -20); add_child(chao)
	parede_invisivel(Vector3(0, -0.5, -20), Vector3(260, 1.0, 260))
	# dunas em volta (fora da área de jogo) escondem o horizonte
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for k in 26:   # longas e baixas, viradas ao longo do círculo (parecem dunas, não bolhas)
		var a := TAU * k / 26.0 + rng.randf_range(-0.06, 0.06)
		var r := rng.randf_range(72.0, 92.0)
		var d := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0
		sm.radial_segments = 20; sm.rings = 8; d.mesh = sm; d.material_override = areia
		d.scale = Vector3(rng.randf_range(30, 46), rng.randf_range(5, 10), rng.randf_range(12, 18))
		d.position = Vector3(cos(a) * r, -1.5, sin(a) * r - 30.0); d.rotation.y = -a + PI / 2 + rng.randf_range(-0.2, 0.2)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(d)
	for k in 9:    # ondulações suaves perto do caminho (só visual, baixas)
		var d := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0
		sm.radial_segments = 16; sm.rings = 6; d.mesh = sm; d.material_override = areia
		var lado := -1.0 if k % 2 == 0 else 1.0
		d.scale = Vector3(rng.randf_range(10, 16), rng.randf_range(0.6, 1.2), rng.randf_range(6, 10))
		d.position = Vector3(lado * rng.randf_range(34, 44), -0.3, rng.randf_range(-55, 40)); d.rotation.y = rng.randf() * TAU
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(d)
	# limites da área de jogo
	for lim in [[Vector3(0, 2, 46), Vector3(70, 4, 0.5)], [Vector3(-30, 2, -8), Vector3(0.5, 4, 110)],
			[Vector3(30, 2, -8), Vector3(0.5, 4, 110)]]:
		parede_invisivel(lim[0], lim[1])

## Pirâmide: quatro faces de arenito (com a entrada na face sul) e colisão pela base.
func _piramide() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := PIR_CENTRO; var h := PIR_MEIA
	var topo := c + Vector3(0, PIR_ALTURA, 0)
	var cantos := [c + Vector3(-h, 0, h), c + Vector3(h, 0, h), c + Vector3(h, 0, -h), c + Vector3(-h, 0, -h)]
	for i in 4:
		var a: Vector3 = cantos[i]; var b: Vector3 = cantos[(i + 1) % 4]
		var n := (b - a).cross(topo - a).normalized() * -1.0
		st.set_normal(n); st.add_vertex(a); st.set_normal(n); st.add_vertex(topo); st.set_normal(n); st.add_vertex(b)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = Materiais.triplanar("Arenito", 5.0)
	add_child(mi)
	parede_invisivel(c + Vector3(0, 10, 0), Vector3(h * 2, 20, h * 2))
	# entrada (portal com hieróglifos) e o vão escuro
	colocar("portal", PORTAL, 0.0)
	for x in [-1.9, 1.9]: parede_invisivel(PORTAL + Vector3(x, 2.0, 0), Vector3(1.0, 4.0, 1.2))
	bloco(PORTAL + Vector3(0, 2.0, -0.9), Vector3(2.9, 4.0, 0.4), Materiais.pegar("Escuro"), false)
	portal_entrada = StaticBody3D.new(); portal_entrada.collision_layer = 0
	portal_entrada.set_meta("titulo", "Entrar na pirâmide"); portal_entrada.add_to_group("interagiveis")
	add_child(portal_entrada); portal_entrada.position = PORTAL + Vector3(0, 0, 0.3)
	for x in [-7.5, 7.5]: colocar("obelisco", PORTAL + Vector3(x, 0, 6.0), 0.0, "caixa")
	for x in [-3.2, 3.2]:
		colocar("braseiro", PORTAL + Vector3(x, 0, 2.6), 0.0, "caixa")
		fogo(PORTAL + Vector3(x, 1.28, 2.6), 1.0, 10.0)

# ------------------------------------------------------------------ ACAMPAMENTO
func _acampamento() -> void:
	# acampamento 1 (sul): tendas, fogueira
	colocar("tenda", Vector3(-11, 0, 22), 70, "caixa"); colocar("tenda", Vector3(11, 0, 19), -80, "caixa")
	colocar("tenda", Vector3(-14, 0, 13), 95, "caixa")
	colocar("fogueira", Vector3(-4.5, 0, 18), 0, "caixa"); fogo(Vector3(-4.5, 0.25, 18), 1.3, 11.0)
	colocar("estandarte", Vector3(3.5, 0, 24), 0)
	# jaula arrombada (prisioneiros da expedição levados para dentro)
	colocar("jaula", Vector3(13.5, 0, 6), -20, "caixa")
	colocar("fogueira", Vector3(8, 0, 8.5), 0, "caixa"); fogo(Vector3(8, 0.25, 8.5), 1.1, 10.0)
	colocar("tenda", Vector3(17, 0, -1), -100, "caixa")
	# tenda do general (meio), com estandartes
	colocar("tenda_grande", Vector3(-15, 0, -10), 80, "caixa")
	for z in [-5.0, -15.0]: colocar("estandarte", Vector3(-9.5, 0, z), 80)
	colocar("fogueira", Vector3(-5, 0, -10), 0, "caixa"); fogo(Vector3(-5, 0.25, -10), 1.3, 11.0)
	colocar("tenda", Vector3(14, 0, -12), -70, "caixa")
	# caixas e barris de suprimentos
	var props := "res://assets/props/%s/%s.gltf"
	for pr in [["wooden_crate_01", Vector3(-8, 0, 25), 10], ["wooden_crate_02", Vector3(-7.3, 0, 26), -20],
			["wine_barrel_01", Vector3(9, 0, 22), 0], ["wooden_crate_01", Vector3(-12, 0, -4), 30],
			["wine_barrel_01", Vector3(-12.8, 0, -16), 0], ["wooden_crate_02", Vector3(16, 0, 4), 5]]:
		var n: Node3D = _cena(props % [pr[0], pr[0]]).instantiate(); n.position = pr[1]; n.rotation_degrees.y = pr[2]
		add_child(n)
		parede_invisivel(pr[1] + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.8))
	# ruínas no caminho do titã (onde se esconder)
	colocar("blocos_quebrados", Vector3(-6, 0, -30), 20, "caixa"); colocar("blocos_quebrados_b", Vector3(7, 0, -36), -40, "caixa")
	colocar("pilar_baixo", Vector3(-12, 0, -40), 0, "caixa"); colocar("pilar_baixo", Vector3(12, 0, -27), 0, "caixa")
	colocar("sarcofago_aberto", Vector3(15, 0, -42), 70, "caixa")

func _criaturas(lista: Array) -> void:
	for c in lista:
		var cr := Criatura.new(c[0], c[1] + Vector3(0, 0.1, 0), randf() * TAU if c[0] != "tita" else PI / 2, c[2])
		cr.heroi = heroi; add_child(cr); criaturas.append(cr)

func _heroi_caiu() -> void:
	Events.toast.emit("Você caiu... voltando em 3 segundos.", "aviso")
	get_tree().create_timer(2.5, false).timeout.connect(func():
		for cr in criaturas: (cr as Criatura).reiniciar())
	get_tree().create_timer(3.0, false).timeout.connect(func(): if is_instance_valid(heroi): heroi.spawn(volta, 0.0))

# ------------------------------------------------------------------ BARRA DO CHEFE
func _barra_do_chefe(camada: CanvasLayer) -> void:
	barra_chefe = VBoxContainer.new(); barra_chefe.visible = false
	barra_chefe.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); barra_chefe.custom_minimum_size = Vector2(520, 0)
	barra_chefe.position = Vector2(-260, 78)
	_barra_nome = Label.new(); _barra_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_barra_nome.add_theme_font_size_override("font_size", 22); _barra_nome.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	_barra_nome.add_theme_color_override("font_outline_color", Color.BLACK); _barra_nome.add_theme_constant_override("outline_size", 6)
	barra_chefe.add_child(_barra_nome)
	_barra_vida = ProgressBar.new(); _barra_vida.show_percentage = false; _barra_vida.custom_minimum_size = Vector2(520, 14)
	var fundo := StyleBoxFlat.new(); fundo.bg_color = Color(0.08, 0.06, 0.06, 0.85); fundo.set_border_width_all(1); fundo.border_color = Color(0.5, 0.42, 0.3)
	var cheio := StyleBoxFlat.new(); cheio.bg_color = Color(0.6, 0.35, 0.08)
	_barra_vida.add_theme_stylebox_override("background", fundo); _barra_vida.add_theme_stylebox_override("fill", cheio)
	barra_chefe.add_child(_barra_vida)
	camada.add_child(barra_chefe)

func _atualizar_barra() -> void:
	var chefe: Criatura = null; var md := 40.0
	for c in criaturas:
		var cr := c as Criatura
		if cr.dados.get("chefe", false) and cr.estado == "luta":
			var d := cr.global_position.distance_to(heroi.global_position)
			if d < md: md = d; chefe = cr
	barra_chefe.visible = chefe != null and hud.visible
	if chefe: _barra_nome.text = chefe.nome; _barra_vida.max_value = chefe.dados.vida; _barra_vida.value = chefe.vida

# ------------------------------------------------------------------ AMBIENTE
func _ambiente() -> void:
	ambiente = WorldEnvironment.new(); var e := Environment.new(); ambiente.environment = e; add_child(ambiente)
	var ceu := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/ceu_noite.gdshader")
	var dir_lua := Vector3(0.45, 0.5, -0.75).normalized()   # lua atrás da pirâmide
	sm.set_shader_parameter("lua_dir", dir_lua)
	sm.set_shader_parameter("cor_horizonte", Color(0.09, 0.075, 0.07))
	ceu.sky_material = sm
	e.background_mode = Environment.BG_SKY; e.sky = ceu
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.13, 0.13, 0.17); e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.2; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.12, 0.1, 0.09); e.fog_density = 0.008; e.fog_sky_affect = 0.25
	e.adjustment_enabled = true; e.adjustment_saturation = 0.85; e.adjustment_contrast = 1.12
	e.glow_enabled = Settings.quality != "baixo"; e.glow_intensity = 0.5; e.glow_hdr_threshold = 1.2
	lua = DirectionalLight3D.new(); lua.name = "Lua"; add_child(lua)
	lua.look_at_from_position(Vector3.ZERO, -dir_lua)
	lua.light_color = Color(0.6, 0.68, 0.92); lua.light_energy = 0.75
	lua.shadow_enabled = true; lua.directional_shadow_max_distance = 45.0; lua.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

# ------------------------------------------------------------------ JOGO
func _entrar() -> void:
	Events.toast.emit("A entrada está selada por enquanto (o túmulo chega no Prompt 5.2).", "aviso")

func _physics_process(dt: float) -> void:
	_t += dt
	for l in _fogos:
		var f: float = l.get_meta("fase")
		l.light_energy = l.get_meta("base") * (0.85 + 0.1 * sin(_t * 9.0 + f) + 0.06 * sin(_t * 23.0 + f * 2.0))
	if heroi == null or heroi.morto: return
	_atualizar_barra()
	if not dentro and heroi.global_position.z < -20.0: volta = Vector3(0, 0.1, -18)   # depois do acampamento
	if conversa.ocupada(): conversa.mostrar_dica(""); return
	var perto: Node3D = null; var md := 2.6
	for n2 in get_tree().get_nodes_in_group("interagiveis"):
		var d := (n2 as Node3D).global_position.distance_to(heroi.global_position)
		if d < md: md = d; perto = n2
	_perto = perto
	conversa.mostrar_dica(String(perto.get_meta("titulo", "")) if perto else "")
	if perto == null or not Input.is_action_just_pressed("interact"): return
	if perto == portal_entrada: _entrar()
	elif perto == placa_volta:
		var main := get_parent()
		if main and main.has_method("iniciar_vilarejo"): main.iniciar_vilarejo.call_deferred(heroi.nome_heroi, Missoes.clima_vilarejo(), "norte")
