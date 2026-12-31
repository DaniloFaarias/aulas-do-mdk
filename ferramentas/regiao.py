#!/usr/bin/env python3
"""Tira de docs/conceito/cena/geo.py a geografia da região e grava dados/regiao.json.

Uso: pip install numpy scipy shapely; python3 ferramentas/regiao.py
Só precisa rodar de novo se o desenho da região mudar. As âncoras e os nomes escritos aqui
também saem daqui, então mude aqui e não no arquivo gerado.
"""
import json, os, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'docs', 'conceito', 'cena'))
import geo as g

# Ponto da região que cai no (0, 0) do jogo. Com ele o portão do colégio é o mesmo nos dois.
ORIGEM = (374, 968)


def fino(p, erro=1.2):
    """Tira os pontos que não fazem falta (Douglas-Peucker)."""
    p = np.asarray(p, float)
    if len(p) < 3:
        return p
    a, b = p[0], p[-1]
    d = b - a
    n = np.hypot(*d)
    dist = np.hypot(*(p - a).T) if n < 1e-6 else np.abs(d[0] * (p[:, 1] - a[1]) - d[1] * (p[:, 0] - a[0])) / n
    i = int(dist.argmax())
    if dist[i] < erro:
        return np.array([a, b])
    return np.vstack([fino(p[:i + 1], erro)[:-1], fino(p[i:], erro)])


def lista(p, erro=1.2):
    return [[round(float(x), 1), round(float(y), 1)] for x, y in fino(p, erro)]


def contornos(mapa, nivel, menor=60):
    """Linhas de nível em metros, seguindo as bordas da grade (marching squares)."""
    h, w = mapa.shape
    segs = {}
    d = mapa - nivel
    def meio(ax, ay, bx, by):
        va, vb = d[ay, ax], d[by, bx]
        t = va / (va - vb)
        return (round((ax + (bx - ax) * t) * g.q * 2, 2), round((ay + (by - ay) * t) * g.q * 2, 2))
    for y in range(h - 1):
        linha = (d[y] > 0).astype(int) + (d[y + 1] > 0)
        for x in np.nonzero((linha[:-1] + linha[1:]) % 4)[0]:
            c = [d[y, x] > 0, d[y, x + 1] > 0, d[y + 1, x + 1] > 0, d[y + 1, x] > 0]
            q = [(x, y), (x + 1, y), (x + 1, y + 1), (x, y + 1)]
            cruza = [k for k in range(4) if c[k] != c[(k + 1) % 4]]
            pts = {k: meio(*q[k], *q[(k + 1) % 4]) for k in cruza}
            pares = [(cruza[0], cruza[1])] if len(cruza) == 2 else ([(0, 1), (2, 3)] if not c[0] else [(3, 0), (1, 2)])
            for a, b in pares:
                segs.setdefault(pts[a], []).append(pts[b])
                segs.setdefault(pts[b], []).append(pts[a])
    r = []
    while segs:
        ini = next(iter(segs))
        l = [ini]
        while True:
            viz = segs.get(l[-1])
            if not viz:
                segs.pop(l[-1], None)
                break
            n = viz.pop()
            if not viz:
                segs.pop(l[-1], None)
            if n in segs:
                segs[n].remove(l[-1])
            l.append(n)
            if n == ini:
                break
        if len(l) * g.q * 2 > menor:
            meia = len(l) // 2  # duas metades: a linha é fechada
            f = np.vstack([fino(l[:meia + 1], 2.0)[:-1], fino(l[meia:], 2.0)[:-1]])
            r.append([[round(float(x), 1), round(float(y), 1)] for x, y in f])
    return sorted(r, key=len, reverse=True)


from collections import defaultdict
from scipy.ndimage import gaussian_filter, gaussian_filter1d, zoom
from scipy.spatial import cKDTree
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import linemerge, nearest_points, substring, unary_union
from shapely.strtree import STRtree
import random

NIVEL = 7.0                 # altura da região que vira o zero do jogo: a do colégio e do centro
GRADE = 5                   # metros entre os pontos do terreno
CAMPUS = (484, 803, 684, 960.5)   # o terreno do colégio, em dados/colegio.json
R = random.Random(67)

# ---------- estradas principais, com dois desvios para o colégio caber ----------
oeste = g.spl([(330, 1130), (352, 1050), (400, 990), (452, 968), (520, 968), (584, 968), (650, 968), (706, 968), (760, 1010)])
morrov = g.spl([(400, 990), (392, 930), (430, 880), (350, 850), (300, 900), (270, 840), (340, 790), (420, 760), (540, 778), (640, 782), (712, 815), (700, 890)])
principais = [
    ('Rodovia do Cebolão', 'rodovia', 13, g.rodovia), ('Avenida Beira-Mar', 'avenida', 12, g.orla), ('Avenida do Colégio', 'avenida', 9.2, oeste),
    ('Orla Nova', 'avenida', 12, g.orla2), ('Estrada da Serra', 'estrada', 8, g.serrana), ('Ladeira do Morro', 'estrada', 7, morrov), ('Estrada da Fazenda', 'estrada', 7, g.fazenda),
]


def reta_exata(p):
    """Na frente do colégio a avenida é reta: os testes e as cenas contam com isso."""
    p = np.array(p, float)
    p[(p[:, 0] > 452) & (p[:, 0] < 706) & (np.abs(p[:, 1] - 968) < 6), 1] = 968
    return p


grandes = [(n, t, w, LineString(reta_exata(p))) for n, t, w, p in principais]
corpo = unary_union([l.buffer(w / 2 + 9) for _, _, w, l in grandes] + [box(*CAMPUS).buffer(12), LineString(g.trem).buffer(9)])
ruas = []
for r in g.ruas:
    l = LineString(r).simplify(1.0).difference(corpo)
    for q in getattr(l, 'geoms', [l]):
        if q.length > 34:
            ruas.append(q)
# a ponta solta procura a rua mais perto
tudo = [l for *_, l in grandes] + ruas
ligas = []
for i, l in enumerate(ruas):
    for k in (0, -1):
        p = Point(l.coords[k])
        outros = [o for o in tudo if o is not l]
        o = min(outros, key=lambda x: x.distance(p))
        d = o.distance(p)
        if d >= 48:  # longe de rua: procura uma avenida
            o = min((x for *_, x in grandes), key=lambda x: x.distance(p))
            d = o.distance(p)
            d = d if d < 105 else 0
        if 0.01 < d:
            q = nearest_points(o, p)[0]
            s = LineString([p, q])
            if not s.crosses(box(*CAMPUS)):
                ligas.append(s)
rede = unary_union([l for *_, l in grandes] + ruas + ligas)
pedacos = [p for p in rede.geoms if p.length > 0.5]

# ---------- nós: pontas a menos de 14 m viram o mesmo cruzamento ----------
pontas = np.array([c for p in pedacos for c in (p.coords[0], p.coords[-1])])
pai = list(range(len(pontas)))


def raiz(i):
    while pai[i] != i:
        pai[i] = pai[pai[i]]
        i = pai[i]
    return i


for i, j in cKDTree(pontas).query_pairs(14):
    pai[raiz(i)] = raiz(j)
grupo = defaultdict(list)
for i in range(len(pontas)):
    grupo[raiz(i)].append(i)
trilho = unary_union([l for *_, l in grandes])
no_de, nos = {}, []
for k, v in grupo.items():
    m = pontas[v]
    perto = min(v, key=lambda i: (trilho.distance(Point(pontas[i])) > 0.1, ((pontas[i] - m.mean(0)) ** 2).sum()))
    for i in v:
        no_de[i] = len(nos)
    nos.append(pontas[perto])


def dono(l):
    m = l.interpolate(0.5, normalized=True)
    for n, t, w, o in grandes:
        if o.distance(m) < 0.5:
            return n, t, w
    return '', 'rua', 8.0


trechos = {}
for i, p in enumerate(pedacos):
    a, b = no_de[2 * i], no_de[2 * i + 1]
    if a == b:
        if p.length < 120:
            continue
        m = p.length / 2      # laço: parte no meio
        nos.append(np.array(p.interpolate(m).coords[0]))
        partes = [(a, len(nos) - 1, substring(p, 0, m)), (len(nos) - 1, b, substring(p, m, p.length))]
    else:
        partes = [(a, b, p)]
    for a, b, q in partes:
        # a ponta vai até o cruzamento sem voltar para trás: some o pedaço que ficaria dobrado
        m0, m1 = Point(q.coords[0]).distance(Point(nos[a])), Point(q.coords[-1]).distance(Point(nos[b]))
        if m0 + m1 > 0.2 and q.length > 3 * (m0 + m1) + 4:
            q = substring(q, 3 * m0, q.length - 3 * m1)
            c = np.array([nos[a]] * (m0 > 0.1) + list(q.coords) + [nos[b]] * (m1 > 0.1))
        else:
            c = np.array(q.coords)
        c[0], c[-1] = nos[a], nos[b]
        k = (min(a, b), max(a, b))
        n, t, w = dono(q)
        if k in trechos and trechos[k]['l'].length <= LineString(c).length and trechos[k]['tipo'] != 'rua':
            continue
        trechos[k] = dict(a=a, b=b, nome=n, tipo=t, largura=w, l=LineString(c))
# tira toco sem saída e o que ficou ilhado
while True:
    grau = defaultdict(int)
    for t in trechos.values():
        grau[t['a']] += 1
        grau[t['b']] += 1
    ruins = [k for k, t in trechos.items() if t['tipo'] == 'rua' and t['l'].length < 30 and min(grau[t['a']], grau[t['b']]) == 1]
    if not ruins:
        break
    for k in ruins:
        del trechos[k]
viz = defaultdict(set)
for t in trechos.values():
    viz[t['a']].add(t['b'])
    viz[t['b']].add(t['a'])
ini = max(viz, key=lambda n: len(viz[n]))
visto, fila = {ini}, [ini]
while fila:
    for n in viz[fila.pop()]:
        if n not in visto:
            visto.add(n)
            fila.append(n)
fora = [k for k, t in trechos.items() if t['a'] not in visto]
for k in fora:
    del trechos[k]
usados = sorted({n for t in trechos.values() for n in (t['a'], t['b'])})
novo_id = {n: i for i, n in enumerate(usados)}
nos = [nos[n] for n in usados]
trechos = [dict(t, a=novo_id[t['a']], b=novo_id[t['b']]) for t in trechos.values()]

# ---------- altura das ruas e do terreno ----------
macio = gaussian_filter(g.alt, 14 / g.q) - NIVEL


def amostra(campo, x, y):
    return g.map_coordinates(campo, [np.atleast_1d(y) / g.q, np.atleast_1d(x) / g.q], order=1, mode='nearest')


agua_f = np.where(g.terra & ~g.rep, 0.0, 1.0)
for t in trechos:
    l = t['l']
    n = max(3, int(l.length / 5) + 1)
    p = np.array([l.interpolate(s).coords[0] for s in np.linspace(0, l.length, n)])
    z = amostra(macio, p[:, 0], p[:, 1])
    molha = amostra(agua_f, p[:, 0], p[:, 1]) > 0.4
    t['ponte'] = bool(molha.mean() > 0.12)
    z = np.where(molha, np.maximum(z, 3.5), z)
    t['p'], t['z'] = p, gaussian_filter1d(z, 10 if t['ponte'] else 6, mode='nearest')


def campus_peso(x, y, folga):
    dx = np.maximum(np.maximum(CAMPUS[0] - x, x - CAMPUS[2]), 0)
    dy = np.maximum(np.maximum(CAMPUS[1] - y, y - 980), 0)
    k = np.clip(np.hypot(dx, dy) / folga, 0, 1)
    return k * k * (3 - 2 * k)


soma = defaultdict(list)
for t in trechos:
    t['z'] = t['z'] * campus_peso(t['p'][:, 0], t['p'][:, 1], 70)
    soma[t['a']].append(t['z'][0])
    soma[t['b']].append(t['z'][-1])
alto = {n: float(np.mean(v)) for n, v in soma.items()}
for t in trechos:      # as ruas de um cruzamento chegam na mesma altura
    k = np.linspace(0, 1, len(t['z']))
    t['z'] = t['z'] + (alto[t['a']] - t['z'][0]) * np.clip(1 - k * 2.5, 0, 1) + (alto[t['b']] - t['z'][-1]) * np.clip(k * 2.5 - 1.5, 0, 1)
gy, gx = np.mgrid[0:g.H + 1:GRADE, 0:g.W + 1:GRADE].astype(float)
terreno = amostra(g.alt, gx.ravel(), gy.ravel()).reshape(gx.shape) - NIVEL
chao = [(t['p'], t['z'], t['largura']) for t in trechos if not t['ponte']]
rp, rz, rw = np.vstack([c[0] for c in chao]), np.hstack([c[1] for c in chao]), np.hstack([np.full(len(c[1]), c[2]) for c in chao])
d, i = cKDTree(rp).query(np.c_[gx.ravel(), gy.ravel()], k=4)
peso = 1 / np.maximum(d, 0.5) ** 2
zr = (rz[i] * peso).sum(1) / peso.sum(1)
k = np.clip((d[:, 0] - rw[i[:, 0]] / 2 - 7) / 22, 0, 1)
k = (k * k * (3 - 2 * k)).reshape(gx.shape)
molhado = amostra(agua_f, gx.ravel(), gy.ravel()).reshape(gx.shape) > 0.5
k = np.where(molhado, 1, k)
terreno = (zr.reshape(gx.shape) - 0.12) * (1 - k) + terreno * k
terreno *= campus_peso(gx, gy, 26)
terreno.round(2)
(np.clip(terreno * 100, -32000, 32000).astype('<i2')).tofile(os.path.join(AQUI, '..', 'dados', 'regiao_altura.bin'))

# ---------- lotes ----------
LOTE = {  # bairro: frente, fundo, recuo da rua
    'Centro': ((15, 23), (14, 19), 0.0), 'Conjunto': ((16, 24), (12, 15), 3.0), 'Vila': ((7.5, 10), (9, 13), 0.6), 'Baixada': ((7, 9.5), (8, 11), 0.3),
    'Interior': ((8, 12), (9, 12), 1.0), 'Nova': ((18, 28), (16, 22), 1.0), 'Porto': ((26, 40), (20, 28), 3.0),
}
nomes = list(LOTE) + ['Morro']
asfalto = [t['l'].buffer(t['largura'] / 2 + 2.6) for t in trechos if not t['ponte']]
idx = STRtree(asfalto)
praca = Point(700, 1128).buffer(34)
proibido = [box(*CAMPUS).buffer(6), LineString(g.trem).buffer(5), LineString(g.rio).buffer(12), praca]
lotes, formas = [], []
arv = {}


def cabe(q):
    if any(q.intersects(x) for x in proibido):
        return False
    if any(asfalto[i].intersects(q) for i in idx.query(q)):
        return False
    m = q.centroid
    cel = (int(m.x // 50), int(m.y // 50))
    for a in range(-1, 2):
        for b in range(-1, 2):
            for o in arv.get((cel[0] + a, cel[1] + b), []):
                if o.intersects(q):
                    return False
    return amostra(agua_f, m.x, m.y)[0] < 0.1


def poe(q, dado):
    m = q.centroid
    arv.setdefault((int(m.x // 50), int(m.y // 50)), []).append(q)
    lotes.append(dado)


def bairro_de(x, y):
    melhor = None
    for B in g.bairros:
        ca, sa = np.cos(B['a']), np.sin(B['a'])
        dx, dy = x - B['c'][0], y - B['c'][1]
        e = ((dx * ca + dy * sa) / B['r'][0]) ** 2 + ((-dx * sa + dy * ca) / B['r'][1]) ** 2
        if e < 1.45 and (melhor is None or e < melhor[0]):
            melhor = (e, B['n'])
    return melhor[1] if melhor else None


for t in sorted(trechos, key=lambda t: t['tipo'] != 'rua'):
    if t['ponte'] or t['tipo'] == 'estrada':
        continue
    l = t['l']
    for lado in (-1, 1):
        s = 9.0
        while s < l.length - 9:
            c = l.interpolate(s)
            n = bairro_de(c.x, c.y)
            if not n:
                s += 12
                continue
            fr, fu, rec = LOTE[n]
            w, f = R.uniform(*fr), R.uniform(*fu)
            m = l.interpolate(min(s + w / 2, l.length))
            p0, p1 = l.interpolate(max(0, s + w / 2 - 3)), l.interpolate(min(l.length, s + w / 2 + 3))
            dx, dy = p1.x - p0.x, p1.y - p0.y
            h = np.hypot(dx, dy) or 1
            dx, dy = dx / h, dy / h
            nx, ny = -dy * lado, dx * lado
            longe = t['largura'] / 2 + 2.9 + rec + f / 2
            cx, cy = m.x + nx * longe, m.y + ny * longe
            q = Polygon([(cx + dx * a * (w / 2 - 0.1) + nx * b * f / 2, cy + dy * a * (w / 2 - 0.1) + ny * b * f / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            if cabe(q):
                zp = t["z"][min(len(t["z"]) - 1, int(round((s + w / 2) / l.length * (len(t["z"]) - 1))))]
                # giro do jogo: 0 olha para o sul (+z); a frente aponta para a rua
                poe(q, [round(cx, 1), round(cy, 1), round(w, 1), round(f, 1), round(float(np.degrees(np.arctan2(-nx, -ny))), 1), nomes.index(n), round(float(zp), 2)])
                s += w
            else:
                s += 3
for x, y, w, f, a, h, n in g.casas:
    if n == 'Morro':
        q = Polygon([(x + ca * np.cos(a) - cb * np.sin(a), y + ca * np.sin(a) + cb * np.cos(a)) for ca, cb in ((-w / 2, -f / 2), (w / 2, -f / 2), (w / 2, f / 2), (-w / 2, f / 2))])
        if cabe(q):
            z = terreno[int(round(y / GRADE)), int(round(x / GRADE))]
            poe(q, [round(x, 1), round(y, 1), w, f, round(float(np.degrees(-a)), 1), nomes.index('Morro'), round(float(z), 2)])

represa = [[round(1500 + 105 * np.cos(a), 1), round(560 + 52 * np.sin(a), 1)] for a in np.linspace(0, 2 * np.pi, 24, endpoint=False)]
suave = g.alt[::2, ::2]
lugares = [
    ('Colégio MDK', 'colegio', 584, 890, 100), ('Cidade Mandrake', 'cidade', 640, 1240, 330), ('Centro', 'bairro', 670, 1270, 190),
    ('Conjunto MDK', 'bairro', 420, 1255, 130), ('Quebrada', 'bairro', 885, 1235, 120), ('Morro', 'bairro', 345, 880, 130),
    ('Praça do Palanque', 'praca', 700, 1130, 40), ('Praia', 'lazer', 690, 1555, 70),
    ('Vila da Cebola', 'cidade', 1040, 545, 190), ('Hospital Velho', 'terror', 1190, 400, 40), ('Cemitério', 'terror', 860, 440, 45),
    ('Estação velha', 'terror', 905, 665, 35), ('Represa', 'lazer', 1500, 560, 110), ('Fazenda', 'campo', 650, 655, 80), ('Mirante', 'lazer', 1370, 290, 30),
    ('Cidade Nova', 'cidade', 1905, 1230, 260), ('Porto', 'bairro', 1960, 1040, 110), ('Atacadão Cósmico', 'loja', 1880, 1200, 45), ('Orla', 'lazer', 1890, 1490, 60),
    ('Ponte da Baía', 'ponte', 1330, 1177, 150),
]
ancoras = {  # x, z na região: onde as missões vão morar quando mudarem (rodada D)
    'portao_colegio': (584, 962), 'praca_nova': (700, 1130), 'fliperama_novo': (835, 1190), 'hospital_velho': (1190, 400), 'cemiterio_velho': (860, 440),
    'estacao_velha': (905, 665), 'mirante': (1370, 290), 'represa': (1420, 625), 'atacadao_novo': (1880, 1200), 'porto': (1960, 1040), 'orla': (1890, 1476), 'praia': (690, 1540),
}
d = dict(
    _leia='Gerado por ferramentas/regiao.py. x = leste, z = sul, em metros, dentro da região de 2400 por 1800. No jogo, subtraia "origem". A altura já é a do jogo e vem de um arquivo binário (int16, em centímetros), linha por linha, de norte para sul. nos = cruzamentos [x, altura, z]. trechos ligam dois cruzamentos; pontos = [x, altura, z] no eixo da rua, a cada 5 m. lotes = [x, z, frente, fundo, giro em graus, bairro, altura]: a frente (+z do lote) olha para a rua.',
    tamanho=[g.W, g.H], origem=list(ORIGEM),
    nivel=NIVEL, altura=dict(passo=GRADE, colunas=terreno.shape[1], linhas=terreno.shape[0], arquivo='res://dados/regiao_altura.bin', escala=0.01),
    costa=contornos(suave, 0.0), agua=[represa],
    rio=dict(largura=14, pontos=lista(g.rio)), trem=dict(largura=5, pontos=lista(g.trem)),
    bairros=nomes,
    nos=[[round(float(p[0]), 1), round(alto[i], 2), round(float(p[1]), 1)] for i, p in enumerate(nos)],
    trechos=[dict(a=t['a'], b=t['b'], nome=t['nome'], tipo=t['tipo'], largura=t['largura'], ponte=t['ponte'], pontos=[[round(float(x), 1), round(float(z), 2), round(float(y), 1)] for (x, y), z in zip(t['p'], t['z'])]) for t in trechos],
    lotes=lotes,
    lugares=[dict(nome=n, tipo=t, em=[x, z], raio=r) for n, t, x, z, r in lugares],
    ancoras={k: list(v) for k, v in ancoras.items()},
)
with open(os.path.join(AQUI, '..', 'dados', 'regiao.json'), 'w', encoding='utf-8') as f:
    f.write('{\n' + ',\n'.join(' %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False, separators=(',', ':'))) for k, v in d.items()) + '\n}\n')
print('costa', len(d['costa']), 'nós', len(nos), 'trechos', len(trechos), 'lotes', len(lotes), 'altura', terreno.min(), terreno.max(), 'pontes', [t['nome'] for t in trechos if t['ponte']])
