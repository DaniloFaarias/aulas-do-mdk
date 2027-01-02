extends ParteRobo
## O jogo novo abre no prólogo e emenda até o capítulo 1, sem passar pela cidade livre; quem já jogou só vê o caminho.

const ARQ := "user://robo_comeco.json"

func _init() -> void:
	ordem = 50

func _cena_passa(id: String) -> void:
	var t := 0.0
	while Partida.cena != id and t < 6.0:
		await _espera(0.1)
		t += 0.1
	_confere(Partida.cena == id, "abre a cena %s" % id, Partida.cena)
	t = 0.0
	while Partida.cena == id and t < 20.0:
		jogo.jogador.comando.pular = true
		await _espera(0.1)
		t += 0.1

func _cumpre(id: String) -> void:
	## Dá os passos por feitos: aqui o que se prova é a emenda, e não a missão.
	var n := 0
	while Partida.missao == id and n < 60:
		n += 1
		if Partida.cena != "":
			await _cena_passa(Partida.cena)
		var p := Partida.passo_atual()
		Partida.aconteceu(p.tipo, p.alvo)
		await _espera(0.05)
	_confere(id in Partida.feitas, "%s cumprida" % id)

func _perto_de(id: String) -> float:
	return jogo.jogador.global_position.distance_to(jogo.cidade.pontos[Partida.missoes[id].inicio])

func jogar() -> void:
	var h := jogo.historia
	var era := [Partida.arquivo, Partida.salvar, Partida.feitas.duplicate(), Partida.dinheiro]
	Partida.feitas = []
	_confere(not h.jogo_novo(), "o robô e o trailer não caem na história sozinhos")
	Partida.arquivo = ARQ
	Partida.salvar = true
	_confere(h.jogo_novo() and h.proxima() == "prologo_role", "jogo novo: a primeira é a do prólogo", h.proxima())
	h.preparar()
	await _espera(0.5)
	_confere(_perto_de("prologo_role") < 3.0 and jogo.jogador.is_on_floor(), "já começa no lugar da cena", _perto_de("prologo_role"))
	h.abrir()
	await _espera(0.1)
	_confere(Partida.missao == "prologo_role", "saiu a abertura, começa o prólogo", Partida.missao)
	await _cena_passa("prologo_role_inicio")
	_confere(jogo.jogador.id == "danilo", "com o Danilo")
	await _cumpre("prologo_role")
	await _cena_passa("prologo_role_fim")
	await _cena_passa("primeira_noite_inicio")
	_confere(Partida.missao == "primeira_noite" and _perto_de("primeira_noite") < 6.0 and jogo.ceu.madrugada(), "emenda na primeira noite, no lugar e na hora dela", [_perto_de("primeira_noite"), jogo.ceu.hora])
	await _cumpre("primeira_noite")
	await _cena_passa("primeira_noite_fim")
	await _cena_passa("cebola_inicio")
	_confere(Partida.missao == "cebola" and Partida.capitulo == "cap_1" and _perto_de("cebola") < 6.0 and absf(jogo.ceu.hora - 9.0) < 0.5, "e o prólogo emenda no capítulo 1, de manhã", [Partida.capitulo, jogo.ceu.hora])
	_confere(jogo.jogador.vida > 0.0 and jogo.jogador.global_position.y > -5.0, "inteiro e em cima do chão", jogo.jogador.global_position)
	await _cumpre("cebola")
	await _cena_passa("cebola_fim")
	await _espera(Historia.RESPIRO + 2.0)
	var prox := h.proxima()
	_confere(Partida.missao == "" and jogo.tela.ponto == jogo.cidade.pontos[Partida.missoes[prox].inicio], "depois a cidade é livre, com o caminho da próxima no radar", prox)
	# falhou: o caminho de volta
	jogo.tela.ponto = Vector3.INF
	Partida._sem_cena = true
	Partida.comecar(prox, jogo.jogador)
	Partida._sem_cena = false
	await _espera(0.2)
	Partida.terminar(false)
	await _espera(0.2)
	_confere(jogo.tela.ponto == jogo.cidade.pontos[Partida.missoes[prox].inicio], "falhou: o ponto de tentar de novo fica marcado")
	jogo.tela.ponto = Vector3.INF
	h.abrir()
	await _espera(0.1)
	_confere(Partida.missao == "" and jogo.tela.ponto != Vector3.INF, "quem já jogou não é jogado na missão: só vê o caminho")
	jogo.tela.ponto = Vector3.INF
	DirAccess.remove_absolute(ARQ)
	Partida.arquivo = era[0]
	Partida.salvar = era[1]
	Partida.feitas = era[2]
	Partida.dinheiro = era[3]
