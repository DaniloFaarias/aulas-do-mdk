"""Pinta as cenas da abertura: pega fotos do próprio jogo e as transforma em quadro pintado a guache, com contorno.
Uso: python3 ferramentas/cartazes.py PASTA_DAS_FOTOS   (as de trailer/diretor.gd; a lista está em QUAIS)
Escreve assets/abertura/<nome>.jpg, em 1920 por 1080. As fotos devem vir grandes (diretor.gd em 2560x1440). Só usa numpy e Pillow."""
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

W, H = 2560, 1440      # pinta grande
SAI = (1920, 1080)     # e guarda reduzido: o traço sai fino e firme

def borra(a, r):
    """Desfoque gaussiano numa imagem de 0 a 1, com ou sem cores."""
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), float) / 255

def pinta(im, claro, luz, sombra):
    im = im.convert('RGB').resize((W, H), Image.LANCZOS)
    a = np.asarray(im, float) / 255
    a = np.clip(a * claro, 0, 1) ** (.86 if claro > 1.5 else 1.0)
    base = a.copy()
    lb = base @ np.array([.3, .59, .11])
    a = kuwahara(kuwahara(a, 5), 3)            # manchas de tinta com a borda no lugar
    # onde há desenho de verdade (rosto, letra, janela) o pincel é fino; no liso, grosso
    forte = np.abs(lb - borra(lb, 9))
    fino = np.clip((borra(forte * 4, 5) - .10) / .28, 0, 1)[..., None]
    a = a * (1 - .75 * fino) + kuwahara(base, 2) * (.75 * fino)
    lum = a @ np.array([.3, .59, .11])
    n = 9                                      # tons em degraus macios, como camadas de guache
    d = lum * n
    deg = (np.floor(d) + np.clip((d - np.floor(d) - .5) * 4 + .5, 0, 1)) / n
    deg = deg * .7 + lum * .3
    a = np.clip(a * ((deg + .04) / (lum + .04))[..., None], 0, 1)
    # luz quente e sombra fria
    s, l = np.array(sombra) / 255, np.array(luz) / 255
    k = np.clip(deg, 0, 1)[..., None]
    tom = s * (1 - k) + l * k
    a = a * .78 + (tom * (.35 + .65 * k)) * .22
    cinza = (a @ np.array([.3, .59, .11]))[..., None]
    a = np.clip(cinza + (a - cinza) * 1.45, 0, 1)
    a = a * a * (3 - 2 * a) * .30 + a * .70     # um pouco mais de contraste
    # contorno a nanquim, fino, só nas bordas que mandam no desenho
    b = kuwahara(base, 3)
    g = np.zeros((H, W))
    for c in range(3):
        gx = np.abs(np.roll(b[..., c], -1, 1) - np.roll(b[..., c], 1, 1))
        gy = np.abs(np.roll(b[..., c], -1, 0) - np.roll(b[..., c], 1, 0))
        g = np.maximum(g, np.hypot(gx, gy))
    g[:4], g[-4:], g[:, :4], g[:, -4:] = 0, 0, 0, 0
    traco = np.clip((g - .15) / .22, 0, 1)
    a = a * (1 - .72 * traco[..., None]) + np.array(sombra) / 255 * .30 * (.72 * traco[..., None])
    # o detalhe que o pincel comeu volta por cima, como acabamento
    a = a + ((lb - borra(lb, 2.2)) * .55)[..., None]
    # papel
    a = a + .008 * np.random.default_rng(67).normal(0, 1, (H, W))[..., None]
    # escurece as beiradas
    y, x = np.mgrid[0:H, 0:W]
    v = 1 - .22 * (((x / W - .5) * 2) ** 2 * .6 + ((y / H - .48) * 1.92) ** 2 * .6) ** 1.4
    a = a * np.clip(v, .25, 1)[..., None]
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize(SAI, Image.LANCZOS)
    return im.filter(ImageFilter.UnsharpMask(1.0, 70, 2))

if __name__ == '__main__':
    saida = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'abertura')
    os.makedirs(saida, exist_ok=True)
    for nome, (foto, claro, luz, sombra) in QUAIS.items():
        arq = os.path.join(sys.argv[1], foto + '.png')
        if not os.path.exists(arq):
            print('falta', arq)
            continue
        pinta(Image.open(arq), claro, luz, sombra).save(os.path.join(saida, nome + '.jpg'), quality=92, optimize=True)
        print(nome)
