# Confere se o pacote exportado leva os arquivos que o jogo lê crus (sem importar): os caminhos res:// que
# aparecem em FileAccess nos scripts e os que os dados apontam. Sem eles, o jogo abre sem chão.
# Uso: python3 ferramentas/confere_pacote.py exportado/web/jogo.xxx.pck
import pathlib, re, sys
pck = pathlib.Path(sys.argv[1]).read_bytes()
raiz = pathlib.Path(__file__).resolve().parent.parent
crus = set()
for f in (raiz / "scripts").rglob("*.gd"):
    for m in re.finditer(r'FileAccess\.get_file_as_(?:string|bytes)\("res://([^"%]+)"\)', f.read_text(encoding="utf-8")):
        crus.add(m.group(1))
for f in (raiz / "dados").glob("*.json"):
    for m in re.finditer(r'"res://([^"]+\.(?:bin|json|txt|csv))"', f.read_text(encoding="utf-8")):
        crus.add(m.group(1))
falta = sorted(c for c in crus if c.encode() not in pck)
for c in sorted(crus):
    print(("falta " if c in falta else "ok    ") + c)
sys.exit(1 if falta else 0)
