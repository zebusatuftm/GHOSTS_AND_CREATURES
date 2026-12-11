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
	ambiente = e
