#!/usr/bin/env python3
"""Prepara as falas gravadas no ElevenLabs e liga cada uma em dados/falas.json.

Uso: pip install numpy; python3 ferramentas/vozes.py pasta_com_os_mp3   (cada um com o nome do id da fala)
Precisa do ffmpeg. Tira o silêncio das pontas, iguala a força da voz entre os personagens (sussurro fica um
pouco mais baixo, grito um pouco mais alto), passa por um celular as falas que são áudio ou mensagem do grupo e por uma corneta
de rua as do alto-falante, e grava em
assets/vozes/<quem>/<id>.ogg. O texto que foi para a voz, com a direção, está em ferramentas/direcao.json.
"""
import glob, json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
HZ = 44100
FORCA = 0.13          # força média dos trechos falados
TETO = 0.89


CELULAR = 'highpass=f=350:p=2,lowpass=f=3200:p=2,highpass=f=300,acompressor=threshold=-22dB:ratio=5:makeup=3'
CORNETA = 'highpass=f=450:p=2,lowpass=f=3600:p=2,equalizer=f=1500:t=q:w=1.2:g=6,acompressor=threshold=-24dB:ratio=6:makeup=4,apad=pad_dur=0.7,aecho=0.9:0.8:170|360:0.28|0.14'


def pasta_de(f):  # quem não é da turma nem da história só tem o nome da legenda; sem nome é a narração
    return f['quem'] or f.get('nome', 'narra').lower()


def ler(arq, efeito):
    filtro = ['-af', efeito] if efeito else []
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', arq] + filtro + ['-ac', '1', '-ar', str(HZ), '-f', 'f32le', '-'], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).astype(float)


def tratar(arq, falas, direcao):
    id_ = os.path.basename(arq)[:-4]
    f = falas[id_]
    x = ler(arq, CELULAR if f['texto'].startswith('(áudio)') or '_chat_' in id_ else CORNETA if f['quem'] == 'alto_falante' else '')
    w = int(0.02 * HZ)
    e = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, 'same'))
    fala = e > e.max() * 0.03
    i = max(0, int(np.argmax(fala)) - int(0.04 * HZ))
    j = min(len(x), len(x) - int(np.argmax(fala[::-1])) + int(0.14 * HZ))
    x, e = x[i:j].copy(), e[i:j]
    d = direcao.get(id_, '')
    alvo = FORCA * (0.6 if re.match(r'(\[\w+\] )?\[whispers\]', d) else 1.25 if d.startswith('[shouting]') else 1.0)
    x *= alvo / np.sqrt((x[e > e.max() * 0.15] ** 2).mean())
    alto = np.abs(x) > 0.6
    x[alto] = np.sign(x[alto]) * (0.6 + (TETO - 0.6) * np.tanh((np.abs(x[alto]) - 0.6) / (TETO - 0.6)))
    m = int(0.012 * HZ)
    x[:m] *= np.linspace(0, 1, m)
    m = int(0.06 * HZ)
    x[-m:] *= np.linspace(1, 0, m)
    pasta = os.path.join(RAIZ, 'assets', 'vozes', pasta_de(f))
    os.makedirs(pasta, exist_ok=True)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(HZ), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-fflags', '+bitexact',
                    '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '3', os.path.join(pasta, id_ + '.ogg')], input=x.astype(np.float32).tobytes(), check=True)
    return id_, pasta_de(f), len(x) / HZ


def main():
    cam = os.path.join(RAIZ, 'dados', 'falas.json')
    cru = open(cam, encoding='utf-8').read()
    falas = json.loads(cru)
    direcao = json.load(open(os.path.join(RAIZ, 'ferramentas', 'direcao.json'), encoding='utf-8'))
    arqs = [a for a in sorted(glob.glob(os.path.join(sys.argv[1], '*.mp3'))) if os.path.basename(a)[:-4] in falas]
    with ThreadPoolExecutor(4) as p:
        feitos = list(p.map(lambda a: tratar(a, falas, direcao), arqs))
    for id_, quem, dura in feitos:
        linha = re.search(r'^ %s: .*$' % re.escape(json.dumps(id_)), cru, re.M).group(0)
        cru = cru.replace(linha, re.sub(r'"audio": "[^"]*"', '"audio": "%s/%s.ogg"' % (quem, id_), linha))
        letras = len(re.sub(r'\[[^\]]*\]', '', direcao.get(id_, falas[id_]['texto'])))
        if not 6 < letras / dura < 26:
            print('confira: %-28s %.1f s para %d letras' % (id_, dura, letras))
    json.loads(cru)
    with open(cam, 'w', encoding='utf-8') as f:
        f.write(cru)
    print('%d falas com voz, %.0f s' % (len(feitos), sum(x[2] for x in feitos)))


if __name__ == '__main__':
    main()
