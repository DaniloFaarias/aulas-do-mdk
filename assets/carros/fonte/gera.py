"""Monta os veículos do jogo a partir do pacote de carros CC0 e dos que são desenhados aqui.
Uso: python3 gera.py PASTA_DO_PACOTE   (o zip aberto; endereço em assets/CREDITOS.md)
     python3 gera.py novos              (só os de novos.py, que não usam o pacote; rodas.png fica como está)
Escreve assets/carros/<modelo>.glb, _tinta.png, _desenho.png, rodas.png e as medidas em dados/carros.json."""
import json, math, os, sys
import numpy as np
from PIL import Image
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nucleo import *

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.dirname(AQUI)
PACOTE = sys.argv[1]
SO_NOVOS = PACOTE == 'novos'
PRETO, CINZA, CROMO, ESCURO = (.055, .055, .06), (.20, .20, .21), (.62, .63, .65), (.035, .035, .04)
FORRO, PAINEL, BANCO, BANCO2 = (.115, .11, .105), (.07, .07, .075), (.24, .20, .165), (.17, .145, .125)
RODAS = ['perua', 'seda', 'hatch', 'van', 'barca', 'bau', 'besouro', 'moto', 'ferrugem', 'viatura', 'esportivo', 'jipe']  # lugar de cada desenho em rodas.png
CELULA = 128
medidas = {}
folha = Image.new('RGB', (CELULA * 4, CELULA * 3))

def ret(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]

def bola(x, y, r, n=10):
    return [(x + math.cos(k * math.tau / n) * r, y + math.sin(k * math.tau / n) * r) for k in range(n)]

# ---------------------------------------------------------------- rodas

def celula(nome, im):
    k = RODAS.index(nome)
    folha.paste(im.convert('RGB').resize((CELULA, CELULA), Image.BICUBIC), (k % 4 * CELULA, k // 4 * CELULA))

def disco(nome, fundo, partes, pneu=(26, 26, 28)):
    """Roda desenhada: partes = [(raio 0..1, cor)] do maior para o menor, mais furos."""
    im = Image.new('RGB', (152, 152), pneu)
    d = ImageDraw.Draw(im)
    for q in partes:
        if q[0] == 'raios':
            _, n, r0, r1, g, cor = q
            for k in range(n):
                a = k * math.tau / n
                d.line([(76 + math.cos(a) * r0 * 76, 76 + math.sin(a) * r0 * 76), (76 + math.cos(a) * r1 * 76, 76 + math.sin(a) * r1 * 76)], fill=cor, width=g)
        else:
            r, cor = q
            d.ellipse([76 - r * 76, 76 - r * 76, 76 + r * 76, 76 + r * 76], fill=cor)
    celula(nome, im.resize((38, 38), Image.BOX))

def roda(nome, r, larg, lados=16):
    """Cilindro com a borda quebrada e o miolo afundado; os dois lados têm desenho, então serve para qualquer canto."""
    k = RODAS.index(nome)
    cx, cy = (k % 4 + .5) / 4, (k // 4 + .5) / 3
    uv = lambda a, f: (cx + math.sin(a) * f * .485 / 4, cy - math.cos(a) * f * .485 / 3)
    aneis = []       # (x, raio, raio na textura)
    for x, q, f in ((.38, 1.0, .98), (.5, .93, .93), (.5, .66, .66), (.40, .60, .60), (.44, .22, .22)):
        aneis.append((x * larg, q * r, f))
    v = lambda x, q, f, i: np.array([x, math.cos(i * math.tau / lados) * q, -math.sin(i * math.tau / lados) * q, *uv(i * math.tau / lados, f)])
    t = []
    for s in (1, -1):
        for (x0, q0, f0), (x1, q1, f1) in zip(aneis, aneis[1:]):
            for i in range(lados):
                a, b, c, d = v(s * x0, q0, f0, i), v(s * x0, q0, f0, i + 1), v(s * x1, q1, f1, i + 1), v(s * x1, q1, f1, i)
                t += [(a, b, c), (a, c, d)] if s > 0 else [(a, c, b), (a, d, c)]
        x, q, f = aneis[-1]
        for i in range(lados):
            a, b = v(s * x, q, f, i), v(s * x, q, f, i + 1)
            m = np.array([s * x, 0, 0, cx, cy])
            t.append((a, b, m) if s > 0 else (b, a, m))
    x, q, f = aneis[0]
    for i in range(lados):
        a, b, c, d = v(-x, q, f, i), v(-x, q, f, i + 1), v(x, q, f, i + 1), v(x, q, f, i)
        t += [(a, b, c), (a, c, d)]
    return [conserta(k, np.array([k[0][0] + k[1][0] + k[2][0], 0, 0]) * .2 + (sum(k)[:3] * [0, 1, 1])) for k in t]

def conserta(t, fora):
    n = np.cross(t[1][:3] - t[0][:3], t[2][:3] - t[0][:3])
    return t if n @ fora >= 0 else (t[0], t[2], t[1])

# ---------------------------------------------------------------- por dentro

def interior(m, w, piso, cinto, painel, fundo, filas, banco, volante=True, teto=None):
    """Banheira escura até a cintura, painel, volante e bancos. filas = z de cada fila; banco = (x, y) de quem senta."""
    bx, y = banco
    for x in (-w, w):
        m.quad((x, piso, painel - .25), (x, piso, fundo), (x, cinto, fundo), (x, cinto, painel - .25), FORRO)
    m.quad((-w, piso, painel - .25), (w, piso, painel - .25), (w, piso, fundo), (-w, piso, fundo), (.05, .05, .05))
    m.quad((-w, piso, fundo), (w, piso, fundo), (w, cinto, fundo), (-w, cinto, fundo), FORRO)
    m.caixa((w * 2, .20, .34), (0, cinto - .10, painel - .10), PAINEL)
    if volante:
        m.rosca((-bx, y + .74, painel + .20), .155, .016, PRETO, 1.15 - math.pi / 2)
        m.tubo((-bx, y + .74, painel + .20), (-bx, y + .64, painel - .02), .02, .025, PRETO, 5)
    def assento(larg, x, z):
        b = max(piso, y + .15)
        m.caixa((larg, max(.04, y + .28 - b), .46), (x, (b + max(b + .04, y + .28)) / 2, z), BANCO)
    for k, z in enumerate(filas):
        if k == 0:
            for x in (-bx, bx):
                assento(min(.46, bx * 1.7), x, z)
                m.caixa((min(.46, bx * 1.7), .52, .11), (x, y + .50, z + .27), BANCO2, .16)
        else:
            assento(w * 1.8, 0, z)
            m.caixa((w * 1.8, .50, .12), (0, y + .48, z + .27), BANCO2, .16)

# ---------------------------------------------------------------- pacote

def le_obj(f):
    v, t, fs = [], [], []
    for l in open(f):
        p = l.split()
        if not p:
            continue
        if p[0] == 'v':
            v.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt':
            t.append([float(x) for x in p[1:3]])
        elif p[0] == 'f':
            fs.append([tuple(int(k) - 1 for k in x.split('/')[:2]) for x in p[1:]])
    return np.array(v), np.array(t), fs

def pecas_soltas(v, fs):
    pai = {}
    ch = lambda i: tuple(np.round(v[i], 4))
    def raiz(k):
        pai.setdefault(k, k)
        while pai[k] != k:
            pai[k] = pai[pai[k]]
            k = pai[k]
        return k
    for f in fs:
        for i, _ in f[1:]:
            pai[raiz(ch(i))] = raiz(ch(f[0][0]))
    r = {}
    for f in fs:
        r.setdefault(raiz(ch(f[0][0])), []).append(f)
    return list(r.values())

def pinta_pacote(arq, variantes, tom=None):
    """Separa a tinta do resto: o que muda entre as cores do pacote é tinta. Sem outra cor, vale a parecida com `tom`."""
    base = np.asarray(Image.open(arq).convert('RGB')) / 255.0
    lum = linear(base) @ [.3, .59, .11]
    if variantes:
        dif = max((np.abs(base - np.asarray(Image.open(k).convert('RGB')) / 255.0).max(-1) for k in variantes), key=lambda d: d.sum())
        tinta = dif > .045
    else:
        c = base / np.maximum(.02, base.sum(-1, keepdims=True))
        t = np.array(tom) / sum(tom)
        tinta = (np.abs(c - t).max(-1) < .085) & (lum > .012)
    P = Pintura(128, 160)
    med = np.median(lum[tinta])
    q = np.ones((160, 128))
    q[:128] = np.where(tinta, np.clip(.62 * lum / med, .09, 1.0), .62)
    P.tinta = q
    P.cor[:128] = base
    P.mostra[:128] = ~tinta
    P.base = base
    return P

def vidros(P, rets):
    for x0, y0, x1, y1 in rets:
        b = P.base[y0:y1, x0:x1]
        esc = (b.max(-1) < .27) & (P.mostra[y0:y1, x0:x1] > 0)
        P.vidro[y0:y1, x0:x1] = np.where(esc, 1, P.vidro[y0:y1, x0:x1])

class DoPacote:
    def __init__(s, pasta, obj, tex, variantes, esc, tom=None, deforma=None):
        v, t, fs = le_obj(f'{PACOTE}/{pasta}/{obj}.obj')
        s.P = pinta_pacote(f'{PACOTE}/{pasta}/{tex}.png', [f'{PACOTE}/{pasta}/{k}.png' for k in variantes], tom)
        s.m = Malha()
        partes = pecas_soltas(v, fs)
        caixa = lambda p: (v[[i for f in p for i, _ in f]].min(0), v[[i for f in p for i, _ in f]].max(0))
        rodas = [p for p in partes if caixa(p)[0][1] < .01 and caixa(p)[1][1] < 1.3 and caixa(p)[1][2] - caixa(p)[0][2] < 1.4]
        s.rodas = []
        for p in rodas:
            a, b = caixa(p)
            s.rodas.append(((a + b) / 2, (b[1] - a[1]) / 2, b[0] - a[0]))
            uv = np.array([t[j] for f in p for _, j in f])
            grande = [f for f in p if np.ptp([t[j][0] for _, j in f]) > .1 and np.ptp([t[j][1] for _, j in f]) > .1]
            s.disco = np.array([t[j] for f in (grande or p) for _, j in f])
        if s.rodas:
            zs = sorted({round(c[2], 2) for c, _, _ in s.rodas})
            s.zc, s.chao, r = (zs[0] + zs[-1]) / 2, min(c[1] - r for c, r, _ in s.rodas), s.rodas[0][1]
        else:
            s.zc, s.chao, r = .105, -.14, .42
        s.esc = np.array(esc)
        if s.rodas:
            s.raio = r * esc[2]
            s.eixo = (zs[-1] - zs[0]) / 2 * esc[2]
            s.pista = [np.mean([abs(c[0]) for c, _, _ in s.rodas if (c[2] > s.zc) == f]) * esc[0] for f in (True, False)]
            s.larg_roda = s.rodas[0][2] * esc[0]
        for p in partes:
            if any(p is k for k in rodas):
                continue
            for f in p:
                w = []
                for i, j in f:
                    q = v[i].copy()
                    if deforma:
                        q = deforma(q)
                    w.append(np.array([-q[0] * esc[0], (q[1] - s.chao) * esc[1], -(q[2] - s.zc) * esc[2], t[j][0], (1 - t[j][1]) * 128 / 160]))
                s.m.tinta += leque(w)
        s.partes = partes

    def lateral(s, v0=90):
        """Relação entre a coluna da textura e z, e entre a linha e y, no painel do lado."""
        A = []
        for t in s.m.tinta:
            n = np.cross(t[1][:3] - t[0][:3], t[2][:3] - t[0][:3])
            area = np.linalg.norm(n)
            if abs(n[0]) > .75 * area and area > .05 and all(p[4] * 160 > v0 for p in t):
                A += [(p[3] * 128, p[2], p[4] * 160, p[1]) for p in t] * min(12, int(area / .05))
        A = np.array(A)
        A = A[np.random.default_rng(1).permutation(len(A))[:160]]
        def ajusta(x, y):         # reta que passa pela maioria: há peças pequenas fora da escala
            melhor = None
            for i in range(len(x)):
                for j in range(i):
                    if abs(x[i] - x[j]) > np.ptp(x) * .3:
                        k = (y[i] - y[j]) / (x[i] - x[j])
                        erro = np.median(np.abs(y - y[i] - k * (x - x[i])))
                        if melhor is None or erro < melhor[0]:
                            melhor = (erro, k, y[i] - k * x[i])
            return melhor[1:]
        return ajusta(A[:, 0], A[:, 1]), ajusta(A[:, 2], A[:, 3])

    def lampadas(s, faz):
        for poli, qual in faz:
            s.m.lampada([(x / 128, y / 160) for x, y in poli], qual)

    def cela_roda(s, nome, arq):
        a, b = s.disco.min(0) * 128, s.disco.max(0) * 128
        im = Image.open(arq).convert('RGB').crop((int(round(a[0])) - 1, int(round(128 - b[1])) - 1, int(round(b[0])) + 1, int(round(128 - a[1])) + 1))
        celula(nome, im)

# ---------------------------------------------------------------- desenhados aqui

class Perfil:
    """Carro desenhado: um contorno visto de lado (frente -> traseira por cima), largura por altura e pintura em metros."""
    def __init__(s, contorno, cinto, X, X2=None, arcos=(), baixo=.35, ppm=30, tela=(192, 128), coroa=.03, zs=(), ys=(), lados=1, encolhe={}):
        s.c, s.cinto, s.X, s.X2, s.ppm, s.lados = contorno, cinto, X, X2 or X, ppm, lados
        s.m, s.P = Malha(), Pintura(*tela)
        s.zf = min(p[0] for p in contorno)
        s.topo = max(p[1] for p in contorno)
        s.alto = int((s.topo - baixo) * ppm) + 4
        s.vt = s.alto * lados + 2
        acum = [2.0]
        for i, (a, b) in enumerate(zip(contorno, contorno[1:])):
            acum.append(acum[-1] + math.dist(a, b) * ppm * encolhe.get(i, 1.0))
        s.acum = acum
        s.zs, s.ys = list(zs), list(ys)
        i0, i1 = cinto if cinto else (0, len(contorno) - 1)
        em = lambda z, r: math.sqrt(max(0, r * r - z * z))
        fundo = []
        for z, r, yr in sorted(arcos, key=lambda a: -a[0]):
            a0 = math.asin(max(-1, min(1, (baixo - yr) / r)))
            for k in range(9):
                a = a0 + (math.pi - 2 * a0) * k / 8
                fundo.append((z + math.cos(a) * r, yr + math.sin(a) * r))
        s.arcos = arcos
        s.baixo = baixo
        inferior = contorno[:i0 + 1] + contorno[i1:] + fundo if cinto else contorno + fundo
        s._lado(inferior, X)
        if cinto:
            s._lado(contorno[i0:i1 + 1], s.X2)
            a, b = contorno[i0], contorno[i1]
            corte = [a[0]] + [z for z in sorted(s.zs) if a[0] < z < b[0]] + [b[0]]
            for z0, z1 in zip(corte, corte[1:]):
                y = lambda z: a[1] + (b[1] - a[1]) * (z - a[0]) / (b[0] - a[0])
                for l in (1, -1):
                    s._quad([(l * X(z0, y(z0)), y(z0), z0), (l * X(z1, y(z1)), y(z1), z1), (l * s.X2(z1, y(z1)), y(z1) + .01, z1), (l * s.X2(z0, y(z0)), y(z0) + .01, z0)], (0, 1, 0))
        nm = []
        for i, p in enumerate(contorno):
            q = np.zeros(2)
            for a, b in zip(contorno[max(0, i - 1):i + 1], contorno[max(0, i - 1) + 1:i + 2]):
                e = np.array([-(b[1] - a[1]), b[0] - a[0]]) / math.dist(a, b)      # (z, y)
                q += e
            nm.append(q / np.linalg.norm(q))
        fr = [-1, -.9, -.62, -.3, 0, .3, .62, .9, 1]
        for i, (a, b) in enumerate(zip(contorno, contorno[1:])):
            dentro = cinto and i0 <= i < i1
            f = s.X2 if dentro else X
            n = np.array([0, b[0] - a[0], -(b[1] - a[1])], float)
            cr = lambda k: coroa * (1 - k * k)
            def pt(p, k, u):
                x, e = f(p[0], p[1]) * k, nm[i if p is a else i + 1]
                return np.array([x, p[1] + e[1] * cr(k), p[0] + e[0] * cr(k), u / s.P.w, (s.vt + abs(x) * ppm) / s.P.h])
            for k0, k1 in zip(fr, fr[1:]):
                q = [pt(a, k0, acum[i]), pt(a, k1, acum[i]), pt(b, k1, acum[i + 1]), pt(b, k0, acum[i + 1])]
                s.m.tinta += [conserta(t, n) for t in leque(q)]
        # caixa das rodas e fundo, escuros
        z0, z1 = contorno[0][0] + .05, contorno[-1][0] - .05
        s.m.quad((-X(0, baixo) * .9, baixo + .02, z0), (X(0, baixo) * .9, baixo + .02, z0), (X(0, baixo) * .9, baixo + .02, z1), (-X(0, baixo) * .9, baixo + .02, z1), ESCURO)
        for z, r, yr in arcos:
            for l in (1, -1):
                xe, xi = X(z, yr + r) - .01, X(z, yr + r) - .34
                pts = [(z + math.cos(a) * r, yr + math.sin(a) * r) for a in np.linspace(math.pi, 0, 9)]
                for p, q in zip(pts, pts[1:]):
                    s.m.quad((l * xe, p[1], p[0]), (l * xe, q[1], q[0]), (l * xi, q[1], q[0]), (l * xi, p[1], p[0]), ESCURO)
                    s.m.quad((l * xi, p[1], p[0]), (l * xi, q[1], q[0]), (l * xi, baixo, q[0]), (l * xi, baixo, p[0]), ESCURO)

    def _uv(s, z, y, l):
        return ((z - s.zf) * s.ppm + 1) / s.P.w, ((s.topo - y) * s.ppm + 1 + (s.alto if s.lados == 2 and l < 0 else 0)) / s.P.h

    def _lado(s, poli, X):
        base = [tuple(np.array([poli[i][0], poli[i][1], 0.]) for i in t) for t in orelhas(poli)]
        for z in s.zs:
            base = fatia(base, lambda p: p[0] - z)
        for y in s.ys:
            base = fatia(base, lambda p: p[1] - y)
        for t in base:
            for l in (1, -1):
                q = tuple(np.array([l * X(p[0], p[1]), p[1], p[0], *s._uv(p[0], p[1], l)]) for p in t)
                s.m.tinta.append(conserta(q, np.array([l, 0, 0])))

    def _quad(s, q, fora, brilho=0):
        """Peça lisa, que usa o cantinho de tinta pura da textura."""
        uv = ((s.P.w - 5 - brilho * 8) / s.P.w, (s.P.h - 5) / s.P.h)
        s.m.tinta += [conserta(t, np.array(fora, float)) for t in leque([np.array([*p, *uv]) for p in q])]

    # pintura em metros
    def L(s, pts, l=1):
        return [((z - s.zf) * s.ppm + 1, (s.topo - y) * s.ppm + 1 + (s.alto if s.lados == 2 and l < 0 else 0)) for z, y in pts]

    def T(s, i, f0, f1, x0, x1):
        a, b = s.acum[i], s.acum[i + 1]
        return ret(a + (b - a) * f0, s.vt + x0 * s.ppm, a + (b - a) * f1, s.vt + x1 * s.ppm)

    def lampada(s, poli, qual, filtro=None):
        s.m.lampada([(x / s.P.w, y / s.P.h) for x, y in poli], qual, filtro=filtro)

    def paralama(s, z, yr, r0, r1, x0, x1, a0=0.0, a1=math.pi, estica=1.0, preto=False):
        """Arco abaulado por cima da roda."""
        an = np.linspace(a0, a1, 11)
        for l in (1, -1):
            aneis = []
            for a in an:
                p = lambda x, r: (l * x, yr + math.sin(a) * r, z - math.cos(a) * r * estica)
                aneis.append([p(x1, r0), p(x1, (r0 + r1) / 2), p(x1 - (x1 - x0) * .18, r1 - (r1 - r0) * .12), p((x0 + x1) / 2, r1), p(x0, r1 + .01)])
            for a, b in zip(aneis, aneis[1:]):
                for j in range(4):
                    q = [a[j], b[j], b[j + 1], a[j + 1]]
                    meio = np.mean(q, 0) - np.array([l * (x0 - .1), yr, z])
                    if preto or j == 0:
                        s.m.cor += [(conserta(tuple(np.array(k) for k in t), meio), PRETO) for t in leque(q)]
                    else:
                        s._quad(q, meio, 1 if j == 0 else 0)

# ---------------------------------------------------------------- gravação

def fecha(nome, m, P, eixo, raio, roda_nome, larg_roda, pista, banco=None, fila=.8, casco=None, **mais):
    P.grava(f'{SAIDA}/{nome}')
    alto, larg = P.furo.shape
    for t in m.tinta:       # o vidro é a própria lataria, só onde a pintura diz que é janela
        u = [p[3] * larg for p in t]
        v = [p[4] * alto for p in t]
        x0, x1, y0, y1 = max(0, int(min(u))), min(larg, int(max(u)) + 1), max(0, int(min(v))), min(alto, int(max(v)) + 1)
        if x1 > x0 and y1 > y0:
            yy, xx = np.mgrid[y0:y1, x0:x1] + .5
            d = lambda i, j: (u[j] - u[i]) * (yy - v[i]) - (v[j] - v[i]) * (xx - u[i])
            a, b, c = d(0, 1), d(1, 2), d(2, 0)
            den = ((a >= 0) & (b >= 0) & (c >= 0)) | ((a <= 0) & (b <= 0) & (c <= 0))
            if (P.furo[y0:y1, x0:x1][den] > .4).any():
                m.vidro.append(t)
    def parte(mat, tris, tipo):
        n = normais([t[0] for t in tris] if tipo != 'uv' else tris)
        if tipo == 'uv':
            return mat, [p[:3] for t in tris for p in t], [k for q in n for k in q], [p[3:] for t in tris for p in t], None
        return mat, [p[:3] for t, _ in tris for p in t], [k for q in n for k in q], None, [linear(c) if tipo == 'cor' else c for _, c in tris for _ in range(3)]
    casc = [parte('tinta', m.tinta, 'uv'), parte('vidro', m.vidro, 'uv'), parte('interior', m.cor, 'cor'),
            parte('giro_v', m.giro_v, 'uv'), parte('giro_a', m.giro_a, 'uv'), parte('giro_l', m.giro_l, 'uv'), parte('giro_b', m.giro_b, 'uv')]
    luz = parte('luz', m.luz, 'luz')
    r = roda(roda_nome, raio, larg_roda)
    grava_glb(f'{SAIDA}/{nome}.glb', {'casco': casc, 'luz': [luz], 'roda': [parte('rodas', r, 'uv')]})
    todos = np.array([p[:3] for t in (casco or m.tinta) for p in t])
    a, b = todos.min(0), todos.max(0)
    # para-choque conta no comprimento; espelho não conta na largura
    z = [p[2] for t in m.tinta for p in t] + ([] if casco else [p[2] for t, _ in m.cor for p in t])
    a[2], b[2] = min(z), max(z)
    med = {'L': b[2] - a[2], 'W': max(b[0], -a[0]) * 2, 'teto': b[1], 'eixo': eixo, 'roda': raio, 'meio': (a[2] + b[2]) / 2, 'modelo': nome, 'pista': pista}
    med.update(mais)
    if banco:
        med['banco'], med['fila'] = list(banco), fila
    lam = {q: [p for t, c in m.luz if c == q for p in t] for q in (FAROL, LANTERNA)}
    if lam[FAROL]:
        f = np.array(lam[FAROL])
        med['farol'] = [float(np.abs(f[:, 0]).mean()), float(f[:, 1].mean()), float(f[:, 2].min())]
    medidas[nome] = {k: ([round(float(x), 3) for x in q] if isinstance(q, (list, tuple)) else (round(float(q), 3) if not isinstance(q, (str, int)) else q)) for k, q in med.items()}
    print(nome, len(m.tinta), 'tinta', len(m.vidro), 'vidro', len(m.cor), 'dentro', len(m.luz), 'luz', medidas[nome])

if not SO_NOVOS:
    exec(open(AQUI + '/modelos.py').read())
exec(open(AQUI + '/novos.py').read())

if not SO_NOVOS:
    folha.save(f'{SAIDA}/rodas.png', optimize=True)
arq = os.path.join(SAIDA, '..', '..', 'dados', 'carros.json')
dados = json.load(open(arq))
for t, d in dados.items():
    if d.get('modelo') in medidas:
        for k in ('capo', 'cintura', 'cab', 'redondo'):
            d.pop(k, None)
        q = dict(medidas[d['modelo']])
        if 'moto' in d:
            q = {k: q[k] for k in ('modelo', 'farol')}
        d.update(q)
json.dump(dados, open(arq, 'w'), indent=1, ensure_ascii=False)
open(arq, 'a').write('\n')
