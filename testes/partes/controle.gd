extends ParteRobo
## Controle de videogame, com os botões onde o GTA 5 põe: RB corre, X pula, B soca, A rola, L3 agacha, Y entra no
## carro, RT acelera e LT freia, Menu abre o mapa e B fecha. E a tela troca as teclas pelos botões. Os eventos vão pela fila de entrada, como os de um controle.

func _init() -> void:
	ordem = 5

func _eixo(eixo: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = eixo
	e.axis_value = v
	Input.parse_input_event(e)

func _botao(b: JoyButton, dura := 0.05) -> void:
	for liga in [true, false]:
		_aperta(b, liga)
		await _espera(dura)

func _aperta(b: JoyButton, liga: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = liga
	Input.parse_input_event(e)

func _tecla(k: Key) -> void:
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.05)

func jogar() -> void:
	var j := jogo.jogador
	var l := jogo.local
	l.set_physics_process(true)  # o robô costuma desligar a leitura do teclado; aqui ela é o teste
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	await _espera(1.0)
	_eixo(JOY_AXIS_LEFT_Y, -1.0)
	await _espera(0.3)
	_confere(j.comando.mover.y > 0.9, "alavanca esquerda para a frente anda", j.comando.mover)
	var de := j.global_position
	await _espera(1.0)
	_confere(j.global_position.distance_to(de) > 1.5, "e o personagem sai do lugar", "%.1f m" % j.global_position.distance_to(de))
	_eixo(JOY_AXIS_LEFT_Y, 0.0)
	var giro := l._giro
	_eixo(JOY_AXIS_RIGHT_X, 1.0)
	await _espera(0.5)
	_eixo(JOY_AXIS_RIGHT_X, 0.0)
	_confere(l._giro < giro - 0.5, "alavanca direita gira a câmera", "%.2f" % (l._giro - giro))
	await _espera(0.3)
	var pulou := false
	var y0 := j.global_position.y
	_botao(JOY_BUTTON_X)
	for i in 30:
		await get_tree().physics_frame
		pulou = pulou or j.global_position.y > y0 + 0.3
	_confere(pulou, "X pula")
	await _espera(1.0)
	await _a_pe(j, l)
	var t := jogo.tela
	await _nomes(t)
	await _botao(JOY_BUTTON_START)
	await _espera(0.2)
	_confere(t.mapa_aberto, "Start abre o mapa")
	await _botao(JOY_BUTTON_RIGHT_SHOULDER)
	_confere(t._mapa.aba == 1, "RB passa para a próxima aba")
	await _botao(JOY_BUTTON_B)
	await _espera(0.2)
	_confere(not t.mapa_aberto, "B fecha o mapa")
	await _menus(t)
	# carro: Y entra, gatilho direito acelera
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))  # longe da parede em que as provas de antes o deixaram
	j.rotation.y = 0.0
	var c := Carro.new()
	c.tipo = "hatch"
	jogo.add_child(c)
	c.global_position = j.global_position + j.global_basis.x * 2.2 + Vector3(0, 0.3, 0)
	c.rotation.y = j.rotation.y
	await _espera(0.8)
	await _botao(JOY_BUTTON_Y)
	await _espera(0.5)
	_confere(j.carro == c, "Y entra no carro")
	if j.carro:
		_eixo(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _espera(1.5)
		_confere(c.velocidade > 3.0, "gatilho direito acelera", "%.1f m/s, em %s, pedal %.2f, %s" % [c.velocidade, c.global_position, j.comando.mover.y, _esbarra(c)])
		_eixo(JOY_AXIS_LEFT_Y, 1.0)
		await _espera(0.1)
		_confere(j.comando.mover.y > 0.9, "a alavanca para baixo não freia", j.comando.mover)
		_eixo(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await _espera(0.1)
		_confere(j.comando.mover.y == 0.0, "sem gatilho, o carro só rola", j.comando.mover)
		_eixo(JOY_AXIS_LEFT_Y, 0.0)
		_eixo(JOY_AXIS_TRIGGER_LEFT, 1.0)
		var tf := 0.0
		while c.velocidade > 0.3 and tf < 4.0:
			await get_tree().physics_frame
			tf += 1.0 / 60.0
		_eixo(JOY_AXIS_TRIGGER_LEFT, 0.0)
		_confere(absf(c.velocidade) < 1.0, "gatilho esquerdo freia", "%.1f m/s" % c.velocidade)
		_eixo(JOY_AXIS_TRIGGER_LEFT, 0.0)
		await _espera(0.5)
		_aperta(JOY_BUTTON_RIGHT_SHOULDER, true)
		_aperta(JOY_BUTTON_LEFT_STICK, true)
		await _espera(0.1)
		_confere(j.comando.freio_mao and j.comando.buzina, "RB é o freio de mão e L3 a buzina")
		_aperta(JOY_BUTTON_RIGHT_SHOULDER, false)
		_aperta(JOY_BUTTON_LEFT_STICK, false)
		var era := jogo.radio.estacao
		await _botao(JOY_BUTTON_DPAD_LEFT)
		await _espera(0.1)
		_confere(jogo.radio.estacao != era and j.comando.poder < 0, "toque na seta esquerda troca a estação", jogo.radio.estacao)
		_aperta(JOY_BUTTON_DPAD_LEFT, true)
		await _espera(0.5)
		_eixo(JOY_AXIS_RIGHT_Y, -1.0)
		await _espera(0.1)
		_confere(l.roda_radio, "segurando, abre a roda do rádio")
		_aperta(JOY_BUTTON_DPAD_LEFT, false)
		_eixo(JOY_AXIS_RIGHT_Y, 0.0)
		await _espera(0.2)
		_confere(not l.roda_radio and jogo.radio.estacao == "", "e a alavanca direita escolhe: em cima é desligado", jogo.radio.estacao)
		await _espera(0.3)
		await _botao(JOY_BUTTON_Y)
		await _espera(0.5)
	_confere(j.carro == null, "Y sai do carro")
	c.queue_free()
	l.set_physics_process(false)
	j.comando.mover = Vector2.ZERO
	await _tecla(KEY_F8)
	_confere(not Controles.no_controle, "apertou uma tecla, volta a ser teclado")

func _a_pe(j: Personagem, l: JogadorLocal) -> void:
	var fez := []
	var ouve := func(nome): fez.append(nome)
	j.agiu.connect(ouve)
	_aperta(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _espera(0.1)
	_confere(j.comando.correr, "RB corre")
	_aperta(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _botao(JOY_BUTTON_LEFT_STICK)
	await _espera(0.3)
	_confere(j.comando.agachar, "L3 agacha e fica agachado")
	await _botao(JOY_BUTTON_LEFT_STICK)
	await _espera(0.2)
	_confere(not j.comando.agachar, "outro toque levanta")
	await _botao(JOY_BUTTON_B)
	await _espera(0.9)
	_confere("soco" in fez, "B soca", fez)
	fez.clear()
	_eixo(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _espera(0.1)
	_eixo(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _espera(0.9)
	_confere("soco" in fez, "de mãos vazias, o gatilho direito também soca", fez)
	fez.clear()
	j.folego = 100.0
	await _botao(JOY_BUTTON_A)
	await _espera(1.0)
	_confere("recuo" in fez or "esquiva" in fez, "A rola no chão", fez)
	j.agiu.disconnect(ouve)
	# seta para baixo: toque é a lanterna, segurar é trocar de personagem
	var luz := j.lanterna.visible
	await _botao(JOY_BUTTON_DPAD_DOWN)
	await _espera(0.1)
	_confere(j.lanterna.visible != luz and not l.roda_turma, "toque na seta para baixo: lanterna")
	var quem := j.id
	_aperta(JOY_BUTTON_DPAD_DOWN, true)
	await _espera(0.4)
	_eixo(JOY_AXIS_RIGHT_Y, 1.0)
	await _espera(0.1)
	_confere(l.roda_turma, "segurando, abre a roda da turma")
	await _foto("controle_roda_turma")
	_aperta(JOY_BUTTON_DPAD_DOWN, false)
	_eixo(JOY_AXIS_RIGHT_Y, 0.0)
	await _espera(0.2)
	_confere(j.id != quem and j.id == JogadorLocal.na_roda_turma(Vector2.DOWN), "e troca para quem a alavanca aponta", j.id)
	jogo.trocar(quem)
	# View: toque chama a turma, segurar espera a noite
	var n := jogo.turma.size()
	await _botao(JOY_BUTTON_BACK)
	await _espera(0.1)
	_confere(jogo.turma.size() != n, "View chama a turma")
	await _botao(JOY_BUTTON_BACK)
	await _espera(0.1)
	jogo.ceu.hora = 12.0
	_aperta(JOY_BUTTON_BACK, true)
	await _espera(0.8)
	_aperta(JOY_BUTTON_BACK, false)
	await _espera(0.1)
	_confere(jogo.ceu.hora >= 22.0 and jogo.turma.size() == n, "segurar View espera até as 22h", jogo.ceu.relogio())
	jogo.ceu.hora = 12.0
	# olhar para trás enquanto segura
	var frente := -l.camera.global_basis.z
	_aperta(JOY_BUTTON_RIGHT_STICK, true)
	await _espera(0.1)
	_confere((-l.camera.global_basis.z).dot(frente) < -0.5, "R3 olha para trás")
	_aperta(JOY_BUTTON_RIGHT_STICK, false)
	# poderes: LT mostra, a cruz usa
	_eixo(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _espera(0.1)
	_confere(jogo.tela._poderes.visible, "LT mostra os poderes")
	await _foto("controle_poderes")
	_eixo(JOY_AXIS_TRIGGER_LEFT, 0.0)
	var usou := [-1]
	var conta := func(_p, _d): usou[0] = 1
	jogo.poderes.usou.connect(conta)
	j.efeitos.limpar()
	await _botao(JOY_BUTTON_DPAD_UP)
	await _espera(0.2)
	_confere(usou[0] == 1 or jogo.tela._fala_t > 0.0, "seta para cima usa o primeiro poder")
	jogo.poderes.usou.disconnect(conta)
	await _mira(j, l)

func _mira(j: Personagem, l: JogadorLocal) -> void:
	## Com arma: LT mira e gruda em quem está perto do centro, RT atira, B recarrega.
	var id: String = Armas.ordem.filter(func(a): return Armas.tabela[a].pose == "curta" and int(Armas.tabela[a].pente) > 0)[0]
	jogo.armas.dar(j, id)
	var b := Partida.bolsa(j)
	b.itens[id].reserva = 40
	j.comando.sacar = id
	await _espera(0.3)
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	l.virar_para(0.0)
	await _espera(0.5)
	var gente := get_tree().get_nodes_in_group("pedestres")  # quem passa na frente não pode roubar a mira do teste
	for g in gente:
		g.remove_from_group("pedestres")
	var alvo := Personagem.new()
	alvo.id = "kevin"
	jogo.add_child(alvo)
	var frente := Vector3.FORWARD.rotated(Vector3.UP, l._giro)
	alvo.global_position = j.global_position + frente.rotated(Vector3.UP, 0.18) * 7.0 + Vector3(0, 0.1, 0)
	await _espera(0.3)
	for g in get_tree().get_nodes_in_group("pedestres"):  # e quem apareceu nesse meio tempo
		g.remove_from_group("pedestres")
		gente.append(g)
	_eixo(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _espera(0.6)
	var erro := (-l.camera.global_basis.z).angle_to(alvo.global_position + Vector3(0, 1, 0) - l.camera.global_position)
	_confere(l._trava == alvo and erro < 0.05, "LT mira e gruda em quem está perto", "%.3f rad, em %s" % [erro, l._trava])
	_eixo(JOY_AXIS_RIGHT_X, 1.0)
	await _espera(0.2)
	_eixo(JOY_AXIS_RIGHT_X, 0.0)
	_confere(l._trava == null, "a alavanca direita solta a mira")
	for g in gente:
		if is_instance_valid(g):
			g.add_to_group("pedestres")
	var tinha := int(b.itens[id].pente)
	_eixo(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _espera(0.2)
	_eixo(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _espera(0.5)
	_confere(int(b.itens[id].pente) < tinha, "RT atira", "%d de %d" % [b.itens[id].pente, tinha])
	await _botao(JOY_BUTTON_B)
	await _espera(float(Armas.tabela[id].recarga) + 0.6)
	_confere(int(b.itens[id].pente) == int(Armas.tabela[id].pente) and j.acao != "soco", "B recarrega", b.itens[id].pente)
	_eixo(JOY_AXIS_TRIGGER_LEFT, 0.0)
	# LB abre a roda de armas; em cima ficam as mãos
	_aperta(JOY_BUTTON_LEFT_SHOULDER, true)
	_eixo(JOY_AXIS_RIGHT_Y, -1.0)
	await _espera(0.2)
	var abriu := l.roda
	_aperta(JOY_BUTTON_LEFT_SHOULDER, false)
	_eixo(JOY_AXIS_RIGHT_Y, 0.0)
	await _espera(0.2)
	_confere(abriu and b.mao == "", "LB abre a roda de armas, e soltar guarda", b.mao)
	alvo.queue_free()
	Partida.procurado = 0.0

func _nomes(t: Tela) -> void:
	_confere(Controles.no_controle and Controles.nome("usar") == "Y" and Controles.texto("{usar} entra, {mapa} abre.") == "Y entra, Menu abre.", "a tela fala os botões do controle", Controles.texto("{usar} entra, {mapa} abre."))
	Controles.play = true
	Controles._falas.clear()
	_confere(Controles.nome("usar") == "triângulo", "e os do PlayStation")
	Controles.play = false
	Controles._falas.clear()
	t.falar("{usar} entra nos carros.", 9.0)
	_confere(t._txt.fala.text == "Y entra nos carros.", "a fala sai com o botão", t._txt.fala.text)
	await _tecla(KEY_F8)
	await _espera(0.1)
	_confere(t._txt.fala.text == "E entra nos carros.", "e troca sozinha quando se volta ao teclado", t._txt.fala.text)
	_aperta(JOY_BUTTON_LEFT_STICK, true)
	_aperta(JOY_BUTTON_LEFT_STICK, false)
	await _espera(0.1)
	jogo.local._agachado = false
	var faltam := []
	for g in Paginas.LISTA:
		for q in g[1]:
			if not Controles.NOMES.has(q[1]) or Controles.escrito(Controles.botao(q[1])) == "":
				faltam.append(q)
	_confere(faltam.is_empty(), "toda ação da aba Controles tem tecla e botão", faltam)
	# nenhum texto do jogo cita uma ação que não existe
	var ruins := []
	for f in ["missoes", "poderes", "servicos", "armas"]:
		var x := Controles.texto(FileAccess.get_file_as_string("res://dados/%s.json" % f).replace("{\"", "").replace("{\n", ""))
		var re := RegEx.create_from_string("\\{[a-z_0-9]+\\}")
		for m in re.search_all(x):
			ruins.append(m.get_string())
	_confere(ruins.is_empty(), "os textos dos dados só citam ações que existem", ruins)

func _menus(t: Tela) -> void:
	## Os menus sem mouse: a cruz anda, A aperta, B sai.
	await _botao(JOY_BUTTON_START)
	await _espera(0.2)
	await _botao(JOY_BUTTON_A)
	_confere(t.ponto != Vector3.INF, "no mapa, A marca o meio da tela")
	t.ponto = Vector3.INF
	var z := t._mapa._quer
	_eixo(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _espera(0.4)
	_eixo(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_confere(t._mapa._quer > z * 1.2, "e o gatilho direito aproxima", "%.2f de %.2f" % [t._mapa._quer, z])
	await _foto("controle_mapa")
	t._mapa.trocar_aba(2)
	var nav: Navegador = t._mapa._pagina.nav
	await _espera(0.1)
	var antes: Control = nav.em
	await _botao(JOY_BUTTON_DPAD_DOWN)
	await _espera(0.1)
	_confere(nav.em != null and nav.em != antes, "a cruz desce na aba Turma")
	await _foto("controle_turma")
	t._mapa.trocar_aba(4)
	await _espera(0.1)
	var passou := {}
	for i in 30:
		await _botao(JOY_BUTTON_DPAD_DOWN, 0.03)
		if is_instance_valid(nav.em):
			passou[String(nav.em.name)] = true
	var acha: Array = nav.paradas().filter(func(c): return c.name == "rede_ip")
	_confere(passou.size() > 7 and acha.size() == 1, "a cruz passa pelos ajustes", passou.keys())
	await _foto("controle_ajustes")
	nav.em = acha[0]
	await _botao(JOY_BUTTON_A)
	await _espera(0.1)
	nav.em = nav.paradas().filter(func(c): return c.text == "7")[0]
	var campo: LineEdit = acha[0]
	campo.text = ""
	await _botao(JOY_BUTTON_A)
	_confere(campo.text == "7", "o IP se escreve no teclado de números", campo.text)
	await _foto("controle_numeros")
	campo.text = ""
	await _botao(JOY_BUTTON_B)
	await _espera(0.1)
	_confere(t.mapa_aberto and nav._teclado == null, "B fecha o teclado de números e fica no menu")
	t._mapa.trocar_aba(5)
	await _espera(0.1)
	await _foto("controle_lista")
	await _botao(JOY_BUTTON_B)
	await _espera(0.2)
	_confere(not t.mapa_aberto, "B sai do menu")
	# balcão de loja
	var p: PainelArmas = jogo.armas.painel
	if p:
		p.abrir(jogo.jogador)
		await _espera(0.1)
		var qual: String = p.escolhida
		await _botao(JOY_BUTTON_DPAD_DOWN)
		await _espera(0.1)
		_confere(p.escolhida != qual, "a cruz escolhe na loja de armas", p.escolhida)
		await _botao(JOY_BUTTON_B)
		await _espera(0.1)
		_confere(not p.visible, "B sai da loja")
