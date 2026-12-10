class_name Equipamento
## Armas e objetos presos aos ossos do personagem.

## Espada provisória (os modelos vieram de mãos vazias): lâmina, guarda e cabo presos ao osso da mão direita.
static func espada(sk: Skeleton3D, osso := "handR") -> Node3D:
	var preso := BoneAttachment3D.new(); preso.bone_name = osso; sk.add_child(preso)
	var e := Node3D.new(); e.name = "Espada"; preso.add_child(e)
	var aco := StandardMaterial3D.new(); aco.albedo_color = Color(0.72, 0.74, 0.78); aco.metallic = 0.9; aco.roughness = 0.28
	var couro := StandardMaterial3D.new(); couro.albedo_color = Color(0.22, 0.13, 0.08); couro.roughness = 0.8
	var ouro := StandardMaterial3D.new(); ouro.albedo_color = Color(0.7, 0.55, 0.25); ouro.metallic = 0.8; ouro.roughness = 0.35
	# peças ao longo do eixo +Y da espada (cabo na mão, lâmina para cima)
	for peca in [[Vector3(0.035, 0.2, 0.035), Vector3(0, 0.0, 0), couro], [Vector3(0.24, 0.035, 0.05), Vector3(0, 0.11, 0), ouro],
			[Vector3(0.05, 0.05, 0.05), Vector3(0, -0.11, 0), ouro], [Vector3(0.055, 0.85, 0.012), Vector3(0, 0.55, 0), aco]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = peca[0]; m.mesh = b
		m.position = peca[1]; m.material_override = peca[2]; e.add_child(m)
	# empunhadura: o osso da mão aponta para os dedos (Y) e o seu -Z é a frente do punho; a lâmina sai do punho
	# para a frente, 45° em relação aos dedos (com o braço solto, aponta para a frente e para baixo)
	e.position = Vector3(0.0, 0.08, -0.01)
	e.rotation = Vector3(deg_to_rad(-45), 0, 0)
	return e
