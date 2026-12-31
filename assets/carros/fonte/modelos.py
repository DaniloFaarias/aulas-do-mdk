# Cada veículo. As contas de textura do pacote estão em pontos de 128 x 128.

def senta(c, coluna, linha_cinto):
    """z de quem dirige e altura da cintura, lidos da textura do lado."""
    fz, fy = c.lateral()
    return float(np.polyval(fz, coluna)), float(np.polyval(fy, linha_cinto))

def do_pacote(nome, c, vid, lampadas, col_banco, cinto, w_dentro, fila, atras, roda_nome, teto, x_banco, painel=.62, nfilas=2, piso=None):
    vidros(c.P, vid)
    z, yc = senta(c, col_banco, cinto)
    corpo = max(pecas(c), key=len)
    y = teto - 1.40
    interior(c.m, w_dentro, piso or c.raio * .85, yc - .03, z - painel, z + atras, [z + fila * k for k in range(nfilas)], (x_banco, y))
    c.lampadas(lampadas)
    fecha(nome, c.m, c.P, c.eixo, c.raio, roda_nome, c.larg_roda, c.pista, (x_banco, y, z), fila, corpo)

def pecas(c):
    """Junta triângulos que se encostam: o maior grupo é a lataria, sem espelho nem para-choque."""
    ch = lambda p: tuple(np.round(p[:3], 3))
    pai = {}
    def raiz(k):
        pai.setdefault(k, k)
        while pai[k] != k:
            pai[k] = pai[pai[k]]
            k = pai[k]
        return k
    for t in c.m.tinta:
        for p in t[1:]:
            pai[raiz(ch(p))] = raiz(ch(t[0]))
    r = {}
    for t in c.m.tinta:
        r.setdefault(raiz(ch(t[0])), []).append(t)
    return list(r.values())

# ---- perua
c = DoPacote('Car 01', 'Car', 'car', ['car_blue', 'car_red'], (.72, .72, .72))
c.P.det(ret(38, 10, 43, 15), (.30, .30, .30))          # emblema da grade
for y in (10, 12, 14):
    c.P.det(ret(38, y, 43, y + 1), (.60, .60, .60))
c.cela_roda('perua', f'{PACOTE}/Car 01/car.png')
do_pacote('perua', c, [(67, 2, 85, 38), (88, 0, 106, 28), (34, 73, 116, 95)],
    [(bola(57.5, 13, 3.4), FAROL), (ret(110.5, 29.5, 114, 34), LANTERNA), (ret(107, 29.5, 110.4, 34), RE)], 62, 94, .74, .86, 1.72, 'perua', 1.57, .36)

# ---- sedã
c = DoPacote('Car 02', 'Car2', 'car2', ['car2_red', 'car2_black'], (.70, .70, .69))
for r in ((98, 32, 110, 36), (118, 32, 125, 35), (107, 48, 110, 55)):   # letreiro, emblema e luz no vidro
    c.P.limpa(ret(*r))
c.P.det(ret(107, 49, 109, 55), (.09, .12, .12))
c.P.det(ret(0, 114.5, 11.5, 121.5), (.05, .05, .055))      # grade lisa: a do pacote parece um letreiro
c.P.det(ret(12.5, 115, 27, 121), (.70, .72, .74)); c.P.det(ret(13, 115.5, 19.5, 120.5), (.88, .89, .88)); c.P.det(ret(20.5, 115.5, 26.5, 120.5), (.92, .93, .90))
for y in (115.5, 117.5, 119.5):
    c.P.det(ret(1, y, 11, y + 1), (.20, .20, .21))
c.P.base[49:55, 107:110] = .1
c.cela_roda('seda', f'{PACOTE}/Car 02/car2.png')
do_pacote('seda', c, [(33, 48, 55, 78), (96, 48, 110, 78), (40, 87, 105, 103)],
    [(ret(20.5, 115, 27, 121), FAROL), (ret(.5, 106, 6, 111), FAROL), (ret(94, 37, 107, 43), LANTERNA), (ret(123, 102, 127.5, 108), LANTERNA), (ret(94, 38.8, 103.5, 41.2), RE)],
    63, 102, .76, .84, 1.75, 'seda', 1.53, .37)

# ---- hatch
c = DoPacote('Car 03', 'Car3', 'car3', ['car3_red', 'car3_yellow'], (.74, .72, .705))
c.P.det(ret(24, 37.5, 30, 42), (.05, .05, .05))         # emblema da grade
for r in ((2, 31, 10, 33.5), (21, 31, 25, 33.5), (123.5, 56, 128, 59.5), (123.5, 71, 128, 79)):       # letreiro da tampa
    c.P.limpa(ret(*r))
c.cela_roda('hatch', f'{PACOTE}/Car 03/car3.png')
do_pacote('hatch', c, [(30, 57, 53, 83), (107, 56, 124, 78), (43, 86, 109, 104)],
    [(bola(45, 40, 3.2), FAROL), (ret(0, 38.4, 13.6, 41), LANTERNA), (ret(9.4, 36, 13.6, 38.4), LANTERNA), (ret(125, 110.5, 128, 114), LANTERNA), (ret(5.6, 35.8, 9.2, 38.3), RE)],
    66, 102, .72, .80, 1.35, 'hatch', 1.53, .35, .58)

# ---- van
def van(esc):
    c = DoPacote('Car 04', 'Car4', 'car4', ['car4_lightorange', 'car4_grey'], esc)
    c.P.det(ret(61, 31, 67, 35), (.05, .05, .05))       # emblema da grade
    c.P.limpa(ret(32, 113, 41, 116))                # letreiro da porta
    c.cela_roda('van', f'{PACOTE}/Car 04/car4.png')
    return c
LUZ_VAN = [(ret(79.5, 30.7, 86, 35.2), FAROL), (ret(92, 27, 96, 33.5), LANTERNA), (ret(124, 102, 128, 111), LANTERNA), (ret(92, 33.8, 96, 36.6), RE)]
VID_VAN = [(19, 48, 41, 79), (98, 4, 121, 24), (26, 78, 123, 98)]
c = van((.70, .70, .72))
do_pacote('van', c, VID_VAN, LUZ_VAN, 48, 97, .88, .88, 2.45, 'van', 1.78, .42, .60, 3, .42)

# ---- picape: a frente da van com caçamba no lugar do resto
c = van((.71, .69, .72))
vidros(c.P, VID_VAN)
fz, fy = c.lateral()
zc, yb = float(np.polyval(fz, 61.5)), float(np.polyval(fy, 100))
zf = max(p[2] for t in c.m.tinta for p in t)
frente = [q for t in c.m.tinta for q in leque(recorta(list(t), lambda p: zc - p[2]))]
tras = [q for t in c.m.tinta for q in leque(recorta(recorta(list(t), lambda p: p[2] - zc), lambda p: yb - p[1]))]
corte = sorted({(round(abs(p[0]), 3), round(p[1], 3)) for t in frente for p in t if abs(p[2] - zc) < 1e-4 and p[1] > yb - .02}, key=lambda q: q[1])
borda = {}
for x, y in corte:
    borda[y] = max(borda.get(y, 0), x)
borda = [(0 if y == max(borda) and x < .2 else x, y) for y, x in sorted(borda.items())]
topo = max(y for _, y in borda)
c.m.tinta = frente + tras
c.P.limpa(ret(0, 129, 128, 160))
c.P.janela(ret(6, 136, 58, 147))
c.P.det(ret(5, 135, 59, 136.2), PRETO); c.P.det(ret(5, 147, 59, 148.2), PRETO)
meia = max(x for x, _ in borda)
uvp = lambda x, y: np.array([x, y, zc, (32 + x / meia * 31) / 128, (130 + (topo - y) / (topo - .5) * 29) / 160])
contorno = [(x, y) for x, y in borda if x > .3] + [(-x, y) for x, y in reversed(borda) if x > .3]
contorno = [(meia * .97, .5)] + contorno + [(-meia * .97, .5)]
c.m.tinta += [conserta(tuple(uvp(*contorno[i]) for i in t), np.array([0, 0, 1])) for t in orelhas(contorno)]
liso = (118 / 128, 150 / 160)
def chapa(m, q, fora, uv=liso):
    m.tinta += [conserta(t, np.array(fora, float)) for t in leque([np.array([*p, *uv]) for p in q])]
xl, xe, piso, zr = meia - .13, meia - .02, .62, zf - .20
xr = max(abs(p[0]) for t in tras for p in t if p[2] > zf - .22 and p[1] > yb - .3) - .01
for l in (1, -1):
    chapa(c.m, [(l * xl, piso, zc), (l * xl, piso, zr), (l * xl, yb + .03, zr), (l * xl, yb + .03, zc)], (-l, 0, 0))
    chapa(c.m, [(l * xl, yb + .03, zc), (l * xl, yb + .03, zr), (l * xr, yb + .02, zr + .02), (l * (meia + .005), yb + .02, zc)], (0, 1, 0))
    chapa(c.m, [(l * (meia + .005), yb + .02, zc), (l * xr, yb + .02, zr + .02), (l * xr, yb - .05, zr + .02), (l * (meia + .005), yb - .05, zc)], (l, 0, 0))
chapa(c.m, [(-xl, piso, zr), (xl, piso, zr), (xl, yb + .03, zr), (-xl, yb + .03, zr)], (0, 0, -1))
chapa(c.m, [(-xl, yb + .03, zr), (xl, yb + .03, zr), (xr - .03, yb, zr + .14), (-xr + .03, yb, zr + .14)], (0, 1, 0))
for l in (1, -1):
    c.m.caixa((.24, piso + .25, .8), (l * (xl - .10), (piso + .25) / 2 + .12, c.eixo), (.10, .10, .10))
c.m.quad((-xl, piso, zc + .01), (xl, piso, zc + .01), (xl, piso, zr), (-xl, piso, zr), (.13, .13, .13))
for k in range(7):
    z = zc + .2 + k * .27
    c.m.quad((-xl, piso + .012, z), (xl, piso + .012, z), (xl, piso + .012, z + .1), (-xl, piso + .012, z + .1), (.07, .07, .07))
sa = zc + .16
for l in (1, -1):
    c.m.tubo((l * .74, yb, sa), (l * .66, topo + .02, sa), .035, .035, (.09, .09, .09), 6)
    c.m.tubo((l * .66, topo - .02, sa), (l * .70, yb + .05, sa + .55), .03, .03, (.09, .09, .09), 6)
c.m.tubo((-.68, topo + .02, sa), (.68, topo + .02, sa), .035, .035, (.09, .09, .09), 6)
z = float(np.polyval(fz, 48)); yc = float(np.polyval(fy, 97))
interior(c.m, .88, .42, yc - .03, z - .60, zc - .04, [z], (.42, 1.76 - 1.40))
c.lampadas(LUZ_VAN)
fecha('picape', c.m, c.P, c.eixo, c.raio, 'van', c.larg_roda, c.pista, (.42, 1.76 - 1.40, z), .8, [t for t in frente + tras if all(abs(p[0]) < meia + .03 for p in t)])

# ---- barca: táxi, viatura e o Trovão saem do mesmo sedã comprido
LUZ_BARCA = [(ret(81.5, 4.6, 89.5, 8.6), FAROL), (ret(105.5, 6.8, 116, 10.2), LANTERNA), (ret(122.5, 113, 124, 117), LANTERNA), (ret(116.4, 6.8, 120.6, 10.2), RE)]
VID_BARCA = [(40, 76, 56, 99), (89, 76, 102, 99), (44, 97, 89, 109)]
def barca(obj, tex, var, esc, tom=None, deforma=None):
    c = DoPacote('Car 05', obj, tex, var, esc, tom, deforma)
    c.P.det(ret(54, 8, 64, 12.5), (.70, .70, .71))      # emblema do para-choque
    c.P.limpa(ret(0, 78, 4, 81)); c.P.limpa(ret(123.5, 2.5, 127, 5.5))
    return c
Z = 'Car 05/'
def traseira_det(P):        # luz de ré, que a textura não tem
    P.det(ret(116.4, 6.8, 120.6, 10.2), (.80, .80, .78))

c = barca('Car5_Taxi', 'car5_taxi', [], (.75, .765, .665), (.80, .72, .10))
c.cela_roda('barca', f'{PACOTE}/{Z}car5.png')
P = c.P
for r in ((46, 111.5, 60, 122), (68, 109, 82, 119), (45, 56.5, 58, 67), (67, 59, 81, 70)):   # adesivos do pacote
    P.limpa(ret(*r))
traseira_det(P)
for u in range(7, 119, 2):
    for j in range(2):
        cor = (.06, .06, .06) if (u // 2 + j) % 2 else (.92, .92, .88)
        if 41 < u < 86:
            P.det(ret(u, 114 + j * 1.5, u + 2, 115.5 + j * 1.5), cor)
            P.det(ret(127 - u - 2, 61 + j * 1.5, 127 - u, 62.5 + j * 1.5), cor)
P.letra('TÁXI', 53, 119.2, 4.2, (.06, .06, .06)); P.letra('TÁXI', 74, 66.2, 4.2, (.06, .06, .06))
P.det(ret(56, 19.5, 83, 30), (.93, .90, .80)); P.det(ret(56, 28.6, 83, 30), (.1, .1, .1))
P.letra('TÁXI', 69.5, 24.3, 6.0, (.75, .10, .05), larg=20)
do_pacote('taxi', c, VID_BARCA + [(37, 51, 81, 55)], LUZ_BARCA, 59, 108, .78, .82, 1.75, 'barca', 1.52, .38)

c = barca('Car5_Police', 'car5_police', [], (.75, .765, .665), (.18, .34, .56))
c.cela_roda('viatura', f'{PACOTE}/{Z}car5_police.png')
P = c.P
for y0, y1 in ((108.6, 125.5), (55.4, 72)):         # sai o desenho da polícia do pacote inteiro
    P.limpa(ret(4, y0, 121, y1) if y0 > 100 else ret(5, y0, 122, y1))
for vira, y in ((False, 0), (True, -53)):
    X = (lambda u: 127 - u) if vira else (lambda u: u)
    P.det([(X(41), 109 + y), (X(86.5), 109 + y), (X(82), 124 + y), (X(41), 124 + y)], (.76, .76, .74))
    for u in (41, 65, 86):
        P.det(ret(min(X(u), X(u + 1)), 109 + y, max(X(u), X(u + 1)), 124 + y), (.45, .45, .45))
    for u in (59, 82):
        P.det(ret(min(X(u), X(u + 4)), 110 + y, max(X(u), X(u + 4)), 111.4 + y), (.2, .2, .2))
    P.risco((X(4), 112 + y), (X(40), 112 + y), .5); P.risco((X(88), 112 + y), (X(120), 112 + y), .5)
    P.letra('INSPETORIA', X(63.5), 115.6 + y, 4.6, (.05, .08, .18), larg=39)
P.det(ret(122.5, 113, 124, 117), (.7, .05, .05)); P.det(ret(0, 113, 4, 119), (.9, .45, .05))
P.det(ret(123, 60, 127, 66), (.9, .45, .05)); P.det(ret(2, 60, 3.5, 64), (.7, .05, .05))
traseira_det(P)
barra = [t for t in c.m.tinta if all(44 < p[3] * 128 < 96.5 and 19 < p[4] * 160 < 31.5 for p in t)]
c.m.tinta = [t for t in c.m.tinta if not any(t is b for b in barra)]
b0, b1 = np.min([p[:3] for t in barra for p in t], 0), np.max([p[:3] for t in barra for p in t], 0)
meioz, base = (b0[2] + b1[2]) / 2, b0[1] + .02
c.m.caixa((b1[0] * 2 * .96, .05, .22), (0, base + .025, meioz), PRETO)
c.m.caixa((.20, .10, .20), (0, base + .09, meioz), (.75, .75, .75))
def lanterna_teto(x0, x1):
    q = Malha(); q.caixa((abs(x1 - x0), .11, .20), ((x0 + x1) / 2, base + .10, meioz), (0, 0, 0))
    return [tuple(np.array([*p, 0, 0]) for p in t) for t, _ in q.cor]
c.m.giro_v, c.m.giro_a = lanterna_teto(-b1[0] * .95, -.11), lanterna_teto(.11, b1[0] * .95)
do_pacote('viatura', c, VID_BARCA + [(37, 51, 86, 55)], LUZ_BARCA, 59, 108, .78, .82, 1.75, 'viatura', 1.52, .38)
# a vareta do giroflex não conta como teto
medidas['viatura']['teto'] = medidas['taxi']['teto']

def baixa(q):                # Trovão: teto mais baixo e caído para trás, traseira mais alta
    if q[1] > 1.37:
        q[1] = 1.37 + (q[1] - 1.37) * .93
        if q[2] < -.5:
            q[2] -= .55
    return q
c = barca('Car5', 'car5', ['car5_green', 'car5_grey'], (.77, .74, .635), None, baixa)
P = c.P
P.limpa(ret(63.5, 109, 68, 124))                 # duas portas só
P.limpa(ret(81, 108.5, 88, 112))
P.limpa(ret(34, 119.5, 86, 127)); P.det(ret(34, 124, 86, 127), PRETO)
for x0, x1 in ((4, 40), (56, 90), (102, 124)):         # faixas do capô, do teto e da tampa
    P.det(ret(x0, 80.2, x1, 84.5), (.045, .045, .05))
P.risco((79, 109), (79, 123), .5)
traseira_det(P)
for l in (1, -1):
    c.m.tubo((l * .52, .27, 1.9), (l * .52, .25, 2.52), .045, .045, CROMO, 7)
c.m.caixa((.62, .09, .62), (0, 1.02, -1.35), PRETO, .06)   # tomada de ar
disco('esportivo', None, [(.70, (150, 152, 158)), (.62, (45, 45, 48)), ('raios', 5, .1, .64, 19, (185, 187, 192)), (.20, (120, 122, 126)), (.10, (50, 50, 52))])
do_pacote('trovao', c, VID_BARCA, LUZ_BARCA, 60, 108, .78, .80, 1.55, 'esportivo', 1.45, .38)

# ---- baú
c = DoPacote('Car 08', 'Car8', 'Car8', ['Car8_purple'], (.74, .74, .76))
c.P.limpa(ret(114, 111, 121, 115))
c.cela_roda('bau', f'{PACOTE}/Car 08/Car8.png')
P = c.P
P.limpa(ret(0, 129, 128, 160))
P.letra('FRETE', 32, 139, 11, (.10, .16, .34)); P.letra('vai com MDK', 32, 152, 5.5, (.10, .16, .34))
xb = max(p[0] for t in max(pecas(c), key=len) for p in t) + .006      # adesivo: o lado é espelhado na textura
for l in (1, -1):
    q = [(l * xb, .98, .95 + l * 1.0, 1, 159), (l * xb, .98, .95 - l * 1.0, 63, 159), (l * xb, 1.93, .95 - l * 1.0, 63, 130), (l * xb, 1.93, .95 + l * 1.0, 1, 130)]
    c.m.tinta += [conserta(t, np.array([l, 0, 0])) for t in leque([np.array([x, y, z, u / 128, v / 160]) for x, y, z, u, v in q])]
do_pacote('bau', c, [(74, 10, 98, 27), (78, 83, 97, 102), (98, 82, 109, 100), (102, 11, 113, 25)],
    [(bola(78.6, 40.8, 2.7), FAROL), (bola(122, 47, 2.1), LANTERNA), (bola(117.4, 47, 1.7), RE), (ret(11, 116, 15, 118), LANTERNA)],
    86, 100, .90, .8, .55, 'bau', 2.02, .44, .62, 1, .55)

# ---- Aura (esportivo) e Sucata: a mesma carroceria em cunha
def cunha(nome, inteiro):
    c = DoPacote('Car 06', 'Car6', 'car6', [], (.74, .76, .66), (1, 1, 1))
    c.raio, c.eixo, c.larg_roda, c.pista = .315, 1.89 * .66, .23 if inteiro else .19, [.765, .765]
    P, b = c.P, c.P.base
    lum = b @ [.3, .59, .11]
    if inteiro:
        P.tinta[:128] = .64
        P.mostra[:128] = 0
        for a, b in (((0, 81), (37, 85)), ((37, 77), (39, 95)), ((0, 94), (39, 95)), ((112, 76), (111, 95)), ((111, 95), (127, 94)),
                     ((41, 106), (41, 119)), ((41, 119), (43, 122)), ((67, 106), (67, 122)), ((5, 108), (41, 106)), ((41, 106), (127, 105))):
            P.risco(a, b, .45)
        P.det(ret(58, 107.5, 63, 109), PRETO)
        P.det(ret(42, 0, 128, 60), (.09, .09, .095))
        P.det(ret(48, 60, 82, 74), (.05, .05, .05))
        P.det(ret(28, 17, 48, 74), (.08, .08, .085))
        P.det([(12, 127), (17, 112), (20, 110), (28, 110), (32, 113), (37, 127)], (.04, .04, .045))
        P.det([(87, 127), (91, 113), (95, 110), (104, 110), (108, 113), (112, 127)], (.04, .04, .045))
        P.limpa(ret(0, 25, 28, 47)); P.limpa(ret(0, 53, 28, 72))
        P.det(ret(0, 62, 28, 65), PRETO)                       # para-choque preto
        P.det(ret(0, 54.5, 26, 60.5), (.06, .06, .065)); P.det(ret(17, 55.5, 24, 59.5), (.90, .90, .84)); P.det(ret(0, 57, 16, 58), (.25, .25, .26))
        P.det(ret(0, 28.5, 25, 35), (.10, .02, .02)); P.det(ret(13, 29, 24.5, 34.4), (.62, .04, .04)); P.det(ret(9, 29, 12.6, 34.4), (.80, .80, .78))
        P.det(ret(0, 38, 28, 41), PRETO)
        P.det(ret(41, 121.6, 88, 126), PRETO)
        P.det(ret(0, 109, 8, 113.6), PRETO); P.det(ret(121, 105, 128, 110), PRETO)
    else:
        P.mostra[:128] = 1
        P.cor[:128] = np.asarray(Image.fromarray((b * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7))) / 255.0 * [.74, .64, .58]
    # vidros que o casco abandonado não tem: para-brisa, traseiro e lados
    fx = lambda x, y, z, u, v: np.array([-x * .74, (y + .14) * .76, -(z - .105) * .66, u / 128, v / 160])
    if inteiro:
        P.janela(ret(2, 131, 62, 159))
        q = [[(-.74, 1.60, .28), (.74, 1.60, .28), (1.02, 1.16, 1.12), (-1.02, 1.16, 1.12)], [(-.72, 1.60, -1.22), (.72, 1.60, -1.22), (.96, 1.24, -2.12), (-.96, 1.24, -2.12)]]
        for l in (1, -1):
            q.append([(l * .765, 1.58, -1.12), (l * .765, 1.58, .22), (l * 1.09, 1.08, 1.0), (l * 1.09, 1.08, -1.75)])
        for k in q:
            t = [fx(*p, *uv) for p, uv in zip(k, ((6, 135), (58, 135), (58, 155), (6, 155)))]
            c.m.tinta += [conserta(x, np.array([-np.mean([p[0] for p in k]) * 2, .5, -np.mean([p[2] for p in k])])) for x in leque(t)]
    z = -.02
    if inteiro:
        interior(c.m, .72, .13, .86, z - .62, z + .55, [z], (.36, 1.30 - 1.40))
        c.lampadas([(ret(17, 55.5, 24, 59.5), FAROL), (ret(13, 29, 24.5, 34.4), LANTERNA), (ret(9, 29, 12.6, 34.4), RE)])
        c.m.caixa((1.5, .035, .22), (0, 1.10, 1.98), PRETO, -.08)      # aerofólio
        for l in (1, -1):
            c.m.caixa((.05, .14, .14), (l * .6, 1.03, 1.98), PRETO)
            c.m.caixa((.17, .10, .08), (l * .90, .96, -.55), PRETO)
    else:
        c.lampadas([(ret(17, 55.5, 24, 59.5), FAROL), (ret(13, 29, 24.5, 34.4), LANTERNA)])
        interior(c.m, .72, .13, .84, z - .62, z + .55, [z], (.36, 1.30 - 1.40))
        P.cor[128:] = (.3, .2, .13); P.mostra[128:] = 1
    fecha(nome, c.m, c.P, c.eixo, c.raio, 'jipe' if inteiro else 'ferrugem', c.larg_roda, c.pista, (.36, 1.30 - 1.40, z), .72, [t for t in c.m.tinta])
disco('jipe', None, [(.72, (170, 172, 176)), (.64, (120, 122, 128)), ('raios', 8, .2, .60, 9, (40, 40, 44)), (.24, (175, 177, 180)), (.10, (60, 60, 64))])
disco('ferrugem', None, [(.70, (92, 58, 38)), (.60, (70, 42, 28)), ('raios', 6, .25, .5, 12, (35, 24, 20)), (.22, (105, 68, 44)), (.10, (40, 26, 20))], (34, 32, 31))
cunha('esportivo', True)
cunha('sucata', False)

# ---- jipe
C = [(-1.98, .42), (-1.98, .98), (-1.90, 1.09), (-.70, 1.17), (-.52, 1.80), (-.42, 1.87), (1.60, 1.86), (1.70, 1.80), (1.80, 1.15), (1.82, .42)]
s = Perfil(C, (3, 8), lambda z, y: .80 - max(0, y - 1.0) * .12, lambda z, y: .765 - (y - 1.15) * .11, [(-1.24, .45, .40), (1.18, .45, .40)], .42, 30, (192, 128), .02, [-1.5, -.9, 0, .9, 1.5], [.7, 1.0, 1.5])
P = s.P
for a, b in ((-.52, .28), (.36, 1.02), (1.10, 1.66)):
    f = lambda z, y: (z + (0 if z > -.4 else (1.74 - y) * -.26), y)
    P.janela(s.L([f(a, 1.74), (b, 1.74), (b, 1.22), f(a, 1.22)]))
for z in (-.66, .32, 1.06):
    P.risco(*s.L([(z, 1.15), (z, .50)]), .5)
P.risco(*s.L([(-1.95, .86), (1.8, .86)]), .72); P.risco(*s.L([(-1.95, 1.05), (1.8, 1.12)]), .62)
P.det(s.L([(.12, 1.06), (.28, 1.06), (.28, 1.01), (.12, 1.01)]), PRETO); P.det(s.L([(-1.95, .54), (1.82, .54), (1.82, .42), (-1.95, .42)]), PRETO)
P.janela(s.T(3, .08, .94, 0, .70)); P.janela(s.T(7, .10, .80, 0, .62))
P.det(s.T(3, .0, .08, 0, .80), PRETO)
P.det(s.T(0, .38, .95, 0, .42), (.06, .06, .065))
for k in range(4):
    P.det(s.T(0, .44 + k * .13, .49 + k * .13, 0, .42), (.42, .43, .44))
P.det(bola(s.acum[0] + (s.acum[1] - s.acum[0]) * .66, s.vt + .60 * 30, 4.0), (.40, .40, .42))
FJ = bola(s.acum[0] + (s.acum[1] - s.acum[0]) * .66, s.vt + .60 * 30, 3.1); P.det(FJ, (.92, .93, .88))
P.det(s.T(0, .0, .22, 0, .85), PRETO)
P.risco((s.acum[2] + 2, s.vt + .55 * 30), (s.acum[3] - 2, s.vt + .62 * 30), .6)
LJ, RJ = s.T(8, .18, .42, .62, .76), s.T(8, .44, .54, .62, .76); P.det(LJ, (.65, .05, .05)); P.det(RJ, (.8, .8, .78)); P.det(s.T(8, .55, .62, .62, .76), (.9, .45, .08))
P.det(s.T(8, .82, 1, 0, .85), PRETO)
s.lampada(FJ, FAROL); s.lampada(LJ, LANTERNA); s.lampada(RJ, RE)
for z in (-1.24, 1.18):
    s.paralama(z, .40, .43, .52, .74, .90, .10, math.pi - .10, 1.0, True)
s.m.caixa((1.72, .16, .16), (0, .50, -2.03), PRETO); s.m.caixa((1.72, .14, .14), (0, .50, 1.87), PRETO)
for l in (1, -1):
    s.m.caixa((.06, .05, 1.35), (l * .84, .44, -.03), PRETO); s.m.caixa((.17, .20, .08), (l * .92, 1.28, -.62), PRETO)
    s.m.tubo((l * .60, 1.90, -.3), (l * .60, 1.90, 1.5), .02, .02, PRETO, 5)
    s.m.tubo((l * .25, 1.915, -.40), (l * .25, 1.915, -.33), .085, .085, (.75, .75, .70), 9)
s.m.tubo((-.60, 1.90, .2), (.60, 1.90, .2), .02, .02, PRETO, 5); s.m.tubo((-.60, 1.90, 1.1), (.60, 1.90, 1.1), .02, .02, PRETO, 5)
s.m.tubo((0, 1.02, 1.80), (0, 1.02, 1.98), .37, .37, (.045, .045, .05), 14); s.m.tubo((0, 1.02, 1.98), (0, 1.02, 2.0), .22, .20, (.50, .50, .50), 12)
z = .02
interior(s.m, .74, .50, 1.13, z - .62, 1.72, [z, z + .84], (.36, 1.84 - 1.40))
fecha('jipe', s.m, P, 1.21, .40, 'van', .26, [.77, .77], (.36, 1.84 - 1.40, z), .84, W=1.80)
# os eixos ficam a 1,21 do meio: a lataria foi desenhada com o meio 3 cm à frente

# ---- besouro
C = [(-1.62, .40), (-1.70, .56), (-1.62, .76), (-1.38, .92), (-1.05, 1.02), (-.70, 1.07), (-.46, 1.42), (-.22, 1.53), (.15, 1.565), (.55, 1.51), (.90, 1.36), (1.20, 1.10), (1.48, .88), (1.68, .64), (1.70, .46), (1.62, .38)]
def xb(z, y):
    k = max(0.0, (abs(z) - .55) / 1.2)
    return (.70 - .30 * k ** 1.7) * (1 - .10 * abs((y - .70) / .4) ** 2)
s = Perfil(C, (5, 11), xb, lambda z, y: xb(z, 1.08) * .985 - (y - 1.07) * .22, [(-1.20, .40, .33), (1.20, .40, .33)], .34, 32, (192, 128), .085, [-1.5, -1.3, -1.0, -.7, -.3, .1, .5, .9, 1.2, 1.45], [.5, .7, .9])
P = s.P
P.janela(s.L([(-.50, 1.13), (-.33, 1.43), (.34, 1.47), (.34, 1.13)])); P.janela(s.L([(.42, 1.13), (.42, 1.47), (.66, 1.42), (.98, 1.16), (.94, 1.13)]))
for z in (-.62, .38):
    P.risco(*s.L([(z, 1.08), (z, .42)]), .5)
P.risco(*s.L([(-1.5, .90), (1.4, .90)]), .6)
P.det(s.L([(.16, .99), (.30, .99), (.30, .95), (.16, .95)]), CROMO)
P.janela(s.T(5, .10, .90, 0, .52)); P.janela(s.T(9, .55, 1, 0, .42)); P.janela(s.T(10, 0, .45, 0, .42))
for i in (2, 3, 4):
    P.risco((s.acum[i], s.vt + (.40 + (i - 2) * .05) * 32), (s.acum[i + 1], s.vt + (.45 + (i - 2) * .05) * 32), .55)
for k in range(5):
    P.det(s.T(11, .30 + k * .12, .35 + k * .12, 0, .28), (.05, .05, .05))
P.risco((s.acum[12], s.vt + .42 * 32), (s.acum[13], s.vt + .36 * 32), .55)
for z in (-1.20, 1.20):
    s.paralama(z, .33, .36, .50, .42, .80, -.12 if z < 0 else .06, math.pi - .06 if z < 0 else math.pi + .12, 1.06)
for l in (1, -1):
    s.m.caixa((.17, .05, 1.5), (l * .72, .34, 0), PRETO)
    s.m.tubo((l * .60, .66, -1.70), (l * .60, .66, -1.50), .125, .135, CROMO, 12)
    s.m.tubo((l * .60, .66, -1.715), (l * .60, .66, -1.70), .105, .105, (.80, .81, .76), 12)
    s.m.luz += [((np.array([l * .60, .66, -1.722]), np.array([l * .60 + math.cos(a0) * .10, .66 + math.sin(a0) * .10, -1.722]), np.array([l * .60 + math.cos(a0 - math.tau / 10) * .10, .66 + math.sin(a0 - math.tau / 10) * .10, -1.722])), FAROL) for a0 in [k * math.tau / 10 for k in range(10)]]
    s.m.caixa((.12, .17, .10), (l * .62, .70, 1.68), (.70, .05, .04))
    for y, h, q in ((.735, .08, LANTERNA), (.655, .05, RE)):
        a = [np.array([l * .62 + dx * .05, y + dy * h / 2, 1.735]) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        s.m.luz += [(t, q) for t in leque(a)]
    s.m.tubo((l * .20, .30, 1.6), (l * .20, .30, 1.86), .03, .03, CROMO, 6)
    s.m.caixa((.05, .09, .12), (l * .76, 1.12, -.52), CROMO)
for z in (-1.83, 1.84):
    s.m.tubo((-.68, .46, z), (.68, .46, z), .045, .045, CROMO, 8)
    for l in (1, -1):
        s.m.tubo((l * .68, .46, z), (l * .78, .46, z * .93), .045, .035, CROMO, 8); s.m.tubo((l * .3, .46, z), (l * .3, .46, z * .9), .03, .03, CINZA, 6)
s.m.caixa((.40, .13, .02), (0, .55, 1.80), (.70, .70, .68)); s.m.caixa((.40, .13, .02), (0, .46, -1.885), (.70, .70, .68))
z = .02
interior(s.m, .56, .32, 1.05, z - .58, .92, [z, z + .72], (.31, 1.53 - 1.40))
disco('besouro', None, [(.66, (205, 200, 185)), (.50, (170, 60, 45)), (.40, (205, 206, 208)), (.24, (235, 236, 238)), (.12, (190, 190, 192))])
fecha('besouro', s.m, P, 1.20, .33, 'besouro', .17, [.68, .68], (.31, 1.53 - 1.40, z), .72)

# ---- ônibus
C = [(-4.66, .46), (-4.72, 1.20), (-4.58, 2.45), (-4.40, 2.80), (-4.10, 2.90), (4.35, 2.92), (4.62, 2.70), (4.70, 1.2), (4.66, .46)]
s = Perfil(C, None, lambda z, y: 1.17 - max(0, y - 2.2) * .16 - max(0, abs(z) - 4.2) * .16, None, [(-2.55, .58, .47), (2.55, .58, .47)], .46, 26, (256, 176), .03, [-4.2, -2, 0, 2, 4.2], [.8, 1.3, 2.2, 2.6], 2, {4: .55})
P = s.P
for l in (1, -1):
    B = lambda q: P.det(s.L(q, l), PRETO)
    faixa = (.78, .78, .74)
    P.det(s.L([(-4.75, 1.32), (4.75, 1.32), (4.75, 1.02), (-4.75, 1.02)], l), faixa)
    P.det(s.L([(-4.75, .98), (4.75, .98), (4.75, .92), (-4.75, .92)], l), faixa)
    portas = [(-3.98, -3.18), (.55, 1.45)] if l > 0 else []
    x = -4.30
    P.janela(s.L([(-4.50, 2.36), (-4.10, 2.42), (-4.10, 1.52), (-4.56, 1.52)], l))
    for a in np.arange(-4.0, 4.3, .92):
        b = a + .80
        if any(a < q1 + .05 and b > q0 - .05 for q0, q1 in portas):
            continue
        B([(a - .05, 2.45), (b + .05, 2.45), (b + .05, 1.45), (a - .05, 1.45)])
        P.janela(s.L([(a, 2.40), (b, 2.40), (b, 1.50), (a, 1.50)], l))
        P.det(s.L([(a, 2.13), (b, 2.13), (b, 2.08), (a, 2.08)], l), (.45, .46, .47))
    for a, b in portas:
        B([(a - .04, 2.46), (b + .04, 2.46), (b + .04, .50), (a - .04, .50)])
        for k in (0, 1):
            a0 = a + (b - a) * k / 2 + .03
            P.janela(s.L([(a0, 2.38), (a0 + .36, 2.38), (a0 + .36, .75), (a0, .75)], l))
    P.risco(*s.L([(-4.6, 2.62), (4.6, 2.62)], l), .6); P.risco(*s.L([(-4.6, .78), (4.6, .78)], l), .6)
    for z in (-1.2, .3, 3.6, 4.1):
        P.risco(*s.L([(z, .78), (z, .5)], l), .6)
    q = s.L([(0.0, 1.17)], l)[0]
    vira = 'espelho' if l > 0 else 0
    P.letra('VIAÇÃO MDK', q[0] - 24, q[1], 5.6, (.12, .18, .30), vira); P.letra('CIRCULAR', q[0] + 74, q[1], 5.6, (.12, .18, .30), vira)
P.janela(s.T(1, .16, .98, 0, 1.03)); P.det(s.T(1, .13, .16, 0, 1.1), PRETO); P.det(s.T(1, .16, .98, 0, .04), PRETO)
P.det(s.T(2, .10, .86, 0, .80), (.03, .03, .03))
P.det(s.T(0, .30, .55, .0, .55), (.07, .07, .07)); P.det(s.T(0, .0, .20, 0, 1.2), PRETO)
P.det(s.T(0, .86, 1.0, 0, 1.2), (.78, .78, .74))
FO, LO, RO = s.T(0, .30, .56, .66, 1.02), s.T(7, .30, .62, .80, 1.05), s.T(7, .64, .78, .80, 1.05)
P.det(s.T(0, .26, .60, .62, 1.06), (.3, .3, .3)); P.det(FO, (.92, .92, .88)); P.det(LO, (.65, .05, .05)); P.det(RO, (.8, .8, .78))
P.janela(s.T(6, .10, .72, 0, .92)); P.det(s.T(7, .20, .60, 0, .60), (.07, .07, .07)); P.det(s.T(7, .85, 1, 0, 1.2), PRETO)
for k in range(4):
    P.det(s.T(7, .24 + k * .09, .28 + k * .09, 0, .56), (.25, .25, .25))
s.lampada(FO, FAROL); s.lampada(LO, LANTERNA); s.lampada(RO, RE)
s.m.caixa((2.30, .20, .16), (0, .56, -4.74), PRETO); s.m.caixa((2.30, .20, .14), (0, .56, 4.74), PRETO)
for l in (1, -1):
    s.m.tubo((l * 1.10, 2.55, -4.55), (l * 1.28, 2.40, -4.80), .02, .02, PRETO, 5); s.m.caixa((.18, .34, .07), (l * 1.29, 2.18, -4.80), PRETO)
    s.m.tubo((l * .55, 2.45, -3.0), (l * .55, 2.45, 4.2), .018, .018, (.55, .50, .10), 5)
s.m.caixa((1.5, .16, 1.9), (0, 2.98, 1.2), (.62, .62, .60)); s.m.caixa((.7, .10, .9), (0, 2.95, -2.2), (.50, .50, .48))
piso = .86
z = -3.55
for x in (-1.10, 1.10):
    s.m.quad((x, .5, -4.55), (x, .5, 4.6), (x, 1.40, 4.6), (x, 1.40, -4.55), FORRO)
s.m.quad((-1.1, piso, -4.6), (1.1, piso, -4.6), (1.1, piso, 4.6), (-1.1, piso, 4.6), (.09, .09, .09))
s.m.caixa((2.1, .35, .30), (0, 1.32, -4.42), PAINEL); s.m.rosca((-.62, piso + .72, z - .40), .22, .02, PRETO, -.75)
for k in range(9):
    zz = z + k * .85
    for x in ((-.62, .62) if k else (-.62,)):
        s.m.caixa((.80 if k else .5, .10, .42), (x, piso + .16, zz), (.12, .20, .34)); s.m.caixa((.80 if k else .5, .55, .09), (x, piso + .48, zz + .26), (.10, .16, .28), .12)
fecha('onibus', s.m, P, 2.55, .47, 'bau', .30, [1.0, 1.0], (.62, piso - .06, z), .85)

# ---- moto: quadro, motor e banco em cor lisa; tanque, rabeta e para-lamas na tinta
m, P = Malha(), Pintura(64, 64)
P.det(ret(0, 40, 64, 47), (.90, .90, .86)); P.risco((0, 20), (63, 20), .6)
def anel(z, pts, v):
    return [np.array([x, y, z, (.5 + i) / 6, v]) for i, (x, y) in enumerate(pts)]
def loft(aneis, tampa=True):
    centro = np.mean([p[:3] for a in aneis for p in a], 0)
    for a, b in zip(aneis, aneis[1:]):
        for j in range(len(a)):
            k = (j + 1) % len(a)
            q = [a[j], a[k], b[k], b[j]]
            meio = np.mean([p[:3] for p in q], 0) - centro
            m.tinta.extend(conserta(t, meio * [1, 1, .15]) for t in leque(q))
    if tampa:
        for a, s in ((aneis[0], -1), (aneis[-1], 1)):
            m.tinta.extend(conserta(t, np.array([0, 0, s])) for t in leque(a))
def oval(z, w, y0, y1, v):
    c, h = (y0 + y1) / 2, (y1 - y0) / 2
    return anel(z, [(math.cos(a) * w, c + math.sin(a) * h) for a in np.arange(6) * math.tau / 6 + math.pi / 6], v)
loft([oval(-.40, .07, .74, .84, .1), oval(-.32, .14, .70, .93, .2), oval(-.12, .17, .68, .97, .68), oval(.08, .12, .69, .88, .85), oval(.16, .07, .71, .80, .95)])
loft([oval(.52, .10, .66, .78, .1), oval(.78, .11, .72, .86, .68), oval(1.0, .05, .80, .88, .9)])
for z0, r, a0, a1 in ((-.68, .355, .55, 2.3), (.68, .36, .75, 2.2)):
    an = [anel(0, [(-.075, 0), (-.06, .015), (.06, .015), (.075, 0), (.055, -.01), (-.055, -.01)], .3) for _ in range(7)]
    for k, a in enumerate(np.linspace(a0, a1, 7)):
        for p in an[k]:
            q = r + p[1]
            p[1], p[2] = .31 + math.sin(a) * q, z0 - math.cos(a) * q
    for a, b in zip(an, an[1:]):
        for j in range(6):
            q = [a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j]]
            m.tinta.extend(leque(q))
m.caixa((.25, .09, .62), (0, .81, .40), PRETO, .04); m.caixa((.22, .07, .30), (0, .87, .62), PRETO, .10)
m.caixa((.24, .26, .34), (0, .42, -.02), (.16, .16, .17)); m.caixa((.20, .22, .22), (0, .60, -.10), (.34, .34, .36), .25)
for k in range(4):
    m.caixa((.26, .015, .24), (0, .53 + k * .045, -.11), (.50, .50, .52), .25)
for l in (1, -1):
    m.tubo((l * .095, .31, -.68), (l * .095, .98, -.40), .025, .03, CROMO, 7)
    m.tubo((l * .07, .33, .68), (l * .09, .44, .10), .025, .03, CINZA, 6)
    m.tubo((l * .10, .36, .62), (l * .10, .72, .50), .03, .03, CROMO, 7)
    m.tubo((0, 1.00, -.38), (l * .24, 1.03, -.36), .018, .018, CROMO, 6); m.tubo((l * .24, 1.03, -.36), (l * .37, 1.03, -.28), .022, .022, PRETO, 6)
    m.tubo((l * .22, 1.03, -.37), (l * .30, 1.20, -.36), .008, .008, PRETO, 4); m.caixa((.12, .07, .02), (l * .31, 1.22, -.36), PRETO)
    m.caixa((.05, .05, .04), (l * .15, .84, -.52), (.9, .45, .08)); m.caixa((.05, .05, .04), (l * .13, .76, .96), (.9, .45, .08))
    m.tubo((l * .02, .66, -.35), (l * .06, .36, -.10), .02, .02, CINZA, 6)
m.tubo((.14, .34, -.16), (.15, .30, .30), .03, .03, CROMO, 7); m.tubo((.15, .30, .30), (.17, .36, .92), .045, .055, CROMO, 8)
m.tubo((0, .87, -.44), (0, .87, -.60), .07, .11, PRETO, 10); m.tubo((0, .87, -.60), (0, .87, -.605), .095, .095, (.85, .86, .82), 10)
m.luz += [((np.array([0, .87, -.612]), np.array([math.cos(a) * .09, .87 + math.sin(a) * .09, -.612]), np.array([math.cos(a - .6283) * .09, .87 + math.sin(a - .6283) * .09, -.612])), FAROL) for a in np.arange(10) * .6283]
m.caixa((.13, .07, .04), (0, .80, 1.0), (.55, .03, .03))
m.luz += [(t, LANTERNA) for t in leque([np.array([x, y, 1.024]) for x, y in ((-.06, .77), (.06, .77), (.06, .83), (-.06, .83))])]
m.caixa((.19, .13, .01), (0, .66, 1.0), (.72, .72, .70), .2)
disco('moto', None, [(.80, (150, 152, 156)), (.72, (22, 22, 24)), ('raios', 6, .1, .74, 14, (165, 167, 172)), (.24, (120, 122, 126)), (.10, (60, 60, 62))])
fecha('moto', m, P, .68, .31, 'moto', .13, [0, 0])
