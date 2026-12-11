"""Sons, ambientes e músicas do jogo (Prompt 7.3), todos gerados por síntese pelo projeto (CC0, sem arquivos de fora).

Uso: python tools/audio/gerar_sons.py        (precisa de numpy, scipy e soundfile)
Saída: assets/audio/sfx/*.ogg (efeitos), assets/audio/ambiente/*.ogg (laços de ambiente),
       assets/audio/musica/*.ogg (músicas em laço; o tema do menu/final é a música enviada pelo autor).
A semente é fixa: rodar de novo gera os mesmos sons.
"""
import os, subprocess
import numpy as np
import soundfile as sf
from scipy import signal

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SR = 44100
rng = np.random.default_rng(7)


# ------------------------------------------------------------------ BÁSICO
def t_(d): return np.arange(int(d * SR)) / SR
def ruido(d): return rng.standard_normal(int(d * SR))


def filtro(x, tipo, f, ordem=2):
    f = np.atleast_1d(f) / (SR / 2)
    f = np.clip(f, 1e-4, 0.999)
    sos = signal.butter(ordem, f if len(f) > 1 else f[0], btype=tipo, output='sos')
    return signal.sosfilt(sos, x, axis=0)


def env(n, ataque=0.005, queda=0.3, total=None):
    t = np.arange(n) / SR
    a = np.clip(t / max(ataque, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(t - ataque, 0) / max(queda, 1e-4))


def adsr(n, a, d, s, r):
    t = np.arange(n) / SR; dur = n / SR
    e = np.where(t < a, t / a, np.where(t < a + d, 1 - (1 - s) * (t - a) / d, s))
    return e * np.clip((dur - t) / r, 0, 1)


def norm(x, pico=0.85):
    m = np.max(np.abs(x)); return x * (pico / m) if m > 0 else x


def mix(base, x, em):
    i = int(em * SR); j = min(len(base), i + len(x))
    if j > i: base[i:j] += x[:j - i]
    return base


def reverb(x, tempo=1.5, molhado=0.3, brilho=4000):
    n = int(tempo * SR)
    ir = rng.standard_normal((n, 2)) * np.exp(-np.arange(n) / SR * 6.9 / tempo)[:, None]
    ir = filtro(ir, 'low', brilho)
    ir[:int(0.012 * SR)] = 0
    ir /= np.sqrt((ir ** 2).sum(axis=0))
    if x.ndim == 1: x = np.stack([x, x], 1)
    w = np.stack([signal.fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in range(2)], 1)
    return x * (1 - molhado) + w * molhado


def soma(*xs):
    """Soma sons de tamanhos diferentes (o mais curto é completado com silêncio)."""
    n = max(len(x) for x in xs); out = np.zeros(n)
    for x in xs: out[:len(x)] += x
    return out


def mono(x): return x.mean(axis=1) if x.ndim == 2 else x


def laco(x, cruz=2.0):
    """Laço sem emenda: o fim entra suave por cima do começo."""
    n = int(cruz * SR)
    corpo, cauda = x[:-n].copy(), x[-n:]
    f = np.linspace(0, 1, n)
    if x.ndim == 2: f = f[:, None]
    corpo[:n] = corpo[:n] * f + cauda * (1 - f)
    return corpo


def salvar(x, pasta, nome, q=3):
    d = os.path.join(RAIZ, 'assets', 'audio', pasta); os.makedirs(d, exist_ok=True)
    # WAV temporário + ffmpeg (o Vorbis do libsndfile trava com arquivos longos)
    tmp = os.path.join(d, '_tmp.wav'); sf.write(tmp, np.clip(x, -1, 1).astype(np.float32), SR, subtype='FLOAT')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp, '-c:a', 'libvorbis', '-q:a', str(q), os.path.join(d, nome + '.ogg')], check=True)
    os.remove(tmp)
    print('  %s/%s (%.1f s)' % (pasta, nome, len(x) / SR))


def nota(n):   # número MIDI -> Hz
    return 440.0 * 2 ** ((n - 69) / 12)


def serra(f, d, detune=0.0):
    t = t_(d); return 2 * ((t * f * (1 + detune)) % 1) - 1


def karplus(f, d, brilho=0.5):
    """Corda dedilhada (Karplus-Strong), calculada em blocos para ser rápida."""
    n = int(d * SR); p = max(3, int(SR / f)); out = np.zeros(n + p)
    out[:p] = rng.uniform(-1, 1, p); i = p; m = p - 1
    while i < n:
        j = min(i + m, n)
        a = out[i - p:j - p]; b = out[i - p + 1:j - p + 1]
        out[i:j] = brilho * (a + b) * 0.5 + (1 - brilho) * a * 0.996
        i = j
    return out[:n]


def sino(f, d, decaimento=3.0):
    t = t_(d); x = np.zeros_like(t)
    for r, a, dec in [(0.5, 0.6, 1.4), (1.0, 1.0, 1.0), (1.19, 0.5, 0.8), (1.5, 0.4, 0.6), (2.0, 0.35, 0.5),
                      (2.51, 0.25, 0.35), (3.0, 0.15, 0.3), (4.07, 0.1, 0.2)]:
        x += a * np.sin(2 * np.pi * f * r * t + rng.uniform(0, 6)) * np.exp(-t / (decaimento * dec))
    return x * np.clip(t / 0.002, 0, 1)


def pad(notas, d, corte=1200, det=0.006):
    x = np.zeros(int(d * SR))
    for n in notas:
        for k in (-1, 0, 1):
            x += serra(nota(n), d, det * k)
    x = filtro(x, 'low', corte)
    return x * adsr(len(x), d * 0.3, 0.1, 1.0, d * 0.3) / (3 * len(notas))


# ------------------------------------------------------------------ EFEITOS
def passo(material, k):
    d = 0.22
    if material == 'pedra':
        x = filtro(ruido(d), 'band', [900 + 200 * k, 4500]) * env(int(d * SR), 0.001, 0.025)
        x += 0.6 * filtro(ruido(d), 'low', 180) * env(int(d * SR), 0.002, 0.04)
    elif material == 'terra':
        x = filtro(ruido(d), 'band', [200, 1800 + 150 * k]) * env(int(d * SR), 0.004, 0.05)
        x += 0.25 * filtro(ruido(d), 'band', [2500, 6000]) * env(int(d * SR), 0.01, 0.06) * (rng.random(int(d * SR)) > 0.9)
    elif material == 'madeira':
        x = filtro(ruido(d), 'band', [150, 900]) * env(int(d * SR), 0.001, 0.05)
        t = t_(d); x += 0.8 * np.sin(2 * np.pi * (110 + 15 * k) * t) * env(len(t), 0.001, 0.06)
    else:   # areia
        x = filtro(ruido(d), 'band', [1500, 7000]) * env(int(d * SR), 0.015, 0.07)
    return norm(x, 0.7)


def whoosh(d=0.35, f0=500, f1=2500, forca=1.0):
    n = int(d * SR); x = ruido(d); out = np.zeros(n); bl = 512
    for i in range(0, n, bl):
        f = f0 + (f1 - f0) * (i / n)
        out[i:i + bl] = filtro(x[max(0, i - 2048):i + bl], 'band', [f * 0.6, f * 1.4])[-len(out[i:i + bl]):]
    e = np.sin(np.pi * np.linspace(0, 1, n)) ** 2
    return norm(out * e, 0.6 * forca)


def impacto(k, metal=False):
    d = 0.5; t = t_(d)
    x = 1.0 * np.sin(2 * np.pi * (90 - 30 * t) * t) * env(len(t), 0.001, 0.08)
    x += 0.8 * filtro(ruido(d), 'band', [600, 3500 + 400 * k]) * env(len(t), 0.001, 0.03)
    if metal:
        for f in (523 + 40 * k, 1310, 2240, 3170):
            x += 0.25 * np.sin(2 * np.pi * f * t) * env(len(t), 0.001, 0.18)
    return norm(x, 0.85)


def flecha():
    d = 0.5; t = t_(d)
    corda = karplus(196, d, 0.3) * env(len(t), 0.001, 0.12)
    return norm(soma(0.8 * corda, whoosh(d, 1500, 3500, 0.7)), 0.75)


def fogo(d=0.9):
    w = whoosh(d, 300, 1200, 1.0)
    crep = filtro(ruido(d) * (rng.random(int(d * SR)) > 0.985), 'high', 2000) * 0.8
    return norm(soma(w, crep[:len(w)] * np.linspace(1, 0.2, len(w))), 0.8)


def explosao():
    d = 1.4; t = t_(d)
    x = filtro(ruido(d), 'low', 400) * env(len(t), 0.003, 0.35) * 2.5
    x += np.sin(2 * np.pi * (60 - 25 * t) * t) * env(len(t), 0.002, 0.3)
    x += 0.4 * filtro(ruido(d), 'band', [1500, 5000]) * env(len(t), 0.001, 0.08)
    return norm(mono(reverb(x, 1.2, 0.25)), 0.9)


def magia(f0=440, f1=1320, d=0.9, brilho=1.0):
    t = t_(d); f = f0 * (f1 / f0) ** (t / d)
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(fase) + 0.5 * np.sin(2 * fase + np.sin(fase * 0.5)) + 0.3 * np.sin(3.01 * fase)
    x *= adsr(len(t), 0.05, 0.2, 0.6, 0.4)
    x += brilho * 0.15 * filtro(ruido(d), 'high', 5000) * adsr(len(t), 0.1, 0.2, 0.5, 0.4)
    return norm(mono(reverb(x, 1.5, 0.35, 6000)), 0.65)


def rugido(f=70, d=1.4, k=0):
    t = t_(d)
    vib = 1 + 0.08 * np.sin(2 * np.pi * (6 + k) * t) + 0.05 * rng.standard_normal(len(t)).cumsum() / np.sqrt(len(t)) * 3
    fase = 2 * np.pi * np.cumsum(f * vib) / SR
    x = signal.sawtooth(fase) + 0.6 * filtro(ruido(d), 'low', 600)
    x *= (1 + 0.7 * np.sin(2 * np.pi * 23 * t))   # rouco
    x = filtro(x, 'band', [80, 1400]) + 0.6 * filtro(x, 'band', [500, 900])
    return norm(x * adsr(len(t), 0.15, 0.3, 0.7, 0.5), 0.85)


def sussurro(d=2.2):
    t = t_(d); x = ruido(d); out = np.zeros_like(x); bl = 1024
    for i in range(0, len(x), bl):
        f = 1000 + 500 * np.sin(2 * np.pi * 0.7 * i / SR) + 250 * np.sin(2 * np.pi * 2.3 * i / SR)
        out[i:i + bl] = filtro(x[max(0, i - 4096):i + bl], 'band', [f * 0.8, f * 1.25])[-len(out[i:i + bl]):]
    tom = 0.3 * np.sin(2 * np.pi * (330 + 30 * np.sin(2 * np.pi * 0.4 * t)) * t)
    return norm(mono(reverb((out + tom) * adsr(len(t), 0.4, 0.3, 0.8, 0.8), 2.5, 0.5)), 0.6)


def porta_bate():
    d = 1.2; t = t_(d)
    x = np.sin(2 * np.pi * (75 - 20 * t) * t) * env(len(t), 0.001, 0.12) * 1.5
    x += filtro(ruido(d), 'band', [200, 2000]) * env(len(t), 0.001, 0.05)
    x += 0.3 * filtro(ruido(d), 'band', [2000, 5000]) * env(len(t), 0.03, 0.08) * (rng.random(len(t)) > 0.97)
    return norm(mono(reverb(x, 1.0, 0.3, 3000)), 0.95)


def rangido(d=1.6):
    t = t_(d); f = 180 + 120 * np.sin(2 * np.pi * 0.6 * t) + 30 * np.sin(2 * np.pi * 3.1 * t)
    pulsos = (np.sin(2 * np.pi * np.cumsum(f) / SR) > 0.97).astype(float)
    x = filtro(pulsos, 'band', [300, 2500]) * adsr(len(t), 0.2, 0.2, 0.7, 0.4)
    return norm(x, 0.6)


def estalo_raizes():
    d = 1.0; t = t_(d); x = np.zeros(len(t))
    for k in range(9):
        em = rng.uniform(0, 0.6); s = filtro(ruido(0.08), 'band', [300, 3000]) * env(int(0.08 * SR), 0.001, 0.012)
        mix(x, s * rng.uniform(0.5, 1), em)
    x += 0.5 * filtro(ruido(d), 'low', 200) * adsr(len(t), 0.05, 0.2, 0.5, 0.4)
    return norm(x, 0.8)


def lancas():
    d = 0.8; t = t_(d)
    x = filtro(ruido(d), 'band', [2500, 7000]) * adsr(len(t), 0.02, 0.1, 0.5, 0.3)
    for f in (880, 1640, 2610):
        x += 0.3 * np.sin(2 * np.pi * f * t) * env(len(t), 0.15, 0.3)
    return norm(x, 0.7)


def pocao():
    d = 0.9; x = np.zeros(int(d * SR))
    for k in range(6):
        f = rng.uniform(250, 600); dd = 0.07; tt = t_(dd)
        b = np.sin(2 * np.pi * f * (1 + 2.5 * tt) * tt) * env(len(tt), 0.002, 0.02)
        mix(x, b, 0.05 + k * 0.12 + rng.uniform(0, 0.04))
    x = soma(x, 0.5 * magia(600, 1200, 0.9, 0.5))
    return norm(x, 0.7)


def clique(f=1800, d=0.06):
    t = t_(d); return norm(np.sin(2 * np.pi * f * t) * env(len(t), 0.0005, 0.008) + 0.3 * filtro(ruido(d), 'high', 3000) * env(len(t), 0.0005, 0.004), 0.5)


def arpejo(notas, passo_s=0.09, d=1.4):
    x = np.zeros(int(d * SR))
    for i, n in enumerate(notas):
        s = sino(nota(n), d - i * passo_s, 0.6) * 0.5
        mix(x, s, i * passo_s)
    return norm(mono(reverb(x, 1.4, 0.3, 7000)), 0.55)


def sino_igreja():
    d = 6.0; x = sino(nota(45), d, 2.6) + 0.5 * sino(nota(57), d, 1.8)
    return norm(mono(reverb(x, 2.5, 0.35, 5000)), 0.9)


def escudo():
    return norm(soma(magia(220, 330, 1.0, 0.3), 0.6 * impacto(1, True)), 0.75)


def grito(k=0, d=2.4):
    """Grito humano distante (mulher), feito por formantes: tom alto que oscila e falha, rouco e com eco."""
    t = t_(d); f0 = [780, 920, 650][k % 3]
    curva = f0 * (0.75 + 0.35 * np.clip(t / 0.25, 0, 1) - 0.25 * np.clip((t - d * 0.55) / (d * 0.45), 0, 1) ** 1.5)
    jitter = filtro(ruido(d), 'low', 9) * 0.06 + 0.02 * np.sin(2 * np.pi * 6.5 * t)
    f = curva * (1 + jitter)
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = signal.sawtooth(fase) + 0.45 * signal.sawtooth(fase * 0.5)      # sub-harmônico = voz rasgada
    x = x * (1 + 0.5 * (filtro(ruido(d), 'low', 60) > 0.3)) + 0.5 * filtro(ruido(d), 'band', [1500, 6000])
    v = [(900, 1300), (1300, 1800), (2600, 3300)] if k != 1 else [(700, 1100), (1100, 1600), (2400, 3000)]
    y = sum(filtro(x, 'band', list(b), 2) * a for b, a in zip(v, (1.0, 0.8, 0.45)))
    y = np.tanh(y * 3.0) * adsr(len(t), 0.06, 0.2, 0.85, d * 0.4)
    y = np.concatenate([y, np.zeros(int(2.5 * SR))])
    y = filtro(filtro(y, 'low', 5000), 'high', 380)   # tira o ronco grave que a distorção cria
    return norm(mono(reverb(y, 3.2, 0.55, 3500)), 0.8)


def corvo(n=None):
    """Grasnado de corvo: 2 a 4 "cróc" ásperos e nasais."""
    n = n or int(rng.integers(2, 5)); x = np.zeros(int((n * 0.55 + 1.5) * SR))
    for k in range(n):
        d = rng.uniform(0.22, 0.32); t = t_(d); f = rng.uniform(520, 640) * (1 + 0.25 * np.sin(np.pi * t / d)) * 0.9
        fase = 2 * np.pi * np.cumsum(f) / SR
        c = signal.sawtooth(fase) * (1 + 0.8 * np.sin(2 * np.pi * 55 * t)) + 0.6 * filtro(ruido(d), 'band', [800, 3000])
        c = filtro(c, 'band', [900, 1600], 2) + 0.6 * filtro(c, 'band', [1800, 2600], 2)
        mix(x, np.tanh(c * 2.5) * adsr(len(t), 0.015, 0.05, 0.8, 0.07), 0.05 + k * rng.uniform(0.42, 0.6))
    return norm(mono(reverb(x, 2.0, 0.35, 4000)), 0.7)


def coruja_pio():
    """Coruja: "hu... hu-hu... huuu" grave e soprado."""
    x = np.zeros(int(3.6 * SR))
    for em, d, f in ((0.05, 0.32, 395), (0.75, 0.16, 400), (0.95, 0.16, 400), (1.25, 0.6, 385)):
        t = t_(d); fr = f * (1 + 0.04 * np.sin(np.pi * t / d)) - 25 * (t / d)
        c = np.sin(2 * np.pi * np.cumsum(fr) / SR) + 0.25 * np.sin(4 * np.pi * np.cumsum(fr) / SR)
        c += 0.25 * filtro(ruido(d), 'band', [300, 700])
        mix(x, c * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5, em)
    return norm(mono(reverb(x, 2.5, 0.45, 2500)), 0.65)


def rajada(d=5.0):
    """Rajada de vento: sobe, assobia entre os galhos e passa."""
    t = t_(d); e = np.sin(np.pi * t / d) ** 2
    x = ruido(d); f = 350 + 900 * e
    out = np.zeros(len(t)); bl = 2048
    for i in range(0, len(t), bl):
        out[i:i + bl] = filtro(x[max(0, i - 8192):i + bl], 'band', [f[i] * 0.5, f[i] * 1.6])[-len(out[i:i + bl]):]
    assobio = np.sin(2 * np.pi * np.cumsum(700 + 500 * e + 60 * np.sin(2 * np.pi * 0.9 * t)) / SR) * 0.06 * e ** 2
    return norm(mono(reverb((out * e + assobio), 1.5, 0.3, 4000)), 0.7)


def grito_aviso():
    return norm(magia(200, 900, 0.7, 0.2), 0.6)


def efeitos():
    print('efeitos:')
    for m in ('pedra', 'terra', 'madeira', 'areia'):
        for k in range(4): salvar(passo(m, k), 'sfx', 'passo_%s_%d' % (m, k))
    for k in range(3): salvar(whoosh(0.3 + 0.05 * k, 600 + 100 * k, 2800), 'sfx', 'golpe_ar_%d' % k)
    for k in range(3): salvar(impacto(k), 'sfx', 'acerto_%d' % k)
    for k in range(2): salvar(impacto(k, True), 'sfx', 'acerto_metal_%d' % k)
    salvar(whoosh(0.5, 300, 1200, 0.8), 'sfx', 'esquiva')
    salvar(flecha(), 'sfx', 'flecha')
    salvar(whoosh(0.25, 2000, 5000, 0.6), 'sfx', 'faca')
    salvar(fogo(), 'sfx', 'bola_fogo')
    salvar(explosao(), 'sfx', 'explosao')
    salvar(magia(660, 1980, 0.8), 'sfx', 'raio_luz')
    salvar(magia(330, 990, 1.2), 'sfx', 'poder')
    salvar(escudo(), 'sfx', 'escudo')
    salvar(pocao(), 'sfx', 'pocao')
    salvar(soma(impacto(0) * 0.8, whoosh(0.5, 200, 500, 0.4)), 'sfx', 'dano_heroi')
    salvar(clique(1400), 'sfx', 'lanterna')
    salvar(clique(2200, 0.04), 'sfx', 'ui_clique')
    salvar(arpejo([72, 76, 79, 84]), 'sfx', 'missao')
    salvar(arpejo([64, 60, 57], 0.12), 'sfx', 'aviso')
    for k in range(3): salvar(rugido(60 + 25 * k, 1.3, k), 'sfx', 'rugido_%d' % k)
    salvar(rugido(38, 2.2, 1), 'sfx', 'rugido_chefe')
    salvar(norm(rugido(90, 1.6, 2) * np.linspace(1, 0, int(1.6 * SR)) ** 0.5, 0.7), 'sfx', 'morte_criatura')
    salvar(sussurro(), 'sfx', 'fantasma')
    salvar(grito_aviso(), 'sfx', 'conjuro')
    salvar(magia(800, 300, 0.7, 0.4), 'sfx', 'feitico')
    salvar(porta_bate(), 'sfx', 'porta_bate')
    salvar(rangido(), 'sfx', 'rangido')
    salvar(estalo_raizes(), 'sfx', 'raizes')
    salvar(lancas(), 'sfx', 'lancas')
    salvar(sino_igreja(), 'sfx', 'sino')
    for k in range(3): salvar(grito(k, [2.4, 1.8, 3.0][k]), 'sfx', 'grito_%d' % k)
    for k in range(3): salvar(corvo(), 'sfx', 'corvo_%d' % k)
    for k in range(2): salvar(coruja_pio(), 'sfx', 'coruja_%d' % k)
    for k in range(3): salvar(rajada([4.5, 6.0, 5.2][k]), 'sfx', 'rajada_%d' % k)
    salvar(norm(mono(reverb(filtro(ruido(1.5), 'low', 300) * adsr(int(1.5 * SR), 0.3, 0.3, 0.6, 0.6), 2.0, 0.4)), 0.8), 'sfx', 'fumaca')


# ------------------------------------------------------------------ AMBIENTES (laços)
def vento(d, forca=1.0, corte=600):
    x = ruido(d)
    lfo = 0.6 + 0.4 * np.sin(2 * np.pi * 0.07 * t_(d) + rng.uniform(0, 6)) + 0.2 * np.sin(2 * np.pi * 0.19 * t_(d))
    return filtro(x, 'band', [120, corte]) * lfo * 0.35 * forca


def passaros(d, n=14):
    x = np.zeros(int(d * SR))
    for _ in range(n):
        em = rng.uniform(0, d - 1.5); f = rng.uniform(2500, 4500)
        for k in range(rng.integers(2, 5)):
            dd = rng.uniform(0.06, 0.14); tt = t_(dd)
            fr = f * (1 + 0.25 * np.sin(np.pi * tt / dd)) * rng.uniform(0.9, 1.1)
            c = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.sin(np.pi * tt / dd) ** 2 * 0.12
            mix(x, c, em + k * rng.uniform(0.12, 0.2))
    return x


def grilos(d, dens=1.0):
    t = t_(d); x = np.zeros(len(t))
    for k in range(3):
        f = rng.uniform(4200, 5200); taxa = rng.uniform(14, 20)
        trem = (np.sin(2 * np.pi * taxa * t) > 0.3) * (np.sin(2 * np.pi * rng.uniform(0.3, 0.6) * t + k) > -0.2)
        x += np.sin(2 * np.pi * f * t) * trem * 0.025 * dens
    return filtro(x, 'band', [3000, 7000])


def coruja(d, n=3):
    x = np.zeros(int(d * SR))
    for _ in range(n):
        em = rng.uniform(1, d - 3)
        for k, dd in enumerate((0.35, 0.25, 0.55)):
            tt = t_(dd); f = 380 - 40 * (tt / dd)
            c = np.sin(2 * np.pi * np.cumsum(f * np.ones_like(tt)) / SR) * np.sin(np.pi * tt / dd) * 0.08
            mix(x, c, em + k * 0.45)
    return x


def gotas(d, n=10, eco=True):
    x = np.zeros(int(d * SR))
    for _ in range(n):
        dd = 0.12; tt = t_(dd); f = rng.uniform(900, 1700)
        mix(x, np.sin(2 * np.pi * f * (1 + 3 * tt) * tt) * env(len(tt), 0.001, 0.02) * 0.15, rng.uniform(0, d - 1))
    return mono(reverb(x, 3.0, 0.6, 3000)) if eco else x


def crepitar(d):
    x = filtro(ruido(d) * (rng.random(int(d * SR)) > 0.993), 'band', [1500, 6000]) * 0.5
    return x + filtro(ruido(d), 'low', 250) * 0.08


def zumbido(d, base=36, corte=200):
    t = t_(d)
    x = sum(np.sin(2 * np.pi * nota(base + i) * t * (1 + 0.002 * np.sin(2 * np.pi * 0.05 * t))) * a for i, a in ((0, 0.5), (7, 0.25), (12, 0.2), (1, 0.08)))
    return filtro(x, 'low', corte) * 0.25


def estereo(x, larg=0.3):
    atraso = int(0.011 * SR); y = np.roll(x, atraso)
    return np.stack([x * (1 - larg) + y * larg, y * (1 - larg) + x * larg], 1)


def ambientes():
    print('ambientes:')
    D = 42.0
    lista = {
        'vilarejo_dia': lambda: vento(D, 0.6) + passaros(D, 16),
        'vilarejo_entardecer': lambda: vento(D, 0.8) + passaros(D, 5) + grilos(D, 0.5),
        'vilarejo_noite': lambda: vento(D, 0.9, 500) + grilos(D, 1.0) + coruja(D, 2),
        'vilarejo_maldicao': lambda: vento(D, 1.3, 450) + zumbido(D, 33) + coruja(D, 1),
        'floresta': lambda: vento(D, 1.8, 1100) + grilos(D, 0.6) + coruja(D, 3),
        'cabana': lambda: vento(D, 0.5, 350) + gotas(D, 8) + zumbido(D, 31, 150) * 0.6,
        'piramide_fora': lambda: vento(D, 1.8, 1500) + crepitar(D) * 0.6,
        'tumulo': lambda: zumbido(D, 29, 180) + gotas(D, 14) + vento(D, 0.3, 250),
    }
    for nome, f in lista.items():
        x = f()
        if nome == 'floresta':   # galhos rangendo de vez em quando
            for k in range(4): mix(x, rangido(1.6) * 0.25, rng.uniform(2, D - 3))
            for k in range(3): mix(x, rajada(rng.uniform(4.5, 6.5)) * 0.35, rng.uniform(1, D - 8))
            for k in range(2): mix(x, corvo() * 0.12, rng.uniform(2, D - 4))
            for k in range(2): mix(x, coruja_pio() * 0.15, rng.uniform(2, D - 5))
        if nome == 'cabana':
            for k in range(5): mix(x, rangido(1.6) * 0.3, rng.uniform(2, D - 3))
            for k in range(4): mix(x, sussurro(2.6) * 0.18, rng.uniform(2, D - 4))   # vozes no fundo
        salvar(laco(norm(estereo(x), 0.5)), 'ambiente', nome)


# ------------------------------------------------------------------ MÚSICAS (laços)
def tambor(f=70, d=0.8, forca=1.0):
    t = t_(d); x = np.sin(2 * np.pi * (f * (1 + 1.5 * np.exp(-t * 30))) * t) * env(len(t), 0.001, 0.25)
    return (x + 0.3 * filtro(ruido(d), 'band', [100, 1500]) * env(len(t), 0.001, 0.04)) * forca


def flauta(f, d, forca=0.12):
    """Flauta doce: tom puro com sopro no ataque e vibrato que chega devagar."""
    t = t_(d); vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.35, 0, 1)
    fase = 2 * np.pi * np.cumsum(f * vib) / SR
    x = np.sin(fase) + 0.18 * np.sin(2 * fase) + 0.08 * np.sin(3 * fase)
    x += 0.5 * filtro(ruido(d), 'band', [f, f * 3]) * env(len(t), 0.005, 0.05) + 0.04 * filtro(ruido(d), 'band', [f * 0.9, f * 1.1])
    return x * adsr(len(t), 0.03, 0.08, 0.8, min(0.12, d * 0.3)) * forca


def rabeca(f, d, forca=0.06):
    """Viela/sanfona: corda friccionada (serra filtrada) com o "zumbido" do arco."""
    t = t_(d); fase = 2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 5.8 * t))) / SR
    x = signal.sawtooth(fase) * (1 + 0.15 * np.sin(2 * np.pi * 31 * t))
    x = filtro(x, 'band', [f * 0.8, 3500]) + 0.5 * filtro(x, 'band', [900, 1500])
    return x * adsr(len(t), 0.05, 0.1, 0.85, min(0.15, d * 0.3)) * forca


def pandeiro(forca=1.0, guizo=False):
    d = 0.5; t = t_(d)
    x = np.sin(2 * np.pi * (95 * (1 + 0.6 * np.exp(-t * 40))) * t) * env(len(t), 0.001, 0.12)
    x += 0.25 * filtro(ruido(d), 'band', [200, 1200]) * env(len(t), 0.001, 0.03)
    if guizo: x += 0.35 * filtro(ruido(d), 'band', [6000, 12000]) * env(len(t), 0.002, 0.1) * (1 + np.sin(2 * np.pi * 38 * t))
    return x * forca


def musica_vilarejo():
    # dança medieval em ré dórico, compasso 6/8 (forma AABB): flauta doce, alaúde, viela com bordão e pandeiro
    oit = 0.25; comp = 6 * oit
    A = [[(74, 2), (72, 1), (69, 2), (67, 1)], [(69, 2), (65, 1), (62, 3)], [(64, 2), (65, 1), (67, 2), (69, 1)], [(72, 3), (69, 3)],
         [(74, 2), (72, 1), (69, 2), (67, 1)], [(69, 2), (72, 1), (74, 2), (76, 1)], [(77, 2), (76, 1), (74, 2), (72, 1)], [(74, 6)]]
    B = [[(77, 2), (76, 1), (74, 3)], [(72, 2), (74, 1), (69, 3)], [(72, 2), (71, 1), (69, 2), (67, 1)], [(65, 3), (64, 3)],
         [(62, 2), (65, 1), (69, 2), (74, 1)], [(72, 2), (69, 1), (67, 3)], [(65, 2), (64, 1), (65, 2), (67, 1)], [(62, 6)]]
    acA = ['Dm', 'Dm', 'C', 'F', 'Dm', 'Am', 'F', 'Dm']; acB = ['Dm', 'Am', 'C', 'F', 'Dm', 'C', 'C', 'Dm']
    ACORDES = {'Dm': [50, 57, 62, 65], 'C': [48, 55, 60, 64], 'F': [53, 57, 60, 65], 'Am': [45, 52, 57, 60]}
    compassos = [(m, a, r) for parte, acs in ((A, acA), (B, acB)) for r in (0, 1) for m, a in zip(parte, acs)]
    D = comp * len(compassos) + 3; x = np.zeros(int(D * SR))
    # bordão da viela (ré + lá) o tempo todo, com o "trompete" do arco marcando o tempo
    dr = rabeca(nota(38), D - 2, 0.05) + rabeca(nota(45), D - 2, 0.035)
    mix(x, dr, 0)
    for c, (mel, ac, rep_) in enumerate(compassos):
        em0 = c * comp
        # alaúde: arpejo em colcheias
        notas = ACORDES[ac]
        for k, n in enumerate([notas[0], notas[2], notas[3], notas[1] + 12, notas[3], notas[2]]):
            mix(x, karplus(nota(n), 1.2, 0.6) * (0.2 if k == 0 else 0.13) * env(int(1.2 * SR), 0.001, 0.5), em0 + k * oit)
        # pandeiro nos tempos 1 e 4 do 6/8, guizos no fim do compasso
        mix(x, pandeiro(0.55), em0); mix(x, pandeiro(0.35), em0 + 3 * oit)
        if c % 2 == 1: mix(x, pandeiro(0.2, True), em0 + 5 * oit)
        # melodia: flauta; na repetição, a viela toca junto uma oitava abaixo
        em = em0
        for n, dur in mel:
            mix(x, flauta(nota(n), dur * oit * 0.95 + 0.05), em)
            if rep_: mix(x, rabeca(nota(n - 12), dur * oit * 0.95 + 0.05, 0.045), em)
            em += dur * oit
    return laco(norm(reverb(x, 1.6, 0.22, 6000), 0.62), 2.5)


def musica_floresta():
    # sombria: zumbido grave, notas soltas de sino ao longe e sopro do vento
    D = 64.0; x = zumbido(D, 33, 220) * 1.5 + vento(D, 0.5, 400) * 0.5
    for n, em in [(69, 2), (68, 9), (64, 15), (72, 21), (71, 28), (65, 34), (64, 41), (69, 48), (63, 55)]:
        mix(x, sino(nota(n), 6, 1.6) * 0.18, em)
    for em in np.arange(0, D - 6, 8): mix(x, pad([45, 48, 52], 7.5, 500) * 1.2, em)
    return laco(norm(reverb(x, 3.0, 0.45, 3000), 0.55), 4.0)


def musica_cabana():
    # pesada: bordão grave distorcido, golpes lentos de tambor enorme, cordas dissonantes que crescem,
    # metal raspado e a caixinha de música desafinada por cima, longe
    D = 64.0; t = t_(D); x = np.zeros(len(t))
    sub = sum(serra(nota(n), D, dt) for n, dt in ((26, 0), (26, 0.004), (27, -0.003)))   # ré grave + mi bemol: atrito
    sub = np.tanh(filtro(sub, 'low', 140) * 2.5) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.05 * t))
    x += sub * 0.35
    for em in np.arange(0.5, D - 4, 4.0):   # golpe a cada 4 s, às vezes dobrado
        mix(x, tambor(42, 2.5, 1.2), em)
        if int(em) % 16 == 12: mix(x, tambor(48, 1.5, 0.7), em + 0.45)
    for em, notas in ((0, [50, 51, 56]), (16, [49, 50, 55, 61]), (32, [50, 51, 57]), (48, [46, 47, 52, 58])):
        y = pad(notas, 16.5, 1400, 0.01) * 2.2
        mix(x, y * np.linspace(0.3, 1.0, len(y)) ** 2, em)    # crescem até o golpe seguinte
    for em in (7.3, 23.1, 41.7, 57.0):   # metal raspado (arco em serrote)
        d = 3.5; tt = t_(d); f = 1180 + 60 * np.sin(2 * np.pi * 0.7 * tt)
        m = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.6 * np.sin(2 * np.pi * np.cumsum(f * 1.503) / SR)) * adsr(len(tt), 1.0, 0.5, 0.6, 1.2)
        mix(x, m * 0.06 * (1 + 0.5 * filtro(ruido(d), 'low', 12)), em)
    mel = [76, 79, 83, 81, 79, 76, 78, 74]
    for i, n in enumerate(mel * 3):   # caixinha de música, baixinha e longe
        em = 2 + i * 2.4 + rng.uniform(0, 0.1)
        if em > D - 4: break
        mix(x, sino(nota(n) * (1 + rng.uniform(-0.015, 0.015)), 2.5, 0.35) * 0.05, em)
    return laco(norm(reverb(x, 3.5, 0.45, 3500), 0.62), 3.0)


def musica_piramide():
    # escala "egípcia" (frígio dominante), tambor de mão e zumbido
    bpm = 84; b = 60 / bpm; D = 16 * 4 * b + 3; x = zumbido(D, 38, 260) * 1.3
    esc = [62, 63, 66, 67, 69, 70, 72, 74]
    for i in range(16 * 4):
        if i % 4 == 0: mix(x, tambor(75, 0.8, 0.7), i * b)
        if i % 8 == 3: mix(x, tambor(110, 0.5, 0.35), i * b + b / 2)
    for k in range(20):
        n = esc[int(abs(rng.normal(3, 2.2))) % len(esc)]; em = k * 2 * b * 1.6
        if em > D - 4: break
        tt = t_(2.4); f = nota(n)
        v = signal.sawtooth(2 * np.pi * f * tt * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * tt))) * adsr(len(tt), 0.1, 0.3, 0.5, 0.8)
        mix(x, filtro(v, 'low', 1800) * 0.09, em)
    return laco(norm(reverb(x, 2.0, 0.35), 0.6), 3.0)


def musica_chefe():
    # luta: tambores graves em ostinato e cordas baixas repetindo (ré menor)
    bpm = 132; b = 60 / bpm; comp = 4 * b; D = comp * 16 + 3; x = np.zeros(int(D * SR))
    baixo = [50, 50, 53, 50, 48, 48, 46, 45]
    for c in range(16):
        for k in range(8):
            em = c * comp + k * b / 2
            n = baixo[k] - 12 + (0 if c % 4 < 2 else 3 if c % 4 == 2 else -2)
            v = signal.sawtooth(2 * np.pi * nota(n) * t_(b / 2 + 0.05)) * adsr(int((b / 2 + 0.05) * SR), 0.005, 0.05, 0.7, 0.03)
            mix(x, filtro(v, 'low', 900) * 0.22, em)
        for k in (0, 1.5, 2, 3, 3.5):
            mix(x, tambor(55, 0.7, 1.0 if k in (0, 2) else 0.6), c * comp + k * b)
        if c % 2 == 1: mix(x, filtro(ruido(0.5), 'band', [3000, 9000]) * env(int(0.5 * SR), 0.001, 0.15) * 0.15, c * comp + 3 * b)
    for c in range(0, 16, 4):
        mix(x, pad([62, 65, 69] if c % 8 == 0 else [58, 62, 65], comp * 4 + 1, 1600) * 0.9, c * comp)
    return laco(norm(reverb(x, 1.6, 0.25), 0.7), 2.0)


def musicas():
    print('músicas:')
    salvar(musica_vilarejo(), 'musica', 'vilarejo')
    salvar(musica_floresta(), 'musica', 'floresta')
    salvar(musica_cabana(), 'musica', 'cabana')
    salvar(musica_piramide(), 'musica', 'piramide')
    salvar(musica_chefe(), 'musica', 'chefe')


if __name__ == '__main__':
    efeitos(); ambientes(); musicas()
