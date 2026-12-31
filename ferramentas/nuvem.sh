#!/usr/bin/env bash
# Prepara a máquina da nuvem: baixa o Godot do GitHub e importa o projeto.
set -euo pipefail
V=4.8-stable
cd "$(dirname "$0")/.."
if [[ "$(godot --version 2>/dev/null)" != "${V/-/.}"* ]]; then  # falta, ou é de outra versão
  T=$(mktemp -d)
  curl -fsSL -o "$T/g.zip" "https://github.com/godotengine/godot/releases/download/$V/Godot_v${V}_linux.x86_64.zip"
  python3 -m zipfile -e "$T/g.zip" "$T"
  install -m 755 "$T/Godot_v${V}_linux.x86_64" /usr/local/bin/godot
fi
godot --headless --import --path . >/dev/null 2>&1 || true
godot --version
