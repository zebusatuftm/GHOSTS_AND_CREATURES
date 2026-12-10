class_name Saqueador
extends CharacterBody3D
## Saqueador do treino (Prompt 2.3): inimigo simples. Chega perto, rodeia o herói e ataca com aviso (ergue a arma
## antes do golpe); só um ataca por vez. Leva golpe: cambaleia. Vida zerada: não morre — ajoelha e se rende.

signal rendeu

const VEL := 2.6
const DIST_ATAQUE := 2.0
const DANO := 10.0
const GOLPE_DUR := 0.95       # mais lento que o herói: dá tempo de esquivar
const GOLPE_ACERTO := 0.58
const GRAVIDADE := 22.0

static var atacante: Saqueador = null   # quem está atacando agora (um por vez)

var id := ""
var nome := ""
var vida_max := 120.0
var vida := 120.0
var estado := "parado"        # parado, luta, rendido
var heroi: Heroi
var p: Dictionary
var anim: HumanoidAnimator
var modelo: Node3D
var casa := Vector3.ZERO      # onde fica antes da luta
var casa_yaw := 0.0
var _yaw := 0.0
var _espera_ataque := 1.5
var _golpe_t := -1.0
var _acertou := false
var _atordoado := 0.0
var _lado := 1.0              # para que lado rodeia
var _empurrao := Vector3.ZERO

func _init(id_modelo: String, nome_: String) -> void:
	id = id_modelo; nome = nome_; name = "Saqueador_" + id
	collision_layer = Camadas.INIMIGO; collision_mask = Camadas.MUNDO | Camadas.JOGADOR

func _ready() -> void:
	var forma := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.34; c.height = 1.8
	forma.shape = c; forma.position.y = 0.9; add_child(forma)
	p = Personagem.criar(id); modelo = p.root; add_child(modelo); anim = p.anim
	_lado = 1.0 if randf() < 0.5 else -1.0
	reiniciar()

func reiniciar() -> void:
	vida = vida_max; estado = "parado"; _golpe_t = -1.0; _atordoado = 0.0; _espera_ataque = randf_range(1.0, 2.0)
	global_position = casa; _yaw = casa_yaw; velocity = Vector3.ZERO
	anim.one_shot = ""; anim.set_state("idle")
	if is_in_group("alvos"): remove_from_group("alvos")
	if atacante == self: atacante = null

func lutar() -> void:
	if estado != "parado": return
	estado = "luta"; add_to_group("alvos")

func vivo() -> bool: return estado == "luta"

func receber_dano(n: float, de := Vector3.INF) -> void:
	if estado != "luta": return
	vida = maxf(0.0, vida - n)
	_atordoado = 0.4; _golpe_t = -1.0
	if atacante == self: atacante = null; _espera_ataque = randf_range(0.8, 1.6)
	anim.play("hurt", 0.4)
	if de != Vector3.INF:
		var k := global_position - de; k.y = 0
		if k.length() > 0.01: _empurrao = k.normalized() * 3.5
	if vida <= 0.0: _render()

func _render() -> void:
	estado = "rendido"; remove_from_group("alvos")
	anim.one_shot = ""; anim.set_state("rendido")
	Events.toast.emit("%s se rendeu!" % nome, "aviso")
	rendeu.emit()

func _physics_process(dt: float) -> void:
	var quer := Vector3.ZERO
	var alvo_yaw := _yaw
	if estado == "luta" and heroi and not heroi.morto:
		var d := heroi.global_position - global_position; d.y = 0
		var dist := d.length()
		var dir := d / maxf(dist, 0.001)
		alvo_yaw = atan2(d.x, d.z)
		_atordoado = maxf(0.0, _atordoado - dt)
		if _golpe_t >= 0.0:
			_golpe_t += dt
			var f := _golpe_t / GOLPE_DUR
			if f < GOLPE_ACERTO * 0.7: quer = dir * 0.6   # avança um pouco na preparação
			if not _acertou and f >= GOLPE_ACERTO:
				_acertou = true
				var frente := Vector3(sin(_yaw), 0, cos(_yaw))
				if dist < DIST_ATAQUE + 0.5 and rad_to_deg(frente.angle_to(dir)) < 70.0:
					heroi.receber_dano(DANO, global_position)
			if f >= 1.0:
				_golpe_t = -1.0; _espera_ataque = randf_range(1.4, 2.6)
				if atacante == self: atacante = null
		elif _atordoado <= 0.0:
			_espera_ataque -= dt
			var minha_vez := atacante == null or atacante == self
			if minha_vez and _espera_ataque <= 0.0:
				if dist > DIST_ATAQUE: quer = dir * VEL
				else:
					atacante = self; _golpe_t = 0.0; _acertou = false
					anim.play("golpe3" if randf() < 0.35 else "golpe1", GOLPE_DUR)
			else:
				# espera a vez rodeando a uma distância segura
				var lado := Vector3(dir.z, 0, -dir.x) * _lado
				var ideal := 3.2 if not minha_vez else 2.4
				quer = lado * 1.3 + dir * clampf((dist - ideal) * 1.5, -1.5, VEL)
		anim.set_state("walk" if quer.length() > 0.3 else "idle")
	elif estado == "parado":
		alvo_yaw = casa_yaw
		anim.set_state("idle")
	velocity.x = quer.x + _empurrao.x; velocity.z = quer.z + _empurrao.z
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 12.0 * dt)
	if not is_on_floor(): velocity.y -= GRAVIDADE * dt
	else: velocity.y = -1.0
	move_and_slide()
	_yaw = lerp_angle(_yaw, alvo_yaw, 1.0 - exp(-8.0 * dt))
	modelo.rotation.y = _yaw
	anim.update(dt, Vector2(velocity.x, velocity.z).length() / 4.2)
