#!/usr/bin/env python3
"""Faz os modelos, as texturas e os sons das armas. Só precisa rodar de novo para mudar algum deles.

Uso: python3 -I assets/armas/fazer_modelos.py PASTA_DOS_ARQUIVOS_BAIXADOS
Na pasta: guns/ (Ultimate Gun Pack), bat/ (Old Wooden Baseball Bat), box/ (Weapon Box Pack) e
ph/ (peças do Poly Haven em gltf 1k). Endereços e licenças em assets/CREDITOS.md.
Todo modelo de mão sai em metros, com o cano para +X, o alto para +Y e a mão na origem.
"""
import glob, json, math, os, struct, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
DE = sys.argv[1]
R = np.random.default_rng(67)


class Malha:
    def __init__(s):
        s.v, s.n, s.c, s.u = [], [], [], []

    def tri(s, p, n, c, u=None):
        """Lista de triângulos soltos: p e n com 3 pontos cada; c uma cor linear ou uma por ponto."""
        p = np.asarray(p, float).reshape(-1, 3)
        s.v.append(p)
        s.n.append(np.asarray(n, float).reshape(-1, 3))
        c = np.asarray(c, float)
        s.c.append(np.tile(c, (len(p), 1)) if c.ndim == 1 else c)
        s.u.append(np.zeros((len(p), 2)) if u is None else np.asarray(u, float).reshape(-1, 2))

    def grade(s, P, c, fecha_u=True):
        """Superfície suave a partir de uma grade de pontos [anel][volta]; c por anel ou uma só."""
        P = np.asarray(P, float)
        a, b = P.shape[:2]
        prox = np.roll(P, -1, 1) if fecha_u else P[:, np.minimum(np.arange(b) + 1, b - 1)]
        ant = np.roll(P, 1, 1) if fecha_u else P[:, np.maximum(np.arange(b) - 1, 0)]
        dv = P[np.minimum(np.arange(a) + 1, a - 1)] - P[np.maximum(np.arange(a) - 1, 0)]
        N = np.cross(prox - ant, dv)
        l = np.linalg.norm(N, axis=2, keepdims=True)
        meio = P.mean((0, 1))
        N = np.where(l > 1e-9, N / np.maximum(l, 1e-9), P - meio)
        C = np.asarray(c, float)
        for i in range(a - 1):
            ci, cj = (C, C) if C.ndim == 1 else (C[i], C[i + 1])
            for j in range(b if fecha_u else b - 1):
                k = (j + 1) % b
                q = [(i, j, ci), (i + 1, j, cj), (i + 1, k, cj), (i, j, ci), (i + 1, k, cj), (i, k, ci)]
                s.tri([P[x, y] for x, y, _ in q], [N[x, y] for x, y, _ in q], [z for _, _, z in q])

    def torno(s, perfil, cor, eixo=(0, 1, 0), em=(0, 0, 0), lados=20):
        """perfil: [raio, altura]; cor uma ou por ponto."""
        e = np.array(eixo, float); e /= np.linalg.norm(e)
        u = np.cross(e, [1, 0, 0] if abs(e[0]) < 0.8 else [0, 0, 1]); u /= np.linalg.norm(u)
        w = np.cross(e, u)
        a = np.arange(lados) * 2 * math.pi / lados
        s.grade([[np.array(em) + e * h + r * (u * math.cos(t) + w * math.sin(t)) for t in a] for r, h in perfil], cor)

    def tubo(s, cam, raio, cor, lados=12, pontas=True):
        cam = np.asarray(cam, float)
        raio = np.broadcast_to(np.asarray(raio, float), (len(cam),)).copy()
        aneis = []
        u = None
        for i, p in enumerate(cam):
            t = cam[min(i + 1, len(cam) - 1)] - cam[max(i - 1, 0)]; t /= np.linalg.norm(t)
            if u is None:
                u = np.cross(t, [0, 0, 1] if abs(t[2]) < 0.8 else [1, 0, 0])
            u = u - t * u.dot(t); u /= np.linalg.norm(u)
            w = np.cross(t, u)
            aneis.append((p, t, u.copy(), w, raio[i]))
        if pontas:  # ponta arredondada
            p, t, uu, w, r = aneis[0]
            aneis = [(p - t * r * math.sin(k), t, uu, w, r * math.cos(k) + 1e-5) for k in (1.57, 1.1, 0.55)] + aneis
            p, t, uu, w, r = aneis[-1]
            aneis += [(p + t * r * math.sin(k), t, uu, w, r * math.cos(k) + 1e-5) for k in (0.55, 1.1, 1.57)]
        a = np.arange(lados) * 2 * math.pi / lados
        s.grade([[p + r * (uu * math.cos(x) + w * math.sin(x)) for x in a] for p, t, uu, w, r in aneis], cor)

    def bola(s, p, r, cor, a=9, l=14, achata=(1, 1, 1)):
        P = [[np.array(p) + r * np.array(achata) * [math.sin(math.pi * i / a) * math.cos(2 * math.pi * j / l), math.cos(math.pi * i / a), math.sin(math.pi * i / a) * math.sin(2 * math.pi * j / l)] for j in range(l)] for i in range(a + 1)]
        s.grade(P, cor)

    def fora(s):
        v, n, c, u = (np.concatenate(x) for x in (s.v, s.n, s.c, s.u))
        # a face olha para onde a normal aponta
        t = v.reshape(-1, 3, 3)
        g = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        area = np.linalg.norm(g, axis=1) > 1e-12
        troca = (g * n.reshape(-1, 3, 3).mean(1)).sum(1) < 0
        idx = np.arange(len(v)).reshape(-1, 3)
        idx[troca] = idx[troca][:, [0, 2, 1]]
        idx = idx[area].reshape(-1)
        return v[idx], n[idx], c[idx], u[idx]

    def salvar(s, nome, uv=False):
        v, n, c, u = s.fora()
        junto = np.round(np.hstack([v, n, c, u]), 5)
        unico, idx = np.unique(junto, axis=0, return_inverse=True)
        idx = idx.reshape(-1)
        v, n, c, u = unico[:, :3], unico[:, 3:6], unico[:, 6:9], unico[:, 9:]
        n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        partes = [('POSITION', v.astype('f4'), 5126, 'VEC3'), ('NORMAL', n.astype('f4'), 5126, 'VEC3')]
        partes.append(('TEXCOORD_0', u.astype('f4'), 5126, 'VEC2') if uv else ('COLOR_0', np.hstack([c, np.ones((len(c), 1))]).astype('f4'), 5126, 'VEC4'))
        bruto, vistas, ac, at = b'', [], [], {}
        for k, a, tipo, forma in partes + [('i', idx.astype('u4'), 5125, 'SCALAR')]:
            vistas.append({'buffer': 0, 'byteOffset': len(bruto), 'byteLength': a.nbytes})
            x = {'bufferView': len(ac), 'componentType': tipo, 'count': len(a), 'type': forma}
            if k == 'POSITION':
                x['min'], x['max'] = a.min(0).tolist(), a.max(0).tolist()
            if k != 'i':
                at[k] = len(ac)
            ac.append(x)
            bruto += a.tobytes()
        j = json.dumps({'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0, 'name': nome}], 'meshes': [{'name': nome, 'primitives': [{'attributes': at, 'indices': len(ac) - 1}]}], 'accessors': ac, 'bufferViews': vistas, 'buffers': [{'byteLength': len(bruto)}]}).encode()
        j += b' ' * (-len(j) % 4)
        with open(os.path.join(AQUI, 'modelos', nome + '.glb'), 'wb') as f:
            f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(bruto)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(bruto), b'BIN\0') + bruto)
        print('%-22s %5d triângulos  %s a %s' % (nome, len(idx) // 3, v.min(0).round(2), v.max(0).round(2)))


# ---------- de fora ----------

def le_obj(arq):
    """[(pontos, normais, uv, material)] já em triângulos."""
    v, vn, vt, mat, r = [], [], [], '', []
    for l in open(arq):
        p = l.split()
        if not p:
            continue
        if p[0] == 'v':
            v.append([float(x) for x in p[1:4]])
        elif p[0] == 'vn':
            vn.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt':
            vt.append([float(x) for x in p[1:3]])
        elif p[0] == 'usemtl':
            mat = p[1]
        elif p[0] == 'f':
            q = [[int(y) - 1 if y else -1 for y in (x.split('/') + ['', ''])[:3]] for x in p[1:]]
            for k in range(1, len(q) - 1):
                t = (q[0], q[k], q[k + 1])
                r.append(([v[a[0]] for a in t], [vn[a[2]] for a in t], [vt[a[1]] if a[1] >= 0 else [0, 0] for a in t], mat))
    return r


CORES = {  # as do pacote são escuras demais para a nossa luz (cor linear)
    'Black': (.030, .031, .035), 'Black2': (.022, .023, .026), 'DarkMetal': (.060, .062, .066), 'Metal': (.115, .120, .125),
    'LightMetal': (.34, .35, .36), 'Grey': (.20, .20, .21), 'Wood': (.27, .115, .042), 'DarkWood': (.135, .058, .025),
    'Green': (.10, .15, .055), 'Glass': (.05, .16, .22), 'Main': (.055, .060, .065), 'MainDark': (.030, .032, .036), 'MainLight': (.11, .115, .12)}


def arma(de, para, k=.19, mao=(0.02, 0.10)):
    m = Malha()
    for p, n, _, mat in le_obj(glob.glob(DE + '/guns/*/OBJ/' + de + '.obj')[0]):
        m.tri((np.array(p) + [mao[0], mao[1], 0]) * k, n, CORES[mat])
    m.salvar(para)


def le_gltf(arq):
    if arq.endswith('.glb'):
        d = open(arq, 'rb').read()
        n = struct.unpack('<I', d[12:16])[0]
        j, b = json.loads(d[20:20 + n]), d[28 + n:]
    else:
        j = json.load(open(arq))
        b = open(os.path.join(os.path.dirname(arq), j['buffers'][0]['uri']), 'rb').read()

    def ac(i):
        a = j['accessors'][i]; w = j['bufferViews'][a['bufferView']]
        t = {5126: 'f4', 5125: 'u4', 5123: 'u2'}[a['componentType']]
        q = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        x = np.frombuffer(b, t, a['count'] * q, w.get('byteOffset', 0) + a.get('byteOffset', 0))
        return x.reshape(-1, q) if q > 1 else x
    r = []
    for m in j['meshes']:
        for p in m['primitives']:
            i = ac(p['indices'])
            r.append((ac(p['attributes']['POSITION'])[i], ac(p['attributes']['NORMAL'])[i], ac(p['attributes']['TEXCOORD_0'])[i]))
    return j, b, r


def taco():
    j, b, r = le_gltf(DE + '/bat/baseball_bat.glb')
    m = Malha()
    p, n, u = r[0]
    # em pé em +Y no original; aqui a ponta vai para +X e a mão fica no cabo
    g = np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]], float)
    m.tri((p @ g.T) * 1.12, n @ g.T, (1, 1, 1), u)
    m.salvar('taco', True)
    import io
    for k, im in enumerate(j['images']):
        w = j['bufferViews'][im['bufferView']]
        i = Image.open(io.BytesIO(b[w.get('byteOffset', 0):w.get('byteOffset', 0) + w['byteLength']])).convert('RGB')
        cor = j['textures'][j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
        if k == cor:
            i.resize((256, 1024), Image.LANCZOS).save(AQUI + '/modelos/taco.jpg', quality=88)


def extintor():
    _, _, r = le_gltf(DE + '/ph/korean_fire_extinguisher_01/korean_fire_extinguisher_01.gltf')
    m = Malha()
    p, n, u = r[0]
    k = .72
    # o suporte de chão é uma peça solta: junta os pontos iguais e tira o que não passa do pé
    _, pt = np.unique(np.round(p, 4), axis=0, return_inverse=True)
    pai = np.arange(pt.max() + 1)

    def raiz(x):
        while pai[x] != x:
            pai[x] = pai[pai[x]]; x = pai[x]
        return x
    for t in pt.reshape(-1, 3):
        a, b, c = map(raiz, t); pai[b] = pai[c] = a
    grupo = np.array([raiz(x) for x in pt])
    alto = {g: p[grupo == g][:, 1].max() for g in np.unique(grupo)}
    fica = np.repeat([alto[g] > .2 for g in grupo[::3]], 3)
    p, n, u = p[fica], n[fica], u[fica]
    m.tri((p - [0, .56, 0]) * k, n, (1, 1, 1), u)
    m.salvar('extintor', True)
    i = Image.open(DE + '/ph/korean_fire_extinguisher_01/textures/korean_fire_extinguisher_01_body_diff_1k.jpg').convert('RGB')
    i = i.resize((1024, 1024), Image.LANCZOS)
    # some com o rótulo, o nome e a letra do original e põe o nosso
    i.paste(i.crop((180, 440, 440, 540)), (190, 592))
    i.paste(i.crop((20, 172, 320, 180)).resize((332, 136)), (4, 4))
    i.paste((22, 22, 24), (944, 100, 990, 160))
    d = ImageDraw.Draw(i)
    f = ImageFont.truetype(AQUI + '/../fontes/Inter-Bold.ttf', 52)
    d.text((170, 72), 'EXTINTOR', font=f, fill=(238, 232, 220), anchor='mm')
    d.rectangle((14, 28, 326, 33), fill=(238, 232, 220)); d.rectangle((14, 112, 326, 117), fill=(238, 232, 220))
    d.rectangle((200, 600, 430, 684), fill=(238, 232, 220))
    d.text((315, 628), 'NEVASCA', font=ImageFont.truetype(AQUI + '/../fontes/Inter-Bold.ttf', 36), fill=(30, 70, 140), anchor='mm')
    d.text((315, 664), 'não é chantilly', font=ImageFont.truetype(AQUI + '/../fontes/Inter-Medium.ttf', 24), fill=(60, 60, 60), anchor='mm')
    i.resize((512, 512), Image.LANCZOS).save(AQUI + '/modelos/extintor.jpg', quality=90)


def maleta():
    m = Malha()
    for p, n, u, _ in le_obj(DE + '/box/weapon_box.obj'):
        m.tri((np.array(p) + [0, 1.9968, 0]) * .0058, n, (1, 1, 1), [[a, 1 - b] for a, b in u])
    m.salvar('maleta', True)
    a = np.asarray(Image.open(DE + '/box/diffus_white.tga').convert('RGB').resize((512, 512), Image.LANCZOS), float) / 255
    claro = np.clip((a.mean(2, keepdims=True) - .3) * 4, 0, 1)
    a = np.clip(a * (1 - claro) + a * np.array((.50, .56, .30)) * claro, 0, 1)
    Image.fromarray((a * 255).astype('u1')).save(AQUI + '/modelos/maleta.jpg', quality=88)
    Image.open(DE + '/box/normal.tga').convert('RGB').resize((512, 512), Image.LANCZOS).save(AQUI + '/modelos/maleta_n.jpg', quality=90)


def peca(n):
    """Peça do Poly Haven, como veio."""
    os.makedirs(AQUI + '/pecas/' + n + '/textures', exist_ok=True)
    for f in glob.glob(DE + '/ph/' + n + '/**/*.*', recursive=True):
        para = os.path.join(AQUI, 'pecas', n, os.path.relpath(f, DE + '/ph/' + n))
        if f.endswith('_diff_1k.jpg') and n == 'CashRegister_01' and 'glass' not in f:
            i = Image.open(f).convert('RGB')  # o nome pintado na lateral some
            i.paste((46, 46, 46), (390, 218, 400, 264))
            i.save(para, quality=88)
        else:
            open(para, 'wb').write(open(f, 'rb').read())


# ---------- feitos aqui ----------

def estilingue():
    m = Malha()
    mad, esc = (.33, .15, .055), (.20, .085, .032)
    y = lambda t: np.array([[0, -.13 + t * .20, 0]])
    cab = [[0, -.13, 0], [.004, -.05, 0], [0, .03, 0], [0, .07, 0]]
    m.tubo(cab, [.027, .023, .024, .028], mad, 14)
    for s in (-1, 1):
        m.tubo([[0, .062, 0], [.004, .095, s * .035], [.004, .135, s * .066], [0, .19, s * .075], [0, .225, s * .072]], [.026, .022, .019, .018, .019], mad, 14)
        m.torno([[.0195, 0], [.0225, .003], [.0225, .02], [.0195, .023]], (.55, .06, .04), em=(0, .192, s * .0745), lados=14)
        m.tubo([[0, .203, s * .074], [-.05, .185, s * .055], [-.115, .165, s * .022]], [.0065, .0055, .0065], (.55, .10, .05), 8)
    for k in range(6):  # cordão no cabo
        m.torno([[.024, 0], [.031, .005], [.024, .010]], esc, em=(.002, -.105 + k * .0105, 0), lados=14)
    m.grade([[[-.118 - .012 * math.cos(b), .165 + a * .02, .032 * math.sin(b)] for b in np.linspace(-1.5, 1.5, 9)] for a in (-1, -.3, .3, 1)], (.12, .06, .03), False)
    m.grade([[[-.121 - .012 * math.cos(b), .165 + a * .02, -.032 * math.sin(b)] for b in np.linspace(-1.5, 1.5, 9)] for a in (-1, -.3, .3, 1)], (.12, .06, .03), False)
    m.bola((-.112, .165, 0), .017, (.30, .30, .29), 7, 10, (1, .85, 1))
    m.salvar('estilingue')


def pavio(m, de, alto=.07):
    m.tubo([de, [de[0] + .006, de[1] + alto * .5, de[2]], [de[0] + .028, de[1] + alto, de[2] + .004]], .0045, (.42, .36, .22), 6)
    m.bola((de[0] + .030, de[1] + alto + .004, de[2] + .004), .009, (1, .45, .08), 6, 8)


def bombinha():
    m = Malha()
    ver, ama = (.60, .035, .025), (.85, .50, .06)
    for k in range(3):
        a = k * 2.094 + .5
        e = (.032 * math.cos(a), -.085, .032 * math.sin(a))
        perfil = [[0, 0], [.024, 0], [.029, .005], [.029, .045], [.0292, .0451], [.0292, .075], [.029, .0751], [.029, .145], [.024, .150], [0, .150]]
        cor = [(.5, .42, .3)] * 2 + [ver] * 2 + [ama] * 2 + [ver] * 2 + [(.5, .42, .3)] * 2
        m.torno(perfil, cor, em=e, lados=18)
        pavio(m, [e[0] * .7, .065, e[2] * .7], .05 + k * .012)
    m.torno([[.060, 0], [.0655, .004], [.0655, .016], [.060, .02]], (.05, .05, .055), em=(0, -.015, 0), lados=24)
    m.salvar('bombinha')


def fedor():
    m = Malha()
    vid, liq = (.16, .34, .14), (.20, .42, .03)
    perfil = [[0, -.12], [.055, -.12], [.066, -.112], [.068, -.09], [.068, .005], [.060, .035], [.036, .062], [.024, .078], [.0225, .115], [.028, .118], [.028, .130], [.022, .133]]
    m.torno(perfil, [liq] * 5 + [vid] * 7, lados=24)
    m.torno([[0, .125], [.021, .125], [.024, .150], [.022, .158], [0, .160]], (.42, .25, .12), lados=16)
    m.torno([[.0686, -.082], [.0700, -.080], [.0700, -.012], [.0686, -.010]], (.80, .74, .56), lados=24)
    for lado in (1, -1):  # carinha de quem não gostou, na frente e atrás
        def na(x, y, r=.0712):
            a = x / r
            return [r * math.cos(a) * lado, y, r * math.sin(a) * lado]
        preto = (.02, .02, .02)
        for s in (-1, 1):
            m.tubo([na(s * .024 - .008, -.022), na(s * .024 + .008, -.036)], .0026, preto, 6)
            m.tubo([na(s * .024 + .008, -.022), na(s * .024 - .008, -.036)], .0026, preto, 6)
        m.tubo([na(-.026, -.064), na(-.013, -.054), na(0, -.062), na(.013, -.054), na(.026, -.064)], .0026, (.10, .30, .02), 6)
    m.salvar('fedor')


BOLAS = [(.04, .22, .60), (.60, .05, .04), (.80, .45, .03), (.05, .42, .14), (.70, .70, .72), (.32, .06, .45)]


def gude():
    m = Malha()
    P = [(0, 0, 0), (.036, .004, .012), (-.012, .002, .036), (-.034, 0, -.010), (.012, .002, -.036), (.004, .034, .004)]
    for p, c in zip(P, BOLAS):
        m.bola(p, .021, c, 9, 14)
        m.tubo([np.array(p) + .0205 * np.array([math.cos(a) * .8, math.sin(a), math.cos(a) * .6]) for a in np.linspace(0, 2.6, 7)], .0024, (.85, .85, .82), 5)
    m.salvar('gude')
    b = Malha()
    b.bola((0, 0, 0), .05, (1, 1, 1), 7, 12)
    b.salvar('gude_chao')


def ovo():
    m = Malha()
    p = [[.058 * math.sin(t) * (1 - .16 * math.cos(t)), -.074 * math.cos(t) * (1 if math.cos(t) > 0 else 1.18)] for t in np.linspace(0, math.pi, 14)]
    m.torno(p, (.88, .80, .66), lados=20)
    for k in range(26):  # pintinhas
        t, a = R.uniform(.5, 2.6), R.uniform(0, 6.28)
        r = .058 * math.sin(t) * (1 - .16 * math.cos(t)); h = -.074 * math.cos(t) * (1 if math.cos(t) > 0 else 1.18)
        m.bola((r * math.cos(a), h, r * math.sin(a)), R.uniform(.0015, .0035), (.45, .24, .12), 4, 6)
    m.salvar('ovo')


# ---------- sons ----------

HZ = 44100


def som(nome, s, pico=.92):
    s = np.asarray(s, float)
    s = np.tanh(s / max(np.abs(s).max(), 1e-9) * 1.6)
    s = s / np.abs(s).max() * pico
    s[-400:] *= np.linspace(1, 0, 400)
    b = (s * 32000).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(HZ), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', AQUI + '/sons/' + nome + '.ogg'], input=b, check=True)


def ruido(d, lo, hi):
    """Ruído numa faixa, em Hz."""
    n = int(HZ * d)
    f = np.fft.rfft(R.standard_normal(n)); q = np.fft.rfftfreq(n, 1 / HZ)
    f *= 1 / (1 + (q / hi) ** 4) * (q / lo) ** 2 / (1 + (q / lo) ** 2)
    s = np.fft.irfft(f, n)
    return s / np.abs(s).max()


def env(d, ataque, cai):
    t = np.arange(int(HZ * d)) / HZ
    return np.minimum(1, t / ataque) * np.exp(-t * cai)


def grave(d, de, ate, cai):
    t = np.arange(int(HZ * d)) / HZ
    return np.sin(2 * np.pi * np.cumsum(ate + (de - ate) * np.exp(-t * 28)) / HZ) * np.exp(-t * cai)


def em(s, t, x):
    i = int(t * HZ); s[i:i + len(x)] += x[:max(0, len(s) - i)]


def tiro(d, estalo, corpo, cauda):
    s = ruido(d, 900, 9000) * env(d, .0005, 75) * estalo + ruido(d, 120, 2200) * env(d, .001, 20) * corpo + grave(d, 210, 48, 15) * corpo * 1.1 + ruido(d, 80, 700) * env(d, .01, 6.5) * cauda
    for k, t in enumerate((.09, .17, .27)):  # a rua devolve
        em(s, t, ruido(d, 150, 1400) * env(d, .004, 24) * cauda * .55 / (k + 1))
    return s


def clique(f, d=.05, q=90):
    t = np.arange(int(HZ * d)) / HZ
    return (np.sin(2 * np.pi * f * t) + .6 * np.sin(2 * np.pi * f * 2.76 * t) + .5 * ruido(d, 1500, 9000)) * np.exp(-t * q)


def sons():
    som('tiro', tiro(.75, 1.0, .9, .30))
    som('escopeta', tiro(1.05, .9, 1.4, .55))
    som('fuzil', tiro(.8, 1.3, 1.1, .35))
    som('matraca', tiro(.42, 1.1, .7, .16))
    s = np.zeros(int(HZ * .16)); em(s, 0, clique(2300)); em(s, .035, clique(1500) * .5); som('vazio', s, .6)
    s = np.zeros(int(HZ * .62)); em(s, 0, clique(900, .09, 45)); em(s, .06, ruido(.12, 700, 5000) * env(.12, .02, 25) * .5); em(s, .30, clique(700, .1, 40) * 1.2); em(s, .46, clique(1700, .06, 70)); som('recarrega', s, .8)
    s = np.zeros(int(HZ * .5)); em(s, 0, ruido(.10, 500, 4000) * env(.10, .03, 12)); em(s, .16, clique(620, .1, 40) * 1.3); em(s, .30, clique(780, .1, 40)); som('bomba_escopeta', s, .8)
    som('estouro', ruido(.7, 700, 8000) * env(.7, .0006, 40) * 1.2 + ruido(.7, 100, 1500) * env(.7, .002, 13) + grave(.7, 160, 42, 11))
    t = np.arange(int(HZ * 1.5)) / HZ
    som('pavio', ruido(1.5, 2500, 11000) * (.6 + .4 * np.sin(2 * np.pi * 23 * t)) * np.minimum(1, t * 8), .35)
    s = ruido(.4, 250, 2600) * env(.4, .002, 26) + np.sin(2 * np.pi * np.cumsum(520 * np.exp(-np.arange(int(HZ * .4)) / HZ * 14) + 110) / HZ) * env(.4, .003, 22) * .8
    som('ploft', s, .8)
    s = np.zeros(int(HZ * .7))
    for k in range(9):
        em(s, R.uniform(0, .12) if k else 0, clique(R.uniform(2200, 5200), .3, R.uniform(14, 30)) * R.uniform(.4, 1))
    som('vidro', s, .7)
    s = np.zeros(int(HZ * .8))
    for k in range(14):
        em(s, .8 * (1 - .82 ** k) * .95, clique(R.uniform(2600, 3800), .06, 95) * .86 ** k)
    som('gude', s, .7)
    som('elastico', np.sin(2 * np.pi * np.cumsum(240 + 380 * np.exp(-np.arange(int(HZ * .22)) / HZ * 30)) / HZ) * env(.22, .002, 20) + ruido(.22, 1200, 6000) * env(.22, .02, 24) * .5, .6)
    som('arremesso', ruido(.26, 500, 2400) * np.sin(np.linspace(0, np.pi, int(HZ * .26))) ** 2, .5)
    s = np.zeros(int(HZ * .32)); em(s, 0, clique(480, .3, 24) * 1.0); em(s, 0, grave(.3, 260, 90, 24)); som('tacada', s, .85)
    t = np.arange(int(HZ * 1.2)) / HZ
    som('jato', ruido(1.2, 900, 7000) * (1 + .15 * np.sin(2 * np.pi * 17 * t)), .5)
    s = np.zeros(int(HZ * .9)); em(s, 0, clique(400, .1, 40) * .7); em(s, .10, clique(2093, .7, 6)); em(s, .16, clique(2637, .7, 6)); som('compra', s, .6)
    som('ricochete', np.sin(2 * np.pi * np.cumsum(1500 + 2300 * np.exp(-np.arange(int(HZ * .34)) / HZ * 9)) / HZ) * env(.34, .001, 15) + ruido(.34, 1500, 9000) * env(.34, .0005, 60), .45)
    s = np.zeros(int(HZ * 1.0)); em(s, 0, clique(1568, .9, 5)); em(s, .16, clique(1244, .8, 5)); som('sininho', s, .4)


if __name__ == '__main__':
    os.makedirs(AQUI + '/modelos', exist_ok=True); os.makedirs(AQUI + '/sons', exist_ok=True)
    for de, para in {'Pistol_2': 'pistola', 'Shotgun_2': 'escopeta', 'SubmachineGun_1': 'submetralhadora', 'AssaultRifle_4': 'fuzil',
                     'Shotgun_1': 'parede_1', 'SniperRifle_1': 'parede_2', 'Shotgun_SawedOff': 'parede_3', 'Bullpup_1': 'parede_4', 'SniperRifle_6': 'parede_5', 'AssaultRifle2_1': 'parede_6',
                     'Revolver_1': 'balcao_1', 'Revolver_3': 'balcao_2', 'Pistol_1': 'balcao_3', 'Pistol_6': 'balcao_4'}.items():
        arma(de, para)
    taco(); extintor(); maleta()
    for n in ('CashRegister_01', 'wall_clock', 'dartboard', 'metal_stool_01'):
        peca(n)
    estilingue(); bombinha(); fedor(); gude(); ovo(); sons()
