class_name Poderes
## Poderes especiais dos heróis (Bloco 6), na tecla "Poder especial" (F / botão do controle). Cada um tem recarga.
## visao   — Elfa: por 10 s marca todas as criaturas por perto, até as escondidas (fantasmas, zumbis na terra),
##           com um brilho verde que se vê através das paredes.
## muralha — Mago: muralha de chamas à frente (6 m de largura) que queima quem passa por ela durante 6 s.

const RECARGA := {"visao": 20.0, "muralha": 18.0}
const NOMES := {"visao": "Visão élfica", "muralha": "Muralha de chamas"}

static func usar(h: Heroi, poder: String) -> bool:
	match poder:
		"visao": _visao(h)
		"muralha": _muralha(h)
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
