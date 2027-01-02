extends ParteRobo
## Tela cheia: o pacote do Windows abre assim, a escolha fica guardada, F11 e Alt+Enter alternam, e a abertura cabe
## em tela larga e em tela alta.

func _init() -> void:
	ordem = 2
	precisa_da_cidade = false

func _tecla(k: Key, alt := false) -> void:
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.alt_pressed = alt
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.05)

func jogar() -> void:
	var era := [Ajustes.arquivo, Ajustes.tela_cheia]
	var p := FileAccess.get_file_as_string("res://export_presets.cfg")
	var w := p.substr(p.find("name=\"Windows\""))
	_confere("custom_features=\"cheia\"" in w.left(400) and int(ProjectSettings.get_setting("display/window/size/mode.cheia", 0)) == DisplayServer.WINDOW_MODE_FULLSCREEN, "o pacote do Windows já abre em tela cheia, sem piscar janela")
	_confere(not "cheia" in p.left(p.find("name=\"Windows\"")) and not OS.has_feature("cheia") and not era[1], "navegador e robô ficam em janela")
	Ajustes.arquivo = "user://robo_janela.json"
	var f := FileAccess.open(Ajustes.arquivo, FileAccess.WRITE)
	f.store_string('{"volume": 1.0, "tela_cheia": false}')
	f.close()
	Ajustes.tela_cheia = true
	Ajustes.carregar()
	_confere(Ajustes.tela_cheia, "ajuste de antes, que ninguém escolheu, não tira da tela cheia")
	await _tecla(KEY_F11)
	_confere(not Ajustes.tela_cheia, "F11 passa para janela")
	Ajustes.tela_cheia = true
	Ajustes.carregar()
	_confere(not Ajustes.tela_cheia, "e a escolha fica guardada")
	await _tecla(KEY_ENTER)
	_confere(not Ajustes.tela_cheia, "Enter sozinho não mexe")
	await _tecla(KEY_ENTER, true)
	_confere(Ajustes.tela_cheia, "Alt+Enter volta para a tela cheia")
	DirAccess.remove_absolute(Ajustes.arquivo)
	Ajustes.arquivo = era[0]
	Ajustes.tela_cheia = era[1]
	await _abertura()

func _abertura() -> void:
	var janela := get_window().size
	var c := Cartazes.new()
	get_tree().root.add_child(c)
	for tam in [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(2560, 1080), Vector2i(1024, 768)]:
		get_window().size = tam
		c._entra.visible = true
		for k in 20:
			await get_tree().process_frame
		var tela := get_viewport().get_visible_rect()
		var ruim := []
		for l: Label in c._tudo.find_children("*", "Label", true, false):
			if not tela.encloses(l.get_global_rect()):
				ruim.append([l.text.left(20), l.get_global_rect()])
		var q := c._telas[c._frente]
		if not q.get_global_rect().grow(1.0).encloses(tela) or absf(q.size.aspect() - q.texture.get_size().aspect()) > 0.01:
			ruim.append(["quadro não cobre", q.get_global_rect()])
		if q.texture == c.quadros[0] and q.get_global_rect().position.x < -q.size.x * 0.035 and tam.x > 1024:
			ruim.append(["corta o Danilo", q.get_global_rect()])
		_confere(ruim.is_empty(), "a abertura cabe em %dx%d, sem esticar" % [tam.x, tam.y], ruim if ruim else tela.size)
		if fotos:
			RenderingServer.render_loop_enabled = true
			for k in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://testes/fotos/janela_%dx%d.png" % [tam.x, tam.y])
	c.queue_free()
	get_window().size = janela
