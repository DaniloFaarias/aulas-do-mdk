#!/usr/bin/env python3
"""Pinta os letreiros, as placas e as pichações da cidade numa folha só: letreiros.png e letreiros.json.

Uso: python3 assets/predios/fonte/letreiros.py <pasta com as fontes>
As fontes são do Google Fonts (OFL e Apache); no jogo só entra a imagem.
"""
import json, os, random, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
F = sys.argv[1]
R = random.Random(67)
L = 2048
folha = Image.new('RGBA', (L, L), (0, 0, 0, 0))
onde, cx, cy, linha = {}, 2, 2, 0
FONTES = dict(b='Bungee-Regular', l='Lobster-Regular', a='Anton-Regular', t='TitanOne-Regular', m='PermanentMarker-Regular', s='SedgwickAveDisplay-Regular', y='RubikSprayPaint-Regular', w='RubikWetPaint-Regular')
COR = dict(verm=(168, 38, 30), azul=(28, 78, 132), verde=(28, 104, 66), amar=(226, 172, 38), bege=(226, 214, 186), preto=(34, 32, 34), roxo=(94, 48, 112), lar=(206, 104, 34), branco=(236, 232, 220), ciano=(44, 138, 150), rosa=(206, 96, 122), vinho=(98, 28, 36), creme=(240, 226, 178))


def poe(nome, im):
    global cx, cy, linha
    w, h = im.size
    if cx + w + 2 > L:
        cx, cy, linha = 2, cy + linha + 4, 0
    assert cy + h < L, nome
    folha.paste(im, (cx, cy))
    onde[nome] = [round(cx / L, 5), round(cy / L, 5), round(w / L, 5), round(h / L, 5), round(w / h, 3)]
    cx += w + 4
    linha = max(linha, h)


def fonte(k, tam):
    return ImageFont.truetype('%s/%s.ttf' % (F, FONTES[k]), tam)


def cabe(d, t, k, w, h):
    tam = int(h * 1.3)
    while tam > 6:
        f = fonte(k, tam)
        x0, y0, x1, y1 = d.multiline_textbbox((0, 0), t, font=f, align='center', spacing=2)
        if x1 - x0 <= w and y1 - y0 <= h:
            return f, (x0, y0, x1, y1)
        tam -= 1
    raise ValueError(t)


def gasta(im, k=0.10):
    """Sol, chuva e poeira."""
    w, h = im.size
    n = np.random.default_rng(R.randrange(9999))
    b = Image.fromarray((n.random((h // 6 + 1, w // 6 + 1)) * 255).astype('u1')).resize((w, h), Image.BICUBIC)
    a = np.asarray(im, float)
    a[..., :3] *= (1 - k + np.asarray(b, float)[..., None] / 255 * k * 1.6)
    risco = n.random(w)
    a[..., :3] *= 1 - (np.linspace(0, 1, h)[:, None] * (risco > 0.86) * 0.12)[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA')


def placa(nome, t, fundo, letra, k, w=336, h=67, borda=None, sombra=True, sub=None):
    im = Image.new('RGBA', (w, h), (*COR[fundo], 255))
    d = ImageDraw.Draw(im)
    if borda:
        d.rectangle((3, 3, w - 4, h - 4), outline=COR[borda], width=4)
    hh = h * (0.52 if sub else 0.66)
    f, (x0, y0, x1, y1) = cabe(d, t, k, w * 0.88, hh)
    x, y = (w - (x1 - x0)) / 2 - x0, (h * (0.76 if sub else 1.0) - (y1 - y0)) / 2 - y0
    if sombra:
        d.multiline_text((x + 3, y + 3), t, font=f, fill=(20, 18, 18, 255), align='center', spacing=2)
    d.multiline_text((x, y), t, font=f, fill=COR[letra], align='center', spacing=2)
    if sub:
        f, (x0, y0, x1, y1) = cabe(d, sub, 'a', w * 0.8, h * 0.17)
        d.text(((w - x1 + x0) / 2 - x0, h * 0.70 - y0), sub, font=f, fill=COR[letra])
    poe(nome, gasta(im))


def picho(nome, t, k, c, c2, w, h, torto=0.18):
    """Letra de spray com contorno e sombra, no muro."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    f, (x0, y0, x1, y1) = cabe(d, t, k, w * 0.80, h * 0.80)
    x, y = (w - (x1 - x0)) / 2 - x0, (h - (y1 - y0)) / 2 - y0
    e = max(2, h // 34)
    d.multiline_text((x + e * 2.4, y + e * 2.4), t, font=f, fill=(12, 12, 14, 255), stroke_width=e, stroke_fill=(12, 12, 14, 255), align='center', spacing=2)
    d.multiline_text((x, y), t, font=f, fill=c, stroke_width=e, stroke_fill=c2, align='center', spacing=2)
    alto = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(alto).multiline_text((x, y), t, font=f, fill=tuple(min(255, int(v * 1.12 + 8)) for v in c[:3]) + (255,), align='center', spacing=2)
    faixa = Image.fromarray((np.linspace(1, 0, h)[:, None].repeat(w, 1) * 170).astype('u1'))
    alto.putalpha(ImageChops.multiply(alto.getchannel('A'), faixa))
    im.alpha_composite(alto)
    im = im.transform((w, h), Image.AFFINE, (1, torto, -torto * h / 2, 0, 1, 0), Image.BICUBIC)
    a = np.asarray(im).copy()
    falha = np.random.default_rng(R.randrange(999)).random((h, w)) < 0.02
    a[falha, 3] = 0
    poe(nome, Image.fromarray(a, 'RGBA'))


# lojas da quebrada
Q = [('BOTECO DO JOJO', 'amar', 'vinho', 't'), ('MERCEARIA', 'amar', 'verm', 'a'), ('SALÃO DA CREUZA', 'rosa', 'branco', 'l'), ('BAR DO NEGUEBA', 'verm', 'creme', 'b'), ('BICICLETARIA', 'azul', 'amar', 'a'), ('BORRACHARIA', 'preto', 'branco', 'm'),
     ('AÇAÍ DO MORRO', 'roxo', 'branco', 't'), ('BARBEARIA 67', 'preto', 'amar', 'b'), ('DEPÓSITO DE GÁS', 'branco', 'azul', 'a'), ('MERCADINHO', 'verde', 'branco', 'a'), ('PASTEL E CALDO', 'creme', 'verm', 't'), ('IGREJA DA PAZ', 'branco', 'azul', 'a'), ('FRUTARIA', 'verde', 'amar', 'l'), ('CONSERTA-SE TV', 'branco', 'preto', 'm')]
# lojas do centro
C = [('MERCADO', 'verm', 'branco', 'a'), ('LOTÉRICA', 'azul', 'amar', 'b'), ('FARMÁCIA', 'branco', 'verm', 'a'), ('FITAS E DISCOS', 'roxo', 'branco', 'b'), ('PADARIA', 'lar', 'creme', 'l'), ('PASTELARIA', 'amar', 'verm', 't'), ('CÓPIAS', 'branco', 'azul', 'b'), ('CHAVEIRO', 'amar', 'preto', 'a'), ('BAZAR', 'ciano', 'branco', 't'), ('AÇOUGUE', 'branco', 'verm', 'b'),
     ('ADEGA', 'vinho', 'creme', 'l'), ('SAPATARIA', 'lar', 'branco', 'a'), ('ÓTICA AURORA', 'verde', 'branco', 'a'), ('MODAS MANDRAKE', 'rosa', 'branco', 'l'), ('LANCHES', 'verm', 'amar', 'b'), ('RELOJOARIA', 'preto', 'creme', 'l'), ('MÓVEIS', 'azul', 'branco', 'a'), ('BANCO MANDRAKE', 'verde', 'branco', 'a'), ('HOTEL AURORA', 'vinho', 'amar', 'a'), ('LAN HOUSE', 'azul', 'branco', 'b'), ('PAPELARIA', 'ciano', 'amar', 't'), ('LIVRARIA', 'verde', 'creme', 'l')]
for t, f, l, k in Q + C:
    placa(t, t, f, l, k, borda=l if R.random() < 0.5 else None)
G = [('ATACADÃO CÓSMICO', 'lar', 'creme', 'b', None), ('PROMOÇÃO FINAL: SOBREVIVA', 'verm', 'amar', 'a', None), ('HOSPITAL SANTA AURORA', 'branco', 'verm', 'a', None), ('FLIPERAMA', 'azul', 'branco', 'b', None), ('ESTAÇÃO MANDRAKE', 'verde', 'branco', 'a', None), ('POSTO COMETA', 'lar', 'branco', 'b', None),
     ('OFICINA DO FUSCA', 'amar', 'preto', 'b', None), ('DORMITÓRIO', 'azul', 'creme', 'a', None), ('PRESIDENTE DE TUDO', 'verm', 'creme', 'a', 'VOTE 67'), ('CONVENIÊNCIA', 'lar', 'branco', 'a', None), ('QUADRA DA VILA', 'verde', 'amar', 'b', None), ('PRONTO-SOCORRO', 'verm', 'branco', 'a', None), ('CEMITÉRIO', 'preto', 'creme', 'l', None), ('ESTAÇÃO DA CEBOLA', 'vinho', 'creme', 'a', None)]
for t, f, l, k, s in G:
    placa(t, t, f, l, k, 506, 84, l, sub=s)
# estrada e rua
for n, t in [('e_centro', 'CENTRO  ↑\nPRAIA  →'), ('e_colegio', 'COLÉGIO MDK\n← 300 m'), ('e_nova', 'CIDADE NOVA\nPORTO  ↑'), ('e_cebola', 'VILA DA CEBOLA\nSERRA  ↑'), ('e_ponte', 'PONTE DA BAÍA\n1 km'), ('e_bemvindo', 'CIDADE MANDRAKE\nSEJA BEM-VINDO')]:
    im = Image.new('RGBA', (440, 130), (18, 88, 52, 255))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((5, 5, 434, 124), 10, outline=(236, 236, 226), width=4)
    dv = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 40)
    x0, y0, x1, y1 = d.multiline_textbbox((0, 0), t, font=dv, align='center')
    if x1 - x0 > 400:
        dv = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', int(40 * 400 / (x1 - x0)))
        x0, y0, x1, y1 = d.multiline_textbbox((0, 0), t, font=dv, align='center')
    d.multiline_text(((440 - x1 + x0) / 2 - x0, (130 - y1 + y0) / 2 - y0), t, font=dv, fill=(240, 240, 230), align='center')
    poe(n, gasta(im, 0.05))
for i, t in enumerate(['RUA 67', 'RUA DO CUSCUZ', 'RUA DA CEBOLA', 'RUA DO RECREIO', 'TRAVESSA DO JOJO', 'RUA DOS MANDRAKES', 'RUA DO PASTEL', 'RUA DA LAJE', 'RUA DO SINAL', 'RUA SETE CEBOLAS', 'AV. BEIRA-MAR', 'AV. DO COLÉGIO', 'RODOVIA DO CEBOLÃO', 'ORLA NOVA']):
    placa('r_%d' % i, t, 'azul', 'branco', 'a', 220, 48, 'branco', False)
for n, t, f, l, k in [('vende', 'VENDE-SE\ntratar aqui', 'branco', 'verm', 'm'), ('fiado', 'FIADO\nSÓ AMANHÃ', 'creme', 'azul', 'm'), ('gelada', 'CALDO\nGELADO 2,00', 'amar', 'verm', 'm'), ('aluga', 'ALUGA-SE\nQUARTO', 'branco', 'preto', 'm'), ('preco', 'COMETA\n5,89', 'lar', 'branco', 'a'), ('show', 'BAILE DO MDK\nSÁBADO 22h', 'roxo', 'amar', 'b'), ('horta', 'CEBOLA\n1,67 o kg', 'verde', 'branco', 'm')]:
    placa(n, t, f, l, k, 200, 150, l, False)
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
# lojas da etapa 6: no fim da folha, para não mexer no lugar das outras
for t, f, l, k in [('ACADEMIA', 'verm', 'branco', 'a'), ('BONÉ E CIA', 'preto', 'amar', 'b'), ('AUTOPEÇAS', 'azul', 'amar', 'a')]:
    placa(t, t, f, l, k, borda=l)
folha.save(SAI + '/letreiros.png', optimize=True)
json.dump(onde, open(SAI + '/letreiros.json', 'w', encoding='utf-8'), ensure_ascii=False)
print(len(onde), 'peças, até', cy + linha)

# cortina: o que se vê na janela acesa
im = Image.new('RGB', (128, 128), (176, 176, 176))
d = ImageDraw.Draw(im)
for x in range(128):
    c = int(190 + 45 * np.sin(x * 0.55) * (1 if x < 34 or x > 92 else 0.0))
    if x < 34 or x > 92:
        d.line((x, 0, x, 128), fill=(c, int(c * 0.86), int(c * 0.70)))
d.rectangle((0, 0, 128, 10), fill=(150, 120, 90))
im.filter(ImageFilter.GaussianBlur(1)).save(SAI + '/cortina.png')
