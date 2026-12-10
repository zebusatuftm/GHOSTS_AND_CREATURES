class_name Personagem
## Monta um personagem com esqueleto (assets/personagens/<nome>.glb, feito por tools/modelos/esqueleto.py):
## cria as articulações invisíveis (hips, spine, ..., footR) nas posições dos ossos, que o HumanoidAnimator anima
## (poses: parado, pular, atacar, esquivar...), e o SkinnedRig copia para o esqueleto, misturando com andar/correr
## do Mixamo (assets/animacoes/andar_correr.glb). Retorna {root, J, rig, anim}.
const ANIM_GLB := "res://assets/animacoes/andar_correr.glb"
const PAI := {"spine": "hips", "chest": "spine", "neck": "chest", "head": "neck",
	"shoulderL": "chest", "elbowL": "shoulderL", "handL": "elbowL", "thighL": "hips", "kneeL": "thighL", "footL": "kneeL",
	"shoulderR": "chest", "elbowR": "shoulderR", "handR": "elbowR", "thighR": "hips", "kneeR": "thighR", "footR": "kneeR"}

static func criar(nome: String) -> Dictionary:
	var glb: PackedScene = load("res://assets/personagens/%s.glb" % nome)
	var root := Node3D.new(); root.name = nome
	var body := Node3D.new(); body.name = "body"; root.add_child(body)
	var J := {"body": body}
	# posições de descanso dos ossos (lidas de uma instância temporária do modelo)
	var tmp: Node3D = glb.instantiate()
	var sk: Skeleton3D = tmp.find_children("*", "Skeleton3D", true, false)[0]
	var rel := SkinnedRig._rel(sk, tmp)
	var pos := {}
	for i in sk.get_bone_count(): pos[sk.get_bone_name(i)] = (rel * sk.get_bone_global_rest(i)).origin
	tmp.free()
	var hips := Node3D.new(); hips.name = "hips"; body.add_child(hips); hips.position = Vector3(0, 0.95, 0); J.hips = hips
	var falta := ["spine", "chest", "neck", "head", "shoulderL", "shoulderR", "elbowL", "elbowR", "handL", "handR",
		"thighL", "thighR", "kneeL", "kneeR", "footL", "footR"]
	while not falta.is_empty():
		for n in falta.duplicate():
			if not J.has(PAI[n]): continue
			var j := Node3D.new(); j.name = n; (J[PAI[n]] as Node3D).add_child(j)
			var base: Vector3 = pos.get(PAI[n], Vector3.ZERO) if PAI[n] != "hips" else pos.get("hips", Vector3(0, 0.95, 0))
			j.position = pos.get(n, base) - base
			J[n] = j; falta.erase(n)
	var rig := SkinnedRig.new()
	rig.setup(J, glb, [], false, load(ANIM_GLB))
	var anim := HumanoidAnimator.new(J)
	return {"root": root, "J": J, "rig": rig, "anim": anim}
