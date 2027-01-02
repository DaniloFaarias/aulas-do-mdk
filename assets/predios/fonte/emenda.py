#!/usr/bin/env python3
"""Põe na planta já feita uma reserva nova de dados/cidade_nova.json, sem sortear de novo as casas da região.
Rodar planta.py inteiro também serve, mas troca mais de quinhentas casas de lugar.

Aplana o terreno da reserva em altura.bin, ajusta o que nasce em volta em planta.bin e escreve o plano e o piso
em planta.json. Vale para reserva de frente para rua plana. Rodar duas vezes dá no mesmo.

Uso: pip install numpy; python3 assets/predios/fonte/emenda.py fabrica
"""
import json
import math
import os
import sys
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, '..', '..', '..')
FIO = 0.15
nome = sys.argv[1]
R = json.load(open(os.path.join(RAIZ, 'dados/regiao.json')))
N = json.load(open(os.path.join(RAIZ, 'dados/cidade_nova.json')))
ARQ = os.path.join(AQUI, '..', 'planta.json')
texto = open(ARQ).read()
P = json.loads(texto)
if nome in P['planos']:
    sys.exit('a planta já tem ' + nome)
OX, OZ = R['origem']
col, lin = R['altura']['colunas'], R['altura']['linhas']
ALT = os.path.join(AQUI, '..', 'altura.bin')
antes = np.fromfile(ALT, dtype='<i2').reshape(lin, col) * 0.01
x0, z0, giro, fr, fu = N['reservas'][nome]
g = math.radians(giro)
c, s = math.cos(g), math.sin(g)


def na_reserva(x, z):
    """Coordenadas da reserva: u para o lado, w para a rua."""
    dx, dz = x - x0, z - z0
    return dx * c - dz * s, dx * s + dz * c


def rua(x, z):
    """Altura e distância do eixo da rua mais perto, e a meia largura dela."""
    melhor = (9e9, 0.0, 0.0)
    for t, hs in zip(R['trechos'], P['altura_ruas']):
        for p, y in zip(t['pontos'], hs):
            d = math.hypot(p[0] - OX - x, p[2] - OZ - z)
            if d < melhor[0]:
                melhor = (d, y, t['largura'] / 2)
    return melhor


frente = (x0 + s * fu / 2, z0 + c * fu / 2)
y = rua(*frente)[1] + FIO
suave = lambda k: (lambda q: q * q * (3 - 2 * q))(min(1.0, max(0.0, k)))
novo = antes.copy()
for j in range(lin):
    for i in range(col):
        x, z = i * 5 - OX, j * 5 - OZ
        u, w = na_reserva(x, z)
        d = math.hypot(max(0, abs(u) - fr / 2), max(0, abs(w) - fu / 2))
        if d > 22:
            continue
        k = 1 - suave((d - 6) / 16)
        r = rua(x, z)
        k *= max(suave((r[0] - r[2] - 6) / 6), 1.0 if d < 3 else 0.0)
        novo[j, i] = antes[j, i] * (1 - k) + (y - 0.27) * k
np.round(novo * 100).astype('<i2').tofile(ALT)


def altura(a, x, z):
    u, v = (x + OX) / 5, (z + OZ) / 5
    i, j = int(u), int(v)
    fu_, fv = u - i, v - j
    return (a[j, i] * (1 - fu_) + a[j, i + 1] * fu_) * (1 - fv) + (a[j + 1, i] * (1 - fu_) + a[j + 1, i + 1] * fu_) * fv


BIN = os.path.join(AQUI, '..', 'planta.bin')
b = np.fromfile(BIN, dtype='<f4')
mexeu = 0
for k in P['ladrilhos'].values():  # árvore e mato em volta acompanham o chão
    for i in range(*((int(k['coisas'][0]), int(k['coisas'][0] + k['coisas'][1] * 6), 6) if 'coisas' in k else (0, 0, 1))):
        x, z = float(b[i + 1]), float(b[i + 3])
        if math.hypot(x - x0, z - z0) < fr + fu:
            dy = altura(novo, x, z) - altura(antes, x, z)
            if abs(dy) > 0.005:
                b[i + 2] += dy
                mexeu += 1
b.tofile(BIN)
canto = lambda u, w: [round(x0 + u * c + w * s, 2), round(z0 - u * s + w * c, 2)]
v = [canto(fr / 2, -fu / 2), canto(-fr / 2, -fu / 2), canto(-fr / 2, fu / 2), canto(fr / 2, fu / 2)]
d = lambda o: json.dumps(o, ensure_ascii=False, separators=(',', ':'))
i = texto.index('"planos":{') + len('"planos":{')
texto = texto[:i] + '"%s":%s,' % (nome, round(y, 3)) + texto[i:]
if nome in N['pisos']:
    i = texto.index('"pisos":{') + len('"pisos":{')
    texto = texto[:i] + '"%s":' % nome + d({'mat': N['pisos'][nome], 'y': round(y, 3), 'v': v, 'f': [1, 0, 3, 1, 3, 2], 'borda': v}) + ',' + texto[i:]
json.loads(texto)
open(ARQ, 'w').write(texto)
print(nome, 'no plano', round(y, 3), 'e', mexeu, 'plantas reassentadas')
