"""Sussurros da cabana (pedido do autor após o Prompt 7.3): frases ditas pelo Kokoro e transformadas em sussurro.

A voz é trocada por sopro (vocoder de ruído: o som das palavras fica, o tom da voz some), com eco, um pouco
de voz grave por baixo e às vezes tocada ao contrário. Resultado: assets/audio/sfx/sussurro_N.ogg.
Uso: <python com kokoro-onnx> tools/audio/gerar_sussurros.py  (modelos em $KOKORO_DIR, como em gerar_vozes.py)
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import gerar_sons as g
from scipy import signal

FRASES = [
    ("Saia daqui...", "pf_dora", 0.75, False),
    ("Ela sabe que você está aqui.", "pm_santa", 0.8, False),
    ("Não olhe para trás.", "pf_dora", 0.8, False),
    ("Fique com a gente...", "pm_alex", 0.75, False),
    ("Ela está com fome.", "pf_dora", 0.78, False),
    ("Ajude-nos...", "pm_santa", 0.7, False),
    ("Venha para o porão.", "pf_dora", 0.75, True),    # ao contrário: soa como língua estranha
    ("Você não vai sair.", "pm_alex", 0.8, True),
]


def para_sussurro(x, sr):
    """Vocoder de ruído: 18 faixas; a força de cada faixa da fala controla a mesma faixa de um chiado."""
    if sr != g.SR: x = signal.resample_poly(x, g.SR, sr)
    x = x / (np.max(np.abs(x)) + 1e-9)
    bordas = np.geomspace(180, 7500, 19); chiado = g.ruido(len(x) / g.SR + 0.01)[:len(x)]; out = np.zeros(len(x))
    for a, b in zip(bordas[:-1], bordas[1:]):
        faixa = g.filtro(x, 'band', [a, b], 3)
        envl = g.filtro(np.abs(faixa), 'low', 40)
        out += g.filtro(chiado, 'band', [a, b], 3) * envl * (1.6 if a > 1500 else 1.0)
    grave = g.filtro(x, 'low', 300) * 0.12   # resto da voz bem grave, quase só sentida
    return out + grave


def main():
    from kokoro_onnx import Kokoro
    pasta = os.environ.get('KOKORO_DIR', '')
    k = Kokoro(os.path.join(pasta, 'kokoro-v1.0.onnx'), os.path.join(pasta, 'voices-v1.0.bin'))
    print('sussurros:')
    for i, (txt, voz, vel, inverso) in enumerate(FRASES):
        a, sr = k.create(txt, voice=voz, speed=vel, lang='pt-br')
        s = para_sussurro(np.asarray(a, dtype=float), sr)
        if inverso: s = s[::-1]
        s = np.concatenate([np.zeros(int(0.15 * g.SR)), s, np.zeros(int(1.8 * g.SR))])
        s = g.mono(g.reverb(s, 2.4, 0.45, 5000))
        n = len(s); s *= np.clip(np.arange(n) / (0.05 * g.SR), 0, 1) * np.clip((n - np.arange(n)) / (0.6 * g.SR), 0, 1)
        g.salvar(g.norm(s, 0.75), 'sfx', 'sussurro_%d' % i)


if __name__ == '__main__':
    main()
