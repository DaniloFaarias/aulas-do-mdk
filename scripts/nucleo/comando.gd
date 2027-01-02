class_name Comando
extends RefCounted
## O que um jogador quer fazer neste instante.
## O personagem só obedece a um Comando: ele nunca lê o teclado.
## Assim o mesmo personagem serve para jogador local, robô de teste e, depois, rede.

var mover := Vector2.ZERO  ## x = direita, y = frente
var olhar := 0.0           ## direção da câmera, em radianos
var inclinar := 0.0        ## para cima ou para baixo, em radianos: serve a quem mergulha
var correr := false
var agachar := false
var usar := false
var pular := false         ## estes três valem por um toque: quem obedece apaga
var golpear := false
var esquivar := false
var poder := -1             ## 0, 1 ou 2: qual dos poderes usar; também vale por um toque
var freio_mao := false     ## só vale para quem dirige
var arma := 0              ## 1 saca a próxima, -1 a anterior; vale por um toque
var sacar := ""            ## arma pedida pelo nome, ou "mao" para guardar; vale por um toque
var mirar := false
var atirar := false        ## o gatilho: usa o que estiver na mão
var recarregar := false    ## vale por um toque
var buzina := false        ## só para quem dirige: buzina enquanto estiver ligado
var nitro := false         ## só para quem dirige: solta uma carga de nitro; vale por um toque
var subir := 0.0           ## no helicóptero, no avião e na mochila a jato: 1 sobe (ou acelera), -1 desce (ou freia)
var jato := false          ## liga ou desliga a mochila a jato; vale por um toque
var alvo := Vector3.INF    ## ponto do mundo para onde se olha; sem ele, vale a direção de "olhar"

func parar() -> void:
	## Solta tudo que estava apertado: abriu um menu no meio de uma partida com a turma.
	mover = Vector2.ZERO
	subir = 0.0
	poder = -1
	arma = 0
	for nome in ["correr", "usar", "pular", "golpear", "esquivar", "freio_mao", "mirar", "atirar", "recarregar", "buzina", "nitro", "jato"]:
		set(nome, false)
