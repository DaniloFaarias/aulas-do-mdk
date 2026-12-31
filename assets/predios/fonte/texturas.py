#!/usr/bin/env python3
"""Baixa do Poly Haven (CC0) as texturas de chão e parede da cidade nova, em 512 px, com a cor acertada.

Uso: pip install numpy pillow; python3 assets/predios/fonte/texturas.py
Depois: godot --headless --import --path .  e de novo este arquivo com "importar", e importe outra vez.
"""
import glob, io, json, os, re, sys, urllib.request
import numpy as np
from PIL import Image

SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
TEXTURAS = {  # nome no jogo: (nome lá, cor média, contraste, quanto da cor original fica)
    'areia': ('coast_sand_01', (0.78, 0.68, 0.50), 0.55, 0.3),
    'capim': ('sparse_grass', (0.30, 0.355, 0.15), 1.1, 0.6),
    'seco': ('withered_grass', (0.55, 0.48, 0.28), 0.8, 0.5),
    'pedra': ('rock_face_03', (0.44, 0.38, 0.32), 1.0, 0.7),
    'brita': ('gravel_stones', (0.44, 0.42, 0.39), 1.8, 0.3),
    'mosaico': ('patterned_cobblestone', (0.62, 0.58, 0.51), 1.5, 0.4),
    'pastilha': ('rectangular_facade_tiles', (0.66, 0.66, 0.66), 1.6, 0.0),
    'gasto': ('damaged_plaster', (0.62, 0.60, 0.57), 1.0, 0.8),
    'pintura': ('painted_plaster_wall', (0.66, 0.66, 0.65), 1.5, 0.2),
}


def pega(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={'User-Agent': 'asset-fetch'}), timeout=90).read()


def baixa():
    for nome, (de, media, contraste, cor) in TEXTURAS.items():
        f = json.loads(pega('https://api.polyhaven.com/files/' + de))
        def mapa(*partes):
            k = next(k for k in f if any(p in k.lower() for p in partes))
            return Image.open(io.BytesIO(pega(f[k]['1k']['jpg']['url']))).convert('RGB').resize((512, 512), Image.LANCZOS)
        a = np.asarray(mapa('diff', 'col'), float) / 255
        cinza = a.mean(2, keepdims=True)
        a = a * cor + cinza * (1 - cor)
        m = a.mean((0, 1))
        a = np.clip((a - m) * contraste * (np.array(media) / m) + media, 0, 1)
        Image.fromarray((a * 255).astype('u1')).save('%s/%s.jpg' % (SAI, nome), quality=88)
        mapa('nor_gl').save('%s/%s_n.jpg' % (SAI, nome), quality=88)
        print(nome)


def importar():
    for p in glob.glob(SAI + '/*.import'):
        t = open(p).read()
        n = os.path.basename(p)
        liso = n.startswith('chao')
        for k, v in {'compress/mode': 0 if liso else 2, 'mipmaps/generate': 'true', 'compress/normal_map': 1 if '_n.' in n else 0, 'detect_3d/compress_to': 0, 'process/fix_alpha_border': 'true'}.items():
            t = re.sub(r'(?m)^%s=.*$' % re.escape(k), '%s=%s' % (k, v), t)
        open(p, 'w').write(t)


importar() if 'importar' in sys.argv else baixa()
