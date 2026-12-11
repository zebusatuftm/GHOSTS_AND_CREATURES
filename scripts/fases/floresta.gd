class_name Floresta
extends Node3D
## Fase 2 — Floresta amaldiçoada (Bloco 3). Referência `referencias/fase2_floresta.webp`: noite de lua cheia,
## árvores mortas e retorcidas, neblina baixa, trilha de lama molhada refletindo a lua, pedras com musgo, cruz de
## madeira com trapos, crânio, símbolo entalhado num tronco.
## Trilha principal do sul (chegada do vilarejo) ao norte (clareira do Druida), com desvios que não levam a lugar
## nenhum (se perder), clareira dos duendes, riacho com a ponte do troll e o ninho das aranhas.
## Godot: +Z = sul (entrada), -Z = norte. Peças em assets/cenario/floresta (tools/cenario/floresta_pecas.py).

const PECAS := "res://assets/cenario/floresta/%s.glb"
## Trilhas (x, z): principal e desvios.
const TRILHAS := [
	[Vector2(0, 12), Vector2(0, 0), Vector2(5, -18), Vector2(2, -36), Vector2(-7, -52), Vector2(-5, -70),
		Vector2(0, -84), Vector2(1, -95), Vector2(1, -106), Vector2(6, -120), Vector2(4, -138), Vector2(0, -155), Vector2(0, -176)],
	[Vector2(-7, -52), Vector2(-20, -58), Vector2(-33, -66), Vector2(-42, -61)],      # desvio oeste: a cruz e o crânio
	[Vector2(6, -120), Vector2(20, -118), Vector2(33, -124), Vector2(42, -132)],      # desvio leste: ninho das aranhas
	[Vector2(2, -36), Vector2(16, -44), Vector2(27, -40)],                            # desvio sem saída
]
## Clareiras: centro, raio, nome.
const CLAREIRAS := [[Vector2(-5, -70), 9.0, "duendes"], [Vector2(42, -132), 10.0, "ninho"], [Vector2(0, -178), 16.0, "druida"],
	[Vector2(-42, -61), 6.0, "cruz"]]
const RIO_Z := -95.0
const PONTE := Vector3(1, 0, -95)
const X0 := -60; const Z0 := -205; const LARG := 121; const PROF := 226   # grade do chão (1 m)
const ANDAVEL := 8.5          # quanto se pode afastar do meio da trilha
const SPAWN := Vector3(0, 0.6, 9)
## Inimigos comuns (Prompt 3.2): tipo, posição (x, z), bando (acordam juntos).
const CRIATURAS := [["duende", Vector2(3, -44), "trilha"], ["duende", Vector2(6.5, -46), "trilha"],
	["duende", Vector2(-9, -66), "clareira"], ["duende", Vector2(-1, -67), "clareira"], ["duende", Vector2(-8, -74), "clareira"],
	["duende", Vector2(-1.5, -74), "clareira"], ["goblin", Vector2(-5, -71), "clareira"],
	["cacador", Vector2(-38, -62), ""], ["cacador", Vector2(20, -118), ""],
	["aranha", Vector2(39, -128), "ninho"], ["aranha", Vector2(45, -134), "ninho"], ["aranha", Vector2(38, -136), "ninho"],
	["ogro", Vector2(21, -43), ""],
	# Prompt 3.3: troll no meio da ponte, gigante (não dá para vencer: fugir) na ronda antes do Druida, rainha no ninho
	["troll", Vector2(1, -95), ""], ["gigante", Vector2(4, -128), ""], ["rainha", Vector2(43, -133), "ninho"],
	["druida", Vector2(0, -183), ""],   # Prompt 3.4: chefe da fase
	# Reorganização (pedido do autor): vindos da cabana e da pirâmide
	["zumbi", Vector2(-33, -66), "cruz"], ["zumbi", Vector2(-40, -57.5), "cruz"], ["zumbi_mulher", Vector2(-45, -63.5), "cruz"],
	["zumbi", Vector2(-3, -87), "brejo"], ["zumbi_mulher", Vector2(3.5, -88), "brejo"], ["zumbi_mulher", Vector2(-1, -90.5), "brejo"],
	["cria", Vector2(-19, -58.5), ""], ["palhaco", Vector2(-4, -27), ""], ["fada_ma", Vector2(-3, -147), ""]]
## Pontos de volta quando o herói cai (o mais adiantado já alcançado): z para alcançar, posição.
const PONTOS_VOLTA := [[-82.0, Vector3(0, 0.6, -84)], [-104.0, Vector3(1, 0.6, -103)], [-158.0, Vector3(0, 0.6, -158)]]

var piso := "terra"   # som dos passos (Prompt 7.3)
var heroi: Heroi
var hud: Control
var conversa: Conversa
var sol: DirectionalLight3D
var ambiente: WorldEnvironment
var placa_volta: StaticBody3D
var _alturas := PackedFloat32Array()
var _ruido := FastNoiseLite.new()
var _cenas := {}
var _perto: Node3D
var criaturas: Array = []
var volta := SPAWN
var fada: Fada
var druida: Criatura
var placa_fim: StaticBody3D
var barra_chefe: VBoxContainer
var _barra_nome: Label
var _barra_vida: ProgressBar

func _init(nome_heroi := "guerreiro_6") -> void:
	name = "Floresta"
	heroi = Heroi.new(); heroi.nome_heroi = nome_heroi; heroi.name = "Heroi"

func _ready() -> void:
	Audio.trilha("floresta", "floresta", [["corvo", 15.0, 30.0, 4.0], ["coruja", 15.0, 30.0, 4.0],
		["rajada", 6.0, 12.0, 0.0], ["rajada", 6.0, 12.0, 0.0]])   # Prompt 7.3
	seed(7)
	_ruido.seed = 11; _ruido.frequency = 0.045; _ruido.fractal_octaves = 3
	_ambiente()
	_terreno()
	_rio()
	_arvores_perto()
	_arvores_longe()
	_detalhes()
	_neblina()
	add_child(heroi)
	heroi.spawn(SPAWN, 0.0)
	heroi.morreu.connect(_heroi_caiu)
	_criaturas()
	fada = Fada.new(); fada.heroi = heroi; fada.caminho = ponto_adiante; add_child(fada)
	var camada := CanvasLayer.new(); camada.name = "Interface"; add_child(camada)
	hud = load("res://scripts/interface/hud.gd").new(); hud.heroi = heroi; camada.add_child(hud)
	conversa = Conversa.new(); conversa.heroi = heroi; camada.add_child(conversa)
	placa_volta = _placa(Vector3(2.2, 0, 11.5), 200.0, "Voltar ao vilarejo")
	_barra_do_chefe(camada)
	Events.toast.emit("A floresta amaldiçoada. Uma luz verde vem ao seu encontro: Lira, a fada.", "aviso")

# ------------------------------------------------------------------ TRILHA
## Ponto mais perto da rede de trilhas e clareiras: [ponto, raio andável ali].
func mais_perto(p: Vector2) -> Array:
	var melhor := [p, 0.0]; var md := INF
	for t in TRILHAS:
		for i in t.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, t[i], t[i + 1])
			var d := p.distance_to(q) - ANDAVEL
			if d < md: md = d; melhor = [q, ANDAVEL]
	for c in CLAREIRAS:
		var d: float = p.distance_to(c[0]) - (c[1] + 3.0)
		if d < md: md = d; melhor = [c[0], c[1] + 3.0]
	return melhor

## Distância ao meio da trilha mais próxima (clareiras contam como trilha larga).
func dist_trilha(p: Vector2) -> float:
	var md := INF
	for t in TRILHAS:
		for i in t.size() - 1:
			md = minf(md, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[i], t[i + 1])))
	for c in CLAREIRAS: md = minf(md, maxf(0.0, p.distance_to(c[0]) - c[1]))
	return md

func _altura_calc(x: float, z: float, d: float) -> float:
	var h := _ruido.get_noise_2d(x, z) * 1.8 + _ruido.get_noise_2d(x * 3.1, z * 3.1) * 0.35
	h *= smoothstep(1.5, 7.0, d)
	h -= 0.25 * (1.0 - smoothstep(0.0, 3.0, d))                      # trilha afundada
	h += smoothstep(ANDAVEL, ANDAVEL + 16.0, d) * 6.0                  # barrancos fora da trilha
	var r := exp(-pow((z - RIO_Z) / 3.4, 2.0))
	return lerpf(h, -2.6, r)

## Altura do chão (interpolada na grade).
func altura(x: float, z: float) -> float:
	var gx := clampf(x - X0, 0, LARG - 1.001); var gz := clampf(z - Z0, 0, PROF - 1.001)
	var ix := int(gx); var iz := int(gz); var fx := gx - ix; var fz := gz - iz
	var a := _alturas[iz * LARG + ix]; var b := _alturas[iz * LARG + ix + 1]
	var c := _alturas[(iz + 1) * LARG + ix]; var d := _alturas[(iz + 1) * LARG + ix + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)

func _terreno() -> void:
	_alturas.resize(LARG * PROF)
	var trilha := PackedFloat32Array(); trilha.resize(LARG * PROF)
	for iz in PROF:
		for ix in LARG:
			var x := float(X0 + ix); var z := float(Z0 + iz)
			var d := dist_trilha(Vector2(x, z))
			_alturas[iz * LARG + ix] = _altura_calc(x, z, d)
			trilha[iz * LARG + ix] = (1.0 - smoothstep(1.6, 3.4, d)) * (1.0 - exp(-pow((z - RIO_Z) / 4.0, 2.0)))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in PROF:
		for ix in LARG:
			st.set_color(Color(trilha[iz * LARG + ix], 0, 0)); st.set_uv(Vector2(ix, iz))
			st.add_vertex(Vector3(X0 + ix, _alturas[iz * LARG + ix], Z0 + iz))
	for iz in PROF - 1:
		for ix in LARG - 1:
			var i := iz * LARG + ix
			st.add_index(i); st.add_index(i + 1); st.add_index(i + LARG)
			st.add_index(i + 1); st.add_index(i + LARG + 1); st.add_index(i + LARG)
	st.generate_normals()
	var chao := MeshInstance3D.new(); chao.name = "Chao"; chao.mesh = st.commit()
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/chao_floresta.gdshader")
	var t := func(id, k): return load("res://assets/texturas/%s/%s_%s.jpg" % [id, id, k])
	sm.set_shader_parameter("folha_cor", t.call("forest_leaves_02", "diff")); sm.set_shader_parameter("folha_nor", t.call("forest_leaves_02", "nor"))
	sm.set_shader_parameter("folha_arm", t.call("forest_leaves_02", "arm"))
	sm.set_shader_parameter("lama_cor", t.call("mud_forest", "diff")); sm.set_shader_parameter("lama_nor", t.call("mud_forest", "nor"))
	var ruido := NoiseTexture2D.new(); ruido.width = 256; ruido.height = 256; ruido.seamless = true
	var fn := FastNoiseLite.new(); fn.frequency = 0.012; fn.fractal_octaves = 3; ruido.noise = fn
	sm.set_shader_parameter("ruido", ruido)
	chao.material_override = sm
	add_child(chao)
	# colisão: mapa de alturas (mesma grade de 1 m)
	var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; add_child(corpo)
	var f := CollisionShape3D.new(); var hm := HeightMapShape3D.new()
	hm.map_width = LARG; hm.map_depth = PROF; hm.map_data = _alturas
	f.shape = hm; f.position = Vector3(X0 + (LARG - 1) / 2.0, 0, Z0 + (PROF - 1) / 2.0)
	corpo.add_child(f)

func _rio() -> void:
	var agua := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(LARG, 9)
	agua.mesh = pm; agua.position = Vector3(X0 + LARG / 2.0, -1.5, RIO_Z)
	agua.material_override = Materiais.pegar("Agua"); add_child(agua)
	colocar("ponte", Vector3(PONTE.x, -1.17, PONTE.z), 0.0, "malha")   # pontas rentes ao chão (sem degrau)

# ------------------------------------------------------------------ PEÇAS
func _cena(caminho: String) -> PackedScene:
	if not _cenas.has(caminho): _cenas[caminho] = load(caminho)
	return _cenas[caminho]

## Coloca uma peça (no chão: y é somado à altura do terreno). colisao: "malha", "caixa", "tronco" ou "".
func colocar(nome: String, pos: Vector3, rot_graus := 0.0, colisao := "", escala := 1.0, longe := 60.0) -> Node3D:
	var n: Node3D = _cena(PECAS % nome).instantiate()
	n.position = pos; n.rotation.y = deg_to_rad(rot_graus); n.scale = Vector3.ONE * escala
	add_child(n)
	Materiais.aplicar(n)
	if Settings.quality == "baixo": longe *= 0.8   # no Baixo as peças somem antes (a escuridão esconde)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as GeometryInstance3D).visibility_range_end = longe; (mi as GeometryInstance3D).visibility_range_end_margin = 6.0
		(mi as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if colisao != "":
		var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.collision_mask = 0
		n.add_child(corpo)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var f := CollisionShape3D.new()
			if colisao == "malha":
				f.shape = m.mesh.create_trimesh_shape(); f.transform = corpo.global_transform.affine_inverse() * m.global_transform
			elif colisao == "tronco":
				var c := CylinderShape3D.new(); c.radius = 0.55 * escala; c.height = 5.0; f.shape = c; f.position.y = 2.0
			else:
				var bb := m.get_aabb(); var bs := BoxShape3D.new(); bs.size = bb.size
				f.shape = bs; f.transform = corpo.global_transform.affine_inverse() * m.global_transform * Transform3D(Basis(), bb.get_center())
			corpo.add_child(f)
			if colisao == "tronco": break
	return n

func _no_chao(x: float, z: float, afundar := 0.15) -> Vector3: return Vector3(x, altura(x, z) - afundar, z)

## Árvores grandes à beira da trilha (detalhadas, com colisão).
func _arvores_perto() -> void:
	var variantes := ["arvore_morta", "arvore_morta_b", "arvore_morta_c", "arvore_morta_fina"]
	var rng := RandomNumberGenerator.new(); rng.seed = 21
	var usados: Array = []
	for t in TRILHAS:
		for i in t.size() - 1:
			var a: Vector2 = t[i]; var b: Vector2 = t[i + 1]
			var n := int(a.distance_to(b) / 5.5)
			var dir := (b - a).normalized(); var lado := Vector2(-dir.y, dir.x)
			for k in n:
				var base := a.lerp(b, (k + rng.randf()) / max(n, 1))
				var s := 1.0 if rng.randf() < 0.5 else -1.0
				var p := base + lado * s * rng.randf_range(4.2, 9.0)
				if dist_trilha(p) < 3.8 or absf(p.y - RIO_Z) < 6.0: continue
				if usados.any(func(u): return u.distance_to(p) < 4.0): continue
				usados.append(p)
				colocar(variantes[rng.randi() % variantes.size()], _no_chao(p.x, p.y, 0.3), rng.randf() * 360, "tronco", rng.randf_range(0.85, 1.2), 62.0)
	# anel de árvores em volta das clareiras
	for c in CLAREIRAS:
		var r: float = c[1]
		for k in int(r * 0.9):
			var a := TAU * k / int(r * 0.9) + rng.randf() * 0.3
			var p: Vector2 = c[0] + Vector2(cos(a), sin(a)) * (r + rng.randf_range(2.0, 6.0))
			if dist_trilha(p) < 3.0 or usados.any(func(u): return u.distance_to(p) < 4.0): continue
			usados.append(p)
			colocar(variantes[rng.randi() % 3], _no_chao(p.x, p.y, 0.3), rng.randf() * 360, "tronco", rng.randf_range(0.9, 1.3), 62.0)

## Fundo: árvores leves em MultiMesh por blocos (some de longe, a neblina esconde).
func _arvores_longe() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 33
	var blocos := {}
	var passo := 5 if Settings.quality == "baixo" else 4
	for gz in range(Z0, Z0 + PROF, passo):
		for gx in range(X0, X0 + LARG, passo):
			var p := Vector2(gx + rng.randf() * 3.5, gz + rng.randf() * 3.5)
			var d := dist_trilha(p)
			if d < ANDAVEL + 1.0 or absf(p.y - RIO_Z) < 5.0: continue
			var chave := Vector2i(int(floor(p.x / 30.0)), int(floor(p.y / 30.0)))
			var v := rng.randi() % 2
			if not blocos.has(chave): blocos[chave] = [[], []]
			blocos[chave][v].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.5)), _no_chao(p.x, p.y, 0.4)))
	var mancha := FastNoiseLite.new(); mancha.seed = 7; mancha.frequency = 0.035
	var fino := 2.6 if Settings.quality == "baixo" else 2.2
	for gz in range(Z0, Z0 + PROF, 2):
		for gx in range(X0, X0 + LARG, 2):
			if mancha.get_noise_2d(gx, gz) < 0.18: continue
			var p := Vector2(gx + rng.randf() * fino, gz + rng.randf() * fino)
			var d := dist_trilha(p)
			if d < ANDAVEL + 0.5 or d > ANDAVEL + 9.0 or absf(p.y - RIO_Z) < 5.0: continue
			if rng.randf() > (0.4 if Settings.quality == "baixo" else 0.55): continue
			var chave := Vector2i(int(floor(p.x / 30.0)), int(floor(p.y / 30.0)))
			var v := rng.randi() % 2
			if not blocos.has(chave): blocos[chave] = [[], []]
			blocos[chave][v].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), _no_chao(p.x, p.y, 0.4)))
	var malhas := []
	for nome in ["arvore_longe", "arvore_longe_b"]:
		var n: Node3D = _cena(PECAS % nome).instantiate(); Materiais.aplicar(n)
		malhas.append((n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh); n.free()
	for chave in blocos:
		for v in 2:
			var lista: Array = blocos[chave][v]
			if lista.is_empty(): continue
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malhas[v]
			mm.instance_count = lista.size()
			# a distância de visibilidade conta a partir da origem do nó: cada bloco fica no seu centro
			var centro := Vector3((chave.x + 0.5) * 30.0, 0.0, (chave.y + 0.5) * 30.0)
			for i in lista.size(): mm.set_instance_transform(i, (lista[i] as Transform3D).translated(-centro))
			var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.position = centro
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 66.0 if Settings.quality == "baixo" else 85.0; mmi.visibility_range_end_margin = 10.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(mmi)

## Pedras, arbustos secos, troncos caídos e as peças da referência (árvore entalhada, cruz com trapos, crânio).
func _detalhes() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 45
	# composição da referência logo no começo: árvore entalhada à esquerda, cruz e crânio à direita da trilha
	colocar("arvore_entalhada", _no_chao(-5.5, -23, 0.4), 70, "tronco", 1.0, 70.0)
	colocar("cruz_trapos", _no_chao(8.0, -25.5, 0.5), -20, "caixa", 1.0, 50.0)
	colocar("rocha_b", _no_chao(8.6, -23.2, 0.5), 30, "caixa", 0.6)
	colocar("cranio", _no_chao(8.3, -23.0, -0.62), -40, "", 1.3, 30.0)
	colocar("rocha_b", _no_chao(-3.8, -15.5, 0.4), 80, "caixa", 0.8)
	colocar("rocha", _no_chao(-2.8, -18.0, 0.3), 10, "caixa", 0.9)
	# desvio oeste: cruz e crânios no fim (lugar sem saída)
	colocar("cruz_trapos", _no_chao(-44, -62, 0.5), 60, "caixa", 1.2, 50.0)
	for k in 4: colocar("cranio", _no_chao(-42.5 + rng.randf_range(-2, 2), -60 + rng.randf_range(-2, 2), 0.0), rng.randf() * 360, "", 1.2, 30.0)
	colocar("tronco_caido", _no_chao(24, -41, 0.2), 70, "caixa", 1.0)   # fim do desvio sem saída
	colocar("tronco_caido", _no_chao(-9, -36, 0.2), 20, "caixa", 0.9)
	# pedras e arbustos ao longo das trilhas
	var arbustos: Array = [[], []]
	for t in TRILHAS:
		for i in t.size() - 1:
			var a: Vector2 = t[i]; var b: Vector2 = t[i + 1]
			var dir := (b - a).normalized(); var lado := Vector2(-dir.y, dir.x)
			for k in int(a.distance_to(b) / 4.0):
				var base := a.lerp(b, rng.randf())
				var p := base + lado * (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(3.0, 8.0)
				if dist_trilha(p) < 2.8 or absf(p.y - RIO_Z) < 5.5: continue
				if rng.randf() < 0.35:
					var nome: String = ["rocha", "rocha_b", "rocha_c"][rng.randi() % 3]
					colocar(nome, _no_chao(p.x, p.y, 0.35), rng.randf() * 360, "caixa" if nome != "rocha_c" else "", rng.randf_range(0.6, 1.2), 45.0)
				else:
					arbustos[rng.randi() % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.6)), _no_chao(p.x, p.y, 0.05)))
	var nomes := ["arbusto_seco", "arbusto_seco_b"]
	for v in 2:
		var n: Node3D = _cena(PECAS % nomes[v]).instantiate(); Materiais.aplicar(n)
		var malha: Mesh = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; n.free()
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha
		mm.instance_count = arbustos[v].size()
		for i in arbustos[v].size(): mm.set_instance_transform(i, arbustos[v][i])
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)

## Placa de madeira (poste + tábua) que se pode usar (interagir).
func _placa(pos: Vector3, rot: float, titulo: String) -> StaticBody3D:
	var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO
	c.set_meta("titulo", titulo); c.add_to_group("interagiveis")
	add_child(c); c.position = _no_chao(pos.x, pos.z, 0.1); c.rotation_degrees.y = rot
	var st := SurfaceTool.new(); var malha := ArrayMesh.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pc in [[Vector3(0, 1.0, 0), Vector3(0.14, 2.0, 0.14)], [Vector3(0.35, 1.65, 0.08), Vector3(1.2, 0.32, 0.05)]]:
		var b := BoxMesh.new(); b.size = pc[1]; st.append_from(b, 0, Transform3D(Basis(Vector3.BACK, deg_to_rad(-6)), pc[0]))
	st.set_material(Materiais.pegar("Madeira")); st.commit(malha)
	var mi := MeshInstance3D.new(); mi.mesh = malha; c.add_child(mi)
	var f := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.3, 2.0, 0.3); f.shape = bx; f.position.y = 1.0; c.add_child(f)
	return c

# ------------------------------------------------------------------ AMBIENTE
func _ambiente() -> void:
	ambiente = WorldEnvironment.new(); var e := Environment.new(); ambiente.environment = e; add_child(ambiente)
	var ceu := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/ceu_noite.gdshader")
	var lua := Vector3(0.1, 0.5, -0.86).normalized()
	sm.set_shader_parameter("lua_dir", lua); ceu.sky_material = sm
	e.background_mode = Environment.BG_SKY; e.sky = ceu
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.055, 0.06, 0.065); e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.1; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.075, 0.08, 0.088); e.fog_density = 0.007; e.fog_sky_affect = 0.35
	e.fog_height = 0.3; e.fog_height_density = 1.1                       # neblina baixa no chão
	e.adjustment_enabled = true; e.adjustment_saturation = 0.75; e.adjustment_contrast = 1.18
	e.glow_enabled = Settings.quality != "baixo"; e.glow_intensity = 0.5; e.glow_hdr_threshold = 1.4
	sol = DirectionalLight3D.new(); sol.name = "Lua"; add_child(sol)
	sol.look_at_from_position(Vector3.ZERO, -lua)
	sol.light_color = Color(0.72, 0.76, 0.86); sol.light_energy = 0.55
	sol.shadow_enabled = true; sol.directional_shadow_max_distance = Settings.sombra_dist(40.0); sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

## Neblina baixa que se arrasta (manchas grandes e transparentes ao longo da trilha).
func _neblina() -> void:
	var q := QuadMesh.new(); q.size = Vector2(10, 2.4)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true; m.albedo_color = Color(0.5, 0.53, 0.58, 0.1); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.proximity_fade_enabled = true; m.proximity_fade_distance = 0.7
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	tx.gradient = Gradient.new(); tx.gradient.set_color(0, Color(1, 1, 1, 1)); tx.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = tx; q.material = m
	var pts := [Vector2(0, -10), Vector2(3, -30), Vector2(-5, -55), Vector2(-4, -75), Vector2(1, -92), Vector2(5, -122), Vector2(1, -150), Vector2(0, -175), Vector2(-25, -60), Vector2(30, -122)]
	for p in pts:
		var g := GPUParticles3D.new(); g.amount = int(8 * Settings.particle_scale()) + 3; g.lifetime = 14.0; g.preprocess = 14.0
		g.position = _no_chao(p.x, p.y, -0.9)   # meio da mancha um pouco acima do chão
		g.visibility_aabb = AABB(Vector3(-16, -2, -16), Vector3(32, 6, 32))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(9, 0.15, 9)
		pm.direction = Vector3(1, 0, 0.3); pm.spread = 30.0; pm.initial_velocity_min = 0.15; pm.initial_velocity_max = 0.4
		pm.gravity = Vector3.ZERO; pm.scale_min = 0.8; pm.scale_max = 1.5
		var gr := Gradient.new()   # surge, fica e some (os pontos definidos de uma vez: add_point reordena os índices)
		gr.offsets = PackedFloat32Array([0.0, 0.3, 1.0]); gr.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
		var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt
		g.process_material = pm; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)

# ------------------------------------------------------------------ INIMIGOS (Prompt 3.2)
func _criaturas() -> void:
	for c in CRIATURAS:
		var v: Vector2 = c[1]
		var y := altura(v.x, v.y) + 0.1 if c[0] != "troll" else 0.5      # o troll fica em cima da ponte
		var cr := Criatura.new(c[0], Vector3(v.x, y, v.y), randf() * TAU if c[0] != "troll" else 0.0, c[2])
		cr.heroi = heroi; add_child(cr); criaturas.append(cr)
		if c[0] == "druida":
			druida = cr; cr.casa_yaw = 0.0; cr.morreu.connect(func(_c): _druida_vencido())

## Herói caiu: volta ao último ponto seguro; os inimigos vivos se curam e voltam para casa (os mortos continuam mortos).
func _heroi_caiu() -> void:
	Events.toast.emit("Você caiu... voltando em 3 segundos.", "aviso")
	get_tree().create_timer(3.0, false).timeout.connect(func():
		if not is_instance_valid(heroi): return
		for cr in criaturas: (cr as Criatura).reiniciar()
		heroi.spawn(volta, 0.0))

## Barra de vida do chefe/mini-chefe em luta (topo da tela).
func _barra_do_chefe(camada: CanvasLayer) -> void:
	barra_chefe = VBoxContainer.new(); barra_chefe.visible = false
	barra_chefe.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); barra_chefe.custom_minimum_size = Vector2(520, 0)
	barra_chefe.position = Vector2(-260, 78)   # abaixo dos avisos; barra_chefe.add_theme_constant_override("separation", 4)
	_barra_nome = Label.new(); _barra_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_barra_nome.add_theme_font_size_override("font_size", 22); _barra_nome.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	_barra_nome.add_theme_color_override("font_outline_color", Color.BLACK); _barra_nome.add_theme_constant_override("outline_size", 6)
	barra_chefe.add_child(_barra_nome)
	_barra_vida = ProgressBar.new(); _barra_vida.show_percentage = false; _barra_vida.custom_minimum_size = Vector2(520, 14)
	var fundo := StyleBoxFlat.new(); fundo.bg_color = Color(0.08, 0.06, 0.06, 0.85); fundo.set_border_width_all(1); fundo.border_color = Color(0.5, 0.42, 0.3)
	var cheio := StyleBoxFlat.new(); cheio.bg_color = Color(0.55, 0.1, 0.08)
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
	Audio.modo_luta(chefe != null and chefe.tipo in ["druida", "troll", "rainha"])
	if chefe:
		_barra_nome.text = chefe.nome; _barra_vida.max_value = chefe.dados.vida; _barra_vida.value = chefe.vida

## Druida vencido: a floresta fica livre (missão concluída) e aparece a placa de volta na clareira.
func _druida_vencido() -> void:
	Missoes.concluir("floresta")
	for c in criaturas:   # os duendes que ele chamou fogem
		var cr := c as Criatura
		if cr.estado != "morto" and cr.global_position.distance_to(druida.global_position) < 25.0 and cr != druida: cr._morrer()
	placa_fim = _placa(Vector3(5.5, 0, -170), 160.0, "Voltar ao vilarejo")
	get_tree().create_timer(2.5, false).timeout.connect(func():
		Events.toast.emit("Lira: Você conseguiu! A maldição do Druida se quebrou. Vamos voltar ao vilarejo.", "aviso"))

## Um ponto ~9 m adiante na trilha principal (a fada mostra o caminho).
func ponto_adiante(pos: Vector3) -> Vector3:
	var t: Array = TRILHAS[0]
	var p := Vector2(pos.x, pos.z)
	var bi := 0; var bd := INF
	for i in t.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, t[i], t[i + 1])
		if q.distance_to(p) < bd: bd = q.distance_to(p); bi = i
	var cur: Vector2 = Geometry2D.get_closest_point_to_segment(p, t[bi], t[bi + 1])
	var resta := 9.0; var i := bi
	while i < t.size() - 1:
		var prox: Vector2 = t[i + 1]
		var seg := cur.distance_to(prox)
		if seg >= resta: cur = cur + (prox - cur).normalized() * resta; break
		resta -= seg; cur = prox; i += 1
	return Vector3(cur.x, altura(cur.x, cur.y), cur.y)

## O que a fada diz em cada parte da floresta.
func dica(pos: Vector3) -> Array:
	var z := pos.z
	if Missoes.de("floresta") == "concluida":
		return ["A floresta respira de novo... Obrigada! Volte ao vilarejo: o Irmão Bento precisa saber."]
	if z > -30.0: return ["Sou Lira. A floresta é perigosa à noite... fique na trilha, eu ilumino o caminho.",
		"Se você parar e ficar perdido, eu voo na frente e mostro por onde seguir."]
	if z > -82.0: return ["Duendes! Andam em bando: se acordar um, acorda todos.", "Lute com as costas livres e esquive quando eles erguerem a arma."]
	if z > -104.0: return ["O troll guarda a ponte. É forte e lento: espere o golpe passar e ataque depois.", "Não dá para atravessar o riacho de outro jeito."]
	if z > -160.0: return ["Cuidado com o gigante que ronda aqui. Ele não pode ser vencido!", "Se ele vir você, corra para o norte até ele desistir.",
		"O ninho das aranhas fica a leste. A rainha chama as filhas quando se machuca."]
	return ["O Druida está logo à frente. Sinto a magia escura dele daqui..."]

# ------------------------------------------------------------------ JOGO
func _physics_process(_dt: float) -> void:
	if heroi == null or heroi.morto: return
	_atualizar_barra()
	for pv in PONTOS_VOLTA:
		if heroi.global_position.z < pv[0] and (pv[1] as Vector3).z < volta.z: volta = pv[1]
	# não sai da rede de trilhas (a mata fechada e os barrancos seguram)
	var p := Vector2(heroi.global_position.x, heroi.global_position.z)
	var mp := mais_perto(p)
	var q: Vector2 = mp[0]; var r: float = mp[1]
	if p.distance_to(q) > r:
		var n := q + (p - q).normalized() * r
		heroi.global_position.x = n.x; heroi.global_position.z = n.y
	# o riacho só se atravessa pela ponte
	if absf(heroi.global_position.z - RIO_Z) < 6.5 and absf(heroi.global_position.x - PONTE.x) > 1.0:
		heroi.global_position.x = PONTE.x + clampf(heroi.global_position.x - PONTE.x, -1.0, 1.0)
	# interação (placa de volta)
	if conversa.ocupada() or Cinematica.ativa != null: conversa.mostrar_dica(""); return
	var perto: Node3D = null
	for n2 in get_tree().get_nodes_in_group("interagiveis"):
		if n2 == fada: continue
		if (n2 as Node3D).global_position.distance_to(heroi.global_position) < 2.4: perto = n2
	# a fada só oferece conversa com o herói parado (senão a dica ficaria sempre na tela)
	var em_luta := criaturas.any(func(c): return (c as Criatura).estado == "luta")
	if perto == null and fada and not em_luta and Vector2(heroi.velocity.x, heroi.velocity.z).length() < 0.2 and fada.global_position.distance_to(heroi.global_position) < 3.0:
		perto = fada
	_perto = perto
	conversa.mostrar_dica(String(perto.get_meta("titulo", "")) if perto else "")
	if perto == fada and Input.is_action_just_pressed("interact"):
		conversa.falar("Lira, a fada", dica(heroi.global_position)); return
	if (perto == placa_volta or (placa_fim and perto == placa_fim)) and Input.is_action_just_pressed("interact"):
		var main := get_parent()
		if main and main.has_method("iniciar_vilarejo"): main.iniciar_vilarejo.call_deferred(heroi.nome_heroi, Missoes.clima_vilarejo(), "norte")
