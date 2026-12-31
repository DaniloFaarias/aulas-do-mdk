# Plano do jogo novo

Aprovado pelo Danilo em 31/12/2026, depois de ver as imagens de `docs/conceito/`. Leia junto com `JOGO.md` e `ETAPAS.md`.

## O que foi decidido
- O jogo está "quadradão". O mundo muda antes da história de terror.
- Região de uns 2,4 por 1,8 km no lugar da grade de 504 por 420 m, com três lugares: **Cidade Mandrake**, **Vila da Cebola** (interior, com hospital velho, cemitério, estação e represa) e **Cidade Nova** (porto, orla, Atacadão). Estrada, ponte e trem ligam tudo. Os nomes são sugestão.
- Clima de San Andreas na quebrada brasileira, e clima de colégio interno antigo no Colégio MDK.
- Carros com cara de carro. Interiores de verdade. Loja de armas.
- Armas de zoeira no colégio: estilingue, bombinha, bomba de fedor, bolinha de gude, ovo, taco, extintor. Armas de fogo na cidade. Arma de fogo não entra no colégio: o inspetor toma no portão (confirmado pelo Danilo em 31/12/2026).
- Física e sensação chegam perto pelo nosso ajuste: carro que balança, derrapa e capota, salto, escalada, nado e mapa que carrega andando.

## O que não muda
- Bonecos aprovados não se refazem.
- Bully e San Andreas são inspiração de clima e de tipo de lugar. Planta, prédios, nomes, código e arquivos deles não entram, com o repositório público ou privado.
- Arquivo de fora só com licença livre conferida e anotada em `assets/CREDITOS.md`.
- O robô inteiro passa antes de juntar qualquer coisa. Nenhuma conferência é removida ou afrouxada.

## Como dividir entre agentes
Um chat coordena. Cada frente é um agente na sua própria cópia (worktree) e branch, e só mexe nos arquivos da sua linha. No máximo três ao mesmo tempo, para dar para testar.

Arquivos que **só o coordenador** edita: `jogo.gd`, `partida.gd`, `passos.gd`, `testes/robo.gd`, `CLAUDE.md`, `docs/ETAPAS.md`, `project.godot`, `assets/CREDITOS.md`. A frente que precisa de algo neles descreve a mudança no relatório, com as linhas de crédito prontas. Cada frente escreve seus testes num arquivo só dela em `testes/`, e o coordenador liga no robô.

### Rodada A: a base (um chat só, sem agentes)
Tudo depende disto, então não se divide.
- `testes/robo.gd` aceita partes em arquivos separados.
- `dados/regiao.json`: terreno, estradas como linhas curvas, lugares e âncoras com nome.
- O mundo carrega em pedaços perto de **cada** jogador e solta os de longe. Hoje tudo nasce de uma vez.
- Missões, pontos e nascimento passam a usar âncoras com nome, e não quadra e fileira. A cidade atual continua jogável até a nova ficar pronta.
- Mostra a fluidez (quadros por segundo) na tela com uma tecla, e define a meta com o Danilo no PC dele.

#### Como a base ficou (31/12/2026)
- **Região:** `dados/regiao.json` sai de `ferramentas/regiao.py`, que lê a geografia aprovada. `Regiao` responde altura, estrada mais perto, lugar e âncora. O ponto (374, 968) da região é o (0, 0) do jogo: assim o portão do colégio é o mesmo nos dois, e a cidade nova nasce por cima da atual. Ainda não há cenário da região, só os dados.
- **Pedaços:** `Pedacos.registrar(nome, área, função)`. A função monta um `Node3D` fora da linha principal, então só pode ler o que é dos outros e não pode criar material novo. Quem precisa do chão antes de chegar chama `garantir()`.
- **Planta:** o mapa, as vagas, os postes e as âncoras existem desde o começo; só o que se vê e se toca carrega.
- **Âncoras:** `cidade.pontos["nome"]`, em metros do mundo. As da cidade estão em `dados/cidade.json` e as do colégio em `dados/colegio.json`. Missão, cena e nascimento só usam o nome.
- **Colégio:** saiu da quadra de 84 m e foi para um terreno próprio de 200 por 157 m ao norte da primeira rua, no lugar em que ele fica na região. O resto do jogo só usa `pontos`, `terreno`, `dentro()`, `ronda()` e `_energia()`. No lugar antigo há uma quadra de esportes.
- **Rotas:** `cidade.rotas.caminho(de, ate)` devolve o caminho pelas ruas.
- **Robô:** cada arquivo de `testes/partes/` é uma parte e estende `ParteRobo`. É só criar o arquivo.
- **Fluidez:** F3.

### Rodada B: três frentes juntas
| Frente | Faz | Arquivos |
|---|---|---|
| Colégio | campus, saguão, duas salas, diretoria, refeitório, dormitório; porta que abre; portão que fecha de noite | `scripts/mundo/colegio*`, `dados/colegio.json`, `assets/colegio/` |
| Carros | troca dos modelos, roda que gira e esterça, capotar, faróis | `scripts/mundo/carro*`, `dados/carros.json`, `assets/carros/` |
| Mapa e radar | tela nítida com zoom, rota, ícones e polícia; radar que gira | `scripts/interface/` |

O Danilo joga o colégio e aprova antes da rodada C.

#### O que a rodada B deixou para as próximas
- **Usar com E:** qualquer nó no grupo `usaveis`, com `alcance`, `dica(quem)` e `usar(quem)`. Porta, portão e carro capotado já são assim.
- **Colégio:** `colegio_fora.gd`, `colegio_dentro.gd`, `colegio_porta.gd`, `colegio_portao.gd` e `colegio_aluno.gd`. Cada cômodo tem a sua camada de luz, por isso as luzes de um não pesam no outro.
- **Mapa:** `DesenhoMapa.estrada()` aceita qualquer polilinha, então as estradas curvas da região já podem entrar.
- **Carros:** os modelos saem de `assets/carros/fonte/`. `Carro.noite` acende faróis do trânsito.
- **Peso:** parede grande feita com `Construtor.caixa` esconde sozinha o que está atrás. A parte `peso` do robô, com janela, reprova lugar com 1.500 desenhos por quadro ou mais.
- **Malha só nasce na linha principal.** Montar pedaço em outra linha criando malha derrubava o jogo às vezes; `Construtor.depois` guarda o que falta fazer.

### Rodada de acabamento (antes da C, pedida pelo Danilo depois de jogar a B)
Primeira leva feita em 31/12/2026: texturas com relevo, quinas, árvores, capim, calçada e janelas. O PC dele é um Ryzen 5700X com RTX 4060, então o alvo de detalhe subiu. O modo gráfico continua `gl_compatibility`: o avançado foi comparado e lava os bonecos sem ganho que pague refazer a luz.
Falta: postes, semáforos e orelhões, morros do horizonte, água, interior das vitrines e luz da noite.
Peça pronta vem antes de peça desenhada por código: Poly Haven e OpenGameArt. O itch.io recusa robô; de lá, só o que o Danilo baixar e mandar.

#### A base da rodada C (31/12/2026)
- **Região jogável:** `CidadeNova` (em `scripts/mundo/cidade_nova/`) responde às mesmas perguntas que `Cidade`. Abre com `-- nova`; a cidade em grade segue como padrão até as missões mudarem de lugar. As duas ocupam o mesmo pedaço do mundo.
- **Dados:** `ferramentas/regiao.py` agora liga as ruas em cruzamentos, corta lotes de frente para a rua e grava o terreno em `dados/regiao_altura.bin` (5 em 5 m, já na altura do jogo; o mar fica em -7).
- **Ruas:** `cidade.ruas` é o grafo que serve para as duas cidades: `ponto()`, `direcao()`, `perto()`, `proximos()`, `aberto()`.
- **Lugares:** `dados/cidade_nova.json`. Âncora que falta cai na calçada mais perto de onde ficava.

### Rodada C: três frentes juntas
| Frente | Faz | Arquivos |
|---|---|---|
| Quebrada e centro | terreno, casas de laje, viaduto, canal, posto, comércio | `scripts/mundo/cidade_nova/`, `assets/predios/` |
| Armas e loja | loja por dentro, compra, mira, munição, itens de zoeira, reação da rua e da polícia | `scripts/armas/`, `dados/armas.json`, `assets/armas/` |
| Trânsito e gente | trânsito nas estradas curvas, gente com rotina, loja que abre e fecha | `scripts/mundo/transito.gd`, `scripts/mundo/gente.gd` |

### Rodada D: o resto da região
Orla e ponte, Vila da Cebola, serra, Cidade Nova, trem, nado, mais interiores, oficina, padaria e rádio. As doze missões mudam para os lugares novos, uma a uma, com o robô.

### Rodada E: terror, vozes e multiplayer
A história de terror usa o colégio e a vila. Multiplayer fica por último.

## Esperando o Danilo
- A turma aprovar as falas.
- Vozes: escolher o serviço pago e ter a autorização de cada um para **clonar** a voz. Primeiro só a cena da escola, ele ouve, depois o resto. Gravação e chave nunca entram no repositório nem no chat.
- Confirmar os nomes das cidades.

## Modelos usados nas imagens
Páginas abertas e licença CC0 conferida em 31/12/2026. Nenhum está no jogo ainda.

| O quê | Página no OpenGameArt | Cuidado |
|---|---|---|
| Carros (GGBot) | https://opengameart.org/content/psx-style-cars | apagar da textura os emblemas parecidos com marca real, como nos carros 01, 03 e 04 |
| Casas | https://opengameart.org/content/family-house-collection | texturas grandes, reduzir |
| Prédios | https://opengameart.org/content/buildings-pack-2 e https://opengameart.org/content/buildings-pack-4 | algumas fachadas têm letreiro de loja real: cobrir ou não usar |
| Palmeiras | https://opengameart.org/content/free-palm-treez-v3 | reduzir texturas |
| Árvores | https://opengameart.org/content/tree-5 e https://opengameart.org/content/ps1-trees | |
| Armas (Quaternius) | https://opengameart.org/content/low-poly-guns-pack | |
| Taco e caixa | https://opengameart.org/content/old-wooden-baseball-bat e https://opengameart.org/content/weapon-box-pack | |

Texturas de asfalto, parede, janela e poste vieram do mesmo site, mas a página de cada uma não foi anotada: procure e confira a licença de novo antes de usar.

## Pendências conhecidas
- A fluidez nunca foi medida com placa de vídeo.
- Uma vez, em umas vinte rodadas, o robô não chegou ao disjuntor em 40 s. Causa não achada.
- O tempo do Plantão do Jojo é estimado; falta alguém jogar o caminho inteiro.

## Repositório fechado, sem página
Decidido pelo Danilo em 31/12/2026: o repositório fica privado e o jogo não depende mais da página na internet.
- O agente testa na nuvem: o robô inteiro e as fotos, em toda entrega. A publicação da página só roda se alguém mandar.
- O Danilo joga no PC, abrindo o projeto no Godot 4.8 depois de baixar a branch. A nuvem não tem placa de vídeo, então a sensação e a fluidez só ele confere.
- O alvo principal passa a ser o PC. O renderizador continua `gl_compatibility` até a fluidez ser medida; trocar é decisão grande, pergunte antes.
