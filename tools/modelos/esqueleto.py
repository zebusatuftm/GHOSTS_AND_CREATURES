"""Põe esqueleto de 17 ossos (nomes do jogo: hips, spine, chest, neck, head, shoulder/elbow/hand/thigh/knee/foot L/R)
num modelo já reduzido, com pesos calculados aqui (método da LUMA do ENERGIA ZERO, generalizado):
- braço achado pela malha a partir do antebraço (só o que é braço vai com o braço);
- ombreira/roupa do ombro solta do braço aos poucos; cada perna só puxa o próprio lado; saia/tabardo entre as pernas
  segue mais o quadril; cabeça só acima do pescoço;
- sem mapa de relevo (normal map), que estragou o rosto da LUMA;
- no fim abaixa os braços (pose "A" -> braços quase retos, como a pose de descanso das animações do Mixamo).
Juntas medidas por modelo em tools/modelos/juntas/<nome>.json (só o lado L, com o R espelhado; ou os dois lados,
para modelos que não são simétricos, ex.: perna mais aberta, capa que desloca o centro).
Uso: blender-python esqueleto.py -- <entrada.glb> <juntas.json> <saida.glb>"""
import sys, json, math, bpy, bmesh, numpy as np
from mathutils import Vector as V3, Matrix
a = sys.argv[sys.argv.index('--') + 1:]
src, jpath, dst = a
cfg = json.load(open(jpath))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
body = max((o for o in bpy.data.objects if o.type == 'MESH'), key=lambda o: len(o.data.vertices))
for o in list(bpy.data.objects):
	if o != body: bpy.data.objects.remove(o, do_unlink=True)
bpy.context.view_layer.objects.active = body; body.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = body.data
# pés no chão e centro em x/y = 0 (as juntas foram medidas assim)
P = np.array([v.co[:] for v in me.vertices])
off = V3((-(P[:, 0].min() + P[:, 0].max()) / 2, -(P[:, 1].min() + P[:, 1].max()) / 2, -P[:, 2].min()))
me.transform(Matrix.Translation(off)); me.update()
body.name = 'Corpo'
J = {k: (np.array(v[0], float), np.array(v[1], float)) for k, v in cfg.items() if not k.startswith('_')}
for k in list(J):
	if k.endswith('L'):
		if k[:-1] + 'R' not in J:
			h, t = J[k]; J[k[:-1] + 'R'] = (h * [-1, 1, 1], t * [-1, 1, 1])
PAI = {'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck'}
for L in 'LR':
	PAI.update({'shoulder' + L: 'chest', 'elbow' + L: 'shoulder' + L, 'hand' + L: 'elbow' + L,
		'thigh' + L: 'hips', 'knee' + L: 'thigh' + L, 'foot' + L: 'knee' + L})
arm_d = bpy.data.armatures.new('Rig'); rig = bpy.data.objects.new('Rig', arm_d)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
for n, (h, t) in J.items():
	b = arm_d.edit_bones.new(n); b.head = V3(h); b.tail = V3(t)
for n, p in PAI.items(): arm_d.edit_bones[n].parent = arm_d.edit_bones[p]
for n in PAI:   # ossos encadeados ficam conectados quando a ponta do pai coincide
	b = arm_d.edit_bones[n]
	if (b.head - b.parent.tail).length < 1e-4: b.use_connect = True
bpy.ops.object.mode_set(mode='OBJECT')
names = list(J.keys())
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005); bm.to_mesh(me); bm.free()
V = np.array([v.co[:] for v in me.vertices]); x, y, z = V[:, 0], V[:, 1], V[:, 2]
segs = [(n, J[n][0], J[n][1]) for n in names]
D = np.zeros((len(V), len(segs)))
for k, (n, h, t) in enumerate(segs):
	d = t - h; tt = np.clip(((V - h) @ d) / (d @ d), 0, 1)
	D[:, k] = np.linalg.norm(V - (h + tt[:, None] * d), axis=1)
zq, zp, zc, zn = J['hips'][0][2], J['chest'][0][2], J['neck'][0][2], J['head'][0][2]
zj = J['kneeL'][0][2]
cx = J['hips'][0][0]   # centro do corpo (0, a não ser em modelos deslocados)
# ---- braço achado pela malha, a partir do antebraço
bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
braco = np.zeros(len(V), bool); lado = np.zeros(len(V), int)
for L, sg in (('L', 1), ('R', -1)):
	ks = [names.index(q + L) for q in ('shoulder', 'elbow', 'hand')]
	dl = D[:, ks].min(1); xo = J['shoulder' + L][0][0] * sg
	# _braco_cruza: braço que passa na frente do corpo (mão do outro lado do meio) — sem o limite de x
	sem = list(np.where((D[:, ks[1]] < cfg.get('_braco_raio', 0.085) * 0.6) & ((L in cfg.get('_braco_cruza', '')) | (x * sg > xo + cfg.get('_braco_semente_dx', 0.08))))[0])
	vis = set(sem); fila = list(sem)
	while fila:
		v = bm.verts[fila.pop()]
		for e in v.link_edges:
			b = e.other_vert(v).index
			if b not in vis and dl[b] < cfg.get('_braco_raio', 0.085) and (L in cfg.get('_braco_cruza', '') or x[b] * sg > xo * 0.75): vis.add(b); fila.append(b)
	braco[list(vis)] = True; lado[list(vis)] = sg
	# tudo o que fica além da largura do tronco, abaixo das ombreiras, também é braço (pontas dos dedos, cotoveleira)
	xm = cfg.get('_braco_x_min')
	if xm:
		fora = (x * sg > xm) & (z < J['shoulder' + L][0][2] - 0.12) & (z > J['hand' + L][1][2] - 0.08)
		braco[fora] = True; lado[fora] = sg
	# lado de dentro do braço colado ao tronco: superfície virada para o corpo (o tronco olha para fora) também é braço
	# caixas marcadas à mão como braço (manga interna colada ao tronco): [[lado, min, max]]
	for lc, c0, c1 in cfg.get('_braco_caixas', []):
		if lc != L: continue
		dentro = np.all((V >= c0) & (V <= c1), axis=1)
		braco[dentro] = True; lado[dentro] = sg
	bn = cfg.get('_braco_normal')   # [x_min, z_min, z_max, dist. máx. ao osso do braço]
	if bn:
		N = np.array([v.normal[:] for v in me.vertices])
		dentro = (x * sg > bn[0]) & (z > bn[1]) & (z < bn[2]) & (N[:, 0] * -sg > 0.3) & (D[:, ks[:2]].min(1) < bn[3])
		braco[dentro] = True; lado[dentro] = sg
	# pose T: manga larga que pende abaixo do braço (longe do tronco, acima da cintura) também é braço
	xt = cfg.get('_braco_x_todo')
	if xt:
		fora = (x * sg > xt) & (z > J['spine'][1][2] - 0.05)
		braco[fora] = True; lado[fora] = sg
# vizinhança: vértice cercado de braço (maioria dos vizinhos) também é braço — tira as "farpas" na beira da ombreira
for _ in range(3):
	novos = []
	for v in bm.verts:
		i = v.index
		if braco[i] or not v.link_edges: continue
		nb = [e.other_vert(v).index for e in v.link_edges]
		sgs = lado[nb][braco[nb]]
		if len(sgs) * 2 > len(nb) and x[i] * sgs[0] > J['shoulderL'][0][0] * 0.9: novos.append((i, sgs[0]))
	for i, s_ in novos: braco[i] = True; lado[i] = s_
	if not novos: break
# faces que ligam braço e corpo abaixo da axila: cortadas (só faces, para não desalinhar listas por vértice)
cortar = [f for f in bm.faces if f.calc_center_median().z < J['shoulderL'][0][2] - 0.12 and len({bool(braco[v.index]) for v in f.verts}) == 2]
bmesh.ops.delete(bm, geom=cortar, context='FACES_ONLY'); bm.to_mesh(me); bm.free(); me.update()
print('braço:', int(braco.sum()), 'vértices · faces de ponte cortadas:', len(cortar))
BIG = 9.0
D0 = D.copy()
for k, n in enumerate(names):
	sg = 1 if n.endswith('L') else -1
	if n.startswith(('elbow', 'hand')): D[~braco, k] = BIG
	if n.startswith(('shoulder', 'elbow', 'hand')): D[braco & (lado != sg), k] = BIG
	if n.startswith(('thigh', 'knee', 'foot')):
		# cada perna só puxa o próprio lado: o da perna mais próxima (com as pernas abertas ou em passo, o
		# calcanhar de um pé pode passar do meio do corpo)
		proprio = D0[:, [names.index(q + n[-1]) for q in ('thigh', 'knee', 'foot')]].min(1)
		outro = D0[:, [names.index(q + ('R' if n[-1] == 'L' else 'L')) for q in ('thigh', 'knee', 'foot')]].min(1)
		D[(outro < proprio) | braco | (z > zq + 0.08), k] = BIG
	if n in ('hips', 'spine', 'chest'): D[braco & (z < J['shoulderL'][0][2] - 0.10), k] = BIG
	if n == 'head': D[z < zn - 0.03, k] = BIG
	if n == 'neck': D[z < zc - 0.10, k] = BIG
Wr = 1.0 / (D ** 4 + 1e-7)
top = np.argsort(-Wr, axis=1)[:, :3]
W = np.zeros_like(Wr)
for i in range(len(V)):
	ks = top[i]; w = Wr[i, ks]; w = w / w.sum(); W[i, ks] = np.where(w > 0.02, w, 0)
W /= W.sum(1, keepdims=True)
ci, hi = names.index('chest'), names.index('hips')
# ombreira/roupa fora do braço: no máximo metade com o ombro, nada a 14 cm dele
for L, sg in (('L', 1), ('R', -1)):
	ks = [names.index(q + L) for q in ('shoulder', 'elbow', 'hand')]
	d_om = np.linalg.norm(V - J['shoulder' + L][0], axis=1)
	perm = cfg.get('_ombreira', 0.5) * np.clip(1 - (d_om - 0.06) / cfg.get('_ombreira_m', 0.08), 0, 1); tot = W[:, ks].sum(1)
	for i in np.where(~braco & (tot > perm + 1e-4))[0]:
		f = perm[i] / tot[i]; W[i, ci] += tot[i] - perm[i]; W[i, ks] *= f
# saia/tabardo no meio, entre o joelho e o quadril: segue mais o quadril (não rasga ao andar)
tl, tr = names.index('thighL'), names.index('thighR')
meio = ~braco & (z > zj) & (z < zq + 0.05) & (np.abs(x - cx) < 0.075)
for i in np.where(meio)[0]:
	f = np.clip(1 - np.abs(x[i] - cx) / 0.075, 0, 1) * 0.7
	pernas = W[i, tl] + W[i, tr]
	if pernas > 0: W[i, tl] *= 1 - f; W[i, tr] *= 1 - f; W[i, hi] += pernas * f
W /= W.sum(1, keepdims=True)
# casaco/capa longa: o que fica longe do osso da perna (aba de trás, fraldas) segue o quadril, não a perna
sr = cfg.get('_saia_raio')
if sr:
	for L in 'LR':
		ks = [names.index(q + L) for q in ('thigh', 'knee', 'foot')]
		dperna = D0[:, ks].min(1)   # inclui o pé: a sola da bota fica longe da canela, mas é pé, não capa
		f = np.clip((dperna - sr) / 0.08, 0, 1) * 0.9
		f[braco | (z > zq + 0.1) | ((z < J['foot' + L][0][2] + 0.1) & (D0[:, ks[2]] < 0.12))] = 0   # bota fica no pé
		pernas = W[:, ks].sum(1)
		mov = pernas * f
		for k in ks: W[:, k] *= (1 - f)
		W[:, hi] += mov
	W /= W.sum(1, keepdims=True)
# suaviza os pesos em volta do ombro (sem isso, triângulos entre ombreira e braço viram "farpas" esticadas)
viz = [[] for _ in range(len(V))]
for e in me.edges:
	a_, b_ = e.vertices; viz[a_].append(b_); viz[b_].append(a_)
perto = np.zeros(len(V), bool)
for L in 'LR': perto |= np.linalg.norm(V - J['shoulder' + L][0], axis=1) < cfg.get('_suavizar_ombro_m', 0.18)
idx = np.where(perto)[0]
for _ in range(cfg.get('_suavizar_passos', 4)):
	Wn = W.copy()
	for i in idx:
		if viz[i]: Wn[i] = 0.5 * W[i] + 0.5 * W[viz[i]].mean(0)
	W = Wn
W /= W.sum(1, keepdims=True)
# peças rígidas presas a um osso (escudo no antebraço, espada na mão): tudo dentro da caixa segue só aquele osso
for osso, c0, c1 in cfg.get('_caixas', []):
	dentro = np.all((V >= np.array(c0)) & (V <= np.array(c1)), axis=1)
	W[dentro] = 0; W[dentro, names.index(osso)] = 1
	print('caixa', osso, int(dentro.sum()), 'vértices')
for osso, p0, p1, r in cfg.get('_tubos', []):   # lâmina fina e inclinada: tubo em volta de uma reta
	p0, p1 = np.array(p0), np.array(p1); d = p1 - p0
	tt = np.clip(((V - p0) @ d) / (d @ d), 0, 1)
	dentro = np.linalg.norm(V - (p0 + tt[:, None] * d), axis=1) < r
	W[dentro] = 0; W[dentro, names.index(osso)] = 1
	print('tubo', osso, int(dentro.sum()), 'vértices')
# arma presa à mão (tubos): corta os triângulos que a ligam ao corpo (senão viram um "fio" esticado no golpe)
if cfg.get('_tubos'):
	rig_m = np.zeros(len(V), bool)
	for osso, p0, p1, r in cfg['_tubos']:
		k_ = names.index(osso); rig_m |= W[:, k_] > 0.999
	osso_m = W.argmax(1)
	corpo = np.isin(osso_m, [names.index(n) for n in names if not n.startswith(('elbow', 'hand'))])
	bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
	cortar = [f for f in bm.faces if any(rig_m[v.index] for v in f.verts) and any(corpo[v.index] for v in f.verts)]
	bmesh.ops.delete(bm, geom=cortar, context='FACES_ONLY'); bm.to_mesh(me); bm.free(); me.update()
	print('arma solta do corpo:', len(cortar), 'faces')
vg = {n: body.vertex_groups.new(name=n) for n in names}
for i in range(len(V)):
	for k in np.where(W[i] > 0.01)[0]: vg[names[k]].add([i], float(W[i, k]), 'REPLACE')
for mt in me.materials:
	if mt and mt.node_tree:
		for n in list(mt.node_tree.nodes):
			if n.type == 'NORMAL_MAP': mt.node_tree.nodes.remove(n)
mod = body.modifiers.new('Armature', 'ARMATURE'); mod.object = rig; body.parent = rig
# ---- abaixa os braços e grava essa pose como a nova pose de descanso
ang = math.radians(cfg.get('_braco_abaixar_graus', 0)); ang_c = math.radians(cfg.get('_cotovelo_abrir_graus', 0))
if ang or ang_c:
	bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='POSE')
	for L, sg in (('L', 1), ('R', -1)):
		pb = rig.pose.bones['shoulder' + L]; pb.rotation_mode = 'XYZ'
		# gira em torno do eixo da frente (Y do mundo) levado para o espaço do osso
		eixo = (rig.matrix_world @ pb.bone.matrix_local).to_3x3().inverted() @ V3((0, 1, 0))
		pb.rotation_mode = 'AXIS_ANGLE'; pb.rotation_axis_angle = (sg * ang, *eixo)
		bpy.context.view_layer.update()
		pc = rig.pose.bones['elbow' + L]   # o antebraço volta a abrir um pouco (como na pose das animações)
		eixo_c = (rig.matrix_world @ pc.matrix).to_3x3().inverted() @ V3((0, 1, 0))
		pc.rotation_mode = 'AXIS_ANGLE'; pc.rotation_axis_angle = (-sg * ang_c, *eixo_c)
	bpy.ops.object.mode_set(mode='OBJECT')
	bpy.context.view_layer.objects.active = body
	dg = bpy.context.evaluated_depsgraph_get(); ev = body.evaluated_get(dg)
	novo = bpy.data.meshes.new_from_object(ev)
	for i, v in enumerate(novo.vertices): me.vertices[i].co = v.co
	me.update(); bpy.data.meshes.remove(novo)
	bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='POSE')
	bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode='OBJECT')
for b in rig.data.bones: print(f"{b.name:10s} {tuple(round(c, 3) for c in b.head_local)} -> {tuple(round(c, 3) for c in b.tail_local)}")
print('vértices', len(V), 'triângulos', sum(len(p.vertices) - 2 for p in me.polygons))
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_animations=False, export_skins=True,
	export_image_format='JPEG', export_jpeg_quality=88)
print('ok', dst)
