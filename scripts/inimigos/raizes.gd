class_name Raizes
extends Node3D
## Magia do Druida Corrompido (Prompt 3.4): um círculo verde aparece no chão (aviso) e, depois de AVISO segundos,
## raízes pontudas brotam e ferem quem estiver dentro (a esquiva com invulnerabilidade escapa). Depois afundam e somem.

const AVISO := 1.2
const RAIO := 1.7
const DANO := 20.0

var heroi: Heroi
var _t := 0.0
var _acertou := false
var _disco: MeshInstance3D
var _mat: StandardMaterial3D
var _espinhos: Node3D

func _ready() -> void:
	add_to_group("raizes")
	_disco = MeshInstance3D.new(); var c := PlaneMesh.new(); c.size = Vector2(RAIO, RAIO) * 2.1
	_disco.mesh = c; _disco.position.y = 0.08
	_mat = StandardMaterial3D.new(); _mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.45, 1.0, 0.3, 0.0); _disco.material_override = _mat
	# anel brilhante: meio quase transparente, borda forte
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.72, 0.9, 0.97, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.22), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)])
	tx.gradient = g; _mat.albedo_texture = tx
	_disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_disco)
	_espinhos = Node3D.new(); add_child(_espinhos); _espinhos.position.y = -2.0; _espinhos.visible = false
	var madeira := Materiais.pegar("CascaMorta")
	var rng := RandomNumberGenerator.new(); rng.randomize()
	for k in 7:
		var e := MeshInstance3D.new(); var cone := CylinderMesh.new()
		cone.top_radius = 0.0; cone.bottom_radius = rng.randf_range(0.12, 0.22); cone.height = rng.randf_range(1.1, 1.9); cone.radial_segments = 5
		e.mesh = cone; e.material_override = madeira
		var a := TAU * k / 7.0 + rng.randf() * 0.5; var r := 0.0 if k == 0 else rng.randf_range(0.5, RAIO * 0.85)
		e.position = Vector3(cos(a) * r, cone.height * 0.5, sin(a) * r)
		e.rotation = Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
		_espinhos.add_child(e)

func _physics_process(dt: float) -> void:
	_t += dt
	if _t < AVISO:
		var f := _t / AVISO
		_mat.albedo_color.a = 0.35 + 0.45 * f + 0.15 * sin(_t * 20.0)
	elif _t < AVISO + 0.15:
		_espinhos.visible = true
		_espinhos.position.y = lerpf(-2.0, 0.0, (_t - AVISO) / 0.15)
		_mat.albedo_color.a = 0.6
		if not _acertou and heroi and not heroi.morto:
			var d := heroi.global_position - global_position; d.y = 0
			if d.length() < RAIO + 0.3:
				_acertou = true; heroi.receber_dano(DANO, global_position)
	elif _t < AVISO + 1.0:
		_espinhos.position.y = 0.0; _mat.albedo_color.a = lerpf(0.6, 0.0, (_t - AVISO - 0.15) / 0.85)
	elif _t < AVISO + 1.8:
		_espinhos.position.y = lerpf(0.0, -2.0, (_t - AVISO - 1.0) / 0.8)
	else:
		queue_free()
