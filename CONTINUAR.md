# Continuar daqui

Escrito em 31/12/2026. Leia antes `CLAUDE.md`, `docs/ETAPAS.md` e `docs/PLANO.md`.

## Branch
**`claude/mundo-novo-ensaio`** tem tudo: a `claude/mundo-novo` e, por cima dela, as frentes de trânsito, água e interiores. Trabalhe nela.
- `claude/mundo-novo` é a última versão antes da junção. Nela a parte `carros` do robô está quebrada (chamada antiga de `_abrir_cidade`); o conserto está no ensaio.
- `main` não muda sem o Danilo mandar. Sem pull request.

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
1. Olhar as falhas instáveis da tabela.
2. Tirar fotos da versão junta e olhar. As que existem são de cada frente separada.
3. Juntar em `claude/mundo-novo`.
4. Atualizar `docs/ETAPAS.md`, `docs/PLANO.md`, `CLAUDE.md` (partes `agua` e `interiores`) e o diário com a rodada D.
5. Resto do acabamento: postes, vitrines, luz da noite, orla.
6. Etapa 5, a história de terror. Depois a etapa 6 e, por último, o multiplayer.

## Esperando o Danilo
Nada disto trava o trabalho: jogar e medir a fluidez no PC (F3), aprovar as falas, os preços das armas e os nomes das cidades. Vozes só com autorização de cada pessoa, porque custam dinheiro.
