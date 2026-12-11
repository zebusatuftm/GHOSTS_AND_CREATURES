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
## Túmulo (Prompt 5.2): montado longe do deserto, em x = 300 (o herói é levado para lá pela entrada). Salas em fila
## para o norte (-Z): corredor da entrada, salão das múmias, corredor dos esqueletos, galeria do Faraó, salão do
## Feiticeiro (5.3), corredor do cão e a sala do trono de Anúbis (5.4).
const INT := Vector3(300, 0, 0)
const ENTRADA_TUMULO := Vector3(0, 0.1, -4.5)
const TRONO_Z := -127.0
## Salas: [nome, z inicial, z final, largura, altura]
const SALAS := [["entrada", 0.0, -18.0, 4.4, 4.6], ["mumias", -18.0, -40.0, 16.0, 7.0],
	["esqueletos", -40.0, -58.0, 4.6, 4.6], ["galeria", -58.0, -78.0, 14.0, 6.5],
	["feiticeiro", -78.0, -100.0, 18.0, 8.0], ["cao", -100.0, -110.0, 5.0, 5.0], ["trono", -110.0, TRONO_Z, 18.0, 6.5]]
const CRIATURAS_DENTRO := [
	["zumbi", Vector3(-1.0, 0, -14.5), "corredor"], ["zumbi_mulher", Vector3(1.2, 0, -16.0), "corredor"],
	["mumia", Vector3(-2.5, 0, -25), "mumias"], ["mumia", Vector3(2.5, 0, -26), "mumias"], ["mumia", Vector3(-2.6, 0, -33), "mumias"],
	["mumia_elite", Vector3(2.4, 0, -33), "mumias"], ["sacerdote", Vector3(0, 0, -37.5), "mumias"],
	["esqueleto", Vector3(-1.0, 0, -47.5), "esqueletos"], ["esqueleto", Vector3(1.2, 0, -49.0), "esqueletos"],
	["templario", Vector3(0, 0, -55.5), "esqueletos"],
	["arqueiro", Vector3(-4.5, 0, -63), "galeria"], ["arqueiro_2", Vector3(4.5, 0, -63.5), "galeria"],
	["mumia", Vector3(-3, 0, -70), "galeria"], ["mumia_elite", Vector3(3, 0, -70), "galeria"], ["farao", Vector3(0, 0, -74.5), "galeria"],
	["feiticeiro", Vector3(0, 0, -95.0), "feiticeiro"], ["guarda_costas", Vector3(-2.5, 0, -92.5), "feiticeiro"],
	["cao", Vector3(0, 0, -106.5), "cao"],
	["anubis", Vector3(0, 1.3, TRONO_Z + 2.0), "trono"],
]
## Pontos para onde o Feiticeiro some e reaparece (no salão dele). O nome é o mesmo usado pela Bruxa.
var piso := "areia"   # som dos passos (Prompt 7.3)
var pontos_bruxa: Array = [INT + Vector3(-6.5, 0.1, -86.0), INT + Vector3(6.5, 0.1, -86.0), INT + Vector3(-6.5, 0.1, -96.5),
	INT + Vector3(6.5, 0.1, -96.5), INT + Vector3(0, 0.1, -92.0)]
var feiticeiro: Criatura
var anubis: Criatura
var selo: Node3D
var placa_fim: StaticBody3D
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
var _nos_fora: Array = []        # o que só aparece do lado de fora (some ao entrar: economia de desenho)
var _nos_dentro: Array = []
var _espinhos: Array = []        # armadilhas: [nó das lanças, centro, fase, já feriu neste ciclo]
var amb_fora: Environment
var amb_dentro: Environment
var porta_trono: StaticBody3D
var inimigos_fora: Array = []

func _init(nome_heroi := "guerreiro_6") -> void:
	name = "Piramide"
	heroi = Heroi.new(); heroi.nome_heroi = nome_heroi; heroi.name = "Heroi"

func _ready() -> void:
	Audio.trilha("piramide", "piramide_fora")   # Prompt 7.3
	seed(21)
	_ambiente()
	_deserto()
	_piramide()
	_acampamento()
	_nos_fora = get_children().filter(func(n): return n != ambiente)
	_tumulo()
	_nos_dentro = get_children().filter(func(n): return n != ambiente and not n in _nos_fora)
	for n in _nos_dentro: if n is Node3D: (n as Node3D).visible = false
	add_child(heroi)
	heroi.spawn(SPAWN, 0.0)
	heroi.morreu.connect(_heroi_caiu)
	var camada := CanvasLayer.new(); camada.name = "Interface"; add_child(camada)
	hud = load("res://scripts/interface/hud.gd").new(); hud.heroi = heroi; camada.add_child(hud)
	conversa = Conversa.new(); conversa.heroi = heroi; camada.add_child(conversa)
	_barra_do_chefe(camada)
	_criaturas(CRIATURAS_FORA)
	inimigos_fora = criaturas.duplicate()
	_criaturas(CRIATURAS_DENTRO, INT)
	for cr in criaturas:
		if (cr as Criatura).tipo == "feiticeiro": feiticeiro = cr; feiticeiro.morreu.connect(_feiticeiro_vencido)
		if (cr as Criatura).tipo == "anubis": anubis = cr; anubis.morreu.connect(_anubis_vencido)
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

# ------------------------------------------------------------------ TÚMULO (Prompt 5.2)
func _tumulo() -> void:
	var parede := Materiais.triplanar("Hieroglifo", 3.0)
	var mat_piso := Materiais.triplanar("Arenito", 2.2)
	var teto := Materiais.triplanar("Arenito", 3.0)
	for i in SALAS.size():
		var sl: Array = SALAS[i]
		var z0: float = sl[1]; var z1: float = sl[2]; var w: float = sl[3]; var h: float = sl[4]
		var zc := (z0 + z1) / 2.0; var comp := z0 - z1
		bloco(INT + Vector3(0, -0.25, zc), Vector3(w + 0.8, 0.5, comp), mat_piso, true, false)          # piso
		for lado in [-1.0, 1.0]:                                                                   # paredes laterais
			bloco(INT + Vector3(lado * (w / 2 + 0.3), h / 2, zc), Vector3(0.6, h, comp), parede, true, false)
		if sl[0] != "trono": bloco(INT + Vector3(0, h + 0.3, zc), Vector3(w + 1.2, 0.6, comp), teto, false, false)
		# parede de cada ponta com o vão da porta (3.2 x 3.5) para a sala vizinha
		for ponta in [z0, z1]:
			var viz_w := w
			if ponta == z0 and i > 0: viz_w = SALAS[i - 1][3]
			if ponta == z1 and i < SALAS.size() - 1: viz_w = SALAS[i + 1][3]
			if (ponta == z0 and i == 0): _parede_porta(ponta, w, h, parede, 3.0, 3.4)
			elif ponta == z1 and i == SALAS.size() - 1: bloco(INT + Vector3(0, h / 2, ponta - 0.3), Vector3(w + 1.2, h, 0.6), parede, true, false)
			elif w > viz_w: _parede_porta(ponta, w, h, parede, viz_w, minf(h, SALAS[i - 1 if ponta == z0 else i + 1][4]))
	# entrada: escada de pedra que sobe para a luz da lua (só cenário; a volta é pela morte ou pelo fim)
	for k in 4: bloco(INT + Vector3(0, 0.2 + k * 0.4, 1.2 + k * 0.6), Vector3(3.0, 0.4 + k * 0.8, 0.6), mat_piso, true, false)
	bloco(INT + Vector3(0, 1.7, 0.6), Vector3(3.2, 3.4, 0.2), Materiais.pegar("Escuro"), false, false)
	# luz: só braseiros (laranja) contra o escuro, como na referência
	var bras := [[0.0, -4.5, 1.5], [0.0, -14.0, 1.5], [0.0, -21.0, 6.6], [0.0, -36.5, 6.6], [0.0, -28.0, 3.4], [0.0, -44.0, 1.6],
		[0.0, -54.0, 1.6], [0.0, -61.0, 5.8], [0.0, -75.0, 5.8], [0.0, -68.0, 2.6], [0.0, -82.0, 7.8], [0.0, -97.0, 7.8], [0.0, -89.0, 3.6], [0.0, -103.0, 1.8]]
	for b in bras:
		for lado in [-1.0, 1.0]:
			var pos := INT + Vector3(lado * b[2], 0, b[1])
			colocar("braseiro", pos, 0.0, "caixa"); fogo(pos + Vector3(0, 1.28, 0), 0.9, 8.0)
	# salão das múmias: pilares, sarcófagos nas paredes, areia
	for z in [-24.5, -30.5, -36.5]:
		for x in [-5.0, 5.0]: colocar("pilar", INT + Vector3(x, 0, z), 0.0, "caixa", 7.0 / 6.0)
	for z in [-24.5, -30.5]:
		for lado in [-1.0, 1.0]:
			colocar("sarcofago" if z != -30.5 else "sarcofago_aberto", INT + Vector3(lado * 7.3, 0, z), 90.0 * lado, "caixa")
	# estátuas de deuses (escaneadas de museus, CC0) nas paredes do salão das múmias e da galeria
	estatua("thoth", INT + Vector3(-7.2, 0, -27.5), 90.0, 3.2)
	estatua("isis", INT + Vector3(7.2, 0, -27.5), -90.0, 3.2)
	estatua("osiris", INT + Vector3(-7.2, 0, -33.5), 90.0, 2.4)
	estatua("sekhmet", INT + Vector3(7.2, 0, -33.5), -90.0, 1.9)
	estatua("apis", INT + Vector3(0, 0, -38.6), 0.0, 1.5, 0.0)
	estatua("horus", INT + Vector3(-6.2, 0, -71.0), 90.0, 2.2)
	estatua("tampa_sarcofago", INT + Vector3(5.0, 0, -71.5), 75.0, 0.45, 0.0)
	# galeria do Faraó: pilares baixos, sarcófago dourado no fundo
	for z in [-62.0, -68.0, -74.0]:
		for x in [-3.8, 3.8]: colocar("pilar", INT + Vector3(x, 0, z), 0.0, "caixa", 6.5 / 6.0)
	colocar("sarcofago", INT + Vector3(0, 0, -76.6), 0.0, "caixa", 1.2)
	colocar("blocos_quebrados", INT + Vector3(-5.2, 0, -66), 30.0)
	# salão do Feiticeiro (Prompt 5.3): pilares altos e o círculo do ritual
	for z in [-82.5, -89.0, -95.5]:
		for x in [-6.0, 6.0]: colocar("pilar", INT + Vector3(x, 0, z), 0.0, "caixa", 8.0 / 6.0)
	colocar("blocos_quebrados_b", INT + Vector3(6.8, 0, -85.0), 10.0)
	_selo()
	# armadilhas de lanças no piso dos corredores
	for z in [-9.0, -44.5, -51.0]:
		for x in [-1.05, 1.05]: _armadilha(INT + Vector3(x, 0, z), 0.0 if z == -44.5 else 1.6)
	_sala_trono(parede, mat_piso, teto)
	# areia acumulada nos cantos
	var areia := Materiais.triplanar("Areia", 3.0)
	var rng := RandomNumberGenerator.new(); rng.seed = 9
	for sl in SALAS:
		var w2: float = sl[3]
		if w2 < 10.0: continue
		for k in 4:
			var lado := -1.0 if k % 2 == 0 else 1.0
			var d := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radial_segments = 14; sm.rings = 6; d.mesh = sm
			d.material_override = areia; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			d.scale = Vector3(rng.randf_range(1.2, 2.2), rng.randf_range(0.25, 0.45), rng.randf_range(1.6, 3.0))
			d.position = INT + Vector3(lado * (w2 / 2 - 0.6), -0.05, lerpf(sl[1], sl[2], rng.randf_range(0.1, 0.9))); add_child(d)

## Estátua de museu (CC0, ver CREDITOS_ASSETS) ampliada, num pedestal com hieróglifos. Modelo com altura 1 m.
func estatua(nome: String, pos: Vector3, rot_graus: float, altura: float, pedestal := 0.8) -> void:
	if pedestal > 0.0: bloco(pos + Vector3(0, pedestal / 2, 0), Vector3(1.3, pedestal, 1.3) * Vector3(maxf(1.0, altura * 0.3), 1, maxf(1.0, altura * 0.3)), Materiais.triplanar("Hieroglifo", 3.0), true, false)
	var n: Node3D = _cena("res://assets/cenario/estatuas/%s.glb" % nome).instantiate()
	add_child(n); n.position = pos + Vector3(0, pedestal, 0); n.rotation_degrees.y = rot_graus; n.scale = Vector3.ONE * altura

func _parede_porta(z: float, w: float, h: float, mat: Material, vao: float, alt_vao: float) -> void:
	var lado_w := (w - vao) / 2.0 + 0.6
	for lado in [-1.0, 1.0]:
		bloco(INT + Vector3(lado * (vao / 2 + lado_w / 2), h / 2, z), Vector3(lado_w, h, 0.6), mat, true, false)
	if h > alt_vao: bloco(INT + Vector3(0, (alt_vao + h) / 2, z), Vector3(vao, h - alt_vao, 0.6), mat, true, false)

## Sala do trono (referência fase4_piramide): teto inclinado de pirâmide, pilares grossos com hieróglifos,
## estátuas de Anúbis nas paredes, trono com escada ao fundo, braseiros, sarcófago caído, blocos e areia.
func _sala_trono(parede: Material, piso: Material, teto: Material) -> void:
	var z0 := -110.0; var z1 := TRONO_Z; var w := 18.0; var h := 6.5; var cume := 14.0
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado in [-1.0, 1.0]:   # duas águas do teto, da parede até o cume
		var a := INT + Vector3(lado * w / 2, h, z0); var b := INT + Vector3(lado * w / 2, h, z1)
		var c := INT + Vector3(0, cume, z1); var d := INT + Vector3(0, cume, z0)
		var n := Vector3(-lado * (cume - h), -w / 2, 0).normalized()
		for v in ([a, b, c, a, c, d] if lado < 0 else [a, c, b, a, d, c]): st.set_normal(n); st.add_vertex(v)
	for zz in [z0, z1]:   # empenas triangulares (frente com a porta embaixo, fundo)
		var nz := Vector3(0, 0, -1.0 if zz == z0 else 1.0)
		var tri := [INT + Vector3(-w / 2, h, zz), INT + Vector3(w / 2, h, zz), INT + Vector3(0, cume, zz)]
		if zz == z1: tri = [tri[0], tri[2], tri[1]]
		for v in tri: st.set_normal(nz); st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = teto
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	# vigas mestras sob as duas águas (como as lajes da referência)
	for lado in [-1.0, 1.0]:
		var viga := bloco(INT + Vector3(lado * 6.0, h + 0.9, (z0 + z1) / 2), Vector3(1.4, 1.0, z0 - z1), teto, false, false)
		viga.rotation.z = lado * atan2(cume - h, w / 2) * 0.9
	# pilares grossos da frente (até o teto) e do meio
	for x in [-5.8, 5.8]:
		colocar("pilar", INT + Vector3(x, 0, -114.6), 0.0, "caixa", 1.25).scale = Vector3(1.5, 1.25, 1.5)
	# estátuas de Anúbis (o próprio modelo, em pedra escura): duas no fundo, ao lado do trono, e duas nas paredes
	var pedra := StandardMaterial3D.new()   # pedra lisa: a forma do Anúbis fica legível no escuro
	pedra.albedo_color = Color(0.42, 0.36, 0.3); pedra.roughness = 0.85
	for e in [[Vector3(-8.0, 0, -118.5), PI / 2], [Vector3(8.0, 0, -118.5), -PI / 2]]:
		var pos: Vector3 = INT + e[0]
		bloco(pos + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.6), parede, true, false)
		var est: Node3D = _cena("res://assets/modelos/chefes/anubis.glb").instantiate()
		add_child(est); est.position = pos + Vector3(0, 0.9, 0); est.rotation.y = e[1]; est.scale = Vector3.ONE * 1.75
		for m in est.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = pedra
		var le := OmniLight3D.new(); le.light_color = Color(1.0, 0.55, 0.25); le.light_energy = 0.9; le.omni_range = 3.5
		le.shadow_enabled = false; add_child(le); le.position = pos + Vector3(0, 0.6, 0) + Vector3(sin(e[1]), 0, cos(e[1])) * 1.3
	# pilastras com hieróglifos entre as estátuas do fundo (como o nicho da referência)
	for x in [-3.3, 3.3, -7.4, 7.4]: bloco(INT + Vector3(x, 3.2, TRONO_Z + 0.5), Vector3(1.1, 6.4, 1.0), parede, true, false)
	# luz quente baixa no nicho do trono (sem sombra) e brasa refletida no chão
	var ln := OmniLight3D.new(); ln.light_color = Color(1.0, 0.6, 0.3); ln.light_energy = 1.4; ln.omni_range = 7.0
	ln.shadow_enabled = false; ln.position = INT + Vector3(0, 3.5, TRONO_Z + 3.5); add_child(ln)
	# trono ao fundo (frente para a entrada)
	colocar("trono", INT + Vector3(0, 0, TRONO_Z + 3.0), 0.0)
	# degraus: rampa invisível do pé da escada (z +2.1 do trono, chão) até a plataforma (z -1.3, 1.2 m)
	var rampa := StaticBody3D.new(); rampa.collision_layer = Camadas.MUNDO; rampa.collision_mask = 0; add_child(rampa)
	var fr := CollisionShape3D.new(); var br := BoxShape3D.new(); br.size = Vector3(3.4, 0.2, Vector2(3.4, 1.2).length()); fr.shape = br
	rampa.add_child(fr); rampa.position = INT + Vector3(0, 0.5, TRONO_Z + 3.0 + 0.4); rampa.rotation.x = atan2(1.2, 3.4)
	parede_invisivel(INT + Vector3(0, 0.6, TRONO_Z + 3.0 - 2.0), Vector3(3.0, 1.2, 1.6))   # plataforma do topo
	parede_invisivel(INT + Vector3(0, 2.5, TRONO_Z + 0.6), Vector3(4.6, 5.0, 1.2))
	for x in [-2.6, 2.6]:
		colocar("braseiro", INT + Vector3(x, 0, TRONO_Z + 4.2), 0.0, "caixa"); fogo(INT + Vector3(x, 1.28, TRONO_Z + 4.2), 1.0, 9.0)
	for x in [-4.4, 4.4]:
		colocar("braseiro", INT + Vector3(x, 0, -113.6), 0.0, "caixa"); fogo(INT + Vector3(x, 1.28, -113.6), 1.2, 10.0)
	# sarcófago caído, blocos quebrados
	colocar("sarcofago_aberto", INT + Vector3(-4.6, 0, -115.5), 70.0, "caixa")
	estatua("tampa_sarcofago", INT + Vector3(-3.4, 0, -117.6), 40.0, 0.4, 0.0)
	# Osíris e Ísis, altos e de pé, ao lado do trono (como as estátuas do fundo da referência)
	for e2 in [["osiris", -5.4], ["isis", 5.4]]:
		estatua(e2[0], INT + Vector3(e2[1], 0, TRONO_Z + 1.4), 0.0, 3.6, 0.9)
		var l2 := OmniLight3D.new(); l2.light_color = Color(1.0, 0.58, 0.28); l2.light_energy = 1.0; l2.omni_range = 4.5
		l2.shadow_enabled = false; add_child(l2); l2.position = INT + Vector3(e2[1], 2.4, TRONO_Z + 3.4)
	estatua("thoth", INT + Vector3(-8.0, 0, -123.0), 90.0, 2.6)
	estatua("sekhmet", INT + Vector3(8.0, 0, -123.0), -90.0, 2.0)
	colocar("blocos_quebrados", INT + Vector3(5.4, 0, -116.0), 15.0)
	colocar("blocos_quebrados_b", INT + Vector3(-5.6, 0, -122.0), 60.0)
	porta_trono = StaticBody3D.new(); porta_trono.collision_layer = 0; add_child(porta_trono)
	porta_trono.position = INT + Vector3(0, 0, -110.0)

## Selo mágico verde na porta do corredor do trono: só se quebra quando o Feiticeiro cai.
func _selo() -> void:
	selo = Node3D.new(); add_child(selo); selo.position = INT + Vector3(0, 0, -100.0)
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(5.0, 5.0); mi.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.6, 0.85, 1.0])
	g.colors = PackedColorArray([Color(0.1, 0.5, 0.15, 0.25), Color(0.2, 0.9, 0.3, 0.45), Color(0.5, 1.0, 0.55, 0.9), Color(0, 0, 0, 0)]); tx.gradient = g
	m.albedo_texture = tx; mi.material_override = m; mi.position.y = 2.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	selo.add_child(mi)
	var l := OmniLight3D.new(); l.light_color = Color(0.35, 1.0, 0.45); l.light_energy = 1.2; l.omni_range = 6.0; l.position = Vector3(0, 2.0, 0.6)
	selo.add_child(l)
	var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; selo.add_child(c)
	var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(5.0, 5.0, 0.6); f.shape = b; f.position.y = 2.5; c.add_child(f)

func _feiticeiro_vencido(_c: Criatura) -> void:
	for cr in criaturas:   # o demônio e o guarda-costas caem junto com o mestre
		var x := cr as Criatura
		if x.bando == "feiticeiro" and x.estado != "morto": x.receber_dano(99999.0)
	for f in get_tree().get_nodes_in_group("feiticos"): f.queue_free()
	if is_instance_valid(selo):
		var tw := create_tween(); tw.tween_property(selo, "scale", Vector3(1.0, 0.01, 1.0), 0.8)
		tw.tween_callback(selo.queue_free)
	Events.toast.emit("O Feiticeiro sem Cabeça caiu. O selo verde se quebra... o caminho do trono está aberto.", "missao")

## Fim da pirâmide: Anúbis cai, as múmias que ele chamou desabam e aparece a saída para o vilarejo.
func _anubis_vencido(_c: Criatura) -> void:
	for cr in criaturas:
		var x := cr as Criatura
		if x.bando == "trono" and x.estado != "morto": x.receber_dano(99999.0)
	for f in get_tree().get_nodes_in_group("feiticos"): f.queue_free()
	Missoes.concluir("piramide")
	Events.toast.emit("Anúbis caiu! A pirâmide treme... é hora de voltar para casa.", "missao")
	placa_fim = StaticBody3D.new(); placa_fim.collision_layer = 0
	placa_fim.set_meta("titulo", "Sair da pirâmide (voltar ao vilarejo)"); placa_fim.add_to_group("interagiveis")
	add_child(placa_fim); placa_fim.position = INT + Vector3(0, 0, TRONO_Z + 6.0)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.9, 0.6); l.light_energy = 2.0; l.omni_range = 6.0
	l.position = Vector3(0, 2.5, 0); placa_fim.add_child(l)   # luz do dia entrando pelo teto que rachou

## Armadilha: as lanças sobem do piso (com aviso: tremem e aparecem as pontas), ficam em pé e descem de novo.
func _armadilha(pos: Vector3, fase: float) -> void:
	colocar("espinhos_base", pos + Vector3(0, 0.005, 0), 0.0)
	var lancas := colocar("espinhos", pos + Vector3(0, -0.8, 0), 0.0)
	_espinhos.append([lancas, pos, fase, false])

const CICLO_ESPINHOS := 3.6
func _atualizar_espinhos(dt: float) -> void:
	for e in _espinhos:
		var no: Node3D = e[0]; var t := fmod(_t + float(e[2]), CICLO_ESPINHOS)
		var y := -0.8
		if t > 1.8 and t < 2.4: y = -0.62 + sin(t * 60.0) * 0.02          # aviso: as pontas aparecem e tremem
		elif t >= 2.4 and t < 3.3:
			y = lerpf(-0.62, 0.0, minf(1.0, (t - 2.4) / 0.08))
			if t - dt < 2.4 and heroi and heroi.global_position.distance_to(e[1]) < 25.0: Audio.sfx("lancas", e[1], 0.0)   # Prompt 7.3
		elif t >= 3.3: y = lerpf(0.0, -0.8, (t - 3.3) / 0.3)
		no.position.y = (e[1] as Vector3).y + y
		if t < 2.4: e[3] = false
		elif not e[3] and y > -0.3 and heroi and not heroi.morto:
			var d: Vector3 = heroi.global_position - (e[1] as Vector3)
			if absf(d.x) < 1.0 and absf(d.z) < 1.0 and d.y < 0.8:
				e[3] = true; heroi.receber_dano(22.0, heroi.global_position + Vector3(0, -1, 0))

func _criaturas(lista: Array, base := Vector3.ZERO) -> void:
	for c in lista:
		var yaw := randf() * TAU if base == Vector3.ZERO else 0.0   # dentro: todos virados para a entrada (+Z)
		if c[0] == "tita": yaw = PI / 2
		var cr := Criatura.new(c[0], base + c[1] + Vector3(0, 0.1, 0), yaw, c[2])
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
	barra_chefe.visible = chefe != null and hud.visible and Cinematica.ativa == null
	Audio.modo_luta(chefe != null)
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

func _ambiente_dentro() -> void:
	amb_fora = ambiente.environment
	var e := Environment.new(); amb_dentro = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.0, 0.0, 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.15, 0.125, 0.1); e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.25; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.05, 0.035, 0.025); e.fog_density = 0.02
	e.adjustment_enabled = true; e.adjustment_saturation = 0.72; e.adjustment_contrast = 1.15
	e.glow_enabled = Settings.quality != "baixo"; e.glow_intensity = 0.6; e.glow_hdr_threshold = 1.1

# ------------------------------------------------------------------ JOGO
## Entrada: o herói desce para o túmulo (some o deserto, a lua e o acampamento; aparece o túmulo).
func _entrar() -> void:
	dentro = true; piso = "pedra"; Audio.tocar_ambiente("tumulo")
	if amb_dentro == null: _ambiente_dentro()
	ambiente.environment = amb_dentro; lua.visible = false
	for n in _nos_fora: if n is Node3D and n != heroi: (n as Node3D).visible = false
	for n in _nos_dentro: if n is Node3D: (n as Node3D).visible = true
	for cr in inimigos_fora: (cr as Criatura).visible = false; (cr as Criatura).set_physics_process(false)
	volta = INT + ENTRADA_TUMULO
	heroi.spawn(volta, 0.0)
	Events.toast.emit("O túmulo. Só a luz dos braseiros... e alguma coisa se mexe nos sarcófagos.", "aviso")

func _physics_process(dt: float) -> void:
	_t += dt
	for l in _fogos:
		var f: float = l.get_meta("fase")
		l.light_energy = l.get_meta("base") * (0.85 + 0.1 * sin(_t * 9.0 + f) + 0.06 * sin(_t * 23.0 + f * 2.0))
	if heroi == null or heroi.morto: return
	_atualizar_barra()
	_atualizar_espinhos(dt)
	if not dentro and heroi.global_position.z < -20.0: volta = Vector3(0, 0.1, -18)   # depois do acampamento
	if dentro:   # pontos de volta no túmulo: começo de cada sala já alcançada
		for sl in SALAS:
			var zr: float = heroi.global_position.z - INT.z
			if zr < float(sl[1]) - 1.5 and volta.z - INT.z > float(sl[1]) - 1.0 and sl[0] != "entrada":
				volta = INT + Vector3(0, 0.1, float(sl[1]) - 1.0)
	if conversa.ocupada() or Cinematica.ativa != null: conversa.mostrar_dica(""); return
	var perto: Node3D = null; var md := 2.6
	for n2 in get_tree().get_nodes_in_group("interagiveis"):
		var d := (n2 as Node3D).global_position.distance_to(heroi.global_position)
		if d < md: md = d; perto = n2
	_perto = perto
	conversa.mostrar_dica(String(perto.get_meta("titulo", "")) if perto else "")
	if perto == null or not Input.is_action_just_pressed("interact"): return
	if perto == portal_entrada: _entrar()
	elif perto == placa_volta or (placa_fim != null and perto == placa_fim):
		var main := get_parent()
		if main and main.has_method("iniciar_vilarejo"): main.iniciar_vilarejo.call_deferred(heroi.nome_heroi, Missoes.clima_vilarejo(), "norte")
