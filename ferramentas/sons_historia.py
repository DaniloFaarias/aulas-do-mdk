#!/usr/bin/env python3
"""Faz os sons que só a história usa e grava em assets/sons: risada, palmas, galho, rajada, teclado e areia.
São sintéticos, feitos aqui. Para trocar por gravação de verdade, ponha outro .ogg com o mesmo nome.

Uso: pip install numpy scipy soundfile; python3 ferramentas/sons_historia.py
"""
import os
import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter, sosfilt

HZ = 32000
SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'sons')
rng = np.random.default_rng(67)


def passa(s, baixo=None, alto=None, ordem=2):
    if baixo and alto:
        return sosfilt(butter(ordem, [baixo, alto], 'band', fs=HZ, output='sos'), s)
    return sosfilt(butter(ordem, baixo or alto, 'high' if baixo else 'low', fs=HZ, output='sos'), s)


def formante(s, f, larg):
    r = np.exp(-np.pi * larg / HZ)
    return lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * f / HZ), r * r], s)


def sala(s, dura=1.6, quanto=0.5, escuro=1400):
    n = int(HZ * dura)
    cauda = rng.normal(size=n) * np.exp(-np.arange(n) / (HZ * dura / 5))
    cauda = passa(cauda, alto=escuro)
    cauda /= np.sqrt((cauda ** 2).sum())
    molhado = np.convolve(s, cauda)
    seco = np.pad(s, (0, n - 1))
    return seco * (1 - quanto) + molhado * quanto


def grava(nome, s, pico):
    s = np.asarray(s, float)
    s = s / np.abs(s).max() * pico
    k = int(HZ * 0.02)
    s[-k:] *= np.linspace(1, 0, k)
    sf.write(os.path.join(SAI, nome + '.ogg'), s, HZ, format='OGG', subtype='VORBIS')
    print(nome, round(len(s) / HZ, 2), 's')


def voz(dur, f0, ritmo, comeca):
    """Uma pessoa rindo: sílabas curtas que aceleram, caem de tom e perdem força."""
    n = int(HZ * dur)
    s = np.zeros(n)
    t = comeca
    k = 0
    while t < dur - 0.25:
        d = rng.uniform(0.07, 0.11)
        m = int(HZ * d)
        x = np.arange(m) / HZ
        tom = f0 * (1.25 - 0.05 * k) * (1 - 0.5 * x / d * 0.3) * rng.uniform(0.96, 1.05)
        fase = np.cumsum(np.full(m, tom) if np.isscalar(tom) else tom) / HZ
        glote = 2 * (fase % 1) - 1 + rng.normal(size=m) * 0.45
        env = np.sin(np.pi * np.linspace(0, 1, m)) ** 0.7
        sopro = rng.normal(size=m) * np.exp(-x * 90) * 1.2
        i = int(t * HZ)
        a = (glote * env + sopro) * np.exp(-k * 0.13)
        s[i:i + m] += a[:max(0, n - i)][:len(s[i:i + m])]
        t += ritmo * rng.uniform(0.9, 1.12) * (1 + 0.02 * k)
        k += 1
        if k > 11:
            t += rng.uniform(0.3, 0.6)
            k = 0
    return formante(s, 720, 110) + 0.7 * formante(s, 1180, 130) + 0.25 * formante(s, 2500, 200)


def risada():
    """Muita gente rindo, longe e do outro lado de alguma coisa: só passa o grave."""
    s = np.zeros(int(HZ * 3.0))
    for f0, ritmo, de in [(118, 0.17, 0.0), (142, 0.15, 0.12), (104, 0.19, 0.3), (165, 0.14, 0.22), (128, 0.16, 0.5), (210, 0.145, 0.4), (112, 0.18, 0.7)]:
        s += voz(3.0, f0, ritmo, de) * rng.uniform(0.6, 1.0)
    s = passa(passa(s, alto=620), baixo=90)
    grava('risada', sala(s, 2.2, 0.72, 700)[:int(HZ * 4.4)], 0.8)


def palma(forca):
    m = int(HZ * 0.06)
    x = np.arange(m) / HZ
    f = rng.uniform(900, 1700)
    return passa(rng.normal(size=m), baixo=f * 0.7, alto=f * 1.6) * np.exp(-x * rng.uniform(70, 120)) * forca


def palmas():
    """Plateia sem pressa: cada um no seu compasso, e de vez em quando todos juntos."""
    dur = 3.2
    s = np.zeros(int(HZ * dur))
    for _ in range(26):
        ritmo, t, f = rng.uniform(0.3, 0.42), rng.uniform(0, 0.35), rng.uniform(0.3, 1.0)
        while t < dur - 0.1:
            p = palma(f * (1 if t < 2.3 else (dur - t) / 0.9))
            i = int(t * HZ)
            s[i:i + len(p)] += p
            t += ritmo * rng.uniform(0.95, 1.06)
    grava('palmas', sala(s, 1.5, 0.4, 2200)[:int(HZ * 4.0)], 0.8)


def galho():
    s = np.zeros(int(HZ * 0.9))
    for t, f in [(0.0, 1.0), (0.035, 0.5), (0.06, 0.85), (0.13, 0.3), (0.17, 0.2)]:
        m = int(HZ * 0.05)
        x = np.arange(m) / HZ
        p = (rng.normal(size=m) * np.exp(-x * 160) + 0.6 * np.sin(2 * np.pi * 210 * x) * np.exp(-x * 70)) * f
        i = int(t * HZ)
        s[i:i + m] += p
    grava('galho', sala(passa(s, alto=5200), 0.7, 0.25), 0.9)


def rajada():
    """O ventilador pega embalo (1,6 s) e sopra (1,8 s)."""
    dur = 4.0
    n = int(HZ * dur)
    x = np.arange(n) / HZ
    sobe = np.clip(x / 1.6, 0, 1) ** 2
    cai = np.clip((dur - x) / 0.7, 0, 1)
    vento = passa(rng.normal(size=n), baixo=180, alto=900) * (0.15 + (x > 1.5) * np.clip((x - 1.5) / 0.15, 0, 1)) * 2.2
    pa = np.cumsum(6 + 26 * sobe) / HZ
    helice = (np.sin(2 * np.pi * pa) ** 6) * passa(rng.normal(size=n), alto=400) * 3
    chapa = 0.25 * np.sin(2 * np.pi * np.cumsum(38 + 40 * sobe) / HZ)
    grava('rajada', (vento + helice * sobe + chapa * sobe) * cai, 0.85)


def teclado():
    dur = 3.0
    s = np.zeros(int(HZ * dur))
    t = 0.05
    while t < dur - 0.15:
        m = int(HZ * 0.045)
        x = np.arange(m) / HZ
        f = rng.uniform(1500, 3200)
        p = (rng.normal(size=m) * np.exp(-x * 260) + 0.35 * np.sin(2 * np.pi * f * x) * np.exp(-x * 220)) * rng.uniform(0.4, 1)
        i = int(t * HZ)
        s[i:i + m] += p
        t += rng.choice([0.07, 0.1, 0.13, 0.34], p=[0.35, 0.35, 0.2, 0.1])
    grava('teclado', sala(s, 0.25, 0.12, 4000), 0.6)


def areia():
    """Cuspindo areia: um engasgo e o punhado caindo no chão."""
    n = int(HZ * 1.5)
    x = np.arange(n) / HZ
    tosse = formante(passa(rng.normal(size=n), baixo=200, alto=2500), 800, 200) * (np.exp(-((x - 0.1) / 0.05) ** 2) + 0.7 * np.exp(-((x - 0.32) / 0.05) ** 2)) * 4
    graos = passa(rng.normal(size=n) * (rng.random(n) < 0.03), baixo=2500) * np.clip((x - 0.35) / 0.1, 0, 1) * np.exp(-np.clip(x - 0.5, 0, 9) * 4) * 3
    grava('areia', tosse + graos, 0.7)


for f in (risada, palmas, galho, rajada, teclado, areia):
    f()
