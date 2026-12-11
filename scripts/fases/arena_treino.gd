class_name ArenaTreino
extends Node3D
## Arena de treino provisória (Prompt 1.2): pátio de pedra à noite, com muros, pilares, caixotes, rampa,
## tochas e bonecos de treino, para testar o controle do herói. Os cenários de verdade começam no Bloco 2.

var piso := "pedra"   # som dos passos (Prompt 7.3)
var heroi: Heroi
var hud: Control
var bonecos: Array = []
var muro_teste: StaticBody3D       # muro usado no teste da câmera
var _pedra: StandardMaterial3D

func _init(nome_heroi := "guerreiro_6") -> void:
	name = "ArenaTreino"
	heroi = Heroi.new(); heroi.nome_heroi = nome_heroi; heroi.name = "Heroi"

func _ready() -> void:
	_ambiente()
	_pedra = StandardMaterial3D.new()
	var ruido := FastNoiseLite.new(); ruido.frequency = 0.08; ruido.fractal_octaves = 4
	var tex := NoiseTexture2D.new(); tex.noise = ruido; tex.width = 256; tex.height = 256; tex.seamless = true
	var cores := Gradient.new(); cores.set_color(0, Color(0.16, 0.15, 0.14)); cores.set_color(1, Color(0.36, 0.34, 0.31))
	tex.color_ramp = cores
	_pedra.albedo_texture = tex; _pedra.uv1_triplanar = true; _pedra.uv1_scale = Vector3(0.25, 0.25, 0.25); _pedra.roughness = 0.95
	_bloco(Vector3(0, -0.5, 0), Vector3(50, 1, 50))                      # chão
	for s in [-1, 1]:                                                      # muros em volta
		_bloco(Vector3(0, 2, s * 25), Vector3(50, 4, 1)); _bloco(Vector3(s * 25, 2, 0), Vector3(1, 4, 50))
	for x in [-8, 8]:                                                      # pilares
		for z in [-8, 8]: _bloco(Vector3(x, 2.5, z), Vector3(1.2, 5, 1.2))
	muro_teste = _bloco(Vector3(0, 2, 14), Vector3(10, 4, 1))             # muro para a câmera bater
	_bloco(Vector3(-14, 0.45, -4), Vector3(1.6, 0.9, 1.6)); _bloco(Vector3(-12, 0.45, -4), Vector3(1.6, 0.9, 1.6))   # caixotes (pular)
	_bloco(Vector3(-13, 1.35, -4), Vector3(1.4, 0.9, 1.4))
	var rampa := _bloco(Vector3(14, 0.9, -10), Vector3(4, 0.4, 9)); rampa.rotation.x = deg_to_rad(-12)   # rampa
	_bloco(Vector3(14, 1.6, -17), Vector3(4, 0.4, 5))                     # plataforma no alto da rampa
	for i in 3:                                                            # bonecos de treino
		var b := BonecoTreino.new(); b.position = Vector3(-3 + i * 3, 0, -6); add_child(b); bonecos.append(b)
	for pos in [Vector3(-8, 3.2, -7.3), Vector3(8, 3.2, -7.3), Vector3(-8, 3.2, 8.7), Vector3(8, 3.2, 8.7)]: _tocha(pos)
	add_child(heroi)
	heroi.spawn(Vector3(0, 0.1, 4), 0.0)
	heroi.morreu.connect(_heroi_morreu)
	var camada := CanvasLayer.new(); camada.name = "Interface"; add_child(camada)
	hud = load("res://scripts/interface/hud.gd").new(); hud.heroi = heroi; camada.add_child(hud)

func _ambiente() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.025, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.32, 0.36, 0.5)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = Settings.quality != "baixo"; e.fog_light_color = Color(0.05, 0.06, 0.09); e.fog_density = 0.03
	add_child(env)
	var lua := DirectionalLight3D.new(); lua.name = "Lua"; lua.rotation_degrees = Vector3(-50, 140, 0)
	lua.light_color = Color(0.55, 0.62, 0.85); lua.light_energy = 0.28; lua.shadow_enabled = true
	lua.directional_shadow_max_distance = Settings.sombra_dist(40.0)
	add_child(lua)

func _bloco(pos: Vector3, tam: Vector3) -> StaticBody3D:
	var c := StaticBody3D.new(); c.collision_layer = Camadas.MUNDO; c.collision_mask = 0; c.position = pos
	var f := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = tam; f.shape = bs; c.add_child(f)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = tam; m.mesh = bm; m.material_override = _pedra; c.add_child(m)
	add_child(c)
	return c

func _tocha(pos: Vector3) -> void:
	var luz := OmniLight3D.new(); luz.position = pos; luz.light_color = Color(1, 0.55, 0.25); luz.light_energy = 1.6
	luz.omni_range = 7.0; luz.shadow_enabled = false; add_child(luz)
	var fogo := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.12; sm.height = 0.3; fogo.mesh = sm
	var mf := StandardMaterial3D.new(); mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mf.albedo_color = Color(1, 0.6, 0.2)
	fogo.material_override = mf; fogo.position = pos; add_child(fogo)
	var t := create_tween().set_loops()   # chama tremendo
	t.tween_property(luz, "light_energy", 1.2, 0.13); t.tween_property(luz, "light_energy", 1.7, 0.17)

func _heroi_morreu() -> void:
	Events.toast.emit("Você caiu... voltando em 3 segundos.", "aviso")
	get_tree().create_timer(3.0, false).timeout.connect(func():
		if is_instance_valid(heroi): heroi.spawn(Vector3(0, 0.1, 4), 0.0))
