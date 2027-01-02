# Continuar daqui

Escrito em 31/12/2026. Leia antes `CLAUDE.md`, `docs/ETAPAS.md` e `docs/PLANO.md`.

## Branch
**`claude/mundo-novo`** tem tudo desde 31/12/2026 à noite: o ensaio (trânsito, água, interiores e o polimento) foi juntado nela. Trabalhe nela.
- `main` não muda sem o Danilo mandar. Sem pull request. Em 01/01/2027 ele mandou: a `main` passou a ser a versão do mundo novo (igual a `claude/mundo-novo`), para a página do jogo publicar a partir dela.

## Como abrir e testar
- Nuvem: `bash ferramentas/nuvem.sh` baixa o Godot 4.8 e importa o projeto. No PC: abrir no Godot 4.8 e apertar F5.
- O F5 abre a região grande. A cidade antiga, em grade, abre com `-- grade`.
- Robô, 4 partes ao mesmo tempo: `NP=4 bash ferramentas/robo.sh "$PWD" /tmp/robo quebrada "transito 1de7" "grade transito"`.
- Partes que se dividem: `cenas` e `missoes` (`1de4`), `agua` (`1de3`), `interiores` (`1de6`), `transito` (`1de7`).

## O que foi feito
- **Rodadas A e B:** base em pedaços, colégio, 15 carros, mapa e radar.
- **Acabamento, primeira leva:** texturas, quinas, árvores, capim, calçada e janelas.
- **Rodada C:** região de 2,4 por 1,8 km, quebrada e centro, armas e loja, trânsito e gente nas ruas curvas, com loja por horário e ponto de ônibus. As doze missões, as cenas, os poderes e o colégio funcionam nela.
- **Rodada D, só no ensaio:**
  - Nado, mergulho, barcos, trem com cancela, carro que afunda, gaivotas e peixes.
  - Por dentro: oficina, padaria, boteco, mercado, atacadão, fliperama, lan house, hospital e casa da turma.
  - Hospital velho, estação velha e cripta por dentro, já prontos para a história de terror.
  - Rádio nos carros, com doze músicas CC0.

## Testes que ainda falham
Consertados em 31/12 à tarde (ver o diário): esquina pela calçada, carro que prende na volta, mato no asfalto e curvas da cidade antiga. Todas as partes passaram, cada uma rodada em separado.

Ainda instáveis:
| Rodar | Conferência | O que se sabe |
|---|---|---|
| `grade transito` | ninguém sai da pista nas curvas | Passou 3 de 4. O que sobra é carro lento parado na contramão perto do cruzamento, com a linha já na faixa dele. |
| `grade transito` | a madrugada é vazia | Falhou 1 vez em 10. |
| `interiores 2de6` | Estação velha: chega na pista andando | Às vezes o caminho do túnel termina antes da pista, em (516; -305,7). Parece depender da hora em que o caminho é montado. |
| `interiores` em paralelo | o arquivo lembra do carro | Quatro partes juntas dividem o mesmo arquivo salvo. Rode interiores em separado. |

Não remova nem afrouxe conferência sem o Danilo aprovar.

## Passagem para a nuvem (01/01/2027, 20h)
O Danilo voltou a trabalhar na sessão do Claude Code na nuvem. Tudo abaixo está na branch **`claude/mundo-novo`** (a `main` e a `claude/mundo-novo-ensaio` ficaram no commit `3d6670e`, antes da junção dos ajudantes).

### Feito em 01/01 (ver `docs/diario/2027-01-01.md`)
- Multiplayer, primeira leva (`scripts/nucleo/rede.gd`, parte `rede`): hospedar/entrar pelo IP no mapa, aba Ajustes; bonecos e carros remotos; missão de todos; soco e tiro entre computadores; a turma usa Radmin VPN (o IP 26.x aparece na tela).
- Jogos salvos como no GTA (4 espaços, parte `salvos`).
- Controle de videogame (parte `controle`), mapeamento próprio.
- Zip para Windows: workflow `.github/workflows/windows.yml` publica em Releases, tag `windows-ultima`. O pacote leva os arquivos crus (`ferramentas/confere_pacote.py` confere).
- Página web com modo leve e linhas de execução (parada, a pedido do Danilo).
- Juntados nesta branch, sem o robô inteiro rodado depois da junção:
  - `claude/ajuste-voo`: helicóptero, teco-teco e mochila a jato (parte `voo`, passou no ajudante).
  - `claude/ajuste-sons`: buzina de verdade, passos por chão, soco, porta, ronco, ambiente (parte `sons`, passou no ajudante).
  - `claude/ajuste-frota`: dez carros novos em `assets/carros/fonte/novos.py` (parte `frota`). **Pela metade:** o ajudante parou no limite de uso; conferir com o robô.
  - `claude/ajuste-gente`: gente da rua variada (`scripts/mundo/gente_visual.gd`, parte `gente_variada`). **Pela metade:** o robô dela estava sendo ajustado quando o ajudante parou.

### Testes
- Rode primeiro: `NP=4 bash ferramentas/robo.sh "$PWD" /tmp/robo pista nova voo sons frota gente_variada controle salvos carros mapa`, e depois as sete de `transito`, `peso`, `rua` e `quebrada` (a gente variada pode pesar).
- `rede` falha às vezes sob carga (o segundo jogo anda reto e bate na parede; ver diário). Não rode `rede` e `junto` ao mesmo tempo (porta 7777).
- Continuam instáveis os da tabela acima.

### Trabalho dividido em chats (02/01/2027)
O Danilo dividiu o trabalho para um chat não segurar o outro. Cada um tem o seu ramo, tirado de `claude/mundo-novo`.

| Chat | Ramo | Faz | Mexe em |
|---|---|---|---|
| Jogo | `claude/mundo-novo` | itens 3 a 7 da fila e o release | `scripts/`, `dados/`, `testes/` |
| Falas e sons | `claude/audio` | itens 8 e 9: legenda, dublagem e troca dos sons | `assets/sons/`, `assets/vozes/`, `dados/falas.json`, `scripts/nucleo/sons*.gd` |
| Trailer | `claude/trailer` | roteiro de cenas, gravação dentro do jogo e montagem | `trailer/` |
| História | `claude/historia` | item 10: prólogo e capítulo 1 | `dados/missoes.json`, `dados/cutscenes.json`, `dados/capitulos.json`, passos |

- Para juntar: trazer o `claude/mundo-novo` mais novo para o seu ramo, rodar as partes do robô do que mudou e só então enviar para `claude/mundo-novo`, em pedaços pequenos. Nunca forçar o envio.
- Precisou mexer no que é de outro chat: mudança pequena, e anotar no diário.
- Cada chat escreve o próprio diário: `docs/diario/AAAA-MM-DD-<chat>.md`.
- O roteiro da história é do Danilo e **não entra no repositório**, que é público: nem o texto, nem o final. Ele passa por fora.
- **O release é a beta que o pessoal testa.** O que o jogo já tem fica, e mapa, mecânicas e melhorias continuam saindo. Da história nova, **o prólogo e o capítulo 1 entram na beta**. Do capítulo 2 em diante só o Danilo vê, com senha: nada deles em nenhum ramo, commit ou diário daqui, nem pista que conte o que vem depois.
- **História em grupo:** joga-se sozinho ou com a turma. O capítulo é de todos: o que acontece nele afeta todo mundo que está na partida, e o progresso é o de quem hospeda.
- O Souza fica jogável na cidade livre e some só dentro da história.

### História: como está (02/01/2027)
- Prontos no ramo `claude/historia`: a base, o prólogo e o capítulo 1, jogáveis sozinho e em grupo. Parte do robô: `capitulos`; a de dois jogadores está em `junto`.
- A turma aprovou, e o Danilo mandou juntar na beta em 02/01. O capítulo 2 espera ele jogar e dizer o que achou.
- Falas: cutscene em `dados/cutscenes.json`; dentro do jogo em `dados/capitulos.json`, `conversas`, com `quem` e `fala`. `Partida.disse(id, quem)` avisa cada uma. Quando `claude/audio` entrar, rodar `ferramentas/falas.py` e fazer `Historia` ler o id por `Falas`. O campo `musica` já diz o clima das cenas.
- Terreno novo na região: `assets/predios/fonte/emenda.py <reserva>` encaixa sem trocar as casas de lugar.
- `junto`, rodada sozinha, também falha na versão sem a história em "os carros são os mesmos" e "os carros estacionados".

### Fila do Danilo, nesta ordem
1. ~~Atualização automática~~: feita em 01/01 à noite. Falta ver a primeira troca num Windows de verdade.
2. ~~Bugs~~: tiro lançando o carro e IP da rede de casa, corrigidos. Com diálogo o carro não voou em nenhum teste: perguntar ao Danilo em qual missão. Falta testar a rede de casa em dois computadores.
3. ~~Mundo igual no multiplayer~~: quem hospeda é o dono do mundo (`rede_mundo.gd`, parte `junto`). Testado com dois jogos no mesmo computador; falta em dois computadores. O que ainda é de cada um está em `docs/ETAPAS.md`, item 7.
- **Para a próxima versão:** boneco da turma que desmonta em peças ao cair sem vida, com animação e som (`docs/DEPOIS.md`).
4. (feito em 02/01, na beta) **Controle igual ao GTA 5**, cobrindo tudo, e o HUD trocando as teclas pelos botões do controle quando ele é usado.
5. (feito em 02/01, na beta) **Códigos como no San Andreas**, digitados no jogo. O Souza já joga desde o começo (02/01); quando o jogo estiver completo, ele volta a sumir por períodos (`"sumido"` em `dados/personagens.json`).
6. (feito em 02/01, na beta) **Jocar**, o carro secreto do Jojo: esportivo blindado preto fosco, rodas grandes de terreno, para-choque de impulsão com ganchos cobre, luzes laranja; espinhos nas rodas, canhão no teto que solta band-aid gigante e trava o carro atingido, turbo curto com tanque de oxigênio hospitalar, garagem atrás do hospital liberada por código. Nada do Batman (nome, morcego, desenho).
7. (feito em 02/01, na beta) **Fliperama com minijogos originais** no estilo retrô, com a turma (sem emulador nem jogo de outras empresas).
8. **Vozes pelo ElevenLabs:** vozes prontas, sem clonar a voz de ninguém, cuidando para não soar artificial; passar a contagem de caracteres antes de gerar. Nunca pôr a chave da API no chat nem no repositório.
9. **Sons do jogo** (carro, passos e o resto), junto com a dublagem: o Danilo achou muito ruins. Quase todos são feitos por código (`SonsFeitos`); trocar por gravação de verdade. CC0 já achados no OpenGameArt, ainda não baixados nem ouvidos: `racing-car-engine-sound-loops`, `car-engine-start-01`, `cardoorsfx`, `fantozzis-footsteps-grasssand-stone`, `footsteps-0`, `37-hitspunches`, `swishes-sound-pack`, `crash-collision`, `high-traffic-road-sounds`, `crickets-ambient-noise-loopable`.
10. **Ampliar a história** (pedido em 02/01): o Danilo já escreveu o roteiro. Prólogo e capítulo 1 primeiro.
- Nos avisos, não mandar o link do zip toda vez: só dizer que o release novo foi publicado.

## Próximo passo
1. Etapa 6 está pronta (rampas, academia, Boné e Cia, autopeças com nitro, acabamento de letreiros e janelas, roda de rádio, carro no meio-fio). Falta o Danilo jogar e dizer o que acha. Depois, o multiplayer.
2. Olhar as falhas instáveis da tabela.
3. Vozes só no fim, a pedido do Danilo, e com autorização de cada pessoa.

A etapa 5 (história de terror) ficou pronta em 31/12: quatro missões em ordem (hospital velho, estação velha, cripta, palanque), alucinação nos lugares do terror e o Souza preso até o palanque. Veja o diário do dia.

## Esperando o Danilo
Nada disto trava o trabalho: jogar e medir a fluidez no PC (F3), aprovar as falas (inclusive as da história de terror), os preços das armas e os nomes das cidades. Vozes só com autorização de cada pessoa, porque custam dinheiro.
