#!/usr/bin/env bash
# Exporta o jogo para Windows em exportado/windows, faz o zip para a turma baixar e a ficha (versao.json) que
# scripts/nucleo/atualizador.gd confere no release para baixar só o .pck. Rode ferramentas/nuvem.sh antes.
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
# A mesma ficha vai dentro do pacote (sem tamanho nem SHA, que só existem depois): é por ela que o jogo sabe qual versão é.
trap 'rm -f dados/versao.json' EXIT
python3 ferramentas/ficha.py "$(git log -1 --format=%h 2>/dev/null || echo local)" "$(godot --version)" > dados/versao.json
godot --headless --path . --export-release Windows exportado/windows/AulasDoMDK.exe
test -s exportado/windows/AulasDoMDK.exe && test -s exportado/windows/AulasDoMDK.pck
cat > exportado/windows/LEIA.txt <<'T'
Aulas do MDK

Abra AulasDoMDK.exe. Deixe o .pck na mesma pasta.
O jogo se atualiza sozinho: ao abrir, confere se saiu versão nova e baixa. Não precisa baixar o zip de novo.
Ponha o jogo numa pasta sua, como Documentos (em Arquivos de Programas o Windows não deixa atualizar).
Para jogar com a turma: M abre o mapa, aba Ajustes, "Jogar com a turma".
Quem hospeda aperta Hospedar. Na mesma casa (mesmo roteador), a partida aparece sozinha para os outros, sem Radmin.
Se não aparecer, quem hospeda passa o IP (192.168.x.x), e os outros digitam e apertam Entrar.
Pela internet: todos entram na mesma sala do Radmin VPN e usam o IP do Radmin (26.x.x.x) de quem hospeda.
Na primeira vez, o Windows pergunta se deixa o jogo usar a rede: deixe (marque redes privadas e públicas).
Se alguém apertou Cancelar nessa pergunta: Painel de Controle, Firewall do Windows, "Permitir um aplicativo",
ache AulasDoMDK e marque privada e pública. Só quem hospeda precisa disso. A porta é a 7777 UDP.
T
python3 ferramentas/ficha.py dados/versao.json exportado/windows/AulasDoMDK.pck > exportado/versao.json
cat exportado/versao.json
( cd exportado && rm -f AulasDoMDK-windows.zip && python3 -m zipfile -c AulasDoMDK-windows.zip windows )
ls -la exportado/AulasDoMDK-windows.zip
