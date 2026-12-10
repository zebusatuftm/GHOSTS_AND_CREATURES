class_name HumanoidAnimator
extends RefCounted
## Animação procedural por poses: cada estado define rotações-alvo que são interpoladas suavemente.
## Estados: idle, walk, run, jump, fall, interact, victory, defeat.
## Animações curtas sobrepostas: attack, power, pulse, hurt, land, collect, shield.

var J: Dictionary
var state := "idle"
var t := 0.0
var phase := 0.0
var one_shot := ""
var os_t := 0.0
var os_dur := 0.0
var shield := false

const JOINTS := ["hips", "spine", "chest", "neck", "head", "shoulderL", "shoulderR", "elbowL", "elbowR", "thighL", "thighR", "kneeL", "kneeR", "footL", "footR"]

## Golpes de espada (mão direita): [preparação, fim do corte] com rotações por articulação e a descida do quadril.
const GOLPE_POSES := {
	"golpe1": [{"shoulderR": Vector3(-2.3, -0.8, 0), "elbowR": Vector3(-1.3, 0, 0), "chest": Vector3(0, -0.5, 0), "spine": Vector3(0, -0.2, 0),
			"shoulderL": Vector3(-0.4, 0, 0.35), "elbowL": Vector3(-1.0, 0, 0), "thighL": Vector3(-0.35, 0, 0), "thighR": Vector3(0.25, 0, 0), "kneeL": Vector3(0.3, 0, 0)},
		{"shoulderR": Vector3(-0.8, 0.9, 0), "elbowR": Vector3(-0.2, 0, 0), "chest": Vector3(0.15, 0.55, 0), "spine": Vector3(0.1, 0.2, 0),
			"shoulderL": Vector3(-0.2, 0, 0.5), "elbowL": Vector3(-0.8, 0, 0), "thighL": Vector3(-0.5, 0, 0), "thighR": Vector3(0.35, 0, 0), "kneeL": Vector3(0.5, 0, 0)}, 0.06],
	"golpe2": [{"shoulderR": Vector3(-1.6, 1.0, 0), "elbowR": Vector3(-1.7, 0, 0), "chest": Vector3(0, 0.55, 0), "spine": Vector3(0, 0.2, 0),
			"shoulderL": Vector3(-0.3, 0, 0.4), "elbowL": Vector3(-1.0, 0, 0), "thighR": Vector3(-0.35, 0, 0), "thighL": Vector3(0.25, 0, 0), "kneeR": Vector3(0.3, 0, 0)},
		{"shoulderR": Vector3(-1.4, -1.1, 0), "elbowR": Vector3(-0.1, 0, 0), "chest": Vector3(0.1, -0.55, 0), "spine": Vector3(0.1, -0.2, 0),
			"shoulderL": Vector3(-0.2, 0, 0.5), "elbowL": Vector3(-0.8, 0, 0), "thighR": Vector3(-0.5, 0, 0), "thighL": Vector3(0.35, 0, 0), "kneeR": Vector3(0.5, 0, 0)}, 0.06],
	"golpe3": [{"shoulderR": Vector3(-3.0, 0, -0.15), "elbowR": Vector3(-0.9, 0, 0), "shoulderL": Vector3(-2.6, 0, 0.25), "elbowL": Vector3(-1.2, 0, 0),
			"chest": Vector3(-0.3, 0, 0), "spine": Vector3(-0.1, 0, 0), "thighL": Vector3(-0.2, 0, 0), "thighR": Vector3(0.1, 0, 0)},
		{"shoulderR": Vector3(-1.15, 0, 0), "elbowR": Vector3(-0.05, 0, 0), "shoulderL": Vector3(-0.9, 0, 0.2), "elbowL": Vector3(-0.6, 0, 0),
			"chest": Vector3(0.45, 0, 0), "spine": Vector3(0.25, 0, 0), "thighL": Vector3(-0.8, 0, 0), "thighR": Vector3(0.45, 0, 0),
			"kneeL": Vector3(0.9, 0, 0), "kneeR": Vector3(0.5, 0, 0)}, 0.16],
}

## Preparação (até 35%), corte rápido (35–60%) e volta (60–100%). Retorna quanto o quadril desce.
func _golpe(T: Dictionary, f: float, poses: Array) -> float:
	var A: Dictionary = poses[0]; var B: Dictionary = poses[1]
	var nomes := {}
	for n in A: nomes[n] = true
	for n in B: nomes[n] = true
	var desce := 0.0
	for n in nomes:
		var r: Vector3 = T[n]
		var a: Vector3 = A.get(n, r); var b: Vector3 = B.get(n, r)
		if f < 0.35: T[n] = r.lerp(a, smoothstep(0.0, 1.0, f / 0.35))
		elif f < 0.6: T[n] = a.lerp(b, smoothstep(0.0, 1.0, (f - 0.35) / 0.25))
		else: T[n] = b.lerp(r, smoothstep(0.0, 1.0, (f - 0.6) / 0.4))
	if f >= 0.35: desce = -(poses[2] as float) * sin(clampf((f - 0.35) / 0.65, 0.0, 1.0) * PI)
	return desce

func _init(joints: Dictionary) -> void:
	J = joints
	# modelo com esqueleto (SkinnedRig): ele lê o estado daqui para tocar as animações de andar/correr do próprio modelo
	var body = J.get("body")
	if body is Node3D and (body as Node3D).has_node("SkinnedRig"):
		(body as Node3D).get_node("SkinnedRig").animator = self

func set_state(s: String) -> void:
	state = s

func play(name: String, dur: float) -> void:
	one_shot = name; os_t = 0.0; os_dur = dur

func update(dt: float, speed := 0.0) -> void:
	t += dt
	var T := {}
	for k in JOINTS: T[k] = Vector3.ZERO
	var hip_y := 0.95
	var k := 12.0
	match state:
		"idle":
			var b := sin(t * 2.0) * 0.02
			T.chest = Vector3(b, 0, 0); T.shoulderL = Vector3(0, 0, 0.12 + b); T.shoulderR = Vector3(0, 0, -0.12 - b)
			T.elbowL = Vector3(-0.2, 0, 0); T.elbowR = Vector3(-0.2, 0, 0); T.head = Vector3(-b, sin(t * 0.6) * 0.15, 0)
			hip_y += sin(t * 2.0) * 0.008
		"walk", "run":
			var run := state == "run"
			phase += dt * (11.0 if run else 7.5) * max(0.6, speed)
			var p := phase
			var a := 0.95 if run else 0.6
			T.thighL = Vector3(sin(p) * a, 0, 0); T.thighR = Vector3(-sin(p) * a, 0, 0)
			T.kneeL = Vector3(max(0.0, -cos(p)) * (1.4 if run else 0.9), 0, 0); T.kneeR = Vector3(max(0.0, cos(p)) * (1.4 if run else 0.9), 0, 0)
			T.shoulderL = Vector3(-sin(p) * a * 0.8, 0, 0.1); T.shoulderR = Vector3(sin(p) * a * 0.8, 0, -0.1)
			T.elbowL = Vector3(-1.3 if run else -0.4, 0, 0); T.elbowR = Vector3(-1.3 if run else -0.4, 0, 0)
			T.spine = Vector3(0.25 if run else 0.06, sin(p) * 0.1, 0)
			hip_y += abs(sin(p)) * (0.06 if run else 0.03) - (0.04 if run else 0.0)
			k = 18.0
		"jump":
			T.thighL = Vector3(-0.9, 0, 0); T.kneeL = Vector3(1.3, 0, 0); T.thighR = Vector3(0.3, 0, 0); T.kneeR = Vector3(0.5, 0, 0)
			T.shoulderL = Vector3(-2.6, 0, 0.3); T.shoulderR = Vector3(0.6, 0, -0.5); T.elbowL = Vector3(-0.3, 0, 0); T.spine = Vector3(-0.1, 0, 0)
		"fall":
			var w := sin(t * 10.0) * 0.15
			T.thighL = Vector3(-0.4, 0, 0); T.kneeL = Vector3(0.6, 0, 0); T.thighR = Vector3(0.1, 0, 0); T.kneeR = Vector3(0.3, 0, 0)
			T.shoulderL = Vector3(-0.4 + w, 0, 1.2); T.shoulderR = Vector3(-0.4 - w, 0, -1.2); T.elbowL = Vector3(-0.5, 0, 0); T.elbowR = Vector3(-0.5, 0, 0)
		"defeat":
			T.hips = Vector3(-1.45, 0, 0); hip_y = 0.18; T.shoulderL = Vector3(-0.3, 0, 1.3); T.shoulderR = Vector3(-0.2, 0, -1.1)
			T.head = Vector3(0.3, 0.4, 0); T.thighL = Vector3(0.15, 0, 0); T.kneeL = Vector3(0.3, 0, 0); k = 4.0
		"rendido":   # ajoelhado, mãos para o alto (inimigo que se rende — treino com os saqueadores)
			var b3 := sin(t * 3.0) * 0.05
			hip_y = 0.5; T.thighL = Vector3(-0.15, 0, 0.08); T.thighR = Vector3(-0.15, 0, -0.08)
			T.kneeL = Vector3(1.6, 0, 0); T.kneeR = Vector3(1.6, 0, 0); T.spine = Vector3(0.12, 0, 0)
			T.shoulderL = Vector3(-2.3 + b3, 0, 0.7); T.shoulderR = Vector3(-2.3 - b3, 0, -0.7)
			T.elbowL = Vector3(-1.3, 0, 0); T.elbowR = Vector3(-1.3, 0, 0); T.head = Vector3(0.35, 0, 0); k = 6.0
		"victory":
			var b2 := sin(t * 5.0) * 0.1
			T.shoulderR = Vector3(-2.9 + b2, 0, -0.2); T.elbowR = Vector3(-0.2, 0, 0); T.shoulderL = Vector3(0, 0, 0.5); T.elbowL = Vector3(-1.6, 0, 0)
			T.chest = Vector3(-0.15, 0, 0); T.head = Vector3(-0.25, 0, 0); hip_y += abs(sin(t * 2.5)) * 0.06
		"interact":
			T.shoulderR = Vector3(-1.3, 0, 0); T.elbowR = Vector3(-0.5, 0, 0); T.shoulderL = Vector3(-1.0, 0, 0.2); T.elbowL = Vector3(-0.9, 0, 0)
			T.spine = Vector3(0.25, 0, 0); T.head = Vector3(0.2, 0, 0); T.kneeL = Vector3(0.3, 0, 0); T.kneeR = Vector3(0.3, 0, 0); hip_y -= 0.04
	if shield:
		T.shoulderL = Vector3(-1.5, 0.6, 0); T.shoulderR = Vector3(-1.5, -0.6, 0); T.elbowL = Vector3(-1.2, 0, 0); T.elbowR = Vector3(-1.2, 0, 0)
	if one_shot != "":
		os_t += dt
		var f: float = min(1.0, os_t / os_dur)
		var w2 := sin(f * PI)
		match one_shot:
			"attack":
				T.shoulderR = Vector3(lerp(T.shoulderR.x, -1.55, w2), 0, lerp(T.shoulderR.z, -0.1, w2)); T.elbowR = Vector3(lerp(T.elbowR.x, 0.0, w2), 0, 0); T.chest = Vector3(T.chest.x, -0.3 * w2, 0)
			"power":
				T.shoulderL = Vector3(-2.7 * w2, 0, 0.4); T.shoulderR = Vector3(-2.7 * w2, 0, -0.4); T.chest = Vector3(-0.25 * w2, 0, 0)
			"pulse":
				T.shoulderL = Vector3(-0.4, 0, 1.4 * w2); T.shoulderR = Vector3(-0.4, 0, -1.4 * w2)
				T.kneeL = Vector3(0.8 * w2, 0, 0); T.kneeR = Vector3(0.8 * w2, 0, 0); T.thighL = Vector3(-0.5 * w2, 0, 0); T.thighR = Vector3(-0.5 * w2, 0, 0); hip_y -= 0.18 * w2
			"hurt":
				T.spine = Vector3(-0.45 * w2, 0, 0.2 * w2); T.head = Vector3(-0.4 * w2, 0, 0)
			"land":
				T.kneeL = Vector3(0.9 * w2, 0, 0); T.kneeR = Vector3(0.9 * w2, 0, 0); T.thighL = Vector3(-0.6 * w2, 0, 0); T.thighR = Vector3(-0.6 * w2, 0, 0); hip_y -= 0.2 * w2; T.spine = Vector3(0.3 * w2, 0, 0)
			"dodge":
				T.spine = Vector3(0.9 * w2, 0, 0); T.thighL = Vector3(-1.4 * w2, 0, 0); T.thighR = Vector3(-1.2 * w2, 0, 0)
				T.kneeL = Vector3(1.8 * w2, 0, 0); T.kneeR = Vector3(1.8 * w2, 0, 0); hip_y -= 0.45 * w2
				T.shoulderL = Vector3(-1.2 * w2, 0, 0.4); T.shoulderR = Vector3(-1.2 * w2, 0, -0.4)
			"collect":
				T.shoulderL = Vector3(-1.8 * w2, 0, 0.3); T.shoulderR = Vector3(-1.8 * w2, 0, -0.3)
			"golpe1", "golpe2", "golpe3":
				hip_y += _golpe(T, f, GOLPE_POSES[one_shot])
				k = 22.0
			"rolar":
				# cambalhota para a frente: corpo encolhido (o giro do quadril é aplicado depois da suavização)
				T.spine = Vector3(1.0 * w2, 0, 0); T.neck = Vector3(0.5 * w2, 0, 0); T.head = Vector3(0.3 * w2, 0, 0)
				T.thighL = Vector3(-2.0 * w2, 0, 0.1); T.thighR = Vector3(-2.0 * w2, 0, -0.1)
				T.kneeL = Vector3(2.3 * w2, 0, 0); T.kneeR = Vector3(2.3 * w2, 0, 0)
				T.shoulderL = Vector3(-1.4 * w2, 0, 0.3); T.shoulderR = Vector3(-1.4 * w2, 0, -0.3)
				T.elbowL = Vector3(-1.4 * w2, 0, 0); T.elbowR = Vector3(-1.4 * w2, 0, 0)
				hip_y -= 0.7 * w2; k = 30.0
			"recuar":
				T.spine = Vector3(-0.25 * w2, 0, 0); T.thighL = Vector3(0.5 * w2, 0, 0); T.thighR = Vector3(-0.4 * w2, 0, 0)
				T.kneeL = Vector3(0.7 * w2, 0, 0); T.kneeR = Vector3(0.4 * w2, 0, 0); hip_y -= 0.1 * w2
				T.shoulderL = Vector3(-0.6 * w2, 0, 0.5); T.shoulderR = Vector3(-0.6 * w2, 0, -0.5)
		if f >= 1.0:
			if one_shot == "rolar" and J.has("hips"): J.hips.rotation.x = 0.0
			one_shot = ""
	if state != "defeat":
		T.footL = Vector3(-(T.thighL.x + T.kneeL.x) * 0.3, 0, 0); T.footR = Vector3(-(T.thighR.x + T.kneeR.x) * 0.3, 0, 0)
	var a2 := 1.0 - exp(-k * dt)
	for name in T:
		if J.has(name):
			var j: Node3D = J[name]
			j.rotation = j.rotation.lerp(T[name], a2)
	if J.has("hips"):
		J.hips.position.y = lerp(J.hips.position.y, hip_y, a2)
		if one_shot == "rolar":
			var fr: float = clampf(os_t / os_dur, 0.0, 1.0)
			J.hips.rotation.x = TAU * smoothstep(0.08, 0.85, fr)
	if J.has("hair"):
		var hx := -0.9 if state == "run" else (-1.2 if state in ["fall", "jump"] else -0.1)
		J.hair.rotation.x = lerp(J.hair.rotation.x, hx + sin(t * 3.0) * 0.05, a2 * 0.6)
	if J.has("turbineL"):
		J.turbineL.rotation.z += dt * 12.0; J.turbineR.rotation.z -= dt * 12.0
