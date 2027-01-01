"""Peças do gerador de carros: malha, pintura em baixa resolução e gravação em .glb e .png.
Tudo aqui usa metros, com a frente em -z, x para a direita e o chão em y = 0 (como no Godot)."""
import json, math, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ESCALA = 4            # cada ponto da pintura vira 4x4 na textura final
FAROL, LANTERNA, RE = (1, 0, 0), (0, 1, 0), (0, 0, 1)

def linear(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)

def recorta(poli, dist):
    """Corta um polígono de vetores pela função dist: fica o lado >= 0."""
    r = []
    for i, a in enumerate(poli):
        b = poli[(i + 1) % len(poli)]
        da, db = dist(a), dist(b)
        if da >= 0:
            r.append(a)
        if (da >= 0) != (db >= 0):
            r.append(a + (b - a) * (da / (da - db)))
    return r

def leque(poli):
    return [(poli[0], poli[i], poli[i + 1]) for i in range(1, len(poli) - 1)]

def fatia(tris, dist):
    """Corta triângulos numa superfície dist = 0 e devolve os dois lados."""
    r = []
    for t in tris:
        for s in (1, -1):
            r += leque(recorta(list(t), lambda p: s * dist(p)))
    return [t for t in r if np.linalg.norm(np.cross(t[1][:3] - t[0][:3], t[2][:3] - t[0][:3])) > 1e-9]

def orelhas(p):
    """Triangula um polígono plano qualquer (lista de (a, b)); devolve índices no sentido anti-horário."""
    n = len(p)
    area = sum(p[i][0] * p[(i + 1) % n][1] - p[(i + 1) % n][0] * p[i][1] for i in range(n))
    idx = list(range(n)) if area > 0 else list(range(n))[::-1]
    cz = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    r = []
    while len(idx) > 3:
        for k in range(len(idx)):
            i, j, l = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            if cz(p[i], p[j], p[l]) <= 1e-9:
                continue
            if any(cz(p[i], p[j], p[m]) >= -1e-9 and cz(p[j], p[l], p[m]) >= -1e-9 and cz(p[l], p[i], p[m]) >= -1e-9 for m in idx if m not in (i, j, l)):
                continue
            r.append((i, j, l))
            idx.pop(k)
            break
        else:
            idx.pop(0)
    return r + [tuple(idx)]


class Pintura:
    """Quatro camadas pequenas: brilho da tinta, desenho que não muda de cor, onde é desenho e onde é vidro."""
    def __init__(s, larg, alto):
        s.w, s.h = larg, alto
        s.tinta = np.full((alto, larg), .72)
        s.cor = np.zeros((alto, larg, 3))
        s.mostra = np.zeros((alto, larg))
        s.vidro = np.zeros((alto, larg))
        s.letras = []

    def _mascara(s, poli):
        im = Image.new('L', (s.w * 4, s.h * 4))
        ImageDraw.Draw(im).polygon([(x * 4, y * 4) for x, y in poli], fill=255)
        return np.asarray(im.resize((s.w, s.h), Image.BOX)) > 127

    def det(s, poli, cor):
        m = s._mascara(poli)
        s.cor[m] = cor
        s.mostra[m] = 1
        s.vidro[m] = 0

    def limpa(s, poli, brilho=.62):
        m = s._mascara(poli)
        s.mostra[m] = 0
        s.vidro[m] = 0
        s.tinta[m] = brilho

    def janela(s, poli):
        m = s._mascara(poli)
        s.cor[m] = (.10, .13, .14)
        s.mostra[m] = 1
        s.vidro[m] = 1

    def risco(s, a, b, brilho=.55, grosso=1):
        a, b = np.array(a, float), np.array(b, float)
        for k in np.linspace(0, 1, int(np.abs(b - a).max() * 2) + 2):
            x, y = a + (b - a) * k
            for i in range(grosso):
                for j in range(grosso):
                    xi, yi = int(x) + i, int(y) + j
                    if 0 <= xi < s.w and 0 <= yi < s.h:
                        s.tinta[yi, xi] = brilho * .72

    def letra(s, texto, x, y, alto, cor, gira=0, larg=None):
        """Letra é desenhada já na resolução final, senão vira borrão."""
        s.letras.append((texto, x, y, alto, cor, gira, larg))

    def grava(s, caminho):
        """_tinta.png: cinza que multiplica a cor, furado no vidro. _desenho.png: o resto, com transparência."""
        def sobe(a):
            im = Image.fromarray(a.astype(np.float32), 'F')
            return np.asarray(im.resize((s.w * ESCALA, s.h * ESCALA), Image.BICUBIC))
        cor = s.cor.copy()          # a cor do desenho vaza para fora, para a borda não escurecer
        tem = s.mostra > 0
        for _ in range(3):
            viz = np.zeros_like(cor)
            n = np.zeros(tem.shape)
            for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                r = np.roll(tem, (dy, dx), (0, 1))
                viz += np.roll(cor, (dy, dx), (0, 1)) * r[..., None]
                n += r
            novo = ~tem & (n > 0)
            cor[novo] = viz[novo] / n[novo][:, None]
            tem |= novo
        c = np.stack([sobe(cor[..., i]) for i in range(3)], -1) * .86     # a luz do jogo é forte: tudo um tom abaixo
        m = np.clip(sobe(s.mostra), 0, 1)
        t = np.clip(sobe(s.tinta), 0, 1) * .68
        v = Image.fromarray((np.clip(sobe(s.vidro), 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.6))
        v = np.clip((np.asarray(v) / 255.0 - .5) * 2.5 + .5, 0, 1)      # borda da janela sem serrilhado
        des = Image.fromarray((np.dstack([np.clip(c, 0, 1), m]) * 255).round().astype(np.uint8), 'RGBA')
        for texto, x, y, alto, corl, gira, larg in s.letras:
            from PIL import ImageFont
            f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 64)
            q = f.getbbox(texto)
            im = Image.new('L', (q[2] - q[0] + 8, q[3] - q[1] + 8))
            ImageDraw.Draw(im).text((4 - q[0], 4 - q[1]), texto, 255, font=f)
            h = alto * ESCALA
            im = im.resize((max(1, int((larg * ESCALA) if larg else im.width * h / im.height)), int(h)), Image.LANCZOS)
            if gira:
                im = im.rotate(gira, expand=True) if gira != 'espelho' else im.transpose(Image.FLIP_LEFT_RIGHT)
            tinta = Image.new('RGBA', im.size, tuple(int(k * 255) for k in corl) + (255,))
            onde = (int(x * ESCALA - im.width / 2), int(y * ESCALA - im.height / 2))
            base = des.crop((*onde, onde[0] + im.width, onde[1] + im.height))
            base.paste(tinta, (0, 0), im)
            a = np.maximum(np.asarray(base)[..., 3], np.asarray(im))
            base.putalpha(Image.fromarray(a))
            des.paste(base, onde)
        des.save(caminho + '_desenho.png', optimize=True)
        cinza = (srgb(t) * 255).round().astype(np.uint8)
        Image.fromarray(np.dstack([cinza, 255 - (v * 255).round().astype(np.uint8)]), 'LA').save(caminho + '_tinta.png', optimize=True)
        s.furo = v


class Malha:
    """Triângulos por material. 'tinta' usa a pintura; 'cor' tem a cor em cada ponta; 'luz' diz qual lâmpada é.
    giro_v e giro_a: giroflex vermelho e azul; giro_l (laranja) e giro_b (branco): luzes de serviço."""
    def __init__(s):
        s.tinta, s.cor, s.luz, s.giro_v, s.giro_a, s.vidro = [], [], [], [], [], []
        s.giro_l, s.giro_b = [], []

    def quad(s, a, b, c, d, cor):
        a, b, c, d = (np.array(p, float) for p in (a, b, c, d))
        s.cor += [((a, b, c), cor), ((a, c, d), cor)]

    def caixa(s, tam, p, cor, gira=0.0, onde=None):
        """gira: em torno de x, em radianos."""
        h, p = np.array(tam) / 2, np.array(p, float)
        ca, sa = math.cos(gira), math.sin(gira)
        q = lambda x, y, z: p + np.array([x * h[0], y * h[1] * ca - z * h[2] * sa, y * h[1] * sa + z * h[2] * ca])
        for a, b, c, d in (((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)),
                           ((1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)), ((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)),
                           ((-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1))):
            s.quad(q(*a), q(*b), q(*c), q(*d), cor)

    def tubo(s, a, b, ra, rb, cor, lados=8, tampa=True):
        a, b = np.array(a, float), np.array(b, float)
        e = (b - a) / np.linalg.norm(b - a)
        u = np.cross(e, [0, 1, 0] if abs(e[1]) < .9 else [1, 0, 0])
        u /= np.linalg.norm(u)
        w = np.cross(e, u)
        an = lambda c, r: [c + (u * math.cos(k * math.tau / lados) + w * math.sin(k * math.tau / lados)) * r for k in range(lados)]
        A, B = an(a, ra), an(b, rb)
        for k in range(lados):
            j = (k + 1) % lados
            s.quad(A[k], A[j], B[j], B[k], cor)
            if tampa:
                s.cor += [((a, A[j], A[k]), cor), ((b, B[k], B[j]), cor)]

    def rosca(s, c, r, g, cor, inclina=0.0, lados=12):
        """Volante."""
        c = np.array(c, float)
        ci, si = math.cos(inclina), math.sin(inclina)
        def q(a, t):
            x, y, z = math.cos(a) * (r + g * math.cos(t)), math.sin(a) * (r + g * math.cos(t)), g * math.sin(t)
            return c + np.array([x, y * ci - z * si, y * si + z * ci])
        for i in range(lados):
            for j in range(4):
                a0, a1, t0, t1 = i * math.tau / lados, (i + 1) * math.tau / lados, j * math.tau / 4, (j + 1) * math.tau / 4
                s.quad(q(a0, t0), q(a1, t0), q(a1, t1), q(a0, t1), cor)

    def lampada(s, poli_uv, qual, fora=.004, filtro=None):
        """Recorta da lataria o pedaço que está dentro do polígono da textura (em 0..1) e o põe um fio para fora."""
        area = sum(poli_uv[i][0] * poli_uv[(i + 1) % len(poli_uv)][1] - poli_uv[(i + 1) % len(poli_uv)][0] * poli_uv[i][1] for i in range(len(poli_uv)))
        if area < 0:
            poli_uv = poli_uv[::-1]
        for t in s.tinta:
            if filtro and not filtro(t):
                continue
            p = list(t)
            for i, a in enumerate(poli_uv):
                b = poli_uv[(i + 1) % len(poli_uv)]
                p = recorta(p, lambda v: (b[0] - a[0]) * (v[4] - a[1]) - (b[1] - a[1]) * (v[3] - a[0])) if len(p) > 2 else []
            if len(p) < 3:
                continue
            n = np.cross(t[1][:3] - t[0][:3], t[2][:3] - t[0][:3])
            n = n / max(1e-9, np.linalg.norm(n))
            for q in leque([v[:3] + n * fora for v in p]):
                s.luz.append((q, qual))


def normais(tris, limite=42.0):
    """Normal por ponta, lisa entre faces com menos de `limite` graus entre si."""
    n = []
    for t in tris:
        k = np.cross(t[1][:3] - t[0][:3], t[2][:3] - t[0][:3])
        n.append(k / max(1e-12, np.linalg.norm(k)))
    perto = {}
    for i, t in enumerate(tris):
        for v in t:
            perto.setdefault(tuple(np.round(v[:3], 3)), []).append(i)
    lim = math.cos(math.radians(limite))
    r = []
    for i, t in enumerate(tris):
        pontas = []
        for v in t:
            k = sum((n[j] for j in perto[tuple(np.round(v[:3], 3))] if n[j] @ n[i] > lim), np.zeros(3))
            pontas.append(k / max(1e-12, np.linalg.norm(k)))
        r.append(pontas)
    return r


def grava_glb(caminho, malhas):
    """malhas: {nome: [(material, posições, normais, uvs ou None, cores ou None)]}"""
    bruto, vistas, acess = b'', [], []
    def poe(a, tipo, comp=5126, alvo=34962):
        nonlocal bruto
        a = np.asarray(a, np.float32 if comp == 5126 else np.uint32)
        vistas.append({'buffer': 0, 'byteOffset': len(bruto), 'byteLength': a.nbytes, 'target': alvo})
        ac = {'bufferView': len(vistas) - 1, 'componentType': comp, 'count': len(a), 'type': tipo}
        if tipo == 'VEC3':
            ac['min'], ac['max'] = a.min(0).tolist(), a.max(0).tolist()
        acess.append(ac)
        bruto += a.tobytes()
        return len(acess) - 1
    mats, ms, nos = [], [], []
    for nome, partes in malhas.items():
        prims = []
        for mat, p, n, uv, cor in partes:
            if not len(p):
                continue
            if mat not in mats:
                mats.append(mat)
            colunas = [np.asarray(p, np.float32), np.asarray(n, np.float32)] + [np.asarray(k, np.float32) for k in (uv, cor) if k is not None]
            junto, inv = np.unique(np.round(np.hstack(colunas), 5), axis=0, return_inverse=True)
            at = {'POSITION': poe(junto[:, :3], 'VEC3'), 'NORMAL': poe(junto[:, 3:6], 'VEC3')}
            if uv is not None:
                at['TEXCOORD_0'] = poe(junto[:, 6:8], 'VEC2')
            if cor is not None:
                at['COLOR_0'] = poe(junto[:, -3:], 'VEC3')
            prims.append({'attributes': at, 'indices': poe(inv.reshape(-1), 'SCALAR', 5125, 34963), 'material': mats.index(mat)})
        if not prims:
            continue
        ms.append({'name': nome, 'primitives': prims})
        nos.append({'name': nome, 'mesh': len(ms) - 1})
    j = json.dumps({'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nos)))}], 'nodes': nos, 'meshes': ms,
                    'materials': [{'name': m, 'doubleSided': True} for m in mats], 'accessors': acess, 'bufferViews': vistas,
                    'buffers': [{'byteLength': len(bruto)}]}, separators=(',', ':')).encode()
    j += b' ' * (-len(j) % 4)
    bruto += b'\0' * (-len(bruto) % 4)
    with open(caminho, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(bruto)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(bruto), 0x004E4942) + bruto)
