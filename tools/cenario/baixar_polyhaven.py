"""Baixa modelos CC0 do Poly Haven (glTF, texturas 1k) para assets/props/<id>/.

Uso: python tools/cenario/baixar_polyhaven.py id1 id2 ...
Cada modelo fica em assets/props/<id>/<id>.gltf (+ .bin + textures/), o mesmo formato dos que já estão no projeto.
Licença de tudo do Poly Haven: CC0 (crédito em CREDITOS_ASSETS.md).
"""
import json, os, sys, urllib.request

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))


UA = {'User-Agent': 'asset-downloader/1.0'}   # o site recusa o identificador padrão do Python


def abrir(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60)


def baixar(url, destino):
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    with abrir(url) as r, open(destino, 'wb') as f:
        f.write(r.read())


def modelo(mid, res='1k'):
    info = json.load(abrir('https://api.polyhaven.com/files/%s' % mid))
    g = info['gltf'][res]['gltf']
    pasta = os.path.join(RAIZ, 'assets', 'props', mid)
    baixar(g['url'], os.path.join(pasta, mid + '.gltf'))
    for rel, d in g.get('include', {}).items():
        baixar(d['url'], os.path.join(pasta, rel))
    print('ok', mid)


if __name__ == '__main__':
    for m in sys.argv[1:]:
        try: modelo(m)
        except Exception as e: print('ERRO', m, e)
