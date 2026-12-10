class_name BonecoTreino
extends StaticBody3D
## Boneco de treino (poste com saco de palha): recebe golpes, balança, cai quando a vida zera e volta depois.
signal atingido(dano: float)

var vida_max := 75.0   # um combo completo (78) derruba
var vida := 75.0
var corpo: Node3D
var _balanco := 0.0
var _balanco_v := 0.0
var _volta := 0.0
var _mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("alvos")
	collision_layer = Camadas.ALVO
	collision_mask = 0
	var forma := CollisionShape3D.new(); var cil := CylinderShape3D.new(); cil.radius = 0.35; cil.height = 1.9
	forma.shape = cil; forma.position.y = 0.95; add_child(forma)
	var madeira := StandardMaterial3D.new(); madeira.albedo_color = Color(0.3, 0.2, 0.12); madeira.roughness = 0.9
	_mat = StandardMaterial3D.new(); _mat.albedo_color = Color(0.62, 0.52, 0.32); _mat.roughness = 1.0
	var base := MeshInstance3D.new(); var bc := CylinderMesh.new(); bc.top_radius = 0.35; bc.bottom_radius = 0.4; bc.height = 0.15
	base.mesh = bc; base.position.y = 0.075; base.material_override = madeira; add_child(base)
	corpo = Node3D.new(); corpo.position.y = 0.15; add_child(corpo)
	var poste := MeshInstance3D.new(); var pc := CylinderMesh.new(); pc.top_radius = 0.06; pc.bottom_radius = 0.07; pc.height = 1.8
	poste.mesh = pc; poste.position.y = 0.9; poste.material_override = madeira; corpo.add_child(poste)
	var saco := MeshInstance3D.new(); var sc := CapsuleMesh.new(); sc.radius = 0.3; sc.height = 1.0
	saco.mesh = sc; saco.position.y = 1.15; saco.material_override = _mat; corpo.add_child(saco)
	var cabeca := MeshInstance3D.new(); var hc := SphereMesh.new(); hc.radius = 0.2; hc.height = 0.4
	cabeca.mesh = hc; cabeca.position.y = 1.82; cabeca.material_override = _mat; corpo.add_child(cabeca)
	var braco := MeshInstance3D.new(); var brc := BoxMesh.new(); brc.size = Vector3(1.2, 0.1, 0.1)
	braco.mesh = brc; braco.position.y = 1.4; braco.material_override = madeira; corpo.add_child(braco)

func vivo() -> bool:
	return vida > 0.0

func receber_dano(n: float, de := Vector3.INF) -> void:
	if vida <= 0.0: return
	vida = maxf(0.0, vida - n)
	atingido.emit(n)
	_balanco_v += 4.0 + n * 0.08
	if de != Vector3.INF:
		var d := global_position - de; d.y = 0
		if d.length() > 0.01: corpo.rotation.y = 0.0; rotation.y = atan2(d.x, d.z)
	_mat.albedo_color = Color(1.0, 0.8, 0.6)
	if vida <= 0.0: _volta = 4.0

func _process(dt: float) -> void:
	_mat.albedo_color = _mat.albedo_color.lerp(Color(0.62, 0.52, 0.32), 1.0 - exp(-8.0 * dt))
	if _volta > 0.0:
		_volta -= dt
		corpo.rotation.x = lerpf(corpo.rotation.x, 1.45, 1.0 - exp(-6.0 * dt))   # tombado
		if _volta <= 0.0: vida = vida_max
		return
	# mola: balança para trás e volta
	_balanco_v += (-_balanco * 60.0 - _balanco_v * 5.0) * dt
	_balanco += _balanco_v * dt
	corpo.rotation.x = _balanco * 0.12
