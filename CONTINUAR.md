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

## Próximo passo
1. Etapa 6 está pronta (rampas, academia, Boné e Cia, autopeças com nitro, acabamento de letreiros e janelas, roda de rádio, carro no meio-fio). Falta o Danilo jogar e dizer o que acha. Depois, o multiplayer.
2. Olhar as falhas instáveis da tabela.
3. Vozes só no fim, a pedido do Danilo, e com autorização de cada pessoa.

A etapa 5 (história de terror) ficou pronta em 31/12: quatro missões em ordem (hospital velho, estação velha, cripta, palanque), alucinação nos lugares do terror e o Souza preso até o palanque. Veja o diário do dia.

## Esperando o Danilo
Nada disto trava o trabalho: jogar e medir a fluidez no PC (F3), aprovar as falas (inclusive as da história de terror), os preços das armas e os nomes das cidades. Vozes só com autorização de cada pessoa, porque custam dinheiro.
