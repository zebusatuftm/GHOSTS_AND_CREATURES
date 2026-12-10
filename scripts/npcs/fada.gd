class_name Fada
extends Node3D
## Lira, a fada guia da floresta (Prompt 3.3): companheira que flutua perto do ombro do herói com uma luz verde-dourada
## (ajuda a ver no escuro). Se o herói fica parado um tempo, ela voa um pouco à frente pela trilha certa para mostrar
## o caminho e volta. Perto dela, [E] pede uma dica do lugar onde ele está (a fase decide o texto).

const MODELO := "res://assets/modelos/criaturas/fada.glb"
const ALTURA := 0.55

var heroi: Heroi
var caminho: Callable          # func(pos) -> Vector3: um ponto adiante na trilha certa
var luz: OmniLight3D
var _modelo: Node3D
var _t := 0.0
var _parado := 0.0
var _mostrando := 0.0
var _alvo := Vector3.ZERO

func _ready() -> void:
	name = "Fada"
	var m: Node3D = load(MODELO).instantiate()
	var caixa := AABB(); var primeiro := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = AnimShader._rel(mi, m) * (mi as MeshInstance3D).get_aabb()
		caixa = a if primeiro else caixa.merge(a); primeiro = false
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ALTURA / maxf(caixa.size.y, 0.01)
	_modelo = Node3D.new(); add_child(_modelo); _modelo.add_child(m)
	m.position = -caixa.get_center(); _modelo.scale = Vector3.ONE * s
	luz = OmniLight3D.new(); luz.light_color = Color(0.72, 1.0, 0.55); luz.light_energy = 1.1; luz.omni_range = 6.5
	luz.omni_attenuation = 1.4; luz.shadow_enabled = false; add_child(luz)
	add_to_group("interagiveis"); set_meta("titulo", "Falar com Lira, a fada")
	if heroi: global_position = heroi.global_position + Vector3(0.8, 1.6, 0.6)

func _physics_process(dt: float) -> void:
	if heroi == null: return
	_t += dt
	var hv := Vector2(heroi.velocity.x, heroi.velocity.z).length()
	_parado = _parado + dt if hv < 0.2 and not heroi.morto else 0.0
	# parado 6 s: mostra o caminho (voa à frente, brilha mais, volta)
	if _parado > 6.0 and _mostrando <= 0.0 and caminho.is_valid():
		_mostrando = 3.5; _alvo = caminho.call(heroi.global_position) + Vector3(0, 1.4, 0); _parado = 0.0
	var destino: Vector3
	if _mostrando > 0.0:
		_mostrando -= dt; destino = _alvo
		luz.light_energy = 1.6 + 0.4 * sin(_t * 8.0)
	else:
		var y := heroi.cam_yaw
		var lado := Vector3(cos(y), 0, -sin(y)); var tras := Vector3(sin(y), 0, cos(y))
		destino = heroi.global_position + lado * 0.75 + tras * 0.35 + Vector3(0, 1.65, 0)
		luz.light_energy = 1.1
	destino.y += sin(_t * 2.3) * 0.12
	global_position = global_position.lerp(destino, 1.0 - exp(-(3.0 if _mostrando > 0.0 else 4.5) * dt))
	var d := destino - global_position
	if Vector2(d.x, d.z).length() > 0.05: _modelo.rotation.y = lerp_angle(_modelo.rotation.y, atan2(d.x, d.z), 1.0 - exp(-4.0 * dt))
	_modelo.rotation.z = sin(_t * 3.1) * 0.08
