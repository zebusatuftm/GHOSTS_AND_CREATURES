class_name Cabana
extends Node3D
## Fase 3 — Cabana abandonada da Bruxa (Bloco 4). Referência `referencias/fase3_cabana.webp`: quase tudo no escuro;
## luz fria azulada entrando pelas janelas quebradas com tábuas; teias nas vigas; sofá rasgado, mesa e cadeiras velhas,
## lareira de tijolos, crânio de cervo, quadros tortos, tapete vermelho manchado; corredor escuro ao fundo.
## Planta (Godot: +Z = sul/entrada, -Z = norte), casa de x -8..8, z -10..8, paredes de 3 m e telhado de duas águas:
##   sala (x -8..4, z -2..8) com a porta da frente; cozinha (x 4..8, z -2..8); corredor (x -3..-0.5, z -10..-2);
##   quarto (x -8..-3, z -10..-2); banheiro (x -0.5..8, z -10..-6); escada (x -0.5..8, z -6..-2) que desce ao porão
##   (x -0.5..8, z -10..2, 3,5 m abaixo), onde fica a Bruxa (Prompt 4.3).
## Peças em assets/cenario/cabana (tools/cenario/cabana_pecas.py); paredes, piso, forro e vigas montados aqui.

const PECAS := "res://assets/cenario/cabana/%s.glb"
const H := 3.0                 # altura das paredes
const CUME := 4.4              # altura da cumeeira (meio do telhado, x = 0)
const ESP := 0.2               # espessura das paredes
const PORAO_Y := -3.5
const SPAWN := Vector3(-2.5, 0.1, 18.0)
const ESCADA := Vector3(1.5, 0, -4.0)        # topo da escada (desce para +X)
const BURACO := Rect2(1.4, -4.75, 5.3, 1.5)   # vão da escada no piso (x, z, largura, profundidade)
## Paredes: [x0, z0, x1, z1, [[t, largura, y0, y1], ...]] — t = distância do início até o meio do vão.
const PAREDES := [
	[-8, 8, 8, 8, [[5.5, 1.15, 0.0, 2.2], [2.0, 1.3, 0.9, 2.3], [14.0, 1.3, 0.9, 2.3]]],   # frente (porta e 2 janelas)
	[-8, -10, 8, -10, [[6.0, 0.95, 1.0, 2.15], [2.5, 0.95, 1.0, 2.15]]],                  # fundo (janela do corredor e do quarto)
	[-8, 8, -8, -10, [[7.0, 1.3, 0.9, 2.3]]],                                              # oeste (janela grande da sala)
	[8, 8, 8, -10, [[3.5, 0.95, 1.0, 2.15]]],                                              # leste (janela da cozinha)
	[-8, -2, 8, -2, [[6.0, 1.2, 0.0, 2.2]]],                                              # sala | corredor e escada
	[4, 8, 4, -2, [[2.0, 1.0, 0.0, 2.1]]],                                                 # sala | cozinha
	[-3, -2, -3, -10, [[4.0, 1.0, 0.0, 2.1]]],                                             # corredor | quarto
	[-0.5, -2, -0.5, -10, [[2.0, 1.0, 0.0, 2.1], [6.0, 1.0, 0.0, 2.1]]],                   # corredor | escada e banheiro
	[-0.5, -6, 8, -6, []],                                                                 # escada | banheiro
]

## Inimigos (Prompt 4.2): [tipo, posição, bando]. Zumbis saem da terra no quintal; fantasmas aparecem nos cômodos
## (atravessam paredes); o palhaço espera na cozinha escura; no porão, a cria e mais uma zumbi (a Bruxa no 4.3).
const CRIATURAS := [
	["zumbi", Vector3(-8.5, 0, 12.5), "quintal"], ["zumbi_mulher", Vector3(5.5, 0, 13.0), "quintal"],
	["zumbi", Vector3(10.5, 0, 9.5), "quintal"],
	["fantasma", Vector3(-5.6, 0, 4.6), "sala"], ["fantasma_2", Vector3(2.2, 0, 5.0), "sala"],
	["palhaco", Vector3(6.6, 0, 0.6), ""],
	["capa", Vector3(-6.0, 0.4, -8.3), ""],
	["espectro", Vector3(5.2, 0, -8.6), ""],
	["fada_ma", Vector3(-1.8, 0, -8.0), ""],
	["cria", Vector3(2.0, PORAO_Y, -8.4), "porao"], ["zumbi_mulher", Vector3(6.6, PORAO_Y, 0.6), "porao"],
	["bruxa", Vector3(3.6, PORAO_Y, -6.2), "porao"],
]
## Cantos do porão onde a Bruxa reaparece depois de sumir na fumaça (Prompt 4.3).
var piso := "madeira"   # som dos passos (Prompt 7.3)
var pontos_bruxa := [Vector3(1.0, PORAO_Y, -9.0), Vector3(6.9, PORAO_Y, -9.0), Vector3(1.0, PORAO_Y, 0.9),
	Vector3(3.6, PORAO_Y, -7.0), Vector3(1.0, PORAO_Y, -5.6)]
const ANA_POS := Vector3(7.0, PORAO_Y, -9.1)
var bruxa: Criatura
var ana: Node3D                    # a noiva do Lucas, presa no porão
var ana_livre := false
var placa_fim: StaticBody3D
var barra_chefe: VBoxContainer
var _barra_nome: Label
var _barra_vida: ProgressBar
var criaturas: Array = []
var volta := SPAWN                 # ponto de volta quando o herói cai (passa a ser a sala depois de entrar)
var sustos := {}                   # sustos que já aconteceram
var porta_frente: Node3D
var mulher_branco: AnimShader      # aparição no fim do corredor
var _mulher_t := -1.0
var heroi: Heroi
var hud: Control
var conversa: Conversa
var lua: DirectionalLight3D
var ambiente: WorldEnvironment
var placa_volta: StaticBody3D
var brasas: OmniLight3D
var _cenas := {}
var _panos: Array = []          # névoa clara atrás das janelas: só aparece com a câmera dentro da casa
var _perto: Node3D
var _t := 0.0

func _init(nome_heroi := "guerreiro_6") -> void:
	name = "Cabana"
	heroi = Heroi.new(); heroi.nome_heroi = nome_heroi; heroi.name = "Heroi"

func _ready() -> void:
	Audio.trilha("cabana", "cabana", [["sussurro", 2.5, 6.0, -4.0], ["sussurro", 2.5, 6.0, -4.0], ["sussurro", 4.0, 9.0, -2.0],
		["grito", 18.0, 30.0, 8.0]])   # Prompt 7.3: sussurros perto e gritos ao longe
	seed(9)
	_ambiente()
	_exterior()
	_casa()
	_porao()
	_mobilia()
	add_child(heroi)
	heroi.spawn(SPAWN, 0.0)
	heroi.morreu.connect(_heroi_caiu)
	_criaturas()
	var camada := CanvasLayer.new(); camada.name = "Interface"; add_child(camada)
	hud = load("res://scripts/interface/hud.gd").new(); hud.heroi = heroi; camada.add_child(hud)
	conversa = Conversa.new(); conversa.heroi = heroi; camada.add_child(conversa)
	_barra_do_chefe(camada)
	placa_volta = _placa(Vector3(0.4, 0, 20.0), 200.0, "Voltar ao vilarejo")
	Events.toast.emit("A cabana abandonada. Dizem que a Bruxa canta no porão.", "aviso")

# ------------------------------------------------------------------ PEÇAS
func _cena(caminho: String) -> PackedScene:
	if not _cenas.has(caminho): _cenas[caminho] = load(caminho)
	return _cenas[caminho]

## Coloca uma peça. colisao: "caixa" (pela caixa da malha) ou "".
func colocar(nome: String, pos: Vector3, rot_graus := 0.0, colisao := "", escala := 1.0, caminho := PECAS) -> Node3D:
	var n: Node3D = _cena(caminho % nome).instantiate()
	n.position = pos; n.rotation.y = deg_to_rad(rot_graus); n.scale = Vector3.ONE * escala
	add_child(n)
	Materiais.aplicar(n)
	if colisao == "caixa":
		var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.collision_mask = 0
		n.add_child(corpo)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var bb := m.get_aabb(); var bs := BoxShape3D.new(); bs.size = bb.size
			var f := CollisionShape3D.new(); f.shape = bs
			f.transform = corpo.global_transform.affine_inverse() * m.global_transform * Transform3D(Basis(), bb.get_center())
			corpo.add_child(f)
	return n

## Caixa sólida (parede, piso, viga) com material triplanar e colisão opcional.
func bloco(centro: Vector3, tam: Vector3, mat: Material, colide := true, sombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = tam; mi.mesh = b
	mi.material_override = mat; mi.position = centro
	if not sombra: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if colide:
		var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; c.position = centro
		var f := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = tam; f.shape = s; c.add_child(f); add_child(c)
	return mi

## Parede reta de (x0,z0) a (x1,z1), do piso (y0) até y0+alt, com vãos de portas e janelas.
func parede(x0: float, z0: float, x1: float, z1: float, vaos: Array, mat: Material, y0 := 0.0, alt := H) -> void:
	var a := Vector2(x0, z0); var b := Vector2(x1, z1)
	var L := a.distance_to(b); var d := (b - a) / L
	var em_x := absf(d.x) > 0.5
	var pedaco := func(t0: float, t1: float, ya: float, yb: float) -> void:
		if t1 - t0 < 0.01 or yb - ya < 0.01: return
		var e0 := ESP * 0.5 if t0 <= 0.0 else 0.0; var e1 := ESP * 0.5 if t1 >= L else 0.0   # cantos fechados
		var meio := a + d * ((t0 - e0 + t1 + e1) * 0.5); var comp := t1 - t0 + e0 + e1
		var tam := Vector3(comp, yb - ya, ESP) if em_x else Vector3(ESP, yb - ya, comp)
		bloco(Vector3(meio.x, (ya + yb) * 0.5, meio.y), tam, mat)
	var ordem := vaos.duplicate(); ordem.sort_custom(func(p, q): return p[0] < q[0])
	var t := 0.0
	for v in ordem:
		var ta: float = v[0] - v[1] * 0.5; var tb: float = v[0] + v[1] * 0.5
		pedaco.call(t, ta, y0, y0 + alt)
		pedaco.call(ta, tb, y0, y0 + v[2])            # embaixo da janela
		pedaco.call(ta, tb, y0 + v[3], y0 + alt)      # em cima do vão
		t = tb
	pedaco.call(t, L, y0, y0 + alt)

# ------------------------------------------------------------------ CASA
func _casa() -> void:
	var tabua := Materiais.triplanar("TabuaEscura", 1.8)
	var mat_piso := Materiais.triplanar("Piso", 2.2)
	var viga := Materiais.triplanar("Madeira", 1.6)
	# piso (com o vão da escada)
	var r := BURACO
	for pc in [[Vector2(-8, -10), Vector2(16, r.position.y + 10)], [Vector2(-8, r.end.y), Vector2(16, 8 - r.end.y)],
			[Vector2(-8, r.position.y), Vector2(r.position.x + 8, r.size.y)], [Vector2(r.end.x, r.position.y), Vector2(8 - r.end.x, r.size.y)]]:
		var p0: Vector2 = pc[0]; var tm: Vector2 = pc[1]
		bloco(Vector3(p0.x + tm.x / 2, -0.15, p0.y + tm.y / 2), Vector3(tm.x, 0.3, tm.y), mat_piso)
	for p in PAREDES: parede(p[0], p[1], p[2], p[3], p[4], tabua)
	# oitões (triângulos acima das paredes da frente e do fundo)
	for z: float in [8.0, -10.0]: _triangulo(z, tabua)
	# telhado: forro inclinado por dentro e telhas por fora
	var ang := atan2(CUME - H, 8.0); var comp := 8.0 / cos(ang) + 0.6
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 4.0, (H + CUME) * 0.5, -1.0)
		var forro := bloco(c, Vector3(comp, 0.06, 18.6), tabua, false)
		forro.rotation.z = -s * ang
		var telha := bloco(c + Vector3(0, 0.12, 0).rotated(Vector3.BACK, -s * ang), Vector3(comp, 0.12, 19.2), Materiais.triplanar("Telhado", 2.6), false)
		telha.rotation.z = -s * ang
	# vigas (tesouras) atravessando a casa, como na referência
	for z in [6.0, 3.0, 0.0, -3.5, -7.0]:
		bloco(Vector3(0, H + 0.08, z), Vector3(16, 0.22, 0.22), viga, false)
		bloco(Vector3(0, (H + CUME) * 0.5, z), Vector3(0.18, CUME - H, 0.18), viga, false)
	bloco(Vector3(0, CUME - 0.12, -1.0), Vector3(0.22, 0.22, 18.4), viga, false)    # cumeeira
	# corrimão em volta do vão da escada
	bloco(Vector3(r.get_center().x, 0.5, r.position.y - 0.05), Vector3(r.size.x, 1.0, 0.06), viga)
	bloco(Vector3(r.get_center().x + 0.6, 0.5, r.end.y + 0.05), Vector3(r.size.x - 1.2, 1.0, 0.06), viga)
	bloco(Vector3(r.end.x + 0.05, 0.5, r.get_center().y), Vector3(0.06, 1.0, r.size.y), viga)

func _triangulo(z: float, mat: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado: float in [-1.0, 1.0]:
		var zz := z + lado * ESP * 0.5
		var pts := [Vector3(-8.1, H, zz), Vector3(8.1, H, zz), Vector3(0, CUME + 0.05, zz)]
		if lado > 0: pts.reverse()
		st.set_normal(Vector3(0, 0, lado))
		for p in pts: st.add_vertex(p)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat; add_child(mi)

# ------------------------------------------------------------------ PORÃO (chefe no Prompt 4.3)
func _porao() -> void:
	var pedra := Materiais.triplanar("Pedra", 2.4)
	var y := PORAO_Y
	bloco(Vector3(3.75, y - 0.15, -4.0), Vector3(8.9, 0.3, 12.4), Materiais.triplanar("Lama", 2.0))
	parede(-0.5, 2, 8, 2, [], pedra, y, -y - 0.3); parede(-0.5, -10, 8, -10, [], pedra, y, -y - 0.3)
	parede(-0.5, 2, -0.5, -10, [], pedra, y, -y - 0.3); parede(8, 2, 8, -10, [], pedra, y, -y - 0.3)
	# velas da Bruxa no porão (luz quente e fraca; o chefe chega no Prompt 4.3)
	var vela := OmniLight3D.new(); vela.position = Vector3(3.8, y + 1.2, -7.0); vela.light_color = Color(1.0, 0.55, 0.25)
	vela.light_energy = 0.9; vela.omni_range = 7.5; vela.shadow_enabled = false; add_child(vela)
	for z in [0.0, -3.0, -6.0, -9.0]:
		bloco(Vector3(3.75, -0.45, z), Vector3(8.5, 0.25, 0.25), Materiais.triplanar("Madeira", 1.6), false)

# ------------------------------------------------------------------ EXTERIOR
func _exterior() -> void:
	# chão de lama e folhas em volta (fora da casa)
	var lama := Materiais.triplanar("Lama", 3.0)
	for pc in [[Vector3(0, -0.2, 22), Vector3(70, 0.4, 28)], [Vector3(0, -0.2, -27), Vector3(70, 0.4, 34)],
			[Vector3(-22, -0.2, -1), Vector3(28, 0.4, 18)], [Vector3(22, -0.2, -1), Vector3(28, 0.4, 18)]]:
		bloco(pc[0], pc[1], lama)
	# mata morta em volta (peças da floresta), mais fechada atrás da casa
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var variantes := ["arvore_morta", "arvore_morta_b", "arvore_morta_c", "arvore_morta_fina"]
	for k in 46:
		var a := rng.randf() * TAU; var dist := rng.randf_range(16.5, 30.0)
		var p := Vector3(cos(a) * dist * 1.1, 0, sin(a) * dist - 1.0)
		if p.z > 10.0 and absf(p.x + 2.5) < 4.0: continue      # caminho até a porta
		colocar(variantes[k % 4], p + Vector3(0, -0.3, 0), rng.randf() * 360, "", rng.randf_range(0.8, 1.15), "res://assets/cenario/floresta/%s.glb")
	# limites invisíveis da clareira (a mata morta fica do lado de fora)
	for lim in [[Vector3(0, 2, 22), Vector3(30, 4, 0.5)], [Vector3(0, 2, -16), Vector3(30, 4, 0.5)],
			[Vector3(-15, 2, 3), Vector3(0.5, 4, 38)], [Vector3(15, 2, 3), Vector3(0.5, 4, 38)]]:
		var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; c.position = lim[0]
		var f := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = lim[1]; f.shape = bx; c.add_child(f); add_child(c)
	# varanda: degrau de tábuas na porta
	bloco(Vector3(-2.5, -0.1, 8.9), Vector3(3.0, 0.2, 1.6), Materiais.triplanar("Tabua", 1.5))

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

# ------------------------------------------------------------------ MOBÍLIA (composição da referência na sala)
func _mobilia() -> void:
	# sala: sofá rasgado à esquerda (sob a janela oeste), mesinha, tapete; mesa e cadeiras à direita; lareira na parede leste
	colocar("tapete", Vector3(-3.2, 0.0, 3.4), 8)
	colocar("sofa", Vector3(-6.7, 0, 1.4), 90, "caixa")
	colocar("mesa_centro", Vector3(-4.4, 0, 3.4), 94, "caixa")
	colocar("prato_caneca", Vector3(-4.5, 0.45, 3.2), 20)
	colocar("lareira", Vector3(3.5, 0, 0.2), -90, "caixa")
	colocar("quadro_b", Vector3(3.85, 2.25, 0.3), -90).rotation.z = deg_to_rad(4)
	colocar("mesa", Vector3(0.9, 0, 1.2), 90, "caixa")
	colocar("lanterna_mesa", Vector3(0.8, 0.78, 1.6), 0)
	colocar("cadeira", Vector3(0.0, 0, 1.8), 90, "caixa")
	colocar("cadeira", Vector3(1.85, 0, 0.6), -90, "caixa")
	colocar("cadeira", Vector3(1.1, 0, 2.55), 170, "caixa")
	var caida := colocar("cadeira", Vector3(-0.8, 0.23, 0.4), 30, "")
	caida.rotation = Vector3(deg_to_rad(-90), deg_to_rad(30), 0)
	colocar("lampiao_teto", Vector3(0.9, H, 1.2), 0)
	colocar("cranio_cervo", Vector3(1.4, 2.15, -1.86), 0)
	colocar("quadro", Vector3(-4.6, 2.0, -1.88), 0).rotation.z = deg_to_rad(-9)
	colocar("estante", Vector3(-6.6, 0, -1.7), 0, "caixa")
	# janelas com tábuas nos vãos
	colocar("janela_tabuas", Vector3(-7.95, 1.6, 1.0), 90)
	colocar("janela_tabuas", Vector3(-6.0, 1.6, 7.95), 180)
	colocar("janela_tabuas", Vector3(6.0, 1.6, 7.95), 180)
	colocar("janela_tabuas_b", Vector3(-2.0, 1.575, -9.95), 0)
	colocar("janela_tabuas_b", Vector3(-5.5, 1.575, -9.95), 0)
	colocar("janela_tabuas_b", Vector3(7.95, 1.575, 4.5), -90)
	# portas velhas (entreabertas)
	porta_frente = colocar("porta_velha", Vector3(-3.05, 0, 8.0), 200)
	colocar("porta_velha", Vector3(-3.0, 0, -5.45), -70)
	colocar("porta_velha", Vector3(-0.5, 0, -7.45), 120)
	# corredor: quadro torto e teias
	colocar("quadro", Vector3(-2.88, 1.8, -4.0), 90).rotation.z = deg_to_rad(12)
	# quarto
	colocar("cama", Vector3(-6.2, 0, -8.8), 0, "caixa")
	colocar("armario", Vector3(-3.45, 0, -8.6), -90, "caixa")
	colocar("cadeira", Vector3(-7.4, 0, -4.0), 60, "caixa")
	# banheiro
	colocar("banheira", Vector3(5.6, 0, -9.3), 0, "caixa")
	colocar("pia", Vector3(1.2, 0, -9.65), 0, "caixa")
	# escada para o porão
	colocar("escada_porao", ESCADA, 90, "")
	_rampa_escada()
	# cozinha: mesa, barris e caixotes (Poly Haven)
	colocar("mesa", Vector3(6.2, 0, 3.0), 0, "caixa", 0.8)
	var props := "res://assets/props/%s/%s.gltf"
	for pr in [["wine_barrel_01", Vector3(7.3, 0, -1.2)], ["wooden_crate_01", Vector3(4.8, 0, -1.3)], ["wooden_bucket_01", Vector3(7.4, 0, 6.8)]]:
		var arq: String = "res://assets/props/%s/%s.gltf" % [pr[0], pr[0]]
		if not ResourceLoader.exists(arq): arq = "res://assets/props/%s/%s.glb" % [pr[0], pr[0]]
		if ResourceLoader.exists(arq):
			var n: Node3D = load(arq).instantiate(); n.position = pr[1]; add_child(n)
	# teias nos cantos das vigas
	for t in [[Vector3(-7.9, H, 6.0), 90.0], [Vector3(3.9, H, 0.0), -90.0], [Vector3(-2.9, H, -3.5), 90.0],
			[Vector3(-0.6, H, -7.0), -90.0], [Vector3(-7.9, H, -7.0), 90.0], [Vector3(7.9, H, 3.0), -90.0]]:
		colocar("teia" if randf() < 0.5 else "teia_b", t[0], t[1])
	for z in [3.0, 0.0, -3.5]:
		colocar("teia_b", Vector3(randf_range(-3, 3), H + 0.1, z), randf() * 360)
	# teias grandes no enquadramento da referência (canto da janela oeste, viga da sala, porta do corredor)
	colocar("teia", Vector3(-7.85, H - 0.05, 2.4), 90, "", 1.7)
	colocar("teia_b", Vector3(-4.0, H + 0.05, 3.0), 0, "", 1.8)
	colocar("teia", Vector3(-1.35, 2.3, -1.95), 0, "", 1.0)
	colocar("teia_b", Vector3(2.5, H + 0.05, 0.0), 30, "", 1.6)
	# brasas fracas na lareira (o único calor da casa)
	# luar entrando pelas janelas: um foco frio por janela (sem sombra, barato), com raio na névoa volumétrica
	for j in [[Vector3(-6.0, 2.6, 9.4), Vector3.FORWARD], [Vector3(6.0, 2.6, 9.4), Vector3.FORWARD],
			[Vector3(-9.4, 2.6, 1.0), Vector3.RIGHT], [Vector3(9.4, 2.6, 4.5), Vector3.LEFT],
			[Vector3(-2.0, 2.6, -11.4), Vector3.BACK], [Vector3(-5.5, 2.6, -11.4), Vector3.BACK]]:
		var f := SpotLight3D.new(); add_child(f)
		var alvo: Vector3 = j[0] + (j[1] as Vector3) * 4.0 + Vector3(0, -2.2, 0)
		f.look_at_from_position(j[0], alvo)
		f.light_color = Color(0.55, 0.65, 0.95); f.light_energy = 9.0; f.spot_range = 10.0; f.spot_angle = 32.0
		f.spot_attenuation = 1.2; f.light_volumetric_fog_energy = 1.5; f.shadow_enabled = false
	# lá fora das janelas: um pano de névoa iluminada pela lua (sem luz, só cor), como a janela clara da referência
	var nevoa := StandardMaterial3D.new(); nevoa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nevoa.albedo_color = Color(0.2, 0.25, 0.36); nevoa.disable_receive_shadows = true
	# (uma face só, virada para dentro da casa: de fora não aparece)
	for j in [[Vector3(-6.0, 1.6, 12.0), 180.0], [Vector3(6.0, 1.6, 12.0), 180.0], [Vector3(-12.0, 1.6, 1.0), 90.0],
			[Vector3(12.0, 1.6, 4.5), -90.0], [Vector3(-2.0, 1.6, -14.0), 0.0], [Vector3(-5.5, 1.6, -14.0), 0.0]]:
		var q := MeshInstance3D.new(); var pm := QuadMesh.new(); pm.size = Vector2(7, 5); q.mesh = pm
		q.material_override = nevoa; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = j[0]; q.rotation_degrees.y = j[1]; add_child(q); _panos.append(q)
	# luz rebatida fraca e fria (sem sombra): deixa ler a mesa e o fundo da sala no escuro, como na referência
	for r in [[Vector3(0.6, 2.4, 1.4), 0.8, 5.5], [Vector3(-3.6, 2.5, 4.4), 0.6, 6.0], [Vector3(-2.0, 2.4, -5.0), 0.35, 4.0]]:
		var o := OmniLight3D.new(); o.position = r[0]; o.light_energy = r[1]; o.omni_range = r[2]
		o.light_color = Color(0.5, 0.58, 0.8); o.shadow_enabled = false; o.light_volumetric_fog_energy = 0.0; add_child(o)
	brasas = OmniLight3D.new(); brasas.light_color = Color(1.0, 0.38, 0.12); brasas.light_energy = 0.35; brasas.omni_range = 2.6
	brasas.position = Vector3(3.3, 0.3, 0.2); brasas.shadow_enabled = false; add_child(brasas)

## A escada visual é só degraus; o herói desce por uma rampa invisível.
func _rampa_escada() -> void:
	var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; add_child(c)
	var f := CollisionShape3D.new(); var b := BoxShape3D.new()
	var comp := Vector2(5.0, -PORAO_Y).length()
	b.size = Vector3(comp, 0.2, 1.3); f.shape = b; c.add_child(f)
	c.position = ESCADA + Vector3(2.5, PORAO_Y * 0.5 - 0.1, 0); c.rotation.z = atan2(PORAO_Y, 5.0)

# ------------------------------------------------------------------ AMBIENTE
func _ambiente() -> void:
	ambiente = WorldEnvironment.new(); var e := Environment.new(); ambiente.environment = e; add_child(ambiente)
	var ceu := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/ceu_noite.gdshader")
	var dir_lua := Vector3(-0.55, 0.45, 0.7).normalized()
	sm.set_shader_parameter("lua_dir", dir_lua); ceu.sky_material = sm
	e.background_mode = Environment.BG_SKY; e.sky = ceu
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.25, 0.27, 0.32); e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.45; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.05, 0.06, 0.08); e.fog_density = 0.012; e.fog_sky_affect = 0.3
	# raios de luar entrando pelas janelas (névoa volumétrica: só Médio/Alto)
	if Settings.quality != "baixo" and not OS.has_environment("GC_SEM_VOL"):
		e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.035; e.volumetric_fog_albedo = Color(0.6, 0.66, 0.78)
		e.volumetric_fog_length = 24.0; e.volumetric_fog_ambient_inject = 0.0
	e.adjustment_enabled = true; e.adjustment_saturation = 0.7; e.adjustment_contrast = 1.15
	e.glow_enabled = Settings.quality != "baixo"; e.glow_intensity = 0.4; e.glow_hdr_threshold = 1.3
	lua = DirectionalLight3D.new(); lua.name = "Lua"; add_child(lua)
	lua.look_at_from_position(Vector3.ZERO, -dir_lua)
	lua.light_color = Color(0.58, 0.68, 0.95); lua.light_energy = 1.1; lua.light_volumetric_fog_energy = 2.5
	lua.shadow_enabled = true; lua.directional_shadow_max_distance = 32.0; lua.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

# ------------------------------------------------------------------ INIMIGOS E SUSTOS (Prompt 4.2)
func _criaturas() -> void:
	for c in CRIATURAS:
		var cr := Criatura.new(c[0], c[1] + Vector3(0, 0.05, 0), randf() * TAU, c[2])
		cr.heroi = heroi; cr.alcance_visivel = 18.0; cr.mesmo_andar = true
		add_child(cr); criaturas.append(cr)
		if c[0] == "bruxa": bruxa = cr; cr.morreu.connect(func(_c): _bruxa_vencida())
	_ana()
	# a "mulher de branco" (aparição, não luta): espera no fim do corredor
	mulher_branco = AnimShader.new("res://assets/modelos/criaturas/fantasma_4.glb", 2,
		{"forca_base": 0.16, "forca_borda": 0.8})
	mulher_branco.raiz.position = Vector3(-1.75, 0.15, -9.2); mulher_branco.raiz.visible = false; add_child(mulher_branco.raiz)

func _heroi_caiu() -> void:
	Events.toast.emit("Você caiu... voltando em 3 segundos.", "aviso")
	get_tree().create_timer(2.5, false).timeout.connect(func():
		for cr in criaturas: (cr as Criatura).reiniciar())
	get_tree().create_timer(3.0, false).timeout.connect(func(): if is_instance_valid(heroi): heroi.spawn(volta, 0.0 if volta == SPAWN else (-PI / 2 if volta.z < -2.0 else PI)))

func dentro_da_casa(p: Vector3) -> bool:
	return p.x > -8.0 and p.x < 8.0 and p.z > -10.0 and p.z < 8.0 and p.y > -1.0

## Sustos de uma vez só, pelo lugar onde o herói está.
func _sustos(dt: float) -> void:
	var h := heroi.global_position
	if not sustos.has("porta") and dentro_da_casa(h) and h.z < 6.0:
		sustos["porta"] = true; volta = Vector3(-2.5, 0.1, 6.5)
		var tw := create_tween(); tw.tween_property(porta_frente, "rotation:y", deg_to_rad(360.0), 0.18)
		Audio.sfx("porta_bate", porta_frente.global_position, 4.0)
		tw.tween_interval(5.0); tw.tween_property(porta_frente, "rotation:y", deg_to_rad(200.0), 2.5)
		Events.toast.emit("BAM! A porta bateu atrás de você.", "aviso")
	if not sustos.has("corredor") and h.x > -3.0 and h.x < -0.5 and h.z < -2.6 and h.z > -9.0:
		sustos["corredor"] = true; _mulher_t = 0.0; mulher_branco.raiz.visible = true; mulher_branco.sumir(1.0)
	if _mulher_t >= 0.0:   # aparece no fim do corredor, olha, avança de repente e some na frente do herói
		_mulher_t += dt
		var m := mulher_branco.raiz
		var d := h - m.global_position; d.y = 0
		m.rotation.y = atan2(d.x, d.z)
		if _mulher_t < 0.7: mulher_branco.sumir(1.0 - _mulher_t / 0.7)
		elif _mulher_t < 1.8: pass
		elif d.length() > 1.3 and _mulher_t < 3.2:
			m.global_position += d.normalized() * minf(d.length(), 9.0 * dt); mulher_branco.set_state("run")
		else:
			mulher_branco.sumir(clampf((_mulher_t - 3.0) / 0.3, 0.0, 1.0))
			if _mulher_t > 3.4:
				_mulher_t = -1.0; m.visible = false
				Events.toast.emit("Uma voz de moça: \"Lucas...?\" — e o corredor fica vazio.", "aviso")
		mulher_branco.update(dt, 1.0 if _mulher_t > 1.8 else 0.0)
	if not sustos.has("escada") and h.distance_to(ESCADA) < 2.2:
		sustos["escada"] = true
		var tw := create_tween(); tw.tween_property(brasas, "light_energy", 0.0, 0.4)
		set_meta("brasas_apagadas", true); Audio.sfx("fumaca", heroi.global_position, 0.0)
		Events.toast.emit("O fogo da lareira apaga sozinho. Lá embaixo, alguém canta.", "aviso")
	if not sustos.has("porao") and h.y < PORAO_Y + 1.0:
		sustos["porao"] = true; volta = Vector3(0.2, 0.1, -4.0)   # volta no alto da escada (de frente para ela)
		if not ana_livre: Events.toast.emit("A Ana está presa no canto do porão! A Bruxa canta para ela...", "aviso")

# ------------------------------------------------------------------ CHEFE: A BRUXA (Prompt 4.3)
## A Ana fica no canto do porão, de joelhos, com correntes (só fala depois que a Bruxa cai).
func _ana() -> void:
	var pa := Personagem.criar("npc_3"); ana = Node3D.new(); ana.name = "Ana"; add_child(ana)
	ana.position = ANA_POS; ana.rotation.y = deg_to_rad(-140)
	ana.add_child(pa.root); pa.root.scale = Vector3.ONE * 0.93
	ana.set_meta("anim", pa.anim); (pa.anim as Object).call("set_state", "defeat")
	ana.set_meta("titulo", "Falar com a Ana")
	var ferro := Materiais.pegar("Ferro")
	for k in 2:   # correntes presas na parede
		var cor := MeshInstance3D.new(); var cil := CylinderMesh.new(); cil.top_radius = 0.025; cil.bottom_radius = 0.025; cil.height = 1.4
		cor.mesh = cil; cor.material_override = ferro; cor.position = Vector3(7.3 + k * 0.4 - 0.2, PORAO_Y + 1.1, -9.75); cor.rotation.x = 0.5
		add_child(cor)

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
	var cheio := StyleBoxFlat.new(); cheio.bg_color = Color(0.45, 0.12, 0.5)
	_barra_vida.add_theme_stylebox_override("background", fundo); _barra_vida.add_theme_stylebox_override("fill", cheio)
	barra_chefe.add_child(_barra_vida)
	camada.add_child(barra_chefe)

func _atualizar_barra() -> void:
	var luta := bruxa != null and bruxa.estado == "luta"
	barra_chefe.visible = luta and hud.visible and Cinematica.ativa == null
	Audio.modo_luta(luta)
	if luta: _barra_nome.text = bruxa.nome; _barra_vida.max_value = bruxa.dados.vida; _barra_vida.value = bruxa.vida

## Bruxa vencida: os bichos do porão se desfazem, a Ana fica livre e aparece a placa de volta.
func _bruxa_vencida() -> void:
	Missoes.concluir("cabana")
	for c in criaturas:
		var cr := c as Criatura
		if cr != bruxa and cr.estado != "morto" and cr.global_position.y < -1.0: cr._morrer()
	for f in get_tree().get_nodes_in_group("feiticos"): f.queue_free()
	ana_livre = true; ana.add_to_group("interagiveis"); (ana.get_meta("anim") as Object).call("set_state", "idle")
	placa_fim = _placa(Vector3(7.4, PORAO_Y, -1.2), 160.0, "Voltar ao vilarejo com a Ana")
	get_tree().create_timer(2.5, false).timeout.connect(func():
		Events.toast.emit("As correntes da Ana caem. Fale com ela e voltem ao vilarejo.", "aviso"))

# ------------------------------------------------------------------ JOGO
func _physics_process(dt: float) -> void:
	_t += dt
	if brasas and not has_meta("brasas_apagadas"): brasas.light_energy = 0.3 + 0.08 * sin(_t * 7.0) + 0.05 * sin(_t * 13.0)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var cp := cam.global_position
		var dentro := cp.x > -8.0 and cp.x < 8.0 and cp.z > -10.0 and cp.z < 8.0
		if _panos.size() and _panos[0].visible != dentro:
			for q in _panos: q.visible = dentro
	if ana: (ana.get_meta("anim") as Object).call("update", dt, 0.0)
	if heroi == null or heroi.morto: return
	_sustos(dt)
	if conversa.ocupada() or Cinematica.ativa != null:
		conversa.mostrar_dica("")
		if Cinematica.ativa != null: barra_chefe.visible = false
		return
	var perto: Node3D = null
	for n2 in get_tree().get_nodes_in_group("interagiveis"):
		if (n2 as Node3D).global_position.distance_to(heroi.global_position) < 2.4: perto = n2
	_perto = perto
	conversa.mostrar_dica(String(perto.get_meta("titulo", "")) if perto else "")
	_atualizar_barra()
	if perto == ana and Input.is_action_just_pressed("interact"):
		conversa.falar("Ana", ["Você... você me achou! A Bruxa me levou da floresta, disse que eu seria a noiva dela no túmulo.",
			"Ela falava de um Feiticeiro sem cabeça... e de uma pirâmide no deserto. O mal vem de lá.",
			"Me leve para casa, por favor. O Lucas deve estar desesperado."])
		return
	if (perto == placa_volta or perto == placa_fim) and Input.is_action_just_pressed("interact"):
		var main := get_parent()
		if main and main.has_method("iniciar_vilarejo"): main.iniciar_vilarejo.call_deferred(heroi.nome_heroi, Missoes.clima_vilarejo(), "norte")
