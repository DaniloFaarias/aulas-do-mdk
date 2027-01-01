# Veículos novos do bairro (01/01/2027). Todos desenhados aqui, sem o pacote: rodam com `python3 gera.py novos`.
# As rodas usam os desenhos que já estão em rodas.png. Nada de marca: letreiros e formas são nossos.

AMARELO, VERMELHO, BRANCO, AZUL = (.95, .74, .08), (.72, .06, .05), (.93, .93, .90), (.10, .22, .48)
LARANJA = (.92, .48, .06)

def tela_de(C, baixo, ppm, lados=1, xmax=1.0, encolhe={}, extra=0):
    """Tamanho da pintura que cabe o lado, a faixa de cima e, embaixo, `extra` linhas para placas."""
    topo = max(p[1] for p in C)
    per = 2 + sum(math.dist(a, b) * ppm * encolhe.get(i, 1.0) for i, (a, b) in enumerate(zip(C, C[1:])))
    comp = (max(p[0] for p in C) - min(p[0] for p in C)) * ppm + 4
    alto = int((topo - baixo) * ppm) + 4
    return (int(max(per, comp)) + 12, alto * lados + 2 + int(xmax * ppm) + 8 + extra)

def sobra(s):
    """Primeira linha livre da pintura, abaixo da faixa de cima."""
    return s.vt + int(max(abs(p[0]) for t in s.m.tinta for p in t) * s.ppm) + 4

def luzinha(tam, p):
    """Caixa para os materiais de giroflex (cor lisa, sem textura)."""
    q = Malha()
    q.caixa(tam, p, (0, 0, 0))
    return [tuple(np.array([*v, 0, 0]) for v in t) for t, _ in q.cor]

def placa(m, P, cantos, r, fora):
    """Quadro plano na tinta que mostra o retângulo r = (u0, v0, u1, v1) da pintura, em pé.
    cantos: embaixo à esquerda, embaixo à direita, em cima à direita, em cima à esquerda, vistos de fora."""
    u0, v0, u1, v1 = r
    uv = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
    m.tinta += [conserta(t, np.array(fora, float)) for t in leque([np.array([*p, u / P.w, v / P.h]) for p, (u, v) in zip(cantos, uv)])]

def quadro(P, r, fundo, texto, cor, alto, larg=None):
    """Pinta um retângulo da pintura (para uma placa) com um letreiro no meio."""
    P.det(ret(*r), fundo)
    if texto:
        P.letra(texto, (r[0] + r[2]) / 2, (r[1] + r[3]) / 2 + .3, alto, cor, larg=larg)

def luz_plana(m, cx, cy, z, w, h, qual):
    a = [np.array([cx + dx * w / 2, cy + dy * h / 2, z]) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.luz += [(t, qual) for t in leque(a)]

def espelhos(m, x, y, z, braco=.10):
    for l in (1, -1):
        m.caixa((.05, .15, .11), (l * (x + braco), y, z), PRETO)
        m.tubo((l * x, y - .04, z + .02), (l * (x + braco), y - .04, z + .02), .015, .015, PRETO, 4)

def meio_t(s, i, f):
    """Coluna da faixa de cima numa fração do segmento i."""
    return s.acum[i] + (s.acum[i + 1] - s.acum[i]) * f

def farol_redondo(s, i, f, x, r, aro=(.08, .08, .085)):
    c = (meio_t(s, i, f), s.vt + x * s.ppm)
    s.P.det(bola(*c, (r + .04) * s.ppm, 12), aro)
    q = bola(*c, r * s.ppm)
    s.P.det(q, (.92, .93, .88))
    s.lampada(q, FAROL)

def farol_ret(s, i, f0, f1, x0, x1, borda=.03):
    """Farol retangular com moldura escura."""
    d = borda * s.ppm
    a = s.T(i, f0, f1, x0, x1)
    s.P.det([(a[0][0] - d, a[0][1] - d), (a[1][0] + d, a[1][1] - d), (a[2][0] + d, a[2][1] + d), (a[3][0] - d, a[3][1] + d)], (.08, .08, .085))
    s.P.det(a, (.92, .93, .88))
    s.lampada(a, FAROL)

def lanternas(s, i, f0, f1, x0, x1, re=None):
    """Lanterna vermelha; re = (f0, f1, x0, x1) da luz de ré, branca."""
    q = s.T(i, f0, f1, x0, x1)
    s.P.det(q, (.62, .05, .05))
    s.lampada(q, LANTERNA)
    if re:
        q = s.T(i, *re)
        s.P.det(q, (.82, .82, .80))
        s.lampada(q, RE)

def seta(s, i, f0, f1, x0, x1):
    s.P.det(s.T(i, f0, f1, x0, x1), (.90, .46, .06))

def roda_x(X, z, y, larg):
    return X(z, y) - larg / 2 - .03

# ---------------------------------------------------------------- Perueiro: a perua escolar, de bico chato
C = [(-2.15, .40), (-2.18, .95), (-2.10, 1.22), (-1.97, 1.80), (-1.84, 1.93), (1.98, 1.93), (2.10, 1.82), (2.16, 1.22), (2.13, .40)]
XE = lambda z, y: .88 - .07 * max(0.0, (abs(z) - 1.85) / .33) ** 1.5
XE2 = lambda z, y: .86 - (y - 1.22) * .10 - .05 * max(0.0, (abs(z) - 1.80) / .36) ** 1.5
s = Perfil(C, (2, 7), XE, XE2, [(-1.20, .40, .34), (1.20, .40, .34)], .36, 30, tela_de(C, .36, 30, 2, extra=14), .03,
           [-1.9, -1.55, -1.2, -.6, 0, .6, 1.2, 1.9], [.7, .95, 1.02, 1.22, 1.6], 2)
P = s.P
for l in (1, -1):
    Lw = lambda q: s.L(q, l)
    P.det(Lw([(-2.25, 1.86), (-1.11, 1.86), (-1.11, 1.25), (-2.25, 1.25)]), PRETO)
    P.janela(Lw([(-1.86, 1.78), (-1.15, 1.78), (-1.15, 1.30), (-2.0, 1.30)]))
    P.det(Lw([(1.99, 1.86), (2.25, 1.86), (2.25, 1.25), (1.99, 1.25)]), PRETO)
    for a, b in ((-1.0, -.08), (.05, .95), (1.08, 1.92)):
        P.det(Lw([(a - .04, 1.81), (b + .04, 1.81), (b + .04, 1.27), (a - .04, 1.27)]), PRETO)
        P.janela(Lw([(a, 1.78), (b, 1.78), (b, 1.30), (a, 1.30)]))
    P.det(Lw([(-2.2, 1.20), (2.2, 1.20), (2.2, 1.02), (-2.2, 1.02)]), AMARELO)
    P.det(Lw([(-2.2, 1.205), (2.2, 1.205), (2.2, 1.19), (-2.2, 1.19)]), PRETO)
    P.det(Lw([(-2.2, 1.03), (2.2, 1.03), (2.2, 1.015), (-2.2, 1.015)]), PRETO)
    q = Lw([(.35, 1.11)])[0]
    P.letra('ESCOLAR', q[0], q[1], 4.4, (.04, .04, .04), 'espelho' if l > 0 else 0)
    for z in (-1.12, -1.92):
        P.risco(*Lw([(z, 1.80), (z, .52)]), .5)
    if l > 0:     # porta de correr do lado da calçada
        for z in (-.05, 1.0):
            P.risco(*Lw([(z, 1.84), (z, .52)]), .5)
        P.risco(*Lw([(-.05, .52), (1.0, .52)]), .5)
        P.det(Lw([(.0, .95), (.16, .95), (.16, .91), (.0, .91)]), CROMO)
    else:
        P.risco(*Lw([(1.7, 1.0), (1.7, .52)]), .5)
    P.det(Lw([(-1.30, .98), (-1.16, .98), (-1.16, .94), (-1.30, .94)]), CROMO)
    P.det(Lw([(-2.2, .50), (2.2, .50), (2.2, .40), (-2.2, .40)]), PRETO)
P.janela(s.T(2, .06, .95, 0, .76))
P.det(s.T(2, .0, .06, 0, .84), PRETO); P.det(s.T(2, .95, 1.0, 0, .84), PRETO)
P.janela(s.T(6, .10, .92, 0, .72))
farol_ret(s, 0, .60, .90, .48, .78)
seta(s, 0, .40, .55, .55, .75)
P.det(s.T(0, .0, .20, 0, .9), PRETO)
P.det(s.T(6, .0, .10, 0, .84), PRETO); P.det(s.T(6, .92, 1.0, 0, .84), PRETO)
lanternas(s, 7, .10, .42, .62, .82, (.10, .22, .50, .61))
seta(s, 7, .22, .42, .50, .61)
y0 = sobra(s)
quadro(P, (4, y0, 64, y0 + 10), AMARELO, 'ESCOLAR', PRETO, 7)
placa(s.m, P, [(.55, 1.02, -2.215), (-.55, 1.02, -2.215), (-.55, 1.17, -2.145), (.55, 1.17, -2.145)], (4, y0, 64, y0 + 10), (0, 0, -1))
placa(s.m, P, [(-.50, 1.00, 2.20), (.50, 1.00, 2.20), (.50, 1.14, 2.198), (-.50, 1.14, 2.198)], (4, y0, 64, y0 + 10), (0, 0, 1))
P.det(s.T(7, .80, 1.0, 0, .9), PRETO)
P.det(s.T(7, .50, .62, .0, .22), (.78, .78, .72))         # placa
s.m.caixa((1.80, .16, .14), (0, .50, -2.21), PRETO); s.m.caixa((1.80, .16, .14), (0, .50, 2.19), PRETO)
espelhos(s.m, .86, 1.58, -1.88)
for l in (1, -1):
    s.m.tubo((l * .68, 1.95, -1.6), (l * .68, 1.95, 1.7), .022, .022, PRETO, 5)      # calha do teto
z = -1.45
interior(s.m, .80, .45, 1.20, z - .42, 2.0, [z, z + .8, z + 1.6, z + 2.4], (.40, 1.93 - 1.40))
fecha('escolar', s.m, P, 1.20, .34, 'van', .22, [roda_x(XE, 1.2, .34, .22)] * 2, (.40, 1.93 - 1.40, z), .8)

# ---------------------------------------------------------------- Resgate: ambulância de bico curto e baú alto
C = [(-2.62, .42), (-2.63, .92), (-2.50, 1.08), (-1.78, 1.18), (-1.36, 1.84), (-1.24, 1.92), (-1.03, 1.94), (-.99, 2.46), (-.88, 2.56), (2.52, 2.56), (2.62, 2.46), (2.63, 1.20), (2.60, .42)]
def XR(z, y):
    return .97 - .06 * max(0.0, (-z - 2.25) / .38) ** 1.5
def XR2(z, y):
    k = min(1.0, max(0.0, (z + 1.25) / .25))
    return (.91 - (y - 1.18) * .10) * (1 - k) + .965 * k
s = Perfil(C, (3, 11), XR, XR2, [(-1.55, .43, .37), (1.55, .43, .37)], .40, 26, tela_de(C, .40, 26, 2, extra=14), .025,
           [-2.2, -1.55, -1.25, -1.0, -.4, .3, 1.0, 1.55, 2.2], [.7, .95, 1.18, 1.6, 2.0, 2.3], 2)
P = s.P
for l in (1, -1):
    Lw = lambda q: s.L(q, l)
    P.det(Lw([(-1.86, 1.90), (-1.0, 1.90), (-1.0, 1.22), (-1.86, 1.22)]), PRETO)
    P.janela(Lw([(-1.70, 1.26), (-1.37, 1.80), (-1.06, 1.82), (-1.06, 1.26)]))
    P.det(Lw([(-2.7, 1.13), (2.7, 1.13), (2.7, .95), (-2.7, .95)]), VERMELHO)
    P.det(Lw([(-.95, 2.36), (2.7, 2.36), (2.7, 2.28), (-.95, 2.28)]), VERMELHO)
    q = Lw([(.85, 1.72)])[0]
    P.letra('RESGATE', q[0], q[1], 8.5, VERMELHO, 'espelho' if l > 0 else 0)
    q = Lw([(.85, 1.40)])[0]
    P.letra('EMERGÊNCIA MÉDICA', q[0], q[1], 3.2, (.15, .15, .18), 'espelho' if l > 0 else 0)
    for z in (-1.02, -1.78):
        P.risco(*Lw([(z, 1.90), (z, .55)]), .5)
    if l > 0:      # porta lateral do baú
        for z in (-.55, .35):
            P.risco(*Lw([(z, 2.20), (z, .55)]), .5)
        P.risco(*Lw([(-.55, 2.20), (.35, 2.20)]), .5)
        P.janela(Lw([(-.45, 2.12), (.25, 2.12), (.25, 1.72), (-.45, 1.72)]))
    P.det(Lw([(-2.7, .52), (2.7, .52), (2.7, .42), (-2.7, .42)]), PRETO)
P.janela(s.T(3, .06, .95, 0, .76)); P.det(s.T(3, .0, .06, 0, .9), PRETO); P.det(s.T(3, .95, 1.0, 0, .9), PRETO)
P.det(s.T(0, .0, .22, 0, 1.0), PRETO)
P.det(s.T(0, .30, .88, 0, .40), (.06, .06, .065))
for k in range(4):
    P.det(s.T(0, .36 + k * .13, .41 + k * .13, 0, .38), (.40, .40, .42))
farol_ret(s, 0, .55, .88, .50, .84)
seta(s, 0, .36, .50, .62, .84)
P.det(s.T(6, .15, .85, 0, .9), VERMELHO)
P.det(s.T(10, .05, .35, .08, .80), PRETO); P.janela(s.T(10, .07, .33, .12, .76))
P.det(s.T(10, .05, 1.0, 0, .025), (.2, .2, .2))
P.det(s.T(10, .60, .70, 0, .96), VERMELHO)
lanternas(s, 10, .72, .92, .80, .94, (.92, .99, .80, .94))
P.det(s.T(11, .70, 1.0, 0, .97), PRETO)
y0 = sobra(s)
quadro(P, (4, y0, 74, y0 + 11), BRANCO, 'RESGATE', VERMELHO, 8)
placa(s.m, P, [(-.62, 1.48, 2.655), (.62, 1.48, 2.655), (.62, 1.68, 2.655), (-.62, 1.68, 2.655)], (4, y0, 74, y0 + 11), (0, 0, 1))
placa(s.m, P, [(.62, 2.12, -1.03), (-.62, 2.12, -1.03), (-.62, 2.32, -1.013), (.62, 2.32, -1.013)], (4, y0, 74, y0 + 11), (0, 0, -1))
s.m.caixa((1.95, .18, .16), (0, .52, -2.68), PRETO); s.m.caixa((1.95, .16, .18), (0, .50, 2.67), PRETO)
espelhos(s.m, .86, 1.62, -1.70, .16)
s.m.giro_v = luzinha((.55, .12, .22), (-.50, 2.62, -.84)) + luzinha((.16, .14, .10), (-.80, 2.40, 2.62))
s.m.giro_b = luzinha((.55, .12, .22), (.50, 2.62, -.84)) + luzinha((.16, .14, .10), (.80, 2.40, 2.62))
s.m.quad((-.9, 1.18, -1.0), (.9, 1.18, -1.0), (.9, 2.5, -1.0), (-.9, 2.5, -1.0), FORRO)      # parede da cabine
z = -1.30
interior(s.m, .86, .62, 1.18, z - .52, -1.02, [z], (.42, 1.92 - 1.40))
fecha('resgate', s.m, P, 1.55, .37, 'bau', .26, [roda_x(XR, 1.55, .37, .26)] * 2, (.42, 1.92 - 1.40, z), .9)

# ---------------------------------------------------------------- Coleta: caminhão de lixo, cabine avançada e caçamba que compacta
C = [(-3.70, .52), (-3.73, 1.25), (-3.72, 1.62), (-3.66, 2.48), (-3.52, 2.68), (-2.32, 2.70), (-2.24, 2.74), (-2.20, 3.00), (2.95, 3.00), (3.60, 2.42), (3.72, 1.15), (3.64, .52)]
def XL(z, y):
    if z < -2.28:
        return 1.10 - max(0.0, y - 2.35) * .20 - .06 * max(0.0, (-z - 3.45) / .28) ** 1.5
    return 1.15 - .05 * max(0.0, (z - 3.3) / .42)
s = Perfil(C, None, XL, None, [(-2.0, .55, .48), (2.0, .55, .48)], .50, 24, tela_de(C, .50, 24, 2, 1.2, {7: .5}, extra=16), .02,
           [-3.4, -2.8, -2.28, -2.0, -1.2, -.4, .4, 1.2, 2.0, 2.8, 3.3], [.8, 1.1, 1.6, 2.1, 2.5], 2, {7: .5})
P = s.P
for l in (1, -1):
    Lw = lambda q: s.L(q, l)
    P.det(Lw([(-3.9, 2.56), (-2.40, 2.56), (-2.40, 1.70), (-3.9, 1.70)]), PRETO)
    P.janela(Lw([(-3.50, 2.50), (-2.48, 2.50), (-2.48, 1.76), (-3.62, 1.76)]))
    P.risco(*Lw([(-2.42, 2.62), (-2.42, .80)]), .5); P.risco(*Lw([(-3.55, 1.70), (-3.55, .80)]), .5)
    P.det(Lw([(-3.9, 1.18), (-2.28, 1.18), (-2.28, 1.08), (-3.9, 1.08)]), (.08, .08, .085))
    P.det(Lw([(-2.20, 1.05), (3.8, 1.05), (3.8, .52), (-2.20, .52)]), (.10, .10, .11))
    P.det(Lw([(-2.20, 1.25), (3.8, 1.25), (3.8, 1.18), (-2.20, 1.18)]), (.92, .80, .10))
    for z in np.arange(-1.9, 3.0, .7):
        P.risco(*Lw([(z, 2.95), (z, 1.30)]), .62)
    P.det(Lw([(-1.55, 2.55), (2.35, 2.55), (2.35, 1.55), (-1.55, 1.55)]), (.95, .95, .92))
    q = Lw([(.40, 2.17)])[0]
    P.letra('LIMPA BAIRRO', q[0], q[1], 6.5, (.10, .35, .12), 'espelho' if l > 0 else 0)
    q = Lw([(.40, 1.80)])[0]
    P.letra('COLETA DE LIXO  ·  NÃO JOGUE NA RUA', q[0], q[1], 2.6, (.12, .12, .14), 'espelho' if l > 0 else 0)
P.janela(s.T(2, .07, .92, 0, .96)); P.det(s.T(2, .0, .07, 0, 1.2), PRETO); P.det(s.T(2, .92, 1.0, 0, 1.2), PRETO)
P.det(s.T(1, .10, .90, 0, .62), (.06, .06, .065))
for k in range(4):
    P.det(s.T(1, .18 + k * .18, .26 + k * .18, 0, .60), (.36, .36, .38))
farol_ret(s, 1, .15, .85, .70, 1.0)
seta(s, 0, .78, .95, .80, 1.02)
P.det(s.T(0, .0, .35, 0, 1.2), PRETO)
P.det(s.T(8, .05, .95, 0, 1.1), (.10, .10, .11))
P.det(s.T(9, .0, .62, 0, .98), (.035, .035, .04))
for k in range(8):
    P.det(s.T(9, .66, .76, k * .13, k * .13 + .065), (.92, .80, .10) if k % 2 else PRETO)
lanternas(s, 9, .78, .90, .84, 1.05, (.90, .97, .84, 1.05))
P.det(s.T(10, .0, 1.0, 0, 1.2), PRETO)
y0 = sobra(s)
quadro(P, (4, y0, 64, y0 + 12), (.95, .95, .92), 'COLETA', (.10, .35, .12), 8)
placa(s.m, P, [(.80, 2.20, -3.69), (-.80, 2.20, -3.69), (-.80, 2.42, -3.676), (.80, 2.42, -3.676)], (4, y0, 64, y0 + 12), (0, 0, -1))
s.m.caixa((2.26, .24, .18), (0, .62, -3.78), PRETO)
s.m.caixa((2.10, .08, .40), (0, .66, 3.90), (.12, .12, .12))          # degrau do gari
for l in (1, -1):
    s.m.tubo((l * .85, .80, 3.88), (l * .85, 1.75, 3.86), .025, .025, CROMO, 6)
    s.m.caixa((.12, .35, .40), (l * 1.12, 1.35, -3.40), PRETO)         # espelhão
    s.m.tubo((l * 1.08, 1.60, -3.55), (l * 1.18, 1.52, -3.42), .02, .02, PRETO, 4)
    s.m.caixa((.30, .18, .70), (l * .98, .78, .6), (.06, .06, .065))   # tanque e caixa de ferramenta
s.m.giro_l = luzinha((.30, .13, .22), (-.55, 2.78, -2.95)) + luzinha((.30, .13, .22), (.55, 2.78, -2.95)) + luzinha((.18, .14, .12), (-.92, 3.06, 2.92)) + luzinha((.18, .14, .12), (.92, 3.06, 2.92))
s.m.quad((-1.05, 1.0, -2.30), (1.05, 1.0, -2.30), (1.05, 2.66, -2.30), (-1.05, 2.66, -2.30), FORRO)
z = -3.0
interior(s.m, 1.02, 1.02, 1.70, z - .38, -2.30, [z], (.50, 2.70 - 1.40))
fecha('coleta', s.m, P, 2.0, .48, 'bau', .34, [roda_x(XL, 2.0, .48, .34)] * 2, (.50, 2.70 - 1.40, z), .8)

# ---------------------------------------------------------------- Gás da Vila: caminhãozinho de carroceria aberta com os botijões
C = [(-2.72, .56), (-2.74, 1.20), (-2.58, 1.36), (-2.00, 1.44), (-1.60, 2.12), (-1.48, 2.24), (-.86, 2.25), (-.79, 2.16), (-.76, 1.44), (-.77, .56)]
XG = lambda z, y: .96 - .06 * max(0.0, (-z - 2.40) / .34) ** 1.5
XG2 = lambda z, y: .90 - (y - 1.44) * .10
s = Perfil(C, (3, 8), XG, XG2, [(-1.75, .49, .42)], .50, 30, tela_de(C, .50, 30, 1, extra=18), .025,
           [-2.4, -2.1, -1.75, -1.4, -1.1], [.9, 1.2, 1.44, 1.8])
P = s.P
P.det(s.L([(-2.05, 2.20), (-.70, 2.20), (-.70, 1.48), (-2.05, 1.48)]), PRETO)
P.janela(s.L([(-1.92, 1.52), (-1.58, 2.08), (-.90, 2.10), (-.90, 1.52)]))
P.risco(*s.L([(-.86, 2.15), (-.86, .70)]), .5); P.risco(*s.L([(-1.98, 1.44), (-1.98, .70)]), .5)
P.det(s.L([(-1.15, 1.40), (-1.00, 1.40), (-1.00, 1.36), (-1.15, 1.36)]), CROMO)
P.det(s.L([(-2.8, .66), (-.7, .66), (-.7, .56), (-2.8, .56)]), PRETO)
P.det(s.L([(-2.8, 1.30), (-.7, 1.30), (-.7, 1.22), (-2.8, 1.22)]), (.93, .93, .90))
P.janela(s.T(4, .06, .94, 0, .80)); P.det(s.T(4, .0, .06, 0, .95), PRETO); P.det(s.T(4, .94, 1.0, 0, .95), PRETO)
P.janela(s.T(7, .12, .90, 0, .70)); P.det(s.T(7, .0, 1.0, .70, .95), PRETO)
P.det(s.T(0, .0, .20, 0, 1.0), PRETO)
P.det(s.T(0, .40, .85, 0, .42), (.06, .06, .065))
for k in range(3):
    P.det(s.T(0, .46 + k * .13, .52 + k * .13, 0, .40), (.40, .40, .42))
farol_redondo(s, 0, .62, .64, .11)
seta(s, 0, .36, .48, .72, .90)
y0 = sobra(s)
quadro(P, (4, y0, 44, y0 + 14), (.96, .80, .10), 'GÁS', VERMELHO, 11)
quadro(P, (50, y0, 130, y0 + 14), (.96, .80, .10), 'GÁS DA VILA', VERMELHO, 7)
# placa no teto, dos dois lados
for k in (1, -1):
    zc = -1.17
    q = [(k * .62, 2.32, zc - k * .004 * 0), (-k * .62, 2.32, zc), (-k * .62, 2.62, zc), (k * .62, 2.62, zc)]
    placa(s.m, P, [(x, y, zc - k * .025) for x, y, _ in q], (4, y0, 44, y0 + 14), (0, 0, -k))
s.m.caixa((1.30, .32, .02), (0, 2.47, -1.17), PRETO)
s.m.tubo((-.45, 2.25, -1.17), (-.45, 2.33, -1.17), .02, .02, PRETO, 4); s.m.tubo((.45, 2.25, -1.17), (.45, 2.33, -1.17), .02, .02, PRETO, 4)
# chassi, carroceria e para-lamas
MAD = (.34, .24, .15)
s.m.caixa((.18, .16, 3.6), (-.42, .70, .9), PRETO); s.m.caixa((.18, .16, 3.6), (.42, .70, .9), PRETO)
s.m.caixa((1.96, .10, 3.55), (0, 1.02, 1.0), MAD)
for l in (1, -1):
    placa(s.m, P, [(l * .985, 1.05, 2.76 if l > 0 else -.74), (l * .985, 1.05, -.74 if l > 0 else 2.76), (l * .985, 1.42, -.74 if l > 0 else 2.76), (l * .985, 1.42, 2.76 if l > 0 else -.74)], (50, y0, 130, y0 + 14), (l, 0, 0))
    s.m.caixa((.03, .40, 3.52), (l * .965, 1.24, 1.0), PRETO)
    for z in np.linspace(-.70, 2.72, 6):
        s.m.tubo((l * .95, 1.05, z), (l * .95, 1.95, z), .025, .025, (.16, .16, .17), 5, False)
    s.m.tubo((l * .95, 1.95, -.72), (l * .95, 1.95, 2.74), .025, .025, (.16, .16, .17), 5, False)
    s.m.caixa((.34, .06, .90), (l * .80, .98, 1.75), PRETO)          # para-lama de trás
    s.m.caixa((.34, .40, .04), (l * .80, .80, 2.18), PRETO)
s.m.caixa((1.96, .45, .04), (0, 1.27, 2.76), PRETO); s.m.caixa((1.96, .45, .04), (0, 1.27, -.74), PRETO)
s.m.tubo((-.95, 1.95, 2.74), (.95, 1.95, 2.74), .025, .025, (.16, .16, .17), 5, False)
s.m.caixa((1.90, .14, .12), (0, .62, 2.80), PRETO)
for l in (1, -1):
    luz_plana(s.m, l * .72, .63, 2.865, .20, .08, LANTERNA)
    luz_plana(s.m, l * .52, .63, 2.865, .12, .08, RE)
    s.m.caixa((.22, .10, .02), (l * .72, .63, 2.855), (.55, .04, .04))
    s.m.caixa((.14, .10, .02), (l * .52, .63, 2.855), (.75, .75, .73))
for i in range(4):
    for j in range(6):
        x, zz = -.66 + i * .44, -.42 + j * .52
        s.m.tubo((x, 1.07, zz), (x, 1.52, zz), .155, .155, (.27, .33, .40), 9)
        s.m.tubo((x, 1.52, zz), (x, 1.60, zz), .155, .06, (.27, .33, .40), 9)
        s.m.tubo((x, 1.60, zz), (x, 1.66, zz), .05, .05, (.55, .55, .50), 6)
s.m.caixa((2.00, .22, .16), (0, .64, -2.80), PRETO)
espelhos(s.m, .90, 1.78, -1.85, .12)
z = -1.35
interior(s.m, .86, .62, 1.42, z - .48, -.80, [z], (.40, 2.25 - 1.40))
fecha('gas', s.m, P, 1.75, .42, 'van', .26, [roda_x(XG, -1.75, .42, .26)] * 2, (.40, 2.25 - 1.40, z), .8, W=1.96)

# ---------------------------------------------------------------- motos: peças de tinta feitas de anéis
def m_anel(z, pts, v):
    return [np.array([x, y, z, (.5 + i) / len(pts) * .8 + .05, v]) for i, (x, y) in enumerate(pts)]

def m_loft(m, aneis, tampa=True):
    centro = np.mean([p[:3] for a in aneis for p in a], 0)
    for a, b in zip(aneis, aneis[1:]):
        for j in range(len(a)):
            k = (j + 1) % len(a)
            q = [a[j], a[k], b[k], b[j]]
            meio = np.mean([p[:3] for p in q], 0) - centro
            m.tinta.extend(conserta(t, meio * [1, 1, .15]) for t in leque(q))
    if tampa:
        for a, sn in ((aneis[0], -1), (aneis[-1], 1)):
            m.tinta.extend(conserta(t, np.array([0, 0, sn])) for t in leque(a))

def m_oval(z, w, y0, y1, v=.3, n=8):
    c, h = (y0 + y1) / 2, (y1 - y0) / 2
    return m_anel(z, [(math.cos(a) * w, c + math.sin(a) * h) for a in np.arange(n) * math.tau / n + math.pi / n], v)

def m_paralama(m, z0, yc, r, a0, a1, larg=.075, v=.3):
    an = [m_anel(0, [(-larg, 0), (-larg * .8, .015), (larg * .8, .015), (larg, 0), (larg * .73, -.01), (-larg * .73, -.01)], v) for _ in range(7)]
    for k, a in enumerate(np.linspace(a0, a1, 7)):
        for p in an[k]:
            q = r + p[1]
            p[1], p[2] = yc + math.sin(a) * q, z0 - math.cos(a) * q
    for a, b in zip(an, an[1:]):
        for j in range(6):
            m.tinta.extend(leque([a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j]]))

def m_farol(m, y, z, r):
    m.tubo((0, y, z + .12), (0, y, z), r * .8, r * 1.15, PRETO, 10)
    m.tubo((0, y, z), (0, y, z - .005), r, r, (.85, .86, .82), 10)
    m.luz += [((np.array([0, y, z - .012]), np.array([math.cos(a) * r, y + math.sin(a) * r, z - .012]), np.array([math.cos(a - .6283) * r, y + math.sin(a - .6283) * r, z - .012])), FAROL) for a in np.arange(10) * .6283]

# ---- Motoboy: a 125 de trabalho, com o baú de entrega
m, P = Malha(), Pintura(64, 64)
P.det(ret(0, 40, 64, 44), (.90, .90, .86))
m_loft(m, [m_oval(-.40, .07, .76, .86, .1), m_oval(-.32, .13, .72, .93), m_oval(-.14, .15, .70, .95, .42), m_oval(.04, .11, .71, .86), m_oval(.10, .06, .73, .80)])
m_loft(m, [m_oval(.06, .09, .62, .80, .2), m_oval(.40, .11, .66, .82, .42), m_oval(.78, .09, .70, .84, .42), m_oval(.98, .05, .76, .84, .2)])
m_paralama(m, -.68, .31, .355, .55, 2.3)
m_paralama(m, .68, .31, .36, .9, 2.0)
m_loft(m, [m_oval(-.62, .09, .88, 1.06, .1), m_oval(-.52, .12, .86, 1.10, .3), m_oval(-.40, .08, .88, 1.04, .3)])   # carenagem do farol
m_farol(m, .97, -.62, .085)
m.caixa((.24, .09, .66), (0, .86, .34), PRETO, .02)
m.caixa((.22, .24, .30), (0, .43, -.04), (.16, .16, .17)); m.caixa((.20, .22, .22), (0, .60, -.12), (.34, .34, .36), .25)
for k in range(4):
    m.caixa((.25, .015, .23), (0, .53 + k * .045, -.13), (.52, .52, .54), .25)
for l in (1, -1):
    m.tubo((l * .095, .31, -.68), (l * .095, 1.00, -.40), .024, .03, CROMO, 7)
    m.tubo((l * .07, .33, .68), (l * .09, .46, .10), .024, .03, CINZA, 6)
    m.tubo((l * .11, .36, .64), (l * .11, .76, .52), .03, .03, PRETO, 7)
    m.tubo((0, 1.03, -.38), (l * .24, 1.06, -.34), .018, .018, CROMO, 6); m.tubo((l * .24, 1.06, -.34), (l * .36, 1.06, -.28), .022, .022, PRETO, 6)
    m.tubo((l * .22, 1.06, -.36), (l * .28, 1.22, -.38), .008, .008, PRETO, 4); m.caixa((.11, .07, .02), (l * .29, 1.24, -.38), PRETO)
    m.caixa((.05, .05, .04), (l * .12, .95, -.56), (.9, .45, .08)); m.caixa((.05, .05, .04), (l * .12, .80, 1.0), (.9, .45, .08))
    m.tubo((l * .16, .86, .52), (l * .16, .86, 1.02), .014, .014, PRETO, 4)              # grade do bagageiro
m.tubo((.14, .34, -.16), (.15, .30, .30), .03, .03, CROMO, 7); m.tubo((.15, .30, .30), (.17, .40, .86), .04, .05, CROMO, 8)
m.caixa((.34, .02, .50), (0, .90, .78), PRETO)
BAU_COR = (.62, .05, .04)
m.caixa((.46, .42, .46), (0, 1.12, .78), BAU_COR)
m.caixa((.47, .03, .47), (0, 1.33, .78), (.92, .92, .88))
quadro(P, (2, 50, 62, 62), (.92, .92, .88), 'ENTREGA', BAU_COR, 7)
for l in (1, -1):
    placa(m, P, [(l * .232, .98, 1.0 if l > 0 else .56), (l * .232, .98, .56 if l > 0 else 1.0), (l * .232, 1.14, .56 if l > 0 else 1.0), (l * .232, 1.14, 1.0 if l > 0 else .56)], (2, 50, 62, 62), (l, 0, 0))
placa(m, P, [(-.22, .98, 1.012), (.22, .98, 1.012), (.22, 1.14, 1.012), (-.22, 1.14, 1.012)], (2, 50, 62, 62), (0, 0, 1))
m.caixa((.13, .07, .04), (0, .80, 1.0), (.55, .03, .03))
m.luz += [(t, LANTERNA) for t in leque([np.array([x, y, 1.024]) for x, y in ((-.06, .77), (.06, .77), (.06, .83), (-.06, .83))])]
fecha('motobau', m, P, .68, .31, 'moto', .13, [0, 0])

# ---- Cinquentinha: a scooter de rodinha pequena
m, P = Malha(), Pintura(64, 64)
P.det(ret(0, 30, 64, 33), (.92, .92, .88))
m_loft(m, [m_oval(-.68, .13, .70, 1.00, .1), m_oval(-.62, .19, .42, 1.00, .31), m_oval(-.52, .18, .34, .92, .31), m_oval(-.44, .12, .34, .80, .6)])     # escudo
m_loft(m, [m_oval(-.46, .16, .28, .40, .6, 4), m_oval(.05, .16, .28, .40, .6, 4)])       # assoalho
m_loft(m, [m_oval(.00, .12, .32, .66, .5), m_oval(.18, .19, .34, .80, .31), m_oval(.52, .20, .38, .82, .31), m_oval(.80, .14, .50, .80, .31), m_oval(.90, .07, .60, .76, .1)])
m_loft(m, [m_oval(-.70, .10, 1.02, 1.16, .1), m_oval(-.62, .14, 1.00, 1.18, .31), m_oval(-.50, .11, 1.02, 1.14, .31)])   # guidão coberto
m_farol(m, 1.09, -.72, .06)
m_paralama(m, -.62, .24, .27, .7, 2.3, .07)
m.caixa((.27, .09, .62), (0, .86, .44), PRETO, .03)
m.caixa((.30, .04, .10), (0, .86, .82), PRETO)
for l in (1, -1):
    m.tubo((l * .06, .24, -.62), (l * .06, .80, -.56), .022, .026, CROMO, 6)
    m.tubo((0, 1.10, -.58), (l * .30, 1.10, -.56), .02, .02, PRETO, 6)
    m.tubo((l * .14, 1.10, -.60), (l * .22, 1.27, -.62), .008, .008, PRETO, 4); m.caixa((.10, .06, .02), (l * .23, 1.29, -.62), PRETO)
    m.caixa((.05, .04, .04), (l * .16, 1.08, -.70), (.9, .45, .08)); m.caixa((.05, .04, .04), (l * .11, .70, .91), (.9, .45, .08))
m.caixa((.14, .16, .34), (.08, .30, .55), (.26, .26, .28))          # motor e braço da roda
m.tubo((-.10, .26, .42), (-.12, .32, .88), .035, .045, CROMO, 7)
m.caixa((.12, .06, .04), (0, .74, .915), (.55, .03, .03))
m.luz += [(t, LANTERNA) for t in leque([np.array([x, y, .94]) for x, y in ((-.05, .715), (.05, .715), (.05, .765), (-.05, .765))])]
fecha('scooter', m, P, .62, .24, 'moto', .11, [0, 0])

# ---------------------------------------------------------------- sedãzinho popular de três volumes: Rebaixado e Autoescola
def popular(nome, baixo_mais=0.0):
    b = baixo_mais
    C = [(-2.06, .36), (-2.09, .62), (-2.02, .75), (-1.20, .86), (-.52, 1.34), (-.32, 1.41), (.52, 1.41), (.80, 1.35), (1.32, .99), (1.98, .93), (2.07, .82), (2.06, .36)]
    C = [(z, y - b) for z, y in C]
    X = lambda z, y: .83 - .10 * max(0.0, (abs(z) - 1.70) / .39) ** 1.5 - .04 * max(0.0, (.50 - b - y) / .14)
    X2 = lambda z, y: .80 - (y + b - .88) * .24
    arco = .35 if not b else .325
    s = Perfil(C, (3, 8), X, X2, [(-1.25, arco, .30), (1.25, arco, .30)], .32 - b, 30, tela_de(C, .32 - b, 30, 2, extra=16), .03,
               [-1.85, -1.55, -1.25, -.95, -.5, 0, .5, .95, 1.25, 1.55, 1.85], [.5 - b, .62 - b, .86 - b, 1.1 - b], 2)
    P = s.P
    Y = lambda y: y - b
    for l in (1, -1):
        Lw = lambda q: s.L([(z, Y(y)) for z, y in q], l)
        P.det(Lw([(-1.20, .895), (1.30, .895), (1.30, 1.40), (-1.20, 1.40)]), PRETO)
        P.janela(Lw([(-1.02, .93), (-.52, 1.29), (-.06, 1.31), (-.06, .93)]))
        P.janela(Lw([(.02, .93), (.02, 1.31), (.70, 1.31), (1.10, .98), (1.10, .93)]))
        for z, y0 in ((-1.12, .45), (-.03, .40), (.90, .62)):
            P.risco(*Lw([(z, .89), (z, y0)]), .5)
        P.risco(*Lw([(-1.12, .45), (-.03, .40)]), .5); P.risco(*Lw([(-.03, .40), (.90, .40)]), .5)
        for z in (-.30, .72):
            P.det(Lw([(z, .83), (z + .13, .83), (z + .13, .80), (z, .80)]), CROMO)
        P.det(Lw([(-2.2, .40), (2.2, .40), (2.2, .32), (-2.2, .32)]), PRETO)
        P.det(Lw([(-1.55, .68), (-1.35, .68), (-1.35, .64), (-1.55, .64)]), (.90, .46, .06))
    P.janela(s.T(3, .05, .95, 0, .66)); P.det(s.T(3, .0, .05, 0, .8), PRETO); P.det(s.T(3, .95, 1.0, 0, .8), PRETO)
    P.janela(s.T(7, .07, .92, 0, .64)); P.det(s.T(7, .0, .07, 0, .8), PRETO); P.det(s.T(7, .92, 1.0, 0, .8), PRETO)
    P.det(s.T(1, .0, 1.0, 0, .42), (.06, .06, .065))
    for k in range(3):
        P.det(s.T(1, .15 + k * .28, .25 + k * .28, 0, .40), (.38, .38, .40))
    P.det(s.T(1, .35, .65, 0, .05), CROMO)
    farol_ret(s, 1, .12, .92, .46, .76, .02)
    seta(s, 1, .12, .92, .77, .82)
    P.det(s.T(0, .0, .45, 0, .9), PRETO)
    lanternas(s, 10, .04, .32, .48, .80, (.04, .32, .36, .47))
    P.det(s.T(10, .34, .55, 0, .22), (.78, .78, .72))
    P.det(s.T(10, .62, 1.0, 0, .9), PRETO)
    s.m.caixa((1.50, .17, .14), (0, Y(.46), -2.11), PRETO); s.m.caixa((1.50, .17, .14), (0, Y(.48), 2.11), PRETO)
    espelhos(s.m, .78, Y(1.00), -1.08, .08)
    z = -.18
    interior(s.m, .72, Y(.32), Y(.86), z - .60, 1.22, [z, z + .80], (.36, Y(1.41) - 1.40))
    return s, P, Y, z

# ---- Rebaixado: rodão, suspensão no chão, aerofólio e som no porta-malas
s, P, Y, z = popular('rebaixado', .055)
for l in (1, -1):
    Lw = lambda q: s.L([(zz, Y(y)) for zz, y in q], l)
    P.det(Lw([(-2.1, .78), (2.1, .84), (2.1, .82), (-2.1, .76)]), (.92, .50, .08))
    P.det(Lw([(-2.1, .73), (2.1, .79), (2.1, .785), (-2.1, .725)]), (.92, .92, .88))
s.m.caixa((1.40, .035, .26), (0, Y(1.03), 1.86), PRETO, -.10)
for l in (1, -1):
    s.m.caixa((.05, .09, .14), (l * .56, Y(.98), 1.86), PRETO)
    s.m.tubo((l * .30, Y(.42), 1.70), (l * .30, Y(.42), 2.24), .055, .06, CROMO, 9)
    s.m.tubo((l * .30, Y(.42), 2.24), (l * .30, Y(.42), 2.25), .04, .04, (.05, .05, .05), 9)
    s.m.tubo((l * .40, Y(.98), .98), (l * .40, Y(1.12), .90), .16, .11, (.06, .06, .07), 10)      # alto-falantes no vidro de trás
    s.m.tubo((l * .40, Y(1.12), .90), (l * .40, Y(1.125), .895), .07, .07, (.55, .55, .58), 10)
s.m.caixa((1.30, .10, .45), (0, Y(.93), 1.00), (.06, .06, .07))
disco_nome = 'esportivo'
fecha('rebaixado', s.m, P, 1.25, .30, disco_nome, .21, [.83 - .105 - .04] * 2, (.36, Y(1.41) - 1.40, z), .80)

# ---- Autoescola: o mesmo carrinho, de placa no teto
s, P, Y, z = popular('autoescola')
for l in (1, -1):
    Lw = lambda q: s.L([(zz, Y(y)) for zz, y in q], l)
    P.det(Lw([(-1.05, .74), (1.00, .74), (1.00, .58), (-1.05, .58)]), AZUL)
    q = Lw([(-.02, .66)])[0]
    P.letra('AUTOESCOLA', q[0], q[1], 3.6, (.95, .95, .92), 'espelho' if l > 0 else 0)
y0 = sobra(s)
quadro(P, (4, y0, 84, y0 + 14), (.96, .80, .10), 'AUTOESCOLA', AZUL, 7)
quadro(P, (90, y0, 118, y0 + 14), (.96, .80, .10), '', AZUL, 7)
s.m.caixa((.92, .20, .40), (0, 1.52, -.02), (.96, .82, .16))
for k in (1, -1):
    zc = -.02 - k * .205
    placa(s.m, P, [(k * .47, 1.42, zc), (-k * .47, 1.42, zc), (-k * .40, 1.62, zc), (k * .40, 1.62, zc)], (4, y0, 84, y0 + 14), (0, 0, -k))
    placa(s.m, P, [(k * .465, 1.42, -.2 * k), (k * .465, 1.42, .2 * k), (k * .465, 1.62, .2 * k), (k * .465, 1.62, -.2 * k)], (90, y0, 118, y0 + 14), (k, 0, 0))
for l in (1, -1):
    s.m.tubo((l * .30, 1.40, -.02), (l * .30, 1.43, -.02), .05, .05, PRETO, 6)
fecha('autoescola', s.m, P, 1.25, .30, 'hatch', .20, [.83 - .10 - .04] * 2, (.36, Y(1.41) - 1.40, z), .80)

# ---------------------------------------------------------------- Limusine: a barca preta comprida, de vidro escuro
C = [(-3.20, .36), (-3.23, .64), (-3.15, .78), (-2.22, .90), (-1.55, 1.38), (-1.35, 1.45), (1.72, 1.45), (2.02, 1.38), (2.52, 1.00), (3.12, .95), (3.22, .84), (3.21, .36)]
XM = lambda z, y: .94 - .10 * max(0.0, (abs(z) - 2.80) / .43) ** 1.5
XM2 = lambda z, y: .91 - (y - .92) * .24
s = Perfil(C, (3, 8), XM, XM2, [(-2.15, .39, .33), (2.15, .39, .33)], .33, 26, tela_de(C, .33, 26, 1, extra=4), .03,
           [-2.9, -2.5, -2.15, -1.8, -1.2, -.6, 0, .6, 1.2, 1.8, 2.15, 2.5, 2.9], [.5, .64, .9, 1.15])
P = s.P
P.det(s.L([(-2.22, .935), (2.55, .935), (2.55, 1.45), (-2.22, 1.45)]), PRETO)
for a, b in ((-2.02, -1.15), (-1.05, .05), (.15, 1.15), (1.25, 2.20)):
    q = [(a, .97), (b, .97), (b, 1.33), (a, 1.33)]
    if a < -2:
        q = [(a, .97), (-1.50, 1.33), (b, 1.33), (b, .97)]
    if b > 2:
        q = [(a, .97), (a, 1.33), (1.95, 1.33), (b, 1.02), (b, .97)]
    P.janela(s.L(q))
for z in (-2.12, -1.10, 1.20, 2.18):
    P.risco(*s.L([(z, .93), (z, .48)]), .5)
P.det(s.L([(-3.3, .92), (3.3, .92), (3.3, .90), (-3.3, .90)]), CROMO)
P.det(s.L([(-3.3, .54), (3.3, .54), (3.3, .51), (-3.3, .51)]), CROMO)
P.det(s.L([(-3.3, .41), (3.3, .41), (3.3, .33), (-3.3, .33)]), PRETO)
for z in (-1.75, -.50, .70, 1.85):
    P.det(s.L([(z, .86), (z + .13, .86), (z + .13, .83), (z, .83)]), CROMO)
P.janela(s.T(3, .05, .95, 0, .74)); P.det(s.T(3, .0, .05, 0, .9), PRETO); P.det(s.T(3, .95, 1.0, 0, .9), PRETO)
P.janela(s.T(7, .08, .92, 0, .70)); P.det(s.T(7, .0, .08, 0, .9), PRETO); P.det(s.T(7, .92, 1.0, 0, .9), PRETO)
P.det(s.T(1, .0, 1.0, 0, .46), CROMO)
for k in range(5):
    P.det(s.T(1, .10 + k * .17, .18 + k * .17, 0, .44), (.10, .10, .11))
farol_ret(s, 1, .12, .90, .50, .86, .02)
P.det(s.T(0, .0, .5, 0, 1.0), CROMO); P.det(s.T(0, .5, .6, 0, 1.0), PRETO)
lanternas(s, 10, .04, .34, .50, .88, (.04, .34, .40, .49))
P.det(s.T(10, .36, .56, 0, .25), (.78, .78, .72))
P.det(s.T(10, .60, 1.0, 0, 1.0), CROMO)
s.m.caixa((1.86, .16, .14), (0, .46, -3.24), CROMO); s.m.caixa((1.86, .16, .14), (0, .48, 3.25), CROMO)
s.m.tubo((0, 1.46, 2.0), (0, 1.60, 2.15), .008, .004, PRETO, 4)       # antena
espelhos(s.m, .86, 1.02, -2.08, .09)
z = -1.60
interior(s.m, .82, .36, .90, z - .62, 2.50, [z, z + 1.20, z + 2.40, z + 3.30], (.40, 1.45 - 1.40))
fecha('limusine', s.m, P, 2.15, .33, 'seda', .22, [roda_x(XM, 2.15, .33, .22)] * 2, (.40, 1.45 - 1.40, z), .95)

# ---------------------------------------------------------------- Cabine Dupla: picape de quatro portas com capota marítima
C = [(-2.58, .46), (-2.61, .88), (-2.52, 1.02), (-1.46, 1.13), (-.86, 1.72), (-.70, 1.80), (.62, 1.80), (.72, 1.72), (.78, 1.15), (.84, 1.09), (2.52, 1.09), (2.60, 1.00), (2.60, .46)]
XC = lambda z, y: .92 - .06 * max(0.0, (-z - 2.25) / .36) ** 1.5
XC2 = lambda z, y: .88 - (y - 1.13) * .14
s = Perfil(C, (3, 8), XC, XC2, [(-1.60, .47, .40), (1.60, .47, .40)], .44, 28, tela_de(C, .44, 28, 1, extra=4), .025,
           [-2.2, -1.9, -1.6, -1.3, -.8, -.2, .3, .8, 1.3, 1.6, 1.9, 2.3], [.7, .9, 1.13, 1.45])
P = s.P
P.det(s.L([(-1.46, 1.17), (.80, 1.17), (.80, 1.78), (-1.46, 1.78)]), PRETO)
P.janela(s.L([(-1.30, 1.21), (-.84, 1.68), (-.14, 1.70), (-.14, 1.21)]))
P.janela(s.L([(-.06, 1.21), (-.06, 1.70), (.58, 1.70), (.64, 1.21)]))
for z, y0 in ((-1.36, .70), (-.10, .62), (.70, .62)):
    P.risco(*s.L([(z, 1.15), (z, y0)]), .5)
P.risco(*s.L([(.86, 1.07), (.86, .62)]), .5)
for z in (-.42, .40):
    P.det(s.L([(z, 1.07), (z + .14, 1.07), (z + .14, 1.03), (z, 1.03)]), CROMO)
P.det(s.L([(-2.7, .58), (2.7, .58), (2.7, .46), (-2.7, .46)]), PRETO)
P.det(s.L([(-2.7, .80), (2.7, .80), (2.7, .76), (-2.7, .76)]), (.12, .12, .13))
P.janela(s.T(3, .05, .95, 0, .72)); P.det(s.T(3, .0, .05, 0, .9), PRETO); P.det(s.T(3, .95, 1.0, 0, .9), PRETO)
P.janela(s.T(7, .12, .88, 0, .66)); P.det(s.T(7, .0, .12, 0, .9), PRETO); P.det(s.T(7, .88, 1.0, 0, .9), PRETO)
P.det(s.T(8, .0, 1.0, 0, .9), PRETO)
P.det(s.T(9, .0, 1.0, 0, .84), (.05, .05, .055))                 # lona da capota
for k in range(6):
    P.det(s.T(9, .08 + k * .16, .095 + k * .16, 0, .84), (.10, .10, .11))
P.det(s.T(1, .0, 1.0, 0, .50), (.06, .06, .065))
for k in range(4):
    P.det(s.T(1, .12 + k * .2, .2 + k * .2, 0, .48), (.36, .36, .38))
farol_ret(s, 1, .10, .90, .52, .84, .02)
seta(s, 1, .10, .90, .85, .90)
P.det(s.T(0, .0, .45, 0, 1.0), PRETO)
lanternas(s, 11, .08, .45, .72, .90, (.45, .62, .72, .90))
P.det(s.T(11, .35, .55, 0, .26), (.78, .78, .72))
P.det(s.T(11, .82, 1.0, 0, 1.0), PRETO)
for z in (-1.60, 1.60):
    s.paralama(z, .47, .44, .53, .82, .96, .12, math.pi - .12, 1.0, True)
s.m.caixa((1.84, .20, .18), (0, .52, -2.64), PRETO); s.m.caixa((1.84, .18, .16), (0, .52, 2.66), PRETO)
for l in (1, -1):
    s.m.tubo((l * .78, 1.10, .92), (l * .78, 1.62, .92), .035, .035, PRETO, 7)           # santo antônio
    s.m.tubo((l * .78, 1.62, .92), (l * .78, 1.12, 1.42), .032, .032, PRETO, 7)
    s.m.caixa((.08, .06, 1.9), (l * .92, .50, 0), PRETO)                                 # estribo
s.m.tubo((-.78, 1.62, .92), (.78, 1.62, .92), .035, .035, PRETO, 7)
espelhos(s.m, .86, 1.38, -1.28, .12)
z = -.62
interior(s.m, .82, .56, 1.13, z - .60, .74, [z, z + .80], (.40, 1.80 - 1.40))
fecha('cabine', s.m, P, 1.60, .40, 'jipe', .26, [roda_x(XC, 1.6, .40, .26)] * 2, (.40, 1.80 - 1.40, z), .80, W=1.86)
