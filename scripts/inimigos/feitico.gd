class_name Feitico
extends Node3D
## Magia da Bruxa (Prompt 4.3): uma bola de luz roxa que voa em linha reta até onde o herói estava quando ela foi
## lançada. Dá para desviar andando de lado ou com a esquiva (invulnerável). Some ao bater numa parede.

const VEL := 7.5
const DANO := 16.0
const VIDA := 3.0

var heroi: Heroi
var direcao := Vector3.FORWARD
var _t := 0.0
var _luz: OmniLight3D

func _ready() -> void:
	add_to_group("feiticos")
	# núcleo pequeno e claro + halo roxo suave (sempre virado para a câmera)
	var bola := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.11; sp.height = 0.22
	sp.radial_segments = 10; sp.rings = 5; bola.mesh = sp
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.85, 1.0)
	bola.material_override = m; bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bola)
	var halo := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.9, 0.9); halo.mesh = q
	var mh := StandardMaterial3D.new(); mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mh.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mh.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mh.albedo_color = Color(0.75, 0.3, 1.0)
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]); tx.gradient = g
	mh.albedo_texture = tx; halo.material_override = mh; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	_luz = OmniLight3D.new(); _luz.light_color = Color(0.7, 0.35, 1.0); _luz.light_energy = 1.6; _luz.omni_range = 3.5
	_luz.shadow_enabled = false; add_child(_luz)

func _physics_process(dt: float) -> void:
	_t += dt
	var antes := global_position
	var depois := antes + direcao * VEL * dt
	var q := PhysicsRayQueryParameters3D.create(antes, depois, Camadas.MUNDO)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty() or _t > VIDA:
		queue_free(); return
	global_position = depois
	_luz.light_energy = 1.4 + 0.4 * sin(_t * 25.0)
	if heroi and not heroi.morto and heroi.global_position.distance_to(global_position - Vector3(0, 0.9, 0)) < 0.75:
		if heroi.receber_dano(DANO, antes): queue_free()   # na esquiva o herói está invulnerável: a bola passa
