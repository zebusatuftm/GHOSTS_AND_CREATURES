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

static func _mat(cor: Color, metal := 0.0, rugoso := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = cor; m.metallic = metal; m.roughness = rugoso
	return m

## Arco longo (Bloco 6, Elfa e Caçador) na mão esquerda: duas hastes curvas de madeira e a corda.
static func arco(sk: Skeleton3D, osso := "handL") -> Node3D:
	var preso := BoneAttachment3D.new(); preso.bone_name = osso; sk.add_child(preso)
	var a := Node3D.new(); a.name = "Arco"; preso.add_child(a)
	var madeira := _mat(Color(0.32, 0.2, 0.11)); var corda := _mat(Color(0.85, 0.82, 0.72))
	for s in [-1.0, 1.0]:   # cada metade do arco: dois segmentos inclinados (curva)
		for k in 2:
			var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.03, 0.36, 0.04); m.mesh = b
			m.material_override = madeira
			m.position = Vector3(0, s * (0.17 + 0.33 * k), 0.04 + 0.05 * k)
			m.rotation.x = s * deg_to_rad(10 + 18 * k); a.add_child(m)
	var c := MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(0.008, 1.3, 0.008); c.mesh = cb
	c.material_override = corda; c.position = Vector3(0, 0, 0.17); a.add_child(c)
	var cabo := MeshInstance3D.new(); var kb := BoxMesh.new(); kb.size = Vector3(0.045, 0.14, 0.05); cabo.mesh = kb
	cabo.material_override = _mat(Color(0.15, 0.09, 0.05)); a.add_child(cabo)
	a.position = Vector3(0, 0.06, 0.0); a.rotation = Vector3(0, 0, deg_to_rad(-10))
	return a

## Cajado do mago (Bloco 6) na mão direita: haste escura com uma pedra de fogo brilhando na ponta.
static func cajado(sk: Skeleton3D, osso := "handR") -> Node3D:
	var preso := BoneAttachment3D.new(); preso.bone_name = osso; sk.add_child(preso)
	var c := Node3D.new(); c.name = "Cajado"; preso.add_child(c)
	var haste := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.04, 1.6, 0.04); haste.mesh = b
	haste.material_override = _mat(Color(0.2, 0.1, 0.07)); haste.position.y = 0.3; c.add_child(haste)
	var pedra := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.07; sp.height = 0.14; pedra.mesh = sp
	var mp := _mat(Color(1.0, 0.45, 0.1)); mp.emission_enabled = true; mp.emission = Color(1.0, 0.4, 0.08); mp.emission_energy_multiplier = 3.0
	pedra.material_override = mp; pedra.position.y = 1.14; c.add_child(pedra)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.5, 0.2); l.light_energy = 0.6; l.omni_range = 2.5
	l.shadow_enabled = false; l.position.y = 1.14; c.add_child(l)
	c.position = Vector3(0, 0.05, -0.01); c.rotation = Vector3(deg_to_rad(-80), 0, 0)
	return c
