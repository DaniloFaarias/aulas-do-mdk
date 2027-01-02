#!/usr/bin/env python3
"""Baixa do OpenGameArt as gravações livres dos sons do jogo e prepara os arquivos de assets/sons.

Uso: pip install numpy py7zr; python3 ferramentas/sons.py [pasta_de_baixados] [pasta_de_saida]
Precisa do ffmpeg. Autor e licença de cada página estão em FONTES e em assets/CREDITOS.md.

Cada som sai em mono, sem silêncio no começo e com a força do som feito por código que ele substitui
(FORCA), para os volumes do jogo continuarem valendo. Os laços são emendados no ponto em que o fim mais
se parece com o começo. Fundo (cidade, vento, mar) tem o volume alisado: subir e descer devagar soava
como onda do mar em todo lugar. Onda de verdade só em "ondas", que o jogo toca só na areia, perto da água.
"""
import os, subprocess, sys, urllib.request, zipfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
BAIXADOS = sys.argv[1] if len(sys.argv) > 1 else '/tmp/sons_baixados'
SAIDA = sys.argv[2] if len(sys.argv) > 2 else os.path.join(RAIZ, 'assets', 'sons')
SITE = 'https://opengameart.org/sites/default/files/'
HZ = 44100
FONTES = {  # apelido: (arquivo no site, página, autor, licença)
    'carro': ('car_sound_effects_pack.zip', 'car-sound-effects-pack-low-quality', 'GGBotNet', 'CC0'),
    'partida': ('engine_start_up_01.wav', 'car-engine-start-up-02', 'looneybits', 'CC0'),
    'porta_f': ('door_closing.wav', 'cardoorsfx', 'looneybits', 'CC0'),
    'porta_a': ('door_opening.wav', 'cardoorsfx', 'looneybits', 'CC0'),
    'pneu': ('tires_squal_loop.wav', 'car-tire-squeal-skid-loop', 'audible-edge (Tom Haigh) e qubodup', 'CC-BY 3.0'),
    'batida': ('qubodup-crash.ogg', 'crash-collision', 'qubodup', 'CC0'),
    'quebra': ('sfx_breaking_and_falling.zip', '75-cc0-breaking-falling-hit-sfx', 'rubberduck', 'CC0'),
    'variados': ('sfx_100_v2.zip', '100-cc0-sfx-2', 'rubberduck', 'CC0'),
    'agua': ('water-splash-slime-sfx.zip', '40-cc0-water-splash-slime-sfx', 'rubberduck', 'CC0'),
    'passos': ('Fantozzi-footsteps.7z', 'fantozzis-footsteps-grasssand-stone', 'Fantozzi', 'CC0'),
    'areia': ('sand_footsteps_0.mp3', 'water-splash-and-sand-footsteps', 'Peludo', 'CC0'),
    'socos': ('independent_nu_ljudbank-hits_and_punches.7z', '37-hitspunches', 'Independent.nu', 'CC0'),
    'zunidos': ('swoshes.7z', 'swish-bamboo-stick-weapon-swhoshes', 'qubodup', 'CC0'),
    'transito': ('gatve%20Varniu_2.ogg', 'high-traffic-road-sounds', 'IgnasD', 'CC0'),
    'grilos': ('crickets_1.mp3', 'crickets-ambient-noise-loopable', 'Wolfgang_', 'CC0'),
    'vento': ('wind1.wav', 'wind1', 'Luke.RUSTLTD', 'CC0'),
    'onda_1': ('wave_01_cc0-18363__jasinski__alkaibeach.flac', 'beach-ocean-waves', 'jasinski', 'CC0'),
    'onda_2': ('wave_02_cc0-18363__jasinski__alkaibeach.flac', 'beach-ocean-waves', 'jasinski', 'CC0'),
    'onda_3': ('wave_03_cc0-18363__jasinski__alkaibeach.flac', 'beach-ocean-waves', 'jasinski', 'CC0'),
    'onda_4': ('wave_04_cc0-18363__jasinski__alkaibeach.flac', 'beach-ocean-waves', 'jasinski', 'CC0'),
    'rio': ('VistulaShort_0.mp3', 'sea-and-river-wave-sounds', 'RandomMind', 'CC0'),
    'coracao': ('heartbeat.mp3_.flac', 'heartbeat-single-sound', 'Independent.nu', 'CC0'),
    'estatica': ('static1.wav', 'frequency-static-sound-effects', 'bretbernhoft', 'CC0'),
    'trovao': ('rain-thunder.ogg', 'rain-long-thunder', 'WuxiaScrub', 'CC0'),
    'rotor': ('helicopter_0.mp3', 'helicopter-sounds', 'aquinn', 'CC0'),
    'helice': ('airplane_prop.flac', 'airplane-prop-loop', 'jakobthiesen e AntumDeluge', 'CC-BY 3.0'),
}
# força (média dos 50 ms mais fortes) de cada som curto, a do som por código que ele substituiu
FORCA = {'passo': 0.153, 'passo_grama': 0.15, 'passo_areia': 0.17, 'soco': 0.221, 'soco_forte': 0.26, 'zunido': 0.16,
         'batida': 0.30, 'lataria': 0.24, 'porta_abre': 0.11, 'porta_fecha': 0.258, 'partida': 0.2, 'respingo': 0.34,
         'bracada': 0.12, 'bolhas': 0.11, 'gelo': 0.2, 'golpe': 0.39, 'trovao': 0.5, 'nitro': 0.28}


def baixar(apelido):
    arq = FONTES[apelido][0]
    pasta = os.path.join(BAIXADOS, apelido)
    alvo = os.path.join(pasta, arq.replace('%20', '_'))
    if not os.path.exists(alvo):
        os.makedirs(pasta, exist_ok=True)
        pedido = urllib.request.Request(SITE + arq, headers={'User-Agent': 'asset-fetch'})
        dados = urllib.request.urlopen(pedido, timeout=180).read()
        with open(alvo + '.tmp', 'wb') as f:
            f.write(dados)
        os.replace(alvo + '.tmp', alvo)
    if len(os.listdir(pasta)) == 1:
        if alvo.endswith('.zip'):
            zipfile.ZipFile(alvo).extractall(pasta)
        elif alvo.endswith('.7z'):
            import py7zr
            py7zr.SevenZipFile(alvo).extractall(pasta)


def ler(apelido, nome='', de=0.0, dura=0.0):
    """Uma gravação em mono, a HZ. nome: parte final do caminho, quando a fonte é um pacote."""
    achados = [os.path.join(p, f) for p, _, fs in os.walk(os.path.join(BAIXADOS, apelido)) for f in fs
               if os.path.join(p, f).endswith(nome or FONTES[apelido][0].replace('%20', '_')) and not f.startswith('._')]
    assert achados, (apelido, nome)
    pede = ['ffmpeg', '-v', 'error', '-ss', str(de)] + (['-t', str(dura)] if dura else [])
    pede += ['-i', achados[0], '-af', 'pan=mono|c0=c0', '-ar', str(HZ), '-f', 'f32le', '-']
    return np.frombuffer(subprocess.run(pede, capture_output=True, check=True).stdout, np.float32).astype(float)


# ---------- ajudas ----------

def n(seg):
    return int(seg * HZ)


def eq(x, *pontos):
    """Equalizador: pontos (Hz, dB), ligados em linha reta na escala das oitavas. Dá a volta no fim."""
    S = np.fft.rfft(x)
    f = np.log2(np.maximum(np.fft.rfftfreq(len(x), 1 / HZ), 1.0))
    return np.fft.irfft(S * 10 ** (np.interp(f, [np.log2(p[0]) for p in pontos], [p[1] for p in pontos]) / 20), len(x))


def eq_curto(x, *pontos):
    return eq(np.r_[x, np.zeros(n(0.2))], *pontos)[:len(x)]


def forca(x, janela=0.05):
    w = min(n(janela), len(x))
    c = np.cumsum(np.r_[0, x ** 2])
    return np.sqrt(((c[w:] - c[:-w]) / w).max())


def nivelar(x, janela):
    """Divide pela força de cada trecho: tira o sobe e desce devagar e deixa o resto."""
    w = n(janela)
    nucleo = np.hanning(w) / np.hanning(w).sum()
    y = np.r_[x[w - 1::-1], x, x[:-w - 1:-1]] ** 2
    m = len(y) + w
    e = np.fft.irfft(np.fft.rfft(y, m) * np.fft.rfft(nucleo, m), m)[w + w // 2:][:len(x)]
    return x / np.sqrt(np.maximum(e, e.max() * 1e-4))


def aparar(x, antes=0.003, limite=0.06, fim=None, cauda=0.03):
    """Começa no ataque e acaba onde o som some, com a ponta descendo até zero."""
    e = np.convolve(np.abs(x), np.ones(n(0.003)) / n(0.003), 'same')
    i = max(0, int(np.argmax(e > e.max() * limite * 2)) - n(antes))
    f = len(x) - int(np.argmax(e[::-1] > e.max() * limite * 0.25))
    x = x[i:min(f, i + n(fim)) if fim else f].copy()
    m = min(n(antes), len(x))
    x[:m] *= np.linspace(0, 1, m)
    m = min(n(cauda), len(x))
    x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return x


def somar(*partes):
    """Junta pedaços (som, ganho, atraso em segundos), cada um com a sua força igualada antes."""
    total = max(len(x) + n(t) for x, _, t in partes)
    s = np.zeros(total)
    for x, g, t in partes:
        s[n(t):n(t) + len(x)] += x / forca(x) * g
    return s


def laco(x, dura, junta=0.06, folga=0.4):
    """Fecha o laço: procura, perto de dura, o ponto em que o fim mais parece com o começo, e mistura."""
    m = n(junta)
    a = x[:m]
    melhor, onde = -9.0, n(dura)
    for i in range(n(dura - folga), min(n(dura), len(x) - m)):
        b = x[i:i + m]
        c = np.dot(a, b) / np.sqrt(np.dot(a, a) * np.dot(b, b) + 1e-12)
        if c > melhor:
            melhor, onde = c, i
    r = x[:onde].copy()
    k = np.linspace(0, 1, m)
    # sons que casam somam em linha reta; os que não casam (ruído), em potência igual
    sobe, desce = (k, 1 - k) if melhor > 0.5 else (np.sqrt(k), np.sqrt(1 - k))
    r[:m] = r[:m] * sobe + x[onde:onde + m] * desce
    return r


def gravar(nome, x, media=None):
    """media: força média do laço. Sem ela, vale FORCA. Picos passam por um limitador macio.
    Laço vai em qualidade alta: na baixa, o ogg erra as pontas do arquivo e a emenda dá um tique."""
    base = nome.rstrip('0123456789').rstrip('_')
    x = x - x.mean() if media else x
    x = x * (media / np.sqrt((x ** 2).mean()) if media else FORCA[base] / forca(x))
    alto = np.abs(x) > 0.7
    x[alto] = np.sign(x[alto]) * (0.7 + 0.25 * np.tanh((np.abs(x[alto]) - 0.7) / 0.25))
    pede = ['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(HZ), '-ac', '1', '-i', '-', '-map_metadata', '-1',
            '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '9' if media else '5', os.path.join(SAIDA, nome + '.ogg')]
    subprocess.run(pede, input=x.astype(np.float32).tobytes(), check=True)
    print('%-16s %5.2f s' % (nome, len(x) / HZ))


# ---------- os sons ----------

def motores():
    # andando: carro em rotação firme; parado: o mesmo carro na marcha lenta (o jogo passa de um ao outro)
    anda = nivelar(ler('carro', 'Car_Engine_Loop.ogg'), 0.5)
    gravar('motor', laco(eq(anda, (30, -12), (60, 3), (200, 2), (900, 0), (3000, -6), (8000, -14)), 2.6, 0.12), 0.217)
    lenta = nivelar(ler('carro', 'Car_Engine_Loop_2.ogg'), 0.5)
    gravar('motor_ronco', laco(eq(lenta, (30, -12), (45, 4), (200, 3), (700, -3), (2500, -14), (6000, -26)), 3.5, 0.12), 0.217)
    # moto: o mesmo motor mais rápido e fino, com um cilindro batendo mais forte que os outros
    i = np.arange(0, len(anda) - 1, 1.5)
    moto = np.interp(i, np.arange(len(anda)), anda)
    t = np.arange(len(moto)) / HZ
    moto = moto * (0.45 + 0.55 * np.abs(np.cos(np.pi * 41.3 * 1.5 / 2 * t)) ** 1.5)
    gravar('motor_moto', laco(eq(moto, (40, -18), (100, -2), (300, 2), (1500, 3), (4000, -3), (9000, -12)), 1.75, 0.1), 0.217)
    gravar('partida', aparar(ler('partida', de=0.6), fim=0.95, cauda=0.35))  # só o arranque; o motor entra por cima
    gravar('pneu', laco(nivelar(ler('pneu'), 0.4), 2.8, 0.1), 0.053)


def carro():
    gravar('porta_abre', aparar(ler('porta_a')[n(0.1):], fim=0.3, cauda=0.08))
    gravar('porta_fecha', aparar(ler('porta_f'), fim=0.45, cauda=0.15))
    crash = ler('batida')
    for i, (metal, baque) in enumerate([('metal_hit_05', 'hit_02'), ('metal_hit_04', 'hit_07'), ('metal_hit_02', 'hit_02')]):
        s = somar((crash, 1.0, 0), (ler('quebra', 'bfh1_%s.ogg' % metal), 0.5, 0.004), (ler('quebra', 'bfh1_%s.ogg' % baque), 0.7, 0))
        gravar('batida_%d' % (i + 1), aparar(eq_curto(s, (40, -6), (100, 0), (5000, 0), (12000, -8)), cauda=0.15))
    for i, (metal, vidro) in enumerate([('metal_falling_02', 'glass_falling_02'), ('metal_falling_01', 'glass_breaking_04')]):
        s = somar((aparar(ler('carro', 'Car_Hood_Close.ogg')), 1.0, 0), (aparar(ler('quebra', 'bfh1_%s.ogg' % metal)), 0.55, 0.05),
                  (aparar(ler('quebra', 'bfh1_%s.ogg' % vidro)), 0.35, 0.12))
        gravar('lataria_%d' % (i + 1), aparar(s, cauda=0.2))
    ar = ler('variados', 'air_01.ogg', dura=1.5)
    t = np.arange(len(ar)) / HZ
    gravar('nitro', aparar(eq_curto(ar, (80, 6), (1000, 3), (5000, 0), (12000, -10)) * np.exp(-t * 1.6), cauda=0.5))


def passos():
    for i, lado in enumerate(['L1', 'R1', 'L2', 'R2', 'L3', 'R3']):
        # cimento: a sola raspando, curta, e por baixo o baque surdo do calcanhar
        pedra = aparar(ler('passos', 'Fantozzi-Stone%s.flac' % lado), fim=0.24)
        pedra = pedra * np.exp(-np.arange(len(pedra)) / HZ * 11)
        baque = aparar(ler('variados', 'footstep_wood_0%d.ogg' % (3 + i % 2)), fim=0.16, cauda=0.08)
        s = somar((eq_curto(pedra, (100, 0), (2500, 0), (6000, -6), (12000, -14)), 1.0, 0), (baque, 0.55, 0.004))
        gravar('passo_%d' % (i + 1), aparar(s, fim=0.26, cauda=0.08))
        grama = aparar(ler('passos', 'Fantozzi-Sand%s.flac' % lado), fim=0.3, cauda=0.1)
        gravar('passo_grama_%d' % (i + 1), eq_curto(grama, (60, -6), (300, 0), (5000, 0), (12000, -8)))
    praia = ler('areia')
    e = np.convolve(praia ** 2, np.ones(n(0.08)) / n(0.08), 'same')
    picos = []
    for i in np.argsort(-e[n(1.0):n(7.0)])[::50] + n(1.0):
        if all(abs(i - p) > n(0.3) for p in picos):
            picos.append(int(i))
        if len(picos) == 6:
            break
    for i, p in enumerate(sorted(picos)):
        s = eq_curto(praia[p - n(0.12):p + n(0.16)], (60, 3), (300, 4), (700, 0), (1300, -12), (3000, -30), (9000, -40))
        m = n(0.05)
        s[:m] *= np.linspace(0, 1, m)
        s[-m:] *= np.linspace(1, 0, m)
        gravar('passo_areia_%d' % (i + 1), s)


def briga():
    for i, q in enumerate([12, 13, 14, 16, 17]):
        gravar('soco_%d' % (i + 1), aparar(eq_curto(ler('socos', 'hit%02d.mp3.flac' % q), (40, -4), (120, 0)), limite=0.12, fim=0.3, cauda=0.08))
    for i, q in enumerate([2, 7, 8, 26]):
        gravar('soco_forte_%d' % (i + 1), aparar(ler('socos', 'hit%02d.mp3.flac' % q), limite=0.12, fim=0.45, cauda=0.12))
    for i, q in enumerate(['05', '08', '11', '12']):  # sem o sopro grave do vento no microfone
        s = eq_curto(ler('zunidos', 'swosh-%s.flac' % q), (60, -40), (200, -14), (450, 0), (1500, 8), (6000, 8), (12000, 0))
        gravar('zunido_%d' % (i + 1), aparar(s, limite=0.05, fim=0.24, cauda=0.08))
    gravar('golpe', aparar(ler('quebra', 'bfh1_hit_07.ogg'), cauda=0.15))


def agua():
    for i, (q, corte) in enumerate([('04', 0.3), ('11', 0.06), ('05', 0.06)]):
        gravar('respingo_%d' % (i + 1), aparar(eq_curto(ler('agua', 'splash_%s.ogg' % q), (100, 0), (3000, 0), (9000, -6)), limite=corte, cauda=0.25))
    for i, q in enumerate(['13', '15', '02']):
        gravar('bracada_%d' % (i + 1), aparar(eq_curto(ler('agua', 'splash_%s.ogg' % q), (100, 0), (3000, 0), (9000, -8)), cauda=0.15))
    for i in range(3):
        gravar('bolhas_%d' % (i + 1), aparar(ler('agua', '/bubble_0%d.ogg' % (i + 1)), cauda=0.1))
    gravar('mar', laco(nivelar(ler('rio', de=60, dura=26), 6.0), 20, 1.5), 0.054)
    gravar('ondas', ondas(), 0.1)


def ondas():
    """Praia: quatro ondas de verdade, espaçadas sem regra, sobre um fundo manso de água. Dá a volta sem emenda."""
    chia = laco(nivelar(eq(ler('rio', de=60, dura=34), (150, -12), (500, 0), (3000, -6), (9000, -20)), 6.0), 30, 1.5)
    s = chia / np.sqrt((chia ** 2).mean()) * 0.3
    for qual, onde, forte, lenta in [(1, 1.0, 0.9, 1.15), (4, 6.2, 0.7, 1.3), (2, 11.6, 0.8, 1.4), (3, 16.0, 0.6, 1.25), (1, 20.9, 0.75, 1.3), (4, 26.3, 0.85, 1.2)]:
        x = ler('onda_%d' % qual)
        x = np.interp(np.arange(0, len(x) - 1, 1 / lenta), np.arange(len(x)), x)  # mais devagar e mais grave: onda mansa
        x = eq_curto(x, (80, -12), (250, 0), (2500, 0), (6000, -8), (12000, -18))
        sobe, desce = n(0.9), n(1.8)
        x[:sobe] *= np.sin(np.linspace(0, np.pi / 2, sobe)) ** 2
        x[-desce:] *= np.cos(np.linspace(0, np.pi / 2, desce)) ** 2
        x *= forte / forca(x, 0.5)
        s[(n(onde) + np.arange(len(x))) % len(s)] += x
    return s


def fundo():
    # cidade: dois trechos da mesma rua por cima um do outro, sem carro nenhum passando na cara
    rua = ler('transito')
    s = nivelar(rua[n(0):n(22)], 0.7) + nivelar(rua[n(33):n(55)], 0.7)
    gravar('cidade', laco(nivelar(eq(s, (40, -12), (90, 0), (400, -2), (2000, -10), (8000, -24)), 0.5), 18, 1.5), 0.167)
    gravar('vento', laco(nivelar(eq(ler('vento', dura=22), (60, 0), (500, 0), (2000, -8), (8000, -24)), 0.7), 18, 1.5), 0.146)
    gravar('grilos', laco(eq(ler('grilos'), (200, -30), (1500, -12), (3000, 0), (12000, -6)), 11.0, 0.15, 0.5), 0.101)
    gravar('chiado', laco(nivelar(ler('estatica', de=5, dura=8), 0.8), 6, 0.3), 0.122)
    bate = aparar(ler('coracao', dura=1.2), limite=0.04, fim=0.95, cauda=0.2)
    gravar('coracao', np.r_[bate, np.zeros(max(0, n(1.0) - len(bate)))], 0.141)
    gravar('trovao', aparar(ler('trovao', de=21.2, dura=3.4), cauda=1.8))
    gravar('gelo', aparar(somar((ler('quebra', 'glass_falling_02.ogg'), 1.0, 0), (ler('quebra', 'glass_hit_02.ogg'), 0.8, 0)), cauda=0.2))


def voo():
    gravar('rotor', laco(nivelar(ler('rotor', de=0.6, dura=3.0), 0.8), 2.5, 0.1), 0.179)
    gravar('helice', laco(nivelar(ler('helice'), 0.8), 4.5, 0.12), 0.185)


if __name__ == '__main__':
    os.makedirs(SAIDA, exist_ok=True)
    with ThreadPoolExecutor(6) as p:
        list(p.map(baixar, FONTES))
    with ThreadPoolExecutor(4) as p:
        list(p.map(lambda faz: faz(), (motores, carro, passos, briga, agua, fundo, voo)))
