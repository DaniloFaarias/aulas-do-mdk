# Etapas

Uma por vez. Só passa para a próxima quando a atual estiver boa de jogar.

## 1. A cidade viva (feita, falta sentir no PC)
- [x] Mapa aberto com 30 quadras, radar e mapa grande
- [x] Nove veículos, trânsito com semáforo, carros estacionados
- [x] Pedestres, procurado e viaturas
- [x] Dia, noite e madrugada com inspetores
- [x] Turma que segue e entra no carro
- [x] Quatro missões
- [ ] Ajustar direção, câmera e velocidade depois de jogar de verdade
- [ ] Medir a fluidez no PC do Danilo

O Danilo jogou em 30/12/2026: a jogabilidade e a física ainda não estão como ele quer, e faltam cutscenes. Por isso, as rodadas 1B, 1C e 1D vêm antes dos poderes. Cada rodada é uma sessão na nuvem, numa branch própria, com o robô passando e fotos. O Danilo joga no fim e aprova antes da próxima.

## 1B. Carro com peso
Sensação desejada: a dos jogos de 2004, com carro pesado, que derrapa mas é fácil de controlar. Feita em 30/12/2026, os números estão no diário; falta sentir no PC.
- [x] Velocidade lateral e aderência: solta a traseira em curva forte e recupera sozinho
- [x] Freio de mão no Espaço, passando pelo `Comando`
- [x] Suspensão visível: afunda ao frear e acelerar, inclina na curva, acompanha rampa e meio-fio
- [x] Carro no ar cai com peso e pousa sem travar nem capotar à toa
- [x] Batida com resposta: os dois carros reagem conforme o peso, raspar na parede não gruda
- [x] Cada veículo com jeito próprio, com os números em `dados/carros.json`
- [x] Câmera do carro acompanha a derrapagem com suavidade
- [x] Trânsito e viaturas continuam funcionando
- [x] O robô mede: distância de frenagem, ângulo da derrapagem com e sem freio de mão, recuperação da reta, pouso e batida
- [x] O Danilo jogou no navegador e mandou seguir (31/12/2026)

### Rodada extra: som e carros (pedida pelo Danilo)
- [x] Modelos livres (CC0) em dez veículos; o Besouro e a moto continuam feitos por código
- [x] Três veículos novos: Táxi da Vila, Jipão e Trovão
- [x] Motor com marchas, pneu que canta, batida, motores da rua e sirene
- [x] O Danilo mandou seguir; volume se ajusta quando ele reclamar

## 1C. Personagem
- [x] Pulo, subir em obstáculo baixo, soco e esquiva
- [x] Arrancada, parada e virada com peso; animação mais suave, com os mesmos modelos
- [x] Câmera que não atravessa parede nem treme
- [x] O robô mede: altura do pulo, golpe que acerta, esquiva e câmera
- [x] O Danilo mandou seguir (31/12/2026)

## 1D. Cutscenes
- [x] Cenas descritas em `dados/cutscenes.json`: câmeras, posições, falas e tempo
- [x] Faixas pretas, legenda e tecla para pular; no fim, o controle volta para o jogador
- [x] Começo e fim de "A primeira noite"; depois, as outras três missões prontas
- [x] O robô confere que cada cena começa, termina, pode ser pulada e devolve o controle
- [ ] A turma aprovar as falas (antes de gerar as vozes)

### Rodada extra: visual e animação (pedida pelo Danilo)
- [x] 28 animações livres (Quaternius, CC0) convertidas para os mesmos bonecos
- [x] Cidade com fachadas, lojas, sacadas, grades, fiação, orelhão, árvores e objetos na calçada
- [x] Nuvens, sombra perto do chão, marca de pneu e fumaça
- [x] O robô confere poses, pé no chão, objetos, créditos e marcas
- [x] O Danilo mandou seguir (31/12/2026)

## 2. Poderes
Trazer os 29 poderes de `docs/referencia/poderes.js`. Um arquivo por personagem em `scripts/poderes/`, com teclas Q, R e V, e o tempo de recarga na tela.
- [x] Os 29 poderes, com os números em `dados/poderes.json`
- [x] Recarga e duração na tela; brilho, onda no chão e som em cada um
- [x] Funcionam para qualquer personagem, não só para o primeiro jogador
- [x] O robô usa os 29 e confere o efeito de cada um
- [x] Comparado com o protótipo do navegador: os 29 são os mesmos
- [ ] Abrir porta trancada com Hackear e Bundada, e passar voando com as Asas: junto da porta do hospital, na etapa 5
- [x] O Danilo mandou seguir (31/12/2026)

## 3. Missões da turma
Trazer as nove que faltam. Tipos de passo novos: buscar passageiro, derrubar inspetores e dança no ritmo.

- [x] Passos novos: buscar passageiro, derrubar inspetores e dança no ritmo
- [x] As nove missões, da abertura ao pagamento
- [x] Cena de começo e de fim em cada uma
- [x] O Danilo jogou e aprovou (31/12/2026)

## 4. Mundo novo (feita, falta o Danilo jogar)
O plano completo, com a divisão entre agentes, está em `docs/PLANO.md`; as imagens aprovadas, em `docs/conceito/`.
- [x] Rodada A: a base. Região em dados, mundo que carrega andando, âncoras com nome, robô em partes
- [ ] Medir a fluidez no PC do Danilo (F3 mostra os números) e combinar a meta
- [x] Rodada B: colégio por dentro e por fora, carros novos, mapa e radar (feita em 31/12/2026, falta o Danilo jogar)
- [ ] O Danilo jogar o colégio e aprovar
  - Jogou em 31/12/2026: está mais avançado, mas sem acabamento, com coisa muito quadrada e coisa muito redonda. Espera que melhore ao longo do desenvolvimento.
- [x] Rodada de acabamento: texturas, quinas, árvores, capim, calçada, janelas, postes, água, vitrines e luz da noite (conferido em fotos, 31/12/2026)
- [x] Rodada C
  - [x] Região grande jogável, com quebrada e centro; é o mundo que abre no F5
  - [x] Armas, loja, munição e o inspetor que toma arma de fogo no portão
  - [x] As doze missões, as cenas, os poderes e o colégio funcionam na região
  - [x] Trânsito e gente nas ruas curvas: o robô passa (31/12/2026)
- [x] Rodada D: orla, vila, serra, Cidade Nova, nado, barcos, trem, interiores, rádio e as missões nos lugares novos (31/12/2026)
- [x] Polimento depois de jogar: meio-fio que não se subia, inspetor invisível que barrava, ponto de ônibus repetido (31/12/2026)

## 5. História de terror (feita)
Hospital velho, estação e cemitério por dentro, uma pista em cada, alucinações e o final no palanque. A porta do hospital é trancada: Danilo hackeia, Negueba arromba, Dias entra voando. O Souza começa sumido e só é liberado no palanque. Quatro missões em ordem, com cenas de começo e fim; o robô joga tudo na parte `terror`. Falas são rascunho.

## 6. Mais San Andreas (feita)
Já vieram com a etapa 4: rádio nos carros com músicas livres, oficina que pinta o carro e zera o procurado, padaria que enche a vida da turma e mais interiores. Rampas de salto com prêmio vieram em 31/12 (quatro na região, parte `saltos` do robô). Em 01/01/2027 vieram helicóptero (heliponto do hospital), teco-teco (pista do aeroclube) e jetpack (no alto do Morro, com o J no mapa), parte `voo` do robô; falta o Danilo pilotar. Faltam outras lojas.

## 7. Multiplayer (começou em 01/01/2027)
Um jogador hospeda e os outros entram pelo IP, no mapa, aba de ajustes (ou `-- hospedar` e `-- entrar IP`). Primeira leva feita: cada um manda o próprio boneco 20 vezes por segundo (`scripts/nucleo/rede.gd`); os outros veem o boneco andando, com o nome em cima, e o carro que ele pegou andando; a hora do dia é a de quem hospeda. Parte `rede` do robô abre um segundo jogo e confere.
A missão é de todos (começo, passo, item e fim), e o procurado também; o dinheiro é de cada um. Soco e tiro acertam quem está noutro computador.
O mundo é um só, o de quem hospeda (`scripts/nucleo/rede_mundo.gd`, parte `junto`): trânsito, estacionados, viaturas, gente, inspetores, semáforos e trem. Carro largado fica na rua para qualquer um pegar, e menu aberto não para o mundo. Carona no carro do outro, barcos, aeronaves, inspetores, itens e vultos da missão e o Jocar também são os mesmos para todos (`scripts/nucleo/rede_turma.gd`, parte `turma_rede`). Falta ver em dois computadores de verdade.
