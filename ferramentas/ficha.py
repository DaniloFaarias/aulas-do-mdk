# A ficha da versão, que o jogo usa para se atualizar sozinho (scripts/nucleo/atualizador.gd).
# Antes de exportar: python3 ferramentas/ficha.py <commit> <versão do Godot>   -> vai em dados/versao.json
# Depois:            python3 ferramentas/ficha.py dados/versao.json <pacote>   -> a mesma ficha, com nome, tamanho e SHA-256 do pacote
import datetime, hashlib, json, os, re, sys, time
a, b = sys.argv[1:3]
if os.path.isfile(a):
    f = json.load(open(a, encoding="utf-8"))
    f["pacote"] = os.path.basename(b)
    f["tamanho"] = os.path.getsize(b)
    f["sha256"] = hashlib.sha256(open(b, "rb").read()).hexdigest()
else:
    agora = int(time.time())
    hora = datetime.datetime.fromtimestamp(agora, datetime.timezone(datetime.timedelta(hours=-3))).strftime("%d/%m %H:%M")
    n = (re.match(r"\d+(?:\.\d+)*", b).group() + ".0.0").split(".")[:3]  # "4.8.stable" vira 4.8.0
    f = {"numero": agora, "texto": "%s (%s)" % (hora, a), "godot": ".".join(n)}
print(json.dumps(f, ensure_ascii=False))
