"""Pinta as cenas da abertura: pega fotos do próprio jogo e as transforma em quadro pintado a guache, com contorno.
Uso: python3 ferramentas/cartazes.py PASTA_DAS_FOTOS   (as de trailer/diretor.gd; a lista está em QUAIS)
Escreve assets/abertura/<nome>.jpg, em 1600 por 900. Só usa numpy e Pillow."""
import os, sys
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

# nome do quadro: (foto, quanto clarear, cor da luz, cor da sombra)
QUAIS = {
    '01_turma': ('trailer_turma_10', 1.28, (255, 196, 120), (52, 30, 74)),
    '02_jetpack': ('trailer_jetpack_10', 1.15, (255, 170, 96), (70, 30, 80)),
    '03_cerco': ('trailer_cerco_70', 1.75, (120, 226, 200), (14, 20, 48)),
    '04_jocar': ('trailer_jocar_0', 1.9, (255, 158, 70), (26, 22, 58)),
    '05_aviao': ('trailer_aviao_50', 1.18, (255, 190, 110), (30, 50, 92)),
    '06_passinho': ('trailer_passinho_60', 1.25, (255, 206, 120), (60, 28, 66)),
    '07_inspetor': ('trailer_inspetor_60', 2.3, (150, 210, 190), (16, 14, 44)),
    '08_galera': ('trailer_galera_80', 1.25, (255, 204, 130), (58, 30, 78)),
    '09_salto': ('trailer_salto_65', 1.22, (255, 200, 150), (48, 40, 98)),
}

def caixa(a, r):
    """Soma numa janela de lado r+1 que começa em cada ponto, por soma acumulada."""
    p = np.pad(a, [(r, r + 1), (r, r + 1)] + [(0, 0)] * (a.ndim - 2), 'edge').cumsum(0).cumsum(1)
    p = np.pad(p, [(1, 0), (1, 0)] + [(0, 0)] * (a.ndim - 2))
    n = r + 1
    return (p[n:, n:] - p[:-n, n:] - p[n:, :-n] + p[:-n, :-n]) / (n * n)

def kuwahara(a, r):
    """Cada ponto vira a média do canto mais liso em volta dele: manchas de tinta com borda firme."""
    h, w = a.shape[:2]
    lum = a @ np.array([.3, .59, .11])
    m, l, q = caixa(a, r), caixa(lum, r), caixa(lum * lum, r)
    var = q - l * l
    cantos = [(0, 0), (0, r), (r, 0), (r, r)]
    v = np.stack([var[y:y + h, x:x + w] for y, x in cantos])
    c = np.stack([m[y:y + h, x:x + w] for y, x in cantos])
    k = v.argmin(0)
    return np.take_along_axis(c, k[None, ..., None], 0)[0]

def pinta(im, claro, luz, sombra):
    im = im.convert('RGB').resize((1600, 900), Image.LANCZOS)
    a = np.asarray(im, float) / 255
    a = np.clip(a * claro, 0, 1) ** (.86 if claro > 1.5 else 1.0)
    base = a.copy()
    for r in (6, 5, 3):                        # do pincel grosso para o fino
        a = kuwahara(a, r)
    lum = a @ np.array([.3, .59, .11])
    # tons em degraus macios, como camadas de guache
    n = 7
    d = lum * n
    deg = (np.floor(d) + np.clip((d - np.floor(d) - .5) * 5 + .5, 0, 1)) / n
    a = np.clip(a * ((deg + .04) / (lum + .04))[..., None], 0, 1)
    # luz quente e sombra fria
    s, l = np.array(sombra) / 255, np.array(luz) / 255
    k = np.clip(deg, 0, 1)[..., None]
    tom = s * (1 - k) + l * k
    a = a * .74 + (tom * (.35 + .65 * k)) * .26
    cinza = (a @ np.array([.3, .59, .11]))[..., None]
    a = np.clip(cinza + (a - cinza) * 1.55, 0, 1)
    a = a * a * (3 - 2 * a) * .35 + a * .65      # um pouco mais de contraste
    # contorno a nanquim, tirado da imagem já pintada
    b = np.asarray(Image.fromarray((kuwahara(base, 3) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.3)), float) / 255
    g = np.zeros(b.shape[:2])
    for c in range(3):
        gx = np.abs(np.roll(b[..., c], -2, 1) - np.roll(b[..., c], 2, 1))
        gy = np.abs(np.roll(b[..., c], -2, 0) - np.roll(b[..., c], 2, 0))
        g = np.maximum(g, np.hypot(gx, gy))
    g[:4], g[-4:], g[:, :4], g[:, -4:] = 0, 0, 0, 0
    traco = np.clip((g - .17) / .24, 0, 1)
    traco = np.asarray(Image.fromarray((traco * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.9)), float) / 255
    a = a * (1 - .82 * traco[..., None]) + np.array(sombra) / 255 * .35 * (.82 * traco[..., None])
    # papel e marca de pincel
    rng = np.random.default_rng(67)
    fino = rng.normal(0, 1, (900, 1600))
    pinc = np.asarray(Image.fromarray((np.clip(rng.normal(.5, .25, (225, 90)), 0, 1) * 255).astype(np.uint8)).resize((1600, 900), Image.BICUBIC).rotate(14, resample=Image.BICUBIC, expand=False).filter(ImageFilter.GaussianBlur(1)), float) / 255 - .5
    a = a * (1 + .07 * pinc[..., None]) + .010 * fino[..., None]
    # escurece as beiradas, embaixo mais: é onde fica a barra
    y, x = np.mgrid[0:900, 0:1600]
    v = 1 - .22 * (((x - 800) / 800) ** 2 * .6 + ((y - 430) / 470) ** 2 * .6) ** 1.4
    a = a * np.clip(v, .25, 1)[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))

if __name__ == '__main__':
    saida = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'abertura')
    os.makedirs(saida, exist_ok=True)
    for nome, (foto, claro, luz, sombra) in QUAIS.items():
        arq = os.path.join(sys.argv[1], foto + '.png')
        if not os.path.exists(arq):
            print('falta', arq)
            continue
        pinta(Image.open(arq), claro, luz, sombra).save(os.path.join(saida, nome + '.jpg'), quality=86, optimize=True)
        print(nome)
