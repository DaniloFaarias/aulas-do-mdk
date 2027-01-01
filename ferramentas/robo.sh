#!/bin/bash
# Roda partes do robô, várias ao mesmo tempo, cada uma com a sua pasta de jogo salvo: NP=4 bash ferramentas/robo.sh "$PWD" /tmp/robo "cenas 1de4" quebrada "grade mapa"
P=$1; O=$2; shift 2; mkdir -p $O; rm -f $O/_resumo.txt
printf '%s\n' "$@" | xargs -P ${NP:-4} -I{} bash -c 'n=$(echo "{}"|tr " " _); t=$SECONDS; mkdir -p '$O'/dados/$n; XDG_DATA_HOME='$O'/dados/$n timeout ${LIM:-600} godot --headless --path '$P' --fixed-fps 60 res://testes/robo.tscn -- {} > '$O'/$n.txt 2>&1; echo "{} saida=$? $((SECONDS-t))s" >> '$O'/_resumo.txt'
cat $O/_resumo.txt; for p in "$@"; do grep -HE "ERRO |SCRIPT ERROR" "$O/${p// /_}.txt" | sed 's/.*\///' | cut -c1-260 | sort | uniq -c; done; echo FIM
