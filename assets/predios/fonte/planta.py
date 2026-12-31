#!/usr/bin/env python3
"""Faz a planta fina da região: esquinas arredondadas, calçadas, lotes que faltavam, árvores, postes e o mapa
do que cobre o chão. Lê dados/regiao.json e dados/cidade_nova.json; grava planta.json, planta.bin, altura.bin e chao.png.

Uso: pip install numpy scipy shapely mapbox_earcut pillow; python3 assets/predios/fonte/planta.py
Rode de novo se mudar o desenho da região, uma reserva, um piso ou o canal.
"""
import random
import sys
from collections import defaultdict
import mapbox_earcut as earcut
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter
from shapely.geometry import MultiPolygon
from shapely.prepared import prep
from shapely.strtree import STRtree
from base import *

SAI = os.path.join(AQUI, '..')
LADO = 120.0
S = random.Random(67)
rng = np.random.default_rng(67)
RES = {k: ret(*v) for k, v in N['reservas'].items()}
CANAL = LineString(N['canal'])
TREM = LineString([(p[0] - OX, p[1] - OZ) for p in R['trem']['pontos']])
RIO = LineString([(p[0] - OX, p[1] - OZ) for p in R['rio']['pontos']])
COSTA = unary_union([Polygon([(p[0] - OX, p[1] - OZ) for p in l]).buffer(0) for l in R['costa']])
REPRESA = Polygon([(p[0] - OX, p[1] - OZ) for p in R['agua'][0]])
CENTRO_CANAL = 4.4        # metade do canal, com a parede
MARGEM = 15.5             # até onde vai a laje da margem

# ---------- ladeira: nenhuma rua sobe mais do que um carro aguenta com gosto ----------
MAX = {'rua': 0.17, 'avenida': 0.17, 'rodovia': 0.13, 'estrada': 0.40}


def ladeiras():
    antes = [t.pontos[:, 1].copy() for t in TR]
    grau = defaultdict(list)
    for t in TR:
        grau[t.a].append((t, 0))
        grau[t.b].append((t, -1))
    for volta in range(400):
        mexeu = 0.0
        for t in TR:
            y = t.pontos[:, 1]
            passo = np.hypot(*np.diff(t.pontos[:, [0, 2]], axis=0).T) * MAX[t.tipo]
            novo = y.copy()
            for i in range(1, len(y)):
                novo[i] = min(novo[i], novo[i - 1] + passo[i - 1])
            for i in range(len(y) - 2, -1, -1):
                novo[i] = min(novo[i], novo[i + 1] + passo[i])
            mexeu = max(mexeu, float((y - novo).max()))
            t.pontos[:, 1] = novo
        for n, l in grau.items():
            m = min(t.pontos[k, 1] for t, k in l)
            for t, k in l:
                t.pontos[k, 1] = m
            NOS[n, 1] = m
        if mexeu < 0.01:
            break
    baixou = max(float((a - t.pontos[:, 1]).max()) for a, t in zip(antes, TR))
    for t in TR:
        if len(t.pontos) > 6:  # tira a quina do alto e do pé, sem mexer nas pontas
            y = t.pontos[:, 1].copy()
            for _ in range(6):
                y[1:-1] = (y[:-2] + 2 * y[1:-1] + y[2:]) / 4
            t.pontos[:, 1] = y
        t.refaz()
    print('ladeiras: a rua que mais desceu', round(baixou, 1), 'm')
    return antes


ANTES = ladeiras()
gx, gz = np.meshgrid(GX, GZ)


def suave(k):
    k = np.clip(k, 0, 1)
    return k * k * (3 - 2 * k)


def terreno():
    """O terreno acompanha as ruas que mudaram, abre o canal e o rio, e fica plano onde há marco."""
    a = ALT.copy()
    p, dy, meia, yn = [], [], [], []
    for t, y in zip(TR, ANTES):
        if t.ponte:
            continue
        p.append(t.pontos[:, [0, 2]])
        dy.append(t.pontos[:, 1] - y)
        yn.append(t.pontos[:, 1])
        meia.append(np.full(len(y), t.larg / 2))
    p, dy, yn, meia = np.vstack(p), np.hstack(dy), np.hstack(yn), np.hstack(meia)
    from scipy.spatial import cKDTree
    d, i = cKDTree(p).query(np.c_[gx.ravel(), gz.ravel()], k=6)
    w = 1 / np.maximum(d, 0.5) ** 2
    muda = ((dy[i] * w).sum(1) / w.sum(1)).reshape(a.shape)
    d0 = (d[:, 0] - meia[i[:, 0]]).reshape(a.shape)
    a += muda * (1 - suave((d0 - 8) / 70))
    h = altura_rua(gx.ravel(), gz.ravel(), 13.0).reshape(a.shape)
    perto = ~np.isnan(h)
    molha = a < MAR + 1.0
    k = 1 - suave((d0 - 8) / 14)
    a = np.where(perto & ~molha & (d0 < 22), np.where(np.isnan(h), a, h - 0.12) * k + a * (1 - k), a)
    # onde há marco o chão é plano
    global PLANO
    PLANO = {}
    for n, q in RES.items():
        x, z, g, fr, fu = N['reservas'][n]
        f = (x + math.sin(math.radians(g)) * fu / 2, z + math.cos(math.radians(g)) * fu / 2)
        y = altura_rua(f[0], f[1], 12.0)[0]
        if np.isnan(y):
            y = float(amostra(a, f[0], f[1]))
        PLANO[n] = float(y) + (FIO if n in N['pisos'] else 0.0)
        dist = distancia(q)
        borda = 6.0
        k = 1 - suave((dist - borda) / (55 if n in ('cemiterio', 'hospital_velho') else 16))
        rua_perto = suave((d0 - 6) / 6)   # a rua manda mais
        k = k * np.maximum(rua_perto, dist < 3)
        a = a * (1 - k) + (PLANO[n] - (0.27 if n in N['pisos'] else 0.0)) * k
    # canal: o buraco é maior que ele; a laje da margem cobre o resto
    global SEM_CANAL
    SEM_CANAL = a.copy()
    dist = distancia(CANAL)
    a = np.where((dist < 10.0) & (a > MAR + 1), np.minimum(a, a - 4.6), a)
    dist = distancia(RIO)
    a -= 2.6 * (1 - suave((dist - 4) / 7)) * (a > MAR)
    return a


def distancia(g):
    import shapely
    return shapely.distance(shapely.points(gx.ravel(), gz.ravel()), g).reshape(gx.shape)


T = terreno()

# ---------- asfalto e esquinas ----------
RAIO = 4.2
fitas = [t.linha.buffer(t.larg / 2, cap_style='flat', quad_segs=4) for t in TR]
juntas = [Point(n[0], n[2]).buffer(max([t.larg for t in TR if k in (t.a, t.b)] or [8]) / 2, quad_segs=6) for k, n in enumerate(NOS)]
asfalto = unary_union(fitas + juntas)
fechado = asfalto.buffer(RAIO, quad_segs=5).buffer(-RAIO, quad_segs=5).union(asfalto).simplify(0.04)
fechado = unary_union([Polygon(p.exterior, [h for h in p.interiors if Polygon(h).area > 6]) for p in getattr(fechado, 'geoms', [fechado])])
calcadas = fechado.buffer(CALCADA, quad_segs=4)
print('asfalto', round(fechado.area), 'm2')
P_CALC = prep(calcadas)
P_ASF = prep(fechado)

dados, onde = [], {}      # planta.bin e o índice dele


def guarda(v):
    v = np.asarray(v, '<f4').ravel()
    p = sum(len(q) for q in dados) if not dados else guarda.fim
    dados.append(v)
    guarda.fim = p + len(v)
    return p


guarda.fim = 0


def ladr(x, z):
    return '%d,%d' % (math.floor(x / LADO), math.floor(z / LADO))


def tri(pol):
    v, f = [], []
    for q in getattr(pol, 'geoms', [pol]):
        if q.geom_type != 'Polygon' or q.area < 0.02:
            continue
        aneis = [np.array(q.exterior.coords)[:-1]] + [np.array(h.coords)[:-1] for h in q.interiors]
        fim = np.cumsum([len(a) for a in aneis]).astype(np.uint32)
        p = np.vstack(aneis)
        t = earcut.triangulate_float64(p, fim)
        t = t.reshape(-1, 3) + sum(len(a) for a in v)
        v.append(p)
        f.append(t)
    if not v:
        return None
    v, f = np.vstack(v), np.vstack(f)
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    vira = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]) < 0
    f[vira] = f[vira][:, ::-1]      # no Godot, horário visto de cima
    return v, f


def em_grade(pol, altura, nome, passo=5.0):
    """Corta a figura em quadrados, para ela seguir o chão, e guarda por ladrilho."""
    junta = defaultdict(list)
    x0, z0, x1, z1 = pol.bounds
    pp = prep(pol)
    for i in range(math.floor(x0 / passo), math.ceil(x1 / passo)):
        for j in range(math.floor(z0 / passo), math.ceil(z1 / passo)):
            c = box(i * passo, j * passo, (i + 1) * passo, (j + 1) * passo)
            if pp.intersects(c):
                q = c if pp.contains(c) else c.intersection(pol)
                r = tri(q)
                if r:
                    junta[ladr((i + 0.5) * passo, (j + 0.5) * passo)].append(r)
    for k, l in junta.items():
        v = np.vstack([a for a, _ in l])
        n, f = 0, []
        for a, b in l:
            f.append(b + n)
            n += len(a)
        f = np.vstack(f)
        y = altura(v[:, 0], v[:, 1])
        p = guarda(np.c_[v[:, 0], y, v[:, 1]])
        q = guarda(f)
        onde.setdefault(k, {}).setdefault('chao', []).append([nome, p, len(v), q, f.size])


em_grade(fechado, lambda x, z: altura_rua(x, z), 'asfalto')
margem = CANAL.buffer(MARGEM, cap_style='flat').difference(CANAL.buffer(CENTRO_CANAL, cap_style='flat')).intersection(COSTA.buffer(-6)).difference(unary_union([RES['lago']]).buffer(0.2))
em_grade(margem, lambda x, z: amostra(SEM_CANAL, x, z) + 0.02, 'margem')
P_MARGEM = prep(CANAL.buffer(MARGEM + 1, cap_style='flat'))


def abaixa():
    """O chão nunca fura o asfalto nem a calçada: onde passar, desce os quatro pontos em volta."""
    global T
    x0, z0, x1, z1 = calcadas.bounds
    px, pz = np.meshgrid(np.arange(x0, x1, 1.6), np.arange(z0, z1, 1.6))
    px, pz = px.ravel(), pz.ravel()
    dentro = contains_xy(calcadas, px, pz)
    px, pz = px[dentro], pz[dentro]
    h = np.fmin(np.fmin(altura_rua(px, pz, 8.0), altura_rua(px, pz, 3.2)), altura_rua(px, pz, 0.8))
    ok = ~np.isnan(h)
    px, pz, h = px[ok], pz[ok], h[ok]
    i, j = ((px + OX) / G).astype(int), ((pz + OZ) / G).astype(int)
    for volta in range(12):
        # a malha é de triângulos: confere pela quina mais alta da mistura
        sobra = amostra(T, px, pz) - (h - 0.15)
        q = sobra > 0.005
        if not q.any():
            break
        baixa = np.zeros_like(T)
        for a in (0, 1):
            for b in (0, 1):
                np.maximum.at(baixa, (j[q] + b, i[q] + a), sobra[q] + 0.03)
        T -= baixa
    print('chão que furava a rua: sobrou', int((amostra(T, px, pz) > h - 0.02).sum()), 'de', len(px))


abaixa()

# ---------- cabeça das ruas: onde começa a esquina ----------
bocas = []
for t in TR:
    r = []
    for ini, s in ((0.0, 1), (t.comp, -1)):
        d = 0.0
        while d < t.comp * 0.45:
            e = ini + s * d
            if not any(P_ASF.contains(Point(*t.lado(e, l * (t.larg / 2 + 0.35))[[0, 2]])) for l in (-1, 1)):
                break
            d += 0.5
        r.append(round(d, 1))
    bocas.append(r)

faixas = []               # de pedestre: [trecho, distância]
for t in TR:
    if t.tipo == 'estrada' or t.comp < sum(bocas[t.k]) + 14:
        continue
    for n, ini, s, b in ((t.a, 0.0, 1, bocas[t.k][0]), (t.b, t.comp, -1, bocas[t.k][1])):
        if GRAU[n] >= 3:
            faixas.append([t.k, round(ini + s * (b + 1.9), 1), s])

# ---------- meio-fio e calçada, em volta de cada quarteirão ----------
rebaixo = [Point(*TR[k].lado(d, l * TR[k].larg / 2)[[0, 2]]) for k, d, _ in faixas for l in (-1, 1)]
arv_reb = STRtree(rebaixo)
linhas = [t.linha for t in TR]
arv_ruas = STRtree(linhas)


LOTES0 = np.array([[l[0] - OX, l[1] - OZ] for l in R['lotes']] + [v[:2] for v in N['reservas'].values()])


def sem_calcada(x, z):
    k = min(arv_ruas.query(Point(x, z).buffer(12)), key=lambda i: linhas[i].distance(Point(x, z)) - TR[i].larg / 2, default=None)
    if k is None:
        return False
    if TR[k].tipo == 'estrada':
        return True
    if TR[k].tipo == 'rodovia' and np.hypot(*(LOTES0 - (x, z)).T).min() > 42:
        return True
    return TR[k].ponte and amostra(T, x, z) < altura_rua(x, z)[0] - 1.2


aneis = []
for p in getattr(fechado, 'geoms', [fechado]):
    aneis += [p.exterior] + list(p.interiors)
beiras = []               # pontos da calçada, para os móveis dela
for an in aneis:
    l = LineString(an.coords)
    marcas = set(np.arange(0, l.length, 3.0).round(2)) | {round(l.project(Point(c)), 2) for c in an.coords[:-1]}
    for i in arv_reb.query(l.buffer(0.6)):
        q = rebaixo[i]
        if l.distance(q) < 0.6:
            c = l.project(q)
            marcas |= {round((c + a) % l.length, 2) for a in (-2.1, -1.35, 1.35, 2.1)}
    marcas = sorted(m for m in marcas if m < l.length - 0.05)
    limpo = [marcas[0]]
    for m in marcas[1:]:
        if m - limpo[-1] > 0.12:
            limpo.append(m)
    pts = np.array([l.interpolate(m).coords[0] for m in limpo])
    n = len(pts)
    d1 = np.roll(pts, -1, 0) - pts
    d1 /= np.maximum(np.hypot(*d1.T), 1e-6)[:, None]
    tg = d1 + np.roll(d1, 1, 0)
    tg /= np.maximum(np.hypot(*tg.T), 1e-6)[:, None]
    nor = np.c_[tg[:, 1], -tg[:, 0]]
    teste = pts + nor * 0.15
    if np.mean([P_ASF.contains(Point(*q)) for q in teste]) > 0.5:
        nor = -nor
    alarga = 1 / np.clip((nor * np.c_[d1[:, 1], -d1[:, 0]]).sum(1).__abs__(), 0.75, 1)
    y = altura_rua(pts[:, 0], pts[:, 1])
    est = np.array([sem_calcada(*q) for q in pts])
    fio = np.full(n, FIO)
    for i, q in enumerate(pts):
        for j in arv_reb.query(Point(*q).buffer(2.2)):
            e = rebaixo[j].distance(Point(*q))
            fio[i] = min(fio[i], 0.02 if e < 1.6 else FIO)
    s = np.array(limpo)
    amostras = np.c_[pts[:, 0], y, pts[:, 1], nor * alarga[:, None], s, fio, np.where(est, 0, 1)]
    corrida, atual = [], None
    for i in range(n):
        j = (i + 1) % n
        if est[i] and est[j]:
            atual = None
            continue
        a, b = amostras[i].copy(), amostras[j].copy()
        if j == 0:
            b[5] = l.length
        k = ladr(*((pts[i] + pts[j]) / 2))
        if atual != k or not corrida or corrida[-1][0] != k:
            corrida.append([k, [a]])
            atual = k
        corrida[-1][1].append(b)
        m = (pts[i] + pts[j]) / 2
        if not est[i]:
            beiras.append((m[0], m[1], float((a[1] + b[1]) / 2), float(nor[i][0]), float(nor[i][1]), float(np.hypot(*(pts[j] - pts[i]))), min(a[6], b[6]) < 0.1))
    beiras.append(None)
    for k, c in corrida:
        onde.setdefault(k, {}).setdefault('calcada', []).append([guarda(c), len(c)])
print('bocas', max(max(b) for b in bocas), 'faixas', len(faixas), 'calçadas', sum(b is not None for b in beiras))

# ---------- lotes ----------
VIELAS = [[(3, 48), (-8, 22), (-6, -8), (6, -34), (18, -40)], [(-34, 97), (-62, 62), (-78, 28), (-70, -12), (-62, -44), (-73, -66)], [(-62, 62), (-98, 38), (-138, 34), (-170, 48)], [(-6, -8), (-34, -16), (-70, -12)], [(18, -40), (-8, -62), (-26, -92), (-24, -118)], [(78, 5), (86, -22), (74, -52), (58, -82)], [(-24, -122), (-14, -146), (10, -166), (40, -172)]]
vielas = [bez for bez in (LineString(np.array(bezier([[a, 0, b] for a, b in v]))[:, [0, 2]]) for v in VIELAS)]
vielas = [max(getattr(q, 'geoms', [q]), key=lambda g: g.length) for q in (v.difference(calcadas) for v in vielas)]
corpo_viela = unary_union([v.buffer(1.6) for v in vielas])
P_VIELA = prep(corpo_viela)
LOTE = {'Centro': ((13, 20), (13, 18), 0.0), 'Conjunto': ((16, 22), (12, 14), 3.0), 'Vila': ((6.5, 9.5), (8.5, 12.5), 0.5), 'Baixada': ((6.5, 9), (8, 11), 0.3),
        'Interior': ((8, 11), (8.5, 11), 1.2), 'Nova': ((16, 24), (15, 20), 1.0), 'Porto': ((24, 36), (18, 26), 3.0)}
proibido = unary_union([corpo_viela, CAMPUS.buffer(5), TREM.buffer(6.5), RIO.buffer(14), CANAL.buffer(7.5), REPRESA.buffer(8)] + list(RES.values()))
P_PROIB = prep(proibido)
lotes, polis, celas = [], [], defaultdict(list)


def vizinhas(q):
    x0, z0, x1, z1 = q.bounds
    r = set()
    for i in range(math.floor(x0 / 30), math.floor(x1 / 30) + 1):
        for j in range(math.floor(z0 / 30), math.floor(z1 / 30) + 1):
            r |= set(celas[i, j])
    return r


def bate(q, menos=-1):
    return any(polis[i].intersects(q) for i in vizinhas(q) if i != menos)


def poe(q, d):
    k = len(polis)
    polis.append(q)
    lotes.append(d)
    x0, z0, x1, z1 = q.bounds
    for i in range(math.floor(x0 / 30), math.floor(x1 / 30) + 1):
        for j in range(math.floor(z0 / 30), math.floor(z1 / 30) + 1):
            celas[i, j].append(k)


fora = 0
P_LIVRE = prep(calcadas.buffer(-0.15))
for l in R['lotes']:
    b = R['bairros'][int(l[5])]
    if b == 'Morro':
        continue
    x, z = l[0] - OX, l[1] - OZ
    q = ret(x, z, l[4], l[2] - 0.1, l[3])
    if P_PROIB.intersects(q) or P_LIVRE.intersects(q) or bate(q):
        fora += 1
        continue
    poe(q, [x, z, l[2], l[3], l[4], b])
antigos = len(lotes)
centros = np.array([[d[0], d[1]] for d in lotes])
P_CALC2 = prep(calcadas)
for t in sorted(TR, key=lambda t: t.tipo != 'rua'):
    if t.ponte or t.tipo == 'estrada':
        continue
    for lado in (-1, 1):
        s = 5.0
        while s < t.comp - 5:
            p = t.lado(s, lado * (t.larg / 2 + 9))
            d = np.hypot(*(centros - p[[0, 2]]).T)
            i = int(d.argmin())
            b = lotes[i][5]
            if d[i] > 75 or b == 'Porto' or COSTA.boundary.distance(Point(p[0], p[2])) < 62:
                s += 6
                continue
            fr, fu, rec = LOTE[b]
            ok = False
            for f in (1.0, 0.75) if b != 'Centro' else (1.0, 0.7, 0.5):
                w, h = S.uniform(*fr) * f, S.uniform(*fu) * f
                m, v = t.lado(s + w / 2, lado * (t.larg / 2 + CALCADA + rec + h / 2)), t.dire(s + w / 2)
                n = np.array([v[1], -v[0]]) * lado
                q = ret(m[0], m[2], math.degrees(math.atan2(n[0], n[1])), w - 0.1, h)
                if not (P_PROIB.intersects(q) or P_CALC2.intersects(q) or bate(q)):
                    poe(q, [m[0], m[2], w, h, math.degrees(math.atan2(n[0], n[1])), b])
                    s += w
                    ok = True
                    break
            if not ok:
                s += 2.0
print('lotes: antigos', antigos, 'fora', fora, 'novos', len(lotes) - antigos)

# ---------- morro: vielas de escada e casas empilhadas ----------
incl = np.hypot(*np.gradient(gaussian_filter(T, 0.8), G))
candidatos = []
for v in vielas:
    for s in np.arange(4, v.length - 3, 2.6):
        a, b = np.array(v.interpolate(s - 1).coords[0]), np.array(v.interpolate(s + 1).coords[0])
        d = (b - a) / max(1e-6, np.hypot(*(b - a)))
        for lado in (-1, 1):
            n = np.array([-d[1], d[0]]) * lado
            candidatos.append((*(a + b) / 2, *n, True))
for _ in range(9000):
    candidatos.append((S.uniform(-195, 105), S.uniform(-205, 100), 0, 0, False))
morro = 0
arv_campus = CAMPUS.buffer(16)
for x, z, nx, nz, viela in candidatos:
    fr, fu = S.uniform(5.2, 7.6), S.uniform(5.4, 7.2)
    if viela:
        x, z = x + nx * (1.9 + fu / 2), z + nz * (1.9 + fu / 2)
        g = math.degrees(math.atan2(-nx, -nz))
    else:
        gx_, gz_ = float(amostra(T, x + 3, z) - amostra(T, x - 3, z)), float(amostra(T, x, z + 3) - amostra(T, x, z - 3))
        if math.hypot(gx_, gz_) < 0.25:
            continue
        g = math.degrees(math.atan2(-gx_, -gz_)) + S.uniform(-14, 14)
    e = ((x + 45) / 150) ** 2 + ((z + 50) / 150) ** 2
    if e > 1 or amostra(incl, x, z) > 1.0 or amostra(T, x, z) < 0.3 or COSTA.boundary.distance(Point(x, z)) < 26:
        continue
    q = ret(x, z, g, fr, fu)
    if P_CALC2.intersects(q) or P_PROIB.intersects(q) or P_VIELA.intersects(q) or bate(q.buffer(0.25 if S.random() < 0.6 else 1.6)) or q.intersects(arv_campus):
        continue
    if any(t.tipo == 'estrada' and t.linha.distance(q) < t.larg / 2 + 1.2 for t in TR):
        continue
    poe(q, [x, z, fr, fu, g, 'Morro'])
    morro += 1
print('casas do morro', morro)

# o que cada lote tem em volta
P_TUDO = prep(unary_union([proibido, calcadas, corpo_viela] + [t.linha.buffer(t.larg / 2 + 1) for t in TR if t.tipo == 'estrada']))
tudo_calc = prep(calcadas)
finais = []
for i, l in enumerate(lotes):
    x, z, fr, fu, g, b = l
    c, s = math.cos(math.radians(g)), math.sin(math.radians(g))
    loc = lambda u, v: (x + u * c + v * s, z - u * s + v * c)

    def livre(u, v, larg, dx, ate):
        """Quanto há de vão a partir do meio daquela parede."""
        k = 0.0
        while k < ate:
            m = k + 1.0
            cx, cz = loc(u + dx[0] * m / 2 * 1.0 + dx[0] * 0.03, v + dx[1] * m / 2 + dx[1] * 0.03)
            q = ret(cx, cz, g, larg if dx[1] else m, m if dx[1] else larg)
            if bate(q, i) or P_TUDO.intersects(q):
                break
            k = m
        return k
    if b == 'Morro':
        y = float(amostra(T, *loc(-fr * 0.08, fu / 2 + 0.5))) + 0.12   # a porta manda; de lado, a ladeira cobre um pouco da parede
        yy = [y, y]
        recuo = 0.0
    else:
        fr_ = [loc(u, fu / 2 + 1.0) for u in (-fr / 2, fr / 2)]
        yy = [float(v) for v in altura_rua([q[0] for q in fr_], [q[1] for q in fr_], 14.0)]
        yy = [float(amostra(T, *q)) + 0.12 if np.isnan(v) else v for v, q in zip(yy, fr_)]
        yy = [v + FIO for v in yy]
        y = max(yy)
        recuo = round(max(0.0, Point(*loc(0, fu / 2)).distance(calcadas)), 2)
        if recuo > 9:
            recuo = 1.0
    dir_, esq, tras = livre(fr / 2, 0, fu * 0.8, (1, 0), 5), livre(-fr / 2, 0, fu * 0.8, (-1, 0), 5), livre(0, -fu / 2, fr * 0.96, (0, -1), 9)
    rua = [int(tudo_calc.intersects(ret(*loc(sx * (fr / 2 + 2.2), 0), g, 4.2, fu * 0.5))) for sx in (-1, 1)]
    cantos = [float(amostra(T, *loc(u, v))) for u, v in ((-fr / 2, -fu / 2), (fr / 2, -fu / 2), (fr / 2, fu / 2), (-fr / 2, fu / 2), (0, -fu / 2), (0, fu / 2), (fr / 2, 0), (-fr / 2, 0))]
    finais.append([round(x, 2), round(z, 2), round(fr, 2), round(fu, 2), round(g, 1), b, round(y, 2), recuo, esq, dir_, tras, rua[0], rua[1], round(min(cantos), 2), round(max(cantos[:2]), 2)])

# ---------- poste, árvore e móvel da calçada ----------
LISTA = ['arvore', 'palmeira', 'bananeira', 'moita', 'lixeira', 'orelhao', 'ponto', 'saco', 'cacamba', 'caixa_luz', 'banco', 'arvore_rua', 'palmeira_rua', 'blocos', 'coqueiro', 'caixas', 'placa']
coisas = defaultdict(list)       # ladrilho -> [tipo, x, y, z, giro, tamanho]
ocupado = defaultdict(list)


def solta(tipo, x, y, z, giro, e=1.0, raio=1.0):
    coisas[ladr(x, z)].append([LISTA.index(tipo), x, y, z, giro, e])
    ocupado[math.floor(x / 10), math.floor(z / 10)].append((x, z, raio))


def vago(x, z, raio):
    i, j = math.floor(x / 10), math.floor(z / 10)
    return all((x - a) ** 2 + (z - b) ** 2 > (raio + r) ** 2 for di in (-1, 0, 1) for dj in (-1, 0, 1) for a, b, r in ocupado[i + di, j + dj])


ancoras = [(v[0], v[-1]) for v in N['ancoras'].values()]
for a, b in ancoras:
    ocupado[math.floor(a / 10), math.floor(b / 10)].append((a, b, 4.5))
for k, d, _ in faixas:
    for l in (-1, 1):
        a = TR[k].lado(d, l * (TR[k].larg / 2 + 1))
        ocupado[math.floor(a[0] / 10), math.floor(a[2] / 10)].append((a[0], a[2], 1.6))
postes = []                      # [x, y, z, giro, próximo, largura]
for t in TR:
    if t.tipo == 'estrada':
        continue
    lado = -1.0 if t.k % 2 else 1.0
    if t.nome == 'Avenida do Colégio':
        lado = 1.0 if t.k in (28,) else -1.0
        lado = 1.0
    ini, fim = bocas[t.k][0] + 5.2, t.comp - bocas[t.k][1] - 5.2
    if fim < ini:
        continue
    n = max(1, round((fim - ini) / 27))
    ant = -1
    for i in range(n + 1 if fim - ini > 14 else 1):
        d = ini + (fim - ini) * i / n
        for tenta in (0, 2.2, -2.2, 4.4, -4.4):
            p = t.lado(d + tenta, lado * (t.larg / 2 + 0.55))
            if vago(p[0], p[2], 0.6):
                break
        v = t.dire(d)
        f = np.array([v[1], -v[0]]) * lado   # para a rua
        ponte = t.ponte and amostra(T, p[0], p[2]) < p[1] - 1.2
        postes.append([p[0], p[1] + (0.0 if ponte else FIO), p[2], math.atan2(f[0], f[1]), -1, t.larg, 1 if ponte else 0])
        if ant >= 0:
            postes[ant][4] = len(postes) - 1
        ant = len(postes) - 1
        ocupado[math.floor(p[0] / 10), math.floor(p[2] / 10)].append((p[0], p[2], 1.2))

centros = np.array([[f[0], f[1]] for f in finais])
bairro_perto = lambda x, z: (lambda d: finais[int(d.argmin())][5] if d.min() < 45 else '')(np.hypot(*(centros - (x, z)).T))
# palmeira alta em fila dos dois lados: é a cara da entrada da cidade
for t in TR:
    if t.larg < 12 or t.ponte:
        continue
    for lado in (-1, 1):
        d = bocas[t.k][0] + (7 if lado < 0 else 16)
        while d < t.comp - bocas[t.k][1] - 5:
            p = t.lado(d, lado * (t.larg / 2 + 0.75))
            if not sem_calcada(p[0], p[2]) and vago(p[0], p[2], 1.0) and not RES['loja_armas'].buffer(4).contains(Point(p[0], p[2])):
                solta('palmeira_rua', p[0], p[1] + FIO, p[2], S.uniform(0, 6.3), S.uniform(10.5, 15.0), 1.2)
            d += 19
falta = 4.0
for b in beiras:
    if b is None:
        falta = 4.0
        continue
    x, z, y, nx, nz, comp, reb = b
    falta -= comp
    if falta > 0 or reb:
        continue
    x, z = x + nx * 0.62, z + nz * 0.62
    onde_ = bairro_perto(x, z)
    if not vago(x, z, 1.5) or P_ASF.contains(Point(x, z)):
        continue
    if RES['loja_armas'].buffer(5).contains(Point(x, z)):
        continue
    giro = math.atan2(-nx, -nz)
    falta = S.uniform(5.5, 10.5) if onde_ else S.uniform(13, 20)
    r = S.random()
    k = min(arv_ruas.query(Point(x, z).buffer(14)), key=lambda i: linhas[i].distance(Point(x, z)))
    larga = TR[k].larg >= 12
    y += FIO
    if not onde_:
        solta('palmeira_rua', x, y, z, S.uniform(0, 6.3), S.uniform(9.5, 14), 1.2)
    elif larga and r < 0.12:
        solta('ponto', x + nx * 0.9, y, z + nz * 0.9, giro, 1.0, 2.6)
    elif r < 0.36 and not larga:
        solta('arvore_rua', x, y, z, S.uniform(0, 6.3), S.uniform(4.2, 6.2), 1.2)
    elif r < 0.55:
        solta('lixeira', x, y, z, giro)
    elif r < 0.62:
        solta('orelhao', x, y, z, giro)
    elif r < 0.70:
        solta('caixa_luz', x, y, z, giro)
    elif r < 0.82 and onde_ != 'Nova':
        for _ in range(S.randint(2, 4)):
            solta('saco', x + S.uniform(-0.6, 0.6), y, z + S.uniform(-0.25, 0.25), S.uniform(0, 6), S.uniform(0.85, 1.25), 0.3)
    elif r < 0.88 and onde_ in ('Vila', 'Baixada', 'Centro', 'Conjunto'):
        solta('cacamba', x + nx * 0.1, y, z + nz * 0.1, giro, 2.7, 1.6)
    elif r < 0.93 and onde_ in ('Vila', 'Baixada', 'Interior'):
        solta('blocos', x, y, z, S.uniform(0, 6), 1.7)
    elif onde_ in ('Centro', 'Nova', 'Interior'):
        solta('banco', x + nx * 0.2, y, z + nz * 0.2, giro + math.pi, 3.0, 1.5)

# carro parado, só onde a rua é larga
vagas = []
for t in TR:
    if t.larg < 12 or t.ponte:
        continue
    for lado in (-1, 1):
        d = bocas[t.k][0] + 9 + S.uniform(0, 12)
        while d < t.comp - bocas[t.k][1] - 9:
            p, v = t.lado(d, lado * (t.larg / 2 - 1.02)), t.dire(d) * lado
            perto = np.hypot(*(centros - p[[0, 2]]).T).min() < 28
            if perto and all(math.hypot(p[0] - a, p[2] - b) > 11 for a, b in ancoras) and S.random() < 0.55 and not RES['posto'].buffer(8).contains(Point(p[0], p[2])):
                tipo = 'sucata' if S.random() < 0.10 else ''
                vagas.append([round(p[0], 2), round(p[1], 2), round(p[2], 2), round(math.atan2(-v[0], -v[1]), 3), tipo])
            d += S.uniform(9, 26)

# ---------- o que cobre o chão: vermelho = terra, verde = cimento, azul = areia ----------
E = 0.8                                # pontos por metro
W, H = int(R['tamanho'][0] * E), int(R['tamanho'][1] * E)


def pinta(gs):
    im = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(im)
    for g in gs:
        for q in getattr(g, 'geoms', [g]):
            if q.geom_type == 'Polygon':
                d.polygon([((x + OX) * E, (z + OZ) * E) for x, z in q.exterior.coords], fill=255)
                for h in q.interiors:
                    d.polygon([((x + OX) * E, (z + OZ) * E) for x, z in h.coords], fill=0)
    return np.asarray(im, float) / 255


mx, mz = np.meshgrid((np.arange(W) + 0.5) / E - OX, (np.arange(H) + 0.5) / E - OZ)
mapa = lambda m: amostra(m, mx.ravel(), mz.ravel()).reshape(mx.shape)
ruido = lambda s: (lambda n: n / n.std())(gaussian_filter(rng.standard_normal((H, W)), s * E, mode='wrap'))
r1, r2, r3 = ruido(14), ruido(5), ruido(1.6)
seco = pinta([COSTA])
mar_d = distance_transform_edt(seco > 0.5) / E
alt_f = mapa(SEM_CANAL)
cid_m = pinta(polis)
pred_d = distance_transform_edt(cid_m < 0.5) / E
rua_m = pinta([fechado])
rua_d = distance_transform_edt(rua_m < 0.5) / E
calc_m = pinta([calcadas])
cerca = lambda d, a: np.clip(1 - d / a, 0, 1)
quintal = cerca(pred_d, 13.0) * (rua_d > 2)
terra = np.clip(quintal * 1.1 + 0.28 * r1 * (quintal > 0) + 0.25 * r2 * (quintal > 0), 0, 1)
terra = np.maximum(terra, cerca(rua_d, 6.5) * np.clip(0.75 + 0.3 * r2, 0, 1) * (rua_d > 0))
campo_m = pinta([RES['campo'].buffer(1)])
terra = np.maximum(terra, campo_m * np.clip(0.85 + 0.14 * r2, 0.45, 1))
terra = np.maximum(terra, pinta([corpo_viela.buffer(1.2)]))
terra = np.maximum(terra, pinta([RES['cemiterio'], RES['muro'], RES['hospital_velho'], RES['estacao_velha']]) * np.clip(0.55 + 0.3 * r2, 0, 1))
terra = np.maximum(terra, gaussian_filter(pinta([TREM.buffer(4)]), 1.5) * 0.9)
terra = np.maximum(terra, np.clip((r1 - 1.15) * 0.8, 0, 0.8))      # falha solta no mato
fazenda = [ret(FX, FZ, g_, 62, 44) for FX, FZ, g_ in ((230, -335, -10), (306, -352, 6), (262, -262, -22))]
terra = np.maximum(terra, pinta(fazenda) * 0.8)
cimento = np.clip((quintal - 0.55) * 2.0, 0, 1) * (r1 + 0.6 * r2 > 0.55)
_l = N['reservas']['lago']
cimento = np.maximum(cimento, pinta([Polygon([(_l[0] + 18.5 * math.cos(a), _l[1] - 5 + 10.6 * math.sin(a)) for a in np.linspace(0, 6.28, 40)])]))
cimento = np.maximum(cimento, calc_m)        # debaixo da rua: assim ali não nasce capim
cimento = np.maximum(cimento, pinta([CANAL.buffer(MARGEM - 1).difference(CANAL.buffer(MARGEM - 5.5))]) * 0.9)
areia = np.clip(1.25 - (mar_d + 3.5 * r1) / 34, 0, 1) * (seco > 0.5) * np.clip((7.0 - alt_f) / 3.0, 0, 1)
areia = np.clip(areia * 3.0, 0, 1) * np.clip((rua_d - 4) / 2, 0, 1) * np.clip((pred_d - 6) / 3, 0, 1)
areia = np.where(seco > 0.5, areia, np.where(alt_f > MAR - 9, 1.0, 0.0))
cam = np.stack([terra, cimento, areia], -1)
cam = np.clip(cam + (r3 * 0.05)[..., None] * (cam > 0.05), 0, 1)
Image.fromarray((cam * 255).astype('u1')).save(SAI + '/chao.png', optimize=True)

# ---------- mato ----------
livre = pinta([COSTA]) * (1 - pinta([calcadas.buffer(1.2), CAMPUS.buffer(7), TREM.buffer(6), CANAL.buffer(MARGEM - 5), REPRESA.buffer(4), RIO.buffer(8), corpo_viela.buffer(0.6)] + [q.buffer(1.5) for q in RES.values()] + fazenda + [q.buffer(1.6) for q in polis]))
incl_f = mapa(incl)
serra = np.clip((alt_f - 9) / 10, 0, 1) + np.clip((incl_f - 0.16) / 0.2, 0, 1)
serra = np.clip(serra, 0, 1) * cerca(-pred_d + 30, 30) * (areia < 0.2)
perto_cidade = pred_d < 60
quantas = 0


def espalha(passo, chance, faz):
    global quantas
    nx, nz = int(R['tamanho'][0] / passo), int(R['tamanho'][1] / passo)
    for j in range(nz):
        for i in range(nx):
            x, z = (i + rng.random()) * passo, (j + rng.random()) * passo
            u, v = min(W - 1, int(x * E)), min(H - 1, int(z * E))
            if livre[v, u] < 0.5 or rng.random() > chance[v, u]:
                continue
            x, z = x - OX, z - OZ
            if vago(x, z, 0.8) and faz(x, z, u, v):
                quantas += 1


bosque = np.clip((r1 - 0.1) * 0.9, 0, 1) * (areia < 0.3)
anel = np.clip((r1 + 0.35) * 0.8, 0, 0.9) * (areia < 0.2)
vale = np.where(serra > 0.35, 0.93, np.where(perto_cidade, anel * 0.55, bosque * 0.55)) * (rua_d > 5)


def arvore(x, z, u, v):
    e = rng.uniform(6.5, 11.5) if serra[v, u] > 0.35 else rng.uniform(5.0, 8.5)
    solta('arvore', x, float(amostra(T, x, z)) - 0.15, z, rng.uniform(0, 6.3), e, 1.6)
    return True


espalha(8.2, vale * (pred_d > 5), arvore)
espalha(9.5, np.where(serra > 0.35, 0.9, 0) * (rua_d > 5) * (pred_d > 5), arvore)


def do_quintal(x, z, u, v):
    r = rng.random()
    y = float(amostra(SEM_CANAL if P_MARGEM.contains(Point(x, z)) else T, x, z)) - 0.05
    if r < 0.42:
        solta('bananeira', x, y, z, rng.uniform(0, 6.3), rng.uniform(2.3, 3.8), 0.9)
    elif r < 0.72:
        solta('arvore', x, y, z, rng.uniform(0, 6.3), rng.uniform(4.0, 6.6), 1.4)
    elif r < 0.82:
        solta('coqueiro', x, y, z, rng.uniform(0, 6.3), rng.uniform(6.0, 9.5), 0.8)
    else:
        solta('moita', x, y, z, rng.uniform(0, 6.3), rng.uniform(0.8, 1.7), 0.5)
    return True


espalha(6.0, ((pred_d > 1.8) & (pred_d < 12) & (rua_d > 4)) * 0.42, do_quintal)
espalha(9.0, ((areia > 0.5) & (areia > 0) & (rua_d < 26) & (rua_d > 4)) * 0.5, lambda x, z, u, v: solta('coqueiro', x, float(amostra(T, x, z)) - 0.1, z, rng.uniform(0, 6.3), rng.uniform(7, 12), 1.2) or True)


def moita(x, z, u, v):
    solta('moita', x, float(amostra(T, x, z)) - 0.05, z, rng.uniform(0, 6.3), rng.uniform(0.6, 1.8), 0.5)
    return True


espalha(7.0, np.where((serra > 0.35) | (r1 > 0.2), 0.35, 0.12) * (areia < 0.2) * (rua_d > 3.5), moita)
print('mato', quantas, 'postes', len(postes), 'vagas', len(vagas))

for k, l in coisas.items():
    onde.setdefault(k, {})['coisas'] = [guarda(l), len(l)]
tf = np.clip(np.round(T * 100), -32000, 32000).astype('<i2')
def piso():
    """O asfalto de pisar: a mesma figura em triângulos grandes. Onde é plano, um quadrado de 20 m vale por
    dezesseis de 5, que é o passo do asfalto de ver; a física paga por triângulo perto do carro. A beirada entra um pouco debaixo do meio-fio."""
    pol = fechado.buffer(0.12, join_style='mitre').simplify(0.1)
    pp = prep(pol)
    junta = defaultdict(list)

    def altura(x, z):
        y = altura_rua(x, z)
        return np.where(np.isnan(y), altura_rua(x, z, 14.0), y)

    def corta(x, z, lado):
        c = box(x, z, x + lado, z + lado)
        if not pp.intersects(c):
            return
        if lado > 5.1:  # nos pontos do asfalto de ver, que é de 5 em 5, os dois têm de bater
            g = np.arange(0, lado + 0.1, 5.0)
            px, pz = [q.ravel() for q in np.meshgrid(x + g, z + g)]
            if not pp.contains(c):
                v = tri(c.intersection(pol))
                if v:
                    px, pz = np.r_[px, v[0][:, 0]], np.r_[pz, v[0][:, 1]]
            d = contains_xy(pol, px, pz) | (np.arange(len(px)) >= len(g) ** 2)
            if d.sum() > 3:
                px, pz = px[d], pz[d]
                y = altura(px, pz)
                m = np.c_[px - x, pz - z, np.ones(len(px))]
                torto = np.abs(m @ np.linalg.lstsq(m, y, rcond=None)[0] - y).max()
                if torto > 0.012:
                    for i in (0, 1):
                        for j in (0, 1):
                            corta(x + i * lado / 2, z + j * lado / 2, lado / 2)
                    return
        r = tri(c if pp.contains(c) else c.intersection(pol))
        if r:
            junta[ladr(x + lado / 2, z + lado / 2)].append(r)

    x0, z0, x1, z1 = pol.bounds
    for i in range(math.floor(x0 / 20), math.ceil(x1 / 20)):
        for j in range(math.floor(z0 / 20), math.ceil(z1 / 20)):
            corta(i * 20.0, j * 20.0, 20.0)
    total = 0
    for k, l in junta.items():
        t = np.vstack([v[f.ravel()] for v, f in l])
        y = altura(t[:, 0], t[:, 1])
        assert not np.isnan(y).any()
        onde.setdefault(k, {})['piso'] = [guarda(np.c_[t[:, 0], y, t[:, 1]]), len(t)]
        total += len(t) // 3
    print('piso', total, 'triângulos, contra', sum(c[4] // 3 for o in onde.values() for c in o.get('chao', []) if c[0] == 'asfalto'))


piso()

tf.tofile(SAI + '/altura.bin')
np.hstack(dados).astype('<f4').tofile(SAI + '/planta.bin')
pisos = {}
for n, m in N['pisos'].items():
    q = RES[n].difference(calcadas if n == 'praca' else calcadas.buffer(-0.05))
    q = max(getattr(q, 'geoms', [q]), key=lambda g: g.area).simplify(0.05)
    v, f = tri(q)
    pisos[n] = dict(mat=m, y=round(PLANO[n], 3), v=v.round(2).tolist(), f=f.ravel().tolist(), borda=[[round(a, 2), round(b, 2)] for a, b in q.exterior.coords[:-1]])
vv = []
for v in vielas:
    l = []
    for s in np.linspace(0, v.length, max(3, int(v.length / 2.4))):
        x, z = v.interpolate(s).coords[0]
        a, b = np.array(v.interpolate(max(0, s - 0.5)).coords[0]), np.array(v.interpolate(min(v.length, s + 0.5)).coords[0])
        d = (b - a) / max(1e-6, np.hypot(*(b - a)))
        l.append([x, max(float(amostra(T, x + d[1] * e, z - d[0] * e)) for e in (-1.1, 0, 1.1)) + 0.1, z])
    vv.append([[round(c, 2) for c in p] for p in l])
json.dump(dict(
    _leia='Gerado por assets/predios/fonte/planta.py. lotes = [x, z, frente, fundo, giro, bairro, altura da porta, recuo até a calçada, vão à esquerda, à direita, atrás, rua à esquerda, à direita, chão mais baixo, chão mais alto atrás].',
    altura_ruas=[t.pontos[:, 1].round(2).tolist() for t in TR], altura_nos=NOS[:, 1].round(2).tolist(),
    bocas=bocas, faixas=faixas, lotes=finais, postes=[[round(float(c), 3) for c in p] for p in postes], vagas=vagas,
    planos={k: round(v, 3) for k, v in PLANO.items()}, pisos=pisos, vielas=vv, tipos=LISTA,
    fazenda=[[round(c, 1) for c in q] for q in ((230, -335, -10, 62, 44), (306, -352, 6, 62, 44), (262, -262, -22, 62, 44))], ladrilhos=onde),
    open(SAI + '/planta.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print('planta.bin', guarda.fim * 4 // 1024, 'KB')
