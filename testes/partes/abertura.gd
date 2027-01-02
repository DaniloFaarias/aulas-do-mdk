extends ParteRobo
## A abertura de verdade: os quadros pintados passam com a música tema, a cidade carrega por trás e assume no fim.

func _init() -> void:
	ordem = 1
	precisa_da_cidade = false

func jogar() -> void:
	var arvore := get_tree()
	var era := arvore.current_scene
	var a: Abertura = (load("res://cenas/abertura.tscn") as PackedScene).instantiate()
	add_child(a)
	await _espera(0.5)
	var c := a.cartazes
	_confere(c != null and c.is_inside_tree() and c.quadros.size() >= 8, "há quadros para mostrar", c.quadros.size() if c else 0)
	_confere(c._musica.playing and c._musica.stream.resource_path == Cartazes.MUSICA, "a música tema toca")
	_confere(c._dica.text != "" and not "{" in c._dica.text, "com uma dica embaixo", c._dica.text)
	for d in Cartazes.DICAS:
		if "{" in Controles.texto(d):
			_confere(false, "dica com ação que não existe", d)
	RenderingServer.render_loop_enabled = true
	await _foto_daqui("abertura_1")
	var viu := {}
	var j: Jogo = null
	var t := 0.0
	while is_instance_valid(c) and t < 60.0:
		viu[c.qual] = true
		if not j and arvore.current_scene is Jogo:
			j = arvore.current_scene
			_confere(c.layer > 50 and j.jogador.em_cena and j.local.process_mode == Node.PROCESS_MODE_DISABLED, "a cidade sobe por trás, e ninguém joga às cegas")
		if fotos and is_instance_valid(c) and c.pronto and c._q > 1.5 and c._some < 0.0 and not viu.has("foto"):
			viu["foto"] = true
			await _foto_daqui("abertura_2")
		await arvore.process_frame
		t += get_process_delta_time()
	_confere(j != null, "a cidade abriu")
	_confere(viu.size() >= 2 and t >= Cartazes.MINIMO - 1.0, "passou mais de um quadro", "%d em %.1f s" % [viu.size(), t])
	if not j:
		return
	_confere(not is_instance_valid(a) and not j.jogador.em_cena and j.local.process_mode == Node.PROCESS_MODE_INHERIT, "no fim, o controle é de quem joga")
	_confere(j.tela._fala_t > 5.0, "e o recado de boas-vindas ainda está na tela", "%.1f s" % j.tela._fala_t)
	await _foto_daqui("abertura_3")
	j.queue_free()
	arvore.current_scene = era
	await arvore.process_frame
	await _jogo_novo(era)

func _jogo_novo(era: Node) -> void:
	## Como quem abre pela primeira vez: sem jogo salvo, a abertura entrega direto no prólogo. E recomeçar também.
	var arvore := get_tree()
	var antes := [Partida.arquivo, Partida.salvar]
	Partida.arquivo = "user://robo_abertura.json"
	DirAccess.remove_absolute(Partida.arquivo)
	Partida.salvar = true
	Partida.feitas = []
	var a: Abertura = (load("res://cenas/abertura.tscn") as PackedScene).instantiate()
	add_child(a)
	await _espera(0.5)
	var c := a.cartazes
	var t := 0.0
	while is_instance_valid(c) and t < 60.0:
		await arvore.process_frame
		t += get_process_delta_time()
	await _espera(1.0)
	_confere(Partida.cena == "prologo_role_inicio" and Partida.missao == "prologo_role", "sem jogo salvo, abre direto no prólogo", [Partida.cena, Partida.missao])
	await _foto_daqui("abertura_prologo")
	arvore.reload_current_scene()
	await _espera(2.0)
	_confere(arvore.current_scene is Jogo and Partida.cena == "prologo_role_inicio", "recomeçar também cai no prólogo", [Partida.cena, Partida.missao])
	arvore.current_scene.queue_free()
	arvore.current_scene = era
	await arvore.process_frame
	DirAccess.remove_absolute(Partida.arquivo)
	Partida.arquivo = antes[0]
	Partida.salvar = antes[1]
	Partida.zerar()

func _foto_daqui(nome: String) -> void:
	if not fotos:
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	get_viewport().get_texture().get_image().save_png("res://testes/fotos/%s.png" % nome)
