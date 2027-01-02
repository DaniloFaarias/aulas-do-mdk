# Trailer

`diretor.gd` abre o jogo de verdade, arruma cada cena e move a câmera sempre do mesmo jeito, sem HUD. Cada plano é uma função `_p_<nome>()`.

- **Fotos:** `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 res://trailer/diretor.tscn -- fotos turma jetpack`. Saem em `testes/fotos/trailer_*.png`, fora do Git. Até quatro processos ao mesmo tempo, um ou dois planos em cada.
- **Filme:** o mesmo comando com `--write-movie <arquivo>.avi`, um plano só e sem `fotos`. O console diz em que quadro o plano começa e acaba, para cortar a preparação. Ainda não testado.
- **Planos:** turma, passinho, break, minis, salto, jetpack, aviao, palanque, corredor, inspetor, loucura.

O plano de cenas e os textos ficam fora daqui: citam o roteiro do Danilo, e o repositório é público. Os vídeos também não entram.
