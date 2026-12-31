extends ParteRobo
## De dia na cidade: trânsito, gente, teclado, carros e viaturas.

func _init() -> void:
	ordem = 2
	na_grade = true

func jogar() -> void:
	var p := jogo.jogador
	var pt := jogo.cidade.pontos
	jogo.ceu.hora = 10.0
	await _espera(1.0)
	_confere(p.is_on_floor(), "jogador pisa na calçada", p.global_position)
	_confere(Tela.versao() == "" and jogo.tela._txt.versao.visible, "versão só aparece no site")
	for id in Partida.missoes:
		_confere(pt.has(Partida.missoes[id].inicio), "missão %s tem lugar" % id)
		for s in Partida.missoes[id].passos:
			if s.tipo in ["chegar", "usar"]:
				_confere(pt.has(s.alvo), "lugar %s existe" % s.alvo)
	await _espera(12.0)
	var andando := 0
	for c in jogo.transito._ia:
		andando += int(c.velocidade > 1.0)
	_confere(jogo.transito.quantos() > 12 and andando > 4, "trânsito circula", "%d carros, %d andando" % [jogo.transito.quantos(), andando])
	_confere(jogo.gente.lista.size() > 15, "tem gente na rua", jogo.gente.lista.size())
	await _foto("01_rua_dia", PI * 0.5, -0.1)
	await _espera(45.0)
	var presos := 0
	for c in jogo.transito._ia:
		presos += int(jogo.transito._ia[c].travado > 12.0)
	_confere(presos <= 3, "trânsito não trava", "%d travados" % presos)
	_confere(["motor", "motor_moto", "pneu", "batida"].all(func(n): return jogo.sons._tocadores[n].stream is AudioStreamOggVorbis) and jogo.sons._tocadores["pneu"].stream.loop and not jogo.sons._tocadores["batida"].stream.loop, "sons do carro carregam")
	await _objetos_e_rastro()
	_por(pt["portao_colegio"] + Vector3(0, 0, 1.5))
	await _espera(0.5)
	_limpar_rua(p.global_position, 25.0)
	# teclado de verdade
	jogo.local.set_physics_process(true)
	var de := p.global_position
	Input.action_press("frente")
	Input.action_press("correr")
	await _espera(1.5)
	Input.action_release("frente")
	Input.action_release("correr")
	_confere(p.global_position.distance_to(de) > 4.0, "teclado move o jogador", "%.1f m, esbarra em %s" % [p.global_position.distance_to(de), _esbarra(p)])
	for t in [["pular", KEY_SPACE], ["golpear", KEY_J], ["esquivar", KEY_X]]:
		var fez := [""]
		var ouve := func(n): fez[0] = n
		p.agiu.connect(ouve)
		for liga in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = t[1]
			e.pressed = liga
			Input.parse_input_event(e)
			await _espera(0.1)
		await _espera(1.2)
		p.agiu.disconnect(ouve)
		_confere(fez[0] in {"pular": ["pular", "subir"], "golpear": ["soco"], "esquivar": ["recuo", "esquiva"]}[t[0]], "tecla faz " + t[0], fez[0])
	var g: Dictionary = jogo.gente.lista[0]
	for x in jogo.gente.lista:  # um calmo e sozinho: o soco pega quem estiver mais perto
		if x.medo <= 0.0 and x.fora == Vector3.ZERO and jogo.gente.lista.all(func(y): return y == x or y.no.global_position.distance_to(x.no.global_position) > 5.0):
			g = x
			break
	g.para = 3.0
	_limpar_rua(g.no.global_position, 20.0)
	_por(g.no.global_position + Vector3(0, 0, 1.0))
	await _espera(0.3)
	p.rotation.y = 0.0
	Partida.procurado = 0.0
	p.comando.golpear = true
	await _espera(0.5)
	_confere(g.get("caido", 0.0) > 0.0 and Partida.procurado > 0.0, "pedestre leva soco, cai e a inspetoria sabe", "a %.2f m, medo %.1f, ação '%s', caíram %d, esbarra em %s" % [p.global_position.distance_to(g.no.global_position), g.medo, p.acao, jogo.gente.lista.filter(func(y): return y.get("caido", 0.0) > 0.0).size(), _esbarra(p)])
	Partida.procurado = 0.0
	_limpar_rua(pt["portao_colegio"], 25.0)  # ninguém passando na vaga
	var meu := jogo.transito.criar("hatch", pt["portao_colegio"] + Vector3(0, 0.1, 6.5), -PI / 2)
	_por(meu.global_position + Vector3(0, 0, -1.7))
	await _espera(0.2)
	for liga in [true, false]:
		var e := InputEventAction.new()
		e.action = "usar"
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.1)
	de = meu.global_position
	Input.action_press("frente")
	await _espera(1.5)
	Input.action_release("frente")
	_confere(p.carro == meu and meu.global_position.distance_to(de) > 3.0, "E entra no carro e W acelera", "%s, andou %.1f m" % [p.carro.dados.nome if p.carro else "a pé", meu.global_position.distance_to(de)])
	if p.carro != meu or meu.global_position.distance_to(de) <= 3.0:
		for o: Carro in get_tree().get_nodes_in_group("carros"):
			if o.global_position.distance_to(meu.global_position) < 8.0:
				print("    perto: ", o.dados.nome, " ", o.global_position - meu.global_position, " v ", o.velocidade, " meu" if o == meu else "")
	jogo.local.set_physics_process(false)
	meu.velocidade = 0.0
	if p.carro:
		p.sair()
	_por(pt["portao_colegio"] + Vector3(0, 0, 1.5))
	jogo.chamar_turma()
	await _espera(1.0)
	_confere(jogo.turma.size() == 3, "turma vem")
	await _espera(4.0)
	await _foto("02_turma", p.rotation.y, -0.1)
	# cada tipo de veículo anda
	for tipo in Carro.tipos:
		for o: Carro in get_tree().get_nodes_in_group("carros"):  # libera a pista
			if o.global_position.distance_to(Vector3(Cidade.P * 2 + 24, 0, Cidade.P * 2)) < 28.0:
				jogo.transito.largar(o)
				o.free()
		var c := jogo.transito.criar(tipo, Vector3(Cidade.P * 2 + 14, 0.2, Cidade.P * 2 + 2.3), -PI / 2)
		await _espera(0.4)
		c.ligado = true
		c.comando.mover = Vector2(0, 1)
		var x := c.global_position.x
		await _espera(1.6)
		_confere(c.global_position.x - x > 2.5, "%s anda" % c.dados.nome, "%.1f m" % (c.global_position.x - x))
		c.free()
	# rouba um carro do trânsito e dirige
	for tenta in 4:  # o carro está andando, então pode escapar
		for c in jogo.transito._ia:
			# sozinho na rua: o E pega o carro mais perto, que podia ser um estacionado
			if not c.dados.has("moto") and c.tipo != "onibus" and get_tree().get_nodes_in_group("carros").all(func(o): return o == c or o.global_position.distance_to(c.global_position) > 9.0):
				_por(c.global_position + c.global_basis.x * -2.0)
				break
		await _espera(0.05)
		await _usa()
		if p.carro:
			break
	_confere(p.carro != null and Partida.procurado >= 1.0, "pega carro do trânsito e fica procurado", "carro %s, procurado %.2f" % [p.carro, Partida.procurado])
	if p.carro:
		p.carro.acender(false)
		p.carro.global_position = Vector3(Cidade.P * 5 - 20, 0.2, Cidade.P * 3 - 2.3)  # sempre o mesmo caminho
		p.carro.rotation.y = PI / 2
		var saiu := _tempo
		var ok := await _dirigir(pt["praca"])
		_confere(ok, "dirige pela cidade até a praça", "%s, %.0f s" % [p.global_position.snappedf(0.1), _tempo - saiu])
		await _foto("03_carro", p.carro.rotation.y + 0.12, -0.17)
	await _espera(3.0)  # o carro para antes: andando, um pedestre no caminho somaria outra estrela
	Partida.procurado = 0.0
	Partida.aprontou(3.0)
	await _espera(9.0)
	_confere(jogo.transito.viaturas.size() == 2, "viaturas perseguem", jogo.transito.viaturas.map(func(v): return int(v.global_position.distance_to(p.global_position))) + ["procurado %.2f" % Partida.procurado])
	await _foto("04_viaturas")
	var perto := INF
	for i in 25:
		Partida.procurado = 3.0
		await _espera(1.0)
		for v in jogo.transito.viaturas:
			perto = minf(perto, v.global_position.distance_to(p.global_position))
		if perto < 20.0:
			break
	_confere(perto < 20.0, "viatura chega no jogador", "%.0f m" % perto)
	if p.carro and fotos:
		await _fotos_do_carro()
	Partida.procurado = 0.0
	p.vida = 100.0
	if p.carro:
		for i in 180:  # a viatura pode estar empurrando, e andando ninguém desce
			p.carro.velocidade = 0.0
			p.carro.lateral = 0.0
			await _espera(0.02)
			if p.carro.plano().length() < 0.5:
				break
		await _usa()
	_confere(p.carro == null, "sai do carro", "" if not p.carro else "a %.1f m/s, missão '%s', a %.1f m da praça" % [p.carro.plano().length(), Partida.missao, p.global_position.distance_to(pt["praca"])])

func _objetos_e_rastro() -> void:
	## Peças de fora carregam e têm crédito; o carro que canta pneu risca o chão e solta fumaça.
	var creditos := FileAccess.get_file_as_string("res://assets/CREDITOS.md")
	_confere("animacoes/turma.json" in creditos and "objetos/" in creditos, "animações e objetos têm crédito")
	for f in ["banco", "cacamba", "cacamba_aberta", "palete", "blocos", "tabuas", "conteiner_verde", "conteiner_cinza", "palmeira", "arbusto", "capim", "flor_amarela", "flor_vermelha"]:
		var malha := Texturas.objeto(f)
		_confere(malha.get_surface_count() > 0 and malha.get_aabb().size.length() > 0.1, "objeto " + f, malha.get_aabb().size)
	var c: Carro = jogo.transito.criar("hatch", jogo.cidade.pontos["praca"] + Vector3(0, 0.3, 20), 0.0)
	await _espera(0.5)
	var antes := jogo.rastro.riscos
	_por(jogo.cidade.pontos["praca"] + Vector3(6, 0, 20))
	c.ligado = true
	c.velocidade = 12.0
	c.comando.freio_mao = true
	await _espera(0.6)
	_confere(jogo.rastro.riscos > antes + 6, "pneu risca o chão", "%d tiras" % (jogo.rastro.riscos - antes))
	_confere(c.find_children("*", "CPUParticles3D", false, false).size() == 1, "pneu solta fumaça")
	antes = jogo.rastro._mm.visible_instance_count
	_confere(antes <= Rastro.TIRAS, "marcas têm limite", antes)
	c.free()
	await _espera(0.2)

func _fotos_do_carro() -> void:
	## O mesmo trecho de rua, vazio: derrapando com o freio de mão e mergulhando numa freada.
	Partida.procurado = 0.0
	var p := jogo.jogador
	var c := p.carro
	for foto in ["19_derrapagem", "20_freada"]:
		for o: Carro in get_tree().get_nodes_in_group("carros"):
			if o != c and o.global_position.distance_to(Vector3(Cidade.P * 2 + 40, 0, Cidade.P * 2)) < 60.0:
				jogo.transito.largar(o)
				o.free()
		c.global_position = Vector3(Cidade.P * 2 + 14, 0.1, Cidade.P * 2 + 2.3)
		c.rotation = Vector3(0, -PI / 2, 0)
		c.lateral = 0.0
		c.velocidade = 16.0
		p.comando.mover = Vector2(0, 1)
		await _espera(0.5)
		var derrapa: bool = foto == "19_derrapagem"
		p.comando.mover = Vector2(-1, 1) if derrapa else Vector2(0, -1)
		p.comando.freio_mao = derrapa
		await _espera(0.7 if derrapa else 0.35)
		await _foto(foto, c.rotation.y + (0.3 if derrapa else 1.3), -0.14)
		p.comando.freio_mao = false
		p.comando.mover = Vector2.ZERO
		await _espera(1.5)
	# todos os veículos lado a lado, no gramado da praça
	var vitrine := []
	for t in Carro.tipos:
		var i := vitrine.size()
		var v := jogo.transito.criar(t, jogo.cidade.pontos["praca"] + Vector3(-13 + i % 6 * 5.0, 0.3, 14 + i / 6 * 9.0), PI + 0.5)
		vitrine.append(v)
	await _espera(0.5)
	jogo.local.set_process(false)
	jogo.local.camera.global_position = jogo.cidade.pontos["praca"] + Vector3(0, 8, 35)
	jogo.local.camera.look_at(jogo.cidade.pontos["praca"] + Vector3(0, 0, 17))
	await _foto("21_veiculos")
	jogo.local.set_process(true)
	for v in vitrine:
		v.free()
	await _foto("22_de_perto", c.rotation.y + 2.6, -0.05)
	if fotos:
		if p.carro:
			p.sair()
		await _espera(0.5)
		var sala: Vector3 = jogo.cidade.pontos["praca"] + Vector3(0, 0.1, 22)
		for t in [["23_pulo", "pular", 0.2, 0.0], ["24_soco", "golpear", 0.17, 0.0], ["25_cambalhota", "esquivar", 0.2, 1.0]]:
			_por(sala)
			p.rotation.y = 0.0
			p.comando.olhar = 0.0
			p.comando.mover = Vector2(0, 1.0 if t[1] != "golpear" else 0.0)
			await _espera(0.4)
			p.comando.set(t[1], true)
			await _espera(t[2])
			jogo.local.virar_para(1.9, -0.05)
			await _foto(t[0])
			p.comando.mover = Vector2.ZERO
			await _espera(1.0)
