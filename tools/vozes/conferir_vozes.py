"""Confere a dublagem (Prompt 7.2): transcreve cada fala gravada com o Whisper e compara com o texto.
Mostra a porcentagem de palavras certas por fala e lista as piores (para ouvir e regravar).
Uso: python tools/vozes/conferir_vozes.py [modelo whisper: small]   (pip install faster-whisper)
"""
import difflib, json, os, re, sys, unicodedata

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
PASTA = os.path.join(RAIZ, 'assets', 'audio', 'vozes')


def palavras(t):
    t = unicodedata.normalize('NFD', t.lower())
    t = ''.join(c for c in t if unicodedata.category(c) != 'Mn')
    return re.findall(r'[a-z0-9]+', t)


def main():
    from faster_whisper import WhisperModel
    modelo = WhisperModel(sys.argv[1] if len(sys.argv) > 1 else 'small', device='cpu', compute_type='int8')
    man = json.load(open(os.path.join(PASTA, 'vozes.json'), encoding='utf-8'))
    res = []
    for ch, d in man.items():
        segs, _ = modelo.transcribe(os.path.join(PASTA, ch + '.ogg'), language='pt', beam_size=1)
        ouvido = ' '.join(s.text for s in segs)
        a, b = palavras(d['texto'].replace('Lira: ', '', 1)), palavras(ouvido)
        nota = difflib.SequenceMatcher(None, a, b).ratio()
        res.append((nota, d['quem'], d['texto'], ouvido.strip()))
    res.sort()
    media = sum(r[0] for r in res) / len(res)
    print('falas: %d  acerto médio: %.0f%%  abaixo de 70%%: %d' % (len(res), media * 100, sum(r[0] < 0.7 for r in res)))
    for nota, quem, t, o in res[:15]:
        print('%3.0f%% %-20s %s\n      ouvido: %s' % (nota * 100, quem, t[:90], o[:90]))
    json.dump([list(r) for r in res], open(os.path.join(RAIZ, 'docs', 'vozes_conferencia.json'), 'w', encoding='utf-8'),
              ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
