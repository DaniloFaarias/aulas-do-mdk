"""A geometria que planta.py usa: ruas em curva igual à do jogo, altura das ruas e do terreno."""
import json, math, os
import numpy as np
from shapely import contains_xy
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, '..', '..', '..')
R = json.load(open(RAIZ + '/dados/regiao.json', encoding='utf-8'))
N = json.load(open(RAIZ + '/dados/cidade_nova.json', encoding='utf-8'))
OX, OZ = R['origem']
MAR = -float(R['nivel'])
CALCADA, FIO = 2.9, 0.15
CAMPUS = box(110, -165, 310, -7.5)
G = R['altura']['passo']
ALT = np.fromfile(RAIZ + '/dados/regiao_altura.bin', '<i2').reshape(R['altura']['linhas'], R['altura']['colunas']) * R['altura']['escala']
GX = np.arange(ALT.shape[1]) * G - OX
GZ = np.arange(ALT.shape[0]) * G - OZ


def amostra(m, x, z):
    u = np.clip((np.asarray(x, float) + OX) / G, 0, m.shape[1] - 1.001)
    v = np.clip((np.asarray(z, float) + OZ) / G, 0, m.shape[0] - 1.001)
    i, j = u.astype(int), v.astype(int)
    a, b = u - i, v - j
    return (m[j, i] * (1 - a) + m[j, i + 1] * a) * (1 - b) + (m[j + 1, i] * (1 - a) + m[j + 1, i + 1] * a) * b


def bezier(l):
    """A mesma curva de Regiao._pelos, de metro em metro."""
    l = np.asarray(l, float)
    n, r = len(l), [l[0]]
    for i in range(n - 1):
        def tan(k):
            t = l[min(k + 1, n - 1)] - l[max(k - 1, 0)]
            return t / max(1e-6, np.linalg.norm(t))
        d = np.linalg.norm(l[i + 1] - l[i])
        a, b = l[i] + tan(i) * d / 3, l[i + 1] - tan(i + 1) * d / 3
        for t in np.linspace(0, 1, max(2, int(d) + 1))[1:]:
            r.append((1 - t) ** 3 * l[i] + 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t * t * b + t ** 3 * l[i + 1])
    return np.array(r)


class Trecho:
    def __init__(s, k, t):
        s.k, s.a, s.b, s.nome, s.tipo, s.larg, s.ponte = k, t['a'], t['b'], t['nome'], t['tipo'], float(t['largura']), t['ponte']
        s.pontos = np.array([[p[0] - OX, p[1], p[2] - OZ] for p in t['pontos']])
        s.refaz()

    def refaz(s):
        s.p = bezier(s.pontos)
        s.d = np.r_[0, np.cumsum(np.hypot(*np.diff(s.p[:, [0, 2]], axis=0).T))]
        s.comp = s.d[-1]
        s.linha = LineString(s.p[:, [0, 2]])

    def em(s, d):
        return np.array([np.interp(d, s.d, s.p[:, c]) for c in range(3)])

    def dire(s, d):
        d = min(max(d, 0.6), s.comp - 0.6)
        v = (s.em(d + 0.6) - s.em(d - 0.6))[[0, 2]]
        return v / max(1e-6, np.hypot(*v))

    def lado(s, d, l):
        """l metros à direita de quem vai de a para b."""
        p, v = s.em(d), s.dire(d)
        return np.array([p[0] - v[1] * l, p[1], p[2] + v[0] * l])


TR = [Trecho(k, t) for k, t in enumerate(R['trechos'])]
NOS = np.array([[n[0] - OX, n[1], n[2] - OZ] for n in R['nos']])
GRAU = np.zeros(len(NOS), int)
for _t in TR:
    GRAU[_t.a] += 1
    GRAU[_t.b] += 1


def altura_rua(x, z, sobra=8.0):
    """Altura do asfalto em cada ponto, misturando as ruas que se encontram. NaN longe de rua."""
    x, z = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float))
    soma, peso = np.zeros(len(x)), np.zeros(len(x))
    for t in TR:
        r = t.larg / 2 + sobra
        x0, z0, x1, z1 = t.linha.bounds
        q = np.nonzero((x > x0 - r) & (x < x1 + r) & (z > z0 - r) & (z < z1 + r))[0]
        if not len(q):
            continue
        a, b = t.p[:-1], t.p[1:]
        for lote in np.array_split(q, len(q) // 4000 + 1):
            ux, uz = b[:, 0] - a[:, 0], b[:, 2] - a[:, 2]
            k = np.clip(((x[lote, None] - a[:, 0]) * ux + (z[lote, None] - a[:, 2]) * uz) / np.maximum(ux * ux + uz * uz, 1e-9), 0, 1)
            d = np.hypot(a[:, 0] + ux * k - x[lote, None], a[:, 2] + uz * k - z[lote, None])
            i = d.argmin(1)
            m = np.arange(len(lote))
            y = a[i, 1] + (b[i, 1] - a[i, 1]) * k[m, i]
            w = np.clip((r - d[m, i]) / sobra, 0, 1) ** 3
            soma[lote] += y * w
            peso[lote] += w
    return np.where(peso > 1e-9, soma / np.maximum(peso, 1e-9), np.nan)


def ret(x, z, giro, frente, fundo):
    """Retângulo girado como no jogo: +z do lote é a frente."""
    c, s = math.cos(math.radians(giro)), math.sin(math.radians(giro))
    return Polygon([(x + u * frente / 2 * c + v * fundo / 2 * s, z - u * frente / 2 * s + v * fundo / 2 * c) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
