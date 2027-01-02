extends ParteRobo
## A chuva: o céu fecha, as gotas caem só a céu aberto, a pista escorrega, tem menos gente, e tudo seca depois.

func _init() -> void:
	ordem = 45

func _retrato(nome: String) -> void:
	## As gotas só andam em quadro desenhado: desenha um pouco antes de fotografar.
	await _espera(1.0)
	if fotos:
		RenderingServer.render_loop_enabled = true
		for k in 45:
			await get_tree().process_frame
	await _foto(nome)

func jogar() -> void:
	var j := jogo.jogador
	var ceu := jogo.ceu
	var ch := jogo.chuva
	ceu.hora = 14.0
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	await _espera(0.5)
	var sol := ceu._sol.light_energy
	var c := jogo.transito.criar("besouro", jogo.cidade.nasce + Vector3(0, 0, 40), 0.0)
	j.entrar(c)
	var seca := c.aderencia()
	j.sair()
	var gente := Rotina.quantos("gente", 12.0, "avenida", "Centro")
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	_confere(not ch._gotas.emitting and ceu.molhado == 0.0, "tempo aberto, nada cai")
	_confere(jogo.codigos.tentar("CHOVECEBOLA"), "o código chama o temporal")
	await _espera(20.0)
	_confere(ceu.chuva > 0.99 and ceu.molhado > 0.9, "a nuvem fecha e o chão molha", [ceu.chuva, ceu.molhado])
	_confere(ceu._sol.light_energy < sol * 0.5, "o sol some atrás da nuvem", [sol, ceu._sol.light_energy])
	_confere(ch._gotas.emitting and ch.coberto < 0.1, "as gotas caem a céu aberto", ch.coberto)
	_confere(jogo.sons._tocadores.chuva.volume_db > -20.0 and jogo.sons._tocadores.chuva.playing, "ouve-se a chuva", jogo.sons._tocadores.chuva.volume_db)
	_confere(float(Obra.mats.asfalto.get_shader_parameter("molhado")) > 0.9, "o asfalto brilha")
	_confere(Rotina.quantos("gente", 12.0, "avenida", "Centro") < gente * 0.6, "na chuva tem menos gente na rua", [gente, Rotina.quantos("gente", 12.0, "avenida", "Centro")])
	j.entrar(c)
	_confere(c.aderencia() < seca * 0.85, "a pista molhada escorrega", [seca, c.aderencia()])
	j.sair()
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	var trovoes := [0]
	ceu.trovejou.connect(func(_l): trovoes[0] += 1)
	ceu.relampago()
	_confere(trovoes[0] == 1 and ceu.clarao == 1.0, "relampeja e troveja")
	await _retrato("chuva_dia")
	ceu.hora = 20.0
	await _retrato("chuva_noite")
	ceu.hora = 14.0
	jogo.interiores.garantir("hospital")
	_por(jogo.cidade.pontos["leito"])
	await _espera(1.5)
	_confere(ch.coberto > 0.9 and not ch._gotas.emitting, "debaixo de teto não chove", ch.coberto)
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	ceu.virar(0.0)
	await _espera(16.0)
	_confere(ceu.chuva == 0.0 and not ch._gotas.emitting and ceu.molhado > 0.4, "a chuva passa e o chão ainda está molhado", ceu.molhado)
	await _espera(75.0)
	_confere(ceu.molhado == 0.0 and is_equal_approx(c.aderencia(), float(c.dados.aderencia)), "depois seca", ceu.molhado)
	Ceu.sorteia = true
	ceu._falta = 0.1
	await _espera(0.5)
	_confere(ceu.quer_chuva > 0.4 and ceu._falta > 60.0, "o tempo vira sozinho de vez em quando", ceu.quer_chuva)
	ceu.virar(0.0)
	ceu.manda = false
	ceu._falta = 0.1
	ceu._tempo(0.5)
	_confere(ceu.quer_chuva == 0.0, "em partida alheia, o tempo é de quem hospeda")
	Ceu.sorteia = false
	ceu.chuva = 0.0
	ceu.molhado = 0.0
	await _espera(0.2)
	c.queue_free()
