"""Desenha os rostos da gente da rua, no mesmo traço dos bonecos (olho redondo com contorno grosso,
sobrancelha em arco, boca pequena). Tudo original, feito por código: python3 assets/gente/fazer_rostos.py

Cada rosto é um decalque transparente de 256 px que cobre a frente da cabeça, nas mesmas posições das
fotos de rosto de assets/bonecos/gente_N_0.png (sobrancelha em y 74-96, olhos em 101-178 e boca em 269-285,
medidos em 384 px). O nome é rosto_<cor da sobrancelha>_<desenho>.png. Os desenhos estão em DESENHOS, com
as marcas que o jogo usa para escolher (m = homem, f = mulher, c = criança, i = idoso, n = qualquer um).
"""
import os
from PIL import Image, ImageDraw

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "rostos")
K = 4                 # desenha 4 vezes maior e reduz, para a linha sair lisa
T = 384               # medida das fotos originais
FIM = 256             # medida do arquivo
TRACO = (8, 31, 37)
BRANCO = (255, 255, 255)
LABIO = (167, 112, 86)

SOBRANCELHAS = {       # uma para cada grupo de cor de cabelo
    "escuro": (30, 20, 18),
    "castanho": (74, 42, 26),
    "claro": (150, 100, 45),
    "grisalho": (150, 148, 144),
}
IRIS = [(74, 42, 26), (52, 30, 18), (96, 62, 30), (70, 88, 50), (62, 92, 120)]

# desenho: (marcas, olho, íris, boca, extras)
DESENHOS = [
    ("m", "redondo", 0, "linha", []),
    ("m", "calmo", 1, "linha", ["bigode"]),
    ("m", "redondo", 2, "sorriso", ["barba"]),
    ("m", "calmo", 0, "linha", ["grau_quadrado"]),
    ("m", "estreito", 1, "sorriso", ["cavanhaque"]),
    ("f", "cilios", 0, "batom_vermelho", []),
    ("f", "cilios", 2, "sorriso_rosa", ["pinta"]),
    ("f", "cilios", 3, "batom_vinho", ["grau_redondo"]),
    ("f", "calmo_cilios", 1, "linha_rosa", []),
    ("n", "redondo", 4, "sorriso", []),
    ("n", "estreito", 0, "linha", ["escuro"]),
    ("c", "grande", 0, "sorriso", ["sardas", "bochecha"]),
    ("c", "grande", 2, "aberta", ["bochecha"]),
    ("c", "grande", 1, "linha", []),
    ("i", "calmo", 0, "linha", ["rugas", "grau_redondo"]),
    ("i", "calmo", 2, "sorriso", ["rugas"]),
    ("i", "calmo_cilios", 0, "linha_rosa", ["rugas", "grau_quadrado"]),
]


def p(x, y):
    return (x * K, y * K)


def caixa(x0, y0, x1, y1):
    return [x0 * K, y0 * K, x1 * K, y1 * K]


def olho(im, cx, cy, tipo, iris, lado):
    """Olho com contorno, íris, pupila e brilho. lado = -1 à esquerda da foto, 1 à direita."""
    camada = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(camada, "RGBA")
    rx, ry = (34, 40) if tipo == "grande" else (32, 37)
    if tipo == "estreito":
        ry = 30
    d.ellipse(caixa(cx - rx, cy - ry, cx + rx, cy + ry), fill=BRANCO, outline=TRACO, width=7 * K)
    ir = 24 if tipo == "grande" else 21
    d.ellipse(caixa(cx - ir + 2, cy - ir + 4, cx + ir + 2, cy + ir + 4), fill=IRIS[iris])
    d.ellipse(caixa(cx - 11 + 2, cy - 11 + 4, cx + 11 + 2, cy + 11 + 4), fill=(12, 28, 32))
    d.ellipse(caixa(cx + 4, cy - 9, cx + 14, cy + 1), fill=BRANCO)
    topo = cy - ry + 4
    if tipo.startswith("calmo"):  # meio fechado, de quem está tranquilo ou cansado: apaga a parte de cima
        ImageDraw.Draw(camada).rectangle(caixa(cx - rx - 8, cy - ry - 8, cx + rx + 8, cy - 8), fill=(0, 0, 0, 0))  # sem mistura: apaga
        d = ImageDraw.Draw(camada, "RGBA")
        d.line([p(cx - rx - 4, cy - 8), p(cx + rx + 4, cy - 8)], fill=TRACO, width=8 * K)
        topo = cy - 8
    else:  # pálpebra de cima: um traço grosso que passa um pouco do olho
        d.arc(caixa(cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), 200, 340, fill=TRACO, width=9 * K)
    if "cilios" in tipo:
        fora = cx + lado * rx
        for k in range(3):
            d.line([p(fora - lado * (4 + k * 9), topo - 2 + k * 2), p(fora + lado * (10 - k * 2), topo - 12 - k * 2)], fill=TRACO, width=5 * K)
    im.alpha_composite(camada)


def sobrancelha(d, cx, cy, cor, tipo, lado):
    grossa = 13 if tipo in ("m",) else (8 if tipo in ("f",) else 10)
    sobe = -6 if tipo == "f" else 0
    d.arc(caixa(cx - 42, cy - 8 + sobe, cx + 42, cy + 40 + sobe), 205, 335, fill=cor, width=grossa * K)


def boca(d, tipo):
    cx, cy = 192, 277
    if tipo in ("linha", "linha_rosa"):
        cor = (190, 110, 105) if tipo == "linha_rosa" else LABIO
        d.ellipse(caixa(cx - 30, cy - 5, cx + 30, cy + 8), fill=cor)
        d.line([p(cx - 38, cy), p(cx + 38, cy)], fill=TRACO, width=5 * K)
    elif tipo in ("sorriso", "sorriso_rosa"):
        cor = (195, 105, 110) if tipo == "sorriso_rosa" else LABIO
        d.chord(caixa(cx - 34, cy - 22, cx + 34, cy + 14), 10, 170, fill=cor)
        d.arc(caixa(cx - 38, cy - 26, cx + 38, cy + 14), 15, 165, fill=TRACO, width=5 * K)
    elif tipo.startswith("batom"):
        cor = (180, 30, 40) if tipo == "batom_vermelho" else (110, 25, 45)
        d.ellipse(caixa(cx - 32, cy - 9, cx + 32, cy + 12), fill=cor)
        d.line([p(cx - 34, cy + 1), p(cx + 34, cy + 1)], fill=(60, 10, 20), width=4 * K)
    elif tipo == "aberta":
        d.chord(caixa(cx - 28, cy - 18, cx + 28, cy + 22), 0, 180, fill=(120, 40, 40), outline=TRACO, width=5 * K)
        d.rectangle(caixa(cx - 18, cy + 1, cx + 18, cy + 6), fill=BRANCO)


def extras(d, lista, cor_pelo):
    for e in lista:
        if e == "bigode":
            d.chord(caixa(150, 236, 234, 280), 180, 360, fill=cor_pelo)
        elif e == "barba":  # barba por fazer: sombra no queixo e na bochecha de baixo, sem tapar a boca
            d.ellipse(caixa(62, 150, 322, 374), fill=cor_pelo + (105,))
            ImageDraw.Draw(d._image).ellipse(caixa(92, 96, 292, 262), fill=(0, 0, 0, 0))  # sem mistura: apaga a bochecha de cima
            ImageDraw.Draw(d._image).ellipse(caixa(146, 258, 238, 296), fill=(0, 0, 0, 0))  # sem mistura: apaga
        elif e == "cavanhaque":
            d.chord(caixa(160, 240, 224, 276), 180, 360, fill=cor_pelo)
            d.polygon([p(170, 298), p(214, 298), p(204, 340), p(180, 340)], fill=cor_pelo)
        elif e == "pinta":
            d.ellipse(caixa(236, 238, 244, 246), fill=(70, 40, 30))
        elif e == "sardas":
            for x, y in [(80, 215), (98, 225), (70, 232), (112, 212), (272, 215), (290, 225), (304, 232), (260, 212), (88, 240), (296, 240)]:
                d.ellipse(caixa(x - 3, y - 3, x + 3, y + 3), fill=(170, 100, 70, 220))
        elif e == "bochecha":
            for x in (88, 296):
                d.ellipse(caixa(x - 26, 212, x + 26, 244), fill=(235, 120, 110, 90))
        elif e == "rugas":
            for x, s in ((116, -1), (268, 1)):
                d.arc(caixa(x - 30, 176, x + 30, 206), 20, 160, fill=(120, 80, 60, 200), width=3 * K)
                d.line([p(x + s * 42, 140), p(x + s * 54, 134)], fill=(120, 80, 60, 200), width=3 * K)
                d.line([p(x + s * 42, 150), p(x + s * 55, 153)], fill=(120, 80, 60, 200), width=3 * K)
            d.arc(caixa(140, 44, 244, 74), 200, 340, fill=(120, 80, 60, 170), width=3 * K)
            for x, s in ((150, -1), (234, 1)):
                d.line([p(x, 250), p(x + s * 10, 290)], fill=(120, 80, 60, 170), width=3 * K)
        elif e in ("grau_redondo", "grau_quadrado", "escuro"):
            for cx in (116, 268):
                if e == "grau_redondo":
                    d.ellipse(caixa(cx - 48, 96, cx + 48, 190), outline=(40, 30, 25), width=7 * K)
                elif e == "grau_quadrado":
                    d.rounded_rectangle(caixa(cx - 52, 102, cx + 52, 184), radius=14 * K, outline=(30, 30, 35), width=8 * K)
                else:
                    d.rounded_rectangle(caixa(cx - 54, 98, cx + 54, 182), radius=22 * K, fill=(20, 24, 28, 245), outline=(10, 10, 12), width=7 * K)
                    d.line([p(cx - 30, 118), p(cx - 10, 112)], fill=(120, 130, 140), width=5 * K)
            d.line([p(164, 132), p(220, 132)], fill=(30, 30, 35), width=7 * K)
            d.line([p(64, 130), p(26, 122)], fill=(30, 30, 35), width=7 * K)
            d.line([p(320, 130), p(358, 122)], fill=(30, 30, 35), width=7 * K)


def rosto(grupo, desenho):
    marcas, tipo_olho, iris, tipo_boca, ex = desenho
    im = Image.new("RGBA", (T * K, T * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    cor = SOBRANCELHAS[grupo]
    extras(d, [e for e in ex if e in ("bochecha", "sardas", "rugas", "barba")], cor)
    for cx, lado in ((116, -1), (268, 1)):
        olho(im, cx, 142, tipo_olho, iris, lado)
    d = ImageDraw.Draw(im, "RGBA")
    for cx, lado in ((116, -1), (268, 1)):
        sobrancelha(d, cx, 86, cor, marcas, lado)
    boca(d, tipo_boca)
    extras(d, [e for e in ex if e not in ("bochecha", "sardas", "rugas", "barba")], cor)
    return im.resize((FIM, FIM), Image.LANCZOS)


if __name__ == "__main__":
    os.makedirs(D, exist_ok=True)
    for g in SOBRANCELHAS:
        for i, des in enumerate(DESENHOS):
            rosto(g, des).save(f"{D}/rosto_{g}_{i}.png", optimize=True)
    with open(f"{D}/desenhos.txt", "w") as f:
        f.write("# número do desenho -> marcas (m homem, f mulher, c criança, i idoso, n qualquer um); lido por gente_visual.gd\n")
        for i, des in enumerate(DESENHOS):
            f.write(f"{i} {des[0]}\n")
    print(len(SOBRANCELHAS) * len(DESENHOS), "rostos em", D)
