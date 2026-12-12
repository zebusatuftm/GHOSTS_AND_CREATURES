class_name Heroi
extends CharacterBody3D
## Herói controlado pelo jogador (Prompt 1.2): terceira pessoa com câmera que não atravessa paredes (SpringArm3D),
## andar, correr, pular, esquivar (rolamento com invulnerabilidade), vida, estamina, lanterna com óleo limitado,
## cura (poções) e ataque corpo a corpo em combo de 3 golpes. Base: controle da LUMA (ENERGIA ZERO).

signal morreu

const ANDAR := 4.2
const CORRER := 7.0
const PULO := 7.2
const GRAVIDADE := 22.0
const ESTAMINA_CORRER := 14.0      # por segundo
const ESTAMINA_ESQUIVA := 22.0
const ESTAMINA_GOLPE := 12.0
const ESTAMINA_RECUPERA := 24.0    # por segundo, depois de ESTAMINA_ESPERA
const ESTAMINA_ESPERA := 0.8
const OLEO_GASTO := 100.0 / 150.0  # lanterna cheia dura 2,5 min acesa
const CURA := 40.0
## Combo: [nome da animação, duração, momento do acerto (fração), dano, alcance, avanço]
const GOLPES := [["golpe1", 0.55, 0.42, 20.0, 2.3, 1.2], ["golpe2", 0.55, 0.42, 20.0, 2.3, 1.2],
	["golpe3", 0.8, 0.5, 38.0, 2.5, 2.0]]
## Combos de cada arma corpo a corpo (Bloco 6): [golpes, estamina por golpe]. Katana rápida e fraca; lança alcança
## mais longe; espadão e machado lentos e pesados.
const COMBOS := {
	"espada": [GOLPES, 12.0],
	"katana": [[["golpe1", 0.4, 0.4, 15.0, 2.3, 1.2], ["golpe2", 0.4, 0.4, 15.0, 2.3, 1.2], ["golpe3", 0.6, 0.45, 30.0, 2.5, 2.2]], 8.0],
	"lanca": [[["golpe1", 0.6, 0.45, 21.0, 3.2, 1.0], ["golpe2", 0.6, 0.45, 21.0, 3.2, 1.0], ["golpe3", 0.85, 0.5, 38.0, 3.4, 1.6]], 12.0],
	"espadao": [[["golpe1", 0.72, 0.5, 28.0, 2.5, 1.0], ["golpe2", 0.72, 0.5, 28.0, 2.5, 1.0], ["golpe3", 1.0, 0.55, 50.0, 2.8, 1.6]], 16.0],
	"machado": [[["golpe1", 0.68, 0.5, 30.0, 2.4, 1.1], ["golpe2", 0.68, 0.5, 30.0, 2.4, 1.1], ["golpe3", 0.95, 0.55, 54.0, 2.6, 1.8]], 16.0],
}
## Tiros (Bloco 6): [animação, duração, momento do disparo, dano, velocidade, explosão, estamina, projéteis em leque]
const TIROS := {"flecha": ["golpe1", 0.5, 0.5, 24.0, 34.0, 0.0, 7.0, 1], "fogo": ["golpe3", 0.75, 0.55, 30.0, 17.0, 2.2, 13.0, 1],
	"flecha_curta": ["golpe1", 0.36, 0.5, 16.0, 40.0, 0.0, 5.0, 1], "faca": ["golpe2", 0.45, 0.45, 11.0, 28.0, 0.0, 8.0, 3],
	"luz": ["golpe3", 0.6, 0.5, 22.0, 24.0, 0.0, 10.0, 1]}
const ESQUIVA_DUR := 0.55
const ESQUIVA_INVULNERAVEL := 0.38
const ESQUIVA_VEL := 8.5

var nome_heroi := "guerreiro_6"
var p: Dictionary                  # {root, J, rig, anim} de Personagem.criar
var anim: HumanoidAnimator
var modelo: Node3D
var espada: Node3D
var cam_base: Node3D
var cam_pitch_no: Node3D
var braco_cam: SpringArm3D
var camera: Camera3D
var lanterna_luz: SpotLight3D
var lanterna_brilho: OmniLight3D
var lanterna_vidro: StandardMaterial3D

# estado
var vida_max := 100.0
var vida := 100.0
var estamina_max := 100.0
var estamina := 100.0
var oleo_max := 100.0
var oleo := 100.0
var pocoes := 3
var lanterna_ligada := false
var cansado := false               # estamina zerou: só volta a correr/esquivar com 25
var morto := false
var congelado := false
var direcao := 0.0                 # para onde o modelo olha (rad)
var cam_yaw := 0.0
var cam_pitch := -0.28
var _mouse := Vector2.ZERO
var _espera_estamina := 0.0
var _coyote := 0.0
var _buffer_pulo := 0.0
var _tempo_no_ar := 0.0
var invulneravel := 0.0
var esquiva_t := 0.0
var _esquiva_dir := Vector3.ZERO
var golpe_i := -1                  # golpe atual do combo (-1 = nenhum)
var golpe_t := 0.0
var _golpe_acertou := false
var _proximo_golpe := false
var _combo_janela := 0.0
var _cura_t := 0.0
var _pad_corrida := false
var alvo_travado: Node3D = null
var acertos := 0                   # golpes que acertaram algo (usado nos testes)
var classe: Dictionary = {}        # dados do herói (HeroisData): ataque, vida, poder
var ataque := "espada"
var poder := ""
var poder_recarga := 0.0           # segundos até o poder poder ser usado de novo
var tiro_t := -1.0                 # tiro em andamento (heróis à distância)
var _tiro_saiu := false
var _mira: Node3D = null
var golpes: Array = GOLPES         # combo da arma deste herói (COMBOS)
var custo_golpe := ESTAMINA_GOLPE
var escudo_t := 0.0                # Gladiador: escudo erguido (recebe 1/5 do dano)
var dash_t := 0.0                  # Assassina: corte relâmpago em andamento
var _dash_dir := Vector3.ZERO
var _dash_feridos: Array = []
var _escudo_vis: Node3D = null

func _ready() -> void:
	pocoes = int(Settings.dif("pocoes"))
	collision_layer = Camadas.JOGADOR
	collision_mask = Camadas.MUNDO | Camadas.INIMIGO | Camadas.ALVO
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(48)
	var forma := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.4; cap.height = 1.85
	forma.shape = cap; forma.position.y = 0.925; add_child(forma)
	p = Personagem.criar(nome_heroi)
	modelo = p.root; add_child(modelo)
	anim = p.anim
	classe = HeroisData.por_id(nome_heroi)
	ataque = classe.get("ataque", "espada"); poder = classe.get("poder", "")
	vida_max = classe.get("vida", 100.0); vida = vida_max
	if COMBOS.has(ataque): golpes = COMBOS[ataque][0]; custo_golpe = COMBOS[ataque][1]
	match ataque:
		"flecha", "flecha_curta": espada = Equipamento.arco(p.rig.skel)
		"fogo": espada = Equipamento.cajado(p.rig.skel)
		"luz": espada = Equipamento.cajado(p.rig.skel, "handR", Color(1.0, 0.85, 0.45))
		"katana": espada = Equipamento.propria(p.rig.skel, "Katana")   # a Assassina já segura a katana no modelo
		"lanca": espada = Equipamento.lanca(p.rig.skel)
		"machado": espada = Equipamento.machado(p.rig.skel)
		"faca": espada = Equipamento.faca(p.rig.skel)
		"espadao": espada = Equipamento.propria(p.rig.skel, "Espadao")   # o Templário já traz a espada no modelo
		_: espada = Equipamento.espada(p.rig.skel)
	_criar_lanterna()
	# câmera: base independente que segue o herói com suavidade; o braço de mola encolhe ao bater em paredes
	cam_base = Node3D.new(); cam_base.top_level = true; add_child(cam_base)
	cam_pitch_no = Node3D.new(); cam_base.add_child(cam_pitch_no)
	braco_cam = SpringArm3D.new(); braco_cam.spring_length = 4.0; braco_cam.margin = 0.25
	braco_cam.collision_mask = Camadas.MUNDO | Camadas.CAMERA
	var esf := SphereShape3D.new(); esf.radius = 0.25; braco_cam.shape = esf
	braco_cam.add_excluded_object(get_rid())
	braco_cam.position = Vector3(OMBRO, 0, 0)   # câmera um pouco à direita do ombro (encolhe junto de paredes)
	cam_pitch_no.add_child(braco_cam)
	camera = Camera3D.new(); camera.fov = 65.0; camera.far = 250.0; braco_cam.add_child(camera)
	camera.current = true

## Lanterna de óleo presa à cintura (brilho quente) + facho que aponta para onde a câmera olha.
func _criar_lanterna() -> void:
	var sk: Skeleton3D = p.rig.skel
	var preso := BoneAttachment3D.new(); preso.bone_name = "hips"; sk.add_child(preso)
	var lamp := Node3D.new(); lamp.name = "Lanterna"; preso.add_child(lamp)
	lamp.position = Vector3(0.24, -0.05, 0.12)   # lado esquerdo do quadril, à frente
	var ferro := StandardMaterial3D.new(); ferro.albedo_color = Color(0.12, 0.11, 0.1); ferro.metallic = 0.7; ferro.roughness = 0.5
	lanterna_vidro = StandardMaterial3D.new(); lanterna_vidro.albedo_color = Color(1, 0.75, 0.4)
	lanterna_vidro.emission_enabled = true; lanterna_vidro.emission = Color(1, 0.6, 0.25); lanterna_vidro.emission_energy_multiplier = 0.0
	for peca in [[Vector3(0.09, 0.12, 0.09), Vector3.ZERO, lanterna_vidro], [Vector3(0.11, 0.02, 0.11), Vector3(0, 0.07, 0), ferro],
			[Vector3(0.11, 0.02, 0.11), Vector3(0, -0.07, 0), ferro], [Vector3(0.02, 0.05, 0.02), Vector3(0, 0.1, 0), ferro]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = peca[0]; m.mesh = b
		m.position = peca[1]; m.material_override = peca[2]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.add_child(m)
	lanterna_brilho = OmniLight3D.new(); lanterna_brilho.light_color = Color(1, 0.68, 0.38); lanterna_brilho.omni_range = 5.0
	lanterna_brilho.light_energy = 0.0; lanterna_brilho.shadow_enabled = false; lamp.add_child(lanterna_brilho)
	lanterna_luz = SpotLight3D.new(); lanterna_luz.top_level = true; add_child(lanterna_luz)
	lanterna_luz.light_color = Color(1, 0.8, 0.55); lanterna_luz.spot_range = 20.0; lanterna_luz.spot_angle = 32.0
	lanterna_luz.spot_attenuation = 0.8; lanterna_luz.light_energy = 0.0; lanterna_luz.visible = false
	lanterna_luz.shadow_enabled = Settings.quality != "baixo"

func spawn(pos: Vector3, yaw: float) -> void:
	global_position = pos; velocity = Vector3.ZERO
	cam_yaw = yaw; direcao = yaw + PI
	morto = false; vida = vida_max; estamina = estamina_max; golpe_i = -1; esquiva_t = 0.0; tiro_t = -1.0; dash_t = 0.0
	collision_mask |= Camadas.INIMIGO; escudo_t = 0.0
	anim.set_state("idle"); anim.one_shot = ""
	_ajustar_camera_ja()

func _ajustar_camera_ja() -> void:
	cam_base.global_position = global_position + Vector3(0, 1.6, 0)
	cam_base.rotation = Vector3(0, cam_yaw, 0); cam_pitch_no.rotation = Vector3(cam_pitch, 0, 0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse += e.relative

# ------------------------------------------------------------------ LAÇO PRINCIPAL
func _physics_process(dt: float) -> void:
	invulneravel = maxf(0.0, invulneravel - dt)
	_entrada_camera(dt)
	if morto or congelado:
		velocity.x = move_toward(velocity.x, 0, 20 * dt); velocity.z = move_toward(velocity.z, 0, 20 * dt)
		_gravidade_e_mover(dt)
		_animar(dt, 0.0, false)
		_atualizar_camera(dt)
		_atualizar_lanterna(dt)
		return
	var ent := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if Settings.using_pad and Input.is_action_just_pressed("run"): _pad_corrida = not _pad_corrida
	if ent.length() < 0.2: _pad_corrida = false
	var quer_correr := (Input.is_action_pressed("run") and not Settings.using_pad) or _pad_corrida
	var ocupado := golpe_i >= 0 or esquiva_t > 0.0 or _cura_t > 0.0 or tiro_t >= 0.0 or dash_t > 0.0
	var correndo := quer_correr and not cansado and ent.length() > 0.2 and not ocupado and is_on_floor()
	var vel := CORRER if correndo else ANDAR
	if _cura_t > 0.0: vel *= 0.4
	var quer := Vector3.ZERO
	if ent.length() > 0.05:
		quer = Basis(Vector3.UP, cam_yaw) * Vector3(ent.x, 0, ent.y)
		quer = quer.normalized() * vel * minf(1.0, ent.length())
	# estamina
	if correndo and quer.length() > 0.5: _gastar_estamina(ESTAMINA_CORRER * dt)
	_recuperar_estamina(dt)
	# ações (esquiva e ataque têm prioridade sobre andar)
	if Input.is_action_just_pressed("dodge"): _esquivar(quer)
	if Input.is_action_just_pressed("attack"): _atacar()
	if Input.is_action_just_pressed("flashlight"): alternar_lanterna()
	if Input.is_action_just_pressed("heal"): curar()
	if Input.is_action_just_pressed("special"): usar_poder()
	poder_recarga = maxf(0.0, poder_recarga - dt)
	escudo_t = maxf(0.0, escudo_t - dt)
	if _escudo_vis: _escudo_vis.visible = escudo_t > 0.0
	if Input.is_action_just_pressed("lock_target"): travar_alvo()
	if dash_t > 0.0:
		_atualizar_dash(dt)
	elif esquiva_t > 0.0:
		esquiva_t -= dt
		var f := 1.0 - esquiva_t / ESQUIVA_DUR
		var v := _esquiva_dir * ESQUIVA_VEL * (1.0 - f * 0.6)
		velocity.x = v.x; velocity.z = v.z
	elif golpe_i >= 0:
		_atualizar_golpe(dt)
	elif tiro_t >= 0.0:
		_atualizar_tiro(dt, quer)
	else:
		var acel := 12.0 if is_on_floor() else 4.0
		velocity.x = lerpf(velocity.x, quer.x, minf(1.0, acel * dt))
		velocity.z = lerpf(velocity.z, quer.z, minf(1.0, acel * dt))
		if alvo_travado and is_instance_valid(alvo_travado):
			var d := alvo_travado.global_position - global_position
			direcao = lerp_angle(direcao, atan2(d.x, d.z), 1.0 - exp(-12.0 * dt))
		elif quer.length() > 0.1:
			direcao = lerp_angle(direcao, atan2(quer.x, quer.z), 1.0 - exp(-12.0 * dt))
	_cura_t = maxf(0.0, _cura_t - dt)
	_combo_janela = maxf(0.0, _combo_janela - dt)
	# pulo com tolerância (coyote) e buffer
	if Input.is_action_just_pressed("jump"): _buffer_pulo = 0.14
	_buffer_pulo -= dt
	_coyote = 0.12 if is_on_floor() else _coyote - dt
	if _buffer_pulo > 0.0 and _coyote > 0.0 and not ocupado:
		velocity.y = PULO; _coyote = 0.0; _buffer_pulo = 0.0; anim.set_state("jump")
	if not Input.is_action_pressed("jump") and velocity.y > 3.0: velocity.y -= 25.0 * dt
	_gravidade_e_mover(dt)
	_animar(dt, Vector2(velocity.x, velocity.z).length() / ANDAR, correndo)
	_atualizar_camera(dt)
	_atualizar_lanterna(dt)
	if global_position.y < -30.0: receber_dano(vida_max)

func _gravidade_e_mover(dt: float) -> void:
	if not is_on_floor(): velocity.y = maxf(velocity.y - GRAVIDADE * dt, -30.0)
	elif velocity.y <= 0.0: velocity.y = -1.0
	var no_chao := is_on_floor()
	move_and_slide()
	if is_on_floor() and not no_chao and _tempo_no_ar > 0.35 and not morto: anim.play("land", 0.25)
	_tempo_no_ar = 0.0 if is_on_floor() else _tempo_no_ar + dt

# ------------------------------------------------------------------ ESTAMINA
func _gastar_estamina(n: float) -> void:
	estamina = maxf(0.0, estamina - n); _espera_estamina = ESTAMINA_ESPERA
	if estamina <= 0.0 and not cansado:
		cansado = true; Events.toast.emit("Sem fôlego!", "aviso")

func _recuperar_estamina(dt: float) -> void:
	if _espera_estamina > 0.0: _espera_estamina -= dt; return
	estamina = minf(estamina_max, estamina + ESTAMINA_RECUPERA * dt)
	if cansado and estamina >= 25.0: cansado = false

func pode_gastar(n: float) -> bool:
	return estamina >= n * 0.5 and not cansado   # com metade do custo ainda dá (fica no zero)

# ------------------------------------------------------------------ ESQUIVA
func _esquivar(quer: Vector3) -> void:
	if esquiva_t > 0.0 or not is_on_floor() or not pode_gastar(ESTAMINA_ESQUIVA): return
	if dash_t > 0.0: return
	if golpe_i >= 0 and golpe_t < (golpes[golpe_i][1] as float) * 0.5: return   # no meio do golpe não dá para cancelar
	golpe_i = -1; _proximo_golpe = false; tiro_t = -1.0
	_gastar_estamina(ESTAMINA_ESQUIVA)
	_esquiva_dir = quer.normalized() if quer.length() > 0.1 else -Vector3(sin(direcao), 0, cos(direcao))
	if quer.length() > 0.1: direcao = atan2(_esquiva_dir.x, _esquiva_dir.z)
	esquiva_t = ESQUIVA_DUR; invulneravel = maxf(invulneravel, ESQUIVA_INVULNERAVEL)
	anim.play("rolar" if quer.length() > 0.1 else "recuar", ESQUIVA_DUR)
	Audio.sfx("esquiva", Vector3.INF, -4.0)

func esquivando() -> bool:
	return esquiva_t > ESQUIVA_DUR - ESQUIVA_INVULNERAVEL

# ------------------------------------------------------------------ ATAQUE
func _atacar() -> void:
	if not is_on_floor() or esquiva_t > 0.0 or _cura_t > 0.0: return
	if dash_t > 0.0: return
	if not COMBOS.has(ataque):
		_comecar_tiro(); return
	if golpe_i >= 0:
		_proximo_golpe = true   # guarda o clique: o próximo golpe sai quando este terminar
		return
	var i := 0
	if _combo_janela > 0.0: i = (_ultimo_golpe + 1) % golpes.size()
	_comecar_golpe(i)

var _ultimo_golpe := 0
func _comecar_golpe(i: int) -> void:
	if not pode_gastar(custo_golpe): return
	_gastar_estamina(custo_golpe)
	golpe_i = i; _ultimo_golpe = i; golpe_t = 0.0; _golpe_acertou = false; _proximo_golpe = false
	# vira para o alvo travado, ou para o inimigo mais próximo à frente
	var alvo := alvo_travado if (alvo_travado and is_instance_valid(alvo_travado)) else _alvo_proximo(3.5, 70.0)
	if alvo:
		var d := alvo.global_position - global_position; direcao = atan2(d.x, d.z)
	else:
		var ent := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if ent.length() > 0.2:
			var q := Basis(Vector3.UP, cam_yaw) * Vector3(ent.x, 0, ent.y); direcao = atan2(q.x, q.z)
	anim.play(golpes[i][0], golpes[i][1])
	Audio.sfx("golpe_ar", Vector3.INF, -3.0)

func _atualizar_golpe(dt: float) -> void:
	var g: Array = golpes[golpe_i]
	golpe_t += dt
	var f: float = golpe_t / g[1]
	var frente := Vector3(sin(direcao), 0, cos(direcao))
	# pequeno avanço no início do golpe
	var avanco: float = g[5] * 3.0 if f < g[2] else 0.0
	velocity.x = frente.x * avanco; velocity.z = frente.z * avanco
	if not _golpe_acertou and f >= g[2]:
		_golpe_acertou = true
		_aplicar_golpe(g[3], g[4])
	if f >= 1.0:
		golpe_i = -1; _combo_janela = 0.45
		if _proximo_golpe and _ultimo_golpe < golpes.size() - 1: _comecar_golpe(_ultimo_golpe + 1)

func _aplicar_golpe(dano: float, alcance: float) -> void:
	var frente := Vector3(sin(direcao), 0, cos(direcao))
	var acertou := false
	for a in get_tree().get_nodes_in_group("alvos"):
		if not is_instance_valid(a) or not a.has_method("receber_dano"): continue
		var d: Vector3 = (a as Node3D).global_position - global_position; d.y = 0
		var dist := d.length()
		if dist > alcance + 0.4: continue
		if dist > 0.3 and rad_to_deg(frente.angle_to(d.normalized())) > 75.0: continue
		a.receber_dano(dano, global_position); acertou = true
	if acertou:
		if ataque in ["espada", "espadao", "katana"] and randf() < 0.35: Audio.sfx("acerto_metal", global_position + frente, -3.0)
		acertos += 1
		Settings.rumble(0.3, 0.5, 0.12)

# ------------------------------------------------------------------ TIRO (heróis à distância, Bloco 6)
func _comecar_tiro() -> void:
	var t: Array = TIROS[ataque]
	if tiro_t >= 0.0 or not pode_gastar(t[6]): return
	_gastar_estamina(t[6])
	tiro_t = 0.0; _tiro_saiu = false
	_mira = alvo_travado if (alvo_travado and is_instance_valid(alvo_travado)) else _alvo_proximo(26.0, 30.0)
	if _mira:
		var d := _mira.global_position - global_position; direcao = atan2(d.x, d.z)
	else:   # sem alvo: atira para onde a câmera olha
		var f := -cam_base.global_transform.basis.z; direcao = atan2(f.x, f.z)
	anim.play(t[0], t[1])

func _atualizar_tiro(dt: float, quer: Vector3) -> void:
	var t: Array = TIROS[ataque]
	tiro_t += dt
	velocity.x = quer.x * 0.25; velocity.z = quer.z * 0.25   # dá para andar devagar enquanto mira
	if _mira and is_instance_valid(_mira):
		var d := _mira.global_position - global_position; direcao = lerp_angle(direcao, atan2(d.x, d.z), 1.0 - exp(-14.0 * dt))
	if not _tiro_saiu and tiro_t >= t[1] * t[2]:
		_tiro_saiu = true; _disparar(t)
	if tiro_t >= t[1]: tiro_t = -1.0

func _disparar(t: Array) -> void:
	var frente := Vector3(sin(direcao), 0, cos(direcao))
	var origem := global_position + Vector3(0, 1.4, 0) + frente * 0.6
	var alvo := origem + frente * 20.0
	if _mira and is_instance_valid(_mira) and (not "estado" in _mira or _mira.estado != "morto"):
		var esc: float = _mira.dados.get("escala", 1.0) if "dados" in _mira and _mira.dados is Dictionary else 1.0
		alvo = _mira.global_position + Vector3(0, 1.0 * esc, 0)
	elif _mira == null:   # sem alvo: segue a inclinação da câmera
		var fc := -camera.global_transform.basis.z
		alvo = origem + Vector3(frente.x, clampf(fc.y + 0.15, -0.4, 0.4), frente.z).normalized() * 20.0
	var dir := (alvo - origem).normalized()
	var n: int = t[7]
	for k in n:   # facas: três em leque (±12°)
		var giro := deg_to_rad(12.0) * (k - (n - 1) / 2.0)
		lancar(origem, dir.rotated(Vector3.UP, giro), "flecha" if ataque == "flecha_curta" else ataque, t[3], t[4], t[5])
	Audio.sfx({"flecha": "flecha", "flecha_curta": "flecha", "faca": "faca", "fogo": "bola_fogo", "luz": "raio_luz"}.get(ataque, "golpe_ar"), Vector3.INF, -3.0)

## Cria um projétil do herói (tiros e poderes como a chuva de facas).
func lancar(origem: Vector3, dir: Vector3, tipo: String, dano: float, vel: float, explosao := 0.0) -> ProjetilHeroi:
	var pr := ProjetilHeroi.new(); pr.heroi = self; pr.tipo = tipo
	pr.direcao = dir.normalized(); pr.dano = dano; pr.vel = vel; pr.raio_explosao = explosao
	get_parent().add_child(pr); pr.global_position = origem
	return pr

func usar_poder() -> bool:
	if poder == "" or poder_recarga > 0.0 or morto or esquiva_t > 0.0 or dash_t > 0.0: return false
	golpe_i = -1; tiro_t = -1.0; _proximo_golpe = false
	if not Poderes.usar(self, poder): return false
	poder_recarga = Poderes.RECARGA.get(poder, 15.0)
	Audio.sfx("escudo" if poder == "escudo" else "poder", Vector3.INF, -2.0)
	FalasHerois.dizer(nome_heroi, "poder", 6.0, 0.7)   # voz do herói (Prompt 7.2)
	if dash_t <= 0.0: anim.play("golpe3", 0.6)
	return true

## Corte relâmpago (Assassina): dispara para a frente, invulnerável, cortando todos no caminho uma vez.
func comecar_dash(dir: Vector3) -> void:
	_dash_dir = dir.normalized(); dash_t = Poderes.DASH_DUR; _dash_feridos = []
	direcao = atan2(_dash_dir.x, _dash_dir.z); invulneravel = maxf(invulneravel, Poderes.DASH_DUR + 0.2)
	collision_mask &= ~Camadas.INIMIGO   # atravessa as criaturas
	anim.play("golpe3", Poderes.DASH_DUR)

func _atualizar_dash(dt: float) -> void:
	dash_t -= dt
	if dash_t <= 0.0: collision_mask |= Camadas.INIMIGO
	velocity.x = _dash_dir.x * Poderes.DASH_VEL; velocity.z = _dash_dir.z * Poderes.DASH_VEL
	for a in get_tree().get_nodes_in_group("alvos"):
		if a in _dash_feridos or not is_instance_valid(a) or not a.has_method("receber_dano"): continue
		var d: Vector3 = (a as Node3D).global_position - global_position; d.y = 0
		if d.length() < 1.8:
			_dash_feridos.append(a); a.receber_dano(Poderes.DASH_DANO, global_position); acertos += 1

## Mostra/esconde a bolha do escudo do Gladiador.
func erguer_escudo(dura: float) -> void:
	escudo_t = dura
	if _escudo_vis == null:
		_escudo_vis = Poderes.bolha(Color(0.55, 0.75, 1.0, 0.22)); add_child(_escudo_vis); _escudo_vis.position.y = 0.95
	_escudo_vis.visible = true

func _alvo_proximo(alcance: float, angulo: float) -> Node3D:
	var frente := -cam_base.global_transform.basis.z; frente.y = 0; frente = frente.normalized()
	var melhor: Node3D = null; var melhor_d := alcance
	for a in get_tree().get_nodes_in_group("alvos"):
		if not is_instance_valid(a) or (a.has_method("vivo") and not a.vivo()): continue
		var d: Vector3 = (a as Node3D).global_position - global_position; d.y = 0
		if d.length() < melhor_d and rad_to_deg(frente.angle_to(d.normalized())) < angulo:
			melhor = a; melhor_d = d.length()
	return melhor

func travar_alvo() -> void:
	if alvo_travado: alvo_travado = null; return
	alvo_travado = _alvo_proximo(15.0, 45.0)

# ------------------------------------------------------------------ VIDA E CURA
func receber_dano(n: float, de := Vector3.INF) -> bool:
	if morto or invulneravel > 0.0: return false
	n *= Settings.dif("dano")
	if escudo_t > 0.0: n *= 0.2
	vida = maxf(0.0, vida - n)
	invulneravel = 0.5
	Audio.sfx("dano_heroi", Vector3.INF, -2.0)
	Settings.rumble(0.4, 0.7, 0.2)
	if de != Vector3.INF:
		var k := global_position - de; k.y = 0
		if k.length() > 0.01: velocity += k.normalized() * 5.0
	if vida <= 0.0: _morrer(); FalasHerois.dizer(nome_heroi, "morte", 0.0)
	else:
		anim.play("hurt", 0.35)
		if n >= 15.0 or vida < vida_max * 0.3: FalasHerois.dizer(nome_heroi, "dor", 10.0, 0.6)
	return true

func curar() -> bool:
	if pocoes <= 0 or vida >= vida_max or _cura_t > 0.0 or golpe_i >= 0 or esquiva_t > 0.0: return false
	pocoes -= 1; vida = minf(vida_max, vida + CURA); _cura_t = 0.9
	Audio.sfx("pocao", Vector3.INF, -3.0)
	anim.play("collect", 0.9)
	return true

func _morrer() -> void:
	morto = true; golpe_i = -1; esquiva_t = 0.0; alvo_travado = null; tiro_t = -1.0; dash_t = 0.0; escudo_t = 0.0
	collision_mask |= Camadas.INIMIGO
	anim.set_state("defeat")
	morreu.emit()

# ------------------------------------------------------------------ SONS (Prompt 7.3)
var _passo_d := 0.0
func _passos(dt: float, vel: float, correndo: bool) -> void:
	if not is_on_floor() or vel < 0.3 or morto: _passo_d = 0.9; return
	_passo_d += vel * dt
	if _passo_d >= (1.9 if correndo and vel > 4.5 else 1.35):
		_passo_d = 0.0
		var piso = get_parent().get("piso") if get_parent() else null
		Audio.sfx("passo_" + (str(piso) if piso else "pedra"), Vector3.INF, -6.0 if correndo else -9.0, 0.12)

# ------------------------------------------------------------------ LANTERNA
func alternar_lanterna() -> void:
	if not lanterna_ligada and oleo <= 0.0:
		Events.toast.emit("A lanterna está sem óleo.", "aviso"); return
	lanterna_ligada = not lanterna_ligada
	Audio.sfx("lanterna", Vector3.INF, -6.0)

func recarregar_oleo(n: float) -> void:
	oleo = minf(oleo_max, oleo + n)

func _atualizar_lanterna(dt: float) -> void:
	if lanterna_ligada:
		oleo = maxf(0.0, oleo - OLEO_GASTO * Settings.dif("oleo") * dt)
		if oleo <= 0.0:
			lanterna_ligada = false; Events.toast.emit("O óleo da lanterna acabou.", "aviso")
	var forca := 0.0
	if lanterna_ligada:
		forca = 1.0
		if oleo < 20.0:   # pouco óleo: a chama vacila
			var t := Time.get_ticks_msec() * 0.001
			forca = 0.55 + 0.45 * clampf(sin(t * 13.0) * sin(t * 5.3) + 0.6, 0.0, 1.0)
	lanterna_luz.visible = forca > 0.0
	lanterna_luz.light_energy = 4.0 * forca
	lanterna_brilho.light_energy = 0.9 * forca
	lanterna_vidro.emission_energy_multiplier = 2.5 * forca
	if forca > 0.0:
		# facho sai do peito e aponta para onde a câmera olha (um pouco para baixo)
		var frente := -camera.global_transform.basis.z
		var origem := global_position + Vector3(0, 1.35, 0) + Vector3(sin(direcao), 0, cos(direcao)) * 0.35
		var alvo := camera.global_position + frente * 14.0 + Vector3(0, -1.2, 0)
		lanterna_luz.global_position = origem
		if origem.distance_to(alvo) > 0.1: lanterna_luz.look_at(alvo, Vector3.UP)

# ------------------------------------------------------------------ CÂMERA
func _entrada_camera(dt: float) -> void:
	var sens := 0.0024 * Settings.sensitivity
	cam_yaw -= _mouse.x * sens
	cam_pitch -= _mouse.y * sens * (-1.0 if Settings.invert_y else 1.0)
	_mouse = Vector2.ZERO
	var ax := Input.get_action_strength("aim_right") - Input.get_action_strength("aim_left")
	var ay := Input.get_action_strength("aim_up") - Input.get_action_strength("aim_down")
	if Settings.using_pad and Settings.invert_y: ay = -ay
	if absf(ax) > 0.0: cam_yaw -= dt * 2.2 * Settings.sensitivity * signf(ax) * pow(absf(ax), 1.5)
	if absf(ay) > 0.0: cam_pitch += dt * 1.4 * Settings.sensitivity * signf(ay) * pow(absf(ay), 1.5)
	if alvo_travado:
		if not is_instance_valid(alvo_travado) or (alvo_travado.has_method("vivo") and not alvo_travado.vivo()) \
				or alvo_travado.global_position.distance_to(global_position) > 18.0:
			alvo_travado = null
		else:
			var d := alvo_travado.global_position - global_position
			cam_yaw = lerp_angle(cam_yaw, atan2(-d.x, -d.z), 1.0 - exp(-8.0 * dt))
			cam_pitch = lerpf(cam_pitch, -0.3, 1.0 - exp(-5.0 * dt))
	cam_pitch = clampf(cam_pitch, -1.2, 0.5)

func _atualizar_camera(dt: float) -> void:
	var alvo := global_position + Vector3(0, 1.6, 0)
	var base := cam_base.global_position.lerp(alvo, 1.0 - exp(-14.0 * dt))
	cam_base.rotation = Vector3(0, cam_yaw, 0)
	cam_pitch_no.rotation = Vector3(cam_pitch, 0, 0)
	# A base da câmera segue com atraso: não deixa ela ficar do outro lado de uma parede (ex.: ao passar por uma porta).
	base = alvo + (base - alvo) * _livre(alvo, base)
	cam_base.global_position = base
	# O braço sai do ombro direito (0,55 m). Com o ombro encostado numa parede, esse ponto ficaria do outro lado e a
	# câmera atravessaria; então o ombro se aproxima do centro até onde há espaço.
	var lado := cam_base.global_basis.x.normalized() * OMBRO
	braco_cam.position.x = OMBRO * _livre(base, base + lado)

const OMBRO := 0.55
var _esfera_cam: SphereShape3D

## Fração livre (0..1) do caminho de `de` até `ate` para uma esfera do tamanho da câmera (para antes de encostar).
func _livre(de: Vector3, ate: Vector3) -> float:
	if de.distance_squared_to(ate) < 0.0001: return 1.0
	if _esfera_cam == null: _esfera_cam = SphereShape3D.new(); _esfera_cam.radius = 0.28
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _esfera_cam
	q.transform = Transform3D(Basis(), de); q.motion = ate - de
	q.collision_mask = Camadas.MUNDO | Camadas.CAMERA; q.exclude = [get_rid()]
	var r := get_world_3d().direct_space_state.cast_motion(q)
	return clampf(r[0], 0.0, 1.0)

# ------------------------------------------------------------------ ANIMAÇÃO
func _animar(dt: float, vel: float, correndo: bool) -> void:
	if morto: anim.set_state("defeat")
	elif not is_on_floor() and _tempo_no_ar > 0.1: anim.set_state("jump" if velocity.y > 0 else "fall")
	elif vel > 0.15 and golpe_i < 0 and esquiva_t <= 0.0 and tiro_t < 0.0 and dash_t <= 0.0: anim.set_state("run" if correndo and vel > 1.2 else "walk")
	else: anim.set_state("idle")
	anim.update(dt, vel)
	_passos(dt, vel, correndo)
	modelo.rotation.y = direcao
	# piscando enquanto invulnerável depois de levar dano (não na esquiva)
	(p.J.body as Node3D).visible = morto or esquiva_t > 0.0 or not (invulneravel > 0.0 and int(invulneravel * 20.0) % 2 == 0)
