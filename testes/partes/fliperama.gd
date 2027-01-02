extends ParteRobo
## Os jogos das máquinas: cada um roda sozinho, com um jogador de mentira, dá ponto, tira vida e acaba;
## e a máquina cobra, guarda o recorde e paga respeito com limite por dia.

func _init() -> void:
	ordem = 46

func _partida(nome: String, sabe: bool, limite := 90.0) -> Minijogo:
	var j: Minijogo = MaquinaTela.JOGOS[nome].new()
	while j.t < limite and not j.acabou:
		var r := j.robo() if sabe else [Vector2(signf(sin(j.t * 0.7)), -1.0 if fposmod(j.t, 7.0) < 4.0 else 1.0), false]
		j.passo(1.0 / 60.0, r[0], r[1], false)
	return j

func jogar() -> void:
	if not _nova():
		return
	for nome in MaquinaTela.JOGOS:
		seed(67)
		var bons := 0
		var tempo := 0.0
		for i in 4:
			var j := _partida(nome, true)
			bons = maxi(bons, j.pontos)
			tempo = maxf(tempo, j.t)
		_confere(bons >= int(MaquinaTela.dados_de(nome).respeito[0][0]), "%s: quem joga direito pontua" % nome, "%d pontos em %.0f s" % [bons, tempo])
		var ruim := _partida(nome, false, 400.0)
		_confere(ruim.acabou and ruim.vidas == 0, "%s: quem joga de qualquer jeito perde" % nome, "%d pontos em %.0f s" % [ruim.pontos, ruim.t])
	randomize()
	var m := jogo.interiores.maquina
	var p := jogo.jogador
	Partida.recordes.clear()
	Partida.dinheiro = 1
	m.id = "pipa_zero"
	_confere(m._ficha() != "", "sem dinheiro não tem ficha")
	Partida.dinheiro = 100
	Partida.respeito = 0
	m.id = "pipa_zero"
	m.quem = p
	m.abrir(p, null, "pipa_zero")
	_confere(m.aberto() and Partida.dinheiro == 98 and get_tree().paused, "a ficha custa dois reais, e o mundo para", Partida.dinheiro)
	m.jogo.pontos = 60
	m.jogo.vidas = 1
	m.jogo._pisca = 0.0
	m.jogo.perdeu()
	m._acabar()
	_confere(Partida.respeito == 2 and Partida.recordes.get("pipa_zero", 0) == 60, "paga respeito e guarda o recorde", [Partida.respeito, Partida.recordes])
	m._hoje = 9
	m.jogo.pontos = 200
	m._acabar()
	_confere(Partida.respeito == 3, "com limite por dia", Partida.respeito)
	m.fechar()
	_confere(not get_tree().paused and not m.aberto(), "sair devolve o jogo")
	for nome in MaquinaTela.JOGOS if fotos else []:
		Partida.dinheiro = 100
		m.abrir(p, null, nome)
		if nome == "pipa_zero":
			await _foto("mini_" + nome + "_abre")
		for i in 60 * 14:
			if m.jogo.acabou:
				break
			var r := m.jogo.robo()
			m.jogo.passo(1.0 / 60.0, r[0], r[1], false)
		m._comeca = 0.0
		await _foto("mini_" + nome)
		m.fechar()
	# no lugar: cada máquina tem o seu ponto
	var c: CidadeNova = jogo.cidade
	var onde: Transform3D = c.interiores.fliperama.onde
	_por(onde.origin + Vector3(0, 0.3, 0))
	jogo.interiores.garantir("fliperama")
	var achou := []
	for i in 40:  # o lugar se monta aos poucos
		await _espera(0.25)
		achou = get_tree().get_nodes_in_group("usaveis").filter(func(u): return String(u.name).begins_with("maquina_"))
		if achou.size() >= MaquinaTela.JOGOS.size():
			break
	_confere(achou.size() == MaquinaTela.JOGOS.size(), "as máquinas do fundo estão ligadas", achou.size())
	if achou.is_empty():
		return
	var u: Node3D = achou.filter(func(x): return x.name == "maquina_busao_circular")[0]
	_por(u.global_position - Vector3(0, 0.9, 0))
	await _espera(0.4)
	_confere(jogo.dica().contains("Busão Circular"), "a tela oferece a máquina da frente", jogo.dica())
	Partida.dinheiro = 50
	await _usa()
	await _espera(0.1)
	_confere(m.aberto() and m.id == "busao_circular", "E põe a ficha")
	m.fechar()
	Partida.dinheiro = 0
	Partida.recordes.clear()
