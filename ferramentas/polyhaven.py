#!/usr/bin/env python3
"""Baixa do Poly Haven (polyhaven.com, CC0) as texturas e peças que o jogo usa.

Uso: pip install numpy pillow; python3 ferramentas/polyhaven.py
Cada textura vira três arquivos em assets/texturas: cor, relevo (_n) e aspereza (_r). A cor é
acertada para a média que a cidade já usava, para as tintas dos prédios continuarem valendo.
"""
import io, json, os, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
TEXTURAS = {  # nome no jogo: (nome lá, cor média ou None para manter, contraste)
    'asfalto': ('asphalt_04', (0.235, 0.235, 0.245), 1.5),
    'calcada': ('concrete_pavement', (0.54, 0.52, 0.47), 1.15),
    'tijolo': ('large_red_bricks', (0.50, 0.29, 0.20), 0.85),
    'reboco': ('plastered_wall', (0.66, 0.64, 0.59), 1.3),
    'mato': ('forrest_ground_01', (0.27, 0.33, 0.15), 0.9),
    'terra': ('dirt_floor', (0.43, 0.31, 0.21), 1.0),
    'telha': ('clay_roof_tiles_02', (0.44, 0.23, 0.14), 0.85),
    'madeira': ('brown_planks_03', (0.38, 0.25, 0.15), 1.0),
    'porta_enrolar': ('painted_metal_shutter', (0.50, 0.51, 0.50), 0.9),
    'zinco': ('box_profile_metal_sheet', (0.34, 0.37, 0.37), 1.0),
    'cimento': ('concrete_floor_worn_001', (0.55, 0.54, 0.51), 1.2),
}
PECAS = ['trashbag', 'metal_trash_can', 'utility_box_01', 'utility_box_02', 'planter_box_01', 'plastic_monobloc_chair_01', 'cardboard_box_01', 'old_tyre', 'covered_car']


def pega(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={'User-Agent': 'asset-fetch'}), timeout=90).read()


def arquivos(n):
    return json.loads(pega('https://api.polyhaven.com/files/' + n))


def mapa(f, *partes):
    k = next(k for k in f if any(p in k.lower() for p in partes))
    return Image.open(io.BytesIO(pega(f[k]['1k']['jpg']['url'])))


def textura(item):
    nome, (de, media, contraste) = item
    f = arquivos(de)
    d = os.path.join(RAIZ, 'texturas', nome)
    a = np.asarray(mapa(f, 'diff', 'col').convert('RGB'), float) / 255
    m = a.mean((0, 1))
    a = np.clip((a - m) * contraste * (np.array(media) / m) + media, 0, 1)
    Image.fromarray((a * 255).astype('u1')).save(d + '.jpg', quality=88)
    mapa(f, 'nor_gl').convert('RGB').save(d + '_n.jpg', quality=90)
    mapa(f, 'rough').convert('L').resize((512, 512)).save(d + '_r.jpg', quality=85)
    return nome


def peca(n):
    g = arquivos(n)['gltf']['1k']['gltf']
    base = os.path.join(RAIZ, 'pecas', n)
    os.makedirs(base, exist_ok=True)
    open(os.path.join(base, n + '.gltf'), 'wb').write(pega(g['url']))
    for c, i in g['include'].items():
        p = os.path.normpath(os.path.join(base, c))
        assert p.startswith(os.path.normpath(base) + os.sep), c
        os.makedirs(os.path.dirname(p), exist_ok=True)
        b = pega(i['url'])
        if c.endswith('.jpg'):  # 512 basta para peça de calçada
            im = Image.open(io.BytesIO(b))
            im.resize((512, 512), Image.LANCZOS).save(p, quality=88)
        else:
            open(p, 'wb').write(b)
    return n


if __name__ == '__main__':
    os.makedirs(os.path.join(RAIZ, 'texturas'), exist_ok=True)
    with ThreadPoolExecutor(6) as e:
        print(*e.map(textura, TEXTURAS.items()))
        print(*e.map(peca, PECAS))
