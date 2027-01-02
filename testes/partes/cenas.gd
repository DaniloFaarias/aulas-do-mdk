extends ParteRobo
## As cutscenes. "-- cenas 1de4" faz só a primeira quarta parte.

func _init() -> void:
	ordem = 4

func jogar() -> void:
	var p := jogo.jogador
	if p.carro:
		p.sair()
	Partida.missao = ""
	Partida.procurado = 0.0
	for m in Partida.missoes:
		_confere(Partida.cenas.has(m + "_inicio") and Partida.cenas.has(m + "_fim"), "missão %s tem começo e fim filmados" % m)
	var mundo := p.get_world_3d().direct_space_state
	var fatia := _fatia()
	var qual := -1
	for id: String in Partida.cenas:
		qual += 1
		if qual % fatia[1] != fatia[0] - 1:
			continue
		jogo.ceu.hora = 22.5 if id.begins_with("primeira") else 11.0
		_por(jogo.cidade.pontos[Partida.cenas[id].ancora])
		Partida.puxou = p
		p.vida = 100000.0  # idem: a espera é de madrugada
		await _espera(4.5 if id == "primeira_noite_inicio" else 0.5)
		p.vida = 100.0
		var de := p.global_position
		Partida.abrir_cena(id)
		var planos: Array = Partida.cenas[id].planos
		var previsto := 0.0
		var ruim: Array[String] = []
		for k in planos.size():
			previsto += jogo.cena.dura(planos[k])  # a voz pode esticar o plano
			if planos[k].has("fala") and planos[k].tempo < 1.2 + planos[k].fala.length() / 17.0:
				ruim.append("plano %d curto para ler" % k)
		var levou := 0.0
		var viu := -1
		p.comando.mover = Vector2(0, 1)  # andar não vale durante a cena
		while Partida.cena != "" and levou < previsto + 3.0:
			await get_tree().process_frame
			_tempo += 1.0 / 60.0
			var c := jogo.cena
			levou = maxf(levou + 0.0001, c._total)  # o relógio da cena: tirar foto também gasta quadros
			if Partida.cena == "" or c.plano < 0:
				break
			var d: Dictionary = planos[c.plano]
			var olho := c.camera.global_position
			var ponto := PhysicsShapeQueryParameters3D.new()
			ponto.shape = SphereShape3D.new()
			ponto.shape.radius = 0.15
			ponto.collision_mask = 1
			ponto.transform.origin = olho
			if not mundo.intersect_shape(ponto, 1).is_empty() and not "plano %d com a câmera na parede" % c.plano in ruim:
				ruim.append("plano %d com a câmera na parede" % c.plano)
			if c._t > float(d.tempo) * 0.6 and viu != c.plano:
				viu = c.plano
				for n in c.atores:
					if c.atores[n].no.visible and c.atores[n].no.global_position.distance_to(olho - Vector3(0, 1.3, 0)) < 0.9:
						ruim.append("plano %d com %s colado na câmera" % [viu, n])
				if d.has("quem") and not d.get("voz", false):
					var rosto: Vector3 = c.atores[d.quem].no.global_position + Vector3(0, 1.4, 0)
					var tela := c.camera.unproject_position(rosto) / get_viewport().get_visible_rect().size
					if c.camera.is_position_behind(rosto) or tela.x < 0.08 or tela.x > 0.92 or tela.y < 0.15 or tela.y > 0.85:
						ruim.append("plano %d não mostra quem fala (%.2f, %.2f)" % [viu, tela.x, tela.y])
					elif mundo.intersect_ray(PhysicsRayQueryParameters3D.create(olho, rosto, 1)):
						ruim.append("plano %d com algo na frente de quem fala" % viu)
					for n in c.atores:  # nem outro ator pode tapar
						var no: Node3D = c.atores[n].no
						if n != d.quem and no.visible and c.atores[n].anim:
							var perto := Geometry3D.get_closest_point_to_segment(no.global_position + Vector3(0, 1.4, 0), olho, rosto)
							if perto.distance_to(no.global_position + Vector3(0, 1.4, 0)) < 0.38:
								ruim.append("plano %d com %s tapando quem fala" % [viu, n])
					var costas: float = (c.atores[d.quem].no.global_basis * Vector3.FORWARD).dot((olho - rosto).normalized())
					if costas < 0.1:
						ruim.append("plano %d mostra as costas de quem fala" % viu)
				var alto := get_viewport().get_visible_rect().size
				for f in 2:
					if jogo.tela._faixas[f].size.y < alto.y * 0.1 or jogo.tela._faixas[f].size.x < alto.x * 0.99:
						ruim.append("plano %d sem faixa preta" % viu)
				if fotos:
					await _foto("cena_%s_%d" % [id, viu])
		p.comando.mover = Vector2.ZERO
		_confere(absf(levou - previsto - Cena.PISCA) < 0.3, "cena %s vai até o fim" % id, "%.1f s, %d planos" % [levou, planos.size()])
		_confere(ruim.is_empty(), "cena %s bem filmada" % id, ", ".join(ruim))
		_confere(_livre() and Vector2(p.global_position.x - de.x, p.global_position.z - de.z).length() < 0.1, "cena %s devolve o controle" % id, "cena '%s', corpo visível %s, vida %.0f, radar %s, saiu %s do lugar, carro mais perto a %.1f m" % [Partida.cena, p.visible, p.vida, jogo.tela._radar.visible, p.global_position - de, _carro_perto(p)])
	# caído, ninguém começa missão; o hospital vem depois
	jogo.ceu.hora = 18.0
	_por(jogo.cidade.pontos["mercado"])
	await _espera(0.3)
	p.levar_dano(1000.0)
	await _usa()
	_confere(p.vida == 0.0 and Partida.missao == "" and Partida.cena == "", "caído não começa missão", Partida.missao)
	for k in 60:
		await get_tree().create_timer(0.1).timeout
		if p.vida > 0.0:
			break
	_confere(p.vida == 100.0 and p.global_position.distance_to(jogo.cidade.pontos.get("leito", jogo.cidade.pontos["hospital"])) < 2.0, "acorda no hospital")
	await _espera(0.5)  # chega um pouco acima do chão
	# quem puxa a missão pode ser quem já está na cena
	jogo.trocar("kevin")
	Partida.abrir_cena("capacete_inicio")
	await _espera(0.2)
	var papel := jogo.cena._papel("jogador")
	_confere(papel != "kevin" and Partida.personagens.has(papel), "Kevin não conversa com ele mesmo", papel)
	p.levar_dano(50.0)
	_confere(p.vida == 100.0, "ninguém se machuca durante a cena")
	# carro do trânsito que parou em cima do jogador escondido não pode empurrá-lo depois
	var lugar := p.global_position
	var intruso := jogo.transito.criar("hatch", lugar + Vector3(0.4, 0.1, 0), 0.0)
	intruso.do_transito = true
	# teclado de verdade pula
	await _espera(0.5)
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_SPACE
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.1)
	await _espera(0.5)
	_confere(_livre(), "Espaço pula a cena")
	_confere(p.global_position.distance_to(lugar) < 0.1, "carro em cima do jogador não o empurra depois da cena", "%.2f m" % p.global_position.distance_to(lugar))
	if is_instance_valid(intruso):
		intruso.free()
	# o relógio da missão espera a cena, e quem chega de carro continua no carro
	var c := jogo.transito.criar("hatch", jogo.cidade.pontos["praca"] + Vector3(0, 0.1, 2), 0.0)
	p.entrar(c)
	await _espera(0.2)  # senta antes, senão ele ainda está no Atacadão
	c.velocidade = 12.0
	Partida.missao = "regra67"
	Partida.passo = 1
	Partida.tempo = 30.0
	Partida.abrir_cena("regra67_inicio")
	await _espera(1.0)
	_confere(Partida.tempo == 30.0 and not c.visible and c.velocidade == 0.0, "relógio e carro esperam a cena")
	p.comando.pular = true
	await _espera(0.6)
	_confere(_livre() and p.carro == c and c.visible and Partida.tempo < 30.0, "carro volta depois da cena", "livre %s, no carro %s, carro visível %s, tempo %.1f, missão %s, cena %s" % [_livre(), p.carro == c, c.visible, Partida.tempo, Partida.missao, Partida.cena])
	Partida.terminar(false)
	p.sair()
	jogo.trocar("danilo")
