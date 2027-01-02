class_name Poderes
extends Node3D
## Recebe o pedido de poder pelo Comando de cada Personagem, conta a recarga e cuida do que dura.
## Os números estão em dados/poderes.json e o que cada poder faz, no arquivo de cada um da turma.

signal usou(p: Personagem, dados: Dictionary)

static var tabela := {}

var jogo: Jogo
var loucura := 0.0         ## 0 a 1: quanto a cidade está alucinando
var minis: Array[Node3D] = []
var _loucura_t := 0.0
var _apagado := false      ## o Danilo hackeou as luzes do colégio
var _gente := {}           ## id -> Poder
var _recarga := {}         ## quem -> {"danilo/0": segundos}
var _agora := []           ## o que está durando: {p, id, chave, t, cada, fim, nomes}
var _chave := ""           ## poder e dono do que está sendo usado agora
var _dono: Personagem

static func carregar() -> void:
	if tabela.is_empty():
		tabela = JSON.parse_string(FileAccess.get_file_as_string("res://dados/poderes.json"))
		tabela.erase("_leia")
		Falas.resolver(tabela)

func _ready() -> void:
	carregar()
	for id in tabela:
		var q: Poder = load("res://scripts/poderes/%s.gd" % id).new()
		q.poderes = self
		q.jogo = jogo
		_gente[id] = q
	Partida.cena_comecou.connect(func(_id): encerrar_tudo())

static func lista(id: String) -> Array:
	carregar()
	return tabela.get(id, [])

func falta(p: Personagem, qual: int) -> float:
	## Segundos até poder usar de novo.
	return _recarga.get(p, {}).get("%s/%d" % [p.id, qual], 0.0)

func durando(p: Personagem, qual: int) -> float:
	## Segundos que o efeito ainda tem no corpo de quem usou.
	var r := 0.0
	for a in _agora:
		if is_same(a.dono, p) and a.chave == "%s/%d" % [p.id, qual]:
			r = maxf(r, a.t)
	return r

func usar(p: Personagem, qual: int) -> bool:
	var l := lista(p.id)
	if qual < 0 or qual >= l.size() or Partida.cena != "" or p.em_cena or p.vida <= 0.0:
		return false
	var d: Dictionary = l[qual]
	if p.carro:
		_avisar(p, "Saia do veículo para usar poder.")
		return false
	if p.controla:
		_avisar(p, "Largue o controle primeiro: {usar}.")
		return false
	if durando(p, qual) > 0.0 and _gente[p.id].has_method(d.id + "_de_novo"):
		# a mesma tecla, com o poder ainda no corpo, faz a segunda parte dele (a piscada da Loucura)
		var e: String = _gente[p.id].call(d.id + "_de_novo", p, d)
		if e != "":
			_avisar(p, e)
		return e == ""
	if falta(p, qual) > 0.0:
		_avisar(p, "%s volta em %d s." % [d.nome, ceili(falta(p, qual))])
		return false
	_chave = "%s/%d" % [p.id, qual]
	_dono = p
	var erro: String = _gente[p.id].call(d.id, p, d)
	if not _recarga.has(p):
		_recarga[p] = {}
	# o abandono que falha gasta o poder; quem não achou alvo tenta de novo logo
	_recarga[p][_chave] = d.recarga if erro == "" or d.has("falha") else 1.0
	if erro != "":
		_avisar(p, erro)
		if d.has("fala_falha_id") and erro == d.fala_falha and p in Partida.jogadores and p == jogo.jogador:
			jogo.sons.dizer(d.fala_falha_id)
		return false
	p.conjurar()
	jogo.sons.tocar(d.som, 0.45)
	_avisar(p, d.fala)
	if d.has("fala_id") and p in Partida.jogadores and p == jogo.jogador:
		jogo.sons.dizer(d.fala_id, p.id)
	usou.emit(p, d)
	return true

func _avisar(p: Personagem, t: String) -> void:
	if p in Partida.jogadores and p == jogo.jogador:
		jogo.tela.falar(t, 3.5)

func durante(p: Personagem, d: Dictionary, nomes: Array, cada := Callable(), fim := Callable()) -> void:
	## Mantém os efeitos em p por d.dura segundos. cada(dt) roda todo quadro e pode devolver falso para parar.
	## Acaba antes se p cair, entrar num carro, trocar de personagem ou começar uma cutscene. fim() sempre roda.
	for nome in nomes:
		p.efeitos.por(nome, d.dura)
	_agora.append({"p": p, "dono": _dono, "id": p.id, "visual": p._visual, "chave": _chave, "t": float(d.dura), "cada": cada, "fim": fim, "nomes": nomes})

func parar(p: Personagem, nome: String) -> void:
	for a in _agora.duplicate():
		if a.p == p and nome in a.nomes:
			_encerrar(a)

func encerrar_tudo() -> void:
	for a in _agora.duplicate():
		_encerrar(a)
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		p.comando.poder = -1

func _encerrar(a: Dictionary) -> void:
	_agora.erase(a)
	if not is_instance_valid(a.p):
		return
	if a.t > 0.0:
		for nome in a.nomes:
			a.p.efeitos.tirar(nome)
	if a.fim.is_valid():
		a.fim.call()

func inimigos(o: Vector3, raio: float) -> Array[Inspetor]:
	var r: Array[Inspetor] = []
	for i: Inspetor in get_tree().get_nodes_in_group("inimigos"):
		if i.estado != Inspetor.Estado.DORMINDO and not i.efeitos.tem("banido") and i.global_position.distance_to(o) < raio:
			r.append(i)
	r.sort_custom(func(a, b): return a.global_position.distance_squared_to(o) < b.global_position.distance_squared_to(o))
	return r

func turma(p: Personagem, raio: float) -> Array[Personagem]:
	## Quem é do MDK e está perto, contando quem usou.
	var r: Array[Personagem] = []
	for a: Personagem in get_tree().get_nodes_in_group("personagens"):
		if a.global_position.distance_to(p.global_position) < raio:
			r.append(a)
	return r

func alucinar(dura: float) -> void:
	_loucura_t = dura

func apagar_luzes(dura: float) -> void:
	jogo.cidade.apagao = dura

func atualizar(dt: float) -> void:
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		if p.comando.poder >= 0:
			var qual := p.comando.poder
			p.comando.poder = -1
			usar(p, qual)
	if Partida.cena != "":
		return
	for p in _recarga.keys():
		if not is_instance_valid(p):
			_recarga.erase(p)
			continue
		for k in _recarga[p]:
			_recarga[p][k] = maxf(0.0, _recarga[p][k] - dt)
	for a in _agora.duplicate():
		if not a in _agora:
			continue
		if not is_instance_valid(a.p) or a.p.vida <= 0.0 or a.p.carro or a.p._visual != a.visual:
			_encerrar(a)
			continue
		a.t -= dt
		if a.t <= 0.0 or (a.cada.is_valid() and a.cada.call(dt) == false):
			_encerrar(a)
	_loucura_t = maxf(0.0, _loucura_t - dt)
	loucura = move_toward(loucura, 1.0 if _loucura_t > 0.6 else 0.0, dt * 1.7)
	var escuro := jogo.cidade.apagao > 0.0
	if Partida.energia and escuro != _apagado:
		jogo.cidade.colegio._energia(not escuro)
	_apagado = escuro and Partida.energia
	minis = minis.filter(func(m): return is_instance_valid(m))
	for m in minis:  # os minis também recolhem o que a missão pede
		for i in range(Partida.itens.size() - 1, -1, -1):
			if Vector2(Partida.itens[i].x - m.global_position.x, Partida.itens[i].z - m.global_position.z).length() < 1.3:
				jogo.pegar(i)
				break
