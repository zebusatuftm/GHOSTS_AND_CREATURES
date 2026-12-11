"""Ambiente da taverna (vilarejo explorável): murmúrio de gente conversando, lareira crepitando, canecas e risadas.

O murmúrio é feito com as próprias falas dos moradores (assets/audio/vozes, geradas pelo projeto com Kokoro, CC0):
várias falas sobrepostas, abafadas e com eco, para não se entender nenhuma palavra.
Uso: python tools/audio/gerar_taverna.py   (numpy, scipy, soundfile e ffmpeg). Semente fixa.
Fica separado do gerar_sons.py para não mudar a sequência aleatória (e os sons) de lá.
"""
import glob, os, subprocess, sys
import numpy as np
import soundfile as sf
sys.path.insert(0, os.path.dirname(__file__))
import gerar_sons as g

g.rng = np.random.default_rng(31)
rng = g.rng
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


def main():
    print('ambiente da taverna:')
    x = murmurio() * 0.9
    x += g.crepitar(D) * 0.5   # lareira
    for k in range(14): g.mix(x, caneca(), rng.uniform(0.5, D - 1))
    for k in range(5): g.mix(x, risada(), rng.uniform(1, D - 2))
    for k in range(3): g.mix(x, g.rangido(1.6) * 0.12, rng.uniform(2, D - 3))   # tábuas do chão
    g.salvar(g.laco(g.norm(g.estereo(x, 0.4), 0.45)), 'ambiente', 'taverna')


if __name__ == '__main__':
    main()
