#!/usr/bin/env bash
# Exporta o jogo para Windows em exportado/windows e faz o zip para a turma baixar. Rode ferramentas/nuvem.sh antes.
set -euo pipefail
V=4.8
cd "$(dirname "$0")/.."
M="$HOME/.local/share/godot/export_templates/$V.stable"
if [ ! -f "$M/windows_release_x86_64.exe" ]; then
  T=$(mktemp -d)
  curl -fsSL -o "$T/m.tpz" "https://github.com/godotengine/godot/releases/download/$V-stable/Godot_v$V-stable_export_templates.tpz"
  mkdir -p "$M"
  python3 -m zipfile -e "$T/m.tpz" "$T"
  cp "$T"/templates/windows_release_x86_64*.exe "$T/templates/version.txt" "$M/"
  rm -rf "$T"
fi
rm -rf exportado/windows
mkdir -p exportado/windows
godot --headless --path . --export-release Windows exportado/windows/AulasDoMDK.exe
test -s exportado/windows/AulasDoMDK.exe && test -s exportado/windows/AulasDoMDK.pck
cat > exportado/windows/LEIA.txt <<'T'
Aulas do MDK

Abra AulasDoMDK.exe. Deixe o .pck na mesma pasta.
Para jogar com a turma: M abre o mapa, aba Ajustes, "Jogar com a turma".
Quem hospeda aperta Hospedar e passa o IP. Os outros digitam o IP e apertam Entrar.
Pela internet: todos entram na mesma sala do Radmin VPN e usam o IP do Radmin (26.x.x.x) de quem hospeda.
Na primeira vez, o Windows pergunta se deixa o jogo usar a rede: deixe (marque redes privadas e públicas).
T
( cd exportado && rm -f AulasDoMDK-windows.zip && python3 -m zipfile -c AulasDoMDK-windows.zip windows )
ls -la exportado/AulasDoMDK-windows.zip
