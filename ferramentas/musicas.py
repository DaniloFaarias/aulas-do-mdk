#!/usr/bin/env python3
"""Baixa do OpenGameArt (tudo CC0) as músicas do rádio e os temas da história que entraram em 02/01/2027.

Uso: pip install numpy; python3 ferramentas/musicas.py [pasta_de_baixados]
Precisa do ffmpeg. Música do rádio é cortada em DURA segundos, com o fim sumindo aos poucos. Tema toca em
laço: o fim é emendado no ponto que mais se parece com o começo; se nada
combina, ela acaba aos poucos e recomeça. Todas saem com o mesmo volume (ALVO).
"""
import os, subprocess, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'musicas')
BAIXADOS = sys.argv[1] if len(sys.argv) > 1 else '/tmp/musicas_baixadas'
SITE = 'https://opengameart.org/sites/default/files/'
HZ, DURA, ALVO = 44100, 110, -16.0
MUSICAS = {  # nome no jogo: (arquivo no site, começo em segundos, duração; temas têm duração de laço)
    'beco_1': ('cauliflower.wav', 0, 95),
    'beco_2': ('Pro%20Sensory%20%28Rap%20no%20vocals%29.wav', 0, DURA),
    'beco_3': ('ghost_trip_loop.flac', 0, 82),
    'beco_4': ('slime_and_the_mud_0.mp3', 0, DURA),
    'asfalto_1': ('midnight_cruiser_0.mp3', 0, DURA),
    'asfalto_2': ('wednesday_night_0.mp3', 0, DURA),
    'asfalto_3': ('regea_0.mp3', 0, DURA),
    'asfalto_4': ('Dub%20Improv.mp3', 0, DURA),
    'rock_4': ('unchained_destiny_loop.wav', 0, 60),
    'rock_5': ('death_-_w4ck_punk_rock_metal_heavy_badass_0.mp3', 0, DURA),
    'tema_dia': ('ChillLofi.ogg', 0, 80),
    'tema_noite': ('night_tune3_0.ogg', 0, 62),
    'tema_tensao': ('tension_loop.flac', 0, 0),
    'tema_perseguicao': ('The%20Hunt.ogg', 0, 90),
    'tema_triste': ('WhatIsLeft_0.mp3', 0, 90),
}


def baixar(nome):
    alvo = os.path.join(BAIXADOS, nome + os.path.splitext(MUSICAS[nome][0])[1])
    if not os.path.exists(alvo):
        os.makedirs(BAIXADOS, exist_ok=True)
        pedido = urllib.request.Request(SITE + MUSICAS[nome][0], headers={'User-Agent': 'asset-fetch'})
        with open(alvo + '.tmp', 'wb') as f:
            f.write(urllib.request.urlopen(pedido, timeout=300).read())
        os.replace(alvo + '.tmp', alvo)
    return alvo


def emendar(x, dura, folga=8.0, junta=1.0):
    """Acha, nos últimos 'folga' segundos, onde o som mais se parece com o começo, e mistura ali."""
    m, passo = int(junta * HZ), 1
    mono = x.mean(1)
    a = mono[:m]
    b = mono[int((dura - folga) * HZ):min(int(dura * HZ) + m, len(mono))]
    t = len(a) + len(b)
    c = np.fft.irfft(np.fft.rfft(b, t) * np.conj(np.fft.rfft(a, t)), t)[:len(b) - m]
    e = np.cumsum(np.r_[0, b ** 2])
    c = c / np.sqrt((e[m:] - e[:-m])[:len(c)] * (a ** 2).sum() + 1e-9)
    onde = int((dura - folga) * HZ) + int(np.argmax(c))
    k = np.linspace(0, 1, m)[:, None]
    r = x[:onde].copy()
    if c.max() < 0.45:  # não casa: a música acaba, respira e começa de novo
        f = int(4 * HZ)
        r[-f:] *= np.cos(np.linspace(0, np.pi / 2, f))[:, None] ** 2
        r[:int(0.3 * HZ)] *= np.linspace(0, 1, int(0.3 * HZ))[:, None]
        return r, c.max()
    r[:m] = r[:m] * k + x[onde:onde + m] * (1 - k)
    return r, c.max()


def volume(x):
    p = subprocess.run(['ffmpeg', '-hide_banner', '-f', 'f32le', '-ar', str(HZ), '-ac', '2', '-i', '-', '-af', 'ebur128', '-f', 'null', '-'],
                       input=x.astype(np.float32).tobytes(), capture_output=True).stderr.decode()
    return float(p.rsplit('I:', 1)[1].split()[0])


def fazer(nome):
    _, de, dura = MUSICAS[nome]
    cru = subprocess.run(['ffmpeg', '-v', 'error', '-i', baixar(nome), '-ac', '2', '-ar', str(HZ), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(cru, np.float32).reshape(-1, 2).astype(float)[int(de * HZ):]
    nota = ''
    if nome.startswith('tema_'):
        if dura:
            x, c = emendar(x, min(dura, len(x) / HZ - 1.05))
            nota = 'emenda %.2f' % c
    else:
        x = x[:int(dura * HZ)].copy()
        m = int(4 * HZ)
        x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m))[:, None] ** 2
    x *= 10 ** ((ALVO - volume(x)) / 20)
    alto = np.abs(x) > 0.8
    x[alto] = np.sign(x[alto]) * (0.8 + 0.18 * np.tanh((np.abs(x[alto]) - 0.8) / 0.18))
    arq = os.path.join(SAIDA, nome + '.ogg')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(HZ), '-ac', '2', '-i', '-', '-map_metadata', '-1', '-fflags', '+bitexact',
                    '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '3' if nome.startswith('tema_') else '0', arq], input=x.astype(np.float32).tobytes(), check=True)
    print('%-17s %6.1f s %5.0f KB %s' % (nome, len(x) / HZ, os.path.getsize(arq) / 1024, nota))


if __name__ == '__main__':
    with ThreadPoolExecutor(4) as p:
        list(p.map(fazer, MUSICAS))
