#!/usr/bin/env bash
# Exporta o jogo para o navegador em exportado/web. Rode ferramentas/nuvem.sh antes.
set -euo pipefail
V=4.5.1
cd "$(dirname "$0")/.."
M="$HOME/.local/share/godot/export_templates/$V.stable"
if [ ! -f "$M/web_nothreads_release.zip" ]; then
  T=$(mktemp -d)
  curl -fsSL -o "$T/m.tpz" "https://github.com/godotengine/godot/releases/download/$V-stable/Godot_v$V-stable_export_templates.tpz"
  mkdir -p "$M"
  python3 -m zipfile -e "$T/m.tpz" "$T"
  cp "$T"/templates/web_nothreads_*.zip "$T/templates/version.txt" "$M/"
  rm -rf "$T"
fi
rm -rf exportado/web
mkdir -p exportado/web
godot --headless --path . --export-release Web exportado/web/index.html
test -s exportado/web/index.pck && test -s exportado/web/index.wasm
