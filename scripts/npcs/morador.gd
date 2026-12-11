class_name Morador
extends AnimatableBody3D
## Morador do vilarejo (Prompt 2.2). Com esqueleto: anda pela rota (para alguns segundos em cada ponto) ou ao lado do
## par (casal). Sem esqueleto: fica na pose, só "respira". Quando o herói chega perto, para e se vira para ele.
## Conversa: grupo "interagiveis" (o Vilarejo procura o mais próximo e chama interagir()).

const VEL := 1.15            # m/s andando
const PERTO := 2.6           # herói a essa distância: para e olha
const LONGE_ANIM := 40.0     # além disso (da câmera) o esqueleto não é atualizado
const LONGE_SOMBRA := 16.0   # além disso não faz sombra (economiza primitivas no Iris Xe)

var dados: Dictionary
var id := ""
var nome := ""
var modelo: Node3D
var p: Dictionary            # Personagem.criar (só os que andam)
var par: Morador             # quem ele acompanha (casal)
var heroi: Node3D
var _rota: Array = []
var _i := 0
var _espera := 0.0
var _yaw := 0.0
var _vel := 0.0
var _t := 0.0
var _fase := 0.0
var _malhas: Array = []
var _sombra := true
var sem_sombra := false      # cena final: os do fundo não fazem sombra (economia)

func _init(d: Dictionary) -> void:
	dados = d; id = d.id; nome = d.nome; name = "Morador_" + id
	collision_layer = Camadas.MUNDO; collision_mask = 0
	sync_to_physics = false

func _ready() -> void:
	add_to_group("interagiveis")
	var forma := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.32; c.height = 1.8
	forma.shape = c; forma.position.y = 0.9; add_child(forma)
	var esc: float = dados.get("escala", 1.0)
	if dados.anda:
		p = Personagem.criar(id); modelo = p.root
		add_child(modelo); modelo.scale = Vector3.ONE * esc
		p.anim.set_state("idle")
	else:
		modelo = Node3D.new(); add_child(modelo)
		var m: Node3D = load("res://assets/modelos/npcs/%s.glb" % id).instantiate(); modelo.add_child(m)
		var caixa := AABB(); var primeiro := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (m.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
			caixa = a if primeiro else caixa.merge(a); primeiro = false
		m.position = -Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
		modelo.scale = Vector3.ONE * esc
	_rota = dados.get("rota", [])
	if not _rota.is_empty(): global_position = _rota[0]; _i = 1 % _rota.size()
	elif dados.has("pos"): global_position = dados.pos
	_yaw = deg_to_rad(dados.get("rot", 0.0)); modelo.rotation.y = _yaw
	_fase = randf() * TAU; _espera = randf_range(0.0, 1.0)
	Lod.aplicar(modelo, id)   # longe da câmera: versão leve (8.2)
	_malhas = modelo.find_children("*", "MeshInstance3D", true, false)

func titulo_interacao() -> String: return "Conversar com " + nome

func falas(clima: String) -> Array:
	var extra: Dictionary = MoradoresData.FALAS_CLIMA.get(id, {})
	if extra.has("salva") and Missoes.de("cabana") == "concluida" and clima != "amanhecer": return extra.salva   # Ana voltou
	if extra.has(clima): return extra[clima]
	var f: Dictionary = dados.falas
	return f.get(clima, f.dia)

func _physics_process(dt: float) -> void:
	_t += dt
	var cam := get_viewport().get_camera_3d()
	var dist_cam := global_position.distance_to(cam.global_position) if cam else 0.0
	var alvo_yaw := _yaw
	var quer := Vector3.ZERO
	var conversando := heroi != null and global_position.distance_to(heroi.global_position) < PERTO
	if conversando:
		var d := heroi.global_position - global_position
		alvo_yaw = atan2(d.x, d.z)
	elif dados.anda:
		var destino := global_position
		if par != null:
			destino = par.global_position + Basis(Vector3.UP, par._yaw) * Vector3(-0.85, 0, 0)
			if global_position.distance_to(destino) < 0.3: alvo_yaw = par._yaw
		elif _espera > 0.0:
			_espera -= dt
		elif not _rota.is_empty():
			destino = _rota[_i]
			if global_position.distance_to(destino) < 0.2:
				_i = (_i + 1) % _rota.size(); _espera = randf_range(2.0, 5.5)
		var d := destino - global_position; d.y = 0
		if d.length() > 0.2:
			var v := VEL * (clampf(d.length(), 0.6, 1.5) if par != null else 1.0)
			quer = d.normalized() * v
			alvo_yaw = atan2(d.x, d.z)
	_vel = lerpf(_vel, quer.length(), 1.0 - exp(-6.0 * dt))
	if quer.length() > 0.01: global_position += quer.normalized() * _vel * dt
	_yaw = lerp_angle(_yaw, alvo_yaw, 1.0 - exp(-5.0 * dt))
	modelo.rotation.y = _yaw
	var sombra := dist_cam < LONGE_SOMBRA and not sem_sombra
	if sombra != _sombra:
		_sombra = sombra
		for mi in _malhas: (mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if dados.anda:
		var perto := dist_cam < LONGE_ANIM
		(p.rig as Node).set_process(perto)
		if perto:
			p.anim.set_state("walk" if _vel > 0.25 else "idle")
			p.anim.update(dt, _vel / 4.2)
	else:
		modelo.scale.y = dados.get("escala", 1.0) * (1.0 + 0.006 * sin(_t * 1.6 + _fase))   # respira
