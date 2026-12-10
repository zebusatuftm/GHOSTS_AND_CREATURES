class_name Criatura
extends CharacterBody3D
## Inimigos comuns da floresta (Prompt 3.2): duendes em bando com o goblin templário (líder), aranhas guerreiras do
## ninho, caçadores da escuridão e o ogro. Mesma base da luta de treino (Saqueador): avisa antes do golpe (ergue a
## arma/garra), só um ataca por vez, cambaleia ao levar golpe. Aqui morrem (caem e somem) e acordam quando o herói
## chega perto; o bando acorda junto. Se o herói foge para longe, voltam para casa e se curam.

signal morreu(c: Criatura)

## tipo: modelo, nome, escala, vida, dano, velocidade, duração do golpe, alcance, raio da colisão, ataque pesado (%)
const TIPOS := {
	"duende": {"modelo": "duende_2", "nome": "Duende", "escala": 0.72, "vida": 40.0, "dano": 6.0, "vel": 3.6,
		"golpe": 0.75, "alcance": 1.5, "raio": 0.28, "pesado": 0.2, "alerta": 13.0},
	"goblin": {"modelo": "goblin_templario", "nome": "Goblin templário", "escala": 0.88, "vida": 100.0, "dano": 11.0,
		"vel": 3.0, "golpe": 0.9, "alcance": 1.8, "raio": 0.32, "pesado": 0.4, "alerta": 13.0},
	"aranha": {"modelo": "monstro_aranha", "nome": "Aranha guerreira", "escala": 1.0, "vida": 70.0, "dano": 9.0,
		"vel": 4.0, "golpe": 0.8, "alcance": 1.9, "raio": 0.4, "pesado": 0.3, "alerta": 12.0},
	"cacador": {"modelo": "monstro_8", "nome": "Caçador da escuridão", "escala": 1.05, "vida": 120.0, "dano": 13.0,
		"vel": 3.3, "golpe": 1.0, "alcance": 2.0, "raio": 0.4, "pesado": 0.35, "alerta": 11.0},
	"ogro": {"modelo": "ogro_3", "nome": "Ogro", "escala": 1.3, "vida": 220.0, "dano": 18.0, "vel": 2.3,
		"golpe": 1.3, "alcance": 2.5, "raio": 0.6, "pesado": 0.6, "alerta": 12.0, "firme": true},
	# Prompt 3.3 — sem esqueleto (AnimShader): o esqueleto rasgava a malha destes
	"troll": {"arquivo": "res://assets/modelos/criaturas/colo.glb", "nome": "Troll da ponte", "escala": 1.45,
		"vida": 320.0, "dano": 20.0, "vel": 2.4, "golpe": 1.4, "alcance": 2.6, "raio": 0.75, "pesado": 1.0,
		"alerta": 10.0, "volta": 9.0, "firme": true, "chefe": true},
	"gigante": {"arquivo": "res://assets/modelos/chefes/minotauro_3.glb", "nome": "Gigante", "escala": 2.3,
		"vida": 1.0, "dano": 35.0, "vel": 5.0, "golpe": 1.5, "alcance": 3.4, "raio": 0.9, "pesado": 1.0,
		"alerta": 15.0, "desiste": 22.0, "firme": true, "invencivel": true, "patrulha": Vector2(-3, -20)},
	"rainha": {"arquivo": "res://assets/modelos/criaturas/khali.glb", "modo": 1, "nome": "Rainha-aranha",
		"escala": 1.6, "vida": 280.0, "dano": 16.0, "vel": 3.6, "golpe": 1.1, "alcance": 2.8, "raio": 0.9,
		"pesado": 0.5, "alerta": 12.0, "firme": true, "chefe": true, "invoca": "aranha"},
	# Prompt 3.4 — chefe da floresta: cajado, raízes que brotam do chão (com aviso) e, na metade, chama duendes
	"druida": {"arquivo": "res://assets/modelos/chefes/druida.glb", "nome": "Druida Corrompido", "escala": 1.25,
		"vida": 600.0, "dano": 15.0, "vel": 2.8, "golpe": 1.2, "alcance": 2.6, "raio": 0.5, "pesado": 0.5,
		"alerta": 15.0, "volta": 30.0, "firme": true, "chefe": true, "invoca": "duende", "raizes": 6.5},
}
const GOLPE_ACERTO := 0.58
const GRAVIDADE := 22.0
const VOLTA_LONGE := 34.0      # herói a mais que isso de casa: desiste e volta
const LONGE_ANIM := 40.0
const LONGE_SOMBRA := 16.0

static var atacante: Criatura = null   # um ataca por vez (justo com o jogador)

var tipo := ""
var dados: Dictionary
var nome := ""
var vida := 1.0
var estado := "dormindo"       # dormindo, luta, voltando, morto
var heroi: Heroi
var bando := ""                # acordam juntos
var p: Dictionary
var anim   # HumanoidAnimator (com esqueleto) ou AnimShader (sem)
var modelo: Node3D
var casa := Vector3.ZERO
var casa_yaw := 0.0
var _yaw := 0.0
var _espera_ataque := 1.5
var _golpe_t := -1.0
var _acertou := false
var _atordoado := 0.0
var _lado := 1.0
var _empurrao := Vector3.ZERO
var _malhas: Array = []
var _sombra := true
var _morto_t := 0.0
var _aviso_t := 0.0
var _invocou := false
var _patrulha_ida := true
var _raiz_t := 3.0

func _init(tipo_: String, pos: Vector3, yaw := 0.0, bando_ := "") -> void:
	tipo = tipo_; dados = TIPOS[tipo]; nome = dados.nome; bando = bando_
	casa = pos; casa_yaw = yaw; name = "Criatura_" + tipo
	collision_layer = Camadas.INIMIGO; collision_mask = Camadas.MUNDO | Camadas.JOGADOR

func _ready() -> void:
	var s: float = dados.escala
	var forma := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = dados.raio; c.height = 1.75 * s
	forma.shape = c; forma.position.y = 0.875 * s; add_child(forma)
	if dados.has("arquivo"):
		var a := AnimShader.new(dados.arquivo, dados.get("modo", 0)); a.freq = 1.0 / sqrt(s)
		anim = a; modelo = a.raiz; p = {}; add_child(modelo)
	else:
		p = Personagem.criar(dados.modelo); modelo = p.root; add_child(modelo); anim = p.anim
	modelo.scale = Vector3.ONE * s
	_malhas = modelo.find_children("*", "MeshInstance3D", true, false)
	for mi in _malhas:
		(mi as GeometryInstance3D).visibility_range_end = 30.0   # à noite, mais longe que isso nem se vê
	_lado = 1.0 if randf() < 0.5 else -1.0
	if tipo == "druida":   # brilho verde da magia escura (sem ele o Druida some no escuro)
		var l := OmniLight3D.new(); l.light_color = Color(0.45, 1.0, 0.35); l.light_energy = 1.3; l.omni_range = 5.5
		l.shadow_enabled = false; l.position = Vector3(0.5, 2.2, 0.6); modelo.add_child(l)
	add_to_group("criaturas")
	reiniciar()

func reiniciar() -> void:
	if estado == "morto": return
	vida = dados.vida; estado = "dormindo"; _golpe_t = -1.0; _atordoado = 0.0; _espera_ataque = randf_range(0.8, 2.0)
	_invocou = false; _raiz_t = 3.0
	global_position = casa; _yaw = casa_yaw; velocity = Vector3.ZERO
	anim.one_shot = ""; anim.set_state("idle")
	if is_in_group("alvos"): remove_from_group("alvos")
	if atacante == self: atacante = null

func vivo() -> bool: return estado == "luta" or estado == "voltando"

func acordar() -> void:
	if estado != "dormindo": return
	estado = "luta"; add_to_group("alvos")
	if dados.get("invencivel", false): Events.toast.emit("Lira: Corra! Esse gigante não pode ser vencido!", "aviso")
	_espera_ataque = randf_range(0.6, 1.8)
	if bando != "":
		for o in get_tree().get_nodes_in_group("criaturas"):
			if o != self and (o as Criatura).bando == bando: (o as Criatura).acordar()

func receber_dano(n: float, de := Vector3.INF) -> void:
	if estado == "morto": return
	if estado == "dormindo": acordar()
	if dados.get("invencivel", false):
		if _aviso_t <= 0.0:
			Events.toast.emit("O %s nem sente o golpe! Fuja!" % nome.to_lower(), "aviso"); _aviso_t = 3.0
		return
	var firme: bool = dados.get("firme", false)
	vida = maxf(0.0, vida - n)
	_atordoado = 0.4 if not firme else 0.1; _golpe_t = -1.0 if not firme else _golpe_t
	if _golpe_t < 0.0 and atacante == self: atacante = null; _espera_ataque = randf_range(0.8, 1.6)
	if not firme or _golpe_t < 0.0: anim.play("hurt", 0.4)
	if de != Vector3.INF:
		var k := global_position - de; k.y = 0
		if k.length() > 0.01: _empurrao = k.normalized() * (3.5 if not firme else 0.6)
	if dados.has("invoca") and not _invocou and vida < dados.vida * 0.5: _invocar()
	if vida <= 0.0: _morrer()

## Druida: um círculo de raízes embaixo do herói e outros em volta (mais na segunda metade da luta).
func lancar_raizes() -> void:
	if heroi == null: return
	anim.play("hurt", 0.3)   # estremece ao conjurar
	var n := 4 if _invocou else 2
	var alvos := [heroi.global_position]
	for k in n:
		var a := randf() * TAU
		alvos.append(heroi.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 5.5))
	for pos in alvos:
		var r := Raizes.new(); r.heroi = heroi; get_parent().add_child(r)
		var y: float = get_parent().altura(pos.x, pos.z) if get_parent().has_method("altura") else pos.y
		r.global_position = Vector3(pos.x, y, pos.z)

## Rainha-aranha / Druida com metade da vida chamam ajuda (duas aranhas / dois duendes).
func _invocar() -> void:
	_invocou = true
	Events.toast.emit("%s chama %s!" % [nome, "os duendes" if dados.invoca == "duende" else "as filhas"], "aviso")
	for k in 2:
		var a := TAU * k / 2.0 + randf()
		var pos := global_position + Vector3(cos(a), 0.0, sin(a)) * 3.0 + Vector3(0, 0.5, 0)
		var c := Criatura.new(dados.invoca, pos, randf() * TAU, bando)
		c.heroi = heroi; get_parent().add_child(c)
		if "criaturas" in get_parent(): get_parent().criaturas.append(c)
		c.acordar()

func _morrer() -> void:
	estado = "morto"; _morto_t = 0.0
	if dados.get("chefe", false): Events.toast.emit("%s foi derrotado!" % nome, "aviso")
	if is_in_group("alvos"): remove_from_group("alvos")
	if atacante == self: atacante = null
	collision_layer = 0
	anim.one_shot = ""; anim.set_state("defeat")
	morreu.emit(self)

func _physics_process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var dist_cam := global_position.distance_to(cam.global_position) if cam else 0.0
	if estado == "morto":
		_morto_t += dt
		if _morto_t > 4.0: modelo.position.y -= dt * 0.25      # afunda no chão e some
		if _morto_t > 7.0:
			visible = false; set_physics_process(false)
			if p.has("rig"): (p.rig as Node).set_process(false)
		anim.update(dt, 0.0)
		return
	var quer := Vector3.ZERO
	var alvo_yaw := _yaw
	var vel: float = dados.vel
	if heroi and not heroi.morto:
		var dh := heroi.global_position - global_position; dh.y = 0
		if estado == "dormindo" and dh.length() < dados.alerta: acordar()
		if estado == "luta" and heroi.global_position.distance_to(casa) > dados.get("volta", VOLTA_LONGE): _voltar()
		if estado == "luta" and dados.has("desiste") and dh.length() > dados.desiste: _voltar()
	elif estado == "luta": _voltar()
	if estado == "luta":
		var d := heroi.global_position - global_position; d.y = 0
		var dist := d.length()
		var dir := d / maxf(dist, 0.001)
		alvo_yaw = atan2(d.x, d.z)
		_atordoado = maxf(0.0, _atordoado - dt)
		var dur: float = dados.golpe
		if dados.has("raizes"):
			_raiz_t -= dt
			if _raiz_t <= 0.0 and _golpe_t < 0.0:
				lancar_raizes(); _raiz_t = dados.raizes * (0.6 if _invocou else 1.0)
		if _golpe_t >= 0.0:
			_golpe_t += dt
			var f := _golpe_t / dur
			if f < GOLPE_ACERTO * 0.7: quer = dir * (1.2 if tipo == "aranha" else 0.6)   # avança na preparação
			if not _acertou and f >= GOLPE_ACERTO:
				_acertou = true
				var frente := Vector3(sin(_yaw), 0, cos(_yaw))
				if dist < dados.alcance + 0.5 and rad_to_deg(frente.angle_to(dir)) < 70.0:
					heroi.receber_dano(dados.dano, global_position)
			if f >= 1.0:
				_golpe_t = -1.0; _espera_ataque = randf_range(1.2, 2.4)
				if atacante == self: atacante = null
		elif _atordoado <= 0.0:
			_espera_ataque -= dt
			var minha_vez := atacante == null or atacante == self or not is_instance_valid(atacante) or not atacante.vivo()
			if minha_vez and _espera_ataque <= 0.0:
				if dist > dados.alcance: quer = dir * vel
				else:
					atacante = self; _golpe_t = 0.0; _acertou = false
					anim.play("golpe3" if randf() < dados.pesado else "golpe1", dur)
			else:
				var lado := Vector3(dir.z, 0, -dir.x) * _lado
				var ideal: float = dados.alcance + 1.6
				quer = lado * 1.3 + dir * clampf((dist - ideal) * 1.5, -1.5, vel)
	elif estado == "voltando":
		var d := casa - global_position; d.y = 0
		if d.length() < 0.6: reiniciar()
		else:
			quer = d.normalized() * vel; alvo_yaw = atan2(d.x, d.z)
			vida = minf(dados.vida, vida + dados.vida * 0.2 * dt)
	elif dados.has("patrulha"):
		# anda devagar entre casa e o outro ponto da ronda
		var pv: Vector2 = dados.patrulha
		var destino := casa + Vector3(pv.x, 0, pv.y) if _patrulha_ida else casa
		var d := destino - global_position; d.y = 0
		if d.length() < 0.8: _patrulha_ida = not _patrulha_ida
		else: quer = d.normalized() * vel * 0.32; alvo_yaw = atan2(d.x, d.z)
	else:
		alvo_yaw = casa_yaw
	_aviso_t = maxf(0.0, _aviso_t - dt)
	velocity.x = quer.x + _empurrao.x; velocity.z = quer.z + _empurrao.z
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 12.0 * dt)
	if not is_on_floor(): velocity.y -= GRAVIDADE * dt
	else: velocity.y = -1.0
	move_and_slide()
	_yaw = lerp_angle(_yaw, alvo_yaw, 1.0 - exp(-8.0 * dt))
	modelo.rotation.y = _yaw
	# economia: sem sombra de longe; esqueleto parado bem longe
	var sombra := dist_cam < LONGE_SOMBRA and Settings.quality != "baixo"   # no Baixo, inimigos sem sombra
	if sombra != _sombra:
		_sombra = sombra
		for mi in _malhas: (mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var perto := dist_cam < LONGE_ANIM
	if p.has("rig"): (p.rig as Node).set_process(perto)
	if perto:
		var v := Vector2(velocity.x, velocity.z).length()
		anim.set_state("run" if v > 3.2 else ("walk" if v > 0.3 else "idle"))
		anim.update(dt, v / 4.2)

func _voltar() -> void:
	estado = "voltando"; _golpe_t = -1.0
	if is_in_group("alvos"): remove_from_group("alvos")
	if atacante == self: atacante = null
