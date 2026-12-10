class_name Poderes
## Poderes especiais dos heróis (Bloco 6), na tecla "Poder especial" (F / botão do controle). Cada um tem recarga.
## visao   — Elfa: por 10 s marca todas as criaturas por perto, até as escondidas (fantasmas, zumbis na terra),
##           com um brilho verde que se vê através das paredes.
## muralha — Mago: muralha de chamas à frente (6 m de largura) que queima quem passa por ela durante 6 s.
## corte   — Assassina: corte relâmpago, dispara 6 m para a frente invulnerável e corta todos no caminho (45).
## escudo  — Gladiador: por 5 s recebe só 1/5 do dano (bolha azul em volta).
## bencao  — Templário: onda dourada de 6 m que empurra e fere (30; 60 nos mortos-vivos e fantasmas).
## grito   — Viking: grito de guerra que atordoa as criaturas a até 7 m por 3 s (chefes pela metade).
## armadilha — Caçador: armadilha no chão; a primeira criatura que pisar fica presa 4 s e leva 30.
## chuva   — Facas: oito facas para todos os lados (20 cada).
## luz_sagrada — Paladino: cura 40 e fere tudo a até 6 m (25; o dobro nos fantasmas).

const RECARGA := {"visao": 20.0, "muralha": 18.0, "corte": 9.0, "escudo": 16.0, "bencao": 14.0, "grito": 16.0,
	"armadilha": 12.0, "chuva": 11.0, "luz_sagrada": 22.0}
const NOMES := {"visao": "Visão élfica", "muralha": "Muralha de chamas", "corte": "Corte relâmpago", "escudo": "Escudo",
	"bencao": "Bênção", "grito": "Grito de guerra", "armadilha": "Armadilha", "chuva": "Chuva de facas", "luz_sagrada": "Luz sagrada"}
const DASH_DUR := 0.32
const DASH_VEL := 19.0           # ~6 m
const DASH_DANO := 45.0
const MORTOS_VIVOS := ["mumia", "esqueleto", "zumbi", "farao"]

static func usar(h: Heroi, poder: String) -> bool:
	match poder:
		"visao": _visao(h)
		"muralha": _muralha(h)
		"corte": _corte(h)
		"escudo": h.erguer_escudo(5.0)
		"bencao": _onda(h, 6.0, 30.0, Color(1.0, 0.82, 0.4), "morto_vivo")
		"grito": _grito(h)
		"armadilha": _armadilha(h)
		"chuva": _chuva(h)
		"luz_sagrada":
			h.vida = minf(h.vida_max, h.vida + 40.0)
			_onda(h, 6.0, 25.0, Color(1.0, 0.95, 0.7), "fantasma")
		_: return false
	Events.toast.emit(NOMES.get(poder, poder) + "!", "aviso")
	return true

static func _brilho(cor: Color, tam: float, atraves := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(tam, tam); mi.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = cor; m.no_depth_test = atraves
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)]); tx.gradient = g
	m.albedo_texture = tx; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _visao(h: Heroi) -> void:
	for c in h.get_tree().get_nodes_in_group("criaturas"):
		var cr := c as Node3D
		if cr == null or ("estado" in cr and cr.estado == "morto"): continue
		if cr.global_position.distance_to(h.global_position) > 35.0: continue
		var marca := _brilho(Color(0.35, 1.0, 0.45, 0.85), 1.4, true); marca.name = "VisaoElfica"
		marca.add_to_group("visao_elfica")
		cr.add_child(marca); marca.position = Vector3(0, 1.1, 0)
		h.get_tree().create_timer(10.0, false).timeout.connect(func(): if is_instance_valid(marca): marca.queue_free())

static func _muralha(h: Heroi) -> void:
	var m := MuralhaFogo.new(); m.heroi = h
	h.get_parent().add_child(m)
	var frente := Vector3(sin(h.direcao), 0, cos(h.direcao))
	m.global_position = h.global_position + frente * 3.0
	m.rotation.y = h.direcao

static func _frente(h: Heroi) -> Vector3:
	var alvo := h.alvo_travado if (h.alvo_travado and is_instance_valid(h.alvo_travado)) else h._alvo_proximo(10.0, 50.0)
	if alvo:
		var d := alvo.global_position - h.global_position; d.y = 0
		if d.length() > 0.1: return d.normalized()
	var f := -h.cam_base.global_transform.basis.z; f.y = 0
	return f.normalized() if f.length() > 0.1 else Vector3(sin(h.direcao), 0, cos(h.direcao))

static func _corte(h: Heroi) -> void:
	h.comecar_dash(_frente(h))
	var r := _brilho(Color(0.7, 0.85, 1.0, 0.9), 1.6); h.add_child(r); r.position.y = 1.0
	h.get_tree().create_timer(DASH_DUR + 0.1, false).timeout.connect(func(): if is_instance_valid(r): r.queue_free())

static func _criaturas_perto(h: Heroi, raio: float) -> Array:
	var r := []
	for a in h.get_tree().get_nodes_in_group("alvos"):
		if not is_instance_valid(a) or not a.has_method("receber_dano"): continue
		var d: Vector3 = (a as Node3D).global_position - h.global_position; d.y = 0
		if d.length() < raio: r.append(a)
	return r

static func _fantasma(a: Node) -> bool:
	return "dados" in a and a.dados is Dictionary and a.dados.get("flutua", false)

static func _morto_vivo(a: Node) -> bool:
	if _fantasma(a): return true
	if not "tipo" in a: return false
	for t in MORTOS_VIVOS:
		if String(a.tipo).begins_with(t): return true
	return false

## Onda de luz que cresce em volta do herói: fere (e empurra) quem estiver dentro; "extra" dobra o dano.
static func _onda(h: Heroi, raio: float, dano: float, cor: Color, extra: String) -> void:
	for a in _criaturas_perto(h, raio):
		var dobra := _morto_vivo(a) if extra == "morto_vivo" else _fantasma(a)
		a.receber_dano(dano * (2.0 if dobra else 1.0), h.global_position); h.acertos += 1
	_anel(h, raio, cor)

static func _anel(h: Heroi, raio: float, cor: Color) -> void:
	var anel := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.85; t.outer_radius = 1.0
	t.rings = 32; t.ring_segments = 6; anel.mesh = t
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = cor
	anel.material_override = m; anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.get_parent().add_child(anel); anel.global_position = h.global_position + Vector3(0, 0.3, 0)
	anel.scale = Vector3.ONE * 0.5
	var l := OmniLight3D.new(); l.light_color = cor; l.light_energy = 3.0; l.omni_range = raio + 2.0; l.shadow_enabled = false
	l.position.y = 1.0; anel.add_child(l)
	var tw := anel.create_tween().set_parallel()
	tw.tween_property(anel, "scale", Vector3(raio, 1.0, raio), 0.45)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.6)
	tw.tween_property(l, "light_energy", 0.0, 0.6)
	tw.chain().tween_callback(anel.queue_free)

static func _grito(h: Heroi) -> void:
	for a in _criaturas_perto(h, 7.0):
		if a.has_method("atordoar"): a.atordoar(3.0); h.acertos += 1
	_anel(h, 7.0, Color(0.9, 0.85, 0.75, 0.7))

static func _armadilha(h: Heroi) -> void:
	var t := ArmadilhaCacador.new(); t.heroi = h
	h.get_parent().add_child(t); t.global_position = h.global_position + Vector3(sin(h.direcao), 0, cos(h.direcao)) * 1.2

static func _chuva(h: Heroi) -> void:
	var origem := h.global_position + Vector3(0, 1.2, 0)
	for k in 8:
		var a := TAU * k / 8.0 + h.direcao
		h.lancar(origem + Vector3(sin(a), 0, cos(a)) * 0.4, Vector3(sin(a), -0.03, cos(a)), "faca", 20.0, 24.0)

## Bolha translúcida (escudo do Gladiador).
static func bolha(cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1.05; sp.height = 2.1
	sp.radial_segments = 24; sp.rings = 12; mi.mesh = sp
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = cor
	m.rim_enabled = false; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
