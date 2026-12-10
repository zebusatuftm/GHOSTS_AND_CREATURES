# Gera as peças da Pirâmide (Bloco 5) como GLB, pelo mesmo método do vilarejo (só NOMES de material; o Godot troca
# pelos materiais em scripts/fases/materiais.gd).
# Referência: referencias/fase4_piramide.webp — sala do trono: pilares com hieróglifos, braseiros de bacia em
# pedestais, trono com escada, estátuas de Anúbis (no Godot: o próprio modelo do Anúbis com material de pedra),
# sarcófago e blocos quebrados, areia acumulada. Por fora: acampamento do exército do Feiticeiro (tendas, jaula,
# estandartes, fogueiras) e a entrada da pirâmide. Paredes, piso e a pirâmide em si são montados no Godot.
# Uso: <python com bpy> tools/cenario/piramide_pecas.py -- <pasta_saida>
import sys, os, math, random, bpy
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vilarejo_pecas as vp
from vilarejo_pecas import Peca, rotz, rotx, roty

for m, esc in (('Arenito', 2.4), ('Hieroglifo', 2.4), ('Ouro', 1.0), ('Lona', 2.0), ('Estandarte', 1.0), ('Areia', 3.0)):
    if m not in vp.MATS: vp.MATS.append(m); vp.ESCALA[m] = esc
vp.SAIDA = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'assets/cenario/piramide'


def tenda(nome='tenda', L=3.4, W=2.8, H=2.2):
    """Tenda de lona em A, com mastros e a lona caída numa ponta (frente -Y aberta)."""
    p = Peca(nome)
    for y in (-L / 2, L / 2):
        p.viga('Madeira', (0, y, 0), (0, y, H), 0.07, 0.07)
    p.viga('Madeira', (0, -L / 2, H), (0, L / 2, H), 0.06, 0.06)
    for s in (-1, 1):
        a = (0, -L / 2 - 0.15, H + 0.02); b = (0, L / 2 + 0.15, H + 0.02)
        c = (s * W / 2, L / 2 + 0.15, 0.02); d = (s * W / 2, -L / 2 - 0.15, 0.02)
        pts = [a, b, c, d] if s > 0 else [b, a, d, c]
        p.poli('Lona', pts, [(0, 1), (1, 1), (1, 0), (0, 0)])
    # fundo fechado (triângulo)
    p.poli('Lona', [(-W / 2, L / 2 + 0.15, 0.02), (W / 2, L / 2 + 0.15, 0.02), (0, L / 2 + 0.15, H)], [(0, 0), (1, 0), (0.5, 1)])
    for s in (-1, 1):   # cordas e estacas
        p.viga('Madeira', (s * (W / 2 + 0.6), -L / 2 - 0.4, 0.0), (s * (W / 2 + 0.6), -L / 2 - 0.4, 0.3), 0.04, 0.04)
    p.salvar()


def braseiro(nome='braseiro', h=1.1):
    """Bacia de bronze sobre um pedestal de pedra (o fogo e a luz são do Godot, no topo: z = h + 0.15)."""
    p = Peca(nome)
    p.caixa('Arenito', (0, 0, 0.1), (0.62, 0.62, 0.2))
    p.caixa('Hieroglifo', (0, 0, 0.2 + (h - 0.4) / 2), (0.42, 0.42, h - 0.4))
    p.caixa('Arenito', (0, 0, h - 0.15), (0.56, 0.56, 0.1))
    p.cilindro('Ferro', (0, 0, h - 0.1), 0.18, 0.42, 0.26, 16)
    p.cilindro('Escuro', (0, 0, h + 0.13), 0.36, 0.36, 0.02, 14)   # brasa/cinza
    p.salvar()


def pilar(nome='pilar', h=6.0, w=1.3):
    p = Peca(nome)
    p.caixa('Arenito', (0, 0, 0.25), (w + 0.3, w + 0.3, 0.5))
    p.caixa('Hieroglifo', (0, 0, 0.5 + (h - 1.0) / 2), (w, w, h - 1.0))
    p.caixa('Arenito', (0, 0, h - 0.25), (w + 0.35, w + 0.35, 0.5))
    p.salvar()


def obelisco():
    p = Peca('obelisco')
    p.caixa('Arenito', (0, 0, 0.3), (1.6, 1.6, 0.6))
    p.prisma('Hieroglifo', [(-0.5, -0.5, 0.6), (0.5, -0.5, 0.6), (0.5, 0.5, 0.6), (-0.5, 0.5, 0.6)],
             [(-0.3, -0.3, 6.5), (0.3, -0.3, 6.5), (0.3, 0.3, 6.5), (-0.3, 0.3, 6.5)])
    p.prisma('Ouro', [(-0.3, -0.3, 6.5), (0.3, -0.3, 6.5), (0.3, 0.3, 6.5), (-0.3, 0.3, 6.5)],
             [(-0.01, -0.01, 7.2), (0.01, -0.01, 7.2), (0.01, 0.01, 7.2), (-0.01, 0.01, 7.2)])
    p.salvar()


def sarcofago(nome='sarcofago', aberto=False):
    p = Peca(nome)
    p.caixa('Arenito', (0, 0, 0.4), (1.0, 2.3, 0.8))
    p.caixa('Hieroglifo', (0, -1.151, 0.4), (0.9, 0.02, 0.7))
    if aberto:   # tampa caída de lado
        p.caixa('Arenito', (0.75, 0.1, 0.35), (0.16, 2.3, 1.0), roty(0.35))
        p.caixa('Escuro', (0, 0, 0.79), (0.8, 2.1, 0.02))
    else:
        p.caixa('Arenito', (0, 0, 0.9), (1.1, 2.4, 0.2), rotz(0.06))
        p.caixa('Ouro', (0, -0.6, 1.01), (0.5, 0.5, 0.04), rotz(0.06))
    p.salvar()


def blocos_quebrados(nome='blocos_quebrados', semente=1):
    rnd = random.Random(semente)
    p = Peca(nome)
    for k in range(5):
        s = rnd.uniform(0.4, 1.1)
        p.caixa('Arenito', (rnd.uniform(-1.2, 1.2), rnd.uniform(-1.0, 1.0), s * 0.35),
                (s * rnd.uniform(0.8, 1.6), s, s * 0.7), rotz(rnd.uniform(0, 3)) @ rotx(rnd.uniform(-0.25, 0.25)))
    p.caixa('Areia', (0, 0, 0.03), (2.8, 2.4, 0.06), rotz(0.3))
    p.salvar()


def trono():
    """Escada de 5 degraus, plataforma, trono de encosto alto e um portal com hieróglifos atrás (frente -Y)."""
    p = Peca('trono')
    for i in range(5):
        p.caixa('Arenito', (0, 0.35 * i, 0.12 + 0.24 * i), (3.6 - 0.15 * i, 4.2 - 0.7 * i, 0.24))
    top = 0.24 * 5
    p.caixa('Arenito', (0, 1.9, top + 0.3), (1.4, 0.9, 0.6))           # assento
    p.caixa('Arenito', (0, 2.3, top + 1.6), (1.5, 0.3, 2.6))           # encosto
    for x in (-0.68, 0.68): p.caixa('Arenito', (x, 1.85, top + 0.75), (0.16, 0.9, 0.3))   # braços
    for x in (-1.7, 1.7):   # batentes do portal
        p.caixa('Hieroglifo', (x, 2.6, top + 2.3), (0.7, 0.6, 4.6))
    p.caixa('Hieroglifo', (0, 2.6, top + 4.85), (4.1, 0.7, 0.6))
    p.caixa('Ouro', (0, 2.24, top + 4.85), (0.4, 0.02, 0.25))          # olho no lintel
    p.caixa('Escuro', (0, 2.95, top + 2.3), (2.8, 0.1, 4.6))           # fundo escuro do nicho
    p.salvar()


def jaula():
    p = Peca('jaula')
    W = 2.2
    p.caixa('Madeira', (0, 0, 0.08), (W, W, 0.16)); p.caixa('Madeira', (0, 0, 2.3), (W, W, 0.14))
    for i in range(9):
        t = -W / 2 + 0.05 + i * (W - 0.1) / 8
        for (x, y) in ((t, -W / 2 + 0.05), (t, W / 2 - 0.05), (-W / 2 + 0.05, t), (W / 2 - 0.05, t)):
            if (x, y) == (t, -W / 2 + 0.05) and 3 <= i <= 5: continue   # porta arrombada
            p.cilindro('Ferro', (x, y, 1.2), 0.025, 0.025, 2.1, 6)
    p.caixa('Ferro', (0.4, -W / 2 - 0.4, 1.2), (0.6, 0.04, 2.0), rotz(0.9))   # porta aberta
    p.salvar()


def estandarte():
    p = Peca('estandarte')
    p.viga('Madeira', (0, 0, 0), (0, 0, 4.2), 0.08, 0.08)
    p.viga('Madeira', (-0.7, 0, 3.9), (0.7, 0, 3.9), 0.06, 0.06)
    p.poli('Estandarte', [(-0.65, -0.02, 1.8), (0.65, -0.02, 1.8), (0.65, -0.02, 3.88), (-0.65, -0.02, 3.88)],
           [(0, 0), (1, 0), (1, 1), (0, 1)])
    p.salvar()


def portal():
    """Entrada da pirâmide: batentes e lintel com hieróglifos, com o vão escuro (frente -Y)."""
    p = Peca('portal')
    for x in (-1.9, 1.9): p.caixa('Hieroglifo', (x, 0, 2.0), (1.0, 1.2, 4.0))
    p.caixa('Hieroglifo', (0, 0, 4.45), (4.8, 1.3, 0.9))
    p.caixa('Ouro', (0, -0.66, 4.45), (0.5, 0.02, 0.3))
    p.caixa('Arenito', (0, -0.3, 0.05), (5.0, 1.8, 0.1))   # soleira baixa (dá para pisar)
    p.salvar()


def espinhos_base():
    p = Peca('espinhos_base')
    p.caixa('Arenito', (0, 0, -0.02), (2.0, 2.0, 0.06))
    for i in range(4):
        for j in range(4):
            p.caixa('Escuro', (-0.75 + i * 0.5, -0.75 + j * 0.5, 0.012), (0.12, 0.12, 0.01))
    p.salvar()


def espinhos():
    """Lanças da armadilha (a parte que sobe do piso); 4 x 4 pontas de ferro sobre uma grade."""
    p = Peca('espinhos')
    p.caixa('Ferro', (0, 0, 0.03), (1.9, 1.9, 0.06))
    for i in range(4):
        for j in range(4):
            p.cilindro('Ferro', (-0.75 + i * 0.5, -0.75 + j * 0.5, 0.42), 0.055, 0.0, 0.72, 6)
    p.salvar()


def fogueira():
    rnd = random.Random(9)
    p = Peca('fogueira')
    for k in range(9):
        a = k / 9 * math.tau
        p.caixa('Pedra', (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.1), (0.3, 0.22, 0.2), rotz(a + rnd.uniform(-0.3, 0.3)))
    for k in range(4):
        a = k / 4 * math.pi
        p.cilindro('Escuro', (0, 0, 0.12), 0.06, 0.06, 0.9, 7, 'x') if k == 0 else \
            p.viga('Escuro', (math.cos(a) * 0.4, math.sin(a) * 0.4, 0.08), (-math.cos(a) * 0.4, -math.sin(a) * 0.4, 0.15), 0.1, 0.1)
    p.salvar()


if __name__ == '__main__':
    os.makedirs(vp.SAIDA, exist_ok=True)
    for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
    tenda(); tenda('tenda_grande', 5.0, 4.2, 3.0); braseiro(); pilar(); pilar('pilar_baixo', 3.2, 1.0); obelisco()
    sarcofago(); sarcofago('sarcofago_aberto', True); blocos_quebrados(); blocos_quebrados('blocos_quebrados_b', 4)
    trono(); jaula(); estandarte(); portal(); espinhos_base(); espinhos(); fogueira()
