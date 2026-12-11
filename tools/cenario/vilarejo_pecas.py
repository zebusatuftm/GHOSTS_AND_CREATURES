# Gera as peças do vilarejo (Bloco 2) como GLB, sem texturas: cada superfície leva o NOME do material
# (Reboco, Madeira, Telhado, Tijolo, Pedra, PedraPoco, Tabua, Vidro, Tecido, Ferro, Agua, Folhas, Casca) e o Godot
# troca pelos materiais compartilhados com as texturas CC0 do Poly Haven (scripts/fases/materiais.gd).
# Coordenadas do Blender: Z para cima, a FRENTE das peças olha para -Y (vira +Z no Godot).
# Uso: <python com bpy> tools/cenario/vilarejo_pecas.py -- <pasta_saida>
import sys, math, random, bpy, bmesh
from mathutils import Vector, Matrix

SAIDA = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'assets/cenario/vilarejo'
MATS = ['Reboco', 'Madeira', 'Telhado', 'Tijolo', 'Pedra', 'PedraPoco', 'Tabua', 'Vidro', 'Tecido', 'Ferro', 'Agua',
        'Folhas', 'Casca', 'Escuro']
# metros por repetição da textura (mapeamento em caixa)
ESCALA = {'Reboco': 3.0, 'Madeira': 1.6, 'Telhado': 2.6, 'Tijolo': 1.4, 'Pedra': 3.2, 'PedraPoco': 1.6, 'Tabua': 1.5,
          'Vidro': 1.0, 'Tecido': 2.0, 'Ferro': 1.0, 'Agua': 2.0, 'Folhas': 1.0, 'Casca': 1.5, 'Escuro': 2.0}
UV_FIXA = {'Folhas'}


class Peca:
    def __init__(self, nome):
        self.nome = nome
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new('UVMap')
        self.fixas = {}   # face -> lista de uv
        self.marcas = []  # (nome, posição): vazios exportados junto (ex.: saída de fumaça da chaminé)

    def mi(self, mat):
        return MATS.index(mat)

    def caixa(self, mat, c, t, rot=None, chanfro=False):
        """Caixa de centro c e tamanho t; rot = Matrix 3x3 (opcional)."""
        r = bmesh.ops.create_cube(self.bm, size=1.0)
        vs = r['verts']
        m = Matrix.Diagonal((t[0], t[1], t[2], 1.0))
        bmesh.ops.transform(self.bm, matrix=m, verts=vs)
        if rot is not None:
            bmesh.ops.rotate(self.bm, cent=(0, 0, 0), matrix=rot, verts=vs)
        bmesh.ops.translate(self.bm, vec=Vector(c), verts=vs)
        for f in {f for v in vs for f in v.link_faces}: f.material_index = self.mi(mat)
        return vs

    def viga(self, mat, a, b, esp=0.16, prof=0.16):
        """Peça reta de a até b (seção esp x prof)."""
        a, b = Vector(a), Vector(b)
        d = b - a
        comp = d.length
        z = d.normalized()
        ref = Vector((0, 0, 1)) if abs(z.z) < 0.9 else Vector((1, 0, 0))
        x = ref.cross(z).normalized()
        y = z.cross(x)
        rot = Matrix((x, y, z)).transposed()
        return self.caixa(mat, (a + b) / 2, (esp, prof, comp), rot)

    def poli(self, mat, pontos, uvs=None):
        vs = [self.bm.verts.new(p) for p in pontos]
        f = self.bm.faces.new(vs)
        f.material_index = self.mi(mat)
        if uvs: self.fixas[f] = uvs
        return f

    def prisma(self, mat, base, topo):
        """Sólido entre dois polígonos de mesmo número de pontos (base e topo)."""
        n = len(base)
        vb = [self.bm.verts.new(p) for p in base]
        vt = [self.bm.verts.new(p) for p in topo]
        fs = [self.bm.faces.new(list(reversed(vb))), self.bm.faces.new(vt)]
        for i in range(n):
            j = (i + 1) % n
            fs.append(self.bm.faces.new((vb[i], vb[j], vt[j], vt[i])))
        for f in fs: f.material_index = self.mi(mat)
        return fs

    def cilindro(self, mat, c, r1, r2, h, lados=12, eixo='z', tampa=True):
        cx, cy, cz = c
        base, topo = [], []
        for i in range(lados):
            a = 2 * math.pi * i / lados
            if eixo == 'z':
                base.append((cx + r1 * math.cos(a), cy + r1 * math.sin(a), cz))
                topo.append((cx + r2 * math.cos(a), cy + r2 * math.sin(a), cz + h))
            elif eixo == 'x':
                base.append((cx, cy + r1 * math.cos(a), cz + r1 * math.sin(a)))
                topo.append((cx + h, cy + r2 * math.cos(a), cz + r2 * math.sin(a)))
            else:   # eixo y (disco virado para a frente)
                base.append((cx + r1 * math.cos(a), cy, cz + r1 * math.sin(a)))
                topo.append((cx + r2 * math.cos(a), cy + h, cz + r2 * math.sin(a)))
        fs = self.prisma(mat, base, topo)
        if not tampa:
            for f in fs[:2]: self.bm.faces.remove(f)

    def salvar(self):
        bm = self.bm
        # sólidos fechados: normais para fora (as faces soltas de pano e folhas mantêm a orientação)
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f not in self.fixas])
        bm.normal_update()
        for f in bm.faces:
            mat = MATS[f.material_index]
            if f in self.fixas:
                for l, uv in zip(f.loops, self.fixas[f]): l[self.uv].uv = uv
                continue
            s = ESCALA[mat]
            n = f.normal
            ax = max(range(3), key=lambda i: abs(n[i]))
            for l in f.loops:
                p = l.vert.co
                if ax == 0: u, v = (p.y if n.x > 0 else -p.y), p.z
                elif ax == 1: u, v = (-p.x if n.y > 0 else p.x), p.z
                else: u, v = p.x, (p.y if n.z > 0 else -p.y)
                l[self.uv].uv = (u / s, v / s)
        me = bpy.data.meshes.new(self.nome)
        bm.to_mesh(me)
        bm.free()
        for m in MATS:
            mat = bpy.data.materials.get(m) or bpy.data.materials.new(m)
            me.materials.append(mat)
        ob = bpy.data.objects.new(self.nome, me)
        bpy.context.scene.collection.objects.link(ob)
        # remove materiais sem uso (menos superfícies = menos chamadas de desenho)
        usados = {p.material_index for p in me.polygons}
        for i in reversed(range(len(me.materials))):
            if i not in usados:
                me.materials.pop(index=i)   # o Blender já renumera as faces
        for p in me.polygons: p.use_smooth = False
        bpy.ops.object.select_all(action='DESELECT')
        ob.select_set(True)
        vazios = []
        for nm, pos in self.marcas:
            e = bpy.data.objects.new(nm, None); e.location = pos; e.parent = ob
            bpy.context.scene.collection.objects.link(e); e.select_set(True); vazios.append(e)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=f'{SAIDA}/{self.nome}.glb', export_format='GLB', use_selection=True,
                                  export_materials='EXPORT', export_apply=True)
        print(self.nome, len(me.polygons), 'faces', [m.name for m in me.materials])
        for e in vazios: bpy.data.objects.remove(e)
        bpy.data.objects.remove(ob)


def rotz(a): return Matrix.Rotation(a, 3, 'Z')
def rotx(a): return Matrix.Rotation(a, 3, 'X')
def roty(a): return Matrix.Rotation(a, 3, 'Y')


# ------------------------------------------------------------------ CASA DE ENXAIMEL
def janela(p, centro, normal, larg=0.9, alt=1.1, venezianas=False):
    """Janela numa parede: moldura de madeira, vidro escuro recuado e cruz. normal = 'x+', 'x-', 'y-', 'y+'."""
    cx, cy, cz = centro
    eixo, sinal = normal[0], (1 if normal[1] == '+' else -1)
    def pt(t, n, z):   # t = ao longo da parede, n = para fora
        return (cx + n * sinal, cy + t, cz + z) if eixo == 'x' else (cx + t, cy + n * sinal, cz + z)
    def tam(tt, tn, tz):
        return (tn, tt, tz) if eixo == 'x' else (tt, tn, tz)
    p.caixa('Vidro', pt(0, -0.02, 0), tam(larg, 0.08, alt))
    m = 0.1
    for z in (-alt / 2 - m / 2, alt / 2 + m / 2):
        p.caixa('Madeira', pt(0, 0.06, z), tam(larg + 2 * m + 0.1, 0.14, m))
    for t in (-larg / 2 - m / 2, larg / 2 + m / 2):
        p.caixa('Madeira', pt(t, 0.06, 0), tam(m, 0.14, alt))
    p.caixa('Madeira', pt(0, 0.05, 0), tam(0.05, 0.06, alt))
    p.caixa('Madeira', pt(0, 0.05, 0.08), tam(larg, 0.06, 0.05))
    p.caixa('Madeira', pt(0, 0.12, -alt / 2 - 0.12), tam(larg + 0.4, 0.22, 0.06))   # peitoril
    if venezianas:
        for s in (-1, 1):
            p.caixa('Tabua', pt(s * (larg / 2 + 0.35), 0.1, 0), tam(0.48, 0.05, alt + 0.1))


def porta(p, centro, normal, larg=1.1, alt=2.1):
    cx, cy, cz = centro
    eixo, sinal = normal[0], (1 if normal[1] == '+' else -1)
    def pt(t, n, z): return (cx + n * sinal, cy + t, cz + z) if eixo == 'x' else (cx + t, cy + n * sinal, cz + z)
    def tam(tt, tn, tz): return (tn, tt, tz) if eixo == 'x' else (tt, tn, tz)
    p.caixa('Tabua', pt(0, -0.01, alt / 2), tam(larg, 0.1, alt))
    for t in (-larg / 2 - 0.08, larg / 2 + 0.08):
        p.caixa('Madeira', pt(t, 0.06, alt / 2), tam(0.16, 0.16, alt + 0.1))
    p.caixa('Madeira', pt(0, 0.06, alt + 0.08), tam(larg + 0.5, 0.18, 0.18))
    p.caixa('Ferro', pt(larg * 0.3, 0.06, alt * 0.48), tam(0.08, 0.06, 0.08))   # maçaneta
    for z in (0.35, alt - 0.35):
        p.caixa('Ferro', pt(-larg * 0.15, 0.05, z), tam(larg * 0.6, 0.03, 0.06))   # dobradiças


def parede_enxaimel(p, x0, x1, y, z0, z1, frente=True, eixo='y', vaos=()):
    """Vigas de enxaimel sobre uma parede plana. eixo='y': parede no plano XZ em y (frente -> normal -Y);
    eixo='x': parede no plano YZ em x. vaos = [(t0, t1)] intervalos sem viga diagonal (janelas, porta)."""
    s = -1 if frente else 1
    off = 0.05 * s
    def P(t, z):
        return (t, y + off, z) if eixo == 'y' else (y + off, t, z)
    larg = x1 - x0
    n = max(2, round(larg / 1.5))
    xs = [x0 + larg * i / n for i in range(n + 1)]
    for t in xs:   # montantes
        p.viga('Madeira', P(t, z0), P(t, z1), 0.18, 0.12)
    p.viga('Madeira', P(x0 - 0.1, z0 + 0.08), P(x1 + 0.1, z0 + 0.08), 0.18, 0.12)   # baldrame
    p.viga('Madeira', P(x0 - 0.1, z1 - 0.08), P(x1 + 0.1, z1 - 0.08), 0.18, 0.12)   # frechal
    zm = (z0 + z1) / 2
    for i in range(n):
        a, b = xs[i], xs[i + 1]
        livre = not any(not (b <= v0 or a >= v1) for v0, v1 in vaos)
        if livre:
            if i % 2 == 0: p.viga('Madeira', P(a, z0 + 0.15), P(b, z1 - 0.15), 0.16, 0.1)
            else: p.viga('Madeira', P(b, z0 + 0.15), P(a, z1 - 0.15), 0.16, 0.1)
        else:
            p.viga('Madeira', P(a, zm - 0.95), P(b, zm - 0.95), 0.14, 0.1)   # travessa sob a janela


def telhado(p, x0, x1, y0, y1, zb, inclinacao=45, beiral=0.45, cumeeira='x', esp=0.16, oitao='Reboco', enxaimel=True):
    """Telhado de duas águas sobre o retângulo [x0,x1]x[y0,y1] a partir da altura zb. Retorna a altura da cumeeira."""
    t = math.tan(math.radians(inclinacao))
    if cumeeira == 'x':
        meio = (y0 + y1) / 2; meia = (y1 - y0) / 2
        zc = zb + meia * t
        for s in (-1, 1):
            # água: do beiral até a cumeeira
            ye = meio + s * (meia + beiral); ze = zb - beiral * t
            a = (x0 - beiral, ye, ze); b = (x1 + beiral, ye, ze)
            c = (x1 + beiral, meio, zc); d = (x0 - beiral, meio, zc)
            n = Vector((0, s * math.sin(math.radians(inclinacao)), math.cos(math.radians(inclinacao)))) * esp
            base = [Vector(v) for v in (a, b, c, d)]
            topo = [v + n for v in base]
            p.prisma('Telhado', base if s < 0 else list(reversed(base)), topo if s < 0 else list(reversed(topo)))
        p.viga('Madeira', (x0 - beiral, meio, zc + esp), (x1 + beiral, meio, zc + esp), 0.22, 0.22)   # cumeeira
        # oitões (triângulos de reboco com enxaimel)
        for x, s in ((x0, -1), (x1, 1)):
            tri = [(x, y0, zb), (x, y1, zb), (x, meio, zc)]
            p.prisma(oitao, [(x - 0.12, v[1], v[2]) for v in tri], [(x + 0.12, v[1], v[2]) for v in tri])
            if not enxaimel: continue
            xo = x + 0.17 * s
            p.viga('Madeira', (xo, meio, zb), (xo, meio, zc - 0.1), 0.16, 0.1)
            p.viga('Madeira', (xo, y0 + 0.1, zb + 0.1), (xo, meio, zc - 0.2), 0.14, 0.1)
            p.viga('Madeira', (xo, y1 - 0.1, zb + 0.1), (xo, meio, zc - 0.2), 0.14, 0.1)
            p.viga('Madeira', (xo, y0, zb + 0.08), (xo, y1, zb + 0.08), 0.16, 0.1)
        return zc
    else:
        meio = (x0 + x1) / 2; meia = (x1 - x0) / 2
        zc = zb + meia * t
        for s in (-1, 1):
            xe = meio + s * (meia + beiral); ze = zb - beiral * t
            a = (xe, y0 - beiral, ze); b = (xe, y1 + beiral, ze)
            c = (meio, y1 + beiral, zc); d = (meio, y0 - beiral, zc)
            n = Vector((s * math.sin(math.radians(inclinacao)), 0, math.cos(math.radians(inclinacao)))) * esp
            base = [Vector(v) for v in (a, b, c, d)]
            topo = [v + n for v in base]
            p.prisma('Telhado', list(reversed(base)) if s < 0 else base, list(reversed(topo)) if s < 0 else topo)
        p.viga('Madeira', (meio, y0 - beiral, zc + esp), (meio, y1 + beiral, zc + esp), 0.22, 0.22)
        for y, s in ((y0, -1), (y1, 1)):
            tri = [(x0, y, zb), (x1, y, zb), (meio, y, zc)]
            p.prisma(oitao, [(v[0], y + 0.12, v[2]) for v in tri], [(v[0], y - 0.12, v[2]) for v in tri])
            if not enxaimel: continue
            yo = y + 0.17 * s
            p.viga('Madeira', (meio, yo, zb), (meio, yo, zc - 0.1), 0.16, 0.1)
            p.viga('Madeira', (x0 + 0.1, yo, zb + 0.1), (meio, yo, zc - 0.2), 0.14, 0.1)
            p.viga('Madeira', (x1 - 0.1, yo, zb + 0.1), (meio, yo, zc - 0.2), 0.14, 0.1)
            p.viga('Madeira', (x0, yo, zb + 0.08), (x1, yo, zb + 0.08), 0.16, 0.1)
            if s < 0:   # janelinha do sótão na frente
                janela(p, (meio, y - 0.12, zb + (zc - zb) * 0.38), 'y-', 0.6, 0.7)
        return zc


def casa(nome, L=7.0, P=6.0, andares=2, cumeeira='x', varanda=False, terreo_pedra=False, chamine=True,
         inclinacao=45, semente=1):
    random.seed(semente)
    p = Peca(nome)
    h = 2.8
    # embasamento de pedra
    p.caixa('Pedra', (0, 0, 0.2), (L + 0.2, P + 0.2, 0.4))
    balanco = 0.35   # o andar de cima avança sobre a rua (enxaimel)
    for a in range(andares):
        z0 = 0.4 + a * h if a == 0 else 0.4 + a * h
        z1 = z0 + h if a > 0 else 0.4 + h
        z0 = 0.4 if a == 0 else z0
        yf = -P / 2 - (balanco if a > 0 else 0)
        mat = 'Pedra' if (a == 0 and terreo_pedra) else 'Reboco'
        p.caixa(mat, (0, (yf + P / 2) / 2, (z0 + z1) / 2), (L, P / 2 - yf, z1 - z0))
        if a > 0:   # vigas do piso aparentes (cabeças de barrote) sob o balanço
            for i in range(int(L / 0.6) + 1):
                x = -L / 2 + 0.15 + i * (L - 0.3) / int(L / 0.6)
                p.caixa('Madeira', (x, yf + 0.25, z0 - 0.08), (0.16, 0.7, 0.18))
        # janelas e porta
        njan = max(1, int(L / 2.4))
        xs = [-L / 2 + L * (i + 0.5) / njan for i in range(njan)]
        vaos = []
        if a == 0:
            xp = xs[0] if njan > 1 else -L * 0.2
            porta(p, (xp, yf, z0), 'y-')
            vaos.append((xp - 0.8, xp + 0.8))
            for x in xs[1:]:
                janela(p, (x, yf, z0 + 1.45), 'y-', 0.9, 1.05, venezianas=random.random() < 0.5); vaos.append((x - 0.8, x + 0.8))
            if njan == 1:
                x = L * 0.25; janela(p, (x, yf, z0 + 1.45), 'y-'); vaos.append((x - 0.8, x + 0.8))
        else:
            for x in xs:
                janela(p, (x, yf, z0 + 1.4), 'y-', 0.85, 1.1, venezianas=random.random() < 0.4); vaos.append((x - 0.8, x + 0.8))
        if mat == 'Reboco':
            parede_enxaimel(p, -L / 2, L / 2, yf, z0, z1, frente=True, vaos=vaos)
            parede_enxaimel(p, -L / 2, L / 2, P / 2, z0, z1, frente=False)
            for x, s in ((-L / 2, True), (L / 2, False)):
                jy = (yf + P / 2) / 2
                janela(p, (x, jy, z0 + 1.4), 'x-' if s else 'x+', 0.8, 1.0)
                parede_enxaimel(p, yf, P / 2, x, z0, z1, frente=s, eixo='x', vaos=[(jy - 0.75, jy + 0.75)])
        else:
            for x, s in ((-L / 2, True), (L / 2, False)):
                janela(p, (x, 0, z0 + 1.4), 'x-' if s else 'x+', 0.7, 0.9)
    ztopo = 0.4 + andares * h
    yf = -P / 2 - (balanco if andares > 1 else 0)
    if cumeeira == 'x':
        zc = telhado(p, -L / 2, L / 2, yf, P / 2, ztopo, inclinacao, 0.5, 'x')
    else:
        zc = telhado(p, -L / 2, L / 2, yf, P / 2, ztopo, inclinacao, 0.5, 'y')
    if chamine:
        cx = L * 0.28 * (1 if semente % 2 else -1)
        p.caixa('Tijolo', (cx, P * 0.15, (ztopo + zc) / 2 + 0.9), (0.75, 0.75, zc - ztopo + 1.6))
        p.caixa('Tijolo', (cx, P * 0.15, zc + 1.0), (0.9, 0.9, 0.18))
        p.caixa('Escuro', (cx, P * 0.15, zc + 1.1), (0.45, 0.45, 0.06))
        p.marcas.append(('fumaca', (cx, P * 0.15, zc + 1.2)))
    if varanda and andares > 1:
        z = 0.4 + h
        yv = yf - 0.9
        p.caixa('Tabua', (0, yv + 0.45, z + 0.06), (L * 0.75, 0.95, 0.12))
        for i in range(3):   # mãos-francesas
            x = -L * 0.33 + i * L * 0.33
            p.viga('Madeira', (x, yf, z - 0.9), (x, yv + 0.1, z), 0.14, 0.14)
        for i in range(int(L * 0.75 / 0.3) + 1):   # balaústres
            x = -L * 0.375 + i * 0.3
            p.caixa('Madeira', (x, yv + 0.05, z + 0.55), (0.06, 0.06, 0.9))
        p.caixa('Madeira', (0, yv + 0.05, z + 1.0), (L * 0.75 + 0.1, 0.1, 0.1))
        for x in (-L * 0.375, L * 0.375):
            p.caixa('Madeira', (x, yv + 0.05, z + 1.3), (0.12, 0.12, 2.4))
            p.caixa('Madeira', (x, yv + 0.45, z + 2.45), (0.12, 0.95, 0.12))
        # varal com panos
        p.viga('Ferro', (-L * 0.375, yv + 0.05, z + 2.2), (L * 0.375, yv + 0.05, z + 2.2), 0.02, 0.02)
        for i, (x, w, hh) in enumerate(((-L * 0.22, 0.6, 0.8), (-L * 0.05, 0.5, 1.0), (L * 0.12, 0.55, 0.7))):
            p.poli('Tecido', [(x - w / 2, yv + 0.05, z + 2.2), (x + w / 2, yv + 0.05, z + 2.2),
                              (x + w / 2 + 0.03, yv + 0.08, z + 2.2 - hh), (x - w / 2 - 0.02, yv + 0.08, z + 2.2 - hh * 0.95)],
                   [(0, 1), (0.4, 1), (0.4, 0.4), (0, 0.4)])
    p.salvar()


# ------------------------------------------------------------------ IGREJA
def igreja():
    p = Peca('igreja')
    L, P, h = 9.0, 15.0, 7.0
    p.caixa('Pedra', (0, 0, 0.25), (L + 0.4, P + 0.4, 0.5))
    p.caixa('Pedra', (0, 0, h / 2), (L, P, h))
    # contrafortes nas laterais
    for y in (-P / 2 + 2.5, -P / 2 + 6.5, -P / 2 + 10.5, P / 2 - 0.5):
        for s in (-1, 1):
            p.prisma('Pedra', [(s * L / 2, y - 0.4, 0), (s * (L / 2 + 0.7), y - 0.4, 0), (s * (L / 2 + 0.7), y + 0.4, 0), (s * L / 2, y + 0.4, 0)][::(1 if s > 0 else -1)],
                     [(s * L / 2, y - 0.4, h - 0.6), (s * (L / 2 + 0.2), y - 0.4, h - 0.6), (s * (L / 2 + 0.2), y + 0.4, h - 0.6), (s * L / 2, y + 0.4, h - 0.6)][::(1 if s > 0 else -1)])
    # janelas góticas nas laterais
    for y in (-P / 2 + 4.5, -P / 2 + 8.5, -P / 2 + 12.5):
        for s in (-1, 1):
            x = s * (L / 2 + 0.01)
            p.caixa('Vidro', (x, y, 3.4), (0.1, 0.9, 2.2))
            p.prisma('Vidro', [(x - 0.05, y - 0.45, 4.5), (x - 0.05, y + 0.45, 4.5), (x - 0.05, y, 5.2)],
                     [(x + 0.05, y - 0.45, 4.5), (x + 0.05, y + 0.45, 4.5), (x + 0.05, y, 5.2)])
            p.caixa('Pedra', (x + s * 0.08, y, 2.25), (0.2, 1.3, 0.15))
    # telhado íngreme da nave
    telhado(p, -L / 2, L / 2, -P / 2, P / 2, h, 55, 0.4, 'y', oitao='Pedra', enxaimel=False)
    # fachada (oitão da frente, voltado para -Y): portal em arco, rosácea e janelas
    yp = -P / 2
    p.caixa('Tabua', (0, yp - 0.02, 1.45), (1.8, 0.12, 2.9))
    p.prisma('Tabua', [(-0.9, yp - 0.08, 2.9), (0.9, yp - 0.08, 2.9), (0, yp - 0.08, 3.7)], [(-0.9, yp + 0.04, 2.9), (0.9, yp + 0.04, 2.9), (0, yp + 0.04, 3.7)])
    for s in (-1, 1):
        p.caixa('Pedra', (s * 1.15, yp - 0.18, 1.75), (0.45, 0.4, 3.5))
        p.viga('Pedra', (s * 1.15, yp - 0.18, 3.35), (0, yp - 0.18, 4.4), 0.45, 0.4)
        p.caixa('Vidro', (s * 2.6, yp - 0.01, 3.4), (0.7, 0.1, 1.8))
        p.prisma('Vidro', [(s * 2.6 - 0.35, yp - 0.06, 4.3), (s * 2.6 + 0.35, yp - 0.06, 4.3), (s * 2.6, yp - 0.06, 4.85)],
                 [(s * 2.6 - 0.35, yp + 0.04, 4.3), (s * 2.6 + 0.35, yp + 0.04, 4.3), (s * 2.6, yp + 0.04, 4.85)])
        p.caixa('Pedra', (s * 2.6, yp - 0.1, 2.42), (1.0, 0.2, 0.14))
    p.caixa('Ferro', (0.35, yp - 0.1, 1.35), (0.08, 0.06, 0.4)); p.caixa('Ferro', (-0.35, yp - 0.1, 1.35), (0.08, 0.06, 0.4))
    p.caixa('Escuro', (0, yp - 0.02, 1.45), (0.04, 0.13, 2.9))
    for z in (0.7, 2.2):
        p.caixa('Ferro', (0, yp - 0.09, z), (1.6, 0.03, 0.07))
    p.cilindro('Pedra', (0, yp - 0.1, 5.9), 0.75, 0.75, 0.14, 14, eixo='y')
    p.cilindro('Vidro', (0, yp - 0.14, 5.9), 0.58, 0.58, 0.06, 14, eixo='y')
    for k in range(4):
        a = math.radians(45 * k)
        p.viga('Pedra', (0.55 * math.cos(a), yp - 0.16, 5.9 + 0.55 * math.sin(a)), (-0.55 * math.cos(a), yp - 0.16, 5.9 - 0.55 * math.sin(a)), 0.06, 0.04)
    # torre do sino sobre a cumeeira, na frente (como na referência)
    T = 3.0; ty = -P / 2 + 1.7; zb = h + 0.2; th = h + 8.0
    zf = th - 2.2   # piso do campanário: torre maciça até aqui; em cima, 4 pilares com aberturas de verdade (sino à vista)
    p.caixa('Pedra', (0, ty, (zb + zf) / 2), (T, T, zf - zb))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa('Pedra', (sx * (T / 2 - 0.35), ty + sy * (T / 2 - 0.35), (zf + th) / 2), (0.7, 0.7, th - zf))
    p.caixa('Pedra', (0, ty, th - 0.25), (T, T, 0.5))
    p.caixa('Escuro', (0, ty, zf + 0.02), (T - 0.2, T - 0.2, 0.06))
    p.caixa('Pedra', (0, ty, th - 2.6), (T + 0.3, T + 0.3, 0.22))
    p.caixa('Pedra', (0, ty, th + 0.1), (T + 0.4, T + 0.4, 0.22))
    for (dx, dy) in ((0, -T / 2 - 0.02), (0, T / 2 + 0.02), (-T / 2 - 0.02, 0), (T / 2 + 0.02, 0)):   # janelinha estreita abaixo
        p.caixa('Escuro', (dx, ty + dy, th - 4.2), (0.25 if dx == 0 else 0.1, 0.1 if dx == 0 else 0.25, 0.8))
    p.caixa('Madeira', (0, ty, th - 0.62), (T - 1.2, 0.18, 0.18))   # viga do sino (o sino é colocado no jogo e balança no final)
    zs = th + 0.2
    base = [(-T / 2 - 0.25, ty - T / 2 - 0.25, zs), (T / 2 + 0.25, ty - T / 2 - 0.25, zs), (T / 2 + 0.25, ty + T / 2 + 0.25, zs), (-T / 2 - 0.25, ty + T / 2 + 0.25, zs)]
    topo = Vector((0, ty, zs + 4.8))
    for i in range(4):
        j = (i + 1) % 4
        a, b = Vector(base[i]), Vector(base[j])
        n = (b - a).cross(topo - a).normalized()
        p.prisma('Telhado', [a, b, topo], [a + n * 0.12, b + n * 0.12, topo + n * 0.12])
    p.caixa('Ferro', (0, ty, zs + 5.4), (0.08, 0.08, 1.3))
    p.caixa('Ferro', (0, ty, zs + 5.65), (0.6, 0.08, 0.08))
    yp = -P / 2
    # degraus
    for i in range(3):
        hh = 0.5 - i * 0.16
        p.caixa('Pedra', (0, yp - 0.25 - i * 0.45, hh / 2), (3.2 + i * 0.5, 0.5, hh))
    p.salvar()


# ------------------------------------------------------------------ POÇO, BARRACA, CARROÇA, CERCA, PLACA
def poco():
    p = Peca('poco')
    n = 18; r0, r1 = 0.85, 1.25
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        pts = [(r0 * math.cos(a0), r0 * math.sin(a0)), (r1 * math.cos(a0), r1 * math.sin(a0)), (r1 * math.cos(a1), r1 * math.sin(a1)), (r0 * math.cos(a1), r0 * math.sin(a1))]
        p.prisma('PedraPoco', [(x, y, 0) for x, y in pts], [(x, y, 0.85) for x, y in pts])
        pts2 = [(x * 1.04, y * 1.04) if k in (1, 2) else (x * 0.97, y * 0.97) for k, (x, y) in enumerate(pts)]
        p.prisma('PedraPoco', [(x, y, 0.85) for x, y in pts2], [(x, y, 1.0) for x, y in pts2])
    p.cilindro('Agua', (0, 0, 0.3), r0, r0, 0.05, 18)
    for s in (-1, 1):
        p.caixa('Madeira', (s * 1.0, 0, 1.6), (0.18, 0.18, 2.5))
        p.viga('Madeira', (s * 1.0, 0, 2.0), (s * 1.0, -0.45 * s, 0.95), 0.1, 0.1)
    p.cilindro('Madeira', (-1.0, 0, 2.15), 0.09, 0.09, 2.0, 8, eixo='x')
    p.viga('Ferro', (0, 0, 2.15), (0, 0, 1.25), 0.025, 0.025)   # corda
    p.viga('Ferro', (1.1, 0, 2.15), (1.1, -0.3, 1.95), 0.04, 0.04)   # manivela
    telhado(p, -1.25, 1.25, -0.9, 0.9, 2.85, 40, 0.25, 'x', 0.1)
    p.salvar()


def barraca():
    p = Peca('barraca')
    L, P = 3.6, 1.8
    p.caixa('Tabua', (0, 0, 0.85), (L, P * 0.7, 0.1))
    p.caixa('Tabua', (0, -P * 0.35 + 0.03, 0.45), (L, 0.06, 0.8))
    for s in (-1, 1):
        p.caixa('Tabua', (s * (L / 2 - 0.03), 0, 0.45), (0.06, P * 0.7, 0.8))
        p.caixa('Madeira', (s * L / 2, -P / 2 - 0.2, 1.25), (0.14, 0.14, 2.5))
        p.caixa('Madeira', (s * L / 2, P / 2, 1.5), (0.14, 0.14, 3.0))
    p.caixa('Madeira', (0, P / 2, 2.95), (L + 0.2, 0.12, 0.12))
    p.caixa('Madeira', (0, -P / 2 - 0.2, 2.45), (L + 0.2, 0.12, 0.12))
    # toldo de pano rasgado, caído para a frente
    nx, ny = 10, 5
    pts = {}
    random.seed(5)
    for i in range(nx + 1):
        for j in range(ny + 1):
            u, v = i / nx, j / ny
            x = -L / 2 - 0.15 + (L + 0.3) * u
            y = P / 2 + 0.05 - (P + 0.9) * v
            z = 3.0 - 0.75 * v - 0.18 * math.sin(math.pi * u) * math.sin(math.pi * min(1, v * 1.2)) + (random.uniform(-0.03, 0.03) if j > 0 else 0)
            if j == ny: y -= random.uniform(0, 0.25); z -= random.uniform(0, 0.25)
            pts[i, j] = (x, y, z)
    for i in range(nx):
        for j in range(ny):
            if j == ny - 1 and random.random() < 0.3: continue   # rasgos na barra
            q = [pts[i, j], pts[i + 1, j], pts[i + 1, j + 1], pts[i, j + 1]]
            U = [(i / nx * 2, 1 - j / ny), ((i + 1) / nx * 2, 1 - j / ny), ((i + 1) / nx * 2, 1 - (j + 1) / ny), (i / nx * 2, 1 - (j + 1) / ny)]
            p.poli('Tecido', q, U)
            p.poli('Tecido', list(reversed(q)), list(reversed(U)))
    p.salvar()


def roda(p, c, r=0.6, larg=0.1):
    cx, cy, cz = c
    n = 16
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        p.viga('Madeira', (cx, cy + r * math.cos(a0), cz + r * math.sin(a0)), (cx, cy + r * math.cos(a1), cz + r * math.sin(a1)), larg, 0.1)
    for i in range(8):
        a = 2 * math.pi * i / 8
        p.viga('Madeira', (cx, cy, cz), (cx, cy + r * 0.95 * math.cos(a), cz + r * 0.95 * math.sin(a)), 0.05, 0.05)
    p.cilindro('Madeira', (cx - 0.12, cy, cz), 0.12, 0.12, 0.24, 8, eixo='x')


def carroca():
    p = Peca('carroca')
    L, P = 1.4, 2.6   # largura x comprimento (comprimento ao longo de Y)
    z = 0.75
    p.caixa('Tabua', (0, 0, z), (L, P, 0.08))
    for s in (-1, 1):
        p.caixa('Tabua', (s * L / 2, 0, z + 0.3), (0.06, P, 0.5))
        p.caixa('Tabua', (0, s * P / 2, z + 0.25), (L, 0.06, 0.4))
        roda(p, (s * (L / 2 + 0.12), 0.3, 0.62), 0.62)
        p.viga('Madeira', (s * 0.4, -P / 2, z - 0.05), (s * 0.3, -P / 2 - 1.8, 0.35), 0.08, 0.08)   # varais
    p.caixa('Madeira', (0, 0.3, 0.62), (L + 0.3, 0.1, 0.1))   # eixo
    p.salvar()


def cerca(nome='cerca', comp=2.6, semente=1):
    random.seed(semente)
    p = Peca(nome)
    for x in (-comp / 2, comp / 2):
        p.caixa('Madeira', (x, 0, 0.6), (0.14, 0.14, 1.2), rotx(random.uniform(-0.05, 0.05)))
        p.prisma('Madeira', [(x - 0.07, -0.07, 1.2), (x + 0.07, -0.07, 1.2), (x + 0.07, 0.07, 1.2), (x - 0.07, 0.07, 1.2)],
                 [(x, 0, 1.3)] * 4)
    for z in (0.45, 0.95):
        dz = random.uniform(-0.06, 0.06)
        p.viga('Madeira', (-comp / 2 - 0.1, -0.09, z), (comp / 2 + 0.1, -0.09, z + dz), 0.13, 0.05)
    p.salvar()


def placa():
    p = Peca('placa')
    p.viga('Ferro', (0, 0, 0), (0, -1.3, 0), 0.05, 0.05)
    p.viga('Ferro', (0, 0, -0.5), (0, -0.8, 0), 0.035, 0.035)
    for i in range(6):   # arabesco
        a0 = i / 6 * math.pi * 1.5; a1 = (i + 1) / 6 * math.pi * 1.5
        p.viga('Ferro', (0, -1.05 + 0.15 * math.cos(a0), 0.15 + 0.15 * math.sin(a0)), (0, -1.05 + 0.15 * math.cos(a1), 0.15 + 0.15 * math.sin(a1)), 0.025, 0.025)
    for y in (-0.35, -1.15):
        p.viga('Ferro', (0, y, 0), (0, y, -0.35), 0.02, 0.02)
    p.caixa('Tabua', (0, -0.75, -0.75), (0.06, 1.0, 0.8))
    p.salvar()


def moinho():
    p = Peca('moinho')
    p.cilindro('Reboco', (0, 0, 0), 2.6, 2.0, 7.5, 12)
    for z in (2.2, 4.8):
        janela(p, (0, -2.4 + z * 0.08, z), 'y-', 0.5, 0.7)
    porta(p, (0, -2.55, 0), 'y-', 1.0, 2.0)
    # chapéu cônico
    n = 12
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        a = Vector((2.4 * math.cos(a0), 2.4 * math.sin(a0), 7.4)); b = Vector((2.4 * math.cos(a1), 2.4 * math.sin(a1), 7.4)); c = Vector((0, 0, 10.0))
        nn = (b - a).cross(c - a).normalized()
        p.prisma('Telhado', [a, b, c], [a + nn * 0.1, b + nn * 0.1, c + nn * 0.1])
    p.viga('Madeira', (0, -1.8, 8.4), (0, -3.0, 8.4), 0.3, 0.3)
    for k in range(4):   # pás
        a = math.radians(20 + 90 * k)
        d = Vector((math.cos(a), 0, math.sin(a)))
        c = Vector((0, -3.05, 8.4))
        p.viga('Madeira', c, c + d * 6.0, 0.16, 0.12)
        perp = Vector((-d.z, 0, d.x))
        q = [c + d * 1.0, c + d * 5.8, c + d * 5.8 + perp * 1.1, c + d * 1.0 + perp * 1.1]
        p.poli('Tecido', q, [(0, 0), (2, 0), (2, 0.5), (0, 0.5)])
        p.poli('Tecido', list(reversed(q)), [(0, 0.5), (2, 0.5), (2, 0), (0, 0)])
        for t in range(6):
            p.viga('Madeira', c + d * (1.0 + t * 0.96), c + d * (1.0 + t * 0.96) + perp * 1.1, 0.05, 0.05)
    p.salvar()


def arvore(nome, semente, altura=8.0, raio_copa=3.2):
    random.seed(semente)
    p = Peca(nome)
    # tronco e galhos
    p.cilindro('Casca', (0, 0, 0), 0.38, 0.22, altura * 0.55, 8)
    centros = []
    for k in range(5):
        a = random.uniform(0, 2 * math.pi)
        zb = altura * random.uniform(0.35, 0.55)
        comp = random.uniform(1.6, 2.6)
        d = Vector((math.cos(a), math.sin(a), random.uniform(0.5, 1.1))).normalized()
        a0 = Vector((0, 0, zb)); a1 = a0 + d * comp
        p.viga('Casca', a0, a1, 0.18, 0.18)
        centros.append(a1 + Vector((0, 0, 0.6)))
    centros.append(Vector((0, 0, altura * 0.72)))
    centros.append(Vector((0, 0, altura * 0.88)))
    # copa: cartões de folhas cruzados ao redor dos centros
    for c in centros:
        for i in range(9):
            r = raio_copa * random.uniform(0.25, 0.6)
            off = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-0.6, 0.8))).normalized() * r
            cc = c + off
            tam = random.uniform(1.6, 2.4)
            n = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-0.3, 1))).normalized()
            t1 = n.cross(Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))).normalized()
            t2 = n.cross(t1).normalized()
            q = [cc - t1 * tam / 2 - t2 * tam / 2, cc + t1 * tam / 2 - t2 * tam / 2, cc + t1 * tam / 2 + t2 * tam / 2, cc - t1 * tam / 2 + t2 * tam / 2]
            uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
            p.poli('Folhas', q, uvs)
    p.salvar()


if __name__ == '__main__':
    import os
    os.makedirs(SAIDA, exist_ok=True)
    for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
    casa('casa_grande', 8.5, 6.5, 2, 'x', varanda=True, chamine=True, semente=1)
    casa('casa_media', 6.5, 6.0, 2, 'y', varanda=False, chamine=True, semente=2)
    casa('casa_media_b', 7.0, 6.0, 2, 'x', varanda=False, terreo_pedra=True, chamine=True, semente=3)
    casa('casa_pequena', 5.5, 5.0, 1, 'y', chamine=True, inclinacao=48, semente=4)
    casa('casa_pequena_b', 6.0, 5.0, 1, 'x', terreo_pedra=True, chamine=True, inclinacao=45, semente=5)
    igreja()
    poco()
    barraca()
    carroca()
    cerca('cerca', 2.6, 1)
    cerca('cerca_b', 2.6, 7)
    placa()
    moinho()
    arvore('arvore', 11, 8.5, 3.4)
    arvore('arvore_b', 23, 7.0, 3.0)
    arvore('arvore_c', 37, 9.5, 3.8)
