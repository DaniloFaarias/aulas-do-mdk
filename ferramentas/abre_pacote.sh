#!/usr/bin/env bash
# Abre o pacote exportado (não a pasta do projeto) sem janela e joga uns segundos. Arquivo que ficou de fora do pacote
# aparece aqui como erro de script; no jogo exportado ele viraria tela fechada, que o robô não vê.
# Uso: bash ferramentas/abre_pacote.sh exportado/windows/AulasDoMDK.pck
set -euo pipefail
P=$(realpath "$1")
D=$(mktemp -d)
trap 'rm -rf "$D"' EXIT
cd "$D"  # longe do projeto, para não ler nada dele
XDG_DATA_HOME="$D" timeout 300 godot --headless --main-pack "$P" --fixed-fps 60 --quit-after 1200 > saida.txt 2>&1 || { tail -20 saida.txt; echo "o pacote não abriu"; exit 1; }
grep -A3 -E "SCRIPT ERROR|Cannot open file|Failed loading|Parse Error" saida.txt > erros.txt || true
if [ -s erros.txt ]; then sed -n 1,20p erros.txt; echo "o pacote abre com erro"; exit 1; fi
echo "o pacote abre e joga sem erro"
