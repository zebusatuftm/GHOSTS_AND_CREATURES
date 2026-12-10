class_name AnimShader
extends RefCounted
## Anima um modelo SEM esqueleto (Prompt 3.3) pelo shader `corpo_animado` — mesma interface do HumanoidAnimator
## (state, one_shot, set_state, play, update), para a Criatura usar qualquer um dos dois. Usado no gigante, no troll
## e na rainha-aranha, cujos esqueletos rasgavam a malha (armas grandes, corpo curvado, 8 patas).
## Estrutura: raiz (o dono gira em Y) → pivo (inclina no golpe e na queda) → modelo centrado com os pés no chão.

const SHADER := preload("res://shaders/corpo_animado.gdshader")
const SHADER_FANTASMA := preload("res://shaders/corpo_fantasma.gdshader")   # modo 2: flutua, meio transparente

var raiz: Node3D
var pivo: Node3D
var state := "idle"
var one_shot := ""
var mats: Array[ShaderMaterial] = []
var veu: ShaderMaterial         # fantasma (modo 2): luz azulada por cima do modelo original
var freq := 1.0                 # passos mais lentos para bichos grandes
var _t := 0.0
var _dur := 1.0
var _fase := 0.0
var _passo := 0.0
var _tremor := 0.0
var _queda := 0.0

func _init(arquivo: String, modo := 0, opcoes := {}) -> void:
	raiz = Node3D.new(); raiz.name = "AnimShader"
	pivo = Node3D.new(); pivo.name = "pivo"; raiz.add_child(pivo)
	var m: Node3D = load(arquivo).instantiate(); pivo.add_child(m)
	# centraliza: pés no chão, meio em x/z
	var caixa := AABB(); var primeiro := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = _rel(mi, m) * (mi as MeshInstance3D).get_aabb()
		caixa = a if primeiro else caixa.merge(a); primeiro = false
	m.position = -Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
	if modo == 2:   # fantasma: modelo intacto + véu azulado translúcido por cima (next_pass)
		veu = ShaderMaterial.new(); veu.shader = SHADER_FANTASMA
		for k in opcoes: veu.set_shader_parameter(k, opcoes[k])
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var malha: MeshInstance3D = mi
			for s in malha.mesh.get_surface_count():
				var orig := malha.get_active_material(s)
				if orig == null: continue
				var dup: Material = orig.duplicate(); dup.next_pass = veu
				malha.set_surface_override_material(s, dup)
		return
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var malha: MeshInstance3D = mi
		var aabb := malha.get_aabb()
		for s in malha.mesh.get_surface_count():
			var orig := malha.get_active_material(s)
			var sm := ShaderMaterial.new(); sm.shader = SHADER
			if orig is StandardMaterial3D:
				var o := orig as StandardMaterial3D
				sm.set_shader_parameter("tex_cor", o.albedo_texture); sm.set_shader_parameter("cor", o.albedo_color)
				if o.normal_enabled and o.normal_texture:
					sm.set_shader_parameter("tex_normal", o.normal_texture); sm.set_shader_parameter("tem_normal", true)
				var mr := o.roughness_texture if o.roughness_texture else o.metallic_texture
				if mr: sm.set_shader_parameter("tex_mr", mr); sm.set_shader_parameter("tem_mr", true)
				sm.set_shader_parameter("rugosidade", o.roughness); sm.set_shader_parameter("metalico", o.metallic)
			sm.set_shader_parameter("modo", modo)
			sm.set_shader_parameter("base", Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z))
			sm.set_shader_parameter("altura", aabb.size.y)
			for k in opcoes: sm.set_shader_parameter(k, opcoes[k])
			malha.set_surface_override_material(s, sm); mats.append(sm)

static func _rel(n: Node3D, topo: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY; var x: Node = n
	while x and x != topo:
		t = (x as Node3D).transform * t; x = x.get_parent()
	return t

func set_state(s: String) -> void: state = s

## Fantasmas: 0 visível .. 1 sumido.
func sumir(f: float) -> void:
	if veu: veu.set_shader_parameter("sumir", f)
	pivo.visible = f < 0.9   # o modelo aparece inteiro (sem mudar a forma); o véu acende e apaga

func play(nome: String, dur: float) -> void:
	one_shot = nome; _t = 0.0; _dur = maxf(dur, 0.05)
	if nome == "hurt": _tremor = 1.0

func update(dt: float, speed := 0.0) -> void:
	var alvo_passo := clampf(speed, 0.0, 1.3) if state in ["walk", "run"] else 0.0
	_passo = lerpf(_passo, alvo_passo, 1.0 - exp(-6.0 * dt))
	_fase = fmod(_fase + dt * (2.2 + 5.5 * _passo) * freq, TAU * 4.0)
	_tremor = maxf(0.0, _tremor - dt * 3.0)
	var golpe := 0.0
	if one_shot != "":
		_t += dt
		var f := _t / _dur
		if one_shot.begins_with("golpe"):
			if f < 0.55: golpe = -smoothstep(0.0, 0.55, f)                       # preparo (aviso)
			elif f < 0.7: golpe = lerpf(-1.0, 1.0, (f - 0.55) / 0.15)              # pancada
			else: golpe = lerpf(1.0, 0.0, smoothstep(0.7, 1.0, f))
		if f >= 1.0: one_shot = ""
	_queda = move_toward(_queda, 1.0 if state == "defeat" else 0.0, dt * 1.6)
	pivo.rotation.x = golpe * 0.12 - _queda * 1.45 * (1.0 if state == "defeat" else 0.0)
	pivo.position.y = -_queda * 0.15
	if veu: veu.set_shader_parameter("tremor", _tremor)
	for sm in mats:
		sm.set_shader_parameter("fase", _fase); sm.set_shader_parameter("passo", _passo)
		sm.set_shader_parameter("golpe", golpe); sm.set_shader_parameter("tremor", _tremor)
