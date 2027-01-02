class_name Bicos
extends Node3D
## Trabalho fora das missões, como nos jogos de 2004: dirigindo o carro certo, a tecla de bico começa.
## Pega num lugar, leva a outro, com relógio; cada entrega seguida paga mais. Tudo sai de dados/bicos.json.

const PERTO := 9.0           ## a que distância do ponto o carro parado vale: do meio da avenida até a calçada dá 8
const FORA := 20.0           ## segundos fora do carro até perder o serviço
const MODELOS := 9           ## pessoas que podem chamar: gente_1 a gente_9

static var tabela := {}

signal entregou(n: int, pagou: int)
signal acabou(porque: String)

var jogo: Jogo
var atual := ""              ## qual bico; vazio é nenhum
var levando := false         ## já pegou a pessoa ou a carga
var alvo := Vector3.INF
var destino := ""
var tempo := 0.0
var feitas := 0              ## entregas seguidas
var ganho := 0               ## reais neste turno
var pessoa: Personagem
var _para := Vector3.INF
var _partida := Vector3.INF  ## onde pegou: a conta é por esta distância
var _fora := 0.0

static func carregar() -> Dictionary:
	if tabela.is_empty():
		tabela = JSON.parse_string(FileAccess.get_file_as_string("res://dados/bicos.json"))
		tabela.erase("_leia")
	return tabela

func _ready() -> void:
	carregar()

func do_carro(c: Carro) -> String:
	## Que bico se faz com este carro.
	if c and jogo.cidade is CidadeNova:
		for b: String in tabela:
			if c.tipo in tabela[b].carros:
				return b
	return ""

func oferta() -> String:
	## O bico que dá para começar agora, para a dica na tela.
	var c := jogo.jogador.carro
	if atual != "" or Partida.missao != "" or Partida.procurado > 0.0 or not c or c.motorista != jogo.jogador or c.capotado:
		return ""
	return do_carro(c)

func alternar() -> void:
	## A tecla: começa, ou larga o que está fazendo.
	if atual != "":
		parar("Você encerrou o turno.")
		return
	var b := oferta()
	if b == "":
		return
	atual = b
	feitas = 0
	ganho = 0
	_fora = 0.0
	jogo.tela.grande(tabela[b].titulo.to_upper(), 2.5)
	_chamar()

func parar(porque: String) -> void:
	if atual == "":
		return
	atual = ""
	alvo = Vector3.INF
	_soltar()
	if feitas > 0:
		Partida._guardar()
		porque += " %d %s, R$ %d no total." % [feitas, "serviço" if feitas == 1 else "serviços", ganho]
	jogo.tela.falar(porque, 5.0)
	acabou.emit(porque)

func texto() -> String:
	var b: Dictionary = tabela[atual]
	return (b.entrega % destino if "%s" in b.entrega else b.entrega) if levando else b.busca

func atualizar(dt: float) -> void:
	if atual == "":
		return
	var j := jogo.jogador
	if j.vida <= 0.0:
		parar("O serviço ficou para outro.")
		return
	if Partida.missao != "":
		parar("O bico ficou para depois.")
		return
	tempo -= dt
	if tempo <= 0.0:
		parar("Demorou demais, e cancelaram.")
		return
	var c := j.carro
	if not c or not c.tipo in tabela[atual].carros:
		_fora += dt
		if _fora > FORA:
			parar("Largou o carro, largou o serviço.")
		return
	if levando and tabela[atual].leva == "pessoa" and (not is_instance_valid(pessoa) or pessoa.carro != c):
		parar("O passageiro ficou no outro carro.")  # trocou de carro no meio
		return
	_fora = 0.0
	if c.plano().length() < 2.0 and Vector2(c.global_position.x - alvo.x, c.global_position.z - alvo.z).length() < PERTO:
		if levando:
			_entregar()
		else:
			_pegar(c)

# ---------- os dois trechos ----------

func _chamar() -> void:
	## Sorteia de onde e para onde.
	var b: Dictionary = tabela[atual]
	levando = false
	var aqui := jogo.jogador.global_position
	alvo = _achar(b.de, aqui, b.perto)[0]
	var para := _achar(b.para, alvo, b.longe)
	_para = para[0]
	destino = para[1]
	tempo = _prazo(aqui, alvo)
	if b.leva == "pessoa":
		pessoa = Personagem.new()
		pessoa.id = "gente_%d" % randi_range(1, MODELOS)
		jogo.add_child(pessoa)
		pessoa.lanterna.visible = false
		pessoa.global_position = alvo + Vector3(0, 0.1, 0)
		pessoa.reset_physics_interpolation()

func _prazo(de: Vector3, para: Vector3) -> float:
	var b: Dictionary = tabela[atual]
	return float(b.segundos) + de.distance_to(para) * float(b.por_metro_s)

func _achar(onde: Variant, de: Vector3, faixa: Array) -> Array:
	## [ponto, nome]: o que cair na faixa de distância; se nada cair, o que chegar mais perto dela.
	var opcoes := []
	if onde is String and onde == "rua":
		for k in 24:
			var r := randf_range(faixa[0], faixa[1])
			var p: Vector3 = jogo.cidade.calcada(de + Vector3(r, 0, 0).rotated(Vector3.UP, randf() * TAU))
			if Agua.nivel(p) <= p.y:
				opcoes.append([p, jogo.cidade.bairro(p)])
	else:
		for l in jogo.cidade.lugares:
			if onde is String and l.tipo != "terror":
				opcoes.append([jogo.cidade.calcada(l.em), l.nome])
		if onde is Array:
			for a: String in onde:
				opcoes.append([jogo.cidade.calcada(jogo.cidade.pontos[a]), jogo.cidade.bairro(jogo.cidade.pontos[a])])
	opcoes.shuffle()
	var melhor: Array = opcoes[0]
	var erro := INF
	for o in opcoes:
		var d: float = o[0].distance_to(de)
		var e: float = maxf(0.0, maxf(faixa[0] - d, d - faixa[1]))
		if e < erro:
			erro = e
			melhor = o
	return melhor

func _pegar(c: Carro) -> void:
	var b: Dictionary = tabela[atual]
	if b.leva == "pessoa":
		if c.passageiros.size() + 1 >= int(c.dados.vagas):  # a turma dá o lugar
			for x in c.passageiros.duplicate():
				if x.amigo_de:
					x.sair()
					break
		if c.passageiros.size() + 1 >= int(c.dados.vagas):
			return
		pessoa.entrar(c)
	levando = true
	_partida = alvo
	alvo = _para
	tempo = _prazo(_partida, alvo)
	jogo.sons.tocar("porta_fecha", 0.5)
	jogo.tela.falar(b.pegou.pick_random(), 5.0)

func _entregar() -> void:
	var b: Dictionary = tabela[atual]
	var base: float = float(b.fixo) + _partida.distance_to(alvo) * float(b.por_metro)
	var pagou := roundi(base * (1.0 + float(b.seguida) * mini(feitas, 8)) + minf(tempo, 60.0) * 0.25)
	feitas += 1
	ganho += pagou
	Partida.dinheiro += pagou
	_soltar()
	jogo.sons.tocar("ponto", 0.5)
	jogo.tela.grande("R$ %d" % pagou, 2.5)
	jogo.tela.falar(b.chegou.pick_random(), 4.0)
	entregou.emit(feitas, pagou)
	_chamar()

func _soltar() -> void:
	## Quem ia junto desce, anda uns passos e some.
	if is_instance_valid(pessoa):
		if pessoa.carro:
			pessoa.sair()
			pessoa.add_collision_exception_with(jogo.jogador)
		var p := pessoa
		var d := p.global_position - jogo.jogador.global_position
		p.comando.olhar = atan2(-d.x, -d.z)
		p.comando.mover = Vector2(0, 1)
		get_tree().create_timer(4.0).timeout.connect(p.queue_free)
	pessoa = null
	levando = false
