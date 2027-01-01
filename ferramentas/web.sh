#!/usr/bin/env bash
# Exporta o jogo para o navegador em exportado/web. Rode ferramentas/nuvem.sh antes.
set -euo pipefail
V=4.8
cd "$(dirname "$0")/.."
M="$HOME/.local/share/godot/export_templates/$V.stable"
if [ ! -f "$M/web_release.zip" ]; then
  T=$(mktemp -d)
  curl -fsSL -o "$T/m.tpz" "https://github.com/godotengine/godot/releases/download/$V-stable/Godot_v$V-stable_export_templates.tpz"
  mkdir -p "$M"
  python3 -m zipfile -e "$T/m.tpz" "$T"
  cp "$T"/templates/web_*.zip "$T/templates/version.txt" "$M/"
  rm -rf "$T"
fi
rm -rf exportado/web
mkdir -p exportado/web
godot --headless --path . --export-release Web exportado/web/index.html
test -s exportado/web/index.pck && test -s exportado/web/index.wasm
# Com linhas de execução, o navegador exige isolamento (COOP/COEP). O GitHub Pages não manda esses cabeçalhos,
# então o coi.js registra um service worker que os põe em cada resposta.
cp ferramentas/web/coi.js exportado/web/coi.js

# O navegador guarda o index.pck por 10 minutos e abriria o jogo antigo. Com o conteúdo no nome, versão nova é arquivo novo.
python3 - "$(git log -1 --format=%h 2>/dev/null || echo local)" <<'P'
import datetime, hashlib, json, os, re, sys
d = "exportado/web/"
nome = "jogo.%s.pck" % hashlib.sha256(open(d + "index.pck", "rb").read()).hexdigest()[:10]
os.rename(d + "index.pck", d + nome)
html = open(d + "index.html", encoding="utf-8").read()
m = re.search(r"GODOT_CONFIG = (\{.*?\});", html)
c = json.loads(m.group(1))
c["mainPack"] = nome
c["fileSizes"][nome] = c["fileSizes"].pop("index.pck")
hora = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=-3))).strftime("%d/%m %H:%M")
c["args"] = ["--", "versao=%s (%s)" % (hora, sys.argv[1])]
html = html[:m.start(1)] + json.dumps(c, ensure_ascii=False) + html[m.end(1):]
open(d + "index.html", "w", encoding="utf-8").write(html)
print("versão", hora, nome)
P
