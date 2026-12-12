class_name BauAlmas
extends StaticBody3D
## Baú das Almas: o ponto de salvamento do jogo (um por fase). Baú antigo de madeira e ferro (Poly Haven, CC0)
## com almas azuladas flutuando em volta e uma luz fria que pulsa. Ao abrir [E], a tampa levanta, as almas sobem
## e o jogo é salvo. É a ÚNICA forma de salvar (nada automático, pedido do usuário).

signal aberto

var fase := ""                 # "vilarejo", "floresta", "cabana" ou "piramide"
var _tampa: Node3D
var _luz: OmniLight3D
var _almas: GPUParticles3D
var _rajada: GPUParticles3D
var _abrindo := false
var _brilho_dentro: MeshInstance3D
var _t := 0.0

const COR := Color(0.22, 0.62, 1.0)
const ESCALA := 1.15

func _init(fase_: String = "") -> void:
	fase = fase_
	name = "BauAlmas"
	collision_layer = Camadas.MUNDO; collision_mask = 0
	set_meta("titulo", "Abrir o Baú das Almas (salvar o jogo)")
	add_to_group("interagiveis")

func _ready() -> void:
	var modelo: Node3D = load("res://assets/modelos/bau_almas/bau_almas.glb").instantiate()
	modelo.scale = Vector3.ONE * ESCALA; add_child(modelo)
	_tampa = modelo.find_child("treasure_chest_lid", true, false) as Node3D
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 60.0
	var forma := CollisionShape3D.new(); var cx := BoxShape3D.new()
	cx.size = Vector3(1.0, 0.75, 0.6) * ESCALA; forma.shape = cx; forma.position.y = 0.37 * ESCALA; add_child(forma)
	_luz = OmniLight3D.new(); _luz.light_color = COR; _luz.omni_range = 4.5; _luz.light_energy = 1.4
	_luz.shadow_enabled = false; _luz.position = Vector3(0, 0.9, 0.35); _luz.distance_fade_enabled = true
	_luz.distance_fade_begin = 35.0; _luz.distance_fade_length = 10.0; add_child(_luz)
	_almas = _particulas(18, 3.2, Vector3(0.55, 0.15, 0.35), 0.18, 0.25, 0.15)
	_almas.position = Vector3(0, 0.75, 0); add_child(_almas)
	_rajada = _particulas(48, 1.8, Vector3(0.35, 0.05, 0.2), 1.2, 2.2, 0.26)
	_rajada.one_shot = true; _rajada.emitting = false; _rajada.explosiveness = 0.75
	_rajada.position = Vector3(0, 0.6, 0); add_child(_rajada)
	# brilho azul no fundo do baú (só aparece com a tampa aberta)
	_brilho_dentro = MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(0.78, 0.4) * ESCALA
	_brilho_dentro.mesh = pl; _brilho_dentro.position = Vector3(0, 0.36 * ESCALA, 0)
	var mb := StandardMaterial3D.new(); mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.albedo_color = Color(0.55, 0.85, 1.0); mb.albedo_texture = _brilho(); mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_brilho_dentro.material_override = mb; _brilho_dentro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brilho_dentro.visible = false; add_child(_brilho_dentro)

## Partículas de "alma": pontos azulados que sobem devagar e somem (material sem sombra, aditivo).
func _particulas(qtd: int, vida: float, caixa: Vector3, v_min: float, v_max: float, tam: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = qtd; p.lifetime = vida
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = caixa
	pm.direction = Vector3(0, 1, 0); pm.spread = 18.0; pm.gravity = Vector3(0, 0.05, 0)
	pm.initial_velocity_min = v_min; pm.initial_velocity_max = v_max
	pm.turbulence_enabled = true; pm.turbulence_noise_strength = 0.6; pm.turbulence_noise_scale = 2.0
	var g := Gradient.new(); g.set_color(0, Color(COR, 0.0)); g.add_point(0.25, Color(COR.lightened(0.1), 0.85)); g.set_color(1, Color(COR.darkened(0.2), 0.0))
	var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	var curva := Curve.new(); curva.add_point(Vector2(0, 0.4)); curva.add_point(Vector2(0.4, 1.0)); curva.add_point(Vector2(1, 0.2))
	var ct := CurveTexture.new(); ct.curve = curva; pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(tam, tam)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # mistura normal: continua azul também de dia (aditivo ficava branco)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	m.albedo_texture = _brilho()
	q.material = m; p.draw_pass_1 = q
	return p

static var _tex_brilho: Texture2D
static func _brilho() -> Texture2D:
	if _tex_brilho: return _tex_brilho
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 32; t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0)
	_tex_brilho = t
	return t

func _process(dt: float) -> void:
	_t += dt
	if not _abrindo: _luz.light_energy = 1.25 + 0.35 * sin(_t * 1.7) + 0.1 * sin(_t * 5.3)

## Ponto na frente do baú (onde o herói fica ao "Continuar") e a direção para olhar o baú.
## (Um pouco para a esquerda, para o corpo do herói não esconder o baú da câmera, que fica sobre o ombro direito.)
func ponto_frente() -> Vector3:
	return global_position + global_basis.z.normalized() * 1.7 - global_basis.x.normalized() * 0.8 + Vector3(0, 0.1, 0)

func yaw_frente() -> float:
	var d := global_position - ponto_frente()
	return atan2(-d.x, -d.z)

## Abre o baú e salva. Devolve true se o arquivo foi gravado.
func abrir(heroi: Heroi) -> bool:
	if _abrindo: return false
	_abrindo = true
	var ok := Salvamento.salvar(fase, heroi)
	Audio.sfx("rangido", global_position, -4.0)
	Audio.sfx("fantasma", global_position, -6.0)
	_rajada.restart(); _rajada.emitting = true
	_brilho_dentro.visible = true
	var t := create_tween()
	if _tampa: t.tween_property(_tampa, "rotation:x", -1.75, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_luz, "light_energy", 4.0, 0.4)
	t.tween_interval(1.6)
	if _tampa: t.tween_property(_tampa, "rotation:x", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_luz, "light_energy", 1.4, 0.6)
	t.tween_callback(func(): _abrindo = false; _brilho_dentro.visible = false)
	if ok: Events.toast.emit("Jogo salvo no Baú das Almas.", "missao")
	else: Events.toast.emit("Não foi possível salvar o jogo.", "aviso")
	aberto.emit()
	return ok
