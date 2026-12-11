class_name Lod
## Troca automática por distância (Prompt 8.2): perto da câmera o modelo original; longe, a versão leve feita por
## tools/modelos/lod.py (mesma forma, mesmo esqueleto, ~3 mil triângulos). O Godot faz a troca sozinho pelos
## "visibility ranges"; a versão leve usa os mesmos materiais do original e o mesmo Skeleton3D (anima igual).
## O LOD automático do Godot quase não reduz esses modelos (costuras de UV do Meshy), por isso a versão própria.

## Modelos com esqueleto (assets/personagens) têm a versão leve em lod/personagens; os parados (assets/modelos/npcs) em lod.
const PASTA := "res://assets/modelos/lod/%s.glb"
const PASTA_RIG := "res://assets/modelos/lod/personagens/%s.glb"

static func aplicar(raiz: Node, id: String, distancia := 14.0) -> int:
	# só as malhas do próprio modelo (não espada, escudo, tocha...)
	var altos := raiz.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.owner != null and m.owner.scene_file_path.get_file() == id + ".glb")
	if altos.is_empty(): return 0
	var arq := (PASTA_RIG if "/personagens/" in (altos[0] as Node).owner.scene_file_path else PASTA) % id
	if not ResourceLoader.exists(arq): return 0
	var leve: Node = load(arq).instantiate()
	var baixos := leve.find_children("*", "MeshInstance3D", true, false)
	var n := 0
	for i in mini(altos.size(), baixos.size()):
		var a: MeshInstance3D = altos[i]; var b: MeshInstance3D = baixos[i]
		var mi := MeshInstance3D.new(); mi.name = a.name + "_lod"; mi.set_meta("lod", true)
		mi.mesh = b.mesh
		if b.skin:
			# liga cada junta pelo NOME do osso (a ordem dos ossos no arquivo leve pode ser outra)
			var sk_b: Skeleton3D = b.get_node(b.skeleton) if b.has_node(b.skeleton) else null
			var skin := Skin.new()
			for j in b.skin.get_bind_count():
				var nm := b.skin.get_bind_name(j)
				if nm == "" and sk_b: nm = sk_b.get_bone_name(b.skin.get_bind_bone(j))
				skin.add_named_bind(nm, b.skin.get_bind_pose(j))
			mi.skin = skin
		mi.transform = a.transform; mi.layers = a.layers; mi.cast_shadow = a.cast_shadow
		a.get_parent().add_child(mi)
		mi.skeleton = mi.get_path_to(a.get_node(a.skeleton)) if a.skeleton != NodePath() and a.has_node(a.skeleton) else NodePath()
		# mesmos materiais do original (pelo nome; se não achar, pela ordem)
		var nomes := {}
		for s in a.mesh.get_surface_count():
			var mt := a.get_active_material(s)
			var orig := a.mesh.surface_get_material(s)
			if orig: nomes[orig.resource_name] = mt
		for s in mi.mesh.get_surface_count():
			var mb := mi.mesh.surface_get_material(s)
			var mt: Material = nomes.get(mb.resource_name if mb else "", a.get_active_material(mini(s, a.mesh.get_surface_count() - 1)))
			mi.set_surface_override_material(s, mt)
		a.visibility_range_end = distancia; a.visibility_range_end_margin = 1.0
		mi.visibility_range_begin = distancia; mi.visibility_range_begin_margin = 1.0
		n += 1
	leve.free()
	return n
