class_name SkinnedRig
extends Node3D
## Liga um modelo com esqueleto (GLB feito no Blender) às articulações procedurais do jogo.
## As articulações invisíveis (hips, spine, chest, ...) continuam sendo animadas pelo HumanoidAnimator;
## cada quadro, os ossos de mesmo nome recebem a mesma rotação (relativa à pose de descanso).
## Ossos extras (cabelo e abas do casaco) ganham movimento secundário com molas.
## Assim todas as animações, estados e scripts existentes continuam funcionando com o modelo novo.

var J: Dictionary
var body: Node3D
var skel: Skeleton3D
var model: Node3D
var order: Array = []          # índices dos ossos com pais antes dos filhos
var joint_of := {}             # índice do osso -> nome da articulação
var rest_body := {}            # índice -> Transform3D de descanso no espaço do "body"
var rest_local := {}           # índice -> Transform3D local de descanso
var jrest := {}                # nome da articulação -> Transform3D de descanso no espaço do "body"
var skel_rel := Transform3D()
var mats := {}                 # materiais únicos desta instância (Core, Circuit, Actuator, Emitter, Indicator0..3)
var springs := {}              # índice -> {"a": Vector2, "v": Vector2}
var last_pos := Vector3.INF
var vel_local := Vector3.ZERO
var acc_local := Vector3.ZERO
## Animações de locomoção do Mixamo ("Walking" e "Running", no lugar, sem deslocamento). Podem vir do próprio modelo
## ou de um arquivo só de animações (anim_glb: assets/animacoes/andar_correr.glb). O movimento é copiado osso a
## osso pela diferença em relação à pose de descanso, então funciona em esqueletos diferentes com os mesmos nomes.
## Em "walk"/"run" no chão elas comandam o corpo; os braços voltam para a animação do jogo durante ataques, poderes e
## escudo. Pulo, queda, interação, derrota e vitória continuam com a animação procedural.
var animator = null            # HumanoidAnimator que comanda este modelo (registra-se sozinho)
var clips := {}                # nome -> {"anim": Animation, "rot": {osso_fonte: faixa}, "pos": {osso_fonte: faixa}}
var clip_w := 0.0              # peso da animação (0 = só procedural)
var clip_arm_w := 0.0          # peso nos braços
var clip_run := 0.0            # mistura andar (0) -> correr (1)
var clip_phase := 0.0          # fase normalizada do ciclo (0..1), comum às duas animações
const CLIP_SPEED := {"Walking": 1.54, "Running": 2.6}   # velocidade natural de cada animação (m/s), medida
const ARM_BONES := ["claviculaL", "claviculaR", "shoulderL", "shoulderR", "elbowL", "elbowR", "handL", "handR"]
var arm_idx := {}
var src_root: Node3D = null    # cena de onde vêm as animações (o próprio modelo ou o arquivo só de animações)
var src_sk: Skeleton3D
var src_q := Quaternion()      # orientação do esqueleto-fonte no referencial do personagem
var src_scale := 1.0
var src_rest_l := {}           # osso-fonte -> rotação local de descanso
var src_rest_g := {}           # osso-fonte -> rotação global de descanso
var src_order: Array = []
var src_of := {}               # osso do modelo -> osso-fonte de mesmo nome
var clip_delta := {}           # osso do modelo -> rotação da animação em relação ao descanso (referencial do personagem)
var clip_hip_y := 0.0          # sobe-e-desce do quadril na animação (m)
## Pernas: modelos com as pernas abertas no descanso. Andando e correndo, a perna inteira gira para dentro até o
## pé ficar a LEG_PE_X do eixo do quadril (lição da LUMA do ENERGIA ZERO). Ajustável por personagem.
var LEG_PE_X := 0.09
var leg_fix := {}              # osso da perna -> rotação para dentro (referencial do personagem)
var own_src := false

const LAYER_PROPRIO := 1 << 10   # camada de render só do modelo com esqueleto

## Ossos com movimento de mola (nenhum por enquanto; ex.: capa ou cabelo com ossos próprios no futuro).
const SPRING_BONES: Array[String] = []

static func _rel(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D()
	var c: Node = n
	while c and c != root:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t

func setup(joints: Dictionary, glb: PackedScene, unique_mats: Array = [], proprio := false, anim_glb: PackedScene = null) -> void:
	J = joints; body = J.body
	name = "SkinnedRig"
	body.add_child(self)
	model = glb.instantiate(); add_child(model)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m3: MeshInstance3D = mi
		m3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if not proprio: continue   # personagens das cenas: luz normal da cena
		m3.layers = LAYER_PROPRIO   # a luz do núcleo (que ilumina o chão em volta) não acende o próprio cabelo/rosto
		for s2 in m3.mesh.get_surface_count():
			var sm = m3.get_active_material(s2)
			if sm is BaseMaterial3D:
				# a luz ambiente colorida da fase (verde na Fase 1) não tinge cabelo e rosto; quem preenche as sombras é
				# a luz neutra só da LUMA (luma.gd)
				sm.disable_ambient_light = true; sm.metallic_specular = 0.25
				if sm.resource_name.begins_with("Cabelo"):   # mechas: recorte por transparência (leve, sem ordenar camadas)
					sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; sm.alpha_scissor_threshold = 0.4
					sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		for s in m3.mesh.get_surface_count():
			var mt: Material = m3.mesh.surface_get_material(s)
			if mt and mt.resource_name in unique_mats:
				if not mats.has(mt.resource_name): mats[mt.resource_name] = mt.duplicate()
				m3.set_surface_override_material(s, mats[mt.resource_name])
	for k in J: jrest[k] = _rel(J[k], body)
	skel_rel = _rel(skel, body)
	for i in skel.get_bone_count():
		var bn := skel.get_bone_name(i)
		if J.has(bn): joint_of[i] = bn
		rest_local[i] = skel.get_bone_rest(i)
		rest_body[i] = skel_rel * skel.get_bone_global_rest(i)
		if bn in SPRING_BONES: springs[i] = {"a": Vector2.ZERO, "v": Vector2.ZERO}
	for bn in ARM_BONES:
		var bi := skel.find_bone(bn)
		if bi >= 0: arm_idx[bi] = true
	_setup_clips(anim_glb)
	var added := {}
	while order.size() < skel.get_bone_count():
		for i in skel.get_bone_count():
			if added.has(i): continue
			var p := skel.get_bone_parent(i)
			if p == -1 or added.has(p): order.append(i); added[i] = true

func _setup_clips(anim_glb: PackedScene) -> void:
	own_src = anim_glb == null
	src_root = model if own_src else anim_glb.instantiate()
	var aps := src_root.find_children("*", "AnimationPlayer", true, false)
	var sks := src_root.find_children("*", "Skeleton3D", true, false)
	if aps.is_empty() or sks.is_empty():
		if not own_src: src_root.free()
		src_root = null; return
	var ap: AnimationPlayer = aps[0]
	ap.stop(); ap.active = false   # as poses são aplicadas aqui, à mão
	src_sk = sks[0]
	var sr := _rel(src_sk, src_root)
	src_q = sr.basis.orthonormalized().get_rotation_quaternion(); src_scale = sr.basis.get_scale().x
	for sb in src_sk.get_bone_count():
		src_rest_l[sb] = src_sk.get_bone_rest(sb).basis.orthonormalized().get_rotation_quaternion()
		src_rest_g[sb] = src_sk.get_bone_global_rest(sb).basis.orthonormalized().get_rotation_quaternion()
	var added := {}
	while src_order.size() < src_sk.get_bone_count():
		for sb in src_sk.get_bone_count():
			if added.has(sb): continue
			var pp := src_sk.get_bone_parent(sb)
			if pp == -1 or added.has(pp): src_order.append(sb); added[sb] = true
	for i in skel.get_bone_count():
		var sb := src_sk.find_bone(skel.get_bone_name(i))
		if sb >= 0: src_of[i] = sb
	for cn in CLIP_SPEED:
		if not ap.has_animation(cn): continue
		var an: Animation = ap.get_animation(cn)
		var c := {"anim": an, "rot": {}, "pos": {}}
		for ti in an.get_track_count():
			var sb := src_sk.find_bone(String(an.track_get_path(ti).get_concatenated_subnames()))
			if sb < 0: continue
			if an.track_get_type(ti) == Animation.TYPE_ROTATION_3D: c.rot[sb] = ti
			elif an.track_get_type(ti) == Animation.TYPE_POSITION_3D and src_sk.get_bone_parent(sb) == -1: c.pos[sb] = ti
		clips[cn] = c
	# pernas para dentro ao andar
	for sd in ["L", "R"]:
		var a := skel.find_bone("thigh" + sd); var f := skel.find_bone("foot" + sd)
		if a < 0 or f < 0: continue
		var v: Vector3 = (rest_body[f] as Transform3D).origin - (rest_body[a] as Transform3D).origin
		if absf(v.x) <= LEG_PE_X: continue
		var v2 := Vector3(signf(v.x) * LEG_PE_X, v.y, v.z)
		var q := Quaternion(v.normalized(), v2.normalized())
		for bn in ["thigh", "knee", "foot"]:
			var bi := skel.find_bone(bn + sd)
			if bi >= 0: leg_fix[bi] = q

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and src_root != null and not own_src and is_instance_valid(src_root):
		src_root.free()

## Pose da animação (mistura andar/correr) copiada para o referencial do personagem.
func _sample_clips() -> void:
	clip_delta.clear(); clip_hip_y = 0.0
	var loc := {}
	var hip := 0.0
	var tot := 0.0
	for cn in clips:
		var wc := clip_run if cn == "Running" else 1.0 - clip_run
		if clips.size() == 1: wc = 1.0
		if wc <= 0.001: continue
		var c: Dictionary = clips[cn]
		var an: Animation = c.anim
		var t := clip_phase * an.length
		var f := wc / (tot + wc)
		for sb in c.rot:
			var q: Quaternion = an.rotation_track_interpolate(c.rot[sb], t)
			loc[sb] = q if not loc.has(sb) else (loc[sb] as Quaternion).slerp(q, f)
		for sb in c.pos:
			var dy: float = ((an.position_track_interpolate(c.pos[sb], t) as Vector3).y - src_sk.get_bone_rest(sb).origin.y) * src_scale
			hip = lerpf(hip, dy, f) if tot > 0.0 else dy
		tot += wc
	clip_hip_y = hip
	var gl := {}
	for sb in src_order:
		var pp := src_sk.get_bone_parent(sb)
		var l: Quaternion = loc.get(sb, src_rest_l[sb])
		gl[sb] = (gl[pp] as Quaternion) * l if pp >= 0 else l
	for i in src_of:
		var sb: int = src_of[i]
		clip_delta[i] = src_q * (gl[sb] as Quaternion) * (src_rest_g[sb] as Quaternion).inverse() * src_q.inverse()

func _process(dt: float) -> void:
	if skel == null or not is_inside_tree(): return
	# velocidade/aceleração no referencial do personagem (para o movimento secundário)
	var gp: Vector3 = body.global_position
	if last_pos != Vector3.INF and dt > 0.0:
		var v := (gp - last_pos) / dt
		var vl: Vector3 = body.global_transform.basis.inverse() * v
		acc_local = acc_local.lerp((vl - vel_local) / dt, 0.2)
		vel_local = vl
	last_pos = gp
	_update_clip(dt)
	var glob := {}
	for i in order:
		var p := skel.get_bone_parent(i)
		var parent_g: Transform3D = glob[p] if p >= 0 else skel_rel
		var g: Transform3D
		if joint_of.has(i):
			var jn: String = joint_of[i]
			var jr: Transform3D = jrest[jn]
			var jc := _rel(J[jn], body)
			var delta: Basis = jc.basis.orthonormalized() * jr.basis.orthonormalized().inverse()
			var origin: Vector3
			if p == -1: origin = jc.origin + delta * (rest_body[i].origin - jr.origin)
			else: origin = parent_g * rest_local[i].origin
			g = Transform3D(delta * rest_body[i].basis, origin)
		else:
			g = parent_g * rest_local[i]
			if springs.has(i):
				var sp: Vector2 = springs[i].a
				g.basis = g.basis * Basis.from_euler(Vector3(sp.x, 0, sp.y))
		var w := clip_arm_w if arm_idx.has(i) else clip_w
		if w > 0.001 and clip_delta.has(i):
			var rb: Basis = rest_body[i].basis
			var gq := g.basis.orthonormalized().get_rotation_quaternion()
			var cq: Quaternion = (clip_delta[i] as Quaternion) * rb.orthonormalized().get_rotation_quaternion()
			gq = gq.slerp(cq, w)
			if leg_fix.has(i): gq = Quaternion.IDENTITY.slerp(leg_fix[i], clip_w) * gq
			if p == -1: g.origin.y += clip_hip_y * w   # quadril: só o sobe-e-desce (o deslocamento quem faz é o jogo)
			g = Transform3D(Basis(gq) * Basis.from_scale(rb.get_scale()), g.origin)
		var local: Transform3D = parent_g.affine_inverse() * g
		var rot := local.basis.orthonormalized().get_rotation_quaternion()
		glob[i] = g
		skel.set_bone_pose_position(i, local.origin)
		skel.set_bone_pose_rotation(i, rot)
	_update_springs(dt)

## Quanto da animação do modelo usar agora, e em que ponto do ciclo.
func _update_clip(dt: float) -> void:
	if clips.is_empty(): return
	var st: String = animator.state if animator != null else ""
	var v := Vector2(vel_local.x, vel_local.z).length()
	var anda: bool = (st == "walk" or st == "run") and v > 0.3
	var alvo := 1.0 if anda else 0.0
	var braco := alvo
	if animator != null and (animator.one_shot != "" or animator.shield): braco = 0.0
	clip_w = move_toward(clip_w, alvo, dt * 6.0)
	clip_arm_w = move_toward(clip_arm_w, braco, dt * (10.0 if braco < clip_arm_w else 5.0))
	if clip_w <= 0.0: return
	# devagar (analógico pela metade): andar; na velocidade normal do jogo (5,2 m/s) e correndo: corrida
	var alvo_run := clampf((v - 2.0) / 1.0, 0.0, 1.0) if clips.has("Running") else 0.0
	if not clips.has("Walking"): alvo_run = 1.0
	clip_run = move_toward(clip_run, alvo_run, dt * 4.0)
	var nome := "Running" if clip_run >= 0.5 else "Walking"
	var c: Dictionary = clips[nome]
	var rate := clampf(v / CLIP_SPEED[nome], 0.6, 1.7)   # acima de 1,7x o ciclo fica agitado demais
	clip_phase = fposmod(clip_phase + dt * rate / (c.anim as Animation).length, 1.0)
	_sample_clips()

## Molas de ossos secundários (nenhum na LUMA atual; mantido para modelos que tenham, ex.: cabelo com ossos).
func _update_springs(dt: float) -> void:
	dt = min(dt, 0.05)
	for i in springs:
		var s: Dictionary = springs[i]
		var target := Vector2(clamp(vel_local.z * 0.06, -0.5, 0.5), clamp(-vel_local.x * 0.05, -0.4, 0.4))
		var sa: Vector2 = s.a; var sv: Vector2 = s.v
		var accel: Vector2 = (target - sa) * 40.0 - sv * 6.0 - Vector2(acc_local.z, -acc_local.x) * 0.004
		sv += accel * dt; sa += sv * dt
		s.v = sv; s.a = sa.clamp(Vector2(-0.9, -0.6), Vector2(0.9, 0.6))
