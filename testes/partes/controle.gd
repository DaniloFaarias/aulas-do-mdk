extends ParteRobo
## Controle de videogame: alavanca esquerda anda, direita gira a câmera, A pula, Y entra no carro,
## gatilho direito acelera, Start abre o mapa e B fecha. Os eventos vão pela fila de entrada, como os de um controle.

func _init() -> void:
	ordem = 5

func _eixo(eixo: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = eixo
	e.axis_value = v
	Input.parse_input_event(e)

func _botao(b: JoyButton, dura := 0.05) -> void:
	for liga in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(dura)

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
	_botao(JOY_BUTTON_A)
	for i in 30:
		await get_tree().physics_frame
		pulou = pulou or j.global_position.y > y0 + 0.3
	_confere(pulou, "A pula")
	await _espera(1.0)
	var t := jogo.tela
	await _botao(JOY_BUTTON_START)
	await _espera(0.2)
	_confere(t.mapa_aberto, "Start abre o mapa")
	await _botao(JOY_BUTTON_RIGHT_SHOULDER)
	_confere(t._mapa.aba == 1, "RB passa para a próxima aba")
	await _botao(JOY_BUTTON_B)
	await _espera(0.2)
	_confere(not t.mapa_aberto, "B fecha o mapa")
	# carro: Y entra, gatilho direito acelera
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
		_confere(c.velocidade > 3.0, "gatilho direito acelera", "%.1f m/s" % c.velocidade)
		_eixo(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		_eixo(JOY_AXIS_TRIGGER_LEFT, 1.0)
		var tf := 0.0
		while c.velocidade > 0.3 and tf < 4.0:
			await get_tree().physics_frame
			tf += 1.0 / 60.0
		_eixo(JOY_AXIS_TRIGGER_LEFT, 0.0)
		_confere(absf(c.velocidade) < 1.0, "gatilho esquerdo freia", "%.1f m/s" % c.velocidade)
		_eixo(JOY_AXIS_TRIGGER_LEFT, 0.0)
		await _espera(0.5)
		await _botao(JOY_BUTTON_Y)
		await _espera(0.5)
	_confere(j.carro == null, "Y sai do carro")
	c.queue_free()
	l.set_physics_process(false)
	j.comando.mover = Vector2.ZERO
