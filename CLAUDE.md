# Aulas do MDK

Jogo 3D de mundo aberto no estilo dos jogos de 2004, com terror de madrugada e a turma do MDK como elenco. Godot 4.8, GDScript, renderizador `gl_compatibility`. Responda e escreva comentários em português do Brasil.

## Antes de mexer
1. Leia `docs/JOGO.md` (o que é o jogo) e `docs/ETAPAS.md` (o que fazer agora). O plano do mundo novo e a divisão entre agentes estão em `docs/PLANO.md`.
2. Na nuvem, rode `bash ferramentas/nuvem.sh` para baixar o Godot e importar o projeto.

## Comandos
- Testar: `godot --headless --path . --fixed-fps 60 res://testes/robo.tscn` (o robô joga sozinho e sai com erro se algo quebrar)
- Partes do robô ao mesmo tempo, cada uma num processo: acrescente `-- pista`, `-- mundo`, `-- colegio`, `-- carros`, `-- mapa`, `-- rua`, `-- historia`, `-- cenas`, `-- poderes`, `-- missoes`, `-- armas`, `-- transito`, `-- quebrada`, `-- agua`, `-- interiores`, `-- terror`, `-- capitulos` (prólogo e capítulo 1), `-- saltos`, `-- roupas`, `-- autopecas`, `-- acabamento`, `-- meiofio`, `-- loucura`, `-- hud`, `-- sirene`, `-- rede`, `-- junto` (o mundo igual no multiplayer; usa a mesma porta de `rede`, não rode as duas ao mesmo tempo), `-- turma_rede` (carona, barcos, missão e Jocar em rede; a mesma porta), `-- salvos`, `-- controle`, `-- sons`, `-- falas`, `-- temas`, `-- voo`, `-- frota`, `-- gente_variada`, `-- atualiza`, `-- abertura`, `-- desmonte`, `-- codigos`, `-- jocar`, `-- fliperama`, `-- chuva`, `-- briga`, `-- bicos`, `-- dicas`, `-- fadinha`, `-- comeco`, `-- janela` ou `-- peso`. Cada arquivo de `testes/partes/` é uma parte. O mundo é a região grande; acrescente `grade` para rodar na cidade antiga (`-- grade transito`). `rua` e `mundo` abrem a antiga sozinhas. As partes que se dividem: `cenas` e `missoes` (`1de4`), `agua` (`1de3`), `interiores` (`1de6`) e `transito` (`1de7`). Com `ferramentas/robo.sh` cada parte tem a sua pasta de jogo salvo e todas rodam juntas; na mão, rode as de `interiores` uma de cada vez.
- Fotos: `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 60 res://testes/robo.tscn -- fotos`, salvas em `testes/fotos/`
- Depois de criar script ou arquivo novo: `godot --headless --import --path .`

## Regras
- **Não refaça os personagens.** Os modelos de `assets/bonecos/` já foram aprovados. O trabalho é no mundo, nas missões e na jogabilidade.
- Uma etapa por vez. A próxima só começa quando a atual dá para jogar. Ideia nova vai para `docs/DEPOIS.md`.
- Personagem e carro recebem um `Comando`. Nenhum deles lê o teclado. Só `jogador_local.gd` lê.
- Nada pode supor que existe um jogador só. O multiplayer vem depois.
- Fala com dono mora em `dados/falas.json` (quem, texto, áudio); cenas, missões e poderes guardam o id. Escreva o texto na cena e rode `python3 ferramentas/falas.py`.
- O estado da partida (missão, dinheiro, procurado) mora só em `Partida`.
- Mapa, carros, missões e personagens saem de `dados/*.json`. Mude o dado antes de mudar o código.
- Cidade, marcas e músicas são originais. Não copie nada de jogo comercial. Arquivo de fora, só com licença livre conferida e anotada em `assets/CREDITOS.md`.
- As falas são inspiradas no jeito de cada um. Não ponha no repositório a conversa do grupo, fotos nem assunto pessoal.
- O Danilo não quer ser consultado a cada alteração pequena: siga e conte no fim. Pergunte só em decisão grande, como gastar dinheiro, apagar trabalho ou mudar o rumo do jogo.
- Rode o robô antes de terminar. Se criar uma função nova, ponha uma conferência nele.
- No fim da tarefa, escreva `docs/diario/AAAA-MM-DD.md`: o que mudou, por quê e o que ficou faltando.
- No PC do Danilo, no fim de cada tarefa, atualize também o cérebro (Obsidian): a nota do projeto e a cópia do diário. Os caminhos estão em `CLAUDE.local.md`, que não vai para o Git; se ele não existir (na nuvem, por exemplo), pule este passo. A cópia vai sempre do projeto para o cérebro, nunca ao contrário, e o cofre nunca entra no repositório.

## Onde fica cada coisa
| Pasta | O que tem |
|---|---|
| `scripts/nucleo` | `jogo.gd` junta tudo, `partida.gd` guarda o estado, `passos.gd` põe na rua o que a missão pede, sons e teclas |
| `scripts/mundo` | cidade, quadras, colégio, céu, trânsito, gente e carros |
| `scripts/personagem` | personagem, câmera e teclado, inspetor, animação |
| `scripts/poderes` | um arquivo por personagem; `poderes.gd` cuida da recarga e do que dura |
| `scripts/interface` | radar, mapa, dinheiro e textos |
| `dados` | cidade, carros, missões, personagens e poderes |
| `docs/referencia` | código da versão do navegador, com as 12 missões e os 29 poderes |

Convenções do mundo: x é leste, z é sul, em metros. Uma quadra tem 84 m de rua a rua. Camada 1 é cenário, 2 é personagem, 8 é carro e 16 é miudeza da calçada (segura gente, não carro).
