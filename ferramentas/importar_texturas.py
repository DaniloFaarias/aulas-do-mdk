#!/usr/bin/env python3
"""Acerta os .import das texturas do mundo: compressão de vídeo, mipmaps e relevo. Rode depois do primeiro --import."""
import glob, os, re
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
for p in glob.glob(R + '/texturas/*.import') + glob.glob(R + '/pecas/**/*.import', recursive=True):
    t = open(p).read()
    if 'importer="texture"' not in t:
        continue
    relevo = bool(re.search(r'(_n\.(jpg|png)|_nor_gl_1k\.jpg)\.import$', p))
    for k, v in {'compress/mode': 2, 'mipmaps/generate': 'true', 'compress/normal_map': 1 if relevo else 0, 'detect_3d/compress_to': 0}.items():
        t = re.sub(r'(?m)^%s=.*$' % re.escape(k), '%s=%s' % (k, v), t)
    open(p, 'w').write(t)
