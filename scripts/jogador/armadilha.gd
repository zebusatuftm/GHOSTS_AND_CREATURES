class_name ArmadilhaCacador
extends Node3D
## Poder do Caçador: armadilha de ferro no chão. A primeira criatura que pisar nela (até 1,3 m) leva 30 de dano e
## fica presa 4 s (chefes pela metade). Some depois de 20 s se ninguém pisar.

const DURA := 20.0
const DANO := 30.0
const PRENDE := 4.0

var heroi: Heroi
var _t := 0.0
var _fechou := false
var _dentes: Array = []

func _ready() -> void:
	add_to_group("armadilhas")
	var ferro := StandardMaterial3D.new(); ferro.albedo_color = Color(0.32, 0.3, 0.28); ferro.metallic = 0.8; ferro.roughness = 0.5
	var aro := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.36; t.outer_radius = 0.42; t.rings = 16; t.ring_segments = 4
	aro.mesh = t; aro.material_override = ferro; aro.position.y = 0.03; add_child(aro)
	for k in 10:   # dentes em volta
		var a := TAU * k / 10.0
		var d := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.05, 0.14, 0.02); d.mesh = b
		d.material_override = ferro; d.position = Vector3(cos(a) * 0.38, 0.09, sin(a) * 0.38); d.rotation.y = -a + PI / 2
		add_child(d); _dentes.append(d)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.75, 0.4); l.light_energy = 0.4; l.omni_range = 1.5
	l.shadow_enabled = false; l.position.y = 0.4; add_child(l)

func _physics_process(dt: float) -> void:
	_t += dt
	if _t > DURA or (_fechou and _t > 4.5): queue_free(); return
	if _fechou: return
	for a in get_tree().get_nodes_in_group("alvos"):
		if not is_instance_valid(a) or not a.has_method("receber_dano"): continue
		var d: Vector3 = (a as Node3D).global_position - global_position; d.y = 0
		if d.length() < 1.3:
			_fechou = true; _t = 0.0
			a.receber_dano(DANO, global_position)
			if a.has_method("atordoar"): a.atordoar(PRENDE)
			if heroi: heroi.acertos += 1
			for dn in _dentes: (dn as Node3D).rotation.x = 0.9   # dentes fecham
			Events.toast.emit("A armadilha prendeu a criatura!", "aviso")
			return
