# O jogo

**De dia é zoeira, de madrugada é terror.** Uma cidade brasileira de mentira, no estilo dos jogos de 2004, com dez amigos jogáveis.

## História
O Souza sumiu. A última mensagem dele veio do colégio, de noite. Quem entra lá descobre que alguém liga e desliga as luzes, que o número 67 aparece em tudo e que os inspetores, altos e de cartola, não são gente. Cada pista leva a um lugar fechado da cidade: colégio, hospital velho, estação, cemitério e, no fim, o palanque da praça. O Souza está lá, no microfone, tomado pela própria regra. A turma precisa trazer ele de volta.

## Dia e noite
| Hora | O que muda |
|---|---|
| 5h às 18h | trânsito, gente na rua, missões da turma |
| 18h às 22h | postes acesos, rua mais vazia |
| 22h às 5h | quase sem carro e sem gente, neblina, inspetores caçam quem está a pé |

Um segundo de verdade é um minuto no jogo.

## Cidade
Seis por cinco quadras, 504 por 420 metros, e o Colégio MDK num terreno próprio ao norte da primeira rua: Mata do Cemitério, Dormitórios, Conjunto MDK, Vila Mandrake, Quadra da Vila, Praça do Palanque, Centro, Atacadão, Rua do Fliperama, Distrito Industrial, Morro, Baixada, Hospital Velho e Várzea. Para crescer, acrescente linhas ou letras em `dados/cidade.json`.

## Procurado
Tomar carro com gente dentro ou quase atropelar dá estrela. Com duas ou mais, vêm viaturas da Inspetoria. Fique longe delas e as estrelas caem.

## Personagens e poderes
| Quem | Poderes |
|---|---|
| Danilo | Hackear: apaga as luzes, abre porta trancada e cega os inspetores por 7 s<br>Feromônios: inspetores e gente da rua param de atacar por 10 s<br>Abandono: some por 8 s, mas falha 1 em cada 5 |
| Enzo | Cebola: enche o fôlego da turma<br>Giro: joga os inspetores longe<br>Ficar seco: corre muito e não leva dano por 8 s, depois fica sem fôlego |
| Jojo | Curar: cura a turma por perto<br>Abandono: igual ao do Danilo<br>Músculos: 10 s sem levar dano, quem encosta voa |
| Davi | Minis: os filhos distraem os inspetores e correm até o objetivo<br>Break: gira de cabeça e solta ondas de impacto<br>Calma aí, pow: zera o procurado na conversa |
| Alizum | Exorcizar: bane os inspetores por 1 min<br>Força maior: some e reaparece lá na frente<br>Bíblia: círculo onde inspetor não entra, 14 s |
| Kevin | Fusca: chama o fusca de fuga<br>Moto: chama a moto<br>Valhalla: a turma fica rápida e sem levar dano por 10 s |
| Dias | Asas de mosca: voa por 7 s e leva um amigo<br>Liga da Justiça: a aranha prende um inspetor por 12 s |
| Negueba | Rebolar: ele faz o passinho com a música dele, e inspetores e pedestres dançam<br>Bundada: avança, arromba porta e derruba quem estiver na frente<br>Inveja: a rua paga por uma foto |
| Mauro | Iogurte gelado: congela os inspetores por 12 s<br>Controle: joga com um inspetor por 30 s<br>Prancha: surfa em qualquer chão por 14 s |
| Souza | Loucura: a cidade alucina e os inspetores se perdem<br>Espantar: grita e todo mundo corre<br>Aura de fome: suga a energia de quem persegue |

Teclas Q, R e V, na ordem da tabela. Alcance, duração, recarga e fala estão em `dados/poderes.json`. A pé apenas. Quem ataca alguém protegido é jogado longe, e inspetor não alcança quem voa. A viatura também perde de vista quem sumiu.

Abrir porta trancada (Hackear e Bundada) espera a primeira porta trancada do jogo, na etapa 5.

## História em capítulos
O prólogo e o capítulo 1 estão no jogo. Os dados ficam em `dados/capitulos.json`; quem põe no mundo é `scripts/nucleo/historia.gd`.

| Parte | Missões, nesta ordem | Protagonista |
|---|---|---|
| Prólogo: Era 15 | Dia de rolê, A primeira noite | Danilo |
| Capítulo 1: Seco | Bolo de cebola, Camarote, Sede, A secagem | Enzo |

- **Regra da noite:** às 22h o alto-falante lê uma regra. Quem quebra chama os inspetores; toda regra tem uma brecha.
- **Em grupo:** o capítulo, a sede, a regra e as mortes são da partida inteira. Vale o progresso de quem hospeda, e quem visita recebe o seu de volta ao sair.
- **Souza:** some só dentro das missões dos capítulos. Na cidade livre continua jogável.
- **Sangue:** dá para diminuir em Ajustes.

## Missões
Prontas: A primeira noite, Cadê meu capacete?, Bolo de cebola, Regra 67.

Também prontas, cada uma começando num lugar só dela:

| Missão | Dono | O que se faz |
|---|---|---|
| O procedimento | Negueba | quatro passos a pé: ir, olhar para os dois lados, andar agachado, voltar |
| Jantar da Liga da Justiça | Dias | pegar cinco pernilongos que voam na mata |
| Roda de break | Davi | acertar a direção no tempo, 10 de 14 |
| Plantão do Jojo | Jojo | buscar três pacientes de carro, um de cada vez |
| Força maior | Alizum | de madrugada, derrubar três inspetores do jeito que der |
| Conquista secreta | Mauro | achar oito cartuchos; o texto só diz o bairro do mais perto |
| Caiu o sistema | Danilo | religar quatro terminais |
| Bom dia especial | Kevin | entregar cinco buquês |
| Rolê do MDK | a turma | quatro no mesmo carro: fliperama, foto no lago, colégio |

As falas são rascunho, inspiradas no jeito de cada um. A turma aprova antes de o jogo ser mostrado para fora.
