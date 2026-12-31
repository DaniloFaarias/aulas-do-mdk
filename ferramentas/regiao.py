#!/usr/bin/env python3
"""Tira de docs/conceito/cena/geo.py a geografia da região e grava dados/regiao.json.

Uso: pip install numpy scipy; python3 ferramentas/regiao.py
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
PASSO = 20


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


alt = g.alt[::PASSO // g.q, ::PASSO // g.q]
suave = g.alt[::2, ::2]
represa = [[round(1500 + 105 * np.cos(a), 1), round(560 + 52 * np.sin(a), 1)] for a in np.linspace(0, 2 * np.pi, 24, endpoint=False)]
estradas = [
    dict(nome='Rodovia do Cebolão', tipo='rodovia', largura=13, pontos=lista(g.rodovia)),
    dict(nome='Avenida Beira-Mar', tipo='avenida', largura=12, pontos=lista(g.orla)),
    dict(nome='Avenida do Colégio', tipo='avenida', largura=12, pontos=lista(g.oeste)),
    dict(nome='Orla Nova', tipo='avenida', largura=12, pontos=lista(g.orla2)),
    dict(nome='Estrada da Serra', tipo='estrada', largura=8, pontos=lista(g.serrana)),
    dict(nome='Ladeira do Morro', tipo='estrada', largura=7, pontos=lista(g.morrov)),
    dict(nome='Estrada da Fazenda', tipo='estrada', largura=7, pontos=lista(g.fazenda)),
]
for k, r in enumerate(g.ruas):
    estradas.append(dict(nome='', tipo='rua', largura=9, pontos=lista(r)))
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
    _leia='Gerado por ferramentas/regiao.py. x = leste, z = sul, em metros, dentro da região de 2400 por 1800. No jogo, subtraia "origem". A altura é uma grade de "passo" metros, linha por linha, de norte para sul. Cada estrada é uma curva que passa pelos pontos.',
    tamanho=[g.W, g.H], origem=list(ORIGEM),
    altura=dict(passo=PASSO, colunas=alt.shape[1], linhas=alt.shape[0], dados=[int(round(v)) for v in (alt * 10).ravel()], escala=0.1),
    costa=contornos(suave, 0.0), agua=[represa],
    rio=dict(largura=14, pontos=lista(g.rio)), trem=dict(largura=5, pontos=lista(g.trem)),
    estradas=estradas,
    lugares=[dict(nome=n, tipo=t, em=[x, z], raio=r) for n, t, x, z, r in lugares],
    ancoras={k: list(v) for k, v in ancoras.items()},
)
with open(os.path.join(AQUI, '..', 'dados', 'regiao.json'), 'w', encoding='utf-8') as f:
    f.write('{\n' + ',\n'.join(' %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False, separators=(',', ':'))) for k, v in d.items()) + '\n}\n')
print('costa', [len(c) for c in d['costa']], 'estradas', len(estradas), 'altura', min(d['altura']['dados']), max(d['altura']['dados']))
