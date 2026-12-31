"""Desenha as texturas do colégio. Tudo original, feito por código: python3 assets/colegio/fazer_texturas.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.dirname(os.path.abspath(__file__))
R = np.random.default_rng(67)

def ruido(n, celulas, oitavas=4, seco=.55):
    """Ruído que emenda nas bordas, mais ou menos entre -1 e 1."""
    s = np.zeros((n, n)); f = 1.0
    for o in range(oitavas):
        c = celulas * 2 ** o
        if c > n: break
        g = R.uniform(-1, 1, (c, c)); t = np.arange(n) / n * c; i = t.astype(int); k = t - i; k = k * k * (3 - 2 * k); j = (i + 1) % c
        kx = k[None, :]; ky = k[:, None]
        s += f * ((g[np.ix_(i, i)] * (1 - kx) + g[np.ix_(i, j)] * kx) * (1 - ky) + (g[np.ix_(j, i)] * (1 - kx) + g[np.ix_(j, j)] * kx) * ky); f *= seco
    return s

def cor(c, n): return np.ones((n, n, 3)) * np.array(c, float)
FORA = {'tijolo': .80, 'pedra': .74, 'ardosia': .78, 'laje': .66, 'grama': .66, 'casca': .8}  # no sol do jogo, claro demais estoura
def salva(nome, a):
    a = a * FORA.get(nome, 1)
    Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).save(f'{D}/{nome}.png', optimize=True)
def v(a): return a[..., None]

n = 256; X, Y = np.meshgrid(np.arange(n), np.arange(n))
# tijolo: 4 por 8, um metro e setenta de lado
lin = Y // 32; xx = (X + (lin % 2) * 32) % n; b = xx // 64
tom = R.uniform(.72, 1.12, (8, 4))[lin, b]; quente = R.uniform(-.03, .05, (8, 4))[lin, b]
a = np.stack([.56 * tom + quente, .285 * tom, .20 * tom], -1) * v(1 + ruido(n, 8) * .10 + ruido(n, 64, 2) * .07)
bx = np.minimum(xx % 64, 63 - xx % 64); by = np.minimum(Y % 32, 31 - Y % 32); j = np.minimum(bx, by)
a = np.where(v(j < 2), np.array([.62, .585, .53]) * v(1 + ruido(n, 32, 3) * .12), a * v(np.clip(.8 + (j - 2) * .12, 0, 1)))
salva('tijolo', a)
# pedra clara das molduras
salva('pedra', cor((.80, .765, .69), n) * v(1 + ruido(n, 4, 6, .6) * .09))
# ardósia do telhado
lin = Y // 32; xx = (X + (lin % 2) * 16) % n; b = xx // 32
tom = R.uniform(.8, 1.2, (8, 8))[lin, b]
a = np.array([.36, .385, .42]) * v(tom * (1 + ruido(n, 16) * .12)) * v(np.where((Y % 32 < 3) | (xx % 32 < 1), .62, 1 - (Y % 32) / 32 * .12))
salva('ardosia', a)
# piso xadrez: quatro pedras, dois metros de lado
q = (X // 128 + Y // 128) % 2; m = ruido(n, 4, 6, .62)
a = np.where(v(q == 1), np.array([.80, .74, .62]) * v(1 + m * .09), np.array([.205, .205, .155]) * v(1 + m * .20))
a *= v(np.where((X % 128 < 2) | (Y % 128 < 2), .72, 1)); salva('xadrez', a)
# madeira: tábuas de pé
def madeira(c, tab, forca=.16):
    k = X // tab; f = R.uniform(0, 9, n // tab + 1)[k]; t = R.uniform(.86, 1.12, n // tab + 1)[k]
    veio = np.sin((X * .55 + ruido(n, 4, 3) * 9 + f * 7)) * .5 + ruido(n, 32, 3) * .6
    return np.array(c) * v(t * (1 + veio * forca)) * v(np.where(X % tab < 2, .55, 1))
salva('lambri', madeira((.42, .235, .135), 32)); salva('madeira', madeira((.60, .385, .22), 64))
a = madeira((.56, .37, .22), 32, .12); salva('assoalho', a * v(np.where((Y + (X // 32) * 97) % 256 < 2, .6, 1)))
salva('parede', cor((.86, .80, .66), n) * v(1 + ruido(n, 3, 6, .6) * .045))
salva('teto', cor((.84, .80, .71), n) * v(1 + ruido(n, 4, 5) * .04))
salva('tapete', cor((.60, .10, .10), n) * v(1 + ruido(n, 128, 2) * .13 + ruido(n, 4) * .06))
a = cor((.80, .81, .77), n) * v(1 + ruido(n, 4) * .04); a *= v(np.where((X % 64 < 2) | (Y % 64 < 2), .78, 1)); salva('azulejo', a)
a = cor((.70, .655, .57), n) * v(R.uniform(.92, 1.06, (4, 4))[Y // 64, X // 64] * (1 + ruido(n, 8, 5, .6) * .09)); a *= v(np.where((X % 64 < 2) | (Y % 64 < 2), .70, 1)); salva('laje', a)
a = np.array([.24, .37, .30]) * v(1 + ruido(n, 4, 4) * .05); salva('lousa', a)
salva('metal', cor((.50, .53, .54), n) * v(1 + ruido(n, 8, 5) * .10))
# grama de outono, com folha caída desenhada
g = ruido(512, 5, 6, .62); n2 = 512
a = np.stack([.42 + g * .06, .41 + g * .035, .20 + g * .03], -1) * v(1 + ruido(n2, 128, 2) * .20)
seca = np.clip(ruido(n2, 4, 3) * .9, 0, .6); a = a * v(1 - seca) + np.array([.52, .42, .22]) * v(1 + ruido(n2, 128, 2) * .18) * v(seca)
salva('grama', a)

# ---- com desenho
def fonte(t): return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', t)
def folha(d, x, y, r, ang, c):
    ps = []
    for t in np.linspace(0, 2 * np.pi, 14, endpoint=False):
        u, w = np.cos(t) * r, np.sin(t) * r * .52 * (1 + .25 * np.cos(t)); ps.append((x + u * np.cos(ang) - w * np.sin(ang), y + u * np.sin(ang) + w * np.cos(ang)))
    d.polygon(ps, fill=c); d.line([(x - r * np.cos(ang), y - r * np.sin(ang)), (x + r * np.cos(ang), y + r * np.sin(ang))], fill=tuple(int(k * .75) for k in c[:3]) + (255,), width=2)
# cacho de folhas, quase branco: a cor de cada árvore vem do jogo
im = Image.new('RGBA', (512, 512), (225, 200, 170, 0)); d = ImageDraw.Draw(im)
for _ in range(9):  # galhos finos
    t = R.uniform(0, 6.28); r = R.uniform(150, 215); d.line([(256, 256), (256 + r * np.cos(t), 256 + r * np.sin(t))], fill=(120, 95, 75, 255), width=4)
for k in range(330):
    t = R.uniform(0, 6.28); r = 226 * np.sqrt(R.uniform(0, 1)) * (.80 + .2 * np.sin(t * 5 + 1)); z = R.uniform(.55, 1.0) if k < 190 else R.uniform(.82, 1.0)
    folha(d, 256 + r * np.cos(t), 256 + r * np.sin(t), R.uniform(17, 27), R.uniform(0, 6.28), (int(255 * z), int(238 * z), int(205 * z), 255))
im.resize((256, 256), Image.LANCZOS).save(f'{D}/folhas.png', optimize=True)
# casca de árvore
salva('casca', np.array([.36, .29, .23]) * v(1 + (np.sin(X * .30 + ruido(n, 4) * 5) * .22 + ruido(n, 32, 3) * .22)))
# livros: quatro prateleiras
im = Image.new('RGB', (256, 256), (52, 30, 18)); d = ImageDraw.Draw(im)
cores = [(128, 44, 38), (48, 84, 98), (150, 126, 66), (58, 96, 66), (92, 56, 88), (168, 150, 118), (70, 52, 40), (34, 52, 86)]
for p in range(4):
    x = 6; y1 = p * 64 + 57; d.rectangle([0, y1 + 1, 256, y1 + 7], fill=(96, 58, 34))
    while x < 246:
        l = int(R.integers(5, 13)); h = int(R.integers(34, 50))
        if R.random() < .07: x += int(R.integers(6, 14)); continue
        c = cores[R.integers(0, 8)]; e = R.uniform(.8, 1.15); c = tuple(min(255, int(k * e)) for k in c); x2 = min(x + l, 250)
        d.rectangle([x, y1 - h, x2 - 1, y1], fill=c); d.line([(x, y1 - h), (x, y1)], fill=tuple(int(k * .6) for k in c)); d.line([(x + 1, y1 - h + 8), (x2 - 2, y1 - h + 8)], fill=(200, 172, 96)); x = x2
im.save(f'{D}/livros.png', optimize=True)
# porta de armário, branca para receber cor
im = Image.new('RGB', (128, 256), (205, 215, 210)); d = ImageDraw.Draw(im); d.rectangle([0, 0, 127, 255], outline=(90, 98, 95), width=3); d.rectangle([5, 5, 122, 250], outline=(232, 240, 236), width=2)
for y0 in (26, 206):
    for k in range(4): d.rectangle([32, y0 + k * 9, 96, y0 + 3 + k * 9], fill=(70, 78, 76))
d.rectangle([100, 118, 110, 146], fill=(150, 150, 146)); d.rectangle([38, 74, 88, 92], fill=(238, 232, 210)); im.save(f'{D}/armario.png', optimize=True)
# mostrador do relógio
im = Image.new('RGBA', (512, 512), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.ellipse([2, 2, 510, 510], fill=(40, 34, 28, 255)); d.ellipse([20, 20, 492, 492], fill=(240, 230, 204, 255))
for h in range(60):
    t = h / 60 * 2 * np.pi; r0, w = (196, 9) if h % 5 == 0 else (218, 3); d.line([(256 + r0 * np.sin(t), 256 - r0 * np.cos(t)), (256 + 230 * np.sin(t), 256 - 230 * np.cos(t))], fill=(36, 30, 26, 255), width=w)
for h, t in enumerate(['XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI']):
    f = fonte(40); a = h / 12 * 2 * np.pi; d.text((256 + 164 * np.sin(a), 256 - 164 * np.cos(a)), t, font=f, fill=(36, 30, 26, 255), anchor='mm')
im.resize((256, 256), Image.LANCZOS).save(f'{D}/relogio.png', optimize=True)
# vitral: cinco por cinco, com a cebola no meio
im = Image.new('RGB', (512, 512), (40, 28, 18)); d = ImageDraw.Draw(im); pal = [(255, 214, 140), (232, 128, 92), (128, 184, 204), (255, 236, 188), (150, 190, 150)]
for i in range(6):
    for k in range(6): d.rectangle([i * 85 + 5, k * 85 + 5, i * 85 + 80, k * 85 + 80], fill=pal[(i * 2 + k * 3) % 5])
ceb = [(256, 86), (270, 150), (318, 206), (356, 276), (340, 356), (256, 396), (172, 356), (156, 276), (194, 206), (242, 150)]
d.polygon(ceb, fill=(214, 120, 150)); d.line(ceb + [ceb[0]], fill=(40, 28, 18), width=9)
for s in (-1, 0, 1): d.line([(256 + s * 4, 160), (256 + s * 52, 270), (256 + s * 18, 392)], fill=(40, 28, 18), width=5)
im.filter(ImageFilter.GaussianBlur(.8)).resize((256, 256), Image.LANCZOS).save(f'{D}/vitral.png', optimize=True)
# janela vista de fora (vidro, montantes) e de dentro (vidro leitoso)
for nome, base in (('vidro', (225, 232, 240)), ('leitoso', (250, 248, 240))):
    im = Image.new('RGB', (128, 256), base); d = ImageDraw.Draw(im); a = np.asarray(im).astype(float) / 255
    yy = np.linspace(1.0, .74, 256)[:, None, None]; a = a * yy
    if nome == 'vidro':
        for x0 in (12, 74): a[:, x0:x0 + 18] *= .92
        a[:46] *= 1.0; a[40:200, 4:22] *= .55; a[40:200, 106:124] *= .55  # cortina
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')); d = ImageDraw.Draw(im); m = (112, 108, 98) if nome == 'vidro' else (92, 62, 40)
    d.rectangle([61, 0, 67, 256], fill=m); d.rectangle([0, 82, 128, 87], fill=m); d.rectangle([0, 0, 127, 255], outline=m, width=4); im.save(f'{D}/{nome}.png', optimize=True)
# cartazes e papéis do mural: quatro por dois
im = Image.new('RGB', (512, 256), (170, 128, 82)); a = np.asarray(im) / 255 * v(1 + R.uniform(-.12, .12, (256, 512))); im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')); d = ImageDraw.Draw(im)
for k, (c, t) in enumerate([((226, 200, 96), 'BAILE'), ((120, 168, 190), 'ACHADOS'), ((214, 120, 104), 'AVISO'), ((236, 232, 214), '67'), ((236, 232, 214), 'PROVA'), ((222, 196, 100), 'CORAL'), ((128, 176, 196), 'TIME'), ((238, 236, 224), 'SUMIU')]):
    x = 18 + (k % 4) * 122 + int(R.integers(-6, 6)); y = 14 + (k // 4) * 120 + int(R.integers(-5, 5)); d.rectangle([x + 3, y + 3, x + 95, y + 103], fill=(96, 70, 44)); d.rectangle([x, y, x + 92, y + 100], fill=c); d.text((x + 46, y + 20), t, font=fonte(17), fill=(46, 36, 30), anchor='mm')
    for l in range(5): d.line([(x + 12, y + 44 + l * 10), (x + 80 - (l * 7) % 24, y + 44 + l * 10)], fill=(90, 80, 70), width=2)
    if t == 'SUMIU': d.ellipse([x + 28, y + 38, x + 64, y + 78], fill=(120, 92, 70)); d.rectangle([x + 20, y + 80, x + 72, y + 94], fill=(40, 40, 44))
    d.ellipse([x + 42, y + 2, x + 50, y + 10], fill=(190, 40, 36))
im.save(f'{D}/mural.png', optimize=True)
# lousa com matéria
for nome, linhas in (('lousa_1', ['67 x 67 = 4489', '', 'hoje: prova surpresa', 'cebola tem camadas']), ('lousa_2', ['redacao: 67 linhas', 'tema: onde esta', 'o Souza?', ''])):
    im = Image.open(f'{D}/lousa.png').resize((512, 256)); d = ImageDraw.Draw(im)
    for k, t in enumerate(linhas): d.text((40 + k * 9, 24 + k * 54), t, font=fonte(34), fill=(214, 220, 208))
    d.line([(330, 230), (480, 214)], fill=(190, 200, 188), width=4); im.save(f'{D}/{nome}.png', optimize=True)
