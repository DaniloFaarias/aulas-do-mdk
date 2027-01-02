# Trailer

`diretor.gd` abre o jogo de verdade, arruma cada cena e move a câmera sempre do mesmo jeito, sem HUD. Cada plano é uma função `_p_<nome>()`.

- **Fotos:** `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 res://trailer/diretor.tscn -- fotos turma jetpack`. Saem em `testes/fotos/trailer_*.png`, fora do Git. Até quatro processos ao mesmo tempo, um ou dois planos em cada.
- **Filme:** o mesmo comando em 1920x1080, com `saida=<pasta>` no lugar de `fotos`: sai um JPG por quadro, 30 por segundo, em `<pasta>/<plano>/`. O `--write-movie` do Godot travou aqui com a janela sem desenhar, por isso não é usado.
- **Rapidez sem placa de vídeo:** `SEM_MSAA=1 SOMBRA=1 LP_NUM_THREADS=1`, com quatro processos ao mesmo tempo. Dá uns 120 quadros por minuto; sem isso, menos de 15.
- **Planos com a câmera do diretor:** turma, passinho, break, minis, salto, jetpack, aviao, galera, praca_vazia, palanque, corredor, inspetor, fuga, souza, loucura.
- **Planos jogando, com HUD:** perseguicao, asas, prancha, escola.
- **Planos de cinema, com rosto de perto e luz própria:** celular, kevin1, kevin2, jojo1, jojo2, enzo1, enzo2, enzo3, negueba1, negueba2, danilo2, grupo, apaga, ceu, cerco, estrada, hospital, cripta, silhueta.

O plano de cenas e os textos ficam fora daqui: citam o roteiro do Danilo, e o repositório é público. Os vídeos também não entram.
