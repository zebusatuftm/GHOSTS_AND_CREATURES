"""Ambientes dos interiores do vilarejo explorável.
Taverna: murmúrio de gente conversando, lareira crepitando, canecas e risadas.
Igreja (dia): órgão e coro distantes num salão de pedra com muito eco. Igreja (noite): silêncio pesado, vento nos
vitrais, rangidos, o órgão desafinado e sussurros.
Casas: lareira crepitando, vento abafado lá fora, tábuas rangendo (de noite: mais vento, coruja abafada).

O murmúrio é feito com as próprias falas dos moradores (assets/audio/vozes, geradas pelo projeto com Kokoro, CC0):
várias falas sobrepostas, abafadas e com eco, para não se entender nenhuma palavra.
Uso: python tools/audio/gerar_interiores.py   (numpy, scipy, soundfile e ffmpeg). Semente fixa.
Fica separado do gerar_sons.py para não mudar a sequência aleatória (e os sons) de lá.
"""
import glob, os, subprocess, sys
import numpy as np
import soundfile as sf
sys.path.insert(0, os.path.dirname(__file__))
import gerar_sons as g

rng = None


def semente(n):   # cada ambiente com sua semente (gerar um não muda o outro)
    global rng
    g.rng = np.random.default_rng(n); rng = g.rng
SR = g.SR
D = 40.0


def carregar(caminho):
    tmp = os.path.join(g.RAIZ, 'assets', 'audio', '_voz.wav')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', caminho, '-ac', '1', '-ar', str(SR), tmp], check=True)
    x, _ = sf.read(tmp); os.remove(tmp)
    return x


def murmurio():
    vozes = sorted(f for f in glob.glob(os.path.join(g.RAIZ, 'assets', 'audio', 'vozes', '*.ogg')))
    x = np.zeros(int(D * SR))
    escolhidas = rng.choice(len(vozes), size=min(34, len(vozes)), replace=False)
    for i in escolhidas:
        v = carregar(vozes[i])
        v = v[: int(min(len(v), 6.0 * SR))] * g.env(min(len(v), int(6.0 * SR)), 0.2, 0.6)
        vel = rng.uniform(0.9, 1.1)   # muda um pouco o tom: vozes diferentes
        v = np.interp(np.arange(0, len(v), vel), np.arange(len(v)), v)
        v = g.filtro(v, 'low', 900)   # abafado: escuta-se o tom das vozes, não as palavras
        em = rng.uniform(0, D - len(v) / SR - 0.1)
        g.mix(x, v * rng.uniform(0.25, 0.5), em)
    return g.mono(g.reverb(x, 1.2, 0.45, 2500))


def caneca():
    d = 0.25; t = g.t_(d); f = rng.uniform(1100, 1800)
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.7 * t)) * g.env(len(t), 0.001, 0.06) * 0.12 \
        + g.filtro(g.ruido(d), 'band', [300, 1200]) * g.env(len(t), 0.001, 0.03) * 0.25


def risada():
    # "ha-ha-ha" grave: pulsos de vogal abafada
    x = np.zeros(int(1.4 * SR)); f0 = rng.uniform(110, 170)
    for k in range(rng.integers(3, 6)):
        d = 0.16; t = g.t_(d)
        s = sum(np.sin(2 * np.pi * f0 * h * t) / h for h in range(1, 8)) * g.env(len(t), 0.01, 0.12)
        g.mix(x, g.filtro(s, 'band', [250, 1100]) * 0.18, k * 0.2)
    return x


def taverna():
    semente(31)
    print('ambiente da taverna:')
    x = murmurio() * 0.9
    x += g.crepitar(D) * 0.5   # lareira
    for k in range(14): g.mix(x, caneca(), rng.uniform(0.5, D - 1))
    for k in range(5): g.mix(x, risada(), rng.uniform(1, D - 2))
    for k in range(3): g.mix(x, g.rangido(1.6) * 0.12, rng.uniform(2, D - 3))   # tábuas do chão
    g.salvar(g.laco(g.norm(g.estereo(x, 0.4), 0.45)), 'ambiente', 'taverna')


def orgao(notas, d, forca=1.0):
    """Órgão de tubos: soma de flautas (fundamental, oitava, quinta) com entrada lenta e leve trêmulo do ar."""
    t = g.t_(d); x = np.zeros_like(t)
    for n in notas:
        f = g.nota(n)
        for r, a in ((0.5, 0.35), (1.0, 1.0), (2.0, 0.45), (3.0, 0.2), (4.0, 0.12)):
            x += a * np.sin(2 * np.pi * f * r * t + rng.uniform(0, 6))
        x += 0.05 * g.filtro(g.ruido(d), 'band', [f * 0.9, f * 1.1])   # ar no tubo
    x *= 1 + 0.03 * np.sin(2 * np.pi * 5.2 * t)
    return x * g.adsr(len(x), 0.35, 0.2, 0.85, 0.9) * forca / (len(notas) * 2.2)


def coro(notas, d, vogal='a'):
    """Coro sem palavras ("aaah"/"ooh"): várias vozes em dente de serra com vibrato, passadas por formantes de vogal."""
    F = {'a': ((750, 1.0), (1150, 0.6), (2600, 0.25)), 'o': ((450, 1.0), (800, 0.5), (2600, 0.15))}[vogal]
    t = g.t_(d); x = np.zeros_like(t)
    for n in notas:
        for v in range(4):
            vib = 1 + 0.006 * np.sin(2 * np.pi * rng.uniform(4.5, 6.0) * t + rng.uniform(0, 6))
            fase = np.cumsum(g.nota(n) * (1 + rng.uniform(-0.004, 0.004)) * vib) / SR
            x += 2 * (fase % 1) - 1
    y = sum(g.filtro(x, 'band', [f * 0.85, f * 1.15]) * a for f, a in F)
    return y * g.adsr(len(y), d * 0.35, 0.2, 0.9, d * 0.4) / (len(notas) * 4)


def igreja():
    semente(41)
    print('ambiente da igreja (dia):')
    D2 = 48.0
    x = np.zeros(int(D2 * SR))
    # progressão lenta em ré menor (modal), cada acorde 6 s, coro e órgão se alternando
    acordes = [[50, 57, 62, 65], [48, 55, 60, 64], [46, 53, 58, 62], [45, 52, 57, 61], [50, 57, 62, 65], [43, 50, 55, 62],
               [45, 52, 57, 64], [50, 57, 62, 66]]
    for i, a in enumerate(acordes):
        g.mix(x, orgao(a, 7.0, 0.8), i * 6.0)
        g.mix(x, coro([n + 12 for n in a[1:]], 7.5, 'a' if i % 2 == 0 else 'o') * 0.9, i * 6.0 + 0.4)
    x = g.filtro(x, 'low', 2400)   # vem de longe
    x = g.mono(g.reverb(x, 4.5, 0.6, 2500)) * 0.7
    x += g.vento(D2, 0.25, 300) * 0.5
    for k in range(3): g.mix(x, g.rangido(1.6) * 0.06, rng.uniform(2, D2 - 3))
    g.salvar(g.laco(g.norm(g.estereo(x, 0.5), 0.42)), 'ambiente', 'igreja')


def igreja_noite():
    semente(43)
    print('ambiente da igreja (noite):')
    D2 = 44.0
    x = g.vento(D2, 0.9, 420) + g.zumbido(D2, 31, 160) * 0.7
    for k in range(4):   # órgão desafinado, notas soltas e graves
        n = [38, 39, 44, 37][k]
        o = orgao([n, n + 6.4], 6.0, 0.7)
        g.mix(x, g.mono(g.reverb(g.filtro(o, 'low', 900), 4.0, 0.7, 1500)) * 0.6, 3 + k * 10.0 + rng.uniform(0, 3))
    for k in range(5): g.mix(x, g.rangido(1.6) * 0.22, rng.uniform(2, D2 - 3))
    for k in range(4): g.mix(x, g.sussurro(2.6) * 0.14, rng.uniform(2, D2 - 4))
    g.salvar(g.laco(g.norm(g.estereo(x, 0.5), 0.5)), 'ambiente', 'igreja_noite')


def casa():
    semente(51)
    print('ambiente das casas (dia):')
    D2 = 40.0
    x = g.crepitar(D2) * 0.7 + g.filtro(g.vento(D2, 0.6, 500), 'low', 380) * 0.6   # lareira e o vento abafado lá fora
    for k in range(4): g.mix(x, g.rangido(1.6) * 0.1, rng.uniform(2, D2 - 3))
    for k in range(3): g.mix(x, g.filtro(g.passaros(4.0, 3), 'low', 1800) * 0.25, rng.uniform(1, D2 - 5))
    g.salvar(g.laco(g.norm(g.estereo(x, 0.3), 0.7)), 'ambiente', 'casa')


def casa_noite():
    semente(53)
    print('ambiente das casas (noite):')
    D2 = 40.0
    x = g.crepitar(D2) * 0.5 + g.filtro(g.vento(D2, 1.2, 450), 'low', 420) * 0.8
    for k in range(6): g.mix(x, g.rangido(1.6) * 0.18, rng.uniform(2, D2 - 3))
    for k in range(2): g.mix(x, g.filtro(g.coruja_pio(), 'low', 900) * 0.18, rng.uniform(2, D2 - 5))
    for k in range(2): g.mix(x, g.filtro(g.rajada(5.0), 'low', 500) * 0.3, rng.uniform(1, D2 - 7))
    g.salvar(g.laco(g.norm(g.estereo(x, 0.3), 0.45)), 'ambiente', 'casa_noite')


def main():
    alvo = sys.argv[1:] or ['taverna', 'igreja', 'igreja_noite', 'casa', 'casa_noite']
    for nome in alvo: globals()[nome]()


if __name__ == '__main__':
    main()
