"""Versão leve (LOD) de um modelo para quando ele está longe da câmera (Prompt 8.2).
1) reduz cada malha com o pymeshlab ("quadric edge collapse with texture": respeita as costuras de UV, então a
   textura não fica manchada); 2) devolve os pesos do esqueleto copiando do original (Data Transfer, vizinho mais
   próximo interpolado); 3) exporta só a geometria, sem texturas (o jogo usa os materiais do modelo original).
O esqueleto e a forma não mudam. Uso: blender-python lod.py -- <entrada.glb> <saida.glb> <triangulos>"""
import sys, os, tempfile, bpy, pymeshlab
a = sys.argv[sys.argv.index('--') + 1:]
src, dst, alvo = a[0], a[1], int(a[2])
tmp = tempfile.mkdtemp(dir=os.path.dirname(os.path.abspath(dst)) if os.environ.get('LOD_TMP') is None else os.environ['LOD_TMP'])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ms = [x for x in bpy.context.scene.objects if x.type == 'MESH']
total = sum(len(p.vertices) - 2 for o in ms for p in o.data.polygons)
depois = 0
ms = [o for o in ms if len(o.data.polygons) >= 50 and o.visible_get()]   # pedacinhos e formas de osso ficam de fora
for i, o in enumerate(ms):
    meta = max(200, int(alvo * (sum(len(p.vertices) - 2 for p in o.data.polygons) / max(1, total))))
    for x in bpy.context.scene.objects: x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    f_in, f_out = os.path.join(tmp, f"in{i}.obj"), os.path.join(tmp, f"out{i}.obj")
    bpy.ops.wm.obj_export(filepath=f_in, export_selected_objects=True, apply_modifiers=False, export_normals=True,
                          export_uv=True, export_materials=False, forward_axis='Y', up_axis='Z', export_triangulated_mesh=True)
    # tenta reduzir; confere a forma pela distância de Hausdorff (original x leve). Se mudar mais que 3% (pior ponto) ou
    # 0,2% (média) do tamanho do modelo, tenta com mais triângulos; se nada servir, esse modelo fica sem versão leve.
    ok = False
    for fator in (1.0, 1.5, 2.0):
        for juntar in ("juntar", "juntar+consertar"):
            m = pymeshlab.MeshSet(); m.load_new_mesh(f_in)
            if not m.current_mesh().has_wedge_tex_coord(): m.compute_texcoord_transfer_vertex_to_wedge()
            # vértices repetidos do glTF (sem juntar, cada triângulo vira borda e quase nada reduz)
            m.meshing_merge_close_vertices(threshold=pymeshlab.PercentageValue(0.01))
            if juntar == "juntar+consertar":
                m.meshing_repair_non_manifold_edges(); m.meshing_repair_non_manifold_vertices()
            m.load_new_mesh(f_in); m.set_current_mesh(0)
            m.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=int(meta * fator), qualitythr=0.4,
                extratcoordw=1.0, preserveboundary=True, boundaryweight=2.0, preservenormal=True)
            diag = m.mesh(1).bounding_box().diagonal()
            h1 = m.get_hausdorff_distance(sampledmesh=0, targetmesh=1, samplenum=20000)
            h2 = m.get_hausdorff_distance(sampledmesh=1, targetmesh=0, samplenum=20000)
            erro = max(h1["max"], h2["max"]) / diag; medio = max(h1["mean"], h2["mean"]) / diag
            print("  tentativa %d tri (%s): erro de forma máx %.2f%%, médio %.3f%%" % (int(meta * fator), juntar, erro * 100, medio * 100))
            faces = m.mesh(0).face_number(); orig = m.mesh(1).face_number()
            if erro < 0.03 and medio < 0.002 and faces < 0.6 * orig:
                m.set_current_mesh(0); m.save_current_mesh(f_out); ok = True; break
        if ok: break
    if not ok:
        if os.path.exists(dst): os.remove(dst)
        print("LOD %s: forma mudou demais, sem versão leve" % src.split('/')[-1]); sys.exit(2)
    antes_objs = set(bpy.context.scene.objects)
    bpy.ops.wm.obj_import(filepath=f_out, forward_axis='Y', up_axis='Z')
    novo = [x for x in bpy.context.scene.objects if x not in antes_objs and x.type == 'MESH'][0]
    # materiais do original, na mesma ordem dos nomes
    novo.data.materials.clear()
    for s in o.material_slots: novo.data.materials.append(s.material)
    arm = o.find_armature()
    if arm:
        for g in o.vertex_groups: novo.vertex_groups.new(name=g.name)
        dt = novo.modifiers.new('pesos', 'DATA_TRANSFER'); dt.object = o
        dt.use_vert_data = True; dt.data_types_verts = {'VGROUP_WEIGHTS'}; dt.vert_mapping = 'POLYINTERP_NEAREST'
        dt.layers_vgroup_select_src = 'ALL'; dt.layers_vgroup_select_dst = 'NAME'
        for x in bpy.context.scene.objects: x.select_set(x == novo)
        bpy.context.view_layer.objects.active = novo
        bpy.ops.object.modifier_apply(modifier='pesos')
        mw = novo.matrix_world.copy(); novo.parent = arm; novo.matrix_world = mw
        am = novo.modifiers.new('Armature', 'ARMATURE'); am.object = arm
    else:
        mw = novo.matrix_world.copy(); novo.parent = o.parent; novo.matrix_world = mw
    bpy.ops.object.shade_smooth()
    nome = o.name; bpy.data.objects.remove(o); novo.name = nome
    depois += sum(len(p.vertices) - 2 for p in novo.data.polygons)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_image_format='NONE', export_animations=False,
                          export_skins=True, export_apply=False, export_yup=True)
import shutil; shutil.rmtree(tmp, ignore_errors=True)
print("LOD %s: %d -> %d triângulos" % (src.split('/')[-1], total, depois))
