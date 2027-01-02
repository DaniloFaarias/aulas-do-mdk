#!/usr/bin/env python3
"""Leva as falas escritas dentro de cenas, missões e poderes para dados/falas.json.

Uso: python3 ferramentas/falas.py            leva o que estiver escrito por dentro
     python3 ferramentas/falas.py --voz      o texto que vai para a voz, sem gíria abreviada, e o custo em créditos
     python3 ferramentas/falas.py --contar   mostra quantas letras cada um fala (as vozes cobram por letra)

Conversa fora de cena fica em capitulos.json, em conversas.<nome> = [{"quem": "jojo", "fala": "texto"}, ...].
Escreva a fala no próprio plano ("quem": "jojo", "fala": "texto") ou passo ("quem_fala": "jojo" ou o nome de
quem não é da turma) e rode isto: no lugar do texto fica o id. Pode rodar quantas vezes quiser; fala que já
está em falas.json com o mesmo texto e a mesma pessoa, na mesma cena, mantém o id.
"""
import json, os, re, sys

DADOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'dados')
TURMA = list(json.load(open(os.path.join(DADOS, 'personagens.json'), encoding='utf-8')))
if os.path.exists(os.path.join(DADOS, 'capitulos.json')):  # e a gente da história
    TURMA_E_GENTE = TURMA + list(json.load(open(os.path.join(DADOS, 'capitulos.json'), encoding='utf-8')).get('pessoas', {}))
else:
    TURMA_E_GENTE = TURMA
CAMPO = re.compile(r'"(fala|fala_falha)": ("(?:[^"\\]|\\.)*")')


def abre(nome):
    with open(os.path.join(DADOS, nome), encoding='utf-8') as f:
        return f.read()


def guarda(nome, texto):
    with open(os.path.join(DADOS, nome), 'w', encoding='utf-8') as f:
        f.write(texto)


def onde(arquivo, d):
    """As falas do arquivo, na ordem em que aparecem: (começo do id, plano ou passo, campo)."""
    for chave, v in d.items():
        if chave == '_leia':
            continue
        if arquivo == 'capitulos.json':
            if chave == 'conversas':
                for nome, linhas in v.items():
                    for p in linhas:
                        if 'fala' in p:
                            yield nome, dict(p, quem=p.get('quem', '')), 'fala'
        elif arquivo == 'poderes.json':
            for p in v:
                for campo in [c for c in p if c in ('fala', 'fala_falha')]:
                    yield 'poder_%s_%s%s' % (chave, p['id'], '_falha' if campo == 'fala_falha' else ''), dict(p, quem=chave if campo == 'fala' else ''), campo
        else:
            for p in v.get('planos', v.get('passos')):
                for m in p.get('chat', []):  # mensagem do grupo no celular
                    yield chave + '_chat', m, 'fala'
                if 'fala' in p:
                    quem = p.get('quem', '') if 'planos' in v else p.get('quem_fala', '')
                    yield chave + ('' if 'planos' in v else '_passo'), dict(p, quem=quem), 'fala'


def levar(falas):
    usadas = set()
    for arquivo in ('cutscenes.json', 'missoes.json', 'poderes.json', 'capitulos.json'):
        if not os.path.exists(os.path.join(DADOS, arquivo)):
            continue
        cru = antigo = abre(arquivo)
        if arquivo == 'cutscenes.json':  # mensagem do grupo também é fala
            cru = re.sub(r'("quem": "[^"]*", )"texto": ', r'\1"fala": ', cru)
        lista = list(onde(arquivo, json.loads(cru)))
        achados = [m for m in CAMPO.finditer(cru)]
        assert [json.loads(m.group(2)) for m in achados] == [p[c] for _, p, c in lista], arquivo
        saida, fim = [], 0
        for m, (base, p, campo) in zip(achados, lista):
            texto = p[campo]
            id_ = texto
            if texto not in falas:
                fala = {'quem': p['quem'], 'texto': texto, 'audio': ''}
                if p['quem'] and p['quem'] not in TURMA_E_GENTE + ['jogador']:
                    fala = {'quem': p['quem'] if 'mira' in p else '', 'nome': p['quem'], 'texto': texto, 'audio': ''}
                    if 'mira' in p:
                        del fala['nome']  # o nome está no ator da cena
                n = 1
                id_ = base if arquivo == 'poderes.json' else '%s_%02d' % (base, n)
                if arquivo == 'poderes.json' and id_ in falas and falas[id_]['texto'] != texto:
                    falas[id_].update(texto=texto, audio='')
                    falas[id_].pop('dita', None)  # cada poder tem uma fala só: mudou o texto, a voz não vale mais
                while arquivo != 'poderes.json' and id_ in falas and (falas[id_]['texto'], falas[id_]['quem']) != (fala['texto'], fala['quem']):
                    n += 1
                    id_ = '%s_%02d' % (base, n)
                falas.setdefault(id_, fala)
            usadas.add(id_)
            saida.append(cru[fim:m.start()] + '"%s": "%s"' % (campo, id_))
            fim = m.end()
        novo = ''.join(saida) + cru[fim:]
        if arquivo in ('cutscenes.json', 'capitulos.json'):  # quem fala agora vem da fala
            novo = re.sub(r'"quem": "[^"]*", (?=(?:"voz": true, )?"fala": )', '', novo)
        elif arquivo == 'missoes.json':
            novo = re.sub(r'"quem_fala": "[^"]*", |, "quem_fala": "[^"]*"', '', novo)
        json.loads(novo)
        if novo != antigo:
            guarda(arquivo, novo)
    for id_ in [i for i in falas if i not in usadas]:
        print('ninguém usa mais: %s (%s)' % (id_, falas.pop(id_)['texto']))


def ditado(fala, trocas):
    """O texto para a voz: o campo 'dita', ou a legenda com cada abreviação trocada pela palavra inteira."""
    t = fala.get('dita') or fala['texto']
    for curta, inteira in sorted(trocas.items(), key=lambda x: -len(x[0])):
        def troca(m):
            if len(curta) > 1 and m.group(0).isupper():
                return inteira.upper()
            return inteira[:1].upper() + inteira[1:] if m.group(0)[:1].isupper() else inteira
        t = re.sub(r'(?<![\w{])%s(?![\w}])' % re.escape(curta), troca, t, flags=re.I)
    return re.sub(r'\s+', ' ', t).strip()


def mostrar_voz(falas):
    v = json.loads(abre('vozes.json'))
    soma = {}
    for id_, f in falas.items():
        quem = f['quem']
        if quem in v['vozes']:
            texto = ditado(f, v['dita'])
            soma[quem] = soma.get(quem, 0) + len(texto) * v['vozes'][quem]['taxa']
            print('%-28s %-8s %s%s' % (id_, quem, texto, '   <- ' + f['texto'] if texto != f['texto'] else ''))
        elif quem == 'jogador':  # cada um da turma precisa gravar a sua
            n = len(ditado(f, v['dita']))
            soma['jogador, nas dez vozes'] = soma.get('jogador, nas dez vozes', 0) + sum(n * v['vozes'][q]['taxa'] for q in TURMA)
    for q, n in soma.items():
        print('%-24s %6d créditos' % (q, n))
    print('%-24s %6d créditos, sem contar a direção de fala entre colchetes' % ('total', sum(soma.values())))


def main():
    cam = os.path.join(DADOS, 'falas.json')
    tudo = json.load(open(cam, encoding='utf-8')) if os.path.exists(cam) else {}
    leia = tudo.pop('_leia', [
        "Toda fala com dono do jogo mora aqui. Cenas, missões e poderes guardam só o id, no campo 'fala'.",
        "quem: alguém da turma; 'jogador', quem puxou a missão; vazio, a narração, que não mostra nome. nome: quem fala e não é da turma.",
        "audio: caminho dentro de assets/vozes, como 'jojo/arquivo.ogg', ou vazio enquanto não tem voz. {quem} vira o id de quem está jogando.",
        "Para pôr falas novas, escreva o texto na cena ou no passo e rode ferramentas/falas.py."])
    if '--voz' in sys.argv:
        return mostrar_voz(tudo)
    if '--contar' in sys.argv:
        conta = {}
        for f in tudo.values():
            q = f.get('nome') or f['quem'] or '(narração)'
            a, b = conta.get(q, (0, 0))
            conta[q] = (a + 1, b + len(f['texto']))
        for q, (a, b) in sorted(conta.items(), key=lambda x: -x[1][1]):
            print('%-14s %3d falas %5d letras' % (q, a, b))
        print('%-14s %3d falas %5d letras' % ('total', len(tudo), sum(b for _, b in conta.values())))
        return
    antes = len(tudo)
    levar(tudo)
    linhas = ['"_leia": [\n  %s\n ]' % ',\n  '.join(json.dumps(x, ensure_ascii=False) for x in leia)]
    linhas += ['%s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in tudo.items()]
    guarda('falas.json', '{\n ' + ',\n '.join(linhas) + '\n}\n')
    print('%d falas, %d novas' % (len(tudo), len(tudo) - antes))


if __name__ == '__main__':
    main()
