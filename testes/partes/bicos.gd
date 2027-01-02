extends ParteRobo
## Os bicos: táxi, motoboy, frete e resgate. Pega, leva, recebe, e perde por relógio, abandono ou missão.

func _init() -> void:
	ordem = 47

func _leva(c: Carro, onde: Vector3) -> void:
	## Põe o carro na rua, ao lado do ponto.
	var r: Dictionary = jogo.cidade.ruas.perto(onde, 60.0)
	c.global_position = (r.em if not r.is_empty() else onde) + Vector3(0, 0.4, 0)
	c.velocity = Vector3.ZERO
	c.velocidade = 0.0
	c.reset_physics_interpolation()
	await _espera(0.6)

func _carro(tipo: String) -> Carro:
	var c := jogo.transito.criar(tipo, jogo.cidade.nasce + Vector3(0, 0.3, 60), 0.0)
	jogo.transito.largar(c)
	await _leva(c, jogo.cidade.nasce)
	jogo.jogador.entrar(c)
	await _espera(0.2)
	return c

func jogar() -> void:
	var j := jogo.jogador
	var b := jogo.bicos
	jogo.ceu.hora = 12.0
	Partida.procurado = 0.0
	var ruins := []
	for k: String in Bicos.carregar():
		for t in Bicos.tabela[k].carros:
			if not Carro.tipos.has(t):
				ruins.append(t)
		for a in (Bicos.tabela[k].de if Bicos.tabela[k].de is Array else []) + (Bicos.tabela[k].para if Bicos.tabela[k].para is Array else []):
			if not jogo.cidade.pontos.has(a):
				ruins.append(a)
	_confere(Bicos.tabela.size() == 4 and ruins.is_empty(), "todo bico tem carro e lugar que existem", ruins)
	var c := await _carro("besouro")
	_confere(b.oferta() == "" and not "bico" in jogo.dica(), "carro comum não oferece bico")
	j.sair()
	c.queue_free()
	for k: String in Bicos.tabela:
		var d: Dictionary = Bicos.tabela[k]
		c = await _carro(d.carros[0])
		_confere(b.oferta() == k and d.verbo in jogo.dica(), "%s: a tela oferece o bico" % k, jogo.dica())
		var tecla := InputEventKey.new()
		tecla.keycode = KEY_V
		tecla.physical_keycode = KEY_V
		tecla.pressed = true
		jogo.local._unhandled_input(tecla)
		_confere(b.atual == k and not b.levando and b.tempo > 20.0, "%s: a tecla começa" % k, b.tempo)
		_confere(jogo.alvo_atual() == b.alvo and jogo.tela.marcas().any(func(m): return m[0] == b.alvo), "%s: o radar mostra aonde ir" % k)
		var tinha := Partida.dinheiro
		for vez in 2:
			await _leva(c, b.alvo)
			_confere(b.levando and (d.leva != "pessoa" or b.pessoa in c.passageiros), "%s: pega na %dª vez" % [k, vez + 1], [b.levando, c.global_position.distance_to(b.alvo)])
			if vez == 0 and k == "taxi":
				await _foto("bico_taxi")
			await _leva(c, b.alvo)
			_confere(b.feitas == vez + 1 and not b.levando, "%s: entrega na %dª vez" % [k, vez + 1], b.feitas)
		_confere(Partida.dinheiro == tinha + b.ganho and b.ganho >= int(d.fixo) * 2, "%s: paga" % k, b.ganho)
		_confere(c.passageiros.is_empty(), "%s: ninguém fica no banco" % k)
		b.alternar()
		_confere(b.atual == "" and jogo.alvo_atual() == Vector3.INF and not is_instance_valid(b.pessoa), "%s: a mesma tecla encerra" % k)
		j.sair()
		c.queue_free()
		await _espera(0.1)
	var porque := [""]
	b.acabou.connect(func(p): porque[0] = p)
	c = await _carro("taxi")
	b.alternar()
	b.tempo = 0.2
	await _espera(0.4)
	_confere(b.atual == "" and "Demorou" in porque[0], "o relógio acaba com o bico", porque[0])
	b.alternar()
	await _leva(c, b.alvo)
	j.sair()
	await _espera(Bicos.FORA + 0.5)
	_confere(b.atual == "" and "Largou" in porque[0] and c.passageiros.is_empty(), "largar o carro larga o bico e o passageiro desce", porque[0])
	j.entrar(c)
	b.alternar()
	Partida._sem_cena = true
	Partida.comecar(Partida.missoes.keys().filter(func(m): return Jogo.aberta(m))[0], j)
	Partida._sem_cena = false
	await _espera(0.1)
	_confere(b.atual == "", "começar uma missão encerra o bico")
	_confere(b.oferta() == "", "em missão não há bico")
	Partida.terminar(false)
	await _espera(0.2)
	Partida.procurado = 2.0
	_confere(b.oferta() == "", "procurado, ninguém chama")
	Partida.procurado = 0.0
	if j.carro:
		j.sair()
	c.queue_free()
	await _espera(5.0)
	_confere(get_tree().get_nodes_in_group("personagens").filter(func(p): return p.id.begins_with("gente_") and not p.carro).is_empty(), "nenhum passageiro fica esquecido na rua")
