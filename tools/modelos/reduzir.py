"""Reduz um modelo (Meshy, .glb sem esqueleto) para o jogo: junta as malhas, une vértices duplicados, tira pedaços
soltos minúsculos, reduz para ~alvo triângulos mantendo a textura (UV), texturas no máximo 1024 px (JPEG).
Mantém tamanho e posição originais (a escala de cada personagem é decidida no jogo).
Uso: blender-python reduzir.py -- <entrada.glb> <saida.glb> <triangulos>"""
import sys, json, bpy, bmesh
a = sys.argv[sys.argv.index('--') + 1:]
src, dst, alvo = a[0], a[1], int(a[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ms = [x for x in bpy.context.scene.objects if x.type == 'MESH']
for x in bpy.context.scene.objects: x.select_set(x in ms)
bpy.context.view_layer.objects.active = ms[0]
if len(ms) > 1: bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
antes = sum(len(p.vertices) - 2 for p in o.data.polygons)
bm = bmesh.new(); bm.from_mesh(o.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
bm.verts.ensure_lookup_table(); seen = set(); dead = []
minimo = max(30, len(bm.verts) // 2000)          # pedaços com menos que 0,05% dos vértices = sujeira
for v in bm.verts:
    if v.index in seen: continue
    st = [v]; seen.add(v.index); comp = []
    while st:
        x = st.pop(); comp.append(x)
        for e in x.link_edges:
            w = e.other_vert(x)
            if w.index not in seen: seen.add(w.index); st.append(w)
    if len(comp) < minimo: dead += comp
faces = list({f for v in dead for f in v.link_faces})          # apagar só faces (lição do ENERGIA ZERO)
bmesh.ops.delete(bm, geom=faces, context='FACES_ONLY'); bm.to_mesh(o.data); bm.free()
tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
if tris > alvo:
    m = o.modifiers.new('dec', 'DECIMATE'); m.ratio = alvo / tris; m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier='dec')
for img in bpy.data.images:
    if img.size[0] > 1024 or img.size[1] > 1024:
        k = 1024 / max(img.size); img.scale(max(1, int(img.size[0] * k)), max(1, int(img.size[1] * k)))
bpy.ops.object.shade_smooth()
depois = sum(len(p.vertices) - 2 for p in o.data.polygons)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_image_format='JPEG',
                          export_jpeg_quality=85, export_apply=True)
info = {'antes': antes, 'depois': depois, 'dim': [round(x, 3) for x in o.dimensions],
        'texturas': [[i.name, list(i.size)] for i in bpy.data.images if i.size[0]]}
open(dst[:-4] + '.json', 'w').write(json.dumps(info, ensure_ascii=False))
print('OK', dst, info)
