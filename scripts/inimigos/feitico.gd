class_name Feitico
extends Node3D
## Magia da Bruxa (Prompt 4.3): uma bola de luz roxa que voa em linha reta até onde o herói estava quando ela foi
## lançada. Dá para desviar andando de lado ou com a esquiva (invulnerável). Some ao bater numa parede.

const VEL := 7.5
const DANO := 16.0
const VIDA := 3.0

var heroi: Heroi
var direcao := Vector3.FORWARD
var cor := Color(0.72, 0.32, 1.0)   # roxo da Bruxa; verde do Feiticeiro (Prompt 5.3)
var flecha := false            # Prompt 5.2: flecha dos esqueletos arqueiros (mais rápida, menos dano, sem brilho)
var _t := 0.0
var _luz: OmniLight3D

func _ready() -> void:
	add_to_group("feiticos")
	if flecha:
		var haste := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.035, 0.035, 0.75); haste.mesh = b
		var mf := StandardMaterial3D.new(); mf.albedo_color = Color(0.42, 0.32, 0.2); mf.emission_enabled = true
		mf.emission = Color(0.35, 0.22, 0.1); haste.material_override = mf; add_child(haste)
		var ponta := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(0.07, 0.07, 0.14); ponta.mesh = pb
		ponta.position.z = -0.42; ponta.material_override = mf; add_child(ponta)
		look_at_from_position(position, position + direcao, Vector3.UP)
		_luz = OmniLight3D.new(); _luz.light_color = Color(1.0, 0.7, 0.4); _luz.light_energy = 0.0; _luz.omni_range = 1.0; add_child(_luz)
		return
	# núcleo pequeno e claro + halo roxo suave (sempre virado para a câmera)
	var bola := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.11; sp.height = 0.22
	sp.radial_segments = 10; sp.rings = 5; bola.mesh = sp
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = cor.lerp(Color.WHITE, 0.75)
	bola.material_override = m; bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bola)
	var halo := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.9, 0.9); halo.mesh = q
	var mh := StandardMaterial3D.new(); mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mh.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mh.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mh.albedo_color = cor
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]); tx.gradient = g
	mh.albedo_texture = tx; halo.material_override = mh; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	_luz = OmniLight3D.new(); _luz.light_color = cor; _luz.light_energy = 1.6; _luz.omni_range = 3.5
	_luz.shadow_enabled = false; add_child(_luz)

func _physics_process(dt: float) -> void:
	_t += dt
	var antes := global_position
	var depois := antes + direcao * (VEL * 2.0 if flecha else VEL) * dt
	var q := PhysicsRayQueryParameters3D.create(antes, depois, Camadas.MUNDO)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty() or _t > VIDA:
		queue_free(); return
	global_position = depois
	if not flecha: _luz.light_energy = 1.4 + 0.4 * sin(_t * 25.0)
	if heroi and not heroi.morto and heroi.global_position.distance_to(global_position - Vector3(0, 0.9, 0)) < 0.75:
		if heroi.receber_dano(DANO * (0.6 if flecha else 1.0), antes): queue_free()   # na esquiva o herói está invulnerável: a bola passa
