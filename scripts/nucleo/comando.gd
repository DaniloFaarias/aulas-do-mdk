class_name Comando
extends RefCounted
## O que um jogador quer fazer neste instante.
## O personagem só obedece a um Comando: ele nunca lê o teclado.
## Assim o mesmo personagem serve para jogador local, robô de teste e, depois, rede.

var mover := Vector2.ZERO  ## x = direita, y = frente
var olhar := 0.0           ## direção da câmera, em radianos
var correr := false
var agachar := false
var usar := false
var pular := false         ## estes três valem por um toque: quem obedece apaga
var golpear := false
var esquivar := false
var poder := -1             ## 0, 1 ou 2: qual dos poderes usar; também vale por um toque
var freio_mao := false     ## só vale para quem dirige
