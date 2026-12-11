class_name Interior
extends Node3D
## Interiores do vilarejo explorável (pedido do autor, depois do Bloco 7). Cada construção com porta ganha um interior
## montado à parte, longe do vilarejo (que fica escondido e parado enquanto o herói está dentro): só o cômodo é desenhado.
## Referências: `referencias/interior_taverna.jpg`, `interior_igreja.jpg`, `interior_casas.jpg`.

const PROPS := "res://assets/props/%s/%s.gltf"
const PECAS_CABANA := "res://assets/cenario/cabana/%s.glb"

var tipo := ""
var clima := "dia"
var entrada := Vector3.ZERO      # onde o herói aparece ao entrar (local)
var entrada_yaw := 0.0
var saida: Node3D                # porta por dentro (interagir = sair)
var ambiente: Environment
var lugares: Array = []          # [posição local, yaw] para moradores que estão aqui dentro
var _fogo: Array = []            # luzes que tremem (lareira, velas)
var _cache := {}

func _init(tipo_: String, clima_: String) -> void:
	tipo = tipo_; clima = clima_; name = "Interior_" + tipo

func _ready() -> void:
	match tipo:
		"taverna": _taverna()
		"igreja": _igreja()
		_:
			if tipo.begins_with("casa_"): _casa()
	_ambiente()

func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _fogo.size():
		var l: OmniLight3D = _fogo[i]
		var b: float = l.get_meta("base")
		l.light_energy = b * (0.85 + 0.1 * sin(t * (9.0 + i * 1.3)) + 0.05 * sin(t * (23.0 + i * 3.1)))

# ------------------------------------------------------------------ PEÇAS
func bloco(centro: Vector3, tam: Vector3, mat: Material, colide := true, sombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = tam; mi.mesh = b
	mi.material_override = mat; mi.position = centro
	if not sombra: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if colide:
		var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; c.position = centro
		var f := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = tam; f.shape = s; c.add_child(f); add_child(c)
	return mi

## Muitas caixas iguais (balaústres, degraus, velas...) num só desenho.
func varias(tam: Vector3, mat: Material, posicoes: Array, sombra := false, rot := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new(); b.size = tam; mm.mesh = b; mm.instance_count = posicoes.size()
	for i in posicoes.size(): mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rot), posicoes[i]))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat
	if not sombra: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

func cilindro(centro: Vector3, raio: float, alt: float, mat: Material, deitado := false, rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = raio; c.bottom_radius = raio; c.height = alt
	c.radial_segments = 10; c.rings = 1; mi.mesh = c; mi.material_override = mat; mi.position = centro
	if deitado: mi.rotation = Vector3(0, rot, PI / 2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

func _cena(caminho: String) -> PackedScene:
	if not _cache.has(caminho): _cache[caminho] = load(caminho)
	return _cache[caminho]

## Objeto pronto: do Poly Haven (prop) ou peça da cabana. colide = caixa de colisão pelo tamanho.
func objeto(nome: String, pos: Vector3, rot_graus := 0.0, escala := 1.0, colide := false, prop := true, sombra := true) -> Node3D:
	var n: Node3D = _cena(PROPS % [nome, nome] if prop else PECAS_CABANA % nome).instantiate()
	n.position = pos; n.rotation.y = deg_to_rad(rot_graus); n.scale = Vector3.ONE * escala
	add_child(n)
	if not prop: Materiais.aplicar(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if not sombra: (mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if colide:
			var m := mi as MeshInstance3D
			var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.collision_mask = 0; m.add_child(corpo)
			var bb := m.get_aabb(); var bs := BoxShape3D.new(); bs.size = bb.size
			var f := CollisionShape3D.new(); f.shape = bs; f.position = bb.get_center(); corpo.add_child(f)
	return n

func luz(pos: Vector3, cor: Color, energia: float, alcance: float, sombra := false, treme := false) -> OmniLight3D:
	var o := OmniLight3D.new(); o.position = pos; o.light_color = cor; o.light_energy = energia; o.omni_range = alcance
	o.shadow_enabled = sombra and Settings.quality != "baixo"; o.omni_attenuation = 1.2
	add_child(o)
	if treme: o.set_meta("base", energia); _fogo.append(o)
	return o

func cor(c: Color, brilho := 0.0, rugoso := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rugoso
	if brilho > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = brilho
	return m

## Grade de chumbo em losango por cima do vidro + moldura de madeira (janela medieval).
func vidraca(centro: Vector3, normal: Vector3, tam: Vector2) -> void:
	var lado := Vector3(normal.z, 0, -normal.x)   # direção horizontal da janela (base com orientação certa)
	var chumbo := cor(Color(0.08, 0.07, 0.06), 0.0, 0.6)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var bx := BoxMesh.new(); bx.size = Vector3(0.025, 1.0, 0.02); bx.material = chumbo; mm.mesh = bx
	var passo := 0.26; var k := 0.7   # inclinação dos fios (x = off + k·y)
	var base := Basis(lado, Vector3.UP, normal)
	var ts: Array[Transform3D] = []
	var hx := tam.x / 2.0; var hy := tam.y / 2.0
	for sk: float in [k, -k]:
		var off := -hx - absf(sk) * hy
		while off < hx + absf(sk) * hy:
			var y0 := (-hx - off) / sk; var y1 := (hx - off) / sk
			var ya := maxf(minf(y0, y1), -hy); var yb := minf(maxf(y0, y1), hy)
			if yb - ya > 0.04:
				var ym := (ya + yb) / 2.0
				var comp := (yb - ya) * sqrt(1.0 + sk * sk)
				var t := Transform3D(Basis(Vector3(0, 0, 1), -atan(sk)).scaled(Vector3(1, comp, 1)), Vector3(off + sk * ym, ym, 0))
				ts.append(Transform3D(base, centro) * t)
			off += passo
	mm.instance_count = ts.size()
	for i in ts.size(): mm.set_instance_transform(i, ts[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var madeira := Materiais.pegar("Madeira")
	for s in [-1.0, 1.0]:
		bloco(centro + lado * s * (tam.x / 2 + 0.05), (lado.abs() * 0.12 + Vector3(0, tam.y + 0.2, 0) + normal.abs() * 0.12), madeira, false, false)
		bloco(centro + Vector3(0, s * (tam.y / 2 + 0.05), 0), (lado.abs() * (tam.x + 0.2) + Vector3(0, 0.12, 0) + normal.abs() * 0.12), madeira, false, false)
	bloco(centro, lado.abs() * 0.06 + Vector3(0, tam.y, 0) + normal.abs() * 0.07, madeira, false, false)

## Luz do dia entrando pela janela: um holofote suave inclinado para o chão (sem sombra no Baixo).
func raio_de_sol(pos: Vector3, dir: Vector3) -> void:
	var sp := SpotLight3D.new(); sp.position = pos; add_child(sp)
	sp.look_at(to_global(pos + dir), Vector3.UP)
	sp.light_color = Color(1.0, 0.88, 0.68); sp.light_energy = 2.2; sp.spot_range = 7.0; sp.spot_angle = 24.0
	sp.spot_attenuation = 0.8; sp.shadow_enabled = Settings.quality != "baixo"

## Ponto de interação (porta de saída, quadro...). Fica no grupo "interagiveis" com o título.
## Liga/desliga a colisão das paredes CSG (igreja). As outras colisões saem sozinhas quando o interior fica
## desativado (process_mode), mas a do CSG continua no mundo: como todos os interiores ficam no mesmo lugar, a igreja
## deixava paredes invisíveis dentro das casas e da taverna.
func ativar_colisao(sim: bool) -> void:
	for c in find_children("*", "CSGShape3D", true, false):
		var cs := c as CSGShape3D
		if cs.is_root_shape() and (cs.use_collision or cs.has_meta("_colide")):
			cs.set_meta("_colide", true); cs.use_collision = sim

func marca(pos: Vector3, titulo: String) -> Node3D:
	var n := Node3D.new(); n.position = pos; n.set_meta("titulo", titulo); add_child(n); n.add_to_group("interagiveis")
	return n

## Fogo da lareira: chamas (partículas que brilham) e luz que treme.
func fogo(pos: Vector3, largura := 1.0) -> void:
	var p := CPUParticles3D.new(); p.position = pos; p.amount = 26; p.lifetime = 0.7
	var q := QuadMesh.new(); q.size = Vector2(0.35, 0.5); p.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.6); tx.fill_to = Vector2(0.5, 0.0)
	tx.gradient = Gradient.new(); tx.gradient.set_color(0, Color(1, 1, 1, 1)); tx.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = tx; q.material = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(largura * 0.4, 0.05, 0.15)
	p.direction = Vector3.UP; p.spread = 10.0; p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.3; p.initial_velocity_max = 0.7; p.scale_amount_min = 0.6; p.scale_amount_max = 1.3
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.75, 0.3, 0.9), Color(1.0, 0.45, 0.1, 0.7), Color(0.6, 0.1, 0.02, 0.0)])
	p.color_ramp = g; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	luz(pos + Vector3(0, 0.6, 0), Color(1.0, 0.55, 0.22), 3.2, 11.0, true, true)

## Vela acesa (pavio que brilha); `com_luz` acende uma luzinha (poucas, para não pesar).
func vela(pos: Vector3, alt := 0.18, com_luz := false) -> void:
	cilindro(pos + Vector3(0, alt / 2, 0), 0.025, alt, cor(Color(0.92, 0.86, 0.72)))
	var ch := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.018; s.height = 0.05; ch.mesh = s
	ch.material_override = cor(Color(1.0, 0.7, 0.3), 6.0); ch.position = pos + Vector3(0, alt + 0.025, 0)
	ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ch)
	if com_luz: luz(pos + Vector3(0, alt + 0.15, 0), Color(1.0, 0.65, 0.3), 0.8, 3.5, false, true)

## Lustre de ferro em roda com velas, pendurado por correntes (como na referência).
func lustre(pos: Vector3, raio := 0.75, teto := 7.0) -> void:
	var ferro := Materiais.pegar("Ferro")
	var aro := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = raio - 0.05; t.outer_radius = raio + 0.05
	t.rings = 24; t.ring_segments = 6; aro.mesh = t; aro.material_override = ferro; aro.position = pos
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(aro)
	for k in 3:
		var a := TAU * k / 3.0
		var de := pos + Vector3(cos(a) * raio, 0, sin(a) * raio)
		var corrente := cilindro((de + pos + Vector3(0, 1.0, 0)) / 2, 0.012, de.distance_to(pos + Vector3(0, 1.0, 0)), ferro)
		corrente.look_at_from_position(corrente.position, pos + Vector3(0, 1.0, 0), Vector3.FORWARD); corrente.rotate_object_local(Vector3.RIGHT, PI / 2)
	cilindro(pos + Vector3(0, (1.0 + teto - pos.y) / 2, 0), 0.015, teto - pos.y - 1.0, ferro)
	for k in 8:
		var a := TAU * k / 8.0
		vela(pos + Vector3(cos(a) * raio, 0.04, sin(a) * raio), 0.14)
	luz(pos + Vector3(0, -0.2, 0), Color(1.0, 0.68, 0.36), 2.0, 9.0, false, true)

## Coisa pendurada (presunto, maço de ervas, alho): forma alongada presa por um barbante.
func pendurado(topo: Vector3, comp: float, raio: float, c: Color) -> void:
	var mi := MeshInstance3D.new(); var cp := CapsuleMesh.new(); cp.radius = raio; cp.height = comp; mi.mesh = cp
	mi.material_override = cor(c); mi.position = topo - Vector3(0, 0.18 + comp / 2, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	cilindro(topo - Vector3(0, 0.09, 0), 0.006, 0.18, cor(Color(0.5, 0.42, 0.3)))

## Estandarte de pano (vermelho e dourado), preso numa vara.
func estandarte(pos: Vector3, normal: Vector3, c: Color, alt := 2.0) -> void:
	var m := StandardMaterial3D.new(); m.normal_enabled = true; m.normal_texture = load("res://assets/texturas/rough_linen/rough_linen_nor.jpg"); m.uv1_scale = Vector3(2, 4, 1)
	m.albedo_color = c; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 1.0
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.9, alt); mi.mesh = q; mi.material_override = m
	add_child(mi); mi.position = pos; mi.rotation.y = atan2(normal.x, normal.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var faixa := MeshInstance3D.new(); var qf := QuadMesh.new(); qf.size = Vector2(0.9, 0.14); faixa.mesh = qf
	faixa.material_override = cor(Color(0.75, 0.58, 0.22)); add_child(faixa)
	faixa.position = pos + normal * 0.01 + Vector3(0, -alt * 0.32, 0); faixa.rotation.y = atan2(normal.x, normal.z)
	var lado := normal.cross(Vector3.UP).normalized()
	var vara := cilindro(pos + Vector3(0, alt / 2 + 0.05, 0), 0.025, 1.1, Materiais.pegar("Madeira"))
	vara.rotation = Vector3.ZERO; vara.look_at_from_position(vara.position, vara.position + lado, Vector3.UP); vara.rotate_object_local(Vector3.RIGHT, PI / 2)

# ------------------------------------------------------------------ TAVERNA
## Salão alto de pedra e madeira (14 × 12 m): mezanino em L com escada à esquerda, balcão com prateleiras de garrafas
## e barris embaixo do mezanino, lareira grande de pedra à direita, mesas compridas com bancos, dois lustres de velas.
const TAV := Vector2(7.0, 6.0)        # meia largura (x) e meia profundidade (z)
const TAV_H := 7.0                    # altura das paredes
const MEZ_Y := 3.2                    # piso do mezanino

func _taverna() -> void:
	var pedra := Materiais.triplanar("Pedra", 2.4)
	var madeira := Materiais.triplanar("Madeira", 1.6)
	var tabua := Materiais.triplanar("Tabua", 2.0)
	var escura := Materiais.triplanar("TabuaEscura", 1.8)
	var reboco := Materiais.triplanar("Reboco", 2.5)
	var W := TAV.x; var D := TAV.y; var H := TAV_H
	# piso, paredes (porta na frente em x = 4.5) e teto em duas águas com tesouras
	bloco(Vector3(0, -0.15, 0), Vector3(W * 2, 0.3, D * 2), tabua)
	bloco(Vector3(-W - 0.2, H / 2, 0), Vector3(0.4, H, D * 2 + 0.8), pedra)
	bloco(Vector3(W + 0.2, H / 2, 0), Vector3(0.4, H, D * 2 + 0.8), pedra)
	bloco(Vector3(0, H / 2, -D - 0.2), Vector3(W * 2, H, 0.4), pedra)
	var px := 4.5; var pl := 1.5; var ph := 2.5
	bloco(Vector3((-W + px - pl / 2) / 2, H / 2, D + 0.2), Vector3(px - pl / 2 + W, H, 0.4), pedra)
	bloco(Vector3((W + px + pl / 2) / 2, H / 2, D + 0.2), Vector3(W - px - pl / 2, H, 0.4), pedra)
	bloco(Vector3(px, (H + ph) / 2, D + 0.2), Vector3(pl, H - ph, 0.4), pedra)
	objeto("porta_velha", Vector3(px, 0, D + 0.05), 180, 1.0, false, false)
	bloco(Vector3(px, ph + 0.1, D - 0.02), Vector3(pl + 0.3, 0.2, 0.25), madeira, false)   # verga
	saida = marca(Vector3(px, 1.0, D - 0.3), "Sair da taverna")
	entrada = Vector3(px, 0.1, D - 1.4); entrada_yaw = 0.0
	var cume := H + 2.6
	var inc := atan2(cume - H, W)
	for s in [-1.0, 1.0]:
		var tel := bloco(Vector3(s * W / 2, (H + cume) / 2 + 0.1, 0), Vector3(sqrt(W * W + (cume - H) * (cume - H)) + 0.3, 0.2, D * 2 + 0.8), escura, false)
		tel.rotation.z = -s * inc
	for s in [-1.0, 1.0]:   # oitões (triângulo de pedra na frente e no fundo)
		var mi := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(W * 2, cume - H, 0.4); mi.mesh = pm
		mi.material_override = pedra; mi.position = Vector3(0, H + (cume - H) / 2, s * (D + 0.2)); add_child(mi)
	for z in [-4.0, 0.0, 4.0]:   # tesouras do telhado
		bloco(Vector3(0, H - 0.3, z), Vector3(W * 2, 0.32, 0.3), madeira, false)
		bloco(Vector3(0, (H + cume) / 2 - 0.15, z), Vector3(0.26, cume - H, 0.26), madeira, false)
		for s in [-1.0, 1.0]:
			var e := bloco(Vector3(s * W / 2, (H + cume) / 2 - 0.25, z), Vector3(sqrt(W * W + (cume - H) * (cume - H)), 0.24, 0.24), madeira, false)
			e.rotation.z = -s * inc
	# pilares de madeira nas paredes e reboco claro na parte alta do fundo (como na referência)
	for x in [-W + 0.15, W - 0.15]:
		for z in [-D + 0.15, -2.0, 2.0, D - 0.15]:
			bloco(Vector3(x, H / 2, z), Vector3(0.3, H, 0.3), madeira, false)
	bloco(Vector3(-2.5, MEZ_Y + 1.9, -D + 0.02), Vector3(9.0, 3.0, 0.06), reboco, false)
	for x in [-6.6, -4.0, -1.0, 2.0]: bloco(Vector3(x, MEZ_Y + 1.9, -D + 0.08), Vector3(0.22, 3.0, 0.1), madeira, false)
	bloco(Vector3(-2.5, MEZ_Y + 3.45, -D + 0.08), Vector3(9.0, 0.22, 0.12), madeira, false)
	# janelas (vidro que acompanha a hora do dia): duas na frente, duas na direita, uma alta no fundo e no mezanino
	var vid := cor(Color(0.78, 0.8, 0.7), 0.75) if clima in ["dia", "amanhecer"] else (cor(Color(0.9, 0.55, 0.32), 0.7) if clima == "entardecer" else cor(Color(0.1, 0.13, 0.24), 0.5))
	for x in [-4.5, -0.5]:
		bloco(Vector3(x, 2.0, D - 0.01), Vector3(1.0, 1.4, 0.06), vid, false, false)
		vidraca(Vector3(x, 2.0, D - 0.05), Vector3(0, 0, -1), Vector2(1.0, 1.4))
		bloco(Vector3(x, 1.25, D - 0.1), Vector3(1.3, 0.12, 0.25), madeira, false)
		if clima in ["dia", "amanhecer", "entardecer"]: raio_de_sol(Vector3(x, 2.0, D - 0.2), Vector3(0.25, -0.55, -1.0))
	for z in [3.8, -4.4]:
		bloco(Vector3(W - 0.01, 4.4, z), Vector3(0.06, 1.5, 1.0), vid, false, false)
		vidraca(Vector3(W - 0.05, 4.4, z), Vector3(-1, 0, 0), Vector2(1.0, 1.5))
	# ---- mezanino em L (fundo e esquerda), pilares, guarda-corpo e escada
	bloco(Vector3(-2.5, MEZ_Y + 0.12, -D + 1.4), Vector3(9.0, 0.25, 2.8), escura)        # fundo: x -7..2, z -6..-3.2
	bloco(Vector3(-W + 1.2, MEZ_Y + 0.12, -1.35), Vector3(2.4, 0.25, 3.7), escura)      # esquerda: x -7..-4.6, z -3.2..0.5
	for x in [-6.0, -3.0, 0.0]: bloco(Vector3(x, MEZ_Y - 0.1, -D + 1.4), Vector3(0.22, 0.22, 2.8), madeira, false)   # barrotes
	for p in [Vector2(2.0, -3.2), Vector2(-4.6, -3.2), Vector2(-4.6, 0.5)]:
		bloco(Vector3(p.x, MEZ_Y / 2, p.y), Vector3(0.3, MEZ_Y, 0.3), madeira)
	var bal: Array = []
	var trilhos := [[Vector2(-4.6, -3.2), Vector2(2.0, -3.2)], [Vector2(2.0, -3.2), Vector2(2.0, -6.0)],
		[Vector2(-4.6, -3.2), Vector2(-4.6, 0.5)], [Vector2(-5.4, 0.5), Vector2(-4.6, 0.5)]]
	for tr in trilhos:
		var a: Vector2 = tr[0]; var b: Vector2 = tr[1]; var n := int(a.distance_to(b) / 0.35)
		for i in n + 1:
			var q := a.lerp(b, float(i) / maxf(1, n)); bal.append(Vector3(q.x, MEZ_Y + 0.75, q.y))
		var meio := (a + b) / 2; var comp := a.distance_to(b)
		bloco(Vector3(meio.x, MEZ_Y + 1.2, meio.y), Vector3(comp + 0.1 if absf(a.y - b.y) < 0.01 else 0.12, 0.1, 0.12 if absf(a.y - b.y) < 0.01 else comp + 0.1), madeira, true, false)
	varias(Vector3(0.07, 0.9, 0.07), madeira, bal)
	# escada encostada na parede esquerda, subindo para o fundo (de z 5.3 a z 0.6)
	var nd := 16; var z0 := 5.3; var z1 := 0.6; var ex := -W + 0.75
	var degraus: Array = []
	for i in nd:
		var zz := z0 - (z0 - z1) * (i + 0.5) / nd; var yy := MEZ_Y * (i + 1) / nd
		degraus.append(Vector3(ex, yy - 0.06, zz))
	varias(Vector3(1.4, 0.12, (z0 - z1) / nd + 0.04), escura, degraus, true)
	var rampa := StaticBody3D.new(); rampa.collision_layer = Camadas.MUNDO; rampa.collision_mask = 0
	var rf := CollisionShape3D.new(); var rs := BoxShape3D.new(); var comp_r := sqrt(pow(z0 - z1, 2) + MEZ_Y * MEZ_Y)
	rs.size = Vector3(1.4, 0.1, comp_r); rf.shape = rs; rampa.add_child(rf)
	rampa.position = Vector3(ex, MEZ_Y / 2 - 0.02, (z0 + z1) / 2); rampa.rotation.x = atan2(MEZ_Y, z0 - z1); add_child(rampa)
	bloco(Vector3(ex + 0.72, MEZ_Y / 2, (z0 + z1) / 2), Vector3(0.12, 0.3, comp_r), madeira, false).rotation.x = atan2(MEZ_Y, z0 - z1)   # banzo
	var bal_e: Array = []
	for i in 9:
		var f := float(i) / 8.0; bal_e.append(Vector3(ex + 0.7, MEZ_Y * f + 0.55, z0 - (z0 - z1) * f))
	varias(Vector3(0.06, 0.95, 0.06), madeira, bal_e)
	var cor_e := bloco(Vector3(ex + 0.7, MEZ_Y / 2 + 1.0, (z0 + z1) / 2), Vector3(0.08, 0.08, comp_r), madeira, false, false)
	cor_e.rotation.x = atan2(MEZ_Y, z0 - z1)
	# portas dos quartos no mezanino (fechadas)
	for x in [-5.6, -1.2]:
		objeto("porta_velha", Vector3(x, MEZ_Y + 0.25, -D + 0.12), 0, 1.0, false, false)
	# ---- balcão embaixo do mezanino, prateleiras com garrafas, barris
	bloco(Vector3(-1.5, 0.55, -3.65), Vector3(5.4, 1.1, 0.55), madeira)
	bloco(Vector3(-1.5, 1.14, -3.6), Vector3(5.6, 0.08, 0.75), escura, false)
	for x in [-4.1, -2.4, -0.6, 1.1]: bloco(Vector3(x, 0.55, -3.36), Vector3(0.12, 1.1, 0.06), escura, false, false)
	for x in [-3.6, -2.4, -1.2]:
		objeto("wooden_display_shelves_01", Vector3(x, 0, -D + 0.25), 90, 1.0, false, true, false)
	var garrafas: Array = []; var verde := cor(Color(0.12, 0.22, 0.14), 0.0, 0.25)
	for x in [-3.6, -2.4, -1.2]:
		for nivel in [0.42, 0.82, 1.22]:
			for k in 5:
				garrafas.append(Vector3(x - 0.4 + k * 0.2 + randf_range(-0.03, 0.03), nivel + 0.13, -D + 0.28))
	varias(Vector3(0.07, 0.26, 0.07), verde, garrafas)
	objeto("wine_bottles_01", Vector3(-0.2, 1.18, -3.7), 30, 1.0, false, true, false)
	objeto("jug_01", Vector3(-2.6, 1.18, -3.55), 10, 1.0, false, true, false)
	for p in [Vector3(-6.2, 0, -5.2), Vector3(-6.3, 0, -4.2), Vector3(-5.3, 0, -5.3)]:
		objeto("wine_barrel_01", p, randf() * 90, 1.0, true)
	objeto("wooden_barrels_01", Vector3(1.6, 0, -5.0), -20, 1.0, true)
	for x in [-3.2, -1.6, 0.0]: objeto("wooden_stool_01", Vector3(x, 0, -2.75), randf() * 90, 1.0, true, true, false)
	# presuntos e ervas pendurados embaixo do mezanino, na frente do balcão
	for i in 7:
		var x := -4.0 + i * 0.95
		if i % 3 == 1: pendurado(Vector3(x, MEZ_Y, -3.3), 0.42, 0.12, Color(0.55, 0.28, 0.2))
		else: pendurado(Vector3(x, MEZ_Y, -3.3), 0.28, 0.06, Color(0.35, 0.42, 0.22))
	# ---- lareira grande de pedra na parede direita
	var lx := W - 0.55; var lz := -0.5
	bloco(Vector3(lx, 0.9, lz - 1.25), Vector3(1.1, 1.8, 0.7), pedra)
	bloco(Vector3(lx, 0.9, lz + 1.25), Vector3(1.1, 1.8, 0.7), pedra)
	bloco(Vector3(lx + 0.35, 0.9, lz), Vector3(0.4, 1.8, 1.8), cor(Color(0.04, 0.03, 0.025)), false)
	bloco(Vector3(lx - 0.05, 2.0, lz), Vector3(1.25, 0.4, 3.3), pedra)
	bloco(Vector3(lx - 0.62, 2.25, lz), Vector3(0.35, 0.14, 3.5), madeira, false)        # prateleira (consolo)
	bloco(Vector3(lx + 0.1, (2.2 + H + 1.2) / 2, lz), Vector3(0.9, H + 1.2 - 2.2, 2.6), pedra, false)
	bloco(Vector3(lx - 0.95, 0.06, lz), Vector3(0.9, 0.12, 3.4), Materiais.triplanar("PedraPoco", 1.5))   # base de pedra
	for k in 3: cilindro(Vector3(lx, 0.14 + (k % 2) * 0.12, lz - 0.3 + k * 0.3), 0.08, 1.0, madeira, true, PI / 2 + randf_range(-0.2, 0.2))
	fogo(Vector3(lx, 0.25, lz), 1.0)
	var lenha: Array = []
	for i in 12: lenha.append(Vector3(lx - 0.6, 0.1 + int(i / 4) * 0.17, lz + 2.1 + (i % 4) * 0.17))
	for p in lenha: cilindro(p, 0.08, 0.7, madeira, true, 0.0)
	for k in 4: vela(Vector3(lx - 0.62, 2.32, lz - 1.2 + k * 0.8), 0.16)
	objeto("tapete", Vector3(lx - 2.3, 0.0, lz), 90, 1.0, false, false, false)
	# ---- mesas compridas com bancos, mesa redonda perto do fogo
	var mesas := [[Vector3(-1.2, 0, 2.4), 0.0], [Vector3(2.6, 0, 3.4), 0.0], [Vector3(1.2, 0, -0.6), 0.0]]
	for mz in mesas:
		var c: Vector3 = mz[0]
		bloco(c + Vector3(0, 0.78, 0), Vector3(2.8, 0.08, 0.95), tabua)
		for sx in [-1.2, 1.2]: bloco(c + Vector3(sx, 0.38, 0), Vector3(0.12, 0.74, 0.75), madeira, false)
		bloco(c + Vector3(0, 0.2, 0), Vector3(2.4, 0.08, 0.08), madeira, false, false)
		for sz in [-0.85, 0.85]:
			bloco(c + Vector3(0, 0.45, sz), Vector3(2.7, 0.07, 0.32), tabua, true, false)
			for sx in [-1.1, 1.1]: bloco(c + Vector3(sx, 0.21, sz), Vector3(0.08, 0.42, 0.26), madeira, false, false)
		objeto("jug_01", c + Vector3(randf_range(-0.8, 0.8), 0.82, randf_range(-0.2, 0.2)), randf() * 360, 1.0, false, true, false)
		objeto("wooden_bowl_01", c + Vector3(randf_range(-1.0, -0.3), 0.82, 0.1), 0, 1.0, false, true, false)
		objeto("carved_wooden_plate", c + Vector3(randf_range(0.3, 1.0), 0.82, -0.15), 0, 1.0, false, true, false)
		vela(c + Vector3(0.05, 0.82, 0.05), 0.2)
	objeto("round_wooden_table_01", Vector3(4.4, 0, -3.6), 0, 1.0, true)
	for a in [0.0, 2.2, 4.2]: objeto("wooden_stool_01", Vector3(4.4 + cos(a) * 1.0, 0, -3.6 + sin(a) * 1.0), randf() * 90, 1.0, true, true, false)
	objeto("prato_caneca", Vector3(4.4, 0.75, -3.6), 30, 1.0, false, false, false)
	vela(Vector3(4.6, 0.75, -3.4), 0.18, true)
	# ---- decoração: lustres, estandartes, escudos, quadro de avisos, lanternas
	lustre(Vector3(-1.0, 4.6, 2.0), 0.8, cume - 0.5)
	lustre(Vector3(2.6, 4.9, 0.2), 0.7, cume - 0.3)
	estandarte(Vector3(W - 0.06, 4.6, 1.8), Vector3(-1, 0, 0), Color(0.5, 0.08, 0.06))
	estandarte(Vector3(W - 0.06, 4.6, -2.8), Vector3(-1, 0, 0), Color(0.5, 0.08, 0.06))
	estandarte(Vector3(-W + 0.06, 5.2, 3.0), Vector3(1, 0, 0), Color(0.12, 0.18, 0.4), 1.8)
	objeto("kite_shield", Vector3(-1.8, 4.3, D - 0.2), 180, 0.55, false, true, false)
	objeto("kite_shield", Vector3(1.2, 4.3, D - 0.2), 180, 0.55, false, true, false)
	objeto("wooden_axe", Vector3(-W + 0.25, 2.1, 1.2), 90, 1.0, false, true, false).rotation.z = 0.5
	bloco(Vector3(4.6, 1.7, -D + 0.06), Vector3(1.4, 1.0, 0.06), madeira, false)   # quadro de avisos
	for k in 5:
		var papel := bloco(Vector3(4.15 + (k % 3) * 0.42, 1.85 - int(k / 3) * 0.42, -D + 0.1), Vector3(0.3, 0.36, 0.01), cor(Color(0.86, 0.8, 0.64)), false, false)
		papel.rotation.z = randf_range(-0.12, 0.12)
	for p in [Vector3(-W + 0.35, 2.4, -1.6), Vector3(W - 0.35, 2.4, 3.0), Vector3(2.0, 2.3, -3.05)]:
		objeto("wooden_lantern_01", p, 0, 1.0, false, true, false)
		luz(p + Vector3(0, 0.25, 0), Color(1.0, 0.62, 0.3), 1.0, 5.0, false, true)
	# lugares para os moradores que estão aqui dentro: [posição, yaw]
	lugares = [[Vector3(-1.5, 0.05, -4.6), 0.0], [Vector3(-1.2, 0.05, 3.5), PI], [Vector3(2.6, 0.05, 2.3), 0.4],
		[Vector3(1.4, 0.05, 0.5), PI + 0.3], [Vector3(5.0, 0.05, -2.7), -2.4]]

# ------------------------------------------------------------------ IGREJA
## Igreja gótica (referência `referencias/interior_igreja.jpg`): nave alta com abóbada pontuda e nervuras, arcadas de
## colunas que dão para os corredores laterais, vitrais (lancetas) e rosácea no fundo, presbitério elevado com altar e
## velas, púlpito, pia batismal, nichos de velas, bancos de madeira em duas fileiras, lustres e feixes de luz do dia.
const IGR := Vector2(7.0, 12.0)   # meia largura (com os corredores) e meia profundidade
const IGR_ARC := 6.0              # altura das arcadas (teto dos corredores)
const IGR_MOLA := 10.0            # onde a abóbada da nave começa
const IGR_TOPO := 13.2            # ponto mais alto da abóbada
const IGR_NAVE := 3.5             # meia largura da nave (eixo das colunas)
const IGR_PRESB := 0.6            # altura do presbitério (altar)

## Contorno de arco gótico (pontudo), do pé esquerdo ao pé direito, com o pé em y = 0 (vai até `base`, abaixo de 0).
static func arco(meia: float, mola: float, topo: float, n := 7, base := -0.6) -> PackedVector2Array:
	var h := topo - mola
	var xc := maxf((h * h - meia * meia) / (2.0 * meia), 0.0); var r := xc + meia
	var a_topo := atan2(h, -xc)
	var esq: Array[Vector2] = []
	for i in n + 1:
		var a := lerpf(PI, a_topo, float(i) / n)
		esq.append(Vector2(xc + r * cos(a), mola + r * sin(a)))
	var pts := PackedVector2Array([Vector2(-meia, base)])
	for p in esq: pts.append(p)
	for i in range(n - 1, -1, -1): pts.append(Vector2(-esq[i].x, esq[i].y))
	pts.append(Vector2(meia, base))
	return pts

static func circulo(c: Vector2, r: float, n := 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n: pts.append(c + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	return pts

## Parede de pedra com aberturas (arcos, janelas) recortadas: CSG que vira uma malha só, com colisão.
## tam = (comprimento, altura, espessura); os furos são contornos no plano da parede (x ao longo, y a partir do pé).
func parede(centro: Vector3, tam: Vector3, rot_y: float, furos: Array, mat: Material) -> CSGCombiner3D:
	var cb := CSGCombiner3D.new(); cb.position = centro + Vector3(0, tam.y / 2, 0); cb.rotation.y = rot_y
	cb.use_collision = true; cb.collision_layer = Camadas.MUNDO; cb.collision_mask = 0
	var bx := CSGBox3D.new(); bx.size = tam; bx.material = mat; cb.add_child(bx)
	for f in furos:
		var pg := CSGPolygon3D.new(); pg.operation = CSGShape3D.OPERATION_SUBTRACTION
		var pts := PackedVector2Array()
		for p in (f as PackedVector2Array): pts.append(p - Vector2(0, tam.y / 2))
		pg.polygon = pts; pg.depth = tam.z + 1.0; pg.position.z = (tam.z + 1.0) / 2; pg.material = mat
		cb.add_child(pg)
	add_child(cb); return cb

## Casca de abóbada pontuda (ou nervura, se for fina), estendida ao longo de z.
func abobada(centro: Vector3, meia: float, mola: float, topo: float, esp: float, comp: float, mat: Material, colide := false) -> CSGPolygon3D:
	var fora := arco(meia + esp, mola, topo + esp, 12, mola)
	var dentro := arco(meia, mola, topo, 12, mola)
	var pts := PackedVector2Array()
	for i in range(1, fora.size() - 1): pts.append(fora[i])
	for i in range(dentro.size() - 2, 0, -1): pts.append(dentro[i])
	var pg := CSGPolygon3D.new(); pg.polygon = pts; pg.depth = comp; pg.material = mat
	pg.position = centro + Vector3(0, 0, comp / 2); pg.use_collision = colide
	pg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pg); return pg

## Colisão invisível (colunas, bancos, rampa dos degraus).
func colisao(centro: Vector3, tam: Vector3, rot_x := 0.0) -> void:
	var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; c.position = centro; c.rotation.x = rot_x
	var f := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = tam; f.shape = s; c.add_child(f); add_child(c)

## Textura de vitral feita por código: losangos coloridos com chumbo escuro e uma figura de santo no meio.
static func textura_vitral(semente: int, rosa := false) -> ImageTexture:
	var rnd := RandomNumberGenerator.new(); rnd.seed = semente
	var paleta := [Color(0.12, 0.25, 0.75), Color(0.7, 0.1, 0.1), Color(0.85, 0.62, 0.15), Color(0.15, 0.5, 0.25),
		Color(0.45, 0.15, 0.55), Color(0.2, 0.45, 0.8)]
	var w := 128 if rosa else 48; var h := 128 if rosa else 160
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var chumbo := Color(0.03, 0.025, 0.02)
	for y in h:
		for x in w:
			var c: Color
			if rosa:
				var d := Vector2(x - w / 2.0 + 0.5, y - h / 2.0 + 0.5) / (w / 2.0); var r := d.length()
				var ang := fposmod(atan2(d.y, d.x), TAU); var setor := int(ang / (TAU / 12.0))
				var anel := 0 if r < 0.2 else (1 if r < 0.52 else 2)
				c = paleta[(setor * (anel + 1) + anel * 2) % paleta.size()] if anel > 0 else Color(0.95, 0.75, 0.3)
				if anel == 2 and setor % 2 == 1: c = paleta[(setor + 3) % paleta.size()]
				var borda_setor := fposmod(ang, TAU / 12.0) * r * w / 2.0
				if r > 0.96 or absf(r - 0.2) < 0.025 or absf(r - 0.52) < 0.025 or (r > 0.2 and borda_setor < 1.2):
					c = chumbo
				if anel == 2 and r > 0.6 and r < 0.9:   # pétalas: círculos claros
					var a_meio := (setor + 0.5) * TAU / 12.0
					var pc := Vector2(cos(a_meio), sin(a_meio)) * 0.75
					var dp := d.distance_to(pc)
					if dp < 0.13: c = paleta[(setor + 1) % paleta.size()].lightened(0.2)
					if absf(dp - 0.13) < 0.02: c = chumbo
			else:
				var u := x + y; var v := x - y + h
				var cel := (int(u / 10) * 7 + int(v / 10) * 13 + semente) % paleta.size()
				c = paleta[cel].darkened(rnd.randf() * 0.15)
				if u % 10 == 0 or v % 10 == 0: c = chumbo
				# figura: auréola dourada, rosto claro e manto de cor própria no meio da lanceta
				var cx := w / 2.0
				var cab := Vector2(x - cx, y - h * 0.3)
				if cab.length() < 7.5: c = Color(0.92, 0.75, 0.3) if cab.length() > 4.5 else Color(0.95, 0.85, 0.7)
				elif y > h * 0.36 and y < h * 0.85 and absf(x - cx) < 4.0 + (y - h * 0.36) * 0.12:
					c = paleta[(semente + 1) % paleta.size()].lightened(0.1)
					if absf(absf(x - cx) - (4.0 + (y - h * 0.36) * 0.12)) < 1.0: c = chumbo
				if x < 2 or x >= w - 2 or y >= h - 2: c = chumbo
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## Vidro de vitral (brilha com a luz de fora: forte de dia, fraquinho e azulado à noite).
func vitral(centro: Vector3, normal: Vector3, tam: Vector2, semente: int, rosa := false) -> void:
	var m := StandardMaterial3D.new(); var tx := textura_vitral(semente, rosa)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = tx   # o vidro mostra as cores da luz de fora
	var dia := clima in ["dia", "amanhecer", "entardecer"]
	m.albedo_color = (Color(1.0, 0.97, 0.9) if clima == "dia" else Color(1.0, 0.8, 0.6)) if dia else Color(0.22, 0.26, 0.5)
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = tam; mi.mesh = q; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); mi.position = centro; mi.rotation.y = atan2(normal.x, normal.z)

## Feixe de luz do dia (poeira iluminada): cone transparente que soma luz, mais forte perto da janela.
func feixe(de: Vector3, ate: Vector3, r0: float, r1: float, c: Color) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r0; cm.bottom_radius = r1
	cm.height = de.distance_to(ate); cm.radial_segments = 12; cm.rings = 1; cm.cap_top = false; cm.cap_bottom = false; mi.mesh = cm
	var m := ShaderMaterial.new(); m.shader = _shader_feixe()
	m.set_shader_parameter("cor", c)
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var y := (de - ate).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); var z := x.cross(y)
	mi.transform = Transform3D(Basis(x, y, z), (de + ate) / 2.0)
	add_child(mi)

static var _sh_feixe: Shader
## Feixe suave: some nas bordas (onde o cone fica de lado para a câmera) e no pé, perto do chão.
static func _shader_feixe() -> Shader:
	if _sh_feixe == null:
		_sh_feixe = Shader.new()
		_sh_feixe.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 cor : source_color;
void fragment() {
	float frente = pow(abs(dot(NORMAL, VIEW)), 2.5);
	ALBEDO = cor.rgb;
	ALPHA = cor.a * frente * (1.0 - UV.y) * smoothstep(0.0, 0.15, UV.y);
}"""
	return _sh_feixe

## Muitas velas juntas (nichos, altar, chão) num só desenho: corpos e chamas em MultiMesh.
func velas(posicoes: Array, alt := 0.16) -> void:
	var corpos: Array = []; var chamas: Array = []
	for p in posicoes:
		var a: float = alt * randf_range(0.6, 1.3)
		corpos.append(Transform3D(Basis().scaled(Vector3(1, a / 0.16, 1)), p + Vector3(0, a / 2, 0)))
		chamas.append(Transform3D(Basis(), p + Vector3(0, a + 0.025, 0)))
	for k in 2:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
		if k == 0:
			var cm := CylinderMesh.new(); cm.top_radius = 0.028; cm.bottom_radius = 0.028; cm.height = 0.16; cm.radial_segments = 8; cm.rings = 1
			cm.material = cor(Color(0.92, 0.86, 0.72)); mm.mesh = cm
		else:
			var s := SphereMesh.new(); s.radius = 0.018; s.height = 0.05; s.radial_segments = 6; s.rings = 3
			s.material = cor(Color(1.0, 0.7, 0.3), 6.0); mm.mesh = s
		var lista: Array = corpos if k == 0 else chamas
		mm.instance_count = lista.size()
		for i in lista.size(): mm.set_instance_transform(i, lista[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _igreja() -> void:
	var pedra := (Materiais.triplanar("PedraPoco", 2.2) as BaseMaterial3D).duplicate() as BaseMaterial3D
	pedra.albedo_color = Color(0.74, 0.74, 0.78)   # pedra mais cinza, como na referência
	var parede_m := (Materiais.triplanar("Pedra", 2.8) as BaseMaterial3D).duplicate() as BaseMaterial3D
	parede_m.albedo_color = Color(0.7, 0.7, 0.76)
	var piso := (Materiais.triplanar("Arenito", 3.0) as BaseMaterial3D).duplicate() as BaseMaterial3D   # lajes grandes
	piso.albedo_color = Color(0.55, 0.52, 0.48)
	var madeira := Materiais.triplanar("Madeira", 1.4)
	var escura := Materiais.triplanar("TabuaEscura", 1.6)
	var W := IGR.x; var D := IGR.y; var N := IGR_NAVE
	var dia := clima in ["dia", "amanhecer", "entardecer"]
	# ---- piso, paredes de fora (corredores) com janelas góticas, frente com portal e fundo com lancetas e rosácea
	bloco(Vector3(0, -0.15, 0), Vector3(W * 2, 0.3, D * 2), piso)
	var jan_lat: Array = []
	for z in [-6.0, -2.0, 2.0, 6.0]: jan_lat.append(_desloca(arco(0.55, 3.4, 4.3, 5, 2.0), Vector2(-z, 0)))
	for s in [-1.0, 1.0]:
		parede(Vector3(s * (W + 0.3), 0, 0), Vector3(D * 2, IGR_ARC + 0.6, 0.6), PI / 2, jan_lat, parede_m)
		for z in [-6.0, -2.0, 2.0, 6.0]:
			vitral(Vector3(s * (W + 0.45), 3.15, z), Vector3(-s, 0, 0), Vector2(1.1, 2.5), int(z * 3 + s * 7 + 20))
	var porta_fur := [arco(1.05, 2.6, 3.7, 6), circulo(Vector2(0, 8.0), 1.2)]
	parede(Vector3(0, 0, D + 0.3), Vector3(W * 2 + 1.2, IGR_TOPO + 0.8, 0.6), 0.0, porta_fur, parede_m)
	vitral(Vector3(0, 8.0, D + 0.45), Vector3(0, 0, -1), Vector2(2.5, 2.5), 5, true)
	var fundo_fur := [arco(0.6, 5.4, 6.6, 5, 1.6), _desloca(arco(0.5, 4.6, 5.6, 5, 1.8), Vector2(-1.9, 0)),
		_desloca(arco(0.5, 4.6, 5.6, 5, 1.8), Vector2(1.9, 0)), circulo(Vector2(0, 9.6), 1.5)]
	parede(Vector3(0, 0, -D - 0.3), Vector3(W * 2 + 1.2, IGR_TOPO + 0.8, 0.6), 0.0, fundo_fur, parede_m)
	vitral(Vector3(0, 4.3, -D - 0.45), Vector3(0, 0, 1), Vector2(1.3, 5.2), 11)
	for s in [-1.0, 1.0]: vitral(Vector3(s * 1.9, 3.8, -D - 0.45), Vector3(0, 0, 1), Vector2(1.1, 4.0), 12 + int(s))
	vitral(Vector3(0, 9.6, -D - 0.45), Vector3(0, 0, 1), Vector2(3.1, 3.1), 3, true)
	# ---- arcadas: colunas com base e capitel, arcos pontudos e, em cima, o clerestório com lancetas
	var arcos: Array = []; var lancetas: Array = []
	for zc in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:
		arcos.append(_desloca(arco(1.5, 3.6, 5.3, 7), Vector2(-zc, 0)))
		lancetas.append(_desloca(arco(0.45, 2.0, 2.9, 5, 0.7), Vector2(-zc, 0)))
	for s in [-1.0, 1.0]:
		parede(Vector3(s * N, 0, 0), Vector3(D * 2, IGR_ARC, 0.7), PI / 2, arcos, pedra)
		parede(Vector3(s * N, IGR_ARC, 0), Vector3(D * 2, IGR_MOLA - IGR_ARC + 0.3, 0.7), PI / 2, lancetas, pedra)
		for zc in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:
			vitral(Vector3(s * (N + 0.3), 7.7, zc), Vector3(-s, 0, 0), Vector2(1.0, 2.4), int(zc * 5 + s * 3 + 40))
		# teto dos corredores (laje de pedra) e arcos transversais
		bloco(Vector3(s * (N + W) / 2, IGR_ARC + 0.15, 0), Vector3(W - N, 0.3, D * 2), pedra, false)
		for z in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			bloco(Vector3(s * (N + W) / 2, IGR_ARC - 0.2, z), Vector3(W - N, 0.4, 0.45), pedra, false)
			# colunas (fuste, base, capitel) e a meia-coluna que sobe até a abóbada
			cilindro(Vector3(s * N, IGR_ARC / 2, z), 0.48, IGR_ARC, pedra)
			bloco(Vector3(s * N, 0.2, z), Vector3(1.25, 0.4, 1.25), pedra, false)
			bloco(Vector3(s * N, 3.45, z), Vector3(1.2, 0.35, 1.2), pedra, false, false)
			cilindro(Vector3(s * (N - 0.42), (IGR_ARC + IGR_MOLA) / 2, z), 0.17, IGR_MOLA - IGR_ARC, pedra)
			bloco(Vector3(s * (N - 0.42), IGR_MOLA - 0.1, z), Vector3(0.5, 0.25, 0.5), pedra, false, false)
			colisao(Vector3(s * N, IGR_ARC / 2, z), Vector3(1.0, IGR_ARC, 1.0))
		# galeria (trifório): faixa de pedra e arquinhos cegos sobre as arcadas
		bloco(Vector3(s * (N - 0.42), IGR_ARC + 0.1, 0), Vector3(0.3, 0.2, D * 2), pedra, false, false)
		var colunetas: Array = []
		for k in 48: colunetas.append(Vector3(s * (N - 0.4), IGR_ARC + 0.55, -D + 0.25 + k * 0.5))
		varias(Vector3(0.12, 0.8, 0.12), pedra, colunetas)
	# ---- abóbada da nave com nervuras em cada vão
	abobada(Vector3(0, 0, 0), N, IGR_MOLA, IGR_TOPO, 0.35, D * 2, pedra)
	for z in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		abobada(Vector3(0, 0, z), N - 0.3, IGR_MOLA, IGR_TOPO - 0.3, 0.3, 0.34, pedra)
	for z in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:   # nervuras diagonais (simples): fecho de pedra no meio de cada vão
		cilindro(Vector3(0, IGR_TOPO - 0.05, z), 0.28, 0.2, pedra)
	# ---- presbitério elevado com degraus, altar com toalha, cruz, castiçais e grade
	var zp := -7.6
	bloco(Vector3(0, IGR_PRESB / 2, (zp - D) / 2), Vector3(N * 2 - 0.7, IGR_PRESB, D + zp), pedra)
	for k in 4:
		var topo_d := IGR_PRESB * (4 - k) / 5.0
		bloco(Vector3(0, topo_d / 2, zp + 0.15 + 0.3 * k), Vector3(5.2, topo_d, 0.3), pedra, false)
	colisao(Vector3(0, 0.17, zp + 0.55), Vector3(5.2, 0.3, 1.45), atan2(IGR_PRESB, 1.2))   # rampa invisível nos degraus
	var alt := Vector3(0, IGR_PRESB, -10.2)
	bloco(alt + Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 1.0), pedra)
	bloco(alt + Vector3(0, 1.02, 0), Vector3(2.75, 0.04, 1.1), cor(Color(0.9, 0.88, 0.82)), false)
	bloco(alt + Vector3(0, 0.75, 0.56), Vector3(2.0, 0.5, 0.02), cor(Color(0.55, 0.08, 0.06)), false, false)
	var ouro := cor(Color(0.85, 0.65, 0.25), 0.0, 0.35); ouro.metallic = 0.8
	bloco(alt + Vector3(0, 1.55, -0.25), Vector3(0.07, 1.0, 0.07), ouro, false); bloco(alt + Vector3(0, 1.75, -0.25), Vector3(0.55, 0.07, 0.07), ouro, false)
	var no_altar: Array = []
	for k in 6: no_altar.append(alt + Vector3(-1.1 + k * 0.44 + (0.0 if k < 3 else 0.0), 1.04, 0.2))
	velas(no_altar, 0.26)
	for s in [-1.0, 1.0]:   # castiçais altos de ferro
		cilindro(alt + Vector3(s * 1.8, 0.7, 0.4), 0.04, 1.4, Materiais.pegar("Ferro"))
		vela(alt + Vector3(s * 1.8, 1.4, 0.4), 0.3, true)
		var grade: Array = []
		for k in 9: grade.append(Vector3(s * (0.95 + k * 0.25), IGR_PRESB + 0.45, zp - 0.15))
		varias(Vector3(0.08, 0.9, 0.08), madeira, grade)
		bloco(Vector3(s * 2.0, IGR_PRESB + 0.92, zp - 0.15), Vector3(2.2, 0.1, 0.16), madeira, false)
	luz(alt + Vector3(0, 1.8, 1.2), Color(1.0, 0.7, 0.4), 2.2, 8.0, true, true)
	# ---- bancos em duas fileiras (corredor no meio)
	var assento: Array = []; var encosto: Array = []; var lados: Array = []
	for i in 9:
		var z := -5.6 + i * 1.3
		for s in [-1.0, 1.0]:
			var x: float = s * 1.95
			assento.append(Vector3(x, 0.45, z)); encosto.append(Vector3(x, 0.78, z + 0.22))
			for e in [-1.0, 1.0]: lados.append(Vector3(x + e * 1.15, 0.45, z + 0.04))
			colisao(Vector3(x, 0.5, z + 0.05), Vector3(2.35, 1.0, 0.5))
	varias(Vector3(2.3, 0.07, 0.42), escura, assento, true)
	varias(Vector3(2.3, 0.6, 0.06), escura, encosto, true)
	varias(Vector3(0.08, 0.95, 0.55), escura, lados, true)
	# ---- púlpito na coluna da esquerda, pia batismal na entrada, nichos de velas, lustres, estandartes
	var pp := Vector3(-N + 0.9, 0, -4.0)
	cilindro(pp + Vector3(0, 0.8, 0), 0.18, 1.6, madeira)
	var pul := cilindro(pp + Vector3(0, 2.05, 0), 0.62, 0.9, escura); (pul.mesh as CylinderMesh).radial_segments = 6
	(pul.mesh as CylinderMesh).bottom_radius = 0.45
	var dossel := cilindro(pp + Vector3(0, 4.0, 0), 0.8, 0.14, escura); (dossel.mesh as CylinderMesh).radial_segments = 6
	for k in 5: bloco(pp + Vector3(0.55 + k * 0.05, 0.16 + k * 0.33, 0.55 + k * 0.22), Vector3(0.6, 0.08, 0.3), madeira, false)
	var pia := Vector3(-N - 1.6, 0, 8.5)
	cilindro(pia + Vector3(0, 0.45, 0), 0.22, 0.9, pedra)
	var bacia := cilindro(pia + Vector3(0, 1.0, 0), 0.6, 0.3, pedra); (bacia.mesh as CylinderMesh).bottom_radius = 0.4
	cilindro(pia + Vector3(0, 1.14, 0), 0.5, 0.03, cor(Color(0.2, 0.28, 0.3), 0.0, 0.1))
	colisao(pia + Vector3(0, 0.6, 0), Vector3(1.1, 1.2, 1.1))
	for nz in [[-W + 0.5, -6.0, 1.0], [W - 0.5, -6.0, -1.0], [-W + 0.5, 2.0, 1.0], [W - 0.5, 4.0, -1.0]]:
		var base := Vector3(nz[0], 0, nz[1])
		bloco(base + Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 1.6), pedra)
		var lista: Array = []
		for k in 14: lista.append(base + Vector3(randf_range(-0.25, 0.25), 0.9, randf_range(-0.7, 0.7)))
		velas(lista, 0.14)
		luz(base + Vector3(nz[2] * 0.6, 1.3, 0), Color(1.0, 0.65, 0.3), 1.3, 5.0, false, true)
		bloco(base + Vector3(-nz[2] * 0.25, 2.2, 0), Vector3(0.06, 0.8, 0.06), madeira, false, false)   # cruz na parede
		bloco(base + Vector3(-nz[2] * 0.25, 2.35, 0), Vector3(0.06, 0.06, 0.45), madeira, false, false)
	var chao: Array = []   # velas no chão perto da entrada
	for k in 7: chao.append(Vector3(-N - 0.9 + randf_range(-0.3, 0.3), 0.0, 10.4 + randf_range(-0.3, 0.3)))
	velas(chao, 0.2)
	for z in [-6.0, -1.0, 4.0]: lustre(Vector3(0, 7.2, z), 0.9, IGR_TOPO - 0.2)
	for zl in [-4.0, 4.0]:
		for s in [-1.0, 1.0]: lustre(Vector3(s * (N + W) / 2, 4.6, zl), 0.5, IGR_ARC)
	estandarte(Vector3(-N + 0.4, 8.0, -6.0), Vector3(1, 0, 0), Color(0.45, 0.07, 0.06), 2.4)
	estandarte(Vector3(N - 0.4, 8.0, 2.0), Vector3(-1, 0, 0), Color(0.1, 0.16, 0.38), 2.4)
	for p in [Vector3(W - 0.6, 0, 9.0), Vector3(W - 0.9, 0, -9.5)]: objeto("wooden_stool_01", p, randf() * 90, 1.0, true, true, false)
	for k in 3: bloco(Vector3(W - 0.7, 0.06 + k * 0.08, 8.2), Vector3(0.35, 0.07, 0.26), cor(Color(0.35 + k * 0.08, 0.18, 0.12)), false, false)   # livros
	# ---- porta de entrada (de madeira, por dentro) e luz do dia
	objeto("porta_velha", Vector3(-0.55, 0, D + 0.05), 180, 1.05, false, false)
	objeto("porta_velha", Vector3(0.55, 0, D + 0.05), 180, 1.05, false, false)
	bloco(Vector3(0, 3.1, D + 0.1), Vector3(2.1, 1.2, 0.12), escura, false)
	saida = marca(Vector3(0, 1.0, D - 0.3), "Sair da igreja")
	entrada = Vector3(0, 0.1, D - 1.5); entrada_yaw = 0.0
	if dia:
		var quente := Color(1.0, 0.88, 0.65) if clima == "dia" else Color(1.0, 0.65, 0.4)
		feixe(Vector3(N + 0.2, 8.2, -6.0), Vector3(-0.8, 0.0, -2.8), 0.5, 1.4, Color(quente, 0.16))
		feixe(Vector3(N + 0.2, 8.2, 2.0), Vector3(-0.8, 0.0, 5.2), 0.5, 1.4, Color(quente, 0.14))
		feixe(Vector3(0, 4.5, -D), Vector3(0, IGR_PRESB, -8.2), 0.5, 1.1, Color(quente, 0.12))
		for z in [-6.0, 2.0]:
			var sp := SpotLight3D.new(); sp.position = Vector3(N + 0.3, 8.2, z); add_child(sp)
			sp.look_at(to_global(Vector3(-0.8, 0.0, z + 3.2)), Vector3.UP)
			sp.light_color = quente; sp.light_energy = 6.0; sp.spot_range = 14.0; sp.spot_angle = 14.0
			sp.shadow_enabled = Settings.quality != "baixo"
	else:
		luz(Vector3(0, 6.0, -6.0), Color(0.45, 0.5, 0.85), 0.6, 12.0)   # luar azulado que entra pelos vitrais
	lugares = [[Vector3(0, IGR_PRESB + 0.05, -11.2), PI], [Vector3(-5.6, 0.05, -6.4), PI / 2], [Vector3(-5.6, 0.05, -5.3), PI / 2 + 0.2]]

static func _desloca(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	for p in pts: r.append(p + d)
	return r

# ------------------------------------------------------------------ CASAS DOS MORADORES
## Casa térrea de 4 cômodos (referência `referencias/interior_casas.jpg`): sala com lareira, poltronas de pele, mesa
## com tabuleiro e lustre; quarto com cama de dossel, baú, guarda-roupa e lavatório; cozinha com fogão a lenha e
## caldeirão, forno de pão, prateleiras, mesa de preparo, réstias de alho e ervas; banheiro com tina de madeira
## fumegante, biombo de treliça, braseiro, toalhas e bacia de cobre. Cada família tem cores e objetos próprios.
const CASA := Vector3(6.0, 3.0, 5.0)   # meia largura, altura, meia profundidade
const CASA_PORTA_X := -3.5

## Parede reta (ao longo de x ou de z) com vãos de porta: segmentos, verga em cima e batentes de madeira.
func parede_vaos(a: Vector3, b: Vector3, vaos: Array, mat: Material, esp := 0.2, larg := 1.15, alt_vao := 2.15) -> void:
	var em_x := absf(b.x - a.x) > absf(b.z - a.z)
	var ini := a.x if em_x else a.z; var fim := b.x if em_x else b.z
	var fixo := a.z if em_x else a.x
	var H: float = CASA.y
	var cortes: Array = [ini]
	for v in vaos: cortes.append(float(v) - larg / 2); cortes.append(float(v) + larg / 2)
	cortes.append(fim)
	var madeira := Materiais.triplanar("Madeira", 1.4)
	for i in range(0, cortes.size(), 2):
		var c0: float = cortes[i]; var c1: float = cortes[i + 1]
		if c1 - c0 < 0.02: continue
		var m := (c0 + c1) / 2.0
		bloco(Vector3(m, H / 2, fixo) if em_x else Vector3(fixo, H / 2, m), Vector3(c1 - c0, H, esp) if em_x else Vector3(esp, H, c1 - c0), mat)
	for v in vaos:
		var cv := float(v)
		bloco(Vector3(cv, (H + alt_vao) / 2, fixo) if em_x else Vector3(fixo, (H + alt_vao) / 2, cv), Vector3(larg, H - alt_vao, esp) if em_x else Vector3(esp, H - alt_vao, larg), mat, false)
		for s in [-1.0, 1.0]:   # batentes
			var p: float = cv + s * (larg / 2 + 0.04)
			bloco(Vector3(p, alt_vao / 2, fixo) if em_x else Vector3(fixo, alt_vao / 2, p), Vector3(0.1, alt_vao, esp + 0.06) if em_x else Vector3(esp + 0.06, alt_vao, 0.1), madeira, false, false)
		bloco(Vector3(cv, alt_vao + 0.06, fixo) if em_x else Vector3(fixo, alt_vao + 0.06, cv), Vector3(larg + 0.2, 0.14, esp + 0.08) if em_x else Vector3(esp + 0.08, 0.14, larg + 0.2), madeira, false, false)

## Janela de vidro com grade de chumbo e peitoril (encostada na parede de fora, por dentro).
func janela(centro: Vector3, normal: Vector3, tam := Vector2(0.9, 1.1)) -> void:
	var dia := clima in ["dia", "amanhecer", "entardecer"]
	var vid := cor(Color(0.78, 0.8, 0.7), 0.75) if clima in ["dia", "amanhecer"] else (cor(Color(0.9, 0.55, 0.32), 0.7) if clima == "entardecer" else cor(Color(0.1, 0.13, 0.24), 0.5))
	var lado := Vector3(normal.z, 0, -normal.x)
	bloco(centro - normal * 0.04, lado.abs() * tam.x + Vector3(0, tam.y, 0) + normal.abs() * 0.04, vid, false, false)
	vidraca(centro, normal, tam)
	bloco(centro + Vector3(0, -tam.y / 2 - 0.1, 0) + normal * 0.06, lado.abs() * (tam.x + 0.3) + Vector3(0, 0.08, 0) + normal.abs() * 0.22, Materiais.triplanar("Madeira", 1.4), false)
	if dia: raio_de_sol(centro + normal * 0.2, normal + Vector3(0, -0.7, 0) + lado * 0.2)

## Tecido com desenho (tapeçaria ou tapete): losangos e bordas em duas cores, feito por código.
static func textura_tecido(c1: Color, c2: Color, semente: int) -> ImageTexture:
	var img := Image.create(48, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 48:
			var bx := mini(x, 47 - x); var by := mini(y, 63 - y)
			var c := c1
			if bx < 4 or by < 4: c = c2.darkened(0.2)
			elif bx < 6 or by < 6: c = c1.lightened(0.25)
			else:
				var u := absf(x - 24.0) / 18.0 + absf(y - 32.0) / 24.0
				if absf(u - 0.5) < 0.08 or absf(u - 0.85) < 0.06: c = c2
				elif u < 0.25: c = c2.lightened(0.3)
				elif (x + y + semente) % 8 == 0 and u > 1.0: c = c1.darkened(0.25)
			img.set_pixel(x, y, c.darkened(randf() * 0.08))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func tecido(centro: Vector3, tam: Vector2, normal: Vector3, c1: Color, c2: Color, deitado := false) -> void:
	var m := StandardMaterial3D.new(); m.albedo_texture = textura_tecido(c1, c2, int(centro.x * 10)); m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = tam; mi.mesh = q; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); mi.position = centro
	if deitado: mi.rotation = Vector3(-PI / 2, atan2(normal.x, normal.z), 0)
	else: mi.rotation.y = atan2(normal.x, normal.z)

## Poltrona de madeira com pele por cima (como na referência).
func poltrona(pos: Vector3, yaw: float, pele: Color) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = yaw; add_child(n)
	var madeira := Materiais.triplanar("Madeira", 1.2)
	var partes := [[Vector3(0, 0.42, 0), Vector3(0.7, 0.1, 0.65), madeira], [Vector3(0, 0.95, 0.3), Vector3(0.7, 1.0, 0.1), madeira],
		[Vector3(-0.33, 0.62, 0), Vector3(0.08, 0.3, 0.6), madeira], [Vector3(0.33, 0.62, 0), Vector3(0.08, 0.3, 0.6), madeira],
		[Vector3(0, 0.49, 0.02), Vector3(0.64, 0.06, 0.62), cor(pele)], [Vector3(0, 0.95, 0.24), Vector3(0.66, 0.85, 0.05), cor(pele)]]
	for k in 4: partes.append([Vector3(-0.3 + (k % 2) * 0.6, 0.2, -0.27 + int(k / 2) * 0.54), Vector3(0.07, 0.4, 0.07), madeira])
	for p in partes:
		var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = p[1]; mi.mesh = b; mi.material_override = p[2]; mi.position = p[0]; n.add_child(mi)
	colisao(pos + Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 0.7))

## Mesa de madeira com tampo grosso e pés em cavalete.
func mesa_rustica(c: Vector3, tam: Vector2, yaw := 0.0) -> void:
	var tabua := Materiais.triplanar("Tabua", 1.6); var madeira := Materiais.triplanar("Madeira", 1.4)
	var n := Node3D.new(); n.position = c; n.rotation.y = yaw; add_child(n)
	var partes := [[Vector3(0, 0.78, 0), Vector3(tam.x, 0.08, tam.y), tabua], [Vector3(0, 0.22, 0), Vector3(tam.x - 0.5, 0.07, 0.07), madeira]]
	for s in [-1.0, 1.0]:
		partes.append([Vector3(s * (tam.x / 2 - 0.25), 0.38, 0), Vector3(0.1, 0.74, tam.y - 0.25), madeira])
		partes.append([Vector3(s * (tam.x / 2 - 0.25), 0.04, 0), Vector3(0.16, 0.08, tam.y - 0.1), madeira])
	for p in partes:
		var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = p[1]; mi.mesh = b; mi.material_override = p[2]; mi.position = p[0]; n.add_child(mi)
	colisao(c + Vector3(0, 0.42, 0), Vector3(tam.x, 0.84, tam.y) if is_zero_approx(fmod(yaw, PI)) else Vector3(tam.y, 0.84, tam.x))

func banco(c: Vector3, comp: float, em_x := true) -> void:
	var tabua := Materiais.triplanar("Tabua", 1.6)
	bloco(c + Vector3(0, 0.44, 0), Vector3(comp, 0.06, 0.32) if em_x else Vector3(0.32, 0.06, comp), tabua, true, false)
	for s in [-1.0, 1.0]:
		bloco(c + (Vector3(s * (comp / 2 - 0.15), 0.21, 0) if em_x else Vector3(0, 0.21, s * (comp / 2 - 0.15))), Vector3(0.07, 0.42, 0.26) if em_x else Vector3(0.26, 0.42, 0.07), tabua, false, false)

func bau(c: Vector3, yaw := 0.0) -> void:
	var madeira := Materiais.triplanar("TabuaEscura", 1.0); var ferro := Materiais.pegar("Ferro")
	var n := Node3D.new(); n.position = c; n.rotation.y = yaw; add_child(n)
	for p in [[Vector3(0, 0.27, 0), Vector3(1.1, 0.54, 0.55), madeira], [Vector3(0, 0.58, 0), Vector3(1.14, 0.1, 0.59), madeira],
			[Vector3(-0.4, 0.3, 0), Vector3(0.05, 0.6, 0.6), ferro], [Vector3(0.4, 0.3, 0), Vector3(0.05, 0.6, 0.6), ferro], [Vector3(0, 0.42, 0.29), Vector3(0.12, 0.14, 0.03), ferro]]:
		var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = p[1]; mi.mesh = b; mi.material_override = p[2]; mi.position = p[0]; n.add_child(mi)
	# colisão do tamanho do baú (antes 1,1 m de fundo: o dobro do baú, atrapalhava passar)
	var deitado := absf(sin(yaw)) > 0.7
	colisao(c + Vector3(0, 0.3, 0), Vector3(0.62, 0.6, 1.16) if deitado else Vector3(1.16, 0.6, 0.62))

func _casa() -> void:
	var W := CASA.x; var H := CASA.y; var D := CASA.z
	var rnd := RandomNumberGenerator.new(); rnd.seed = hash(tipo)
	seed(hash(tipo))
	var pedra := Materiais.triplanar("Pedra", 2.2)
	var reboco := (Materiais.triplanar("Reboco", 2.4) as BaseMaterial3D).duplicate() as BaseMaterial3D
	reboco.albedo_color = Color(0.74, 0.72, 0.68)   # reboco mais cinza e gasto (o original puxa para o laranja)
	var madeira := Materiais.triplanar("Madeira", 1.4)
	var escura := Materiais.triplanar("TabuaEscura", 1.6)
	var piso := Materiais.triplanar("Piso", 2.0)
	var lajes := (Materiais.triplanar("Arenito", 2.4) as BaseMaterial3D).duplicate() as BaseMaterial3D
	lajes.albedo_color = Color(0.5, 0.48, 0.45)
	var fora := pedra if rnd.randi() % 2 == 0 else reboco
	var paleta := [[Color(0.5, 0.1, 0.07), Color(0.75, 0.55, 0.25)], [Color(0.12, 0.2, 0.38), Color(0.7, 0.6, 0.35)],
		[Color(0.2, 0.32, 0.15), Color(0.65, 0.5, 0.3)], [Color(0.35, 0.15, 0.3), Color(0.8, 0.65, 0.4)]]
	var cores: Array = paleta[rnd.randi() % paleta.size()]
	var pele: Color = [Color(0.62, 0.55, 0.45), Color(0.42, 0.33, 0.25), Color(0.75, 0.72, 0.66)][rnd.randi() % 3]
	# ---- piso (madeira na sala e no quarto, lajes na cozinha e no banheiro), paredes, teto com vigas
	bloco(Vector3(-W / 2 + 0.25, -0.15, 0), Vector3(W + 0.5, 0.3, D * 2), piso)
	bloco(Vector3(W / 2 + 0.25, -0.15, 0), Vector3(W - 0.5, 0.3, D * 2), lajes)
	parede_vaos(Vector3(-W, 0, D + 0.1), Vector3(W, 0, D + 0.1), [CASA_PORTA_X], fora)
	bloco(Vector3(0, H / 2, -D - 0.1), Vector3(W * 2, H, 0.2), fora)
	bloco(Vector3(-W - 0.1, H / 2, 0), Vector3(0.2, H, D * 2), fora)
	bloco(Vector3(W + 0.1, H / 2, 0), Vector3(0.2, H, D * 2), fora)
	parede_vaos(Vector3(-W, 0, 0), Vector3(W, 0, 0), [-2.6, 3.6], reboco, 0.16)
	parede_vaos(Vector3(0.5, 0, 0), Vector3(0.5, 0, D), [2.0], reboco, 0.16)
	bloco(Vector3(0.5, H / 2, -D / 2), Vector3(0.16, H, D), reboco)
	bloco(Vector3(0, H + 0.1, 0), Vector3(W * 2 + 0.4, 0.2, D * 2 + 0.4), escura)
	var vigas: Array = []
	for k in 8: vigas.append(Vector3(-W + 0.75 + k * 1.5, H - 0.12, 0))
	varias(Vector3(0.2, 0.24, D * 2), madeira, vigas, true)
	for p in [Vector2(-W + 0.1, D - 0.1), Vector2(W - 0.1, D - 0.1), Vector2(-W + 0.1, -D + 0.1), Vector2(W - 0.1, -D + 0.1), Vector2(0.5, 0), Vector2(-W + 0.1, 0), Vector2(W - 0.1, 0)]:
		bloco(Vector3(p.x, H / 2, p.y), Vector3(0.24, H, 0.24), madeira, false)
	for z in [-D + 0.12, D - 0.12]: bloco(Vector3(0, 0.08, z), Vector3(W * 2, 0.16, 0.06), madeira, false, false)   # rodapé
	# porta de entrada e saída
	objeto("porta_velha", Vector3(CASA_PORTA_X, 0, D + 0.15), 180, 0.95, false, false)
	saida = marca(Vector3(CASA_PORTA_X, 1.0, D - 0.3), "Sair da casa")
	entrada = Vector3(CASA_PORTA_X, 0.1, D - 1.3); entrada_yaw = 0.0
	# ================= SALA (x -6..0.5, z 0..5)
	var lz := 2.6
	bloco(Vector3(-W + 0.35, 0.75, lz), Vector3(0.7, 1.5, 2.1), pedra)            # lareira: corpo de pedra
	bloco(Vector3(-W + 0.75, 0.35, lz), Vector3(0.12, 0.7, 1.0), cor(Color(0.03, 0.025, 0.02)), false)   # boca escura
	bloco(Vector3(-W + 0.4, 2.25, lz), Vector3(0.6, 1.5, 1.6), pedra, false)
	bloco(Vector3(-W + 0.82, 1.5, lz), Vector3(0.3, 0.12, 2.3), madeira, false)    # consolo
	bloco(Vector3(-W + 1.1, 0.03, lz), Vector3(0.7, 0.06, 1.6), lajes, false)
	fogo(Vector3(-W + 0.6, 0.1, lz), 0.6)
	velas([Vector3(-W + 0.85, 1.56, lz - 0.8), Vector3(-W + 0.85, 1.56, lz - 0.6), Vector3(-W + 0.85, 1.56, lz + 0.7)], 0.16)
	objeto("jug_01", Vector3(-W + 0.85, 1.56, lz + 0.2), 30, 1.0, false, true, false)
	var lenha: Array = []
	for i in 9: lenha.append(Vector3(-W + 0.35, 0.09 + int(i / 3) * 0.16, lz + 1.55 + (i % 3) * 0.17))
	for p in lenha: cilindro(p, 0.075, 0.6, madeira, true, 0.0)
	poltrona(Vector3(-W + 1.55, 0, lz + 1.3), -PI / 2 - 0.35, pele)   # encostada (deixa a porta livre)
	poltrona(Vector3(-W + 2.0, 0, lz - 1.15), -PI / 2 + 0.5, pele)
	tecido(Vector3(-1.9, 0.012, 2.2), Vector2(2.6, 3.2), Vector3(0, 0, 1), cores[0], cores[1], true)
	# mesa mais para dentro: corredor de 1,3 m entre a porta e a lareira (teste percurso "interiores")
	mesa_rustica(Vector3(-1.9, 0, 2.2), Vector2(1.9, 0.85), PI / 2)
	banco(Vector3(-1.25, 0, 2.2), 1.6, false); banco(Vector3(-2.55, 0, 2.2), 1.6, false)
	# tabuleiro (xadrez) e velas na mesa
	var tab := Image.create(8, 8, false, Image.FORMAT_RGB8)
	for y in 8:
		for x in 8: tab.set_pixel(x, y, Color(0.85, 0.78, 0.6) if (x + y) % 2 == 0 else Color(0.18, 0.11, 0.07))
	var mt := StandardMaterial3D.new(); mt.albedo_texture = ImageTexture.create_from_image(tab); mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var tb := bloco(Vector3(-1.9, 0.84, 1.8), Vector3(0.42, 0.03, 0.42), mt, false, false)
	var pecas: Array = []
	for k in 10: pecas.append(Vector3(-1.9 + randf_range(-0.17, 0.17), 0.89, 1.8 + randf_range(-0.17, 0.17)))
	varias(Vector3(0.035, 0.07, 0.035), escura, pecas)
	velas([Vector3(-1.9, 0.83, 2.7), Vector3(-1.8, 0.83, 2.75)], 0.2)
	objeto("wooden_bowl_01", Vector3(-1.95, 0.83, 2.4), 0, 1.0, false, true, false)
	lustre(Vector3(-1.9, 2.25, 2.2), 0.45, H - 0.2)
	tecido(Vector3(-2.0, 1.75, -0.1), Vector2(1.3, 1.6), Vector3(0, 0, 1), cores[0].darkened(0.2), cores[1], false)   # tapeçaria
	objeto("kite_shield", Vector3(0.38, 1.85, 3.6), -90, 0.5, false, true, false)
	objeto("wooden_axe", Vector3(0.36, 1.5, 4.3), -90, 0.9, false, true, false).rotation.z = 0.6
	bau(Vector3(-0.9, 0, D - 0.36), PI)
	janela(Vector3(-1.1, 1.6, D - 0.02), Vector3(0, 0, -1))
	# ================= COZINHA (x 0.5..6, z 0..5)
	var kz := 3.2
	bloco(Vector3(W - 0.4, 0.55, kz), Vector3(0.8, 1.1, 2.2), pedra)
	bloco(Vector3(W - 0.82, 0.4, kz), Vector3(0.1, 0.8, 1.2), cor(Color(0.03, 0.025, 0.02)), false)
	bloco(Vector3(W - 0.45, 2.1, kz), Vector3(0.7, 1.8, 1.7), pedra, false)
	bloco(Vector3(W - 0.9, 1.2, kz), Vector3(0.35, 0.12, 2.4), madeira, false)
	fogo(Vector3(W - 0.55, 0.12, kz), 0.6)
	var cald := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.26; sm.height = 0.42; cald.mesh = sm
	cald.material_override = Materiais.pegar("Ferro"); cald.position = Vector3(W - 0.6, 0.5, kz); add_child(cald)
	cilindro(Vector3(W - 0.6, 0.85, kz), 0.01, 0.6, Materiais.pegar("Ferro"))
	for p in [Vector3(W - 0.9, 1.27, kz - 0.8), Vector3(W - 0.9, 1.27, kz + 0.7)]: objeto("jug_01", p, randf() * 360, 1.0, false, true, false)
	# forno de pão (cúpula de tijolo) no canto
	var tij := Materiais.triplanar("Tijolo", 1.2)
	bloco(Vector3(W - 0.75, 0.4, 0.85), Vector3(1.3, 0.8, 1.3), tij)
	var dom := MeshInstance3D.new(); var sd := SphereMesh.new(); sd.radius = 0.62; sd.height = 0.9; sd.is_hemisphere = true; dom.mesh = sd
	dom.material_override = tij; dom.position = Vector3(W - 0.75, 0.8, 0.85); add_child(dom)
	bloco(Vector3(W - 1.36, 1.0, 0.85), Vector3(0.06, 0.3, 0.4), cor(Color(0.04, 0.03, 0.02)), false)
	# prateleiras com pratos, jarras e tigelas
	for y in [1.35, 1.85]:
		bloco(Vector3(2.6, y, D - 0.2), Vector3(2.2, 0.05, 0.3), madeira, false)
		for k in 4:
			var px := 1.8 + k * 0.52
			if k % 2 == 0: objeto("carved_wooden_plate", Vector3(px, y + 0.18, D - 0.24), 0, 1.0, false, true, false).rotation.x = -1.3
			else: objeto("jug_01" if y > 1.5 else "wooden_bowl_01", Vector3(px, y + 0.03, D - 0.22), randf() * 360, 1.0, false, true, false)
	mesa_rustica(Vector3(3.0, 0, 2.0), Vector2(1.6, 0.8))
	var legumes: Array = [[Color(0.85, 0.45, 0.1), 0.06], [Color(0.7, 0.1, 0.08), 0.05], [Color(0.3, 0.55, 0.15), 0.07], [Color(0.9, 0.82, 0.6), 0.04]]
	for k in 9:
		var lg: Array = legumes[k % legumes.size()]
		var bola := MeshInstance3D.new(); var sb := SphereMesh.new(); sb.radius = lg[1]; sb.height = lg[1] * 2; sb.radial_segments = 8; sb.rings = 4
		bola.mesh = sb; bola.material_override = cor(lg[0], 0.0, 0.6); bola.position = Vector3(2.5 + randf_range(0, 0.6), 0.83 + float(lg[1]), 1.8 + randf_range(-0.2, 0.25)); add_child(bola)
	for k in 2:
		var pao := MeshInstance3D.new(); var cp := CapsuleMesh.new(); cp.radius = 0.08; cp.height = 0.32; pao.mesh = cp
		pao.material_override = cor(Color(0.62, 0.38, 0.16)); pao.position = Vector3(3.5, 0.9, 1.9 + k * 0.2); pao.rotation.z = PI / 2; add_child(pao)
	bloco(Vector3(3.3, 0.83, 2.25), Vector3(0.5, 0.04, 0.3), madeira, false, false)   # tábua de cortar
	bloco(Vector3(3.35, 0.86, 2.25), Vector3(0.26, 0.01, 0.03), Materiais.pegar("Ferro"), false, false)   # faca
	for k in 4:
		pendurado(Vector3(1.6 + k * 0.45, H - 0.25, 1.0), 0.3 if k % 2 == 0 else 0.22, 0.06, Color(0.9, 0.88, 0.78) if k % 2 == 0 else Color(0.3, 0.42, 0.18))
	objeto("wine_barrel_01", Vector3(1.2, 0, 4.3), 0, 0.85, true)
	objeto("wooden_crate_01", Vector3(2.0, 0, 4.4), 15, 0.8, true, true, false)
	for k in 3:   # sacos de farinha/grãos
		var saco := MeshInstance3D.new(); var cs := CapsuleMesh.new(); cs.radius = 0.2; cs.height = 0.6; saco.mesh = cs
		saco.material_override = cor(Color(0.68, 0.6, 0.46)); saco.position = Vector3(1.05 + k * 0.4, 0.3, 3.4); saco.scale = Vector3(1, 1, 0.8); add_child(saco)
	objeto("wicker_basket_01", Vector3(4.4, 0, 0.6), 0, 1.0, false, true, false)
	janela(Vector3(4.6, 1.6, D - 0.02), Vector3(0, 0, -1))
	luz(Vector3(3.0, 2.4, 2.0), Color(1.0, 0.68, 0.38), 0.6, 4.5)
	# ================= QUARTO (x -6..0.5, z -5..0)
	var bx := -3.6; var bz := -D + 1.15
	var cama := [[Vector3(bx, 0.35, bz), Vector3(1.6, 0.25, 2.1), escura], [Vector3(bx, 0.55, bz + 0.05), Vector3(1.5, 0.18, 1.95), cor(Color(0.86, 0.83, 0.76))],
		[Vector3(bx, 0.65, bz + 0.45), Vector3(1.55, 0.06, 1.2), cor(cores[0].darkened(0.1))], [Vector3(bx, 0.7, bz + 0.65), Vector3(1.4, 0.05, 0.7), cor(pele)],
		[Vector3(bx - 0.35, 0.7, bz - 0.75), Vector3(0.6, 0.15, 0.35), cor(Color(0.92, 0.9, 0.84))], [Vector3(bx + 0.35, 0.7, bz - 0.75), Vector3(0.6, 0.15, 0.35), cor(Color(0.92, 0.9, 0.84))],
		[Vector3(bx, 1.1, bz - 1.02), Vector3(1.6, 1.0, 0.08), escura]]
	for c in cama: bloco(c[0], c[1], c[2], false, true)
	for sx in [-0.78, 0.78]:
		for sz in [-1.02, 1.02]: bloco(Vector3(bx + sx, 1.1, bz + sz), Vector3(0.1, 2.2, 0.1), escura, false)
	for sz in [-1.02, 1.02]: bloco(Vector3(bx, 2.17, bz + sz), Vector3(1.66, 0.12, 0.08), escura, false, false)
	for sx in [-0.78, 0.78]: bloco(Vector3(bx + sx, 2.17, bz), Vector3(0.08, 0.12, 2.1), escura, false, false)
	colisao(Vector3(bx, 0.4, bz), Vector3(1.7, 0.8, 2.15))
	for s in [-1.0, 1.0]:
		var mc := Vector3(bx + s * 1.25, 0, -D + 0.4)
		bloco(mc + Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.45), madeira)
		if s < 0: vela(mc + Vector3(0, 0.6, 0.05), 0.15, true)
		else: bloco(mc + Vector3(0.05, 0.64, 0), Vector3(0.22, 0.06, 0.16), cor(Color(0.35, 0.12, 0.08)), false, false)   # livro
	bau(Vector3(-W + 0.42, 0, bz + 0.85), PI / 2)   # encostado na parede (antes no pé da cama, no meio do quarto)
	var arm := Vector3(-W + 0.4, 0, -1.4)
	bloco(arm + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 1.2), escura)
	bloco(arm + Vector3(0.31, 1.0, 0), Vector3(0.02, 1.8, 0.03), cor(Color(0.05, 0.03, 0.02)), false, false)
	bloco(arm + Vector3(0.31, 1.1, -0.1), Vector3(0.03, 0.1, 0.03), Materiais.pegar("Ferro"), false, false)
	bloco(arm + Vector3(0.31, 1.1, 0.1), Vector3(0.03, 0.1, 0.03), Materiais.pegar("Ferro"), false, false)
	var lav := Vector3(0.1, 0, -3.6)   # lavatório com jarra e bacia, espelho em cima
	bloco(lav + Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.9), madeira)
	objeto("wooden_bowl_01", lav + Vector3(0, 0.81, 0.1), 0, 1.3, false, true, false)
	objeto("jug_01", lav + Vector3(0.0, 0.81, -0.3), 90, 1.0, false, true, false)
	bloco(lav + Vector3(0.15, 1.55, 0), Vector3(0.04, 0.7, 0.5), madeira, false, false)
	bloco(lav + Vector3(0.12, 1.55, 0), Vector3(0.02, 0.6, 0.4), cor(Color(0.55, 0.6, 0.62), 0.0, 0.05), false, false)
	tecido(Vector3(-2.0, 0.012, -2.6), Vector2(1.4, 2.0), Vector3(0, 0, 1), cores[1].darkened(0.3), cores[0], true)
	tecido(Vector3(-W + 0.12, 1.7, -3.6), Vector2(1.0, 1.3), Vector3(1, 0, 0), cores[0], cores[1])
	janela(Vector3(-W - 0.0 + 0.02, 1.6, -2.2), Vector3(1, 0, 0))
	# ================= BANHEIRO (x 0.5..6, z -5..0)
	var tc := Vector3(3.8, 0, -3.3)
	var tina := cilindro(tc + Vector3(0, 0.38, 0), 0.75, 0.76, Materiais.triplanar("TabuaEscura", 0.8)); tina.scale = Vector3(1.35, 1, 1)
	(tina.mesh as CylinderMesh).radial_segments = 20; tina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for y in [0.15, 0.6]:
		var aro := cilindro(tc + Vector3(0, y, 0), 0.765, 0.06, Materiais.pegar("Ferro")); aro.scale = Vector3(1.35, 1, 1)
		(aro.mesh as CylinderMesh).radial_segments = 20
	var agua := cilindro(tc + Vector3(0, 0.66, 0), 0.7, 0.02, cor(Color(0.28, 0.24, 0.16), 0.0, 0.05)); agua.scale = Vector3(1.35, 1, 1)
	(agua.mesh as CylinderMesh).radial_segments = 20
	colisao(tc + Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 1.5))
	var vapor := CPUParticles3D.new(); vapor.position = tc + Vector3(0, 0.7, 0); vapor.amount = 14; vapor.lifetime = 3.0
	var qv := QuadMesh.new(); qv.size = Vector2(0.6, 0.6); vapor.mesh = qv
	var mv := StandardMaterial3D.new(); mv.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mv.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mv.vertex_color_use_as_albedo = true
	var gv := GradientTexture2D.new(); gv.fill = GradientTexture2D.FILL_RADIAL; gv.fill_from = Vector2(0.5, 0.5); gv.fill_to = Vector2(0.5, 0.0)
	gv.gradient = Gradient.new(); gv.gradient.set_color(0, Color(1, 1, 1, 1)); gv.gradient.set_color(1, Color(1, 1, 1, 0)); mv.albedo_texture = gv; qv.material = mv
	vapor.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; vapor.emission_box_extents = Vector3(0.8, 0.02, 0.5)
	vapor.direction = Vector3.UP; vapor.spread = 15.0; vapor.gravity = Vector3(0, 0.15, 0); vapor.initial_velocity_min = 0.1; vapor.initial_velocity_max = 0.25
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.3, 1.0]); gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(0.9, 0.88, 0.85, 0.14), Color(1, 1, 1, 0)])
	vapor.color_ramp = gr; vapor.scale_amount_min = 0.8; vapor.scale_amount_max = 1.6; vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vapor)
	var estrado: Array = []
	for k in 5: estrado.append(Vector3(3.8 - 0.4 + k * 0.2, 0.03, -2.05))
	varias(Vector3(0.12, 0.05, 0.55), madeira, estrado)
	objeto("wooden_bucket_01", Vector3(2.4, 0, -4.4), 0, 1.0, true, true, false)
	objeto("wooden_bucket_01", Vector3(5.4, 0, -1.9), 40, 0.8, false, true, false)
	# biombo de treliça entre a porta e a tina
	var tre := Vector3(5.05, 0, -3.3)
	for s in [-1.0, 1.0]: bloco(tre + Vector3(0, 0.9, s * 0.65), Vector3(0.06, 1.8, 0.06), escura, false)
	bloco(tre + Vector3(0, 1.8, 0), Vector3(0.06, 0.06, 1.36), escura, false, false)
	var grade: Array = []
	for k in 6: grade.append(tre + Vector3(0, 0.95, -0.55 + k * 0.22))
	varias(Vector3(0.03, 1.6, 0.025), escura, grade)
	var grade_h: Array = []
	for k in 7: grade_h.append(tre + Vector3(0, 0.25 + k * 0.23, 0))
	varias(Vector3(0.03, 0.025, 1.3), escura, grade_h)
	colisao(tre + Vector3(0, 0.9, 0), Vector3(0.1, 1.8, 1.36))
	# braseiro com pedras quentes
	var br := Vector3(5.3, 0, -0.8)
	for k in 3: bloco(br + Vector3(cos(TAU * k / 3) * 0.2, 0.25, sin(TAU * k / 3) * 0.2), Vector3(0.04, 0.5, 0.04), Materiais.pegar("Ferro"), false, false)
	var bacia := cilindro(br + Vector3(0, 0.55, 0), 0.32, 0.16, Materiais.pegar("Ferro")); (bacia.mesh as CylinderMesh).bottom_radius = 0.2
	var pedras: Array = []
	for k in 8: pedras.append(br + Vector3(randf_range(-0.18, 0.18), 0.66, randf_range(-0.18, 0.18)))
	varias(Vector3(0.09, 0.07, 0.09), cor(Color(0.9, 0.35, 0.1), 2.5), pedras)
	luz(br + Vector3(0, 0.9, 0), Color(1.0, 0.5, 0.2), 1.4, 4.0, false, true)
	# banco com toalhas, lavatório com bacia de cobre, espelho e lanterna
	bloco(Vector3(W - 0.35, 0.4, -3.2), Vector3(0.45, 0.06, 1.4), madeira, true, false)
	for s in [-1.0, 1.0]: bloco(Vector3(W - 0.35, 0.2, -3.2 + s * 0.6), Vector3(0.4, 0.4, 0.06), madeira, false, false)
	for k in 3: bloco(Vector3(W - 0.35, 0.47 + k * 0.06, -3.4 + (k % 2) * 0.05), Vector3(0.34, 0.06, 0.4), cor(Color(0.88, 0.85, 0.78).darkened(k * 0.06)), false, false)
	var lv := Vector3(1.2, 0, -4.55)
	bloco(lv + Vector3(0, 0.42, 0), Vector3(1.0, 0.06, 0.6), madeira)
	for s in [-1.0, 1.0]: bloco(lv + Vector3(s * 0.42, 0.2, 0), Vector3(0.06, 0.4, 0.5), madeira, false, false)
	var cobre := cor(Color(0.72, 0.4, 0.22), 0.0, 0.35); cobre.metallic = 0.85
	var bc := cilindro(lv + Vector3(-0.1, 0.52, 0), 0.26, 0.14, cobre); (bc.mesh as CylinderMesh).bottom_radius = 0.16
	objeto("jug_01", lv + Vector3(0.3, 0.45, 0.05), 200, 1.0, false, true, false)
	bloco(lv + Vector3(0, 1.5, -0.37), Vector3(0.6, 0.75, 0.04), madeira, false, false)
	bloco(lv + Vector3(0, 1.5, -0.34), Vector3(0.5, 0.65, 0.02), cor(Color(0.55, 0.6, 0.62), 0.0, 0.05), false, false)
	for k in 4: pendurado(Vector3(2.0 + k * 0.4, H - 0.25, -0.6), 0.28, 0.06, Color(0.3, 0.42, 0.18).lightened(k * 0.05))
	objeto("wooden_lantern_01", Vector3(W - 0.3, 1.8, -1.2), 0, 1.0, false, true, false)
	luz(Vector3(W - 0.5, 2.0, -1.2), Color(1.0, 0.62, 0.3), 0.9, 4.5, false, true)
	tecido(Vector3(4.0, 0.012, -1.2), Vector2(1.3, 0.8), Vector3(0, 0, 1), Color(0.55, 0.45, 0.3), Color(0.35, 0.25, 0.15), true)
	# ---- o que é de cada família
	match tipo:
		"casa_rosa":   # padeiros: pães por toda a cozinha
			for k in 6:
				var p2 := MeshInstance3D.new(); var cp2 := CapsuleMesh.new(); cp2.radius = 0.09; cp2.height = 0.3; p2.mesh = cp2
				p2.material_override = cor(Color(0.6, 0.36, 0.15)); p2.position = Vector3(2.4 + (k % 3) * 0.3, 1.43 if k < 3 else 1.93, D - 0.35); p2.rotation.z = PI / 2; add_child(p2)
		"casa_joaquim":   # moleiro: sacos de farinha empilhados
			for k in 5:
				var sc := MeshInstance3D.new(); var cs2 := CapsuleMesh.new(); cs2.radius = 0.22; cs2.height = 0.65; sc.mesh = cs2
				sc.material_override = cor(Color(0.88, 0.85, 0.78)); sc.position = Vector3(-1.0 + (k % 3) * 0.45, 0.3 + int(k / 3) * 0.38, -0.6); sc.rotation.z = PI / 2; add_child(sc)
		"casa_davi":   # fazendeiros: cestos, ferramentas
			objeto("wicker_basket_01", Vector3(-0.6, 0, 4.4), 30, 1.0, false, true, false)
			objeto("wooden_ladder", Vector3(-W + 0.3, 0, 0.6), 90, 0.7, false, true, false)
		"casa_henrique":   # vizinhos do cemitério: cruzes e velas por todo lado (medo)
			for p in [Vector3(-W + 0.12, 2.0, 4.2), Vector3(-1.0, 2.0, D - 0.12), Vector3(-W + 0.12, 2.0, -1.5)]:
				bloco(p, Vector3(0.05, 0.5, 0.05), madeira, false, false); bloco(p + Vector3(0, 0.1, 0), Vector3(0.05, 0.05, 0.3) if absf(p.x) > 5 else Vector3(0.3, 0.05, 0.05), madeira, false, false)
			var chao: Array = []
			for k in 8: chao.append(Vector3(-W + 1.0 + randf_range(0, 0.6), 0.0, -0.4 - randf_range(0, 0.3)))
			velas(chao, 0.18)
		"casa_ana":   # noiva: grinalda de flores e vestido em cima da cama
			bloco(Vector3(bx, 0.7, bz + 0.2), Vector3(0.6, 0.04, 1.0), cor(Color(0.95, 0.93, 0.88)), false, false)
			for k in 8:
				var fl := MeshInstance3D.new(); var sf := SphereMesh.new(); sf.radius = 0.04; sf.height = 0.08; sf.radial_segments = 6; sf.rings = 3; fl.mesh = sf
				fl.material_override = cor([Color(0.95, 0.8, 0.85), Color(0.95, 0.9, 0.5), Color(0.9, 0.95, 0.95)][k % 3])
				fl.position = Vector3(bx + cos(TAU * k / 8) * 0.18, 0.74, bz - 0.35 + sin(TAU * k / 8) * 0.18); add_child(fl)
	# lugares para quem estiver em casa: na poltrona perto do fogo, na mesa da cozinha, na mesa da sala
	lugares = [[Vector3(-W + 1.55, 0.05, lz - 0.05), -PI / 2], [Vector3(3.0, 0.05, 2.9), 0.0], [Vector3(-0.7, 0.05, 1.0), -PI / 2]]   # fora dos corredores (porta, quarto e cozinha)

# ------------------------------------------------------------------ AMBIENTE
func _ambiente() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.015, 0.01)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.36, 0.28, 0.2) if clima in ["dia", "amanhecer", "entardecer"] else Color(0.16, 0.12, 0.09)
	e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.35 if clima in ["dia", "amanhecer", "entardecer"] else 1.25; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.18, 0.12, 0.08); e.fog_density = 0.012; e.fog_sky_affect = 0.0
	e.glow_enabled = Settings.quality != "baixo"; e.glow_intensity = 0.6; e.glow_hdr_threshold = 1.2
	e.adjustment_enabled = true; e.adjustment_saturation = 1.0; e.adjustment_contrast = 1.08
	if tipo == "igreja":   # pedra cinza, luz fria de dia e quase escuro à noite (só velas e vitrais)
		e.ambient_light_color = Color(0.4, 0.39, 0.38) if clima in ["dia", "amanhecer", "entardecer"] else Color(0.07, 0.075, 0.1)
		e.fog_light_color = Color(0.2, 0.18, 0.15) if clima in ["dia", "amanhecer", "entardecer"] else Color(0.04, 0.045, 0.07)
		e.fog_density = 0.016; e.adjustment_saturation = 0.92
	ambiente = e
