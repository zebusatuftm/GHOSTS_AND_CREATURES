class_name Materiais
## Materiais compartilhados dos cenários (texturas CC0 do Poly Haven em assets/texturas/<id>/<id>_{diff,nor,arm}.jpg).
## As peças geradas no Blender (tools/cenario/vilarejo_pecas.py) trazem só o NOME do material; aplicar() troca pelo
## material daqui. Um material por nome = o Godot junta melhor as chamadas de desenho.

const TEXTURA := {
	"Reboco": "damaged_plaster", "Madeira": "rough_wood", "Telhado": "roof_slates_02", "Tijolo": "red_brick_03",
	"Pedra": "old_stone_wall", "PedraPoco": "stone_wall_04", "Tabua": "weathered_brown_planks", "Tecido": "rough_linen",
	"Casca": "bark_brown_02", "Pedras": "cobblestone_floor_08", "Lama": "brown_mud", "Grama": "leafy_grass",
	"CascaMorta": "bark_willow", "Rocha": "mossy_rock", "Trapo": "rough_linen",
	"Estofado": "rough_linen", "Tapete": "rough_linen", "TabuaEscura": "dark_wooden_planks", "Piso": "wood_floor_worn",
	"Arenito": "large_sandstone_blocks_01", "Hieroglifo": "large_sandstone_blocks_01", "Areia": "dense_sand",
	"Lona": "rough_linen", "Estandarte": "rough_linen",
}
## Cor que multiplica a textura (ajuste fino da paleta pela referência).
const TOM := {
	"Reboco": Color(1.05, 0.93, 0.78), "Madeira": Color(0.7, 0.55, 0.4), "Telhado": Color(0.6, 0.53, 0.46),
	"Tabua": Color(0.85, 0.78, 0.7), "Tecido": Color(0.74, 0.66, 0.52), "Pedra": Color(0.95, 0.86, 0.74),
	"PedraPoco": Color(0.95, 0.92, 0.88), "Casca": Color(0.8, 0.75, 0.7),
	"CascaMorta": Color(0.55, 0.5, 0.48), "Rocha": Color(0.7, 0.72, 0.68),
	"TabuaEscura": Color(1.05, 1.0, 0.95), "Piso": Color(0.46, 0.42, 0.38),
	"Arenito": Color(0.82, 0.68, 0.52), "Hieroglifo": Color(0.82, 0.68, 0.52), "Areia": Color(0.95, 0.78, 0.58),
}
static var _cache := {}

static func pegar(nome: String) -> Material:
	if _cache.has(nome): return _cache[nome]
	var m: BaseMaterial3D
	match nome:
		"Vidro":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.06, 0.07, 0.08); m.roughness = 0.15; m.metallic = 0.6
		"Escuro":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.02, 0.018, 0.016); m.roughness = 1.0
		"Ferro":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.12, 0.11, 0.1); m.metallic = 0.8; m.roughness = 0.55
		"Agua":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.03, 0.05, 0.05); m.roughness = 0.05; m.metallic = 0.3
		"Ouro":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.55, 0.2); m.metallic = 0.9; m.roughness = 0.35
		"Osso":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.67, 0.56); m.roughness = 0.8
		"Entalhe":   # símbolo entalhado: madeira escura com um vermelho fraco que brilha de leve no escuro
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.1, 0.02, 0.02); m.roughness = 1.0
			m.emission_enabled = true; m.emission = Color(0.5, 0.06, 0.04); m.emission_energy_multiplier = 0.18
		"Teia":   # teia de aranha: fios claros e finos (textura de ruído com transparência), dos dois lados
			m = StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(0.62, 0.62, 0.6, 0.9); m.roughness = 1.0
			m.albedo_texture = load("res://assets/texturas/teia/teia.png")   # fios e arcos desenhados (tools: ver STATUS)
		"Quadro":   # tela velha e escura (retrato apagado)
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.09, 0.075, 0.06); m.roughness = 0.6
			var rq := FastNoiseLite.new(); rq.frequency = 0.02
			var nq := NoiseTexture2D.new(); nq.width = 128; nq.height = 128; nq.noise = rq; m.albedo_texture = nq
		"Esmalte":   # louça/esmalte encardido
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.3, 0.29, 0.25); m.roughness = 0.55
		"Folhas":
			m = StandardMaterial3D.new(); m.albedo_texture = load("res://assets/texturas/folhas/folhas.png")
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.85
			m.backlight_enabled = true; m.backlight = Color(0.25, 0.3, 0.12)
		_:
			var id: String = TEXTURA.get(nome, "")
			var orm := ORMMaterial3D.new(); m = orm
			if id != "":
				var base := "res://assets/texturas/%s/%s_" % [id, id]
				orm.albedo_texture = load(base + "diff.jpg")
				orm.normal_enabled = true; orm.normal_texture = load(base + "nor.jpg")
				orm.orm_texture = load(base + "arm.jpg")
			else:
				orm.albedo_color = Color(0.5, 0.5, 0.5)
			orm.albedo_color = TOM.get(nome, Color.WHITE)
			if nome == "Trapo":   # trapos sujos e escuros, dos dois lados
				orm.cull_mode = BaseMaterial3D.CULL_DISABLED; orm.albedo_texture = null
				orm.albedo_color = Color(0.32, 0.29, 0.25)
			if nome in ["Estofado", "Tapete"]:   # o linho do Poly Haven é azul: só o relevo, cor própria
				orm.albedo_texture = null
				orm.albedo_color = Color(0.2, 0.11, 0.09) if nome == "Estofado" else Color(0.17, 0.05, 0.045)
			if nome == "Hieroglifo":   # arenito com inscrições gravadas (textura desenhada pelo projeto, multiplica)
				orm.detail_enabled = true; orm.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				orm.detail_albedo = load("res://assets/texturas/hieroglifos/hieroglifos.png")
			if nome in ["Lona", "Estandarte"]:   # lona encardida das tendas / pano vermelho-escuro do Feiticeiro
				orm.cull_mode = BaseMaterial3D.CULL_DISABLED; orm.albedo_texture = null
				orm.albedo_color = Color(0.42, 0.34, 0.24) if nome == "Lona" else Color(0.3, 0.035, 0.03)
			if nome == "Tecido":   # linho envelhecido: só o relevo do tecido, cor própria (a textura original é azul)
				orm.cull_mode = BaseMaterial3D.CULL_DISABLED; orm.albedo_texture = null
				orm.albedo_color = Color(0.74, 0.66, 0.52)
	m.resource_name = nome
	_cache[nome] = m
	return m

## Troca os materiais (pelo nome) de todas as malhas abaixo de "no".
static func aplicar(no: Node) -> void:
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var malha: Mesh = (mi as MeshInstance3D).mesh
		for s in malha.get_surface_count():
			var mat := malha.surface_get_material(s)
			if mat == null: continue
			var nome := mat.resource_name
			if nome.contains("."): nome = nome.get_slice(".", 0)   # "Reboco.001" -> "Reboco"
			if nome in ["Reboco", "Madeira", "Telhado", "Tijolo", "Pedra", "PedraPoco", "Tabua", "Vidro", "Tecido",
					"Ferro", "Agua", "Folhas", "Casca", "Escuro", "CascaMorta", "Rocha", "Trapo", "Osso", "Entalhe",
					"Estofado", "Tapete", "TabuaEscura", "Teia", "Quadro", "Esmalte", "Arenito", "Hieroglifo", "Areia",
					"Ouro", "Lona", "Estandarte"]:
				malha.surface_set_material(s, pegar(nome))   # na própria malha: vale para todas as instâncias

## Versão com mapeamento pelo mundo (triplanar) para paredes, piso e forro montados no Godot (caixas sem UV boa).
static func triplanar(nome: String, metros := 2.0) -> Material:
	var chave := "%s_tri_%.1f" % [nome, metros]
	if _cache.has(chave): return _cache[chave]
	var m := (pegar(nome) as BaseMaterial3D).duplicate() as BaseMaterial3D
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE / metros
	m.uv1_triplanar_sharpness = 4.0
	_cache[chave] = m
	return m

static func limpar_cache() -> void:
	_cache.clear()
