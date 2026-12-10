# Gera as peças da Cabana abandonada (Bloco 4, Prompt 4.1) como GLB, pelo mesmo método do vilarejo (só NOMES de
# material; o Godot troca pelos materiais em scripts/fases/materiais.gd).
# Referência: referencias/fase3_cabana.webp — sofá rasgado, mesa e cadeiras velhas, lareira de tijolos, crânio de
# cervo, quadros tortos, tapete vermelho manchado, teias nas vigas, janela quebrada com tábuas, lampião pendurado.
# Paredes, piso, forro e vigas são montados no Godot (scripts/fases/cabana.gd).
# Uso: <python com bpy> tools/cenario/cabana_pecas.py -- <pasta_saida>
import sys, os, math, random, bpy
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vilarejo_pecas as vp
from vilarejo_pecas import Peca, rotz, rotx, roty

for m, esc in (('Estofado', 0.8), ('Tapete', 3.0), ('Osso', 0.4), ('Teia', 1.0), ('Quadro', 1.0), ('Esmalte', 1.0),
               ('TabuaEscura', 1.4), ('Trapo', 1.2)):
    if m not in vp.MATS: vp.MATS.append(m); vp.ESCALA[m] = esc
vp.UV_FIXA.add('Teia'); vp.UV_FIXA.add('Quadro')
vp.SAIDA = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'assets/cenario/cabana'


def sofa():
    rnd = random.Random(1)
    p = Peca('sofa')
    L = 2.3
    p.caixa('Madeira', (0, 0, 0.22), (L, 0.95, 0.24))                       # base
    for x in (-L / 2 + 0.08, L / 2 - 0.08):
        for y in (-0.4, 0.4): p.caixa('Madeira', (x, y, 0.05), (0.08, 0.08, 0.1))
    # assentos (almofadas afundadas e tortas)
    for i, x in enumerate((-0.62, 0.0, 0.62)):
        p.caixa('Estofado', (x, -0.06, 0.42 - (0.05 if i == 1 else 0)), (0.6, 0.72, 0.2), rotz(rnd.uniform(-0.06, 0.06)) @ rotx(rnd.uniform(-0.05, 0.05)))
    p.caixa('Estofado', (0, 0.36, 0.72), (L - 0.3, 0.26, 0.62), rotx(-0.18))  # encosto
    for x in (-L / 2 + 0.14, L / 2 - 0.14):                                   # braços enrolados
        p.caixa('Estofado', (x, 0, 0.5), (0.26, 0.9, 0.36))
        p.cilindro('Estofado', (x - 0.14, -0.45, 0.7), 0.15, 0.15, 0.28, 10, 'x')
    # rasgos: espuma saindo
    for k in range(4):
        p.caixa('Trapo', (rnd.uniform(-0.8, 0.8), rnd.uniform(-0.3, 0.1), 0.53), (0.18, 0.12, 0.05), rotz(rnd.uniform(0, 3)))
    p.salvar()


def mesa(nome='mesa', L=1.8, P=0.9, h=0.78):
    rnd = random.Random(len(nome))
    p = Peca(nome)
    for i in range(5):   # tampo em tábuas, uma levantada
        y = -P / 2 + P / 10 + i * P / 5
        p.caixa('Tabua', (0, y, h - 0.025 + (0.015 if i == 3 else 0)), (L, P / 5 - 0.01, 0.05), rotz(rnd.uniform(-0.01, 0.01)))
    for x in (-L / 2 + 0.1, L / 2 - 0.1):
        for y in (-P / 2 + 0.08, P / 2 - 0.08):
            p.caixa('Madeira', (x, y, (h - 0.05) / 2), (0.07, 0.07, h - 0.05))
    p.caixa('Madeira', (0, -P / 2 + 0.08, h - 0.12), (L - 0.2, 0.04, 0.1))
    p.caixa('Madeira', (0, P / 2 - 0.08, h - 0.12), (L - 0.2, 0.04, 0.1))
    p.salvar()


def cadeira(nome='cadeira', caida=False):
    p = Peca(nome)
    s = 0.46
    p.caixa('Tabua', (0, 0, 0.46), (s, s, 0.04))
    for x in (-s / 2 + 0.03, s / 2 - 0.03):
        for y in (-s / 2 + 0.03, s / 2 - 0.03):
            alt = 1.0 if y > 0 else 0.44
            p.caixa('Madeira', (x, y, alt / 2), (0.04, 0.04, alt))
        p.caixa('Madeira', (x, 0, 0.18), (0.03, s - 0.05, 0.03))
    for z in (0.62, 0.76, 0.9):   # encosto de travessas
        p.caixa('Madeira', (0, s / 2 - 0.03, z), (s - 0.06, 0.025, 0.06))
    p.salvar()


def lareira():
    p = Peca('lareira')
    W, D, H = 1.9, 0.75, 1.45
    p.caixa('Tijolo', (-W / 2 + 0.25, 0, H / 2), (0.5, D, H))
    p.caixa('Tijolo', (W / 2 - 0.25, 0, H / 2), (0.5, D, H))
    p.caixa('Tijolo', (0, 0, H - 0.22), (W - 1.0, D, 0.44))
    p.caixa('Tijolo', (0, D / 2 - 0.08, 0.5), (W - 1.0, 0.16, 1.0))          # fundo
    p.caixa('Escuro', (0, D / 2 - 0.17, 0.5), (W - 1.0, 0.02, 1.0))          # fuligem
    p.caixa('Pedra', (0, -0.05, 0.05), (W + 0.2, D + 0.3, 0.1))              # soleira
    p.caixa('Madeira', (0, -0.04, H + 0.06), (W + 0.25, D + 0.12, 0.12))     # consolo
    p.caixa('Tijolo', (0, 0.12, H + 0.12 + 0.95), (1.1, 0.5, 1.9))          # chaminé até o forro
    for k in range(3):   # lenha queimada
        p.cilindro('Escuro', (-0.3, 0.05 + k * 0.1, 0.16 + (k % 2) * 0.08), 0.06, 0.06, 0.6, 7, 'x')
    p.salvar()


def quadro(nome='quadro', w=0.62, h=0.5):
    p = Peca(nome)
    e = 0.05
    p.caixa('Madeira', (0, 0, h / 2 - e / 2), (w, 0.04, e)); p.caixa('Madeira', (0, 0, -h / 2 + e / 2), (w, 0.04, e))
    p.caixa('Madeira', (w / 2 - e / 2, 0, 0), (e, 0.04, h)); p.caixa('Madeira', (-w / 2 + e / 2, 0, 0), (e, 0.04, h))
    a, b = w / 2 - e, h / 2 - e
    p.poli('Quadro', [(-a, -0.01, -b), (a, -0.01, -b), (a, -0.01, b), (-a, -0.01, b)], [(0, 0), (1, 0), (1, 1), (0, 1)])
    p.salvar()


def cranio_cervo():
    rnd = random.Random(5)
    p = Peca('cranio_cervo')
    p.caixa('Madeira', (0, 0.03, 0), (0.34, 0.04, 0.42))                     # placa na parede
    p.caixa('Osso', (0, -0.08, 0.02), (0.16, 0.16, 0.2))
    p.prisma('Osso', [(-0.07, -0.1, -0.06), (0.07, -0.1, -0.06), (0.07, -0.1, 0.08), (-0.07, -0.1, 0.08)],
             [(-0.03, -0.18, -0.3), (0.03, -0.18, -0.3), (0.03, -0.17, -0.22), (-0.03, -0.17, -0.22)])   # focinho
    for s in (-1, 1):
        base = Vector((0.06 * s, -0.08, 0.1)); d = Vector((0.5 * s, -0.1, 1)).normalized()
        pos = base
        for k in range(4):
            nxt = pos + d * 0.16
            p.viga('Osso', pos, nxt, 0.025, 0.025)
            pont = nxt + Vector((0.08 * s, -0.04, 0.12))
            p.viga('Osso', nxt, pont, 0.018, 0.018)
            d = (d + Vector((0.25 * s, 0, rnd.uniform(-0.1, 0.2)))).normalized(); pos = nxt
    p.salvar()


def tapete():
    p = Peca('tapete')
    p.caixa('Tapete', (0, 0, 0.006), (3.2, 2.2, 0.012))
    p.salvar()


def teia(nome='teia', a=1.0, b=0.8, semente=1):
    """Teia no canto de uma viga: leque de triângulos (a textura com transparência vem do Godot)."""
    rnd = random.Random(semente)
    p = Peca(nome)
    o = Vector((0, 0, 0))
    n = 4
    pts = [Vector((a * math.cos(t), 0, -b * math.sin(t))) for t in [k * (math.pi / 2) / n for k in range(n + 1)]]
    for i in range(n):
        q1 = pts[i] + Vector((0, rnd.uniform(-0.1, 0.1), rnd.uniform(-0.05, 0.05)))
        q2 = pts[i + 1] + Vector((0, rnd.uniform(-0.1, 0.1), 0))
        p.poli('Teia', [o, q1, q2], [(0, 1), (1, 1), (1, 0)])
    p.salvar()


def lampiao_teto():
    p = Peca('lampiao_teto')
    p.viga('Ferro', (0, 0, 0), (0, 0, -1.1), 0.02, 0.02)
    p.cilindro('Ferro', (0, 0, -1.32), 0.3, 0.06, 0.22, 14)
    p.cilindro('Vidro', (0, 0, -1.38), 0.08, 0.08, 0.1, 8)
    p.salvar()


def lanterna_mesa():
    p = Peca('lanterna_mesa')
    p.caixa('Ferro', (0, 0, 0.02), (0.14, 0.14, 0.04)); p.caixa('Ferro', (0, 0, 0.26), (0.15, 0.15, 0.04))
    p.cilindro('Vidro', (0, 0, 0.04), 0.05, 0.05, 0.2, 8)
    for x in (-0.06, 0.06):
        for y in (-0.06, 0.06): p.caixa('Ferro', (x, y, 0.15), (0.012, 0.012, 0.24))
    p.viga('Ferro', (0, 0, 0.28), (0, 0, 0.36), 0.015, 0.015)
    p.salvar()


def janela_tabuas(nome='janela_tabuas', w=1.25, h=1.4, semente=1):
    """Moldura de janela com vidro quebrado e tábuas pregadas por fora (fica no vão da parede)."""
    rnd = random.Random(semente)
    p = Peca(nome)
    e = 0.08
    p.caixa('Madeira', (0, 0, h / 2), (w + 0.1, 0.14, e)); p.caixa('Madeira', (0, 0, -h / 2), (w + 0.2, 0.2, e))
    p.caixa('Madeira', (w / 2, 0, 0), (e, 0.14, h)); p.caixa('Madeira', (-w / 2, 0, 0), (e, 0.14, h))
    p.caixa('Madeira', (0, 0, 0), (0.05, 0.06, h)); p.caixa('Madeira', (0, 0, 0.1), (w, 0.06, 0.05))
    for k in range(3):   # tábuas tortas pregadas
        z = rnd.uniform(-h / 2 + 0.25, h / 2 - 0.2); ang = rnd.uniform(-0.5, 0.5)
        p.caixa('Tabua', (rnd.uniform(-0.1, 0.1), 0.1, z), (w + 0.25, 0.03, 0.16), roty(ang))
    # cortina rasgada (tiras)
    for k in range(5):
        x = -w / 2 - 0.12 + k * 0.05; L = rnd.uniform(0.6, 1.4)
        p.poli('Trapo', [(x, -0.12, h / 2 + 0.05), (x + 0.07, -0.12, h / 2 + 0.05), (x + 0.07 + rnd.uniform(-0.05, 0.05), -0.13, h / 2 - L), (x, -0.13, h / 2 - L + 0.1)],
               [(0, 1), (0.1, 1), (0.1, 0), (0, 0)])
    p.salvar()


def porta(nome='porta_velha'):
    p = Peca(nome)
    for i in range(5):
        p.caixa('Tabua', (0.1 + i * 0.19, 0, 1.03), (0.18, 0.05, 2.05))
    for z in (0.35, 1.7): p.caixa('Madeira', (0.48, -0.04, z), (0.9, 0.03, 0.12))
    p.caixa('Ferro', (0.85, -0.06, 1.0), (0.05, 0.03, 0.12))
    p.salvar()


def cama():
    rnd = random.Random(3)
    p = Peca('cama')
    p.caixa('Madeira', (0, 0, 0.3), (1.4, 2.0, 0.16))
    for x in (-0.65, 0.65):
        p.caixa('Madeira', (x, 0.95, 0.6), (0.08, 0.08, 1.2)); p.caixa('Madeira', (x, -0.95, 0.35), (0.08, 0.08, 0.7))
    p.caixa('Madeira', (0, 0.97, 0.85), (1.3, 0.05, 0.6))
    p.caixa('Estofado', (0, 0, 0.47), (1.3, 1.9, 0.18), rotx(0.02))
    p.caixa('Trapo', (0.1, -0.3, 0.58), (1.35, 1.1, 0.04), rotz(0.08))      # lençol largado
    p.caixa('Tecido', (0, 0.7, 0.62), (0.7, 0.35, 0.12))
    p.salvar()


def armario():
    p = Peca('armario')
    p.caixa('Madeira', (0, 0, 1.0), (1.2, 0.6, 2.0))
    p.caixa('Tabua', (-0.29, -0.31, 1.0), (0.56, 0.02, 1.85)); p.caixa('Tabua', (0.32, -0.36, 1.0), (0.56, 0.02, 1.85), rotz(-0.35))  # porta entreaberta
    p.caixa('Escuro', (0.29, -0.29, 1.0), (0.54, 0.01, 1.8))
    p.salvar()


def estante():
    rnd = random.Random(8)
    p = Peca('estante')
    for x in (-0.55, 0.55): p.caixa('Madeira', (x, 0, 1.0), (0.05, 0.35, 2.0))
    for z in (0.05, 0.5, 0.95, 1.4, 1.95):
        p.caixa('Tabua', (0, 0, z), (1.1, 0.33, 0.03))
        if z < 1.9:
            x = -0.48
            while x < 0.45:
                w = rnd.uniform(0.03, 0.07); hh = rnd.uniform(0.18, 0.3)
                if rnd.random() < 0.75:
                    p.caixa('Tecido' if rnd.random() < 0.5 else 'Escuro', (x + w / 2, 0, z + 0.015 + hh / 2), (w, 0.22, hh), roty(rnd.uniform(-0.15, 0.15)))
                x += w + 0.01
    p.salvar()


def banheira():
    p = Peca('banheira')
    L, W, H = 1.6, 0.75, 0.6
    p.caixa('Esmalte', (0, 0, 0.2), (L - 0.1, W - 0.1, 0.05))
    p.caixa('Esmalte', (0, -W / 2 + 0.04, 0.4), (L, 0.08, H - 0.2)); p.caixa('Esmalte', (0, W / 2 - 0.04, 0.4), (L, 0.08, H - 0.2))
    p.caixa('Esmalte', (-L / 2 + 0.04, 0, 0.4), (0.08, W, H - 0.2)); p.caixa('Esmalte', (L / 2 - 0.04, 0, 0.4), (0.08, W, H - 0.2))
    p.caixa('Agua', (0, 0, 0.38), (L - 0.16, W - 0.16, 0.02))               # água parada e escura
    for x in (-L / 2 + 0.15, L / 2 - 0.15):
        for y in (-W / 2 + 0.12, W / 2 - 0.12): p.cilindro('Ferro', (x, y, 0.0), 0.05, 0.03, 0.18, 6)
    p.salvar()


def pia():
    p = Peca('pia')
    p.caixa('Madeira', (0, 0, 0.42), (0.8, 0.5, 0.84))
    p.caixa('Esmalte', (0, 0, 0.88), (0.6, 0.4, 0.08))
    p.caixa('Madeira', (0, 0.22, 1.55), (0.62, 0.04, 0.8)); p.caixa('Vidro', (0, 0.19, 1.55), (0.5, 0.02, 0.66))   # espelho
    p.salvar()


def escada(nome='escada_porao', degraus=11, alt=3.5, comp=5.0):
    """Escada que DESCE para o porão ao longo de -Y (frente), de z=0 até z=-alt."""
    p = Peca(nome)
    dz = alt / degraus; dy = comp / degraus
    for i in range(degraus):
        z = -dz * (i + 1); y = -dy * (i + 0.5)
        p.caixa('Tabua', (0, y, z + dz - 0.03), (1.3, dy + 0.02, 0.06))
        p.caixa('Madeira', (0, y + dy / 2 - 0.02, z + dz / 2), (1.3, 0.03, dz))
    for x in (-0.68, 0.68):
        p.viga('Madeira', (x, 0.1, 0.0), (x, -comp - 0.1, -alt), 0.08, 0.25)
    p.viga('Madeira', (0.7, 0.0, 0.95), (0.7, -comp, -alt + 0.95), 0.05, 0.06)    # corrimão
    for k in range(4):
        y = -comp * k / 3; z = -alt * k / 3
        p.viga('Madeira', (0.7, y, z), (0.7, y, z + 0.95), 0.05, 0.05)
    p.salvar()


def prato_caneca():
    p = Peca('prato_caneca')
    p.cilindro('Esmalte', (0, 0, 0), 0.13, 0.15, 0.02, 12)
    p.cilindro('Ferro', (0.3, 0.05, 0), 0.05, 0.055, 0.11, 10)
    p.salvar()


if __name__ == '__main__':
    os.makedirs(vp.SAIDA, exist_ok=True)
    for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
    sofa(); mesa(); mesa('mesa_centro', 1.3, 0.7, 0.45); cadeira(); lareira(); quadro(); quadro('quadro_b', 0.5, 0.7)
    cranio_cervo(); tapete(); teia('teia', 1.1, 0.9, 1); teia('teia_b', 0.7, 1.2, 2); lampiao_teto(); lanterna_mesa()
    janela_tabuas(); janela_tabuas('janela_tabuas_b', 0.9, 1.1, 2); porta(); cama(); armario(); estante()
    banheira(); pia(); escada(); prato_caneca()
