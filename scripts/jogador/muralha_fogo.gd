class_name MuralhaFogo
extends Node3D
## Poder do Mago de fogo: muralha de chamas (6 m x 1,6 m) que queima quem estiver nela, a cada meio segundo, por 6 s.

const DURA := 6.0
const LARGURA := 6.0
const DANO_TIQUE := 12.0

var heroi: Heroi
var _t := 0.0
var _tique := 0.0
var _luzes: Array = []

func _ready() -> void:
	add_to_group("muralhas")
	var p := CPUParticles3D.new(); p.amount = 70; p.lifetime = 0.8; p.local_coords = false
	var q := QuadMesh.new(); q.size = Vector2(0.7, 0.9); p.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.vertex_color_use_as_albedo = true
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.6); tx.fill_to = Vector2(1.0, 0.6)
	var gt := Gradient.new(); gt.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); tx.gradient = gt
	m.albedo_texture = tx; q.material = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(LARGURA / 2, 0.1, 0.25)
	p.direction = Vector3.UP; p.spread = 10.0; p.gravity = Vector3(0, 3.0, 0)
	p.initial_velocity_min = 0.5; p.initial_velocity_max = 1.5; p.scale_amount_min = 0.7; p.scale_amount_max = 1.5
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 0.9, 0.5, 0), Color(1, 0.6, 0.15, 1), Color(0.9, 0.2, 0.03, 0.6), Color(0.2, 0.02, 0, 0)])
	p.color_ramp = g; p.position.y = 0.2; add_child(p)
	for x in [-2.0, 2.0]:
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.5, 0.18); l.light_energy = 2.2; l.omni_range = 6.0
		l.shadow_enabled = false; l.position = Vector3(x, 1.0, 0); add_child(l); _luzes.append(l)

func _physics_process(dt: float) -> void:
	_t += dt; _tique -= dt
	var f := clampf(minf(_t / 0.3, (DURA - _t) / 0.6), 0.0, 1.0)
	for l in _luzes: (l as OmniLight3D).light_energy = 2.2 * f * (0.85 + 0.15 * sin(_t * 17.0 + l.position.x))
	if _t >= DURA: queue_free(); return
	if _t > DURA - 0.6: (get_child(0) as CPUParticles3D).emitting = false
	if _tique > 0.0: return
	_tique = 0.5
	for a in get_tree().get_nodes_in_group("alvos"):
		if not is_instance_valid(a) or not a.has_method("receber_dano"): continue
		var local: Vector3 = to_local((a as Node3D).global_position)
		if absf(local.x) < LARGURA / 2 + 0.3 and absf(local.z) < 1.0 and absf(local.y) < 2.0:
			a.receber_dano(DANO_TIQUE, global_position)
			if heroi: heroi.acertos += 1
