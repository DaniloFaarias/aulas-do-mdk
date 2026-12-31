# Imagens de conceito

Aprovadas pelo Danilo em 31/12/2026. Mostram para onde o visual vai; não são fotos do jogo. Foram feitas no Blender, com luz melhor do que a do navegador. Os bonecos são os nossos, sem mudança.

| Imagem | O que vale dela |
|---|---|
| `mapa.jpg` | região inteira: contorno, estradas, três cidades (o desenho borrado foi recusado; use só a geografia) |
| `tela_mapa.jpg` | tela do mapa e radar: nítidos, com zoom, rota, ícones e polícia |
| `aerea.jpg` | proporção entre cidade, baía, ponte e serra |
| `quebrada.jpg` | **clima principal da cidade**: casa baixa com laje, avenida larga, viaduto, muro pichado, posto, palmeira alta, céu alaranjado |
| `rua.jpg`, `praia.jpg`, `serra.jpg` | centro, orla e estrada; o Danilo gostou, mas achou pouco San Andreas: menos prédio alto, mais quebrada |
| `carros.jpg` | carros com cara de carro |
| `loja.jpg` | loja de armas por dentro |
| `campus.jpg`, `saguao.jpg`, `patio.jpg` | colégio interno antigo, outono, saguão de madeira, zoeira no pátio |

`cena/` tem os scripts. Medidas, cores e peças de lá servem de base para o jogo: `geo.py` é a geografia da região em metros, `pecas.py` a casa de laje, `colegio.py` os prédios do colégio, `saguao.py` o interior. Os caminhos apontam para uma pasta temporária que não existe mais; para renderizar de novo, baixe os modelos do `docs/PLANO.md` e troque os caminhos no começo de `base.py`.
