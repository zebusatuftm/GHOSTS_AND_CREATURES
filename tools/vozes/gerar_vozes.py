"""Dublagem local de todas as falas (Prompt 7.2) com o Kokoro (kokoro-onnx, roda só no processador).

Lê as falas direto do código do jogo (moradores, conversas, fada Lira, cenas de cinema, chefes e avisos da Lira),
escolhe a voz de cada personagem e grava assets/audio/vozes/<md5 do texto>.ogg + vozes.json (lista de falas).
No jogo, o Audio toca o arquivo cujo nome é o md5 do texto mostrado (Audio.falar).

Uso:  python tools/vozes/gerar_vozes.py <pasta do modelo kokoro> [--tudo]
      (a pasta tem kokoro-v1.0.onnx e voices-v1.0.bin; --tudo regrava mesmo as que já existem)
Requisitos: pip install kokoro-onnx soundfile; ffmpeg com rubberband (mudar o tom sem mudar a velocidade).
"""
import hashlib, json, os, re, subprocess, sys, tempfile

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SAIDA = os.path.join(RAIZ, 'assets', 'audio', 'vozes')

# voz do Kokoro (pf_dora feminina; pm_alex e pm_santa masculinas; "mix" = metade de cada masculina),
# tom em semitons, velocidade e efeito (eco: chefes e criaturas; brilho: fada)
VOZES = {
    'Narrador': ('pm_santa', -1.5, 0.92, ''),
    'Capitão Rodrigo': ('pm_alex', -2.0, 0.95, ''),
    'Guarda Tomé': ('pm_santa', 1.0, 1.0, ''),
    'Guarda Martim': ('mix', 0.0, 1.0, ''),
    'Guarda Duarte': ('pm_alex', 1.0, 1.0, ''),
    'Guarda Inês': ('pf_dora', -1.5, 1.0, ''),
    'Irmão Bento': ('pm_santa', -2.5, 0.88, ''),
    'Dona Clara': ('pf_dora', -2.5, 0.95, ''),
    'Gaspar': ('pm_alex', -3.0, 0.9, ''),
    'Ragnar': ('pm_santa', -4.0, 0.95, ''),
    'Sir Aurélio': ('pm_alex', -1.0, 0.97, ''),
    'Mestre Ferro': ('pm_santa', -3.0, 0.95, ''),
    'Prisioneiro': ('pm_alex', -1.5, 0.88, 'eco_leve'),
    'Seu Joaquim': ('pm_santa', -1.5, 0.85, ''),
    'Lucas': ('pm_alex', 2.0, 1.05, ''),
    'Ana': ('pf_dora', 1.5, 1.02, ''),
    'Dona Rosa': ('pf_dora', -1.0, 0.97, ''),
    'Pedro': ('mix', 0.5, 1.0, ''),
    'Henrique': ('pm_alex', 0.5, 1.0, ''),
    'Marta': ('pf_dora', 0.5, 1.0, ''),
    'Davi': ('pm_santa', 0.5, 1.0, ''),
    'Tiago': ('pm_alex', 2.5, 1.08, ''),
    'Lira': ('pf_dora', 4.0, 1.05, 'brilho'),
    # heróis (pedido do usuário: cada um com voz própria)
    'Cavaleiro': ('pm_alex', -0.5, 0.97, ''),
    'Assassina da Katana': ('pf_dora', -1.0, 1.08, ''),
    'Gladiador': ('pm_santa', -2.5, 1.0, ''),
    'Templário': ('mix', -1.5, 0.93, 'eco_leve'),
    'Viking': ('mix', -3.0, 1.02, ''),
    'Elfa Arqueira': ('pf_dora', 2.5, 1.0, ''),
    'Caçador': ('mix', 1.5, 1.0, ''),
    'Ágil das Facas': ('pf_dora', 1.0, 1.12, ''),
    'Mago de Fogo': ('pm_alex', -3.5, 0.9, 'eco_leve'),
    'Paladino da Luz': ('pm_santa', -0.5, 0.95, 'brilho'),
    'Druida Corrompido': ('pm_santa', -5.0, 0.9, 'eco'),
    'A Bruxa': ('pf_dora', -3.0, 0.9, 'eco'),
    'Feiticeiro sem Cabeça': ('pm_alex', -6.0, 0.9, 'eco_forte'),
    'Anúbis': ('pm_santa', -7.0, 0.85, 'eco_forte'),
}
APELIDO = {'Placa': 'Narrador', 'Fim': 'Narrador', '': 'Narrador', 'Lira, a fada': 'Lira'}
CHEFE_NOME = {'druida': 'Druida Corrompido', 'bruxa': 'A Bruxa', 'feiticeiro': 'Feiticeiro sem Cabeça', 'anubis': 'Anúbis'}

STR = r'"((?:[^"\\]|\\.)*)"'


def _txt(s):
    return s.encode('utf-8').decode('unicode_escape').encode('latin-1').decode('utf-8') if '\\' in s else s


def _strings(trecho):
    return [_txt(m) for m in re.findall(STR, trecho)]


def _dentro_colchetes(trecho):
    """Strings que estão dentro de [ ... ] (listas de falas)."""
    out, prof, i = [], 0, 0
    while i < len(trecho):
        c = trecho[i]
        if c == '"':
            m = re.match(STR, trecho[i:])
            if prof > 0: out.append(_txt(m.group(1)))
            i += m.end(); continue
        if c == '[': prof += 1
        elif c == ']': prof -= 1
        i += 1
    return out


def ler(p):
    return open(os.path.join(RAIZ, p), encoding='utf-8').read()


def coletar():
    falas = []   # (quem, texto mostrado, texto falado)

    def add(quem, t, falado=None):
        quem = APELIDO.get(quem, quem)
        falas.append((quem, t, falado if falado is not None else t))

    # moradores (LISTA) e falas por clima
    md = ler('scripts/data/moradores_data.gd')
    lista, clima = md.split('const FALAS_CLIMA')
    nomes = {}
    for bloco in re.split(r'\n\t\{"id": ', lista)[1:]:
        mid = re.match(STR, bloco).group(1); nome = re.search(r'"nome": ' + STR, bloco).group(1)
        nomes[mid] = nome
        for t in _dentro_colchetes(bloco): add(nome, t)
    for bloco in re.split(r'\n\t(?="[^"]+": \{)', clima)[1:]:
        mid = re.match(STR, bloco).group(1)
        for t in _dentro_colchetes(bloco): add(nomes[mid], t)
    # conversas fixas: conversa.falar("Nome", [ ... ])
    for arq in ['scripts/fases/vilarejo.gd', 'scripts/fases/cabana.gd', 'scripts/fases/floresta.gd', 'scripts/fases/piramide.gd']:
        src = ler(arq)
        for m in re.finditer(r'\.falar\(' + STR + r',\s*\[(.*?)\]\)', src, re.S):
            for t in _strings(m.group(2)): add(_txt(m.group(1)), t)
        # cenas: dicionários com "texto" (e "nome" no mesmo dicionário)
        for m in re.finditer(r'"texto": ' + STR, src):
            ini = src.rfind('{', 0, m.start())
            nm = re.search(r'"nome": ' + STR, src[ini:m.start()])
            add(_txt(nm.group(1)) if nm else 'Narrador', _txt(m.group(1)))
    # dicas da Lira (floresta)
    fl = ler('scripts/fases/floresta.gd')
    corpo = fl[fl.index('func dica('):]; corpo = corpo[:corpo.index('\nfunc ', 5)]
    for t in _dentro_colchetes(corpo): add('Lira', t)
    # avisos falados da Lira (toasts "Lira: ...")
    for arq in ['scripts/fases/floresta.gd', 'scripts/inimigos/criatura.gd']:
        for t in re.findall(r'"(Lira: (?:[^"\\]|\\.)*)"', ler(arq)):
            add('Lira', _txt(t), _txt(t)[6:])
    # chefes (cinematica.gd): fala de chegada (o próprio chefe) e texto da queda (narrador)
    ci = ler('scripts/interface/cinematica.gd')
    for m in re.finditer(r'"(\w+)": \{"titulo": ' + STR + r'(.*?)\}', ci, re.S):
        tipo, resto = m.group(1), m.group(3)
        f = re.search(r'"fala": ' + STR, resto); q = re.search(r'"queda": ' + STR, resto)
        if f: add(CHEFE_NOME.get(tipo, 'Narrador'), _txt(f.group(1)))
        if q: add('Narrador', _txt(q.group(1)))
    # heróis (scripts/data/falas_herois.gd): nome pela lista de heróis
    hd = ler('scripts/data/herois_data.gd')
    nome_h = dict(re.findall(r'\{"id": ' + STR + r', "nome": ' + STR, hd))
    fh = ler('scripts/data/falas_herois.gd')
    for bloco in re.split(r'\n\t(?="[^"]+": \{)', fh.split('const FALAS')[1].split('static var')[0])[1:]:
        hid = re.match(STR, bloco).group(1)
        for t in _dentro_colchetes(bloco): add(nome_h[hid], t)
    # sem repetidas (a mesma frase, mesma voz)
    vistos, unicas = set(), []
    for x in falas:
        if x[1] in vistos or not re.search(r'[A-Za-zÀ-ú]', x[1]): continue   # "..." não tem o que falar
        vistos.add(x[1]); unicas.append(x)
    return unicas


def chave(texto):
    return hashlib.md5(texto.encode('utf-8')).hexdigest()


def falado(t):
    # o que aparece entre aspas na placa é lido; travessões e reticências viram pausas
    t = t.replace('"', '').replace(' — ', ', ').replace('—', ', ').replace('...', '... ')
    return re.sub(r'\s+', ' ', t).strip()


def main():
    if len(sys.argv) < 2: print(__doc__); sys.exit(1)
    import numpy as np, soundfile as sf
    from kokoro_onnx import Kokoro
    pasta = sys.argv[1]; tudo = '--tudo' in sys.argv
    k = Kokoro(os.path.join(pasta, 'kokoro-v1.0.onnx'), os.path.join(pasta, 'voices-v1.0.bin'))
    mix = (k.get_voice_style('pm_alex') + k.get_voice_style('pm_santa')) / 2.0
    os.makedirs(SAIDA, exist_ok=True)
    falas = coletar()
    sem_voz = sorted({q for q, _, _ in falas if q not in VOZES})
    if sem_voz: print('SEM VOZ DEFINIDA:', sem_voz); sys.exit(2)
    manifesto, feitas = {}, 0
    for quem, mostrado, dito in falas:
        voz, tom, vel, efeito = VOZES[quem]
        ch = chave(mostrado); arq = os.path.join(SAIDA, ch + '.ogg')
        manifesto[ch] = {'quem': quem, 'texto': mostrado}
        if os.path.exists(arq) and not tudo: continue
        a, sr = k.create(falado(dito), voice=mix if voz == 'mix' else voz, speed=vel, lang='pt-br')
        with tempfile.TemporaryDirectory() as tmp:
            w = os.path.join(tmp, 'v.wav'); sf.write(w, a, sr)
            filtros = []
            if tom: filtros.append('rubberband=pitch=%.4f:formant=preserved' % (2 ** (tom / 12.0)))
            if efeito == 'eco_leve': filtros.append('aecho=0.8:0.5:60:0.25')
            if efeito == 'eco': filtros.append('aecho=0.8:0.6:90|180:0.35|0.2')
            if efeito == 'eco_forte': filtros.append('aecho=0.8:0.7:120|260:0.45|0.3')
            if efeito == 'brilho': filtros.append('aecho=0.8:0.4:40:0.2')
            filtros += ['apad=pad_dur=0.25', 'loudnorm=I=-18:TP=-2:LRA=11']
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', w, '-af', ','.join(filtros), '-ac', '1', '-ar', '24000',
                            '-c:a', 'libvorbis', '-q:a', '3', arq], check=True)
        feitas += 1
        print('%-22s %s' % (quem, mostrado[:70]))
    # tira arquivos de falas que não existem mais
    for f in os.listdir(SAIDA):
        if f.endswith('.ogg') and f[:-4] not in manifesto: os.remove(os.path.join(SAIDA, f))
    json.dump(manifesto, open(os.path.join(SAIDA, 'vozes.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('falas: %d (gravadas agora: %d)' % (len(manifesto), feitas))


if __name__ == '__main__':
    main()
