# Gera as peças da Floresta (Bloco 3, Prompt 3.1) como GLB, pelo mesmo método do vilarejo (só NOMES de material; o
# Godot troca pelos materiais com texturas CC0 em scripts/fases/materiais.gd).
# Referência: referencias/fase2_floresta.webp — árvores mortas e retorcidas, raízes, pedras com musgo, cruz de
# madeira com trapos, crânio, símbolo entalhado num tronco, tronco caído, arbustos secos.
# Uso: <python com bpy> tools/cenario/floresta_pecas.py -- <pasta_saida>
import sys, os, math, random, bpy, bmesh
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vilarejo_pecas as vp
from vilarejo_pecas import Peca

for m, esc in (('CascaMorta', 1.4), ('Rocha', 2.2), ('Trapo', 1.2), ('Osso', 0.4), ('Entalhe', 1.0)):
    if m not in vp.MATS: vp.MATS.append(m); vp.ESCALA[m] = esc
vp.SAIDA = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'assets/cenario/floresta'


LEVE = False   # versão leve (árvores do fundo): menos lados e sem raízes


def ramo(p, mat, a, b, r1, r2, lados=6):
    """Cilindro afunilado de a até b (qualquer direção)."""
    if LEVE: lados = max(3, lados - 3)
    a, b = Vector(a), Vector(b)
    z = (b - a).normalized()
    ref = Vector((0, 0, 1)) if abs(z.z) < 0.9 else Vector((1, 0, 0))
    x = ref.cross(z).normalized(); y = z.cross(x)
    base = [a + (x * math.cos(2 * math.pi * i / lados) + y * math.sin(2 * math.pi * i / lados)) * r1 for i in range(lados)]
    topo = [b + (x * math.cos(2 * math.pi * i / lados) + y * math.sin(2 * math.pi * i / lados)) * r2 for i in range(lados)]
    p.prisma(mat, base, topo)


def galho(p, inicio, direcao, comp, raio, nivel, rnd, mat='CascaMorta'):
    """Galho torto em segmentos; nas pontas nascem galhos menores (árvore morta, sem folhas)."""
    pos = Vector(inicio); d = Vector(direcao).normalized()
    segs = 3 if nivel > 0 else 4
    r = raio
    for s in range(segs):
        # entorta: desvio aleatório, galhos finos caem um pouco
        d = (d + Vector((rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), rnd.uniform(-0.2, 0.35) - 0.08 * (3 - nivel)))).normalized()
        nxt = pos + d * comp / segs
        r2 = r * 0.78
        ramo(p, mat, pos, nxt, r, r2, 6 if r > 0.08 else 4)
        if nivel > 0 and s >= 1 and rnd.random() < 0.7:
            lado = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(0.1, 0.9))).normalized()
            galho(p, nxt, (d + lado * 1.4).normalized(), comp * rnd.uniform(0.45, 0.65), r2 * 0.7, nivel - 1, rnd, mat)
        pos = nxt; r = r2
    if nivel > 0:
        for k in range(2):
            lado = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.1, 0.8))).normalized()
            galho(p, pos, (d + lado).normalized(), comp * rnd.uniform(0.5, 0.7), r * 0.85, nivel - 1, rnd, mat)


def raizes(p, raio, rnd, n=5):
    for k in range(n):
        a = 2 * math.pi * k / n + rnd.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        p0 = Vector((0, 0, 0.6)); p1 = d * raio * 1.6 + Vector((0, 0, 0.15)); p2 = d * raio * 3.2 + Vector((0, 0, -0.1))
        ramo(p, 'CascaMorta', p0, p1, raio * 0.55, raio * 0.35, 6)
        ramo(p, 'CascaMorta', p1, p2, raio * 0.35, raio * 0.08, 5)


def arvore_morta(nome, semente, altura=10.0, raio=0.45, niveis=3, inclina=0.15, leve=False):
    global LEVE
    LEVE = leve
    rnd = random.Random(semente)
    p = Peca(nome)
    if not leve: raizes(p, raio, rnd)
    # tronco torto, um pouco inclinado
    pos = Vector((0, 0, -0.3)); d = Vector((rnd.uniform(-inclina, inclina), rnd.uniform(-inclina, inclina), 1)).normalized()
    r = raio; segs = 5
    for s in range(segs):
        d = (d + Vector((rnd.uniform(-0.18, 0.18), rnd.uniform(-0.18, 0.18), 0))).normalized()
        nxt = pos + d * altura * 0.62 / segs
        ramo(p, 'CascaMorta', pos, nxt, r, r * 0.86, 8)
        if s >= 2:
            for k in range(2 if s < segs - 1 else 3):
                a = rnd.uniform(0, 2 * math.pi)
                lado = Vector((math.cos(a), math.sin(a), rnd.uniform(0.2, 0.9))).normalized()
                galho(p, nxt, lado, altura * rnd.uniform(0.32, 0.45), r * 0.55, niveis - 1, rnd)
        pos = nxt; r *= 0.86
    galho(p, pos, d, altura * 0.35, r, niveis - 1, rnd)
    p.salvar()
    LEVE = False


def arvore_entalhada():
    """Árvore velha e grossa com o símbolo entalhado (pentagrama num círculo) virado para a frente (-Y)."""
    rnd = random.Random(99)
    p = Peca('arvore_entalhada')
    raio = 1.0
    raizes(p, raio, rnd, 7)
    pos = Vector((0, 0, -0.3)); r = raio
    for s in range(4):
        nxt = pos + Vector((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.1, 0.1), 1.6))
        ramo(p, 'CascaMorta', pos, nxt, r, r * 0.9, 10)
        pos = nxt; r *= 0.9
    for k in range(4):
        a = k * math.pi / 2 + rnd.uniform(-0.4, 0.4)
        galho(p, pos, Vector((math.cos(a), math.sin(a), 0.7)), rnd.uniform(5.5, 7.5), r * 0.55, 3, rnd)
    # símbolo: tiras escuras na casca (pouco à frente da superfície)
    c = Vector((0, -raio * 0.95 - 0.02, 2.4)); R = 0.55
    pts = [c + Vector((math.sin(2 * math.pi * i / 5) * R, 0, math.cos(2 * math.pi * i / 5) * R)) for i in range(5)]
    for i in range(5):
        p.viga('Entalhe', pts[i], pts[(i + 2) % 5], 0.05, 0.03)
    for i in range(16):
        a0 = 2 * math.pi * i / 16; a1 = 2 * math.pi * (i + 1) / 16
        p.viga('Entalhe', c + Vector((math.sin(a0) * R * 1.12, 0, math.cos(a0) * R * 1.12)),
               c + Vector((math.sin(a1) * R * 1.12, 0, math.cos(a1) * R * 1.12)), 0.045, 0.03)
    p.salvar()


def cruz_trapos():
    rnd = random.Random(5)
    p = Peca('cruz_trapos')
    p.viga('Madeira', (0, 0, -0.5), (0.05, 0.02, 3.1), 0.2, 0.18)
    p.viga('Madeira', (-0.85, 0, 2.35), (0.9, 0.04, 2.4), 0.16, 0.14)
    p.viga('Madeira', (-0.15, -0.1, 2.0), (0.15, -0.1, 2.75), 0.06, 0.06)   # amarração
    # trapos pendurados (planos dos dois lados)
    for x in (-0.7, -0.35, 0.4, 0.75):
        comp = rnd.uniform(0.7, 1.3); lar = rnd.uniform(0.12, 0.25)
        y = -0.1
        q = [(x - lar / 2, y, 2.32), (x + lar / 2, y, 2.32), (x + lar / 2 + rnd.uniform(-0.1, 0.1), y - 0.05, 2.32 - comp), (x - lar / 2, y - 0.04, 2.32 - comp * 0.85)]
        p.poli('Trapo', q, [(0, 1), (1, 1), (1, 0), (0, 0.15)])
        p.poli('Trapo', list(reversed(q)), [(0, 0.15), (1, 0), (1, 1), (0, 1)])
    for k in range(3):   # trapos no poste
        z = 1.2 + k * 0.35
        q = [(-0.11, -0.12, z), (0.12, -0.12, z), (0.1 + rnd.uniform(-0.05, 0.05), -0.14, z - 0.6), (-0.1, -0.13, z - 0.5)]
        p.poli('Trapo', q, [(0, 1), (1, 1), (1, 0), (0, 0)])
    p.salvar()


def rocha(nome, semente, tam=(1.6, 1.2, 0.9), sub=2):
    rnd = random.Random(semente)
    p = Peca(nome)
    r = bmesh.ops.create_icosphere(p.bm, subdivisions=sub, radius=1.0)
    for v in r['verts']:
        n = v.co.normalized()
        f = 1.0 + 0.22 * math.sin(n.x * 3.1 + semente) * math.cos(n.y * 2.7) + rnd.uniform(-0.08, 0.08)
        v.co = Vector((n.x * tam[0] * f, n.y * tam[1] * f, n.z * tam[2] * f + tam[2] * 0.35))
    for f in {f for v in r['verts'] for f in v.link_faces}: f.material_index = p.mi('Rocha')
    p.salvar()


def cranio():
    p = Peca('cranio')
    r = bmesh.ops.create_icosphere(p.bm, subdivisions=2, radius=0.12)
    for v in r['verts']:
        v.co = Vector((v.co.x * 0.85, v.co.y * 1.1, v.co.z * 0.95 + 0.13))
    for f in {f for v in r['verts'] for f in v.link_faces}: f.material_index = p.mi('Osso')
    p.caixa('Osso', (0, -0.1, 0.05), (0.13, 0.09, 0.07))           # maxilar
    for x in (-0.045, 0.045):                                        # órbitas
        p.cilindro('Escuro', (x, -0.115, 0.15), 0.03, 0.03, 0.03, 8, eixo='y')
    p.salvar()


def tronco_caido():
    rnd = random.Random(8)
    p = Peca('tronco_caido')
    pts = [Vector((-3.5, 0, 0.35)), Vector((-1.2, 0.15, 0.4)), Vector((1.2, -0.1, 0.38)), Vector((3.4, 0.1, 0.3))]
    for i in range(3): ramo(p, 'CascaMorta', pts[i], pts[i + 1], 0.42 - i * 0.05, 0.38 - i * 0.05, 8)
    for k in range(4):
        a = pts[rnd.randint(1, 2)] + Vector((rnd.uniform(-0.8, 0.8), 0, 0.2))
        ramo(p, 'CascaMorta', a, a + Vector((rnd.uniform(-0.6, 0.6), rnd.uniform(-1, 1), rnd.uniform(0.3, 1.0))), 0.1, 0.03, 5)
    raizes_base = Vector((-3.5, 0, 0.35))
    for k in range(5):
        a = 2 * math.pi * k / 5
        ramo(p, 'CascaMorta', raizes_base, raizes_base + Vector((-0.4, math.cos(a) * 0.9, math.sin(a) * 0.9)), 0.14, 0.03, 5)
    p.salvar()


def arbusto_seco(nome, semente):
    rnd = random.Random(semente)
    p = Peca(nome)
    for k in range(7):
        a = rnd.uniform(0, 2 * math.pi)
        d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 1.0)).normalized()
        galho(p, (0, 0, 0), d, rnd.uniform(0.9, 1.5), 0.035, 1, rnd)
    p.salvar()


def ponte():
    """Ponte velha de tábuas sobre o riacho (troll da ponte, Prompt 3.3). Comprimento ao longo de Y."""
    rnd = random.Random(4)
    p = Peca('ponte')
    L = 12.0
    zf = lambda y: 0.75 + 0.4 * (1 - (2 * y / L) ** 2)   # leve arco
    for i in range(int(L / 0.42)):
        y = -L / 2 + i * 0.42 + 0.21
        if rnd.random() < 0.06: continue   # tábua faltando
        z = zf(y)
        p.caixa('Tabua', (rnd.uniform(-0.05, 0.05), y, z), (2.4, 0.38, 0.08), Matrix.Rotation(rnd.uniform(-0.04, 0.04), 3, 'Y'))
    for x in (-1.15, 1.15):
        for y in (-L / 2, -L / 4, 0, L / 4, L / 2):
            z = zf(y)
            p.viga('Madeira', (x, y, -1.8), (x, y, z + 1.0), 0.2, 0.2)
        ys = [-L / 2, -L / 4, 0, L / 4, L / 2]
        for a, b in zip(ys, ys[1:]):
            za = zf(a); zb = zf(b)
            p.viga('Madeira', (x, a, za + 0.95), (x, b, zb + 0.95), 0.1, 0.12)
            p.viga('Madeira', (x * 0.98, a, za - 0.1), (x * 0.98, b, zb - 0.1), 0.18, 0.2)
    p.salvar()


if __name__ == '__main__':
    os.makedirs(vp.SAIDA, exist_ok=True)
    for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
    arvore_morta('arvore_morta', 1, 11.0, 0.72)
    arvore_morta('arvore_morta_b', 2, 9.0, 0.6, inclina=0.3)
    arvore_morta('arvore_morta_c', 3, 13.0, 0.9)
    arvore_morta('arvore_morta_fina', 4, 8.0, 0.32, niveis=2)
    arvore_morta('arvore_longe', 11, 11.0, 0.7, niveis=1, leve=True)      # versões leves para o fundo (MultiMesh)
    arvore_morta('arvore_longe_b', 12, 13.0, 0.85, niveis=1, inclina=0.25, leve=True)
    arvore_entalhada()
    cruz_trapos()
    rocha('rocha', 1, sub=3); rocha('rocha_b', 2, (2.4, 1.8, 1.3), 3); rocha('rocha_c', 3, (0.8, 0.7, 0.5), 2)
    cranio()
    tronco_caido()
    arbusto_seco('arbusto_seco', 1); arbusto_seco('arbusto_seco_b', 2)
    ponte()
