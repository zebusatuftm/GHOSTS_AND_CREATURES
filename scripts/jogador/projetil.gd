class_name ProjetilHeroi
extends Node3D
## Tiro dos heróis à distância (Bloco 6): flecha (rápida, reta, um alvo) ou bola de fogo (mais lenta, explode e
## queima quem está em volta). Some ao bater numa parede ou depois de VIDA segundos.

const VIDA := 2.2

var heroi: Heroi
var tipo := "flecha"            # "flecha" | "fogo" | "faca" | "luz" (Paladino: o dobro nos fantasmas)
var direcao := Vector3.FORWARD
var dano := 22.0
var vel := 32.0
var raio_explosao := 0.0
var _t := 0.0
var _luz: OmniLight3D

func _ready() -> void:
	add_to_group("projeteis_heroi")
	if tipo == "fogo" or tipo == "luz":
		var luz := tipo == "luz"
		var c1 := Color(1.0, 0.97, 0.8) if luz else Color(1.0, 0.9, 0.55)
		var c2 := Color(1.0, 0.85, 0.45) if luz else Color(1.0, 0.45, 0.1)
		var bola := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.14; sp.height = 0.28
		sp.radial_segments = 10; sp.rings = 5; bola.mesh = sp
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c1
		bola.material_override = m; bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bola)
		add_child(_halo(c2, 1.1))
		var rastro := CPUParticles3D.new(); rastro.amount = 16; rastro.lifetime = 0.35; rastro.local_coords = false
		var q := QuadMesh.new(); q.size = Vector2(0.35, 0.35); rastro.mesh = q; q.material = _mat_brilho(c2)
		rastro.gravity = Vector3(0, 1.5, 0); rastro.initial_velocity_max = 0.3; rastro.scale_amount_min = 0.5
		var g := Gradient.new(); rastro.color_ramp = g
		g.colors = PackedColorArray([Color(1, 0.95, 0.75, 1), Color(0.9, 0.7, 0.3, 0)] if luz else [Color(1, 0.8, 0.4, 1), Color(0.6, 0.1, 0.0, 0)])
		add_child(rastro)
		_luz = OmniLight3D.new(); _luz.light_color = Color(1.0, 0.85, 0.55) if luz else Color(1.0, 0.55, 0.2); _luz.light_energy = 2.0; _luz.omni_range = 5.0
		_luz.shadow_enabled = false; add_child(_luz)
	else:
		var cor := Color(0.55, 0.42, 0.26) if tipo == "flecha" else Color(0.75, 0.77, 0.8)
		var mf := StandardMaterial3D.new(); mf.albedo_color = cor; mf.metallic = 0.0 if tipo == "flecha" else 0.8
		var haste := MeshInstance3D.new(); var b := BoxMesh.new()
		b.size = Vector3(0.03, 0.03, 0.8) if tipo == "flecha" else Vector3(0.05, 0.012, 0.3); haste.mesh = b
		haste.material_override = mf; add_child(haste)
		if tipo == "flecha":   # penas claras atrás, para enxergar a flecha voando no escuro
			var pena := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(0.09, 0.005, 0.14); pena.mesh = pb
			pena.position.z = 0.36; pena.material_override = _mat_brilho(Color(0.9, 0.95, 1.0)); add_child(pena)
		add_child(_halo(Color(0.8, 0.9, 1.0), 0.35))
	look_at_from_position(position, position + direcao, Vector3.UP)

func _mat_brilho(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.vertex_color_use_as_albedo = true; m.albedo_color = cor
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); tx.gradient = g
	m.albedo_texture = tx
	return m

func _halo(cor: Color, tam: float) -> MeshInstance3D:
	var h := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(tam, tam); h.mesh = q
	h.material_override = _mat_brilho(cor); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return h

func _physics_process(dt: float) -> void:
	_t += dt
	var antes := global_position
	var depois := antes + direcao * vel * dt
	if _t > VIDA: queue_free(); return
	var q := PhysicsRayQueryParameters3D.create(antes, depois, Camadas.MUNDO)
	var bateu := get_world_3d().direct_space_state.intersect_ray(q)
	if not bateu.is_empty():
		global_position = bateu.position
		_acabar(null); return
	global_position = depois
	if _luz: _luz.light_energy = 1.8 + 0.4 * sin(_t * 30.0)
	for a in get_tree().get_nodes_in_group("alvos"):
		if not is_instance_valid(a) or not a.has_method("receber_dano"): continue
		var r: float = 0.55
		if "dados" in a and a.dados is Dictionary: r += float(a.dados.get("raio", 0.4)) * float(a.dados.get("escala", 1.0))
		var centro: Vector3 = (a as Node3D).global_position + Vector3(0, 1.0, 0)
		var dc := centro - global_position
		if Vector2(dc.x, dc.z).length() < r and absf(dc.y) < 1.3:
			var fantasma: bool = "dados" in a and a.dados is Dictionary and a.dados.get("flutua", false)
			a.receber_dano(dano * (2.0 if tipo == "luz" and fantasma else 1.0), heroi.global_position if heroi else antes)
			if heroi: heroi.acertos += 1
			_acabar(a); return

## Bola de fogo explode: queima quem está em volta (menos dano) e deixa um clarão.
func _acabar(atingido: Node) -> void:
	if tipo == "fogo" and raio_explosao > 0.0:
		Audio.sfx("explosao", global_position, -2.0)
		for a in get_tree().get_nodes_in_group("alvos"):
			if a == atingido or not is_instance_valid(a) or not a.has_method("receber_dano"): continue
			if (a as Node3D).global_position.distance_to(global_position) < raio_explosao + 0.5:
				a.receber_dano(dano * 0.4, global_position)
		var p := CPUParticles3D.new(); p.amount = 24; p.lifetime = 0.5; p.one_shot = true; p.explosiveness = 1.0
		var q := QuadMesh.new(); q.size = Vector2(0.6, 0.6); p.mesh = q; q.material = _mat_brilho(Color(1.0, 0.5, 0.12))
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.3
		p.direction = Vector3.UP; p.spread = 180.0; p.initial_velocity_min = 2.0; p.initial_velocity_max = 4.5; p.gravity = Vector3(0, 2, 0)
		var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 0.85, 0.5, 1), Color(0.5, 0.05, 0.0, 0)]); p.color_ramp = g
		get_parent().add_child(p); p.global_position = global_position; p.emitting = true
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.5, 0.15); l.light_energy = 4.0; l.omni_range = 6.0; p.add_child(l)
		var tw := p.create_tween(); tw.tween_property(l, "light_energy", 0.0, 0.5); tw.tween_callback(p.queue_free)
	queue_free()
