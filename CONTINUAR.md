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
| Rodar | Conferência | O que se sabe |
|---|---|---|
| `quebrada` | dá para dobrar a esquina pela calçada | O jogador para em (211,9; 70,1), com uma pessoa parada (`gente_2`) a 1,3 m, em (212,3; 68,9). Falta ver por que ela fica ali e se é ela que prende. |
| `quebrada` | carro dá a volta na cidade sem prender | O carro para encostado num `CharacterBody3D` mais alto que ele (y 1,56). Já parou em (356; 309) e em (407; 58). Falta descobrir quem é. |
| `quebrada` | o mato não fura o asfalto | Dois pontos do trecho 5, perto de (996; -375): o terreno está de 15 a 55 cm acima da rua. Suspeita: `Agua.cavar`, em `scripts/mundo/agua.gd`, que mexe na altura em volta da represa. |
| `grade transito` | ninguém sai da pista nas curvas | Varia: 344, 235 e 114 medidas ruins em três rodadas, com limite perto de 190. São carros com física que abrem a curva a uns 8 m/s. Só na cidade antiga. |
| `grade transito` | a madrugada é vazia | Falhou uma vez em três. |

No ensaio, todas as outras partes passaram: `pista`, `carros`, `rua`, `mundo`, `nova`, `colegio`, `historia`, `mapa`, `armas`, `peso`, `poderes`, `cenas`, `missoes`, `agua`, `interiores`, `transito` na região, e `grade historia`, `grade mapa`, `grade missoes 1de4`. Depois dos últimos consertos só foram repetidas as partes afetadas, não o robô inteiro.

Não remova nem afrouxe conferência. Uma ideia para "ninguém passa no vermelho" foi deixada de fora por isso: contava só quem entrava no cruzamento.

## Próximo passo
1. Consertar as falhas da tabela e rodar o robô inteiro.
2. Tirar fotos da versão junta e olhar. As que existem são de cada frente separada.
3. Juntar em `claude/mundo-novo`.
4. Atualizar `docs/ETAPAS.md`, `docs/PLANO.md`, `CLAUDE.md` (partes `agua` e `interiores`) e o diário com a rodada D.
5. Resto do acabamento: postes, vitrines, luz da noite, orla.
6. Etapa 5, a história de terror. Depois a etapa 6 e, por último, o multiplayer.

## Esperando o Danilo
Nada disto trava o trabalho: jogar e medir a fluidez no PC (F3), aprovar as falas, os preços das armas e os nomes das cidades. Vozes só com autorização de cada pessoa, porque custam dinheiro.
