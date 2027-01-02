extends ParteRobo
## A caixinha de dicas: aparece quando serve, uma vez só, com a tecla certa, sem tapar nada e sem voltar depois de salva.

var _d: Dicas

func _init() -> void:
	ordem = 48

func _ate(id: String, lim := 4.0) -> bool:
	## Espera esta dica aparecer; para as outras não passarem na frente, elas contam como já vistas.
	_so(id)
	_d._fechar()
	_d._folga = 0.0
	_d._sem = 99.0
	jogo.tela._fala_t = 0.0
	jogo.tela._grande_t = 0.0
	var t := 0.0
	while _d.atual != id and t < lim:
		await _espera(0.1)
		t += 0.1
	return _d.atual == id and _d.visible and _d.is_visible_in_tree()

func _so(id: String) -> void:
	Partida.dicas = Dicas.tabela.keys().filter(func(k): return k != id)

func _carro(tipo: String) -> Carro:
	var c := jogo.transito.criar(tipo, jogo.cidade.nasce + Vector3(0, 0.3, 40), 0.0)
	jogo.transito.largar(c)
	jogo.jogador.entrar(c)
	return c

func jogar() -> void:
	var j := jogo.jogador
	var t := jogo.tela
	_d = t.dicas
	jogo.ceu.hora = 12.0
	jogo.inspetor.dormir()
	Ajustes.dicas = true
	Controles._usar_controle(false)

	# os dados
	var ruins := []
	for id: String in Dicas.carregar():
		var d: Dictionary = Dicas.tabela[id]
		if "{" in d.get("texto", "") or d.get("texto", "").length() > 130:
			ruins.append([id, "texto"])
		for l in d.get("teclas", []):
			for a in l[0].split(" "):
				if not Controles.NOMES.has(a):
					ruins.append([id, a])
		if not ('"%s": return' % d.quando) in FileAccess.get_file_as_string("res://scripts/interface/dicas.gd"):
			ruins.append([id, d.quando])
		for k: String in Codigos.carregar():
			if k in str(d).to_upper():
				ruins.append([id, "conta um código"])
	_confere(Dicas.tabela.size() >= 25 and ruins.is_empty(), "toda dica tem situação e teclas que existem", ruins)

	# a primeira vez
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	Partida.dicas.clear()
	_d._fechar()
	t._fala_t = 0.0
	t._grande_t = 0.0
	await _espera(2.5)
	_confere(_d.atual == "andar" and "W A S D" in _d.textos(), "começou a jogar: ensina a andar", _d.textos())
	await _foto("dica_andar")
	t.abrir_mapa(true)
	var faltava := _d._t
	for k in 30:
		await get_tree().process_frame
	_confere(not _d.is_visible_in_tree() and is_equal_approx(_d._t, faltava), "no mapa a caixinha some e espera")
	t.abrir_mapa(false)
	await _espera(0.2)
	_confere(_d.atual == "andar" and _d.is_visible_in_tree(), "e volta depois")
	await _espera(Dicas.tempo_de_ler("andar") + 0.5)
	_confere(_d.atual != "andar" and "andar" in Partida.dicas, "some sozinha")
	var vistas := Partida.dicas.duplicate()
	for k in 30:
		await _espera(1.0)
	_confere(Partida.dicas.size() > vistas.size() and Partida.dicas.count("andar") == 1, "vêm as outras, e nenhuma repete", Partida.dicas)

	# espera a fala e a cena
	_so("andar")
	_d._fechar()
	t.falar("Alguém está falando.", 2.0)
	await _espera(1.6)
	_confere(_d.atual == "", "espera a fala acabar")
	await _espera(1.5)
	_confere(_d.atual == "andar", "e aí aparece")

	# troca de tecla para botão com ela na tela
	Controles._usar_controle(true)
	await _espera(0.1)
	_confere(not "W A S D" in _d.textos() and _d._dentro.find_children("*", "PanelContainer", true, false).is_empty(), "pegou o controle: vira o desenho do botão", _d.textos())
	await _foto("dica_controle")
	Controles._usar_controle(false)
	await _espera(0.1)
	_confere("W A S D" in _d.textos(), "largou: volta a tecla")

	await _situacoes()
	await _lugar()

	# ajustes
	_so("andar")
	_d._fechar()
	Ajustes.dicas = false
	await _espera(3.0)
	_confere(_d.atual == "", "desligadas nos ajustes, não aparecem")
	Ajustes.dicas = true
	Partida.dicas = ["andar", "mapa"]
	_d.de_novo()
	_confere(Partida.dicas.is_empty(), "ver de novo esquece o que já saiu")
	t.abrir_mapa(true)
	t._mapa.trocar_aba(4)
	await get_tree().process_frame
	_confere(t._mapa.find_children("dicas_*", "Button", true, false).size() == 3, "os botões estão nos ajustes")
	t.abrir_mapa(false)

	# o jogo salvo
	var antes := [Partida.arquivo, Partida.salvar]
	Partida.arquivo = "user://robo_dicas.json"
	Partida.salvar = true
	Partida.dicas = ["andar", "carro"]
	Partida._guardar()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Partida.arquivo))
	_confere(d.get("dicas", []) == ["andar", "carro"], "o que já saiu fica no jogo salvo", d.get("dicas"))
	DirAccess.remove_absolute(Partida.arquivo)
	Partida.arquivo = antes[0]
	Partida.salvar = antes[1]
	Partida.dicas = Dicas.tabela.keys()
	_d._fechar()

func _situacoes() -> void:
	var j := jogo.jogador
	var casa := jogo.cidade.nasce + Vector3(0, 0.1, 1.5)
	var c := _carro("besouro")
	_confere(await _ate("carro") and not _d.serve("moto") and not _d.serve("a_pe"), "entrou no carro: ensina a dirigir", _d.atual)
	await _foto("dica_carro")
	Partida.nitro = 3
	_confere(await _ate("nitro"), "com nitro no carro")
	Partida.nitro = 0
	_confere(not _d.serve("nitro"), "sem nitro, não")
	_confere(await _ate("radio"), "rádio e buzina")
	j.sair()
	_confere(_d.serve("perto_de_carro"), "do lado do carro, a pé")
	c.queue_free()
	c = _carro("moto")
	_confere(await _ate("moto") and not _d.serve("carro"), "na moto")
	j.sair()
	c.queue_free()
	c = _carro("taxi")
	_confere(await _ate("bico"), "no táxi, conta do bico")
	j.sair()
	c.queue_free()
	_por(casa)
	await _espera(0.3)
	Partida.procurado = 2.0
	_confere(await _ate("procurado"), "procurado")
	_so("mapa")
	_d._fechar()
	_d._sem = 99.0
	await _espera(2.0)
	_confere(_d.atual == "", "no aperto, a dica calma espera")
	Partida.procurado = 0.0
	jogo.armas.dar(j, "pistola")
	_confere(await _ate("arma"), "com arma")
	await _foto("dica_arma")
	j.pegar_mochila()
	_confere(await _ate("jetpack") and "K" in _d.textos(), "com o jetpack", _d.textos())
	j.largar_mochila()
	jogo.ceu.hora = 21.0
	await _espera(0.2)
	_confere(await _ate("lanterna"), "de noite, a lanterna")
	jogo.ceu.hora = 12.0
	await _espera(0.2)
	var i := jogo.inspetor
	var era := i.global_position
	i.acordar()
	i.global_position = j.global_position + Vector3(0, 0.2, -6)
	i.presa = j
	i.estado = Inspetor.Estado.PERSEGUE
	_confere(_d.serve("inspetor"), "inspetor vindo para cima")
	i.dormir()
	i.global_position = era
	_confere(not _d.serve("inspetor"), "e sem ele, não")
	for l in [["fliperama", "fliperama"], ["mercado", "loja"]]:
		_por(jogo.cidade.pontos[l[0]])
		_confere(_d.serve(l[1]), "perto de %s" % l[0])
	_por(casa)
	_confere(not _d.serve("fliperama") and not _d.serve("nadando") and not _d.serve("ja_jogou"), "longe de tudo, nada disso")
	for k in ["barcos", "aeronaves"]:
		for n: Carro in get_tree().get_nodes_in_group("usaveis").filter(func(x): return x is Barco if k == "barcos" else x is Aeronave):
			if n.motorista:
				continue
			j.entrar(n)
			var qual := "barco" if n is Barco else ("helicoptero" if (n as Aeronave).heli() else "aviao")
			_confere(_d.serve(qual) and not _d.serve("carro"), "pilotando: %s" % qual)
			j.sair()
			if k == "barcos":
				break
	_por(casa)
	await _espera(0.3)

func _lugar() -> void:
	## Nada embaixo dela, nos dois tamanhos de tela, no teclado e no controle, com tudo à mostra.
	var t := jogo.tela
	var janela := get_window().size
	var base := get_window().content_scale_size
	var painel: Control = jogo.radio._painel
	jogo.radio._nome.text = "Rádio Quebrada FM"
	jogo.radio._musica.text = "Uma música com nome bem comprido, ao vivo"
	jogo.radio._vinheta.text = "Roda do mouse troca. Segure B para escolher na roda."
	jogo.radio.set_process(false)
	painel.visible = true
	for tam in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(2560, 1080)]:
		get_window().size = tam
		get_window().content_scale_size = base
		for controle in [false, true]:
			Controles._usar_controle(controle)
			var ruim := []
			var maior := 0.0
			for id: String in Dicas.tabela:
				_d.mostrar(id)
				t.grande("MISSÃO CUMPRIDA!\nR$ 2.350", 5.0)
				t.falar("Uma fala comprida o bastante para ocupar duas linhas do painel de baixo, que é onde ela costuma ficar quando alguém tem muito a dizer.", 5.0)
				t._ve_poderes = 9.0
				t._missao.visible = true
				for k in 3:
					await get_tree().process_frame
				var r := _d.get_global_rect()
				maior = maxf(maior, r.size.y)
				if not get_viewport().get_visible_rect().encloses(r):
					ruim.append([id, "sai da tela", r])
				for o in [t._estado, t._missao, t._radar, t._titulo, t._fala, t._dica, t._poderes, t._txt.bairro, painel]:
					if o.is_visible_in_tree() and r.intersects(o.get_global_rect()):
						ruim.append([id, o.name, r, o.get_global_rect()])
			_confere(ruim.is_empty(), "não tapa nada em %dx%d, %s" % [tam.x, tam.y, "controle" if controle else "teclado"], ruim.slice(0, 3) if ruim else "a maior tem %d px" % maior)
	Controles._usar_controle(false)
	get_window().size = janela
	get_window().content_scale_size = base
	painel.visible = false
	jogo.radio.set_process(true)
	t._ve_poderes = 0.0
	t._grande_t = 0.0
	t._fala_t = 0.0
