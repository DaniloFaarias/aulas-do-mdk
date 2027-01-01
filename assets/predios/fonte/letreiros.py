#!/usr/bin/env python3
"""Pinta os letreiros, as placas, os cartazes e as pichações da cidade numa folha só: letreiros.png e letreiros.json.

Uso: python3 assets/predios/fonte/letreiros.py <pasta com as fontes>
As fontes são do Google Fonts (OFL e Apache); no jogo só entra a imagem.

Cada letreiro de loja sai num jeito de placa de bairro: caixa de luz, letra pintada na parede, lona com
ilhós, acrílico rachado, neon de tubo ou chapa pintada. Todos levam sujeira, sol e fixação (parafuso,
rebite, ilhós). O json guarda [x, y, largura, altura, proporção, jeito]: o jogo monta o suporte pelo
jeito, e "caixa" e "neon" acendem à noite.
"""
import json, math, os, random, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
F = sys.argv[1]
R = random.Random(67)
LW, LH = 2048, 4096
folha = Image.new('RGBA', (LW, LH), (0, 0, 0, 0))
onde, cx, cy, linha = {}, 2, 2, 0
FONTES = dict(b='Bungee-Regular', l='Lobster-Regular', a='Anton-Regular', t='TitanOne-Regular', m='PermanentMarker-Regular', s='SedgwickAveDisplay-Regular', y='RubikSprayPaint-Regular', w='RubikWetPaint-Regular')
DV = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
COR = dict(verm=(168, 38, 30), azul=(28, 78, 132), verde=(28, 104, 66), amar=(226, 172, 38), bege=(226, 214, 186), preto=(34, 32, 34), roxo=(94, 48, 112), lar=(206, 104, 34), branco=(236, 232, 220), ciano=(44, 138, 150), rosa=(206, 96, 122), vinho=(98, 28, 36), creme=(240, 226, 178))


def rng():
    return np.random.default_rng(R.randrange(99999))


def poe(nome, im, jeito=''):
    global cx, cy, linha
    w, h = im.size
    if cx + w + 2 > LW:
        cx, cy, linha = 2, cy + linha + 4, 0
    assert cy + h < LH, nome
    folha.paste(im, (cx, cy))
    onde[nome] = [round(cx / LW, 5), round(cy / LH, 5), round(w / LW, 5), round(h / LH, 5), round(w / h, 3)] + ([jeito] if jeito else [])
    cx += w + 4
    linha = max(linha, h)


def fonte(k, tam):
    if k == 'dv':
        return ImageFont.truetype(DV, tam)
    return ImageFont.truetype('%s/%s.ttf' % (F, FONTES[k]), tam)


def cabe(d, t, k, w, h):
    tam = int(h * 1.3)
    while tam > 6:
        f = fonte(k, tam)
        x0, y0, x1, y1 = d.multiline_textbbox((0, 0), t, font=f, align='center', spacing=2)
        if x1 - x0 <= w and y1 - y0 <= h:
            return f, (x0, y0, x1, y1)
        tam -= 1
    return fonte(k, 6), d.multiline_textbbox((0, 0), t, font=fonte(k, 6), align='center', spacing=2)


def no_meio(d, t, k, caixa, fill=None, **kw):
    """Escreve t centrado em caixa (x0, y0, x1, y1); devolve a fonte e o canto."""
    x0, y0, x1, y1 = caixa
    f, (a, b, c, e) = cabe(d, t, k, x1 - x0, y1 - y0)
    x, y = x0 + (x1 - x0 - (c - a)) / 2 - a, y0 + (y1 - y0 - (e - b)) / 2 - b
    if fill is not None:
        d.multiline_text((x, y), t, font=f, fill=fill, align='center', spacing=2, **kw)
    return f, (x, y)


# ---------- o tempo passando ----------

def manchas(w, h, grao=6, n=None):
    n = n or rng()
    return np.asarray(Image.fromarray((n.random((int(h) // grao + 2, int(w) // grao + 2)) * 255).astype('u1')).resize((int(w), int(h)), Image.BICUBIC), float) / 255


def sol(im, k=0.25):
    """Desbota: tira cor e clareia, mais em cima, que pega mais sol."""
    a = np.asarray(im, float).copy()
    h = a.shape[0]
    g = a[..., :3].mean(2, keepdims=True)
    kk = k * (1.15 - 0.3 * np.linspace(0, 1, h))[:, None, None]
    a[..., :3] = a[..., :3] * (1 - kk) + (g * 0.9 + 30) * kk
    return Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA')


def suja(im, k=0.35, escorre=True):
    """Poeira em manchas, encardido que junta embaixo e nas quinas, e escorrido de chuva."""
    a = np.asarray(im, float).copy()
    h, w = a.shape[:2]
    n = rng()
    m = manchas(w, h, 5, n) * 0.6 + manchas(w, h, 17, n) * 0.4
    y = np.linspace(0, 1, h)[:, None]
    x = np.linspace(-1, 1, w)[None, :]
    borda = np.clip(y ** 3 * 0.9 + np.abs(x) ** 8 * 0.5, 0, 1)
    escuro = np.clip((m - 0.35) * 1.4, 0, 1) * 0.35 + borda * 0.55
    if escorre:
        faixa = np.convolve(n.random(w), np.ones(3) / 3, 'same')
        comp = n.random(w) * h * 1.3
        yy = np.arange(h)[:, None]
        escuro = escuro + (faixa > 0.80) * np.clip(1 - yy / np.maximum(comp, 1), 0, 1) * 0.35
    escuro = np.clip(escuro * k, 0, 0.85)
    sujo = np.array([58, 50, 40], float)
    a[..., :3] = a[..., :3] * (1 - escuro[..., None]) + sujo * escuro[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA')


def ferrugem(d, x, y, comp, larg=3, forca=150):
    """Escorrido de ferrugem descendo de um parafuso."""
    for i in range(int(comp)):
        a = int(forca * (1 - i / comp) ** 1.5)
        d.line((x - larg // 2, y + i, x + larg // 2, y + i), fill=(118, 58, 24, a))


def parafuso(im, x, y, r=4, cromo=False):
    d = ImageDraw.Draw(im, 'RGBA')
    if not cromo and R.random() < 0.7:
        ferrugem(d, x, y + r, R.uniform(6, 22))
    c = (196, 196, 190) if cromo else (120, 112, 100)
    d.ellipse((x - r - 1, y - r - 1, x + r + 1, y + r + 1), fill=(30, 28, 26, 200))
    d.ellipse((x - r, y - r, x + r, y + r), fill=c + (255,))
    d.ellipse((x - r + 1, y - r + 1, x, y), fill=tuple(min(255, v + 50) for v in c) + (255,))
    g = R.uniform(0, math.pi)
    d.line((x - math.cos(g) * r * 0.8, y - math.sin(g) * r * 0.8, x + math.cos(g) * r * 0.8, y + math.sin(g) * r * 0.8), fill=(40, 36, 32, 255), width=1)


def cantos(im, m=8, r=4, cromo=False):
    w, h = im.size
    for x, y in [(m, m), (w - m, m), (m, h - m), (w - m, h - m)]:
        parafuso(im, x, y, r, cromo)


def letras_tortas(im, t, k, caixa, cor, sombra=None, torto=2.5, pula=0.0):
    """Letra por letra, cada uma um tico fora do lugar: pintada à mão."""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = caixa
    f, (a, b, c, e) = cabe(d, t, k, (x1 - x0) * 0.96, y1 - y0)
    x = x0 + (x1 - x0 - (c - a)) / 2 - a
    base = y0 + (y1 - y0 - (e - b)) / 2 - b
    for ch in t:
        lw = d.textlength(ch, font=f)
        if ch.strip():
            s = int(f.size * 1.8)
            l = Image.new('RGBA', (s, s), (0, 0, 0, 0))
            ld = ImageDraw.Draw(l)
            if sombra:
                ld.text((s * 0.2 + 3, s * 0.1 + 3), ch, font=f, fill=sombra)
            ld.text((s * 0.2, s * 0.1), ch, font=f, fill=cor)
            if R.random() < pula:  # tinta que saiu
                la = np.asarray(l).copy()
                m = manchas(s, s, 3) > 0.62
                la[m, 3] = (la[m, 3] * 0.15).astype('u1')
                l = Image.fromarray(la, 'RGBA')
            l = l.rotate(R.uniform(-torto, torto), Image.BICUBIC, center=(s * 0.2 + lw / 2, s * 0.5))
            im.alpha_composite(l, (int(x - s * 0.2), int(base - s * 0.1 + R.uniform(-1.5, 1.5))))
        x += lw


def descasca(im, k=0.10, reboco=(214, 206, 190)):
    """Tinta que descascou mostrando o que tem por baixo."""
    a = np.asarray(im).copy()
    h, w = a.shape[:2]
    m = manchas(w, h, 4) * 0.55 + manchas(w, h, 13) * 0.45
    buraco = (m > 1 - k) & (a[..., 3] > 0)
    a[buraco, :3] = (np.array(reboco) * (0.85 + 0.15 * m[buraco, None])).astype('u1')
    return Image.fromarray(a, 'RGBA')


def borda_rasgada(im, fundo=3, grao=3):
    """Corta a borda em dente, como papel rasgado ou tinta de pincel."""
    a = np.asarray(im).copy()
    h, w = a.shape[:2]
    n = rng()
    for lado in range(4):
        comp = w if lado < 2 else h
        p = np.cumsum(n.normal(0, 1.0, comp // grao + 2))
        p = (p - p.min()) / max(1e-6, p.max() - p.min()) * fundo
        p = np.repeat(p, grao)[:comp].astype(int)
        for i in range(comp):
            k = p[i]
            if k <= 0:
                continue
            if lado == 0:
                a[:k, i, 3] = 0
            elif lado == 1:
                a[h - k:, i, 3] = 0
            elif lado == 2:
                a[i, :k, 3] = 0
            else:
                a[i, w - k:, 3] = 0
    return Image.fromarray(a, 'RGBA')


def tecido(im, k=0.08):
    """Trama de lona."""
    a = np.asarray(im, float).copy()
    h, w = a.shape[:2]
    yy, xx = np.mgrid[:h, :w]
    tr = ((xx % 2) ^ (yy % 2)) * 2 - 1
    a[..., :3] *= (1 + tr[..., None] * k * 0.5)
    return Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA')


def so_no_desenho(s, im):
    a = np.asarray(s).copy()
    a[..., 3] = (a[..., 3].astype(int) * (np.asarray(im)[..., 3] > 0)).astype('u1')
    return Image.fromarray(a, 'RGBA')


def vinco(im, n=3):
    """Dobras de lona: luz de um lado, sombra do outro."""
    w, h = im.size
    s = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    for _ in range(n):
        x = R.uniform(0.1, 0.9) * w
        g = R.uniform(-0.4, 0.4)
        d.line((x, 0, x + g * h, h), fill=(255, 255, 255, 46), width=3)
        d.line((x + 3, 0, x + 3 + g * h, h), fill=(0, 0, 0, 60), width=3)
    im.alpha_composite(so_no_desenho(s.filter(ImageFilter.GaussianBlur(1.6)), im))


def racha(im, n=2):
    """Racha no acrílico: linha escura com fio claro do lado."""
    d = ImageDraw.Draw(im, 'RGBA')
    w, h = im.size
    for _ in range(n):
        de_cima = R.random() < 0.5
        x, y = R.uniform(0.05, 0.95) * w, (0 if de_cima else h)
        p = [(x, y)]
        g = math.pi / 2 if de_cima else -math.pi / 2
        for i in range(R.randint(4, 8)):
            g += R.uniform(-0.7, 0.7)
            x, y = x + math.cos(g) * R.uniform(6, 18), y + math.sin(g) * R.uniform(5, 12)
            p.append((x, y))
        d.line(p, fill=(20, 20, 20, 190), width=1)
        d.line([(a + 1, b + 1) for a, b in p], fill=(255, 255, 255, 110), width=1)


def quina_quebrada(im):
    """Falta um pedaço do canto."""
    a = np.asarray(im).copy()
    h, w = a.shape[:2]
    q = R.randint(0, 3)
    s = R.uniform(0.25, 0.42) * h
    pts = [(0, 0), (s * R.uniform(1.2, 2.2), 0), (s * 0.5, s * 0.45), (0, s)]
    if q & 1:
        pts = [(w - x, y) for x, y in pts]
    if q & 2:
        pts = [(x, h - y) for x, y in pts]
    m = Image.new('L', (w, h), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    a[np.asarray(m) > 0, 3] = 0
    return Image.fromarray(a, 'RGBA')


def brilho_diagonal(im, k=40):
    w, h = im.size
    s = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    x = R.uniform(0.1, 0.6) * w
    ImageDraw.Draw(s).polygon([(x, 0), (x + h * 0.6, 0), (x + h * 0.2, h), (x - h * 0.4, h)], fill=(255, 255, 255, k))
    im.alpha_composite(so_no_desenho(s.filter(ImageFilter.GaussianBlur(4)), im))


def mais(c, k):
    return tuple(max(0, min(255, int(v + k))) for v in c[:3])


# ---------- letreiro de loja, em seis jeitos ----------

def caixa_de_luz(t, fundo, letra, k, w, h):
    """Caixa de alumínio com lona acrílica por cima e lâmpada dentro: o meio é mais claro."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    e = max(5, h // 11)
    for i in range(e):  # moldura de alumínio, com quina
        c = 150 + int(50 * math.sin(i / e * math.pi)) - (20 if i > e // 2 else 0)
        d.rectangle((i, i, w - 1 - i, h - 1 - i), outline=(c, c, c - 6, 255))
    f = np.array(COR[fundo], float)
    yy = np.linspace(-1, 1, h - 2 * e)[:, None]
    xx = np.linspace(-1, 1, w - 2 * e)[None, :]
    lamp = 1.10 - 0.22 * yy ** 2 - 0.10 * xx ** 4
    for yl in (-0.45, 0.45):  # as duas lâmpadas tubulares por trás
        lamp = lamp + 0.08 * np.exp(-((yy - yl) / 0.12) ** 2)
    p = np.clip(f[None, None, :] * lamp[..., None], 0, 255)
    im.paste(Image.fromarray(p.astype('u1'), 'RGB'), (e, e))
    d = ImageDraw.Draw(im)
    f_, (x, y) = no_meio(d, t, k, (e + 8, e + 3, w - e - 8, h - e - 3))
    d.multiline_text((x + 2, y + 2), t, font=f_, fill=mais(COR[fundo], -70) + (255,), align='center', spacing=2)
    d.multiline_text((x, y), t, font=f_, fill=COR[letra] + (255,), align='center', spacing=2)
    d2 = ImageDraw.Draw(im, 'RGBA')
    for _ in range(R.randint(3, 9)):  # bicho morto no fundo da caixa
        bx, by = R.uniform(e + 4, w - e - 8), h - e - R.uniform(2, 7)
        d2.ellipse((bx, by, bx + R.uniform(1.5, 3.5), by + 1.5), fill=(20, 18, 14, 170))
    im = suja(sol(im, 0.18), 0.55)
    if R.random() < 0.35:
        racha(im, 1)
    cantos(im, e // 2 + 1, max(2, e // 3), cromo=True)
    return im


def pintada(t, fundo, letra, k, w, h):
    """Letra pintada à mão direto no reboco, com o fundo em pinceladas e a tinta descascando."""
    im = Image.new('RGBA', (w, h), COR[fundo] + (255,))
    a = np.asarray(im, float).copy()
    yy = np.arange(h)[:, None]
    pince = np.sin(yy * 0.9 + manchas(w, h, 9) * 6) * 0.04 + (manchas(w, h, 2) - 0.5) * 0.06
    a[..., :3] *= 1 + pince[..., None]
    im = borda_rasgada(Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA'), 5, 2)
    sombra = mais(COR[fundo], -90) + (230,) if sum(COR[letra]) > sum(COR[fundo]) else None
    letras_tortas(im, t, k, (12, 6, w - 12, h - 6), COR[letra] + (255,), sombra, 2.0, 0.25)
    im = descasca(im, R.uniform(0.07, 0.14))
    return suja(sol(im, 0.32), 0.6)


def lona(t, fundo, letra, k, w, h, sub=None):
    """Faixa de lona impressa, com ilhós de metal na borda, vinco e barriga no meio."""
    im = Image.new('RGBA', (w, h), COR[fundo] + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle((16, 16, w - 17, h - 17), outline=COR[letra] + (255,), width=2)
    if sub:
        no_meio(d, t, k, (24, 18, w - 24, h * 0.64), fill=COR[letra] + (255,))
        no_meio(d, sub, 'dv', (30, h * 0.66, w - 30, h - 20), fill=COR[letra] + (255,))
    else:
        f_, (x, y) = no_meio(d, t, k, (26, 20, w - 26, h - 20))
        d.multiline_text((x + 2, y + 2), t, font=f_, fill=(18, 16, 16, 255), align='center', spacing=2)
        d.multiline_text((x, y), t, font=f_, fill=COR[letra] + (255,), align='center', spacing=2)
    im = tecido(im, 0.10)
    vinco(im, R.randint(2, 4))
    a = np.asarray(im, float).copy()  # a barriga: escurece no meio de baixo
    yy = np.linspace(0, 1, h)[:, None]
    xx = np.linspace(-1, 1, w)[None, :]
    a[..., :3] *= (1 - 0.16 * yy * (1 - xx ** 2))[..., None]
    im = suja(sol(Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA'), 0.30), 0.40)
    d = ImageDraw.Draw(im, 'RGBA')
    n = max(2, int(w / 70))
    for i in range(n + 1):
        for y in (9, h - 9):
            x = 9 + (w - 18) * i / n
            d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(170, 168, 160, 255), outline=(60, 58, 54, 255))
            d.ellipse((x - 2.2, y - 2.2, x + 2.2, y + 2.2), fill=(0, 0, 0, 0))
            if R.random() < 0.5:
                ferrugem(d, x, y + 5, R.uniform(4, 12), 2, 90)
    return im


def acrilico(t, fundo, letra, k, w, h):
    """Placa de acrílico com letra adesivada, brilho, racha e, às vezes, um canto quebrado."""
    im = Image.new('RGBA', (w, h), COR[fundo] + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w - 1, h - 1), outline=mais(COR[fundo], 40) + (255,), width=2)
    no_meio(d, t, k, (22, 7, w - 22, h - 7), fill=COR[letra] + (255,), stroke_width=1, stroke_fill=mais(COR[letra], -60) + (255,))
    brilho_diagonal(im, 50)
    im = suja(sol(im, 0.22), 0.45)
    racha(im, R.randint(1, 3))
    if R.random() < 0.45:
        im = quina_quebrada(im)
    for x in (10, w - 10):
        parafuso(im, x, h // 2, 4, cromo=True)
    return im


def neon(t, fundo, letra, k, w, h):
    """Tubo de neon numa chapa escura de tela: de dia é vidro colorido, à noite o jogo acende."""
    im = Image.new('RGBA', (w, h), (26, 26, 28, 255))
    d = ImageDraw.Draw(im)
    for x in range(0, w, 6):  # tela de metal
        d.line((x, 0, x, h), fill=(38, 38, 40, 255))
    for y in range(0, h, 6):
        d.line((0, y, w, y), fill=(36, 36, 38, 255))
    d.rectangle((0, 0, w - 1, h - 1), outline=(70, 70, 72, 255), width=3)
    c = COR[letra] if letra != 'preto' else COR['rosa']
    if sum(c) > 620:  # neon branco puro não existe: vira azul gelo
        c = (160, 220, 255)
    c = tuple(int(v * 0.6 + 100) for v in c) if fundo == 'preto' else tuple(min(255, int(v * 1.15)) for v in c)
    tubo = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    td = ImageDraw.Draw(tubo)
    f_, (x, y) = no_meio(td, t, k, (20, 14, w - 20, h - 16))
    e = max(2, f_.size // 16)
    td.multiline_text((x, y), t, font=f_, fill=(0, 0, 0, 0), align='center', spacing=2, stroke_width=e, stroke_fill=c + (255,))
    ha = np.asarray(tubo.filter(ImageFilter.GaussianBlur(5))).copy()
    ha[..., 3] = (ha[..., 3] * 0.55).astype('u1')
    im.alpha_composite(Image.fromarray(ha, 'RGBA'))
    im.alpha_composite(tubo)
    nucleo = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(nucleo).multiline_text((x, y - 1), t, font=f_, fill=(0, 0, 0, 0), align='center', spacing=2, stroke_width=max(1, e // 2), stroke_fill=mais(c, 90) + (200,))
    im.alpha_composite(nucleo)
    d = ImageDraw.Draw(im, 'RGBA')
    for _ in range(R.randint(4, 7)):  # presilha segurando o tubo
        px = R.uniform(24, w - 24)
        d.rectangle((px - 1, h * 0.78, px + 1, h * 0.9), fill=(120, 120, 124, 120))
    d.line((w - 14, h - 4, w - 14, h), fill=(10, 10, 10, 255), width=3)  # o fio do transformador
    im = suja(im, 0.35, False)
    cantos(im, 7, 3)
    return im


def chapa(t, fundo, letra, k, w, h):
    """Chapa de metal pintada, amassada, com rebite e ferrugem comendo a tinta."""
    im = Image.new('RGBA', (w, h), COR[fundo] + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle((4, 4, w - 5, h - 5), outline=COR[letra] + (255,), width=3)
    letras_tortas(im, t, k, (18, 9, w - 18, h - 9), COR[letra] + (255,), (20, 18, 18, 200), 1.2, 0.05)
    a = np.asarray(im, float).copy()
    a[..., :3] *= (0.92 + 0.16 * manchas(w, h, 30))[..., None]  # amassado
    a[..., :3] *= (1 + 0.05 * np.sin(np.arange(h)[:, None] * 0.35))[..., None]  # ondulado da chapa
    im = descasca(Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA'), R.uniform(0.03, 0.07), (132, 70, 34))
    im = suja(sol(im, 0.30), 0.6)
    cantos(im, 8, 4)
    return im


JEITOS = dict(caixa=caixa_de_luz, pintada=pintada, lona=lona, acrilico=acrilico, neon=neon, chapa=chapa)
TAM = dict(caixa=(336, 78), pintada=(372, 64), lona=(340, 92), acrilico=(320, 70), neon=(320, 100), chapa=(336, 72))


def letreiro(nome, t, fundo, letra, k, jeito, escala=1.0):
    w, h = TAM[jeito]
    poe(nome, JEITOS[jeito](t, fundo, letra, k, int(w * escala), int(h * escala)), jeito)


def picho(nome, t, k, c, c2, w, h, torto=0.18):
    """Letra de spray com contorno e sombra, no muro: com respingo, escorrido e o sol comendo."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    f, (x0, y0, x1, y1) = cabe(d, t, k, w * 0.80, h * 0.76)
    x, y = (w - (x1 - x0)) / 2 - x0, (h * 0.94 - (y1 - y0)) / 2 - y0
    e = max(2, h // 34)
    d.multiline_text((x + e * 2.4, y + e * 2.4), t, font=f, fill=(12, 12, 14, 255), stroke_width=e, stroke_fill=(12, 12, 14, 255), align='center', spacing=2)
    d.multiline_text((x, y), t, font=f, fill=c, stroke_width=e, stroke_fill=c2, align='center', spacing=2)
    alto = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(alto).multiline_text((x, y), t, font=f, fill=tuple(min(255, int(v * 1.12 + 8)) for v in c[:3]) + (255,), align='center', spacing=2)
    faixa = Image.fromarray((np.linspace(1, 0, h)[:, None].repeat(w, 1) * 170).astype('u1'))
    alto.putalpha(ImageChops.multiply(alto.getchannel('A'), faixa))
    im.alpha_composite(alto)
    a = np.asarray(im).copy()
    n = rng()
    dd = ImageDraw.Draw(im)
    for _ in range(int(w / 22)):  # escorrido
        px = int(n.uniform(0.15, 0.85) * w)
        fundo_ = np.nonzero(a[:, px, 3] > 200)[0]
        if len(fundo_):
            yb = fundo_.max()
            dd.line((px, yb, px, min(h - 1, yb + n.uniform(4, h * 0.16))), fill=tuple(int(v) for v in a[yb, px, :3]) + (255,), width=max(1, e // 2))
    a = np.asarray(im).copy()
    resp = n.random((h, w)) < 0.003  # respingo do spray em volta
    a[resp & (a[..., 3] == 0)] = tuple(c[:3]) + (200,)
    im = Image.fromarray(a, 'RGBA').transform((w, h), Image.AFFINE, (1, torto, -torto * h / 2, 0, 1, 0), Image.BICUBIC)
    a = np.asarray(im).copy()
    a[n.random((h, w)) < 0.02, 3] = 0
    gasto = manchas(w, h, 7) > 0.72  # parede lavada: some um pouco
    a[gasto, 3] = (a[gasto, 3] * 0.55).astype('u1')
    poe(nome, sol(Image.fromarray(a, 'RGBA'), 0.18))


# ---------- papel colado ----------

PAPEL = dict(branco=(232, 228, 214), amar=(246, 222, 84), rosa=(244, 150, 180), verde=(170, 226, 120), lar=(250, 170, 70), azul=(150, 200, 236), kraft=(196, 160, 112))


def papel(w, h, cor):
    im = Image.new('RGBA', (w, h), PAPEL[cor] + (255,))
    a = np.asarray(im, float).copy()
    a[..., :3] *= (0.94 + 0.08 * manchas(w, h, 3))[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA')


def arranca(a, w, h):
    """Um pedaço arrancado num canto, com a beira branca do papel."""
    q = R.randint(0, 3)
    s = R.uniform(0.15, 0.38) * min(w, h)
    ox, oy = (0 if q % 2 == 0 else w), (0 if q < 2 else h)
    sx, sy = (1 if q % 2 == 0 else -1), (1 if q < 2 else -1)
    pts = [(ox, oy)]
    for i in range(10):
        g = i / 9 * math.pi / 2
        rr = s * R.uniform(0.55, 1.25)
        pts.append((ox + sx * math.cos(g) * rr, oy + sy * math.sin(g) * rr))
    m = Image.new('L', (w, h), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    mm = np.asarray(m) > 128
    borda = np.asarray(m.filter(ImageFilter.MaxFilter(7))) > 128
    a[borda & ~mm & (a[..., 3] > 0), :3] = (226, 222, 208)
    a[mm, 3] = 0


def envelhece_papel(im, rasga=True, cola=True):
    """Cola enrugando, rasgão na borda, pedaço arrancado, sol e chuva."""
    w, h = im.size
    if cola:
        a = np.asarray(im, float).copy()
        yy, xx = np.mgrid[:h, :w]
        ruga = np.sin(xx * 0.08 + manchas(w, h, 20) * 8) * np.sin(yy * 0.05) * 0.05
        a[..., :3] *= (1 + ruga)[..., None]
        im = Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA')
    im = suja(sol(im, 0.3), 0.5)
    if rasga:
        im = borda_rasgada(im, 6, 3)
        a = np.asarray(im).copy()
        for _ in range(R.randint(1, 2)):
            arranca(a, w, h)
        im = Image.fromarray(a, 'RGBA')
    return im


def cartaz(nome, linhas, cor, w=220, h=300, tinta=(30, 28, 30), k=('a', 'dv', 'dv'), faixa=None, tiras=True):
    """Cartaz de poste e muro: título grande, o resto menor. faixa = cor de uma tarja no topo."""
    im = papel(w, h, cor)
    d = ImageDraw.Draw(im)
    y = 12
    if faixa:
        d.rectangle((0, 0, w, h * 0.22), fill=faixa)
        no_meio(d, linhas[0], k[0], (12, 10, w - 12, h * 0.22 - 8), fill=(250, 246, 230))
        y = int(h * 0.25)
        linhas = linhas[1:]
    tams = [0.22, 0.14, 0.09, 0.08, 0.07, 0.07]
    for i, t in enumerate(linhas):
        hh = h * tams[min(i, len(tams) - 1)]
        no_meio(d, t, k[min(i, len(k) - 1)], (14, y, w - 14, y + hh), fill=tinta)
        y += int(hh + 8)
    if tiras and h - y > 44:  # tirinhas de telefone para destacar
        n = 7
        for i in range(n):
            x = i * w / n
            d.line((x, h - 40, x, h), fill=(120, 116, 106), width=1)
            tt = Image.new('RGBA', (40, 14), (0, 0, 0, 0))
            ImageDraw.Draw(tt).text((0, 0), '0000-0067', font=fonte('dv', 8), fill=tinta)
            im.alpha_composite(tt.rotate(90, expand=True), (int(x + 8), h - 42))
    poe(nome, envelhece_papel(im))


def lambe(nome, w=460, h=300):
    """Lambe-lambe: cartaz sobre cartaz, o de baixo já arrancado."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    velhos = [('SHOW', 'rosa'), ('PAGODE', 'amar'), ('CIRCO', 'azul'), ('BAILE', 'verde'), ('FORRÓ', 'lar'), ('67', 'branco')]
    for i in range(9):
        t, c = velhos[(i * 5 + len(nome)) % len(velhos)]
        pw, ph = int(w * R.uniform(0.3, 0.42)), int(h * R.uniform(0.45, 0.62))
        p = papel(pw, ph, c)
        pd = ImageDraw.Draw(p)
        no_meio(pd, t, R.choice(['a', 'b', 't']), (8, 8, pw - 8, ph * 0.4), fill=(30, 26, 30))
        no_meio(pd, 'SÁB 22h\nQUADRA DA VILA', 'dv', (8, ph * 0.5, pw - 8, ph * 0.8), fill=(40, 36, 36))
        im.alpha_composite(envelhece_papel(p), (int((i % 3) * w * 0.31 + R.uniform(0, 20)), int((i // 3) * h * 0.22 + R.uniform(0, 20))))
    poe(nome, borda_rasgada(im, 4, 2))


def oferta(nome, prod, preco, cor='amar', w=180, h=240, k='m'):
    """Cartaz de oferta de mercado, escrito de pincel atômico em papel fluorescente."""
    im = papel(w, h, cor)
    d = ImageDraw.Draw(im)
    no_meio(d, 'OFERTA', 'a', (12, 10, w - 12, h * 0.2), fill=(196, 30, 28))
    d.line((16, h * 0.22, w - 16, h * 0.22 + R.uniform(-3, 3)), fill=(196, 30, 28), width=3)
    letras_tortas(im, prod, k, (12, h * 0.26, w - 12, h * 0.46), (26, 24, 60, 255), None, 3)
    letras_tortas(im, preco, k, (10, h * 0.52, w - 10, h * 0.88), (196, 30, 28, 255), None, 2.5)
    im = envelhece_papel(im, rasga=R.random() < 0.5, cola=False)
    d = ImageDraw.Draw(im, 'RGBA')  # durex nos cantos
    for x in (4, w - 34):
        d.rectangle((x, 0, x + 30, 14), fill=(230, 226, 190, 150))
    poe(nome, im)


def placa_de_seguranca(nome, t, fundo, letra, w, h, figura=None):
    im = Image.new('RGBA', (w, h), fundo + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle((3, 3, w - 4, h - 4), outline=letra + (255,), width=3)
    x0 = 12
    s = h * 0.72
    ox, oy = 14, (h - s) / 2
    if figura == 'saida':  # bonequinho correndo para a porta, desenho nosso
        d.rectangle((ox + s * 0.62, oy, ox + s * 0.98, oy + s), outline=letra, width=3)
        d.ellipse((ox + s * 0.28, oy + s * 0.02, ox + s * 0.42, oy + s * 0.16), fill=letra)
        d.line([(ox + s * 0.34, oy + s * 0.2), (ox + s * 0.30, oy + s * 0.55)], fill=letra, width=5)
        d.line([(ox + s * 0.30, oy + s * 0.55), (ox + s * 0.46, oy + s * 0.72), (ox + s * 0.44, oy + s * 0.95)], fill=letra, width=5)
        d.line([(ox + s * 0.30, oy + s * 0.55), (ox + s * 0.16, oy + s * 0.75), (ox + s * 0.04, oy + s * 0.8)], fill=letra, width=5)
        d.line([(ox + s * 0.33, oy + s * 0.3), (ox + s * 0.5, oy + s * 0.42)], fill=letra, width=4)
        d.line([(ox + s * 0.33, oy + s * 0.3), (ox + s * 0.16, oy + s * 0.38)], fill=letra, width=4)
        x0 = int(ox + s + 8)
    elif figura == 'extintor':
        d.rounded_rectangle((ox + s * 0.2, oy + s * 0.2, ox + s * 0.5, oy + s), 6, fill=letra)
        d.rectangle((ox + s * 0.28, oy + s * 0.06, ox + s * 0.42, oy + s * 0.2), fill=letra)
        d.line([(ox + s * 0.42, oy + s * 0.1), (ox + s * 0.7, oy + s * 0.2), (ox + s * 0.72, oy + s * 0.5)], fill=letra, width=4)
        x0 = int(ox + s * 0.8)
    elif figura == 'fumar':
        d.rectangle((ox + s * 0.15, oy + s * 0.45, ox + s * 0.85, oy + s * 0.58), fill=(30, 30, 30))
        d.ellipse((ox, oy, ox + s, oy + s), outline=(200, 30, 28), width=5)
        d.line((ox + s * 0.15, oy + s * 0.15, ox + s * 0.85, oy + s * 0.85), fill=(200, 30, 28), width=5)
        x0 = int(ox + s + 6)
    no_meio(d, t, 'dv', (x0, 10, w - 12, h - 10), fill=letra)
    im = suja(sol(im, 0.15), 0.4, False)
    for x in (8, w - 8):
        parafuso(im, x, h // 2, 3, cromo=True)
    poe(nome, im)


def etiquetas(nome, w=1024, h=36):
    """Fita de preço da gôndola: trilho amarelo com etiqueta branca de preço a cada tanto."""
    im = Image.new('RGBA', (w, h), (236, 204, 60, 255))
    d = ImageDraw.Draw(im)
    d.line((0, 2, w, 2), fill=(250, 232, 120), width=2)
    d.line((0, h - 3, w, h - 3), fill=(160, 130, 30), width=3)
    x = R.uniform(8, 30)
    while x < w - 70:
        ew = R.uniform(48, 64)
        if R.random() < 0.88:
            d.rectangle((x, 5, x + ew, h - 7), fill=(246, 244, 236))
            p = '%d,%02d' % (R.choice([1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 14, 19]), R.choice([9, 19, 29, 49, 67, 79, 89, 99]))
            d.text((x + 3, 6), 'R$', font=fonte('dv', 8), fill=(60, 60, 60))
            no_meio(d, p, 'dv', (x + 14, 7, x + ew - 3, h - 10), fill=(200, 30, 26))
            for i in range(6):  # código de barras
                bx = x + 3 + i * 1.6
                d.line((bx, h - 16, bx, h - 9), fill=(40, 40, 40), width=1)
            if R.random() < 0.2:  # etiqueta de oferta por cima
                d.rectangle((x + ew * 0.5, 4, x + ew + 4, 14), fill=(220, 40, 30))
        x += ew + R.uniform(20, 90)
    poe(nome, suja(im, 0.3, False))


def mancha(nome, w, h, cor, forte=0.7, grao=10):
    """Mancha de chão. O jogo recorta o alfa (ou tem, ou não tem), então a transparência vai em pontinhos
    espalhados: de perto parece mancha rala, e a borda some aos poucos."""
    n = rng()
    m = manchas(w, h, grao, n) * 0.6 + manchas(w, h, grao * 3, n) * 0.4
    yy, xx = np.mgrid[:h, :w]
    r = np.sqrt(((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2)
    a = np.clip((1 - r) * 1.5 + (m - 0.5) * 1.2, 0, 1) * forte
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    lim = np.tile(bayer, (h // 4 + 1, w // 4 + 1))[:h, :w]
    im = np.zeros((h, w, 4), 'u1')
    im[..., :3] = np.clip(np.array(cor) * (0.85 + 0.3 * m[..., None]), 0, 255)
    im[..., 3] = np.where(a > lim, 255, 0).astype('u1')
    poe(nome, Image.fromarray(im, 'RGBA'))


# ---------- lojas ----------
# nome, fundo, letra, fonte, jeito
Q = [('BOTECO DO JOJO', 'amar', 'vinho', 't', 'pintada'), ('MERCEARIA', 'amar', 'verm', 'a', 'chapa'), ('SALÃO DA CREUZA', 'rosa', 'branco', 'l', 'acrilico'), ('BAR DO NEGUEBA', 'verm', 'creme', 'b', 'neon'), ('BICICLETARIA', 'azul', 'amar', 'a', 'pintada'), ('BORRACHARIA', 'preto', 'branco', 'm', 'pintada'),
     ('AÇAÍ DO MORRO', 'roxo', 'branco', 't', 'lona'), ('BARBEARIA 67', 'preto', 'amar', 'b', 'caixa'), ('DEPÓSITO DE GÁS', 'branco', 'azul', 'a', 'chapa'), ('MERCADINHO', 'verde', 'branco', 'a', 'lona'), ('PASTEL E CALDO', 'creme', 'verm', 't', 'pintada'), ('IGREJA DA PAZ', 'branco', 'azul', 'a', 'acrilico'), ('FRUTARIA', 'verde', 'amar', 'l', 'pintada'), ('CONSERTA-SE TV', 'branco', 'preto', 'm', 'chapa')]
C = [('MERCADO', 'verm', 'branco', 'a', 'caixa'), ('LOTÉRICA', 'azul', 'amar', 'b', 'caixa'), ('FARMÁCIA', 'branco', 'verm', 'a', 'caixa'), ('FITAS E DISCOS', 'roxo', 'branco', 'b', 'neon'), ('PADARIA', 'lar', 'creme', 'l', 'lona'), ('PASTELARIA', 'amar', 'verm', 't', 'acrilico'), ('CÓPIAS', 'branco', 'azul', 'b', 'lona'), ('CHAVEIRO', 'amar', 'preto', 'a', 'chapa'), ('BAZAR', 'ciano', 'branco', 't', 'pintada'), ('AÇOUGUE', 'branco', 'verm', 'b', 'acrilico'),
     ('ADEGA', 'vinho', 'creme', 'l', 'neon'), ('SAPATARIA', 'lar', 'branco', 'a', 'pintada'), ('ÓTICA AURORA', 'verde', 'branco', 'a', 'caixa'), ('MODAS MANDRAKE', 'rosa', 'branco', 'l', 'acrilico'), ('LANCHES', 'verm', 'amar', 'b', 'neon'), ('RELOJOARIA', 'preto', 'creme', 'l', 'acrilico'), ('MÓVEIS', 'azul', 'branco', 'a', 'lona'), ('BANCO MANDRAKE', 'verde', 'branco', 'a', 'caixa'), ('HOTEL AURORA', 'vinho', 'amar', 'a', 'neon'), ('LAN HOUSE', 'azul', 'branco', 'b', 'neon'), ('PAPELARIA', 'ciano', 'amar', 't', 'lona'), ('LIVRARIA', 'verde', 'creme', 'l', 'pintada')]
for t, f, l, k, j in Q + C:
    letreiro(t, t, f, l, k, j)
# as fachadas grandes, nos marcos
G = [('ATACADÃO CÓSMICO', 'lar', 'creme', 'b', None, 'caixa'), ('PROMOÇÃO FINAL: SOBREVIVA', 'verm', 'amar', 'a', None, 'lona'), ('HOSPITAL SANTA AURORA', 'branco', 'verm', 'a', None, 'caixa'), ('FLIPERAMA', 'azul', 'branco', 'b', None, 'neon'), ('ESTAÇÃO MANDRAKE', 'verde', 'branco', 'a', None, 'chapa'), ('POSTO COMETA', 'lar', 'branco', 'b', None, 'caixa'),
     ('OFICINA DO FUSCA', 'amar', 'preto', 'b', None, 'pintada'), ('DORMITÓRIO', 'azul', 'creme', 'a', None, 'chapa'), ('PRESIDENTE DE TUDO', 'verm', 'creme', 'a', 'VOTE 67', 'lona'), ('CONVENIÊNCIA', 'lar', 'branco', 'a', None, 'caixa'), ('QUADRA DA VILA', 'verde', 'amar', 'b', None, 'pintada'), ('PRONTO-SOCORRO', 'verm', 'branco', 'a', None, 'caixa'), ('CEMITÉRIO', 'preto', 'creme', 'l', None, 'chapa'), ('ESTAÇÃO DA CEBOLA', 'vinho', 'creme', 'a', None, 'chapa')]
for t, f, l, k, s, j in G:
    if s:
        poe(t, lona(t, f, l, k, 506, 112, s), 'lona')
    else:
        letreiro(t, t, f, l, k, j, 1.5)
# estrada e rua
for n, t in [('e_centro', 'CENTRO  ↑\nPRAIA  →'), ('e_colegio', 'COLÉGIO MDK\n← 300 m'), ('e_nova', 'CIDADE NOVA\nPORTO  ↑'), ('e_cebola', 'VILA DA CEBOLA\nSERRA  ↑'), ('e_ponte', 'PONTE DA BAÍA\n1 km'), ('e_bemvindo', 'CIDADE MANDRAKE\nSEJA BEM-VINDO')]:
    im = Image.new('RGBA', (440, 130), (18, 88, 52, 255))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((5, 5, 434, 124), 10, outline=(236, 236, 226), width=4)
    no_meio(d, t, 'dv', (24, 16, 416, 114), fill=(240, 240, 230))
    a = np.asarray(im, float).copy()  # película refletiva: grãozinho
    a[..., :3] *= (0.95 + 0.1 * (rng().random((130, 440)) > 0.5))[..., None]
    im = suja(sol(Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA'), 0.15), 0.35)
    d = ImageDraw.Draw(im, 'RGBA')
    if R.random() < 0.6:  # adesivo colado por alguém
        x, y = R.uniform(30, 380), R.uniform(96, 104)
        d.rectangle((x, y, x + 34, y + 14), fill=R.choice([(230, 40, 40, 230), (250, 220, 40, 230), (240, 240, 240, 230)]))
    for x in (60, 380):
        parafuso(im, x, 12, 4, cromo=True)
        parafuso(im, x, 118, 4, cromo=True)
    poe(n, im)
for i, t in enumerate(['RUA 67', 'RUA DO CUSCUZ', 'RUA DA CEBOLA', 'RUA DO RECREIO', 'TRAVESSA DO JOJO', 'RUA DOS MANDRAKES', 'RUA DO PASTEL', 'RUA DA LAJE', 'RUA DO SINAL', 'RUA SETE CEBOLAS', 'AV. BEIRA-MAR', 'AV. DO COLÉGIO', 'RODOVIA DO CEBOLÃO', 'ORLA NOVA']):
    im = Image.new('RGBA', (220, 48), COR['azul'] + (255,))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((3, 3, 216, 44), 5, outline=COR['branco'], width=2)
    no_meio(d, t, 'a', (18, 8, 202, 40), fill=COR['branco'])
    im = suja(sol(descasca(im, 0.05, (60, 58, 56)), 0.2), 0.45)  # esmalte lascado
    parafuso(im, 9, 24, 3)
    parafuso(im, 211, 24, 3)
    poe('r_%d' % i, im)
# plaquinha: papelão escrito à mão, tábua pintada e chapa de preço
for n, t, f, l, k in [('vende', 'VENDE-SE\ntratar aqui', 'branco', 'verm', 'm'), ('fiado', 'FIADO\nSÓ AMANHÃ', 'creme', 'azul', 'm'), ('gelada', 'CALDO\nGELADO 2,00', 'amar', 'verm', 'm'), ('aluga', 'ALUGA-SE\nQUARTO', 'branco', 'preto', 'm'), ('preco', 'COMETA\n5,89', 'lar', 'branco', 'a'), ('show', 'BAILE DO MDK\nSÁBADO 22h', 'roxo', 'amar', 'b'), ('horta', 'CEBOLA\n1,67 o kg', 'verde', 'branco', 'm')]:
    if n in ('preco', 'show'):
        im = Image.new('RGBA', (200, 150), COR[f] + (255,))
        d = ImageDraw.Draw(im)
        d.rectangle((4, 4, 195, 145), outline=COR[l], width=3)
        no_meio(d, t, k, (18, 16, 182, 134), fill=COR[l])
        im = suja(sol(im, 0.2), 0.5)
        cantos(im, 9, 4)
    else:
        kraft = n in ('fiado', 'vende', 'aluga')
        im = papel(200, 150, 'kraft') if kraft else Image.new('RGBA', (200, 150), COR[f] + (255,))
        if not kraft:
            a = np.asarray(im, float).copy()
            a[..., :3] *= (0.9 + 0.12 * np.sin(np.arange(200)[None, :] * 0.2 + manchas(200, 150, 12) * 4))[..., None]  # veio da madeira
            im = Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA')
        tinta = (30, 30, 34, 255) if kraft else COR[l] + (255,)
        letras_tortas(im, t.split('\n')[0], k, (12, 12, 188, 76), (186, 30, 26, 255) if kraft else tinta, None, 4)
        letras_tortas(im, t.split('\n')[1], k, (16, 84, 184, 136), tinta, None, 5)
        im = envelhece_papel(im, rasga=kraft, cola=False)
        if not kraft:
            parafuso(im, 12, 12, 4)
            parafuso(im, 188, 12, 4)
    poe(n, im)
# muro
picho('p_mdk', 'MDK', 't', (232, 150, 22, 255), (120, 40, 14, 255), 420, 230)
picho('p_cebola', 'CEBOLA', 'b', (38, 158, 180, 255), (10, 56, 84, 255), 560, 180)
picho('p_67', '67', 't', (196, 34, 44, 255), (70, 8, 16, 255), 240, 210)
picho('p_mdk2', 'MDK', 's', (236, 236, 226, 255), (150, 30, 120, 255), 340, 200)
picho('p_mandrake', 'MDK MANDRAKE', 'b', (222, 214, 196, 255), (60, 54, 50, 255), 620, 110, 0.1)
picho('p_67b', '67', 'w', (60, 170, 90, 255), (14, 60, 34, 255), 220, 200)
picho('p_vila', 'VILA É VIDA', 's', (240, 200, 60, 255), (30, 60, 140, 255), 480, 150)
picho('p_cebola2', 'CEBOLA', 's', (226, 90, 150, 255), (80, 16, 70, 255), 420, 160)
picho('p_mdk3', 'M.D.K', 'y', (30, 30, 34, 255), (30, 30, 34, 255), 340, 130, 0.0)
picho('p_67c', '67', 'm', (30, 30, 90, 255), (30, 30, 90, 255), 160, 130, 0.0)
picho('p_souza', 'SOUZA VOLTA', 'y', (140, 20, 24, 255), (140, 20, 24, 255), 420, 110, 0.0)
# lojas da etapa 6
for t, f, l, k, j in [('ACADEMIA', 'verm', 'branco', 'a', 'caixa'), ('BONÉ E CIA', 'preto', 'amar', 'b', 'neon'), ('AUTOPEÇAS', 'azul', 'amar', 'a', 'chapa')]:
    letreiro(t, t, f, l, k, j)
# cartazes de muro e de poste
cartaz('c_baile', ['BAILE', 'DO MDK', 'SÁBADO 22h', 'QUADRA DA VILA', 'ENTRADA 6,70'], 'rosa', k=('b', 'b', 'dv'))
cartaz('c_ouro', ['COMPRO', 'OURO', 'PAGO À VISTA', 'RUA DO PASTEL 67'], 'amar', k=('a', 'a', 'dv'))
cartaz('c_cachorro', ['PROCURA-SE', 'CACHORRO', 'atende por CEBOLINHA', 'caramelo, manso', 'RECOMPENSA'], 'branco', k=('a', 'a', 'dv'), faixa=(180, 30, 26))
cartaz('c_curso', ['CURSO DE', 'INFORMÁTICA', 'WINDOWS • INTERNET', 'DIGITAÇÃO', 'LAN DO DANILO'], 'azul', k=('a', 'a', 'dv'))
cartaz('c_frete', ['FRETE', 'MUDANÇA', 'CARRETO BARATO', 'KOMBI DO ZÉ'], 'verde', k=('b', 'a', 'dv'))
cartaz('c_vote', ['VOTE', '67', 'PRESIDENTE DE TUDO', 'o resto é cebola'], 'branco', tinta=(170, 24, 24), k=('a', 't', 'dv'), tiras=False)
cartaz('c_circo', ['CIRCO', 'ESTRELA', 'PALHAÇO PIPOCA', 'TODO DOMINGO'], 'lar', k=('l', 'l', 'dv'), faixa=(40, 50, 120))
cartaz('c_desentope', ['DESENTUPIDORA', '24 HORAS', 'PIA • ESGOTO • RALO', 'SEM QUEBRA-QUEBRA'], 'amar', k=('a', 'a', 'dv'), faixa=(30, 60, 140))
cartaz('c_aluga', ['ALUGA-SE', 'SALÃO', 'TRATAR NO BAR', 'DO NEGUEBA'], 'branco', k=('a', 'a', 'dv'), faixa=(180, 30, 26))
lambe('c_lambe')
lambe('c_lambe2', 380, 260)
# dentro das lojas
for n, p, v, c in [('o_arroz', 'ARROZ 5kg', '19,90', 'amar'), ('o_feijao', 'FEIJÃO 1kg', '7,49', 'lar'), ('o_oleo', 'ÓLEO', '6,67', 'verde'), ('o_cebola', 'CEBOLA kg', '1,67', 'rosa'), ('o_leite', 'LEITE CX', '4,99', 'amar'), ('o_cafe', 'CAFÉ 500g', '14,90', 'lar'), ('o_pao', 'PÃO FRANCÊS', '0,67', 'amar'), ('o_cerveja', 'LATINHA', '3,50', 'verde'), ('o_pinga', 'PINGA DOSE', '2,00', 'rosa'), ('o_sonho', 'SONHO', '3,00', 'verde')]:
    oferta(n, p, v, c)
cartaz('c_leve3', ['LEVE 3', 'PAGUE 2', 'NOS BISCOITOS', 'SELECIONADOS'], 'amar', tinta=(190, 28, 26), k=('a', 'a', 'dv'), tiras=False)
cartaz('c_menor', ['PROIBIDA A VENDA', 'DE BEBIDA ALCOÓLICA', 'A MENORES DE 18 ANOS'], 'branco', w=300, h=160, k=('a', 'a', 'a'), tiras=False)
cartaz('c_cafe', ['CAFÉ', '+ PÃO NA CHAPA', '5,00', 'DAS 6 ÀS 10'], 'lar', k=('l', 'a', 'a'), tiras=False)
cartaz('c_torneio', ['TORNEIO', 'DE SINUCA', 'SEXTA 20h', 'PRÊMIO: 1 ENGRADADO'], 'verde', k=('b', 'a', 'dv'))
placa_de_seguranca('saida', 'SAÍDA', (26, 132, 64), (240, 244, 236), 220, 80, 'saida')
placa_de_seguranca('extintor', 'EXTINTOR', (196, 30, 28), (246, 240, 230), 200, 80, 'extintor')
placa_de_seguranca('fumar', 'PROIBIDO\nFUMAR', (240, 238, 230), (30, 30, 30), 200, 80, 'fumar')
etiquetas('etiquetas')
etiquetas('etiquetas2')
for i, (c, f, g) in enumerate([((120, 100, 72), 0.6, 14), ((96, 90, 80), 0.5, 18), ((140, 118, 70), 0.45, 12), ((104, 110, 84), 0.4, 22)]):
    mancha('mancha%d' % i, 256, 192, c, f, g)
folha.save(SAI + '/letreiros.png', optimize=True)
json.dump(onde, open(SAI + '/letreiros.json', 'w', encoding='utf-8'), ensure_ascii=False)
print(len(onde), 'peças, até', cy + linha, 'de', LH)

# cortina: o que se vê na janela acesa
im = Image.new('RGB', (128, 128), (176, 176, 176))
d = ImageDraw.Draw(im)
for x in range(128):
    c = int(190 + 45 * np.sin(x * 0.55) * (1 if x < 34 or x > 92 else 0.0))
    if x < 34 or x > 92:
        d.line((x, 0, x, 128), fill=(c, int(c * 0.86), int(c * 0.70)))
d.rectangle((0, 0, 128, 10), fill=(150, 120, 90))
im.filter(ImageFilter.GaussianBlur(1)).save(SAI + '/cortina.png')
