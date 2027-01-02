extends ParteRobo
## Os lugares da cidade, a coleta e a primeira noite, do convite à praça.

func _init() -> void:
	ordem = 3

func jogar() -> void:
	if jogo.turma.is_empty():  # rodando só esta parte: a turma já estaria na rua
		jogo.chamar_turma()
	var p := jogo.jogador
	var pt := jogo.cidade.pontos
	for l in [["05_praca", "praca", 0.0], ["06_centro", "mercado", 0.5], ["07_atacadao", "atacadao", 0.3], ["08_vila", "oficina", 0.4], ["09_estacao", "estacao", 0.3], ["10_cemiterio", "cemiterio", 0.0], ["11_lago", "lago", 0.2]]:
		_por(pt[l[1]] + Vector3(0, 0, 5))
		p.comando.olhar = l[2]
		p.rotation.y = l[2]
		await _espera(3.0)
		_confere(p.global_position.y > -0.5, "chão em " + l[1], p.global_position)
		await _foto(l[0], l[2], -0.02)
	# sobe o morro pela escadaria
	var pe := 0.0
	if _nova():
		pe = await _viela()
	else:
		await _escadaria()
	_confere(p.global_position.y > pe + 7.0, "sobe a escadaria do morro", "de %.1f a %s" % [pe, p.global_position])
	await _foto("12_morro", PI, -0.2)
	# coleta
	jogo.ceu.hora = 18.0
	_por(pt["mercado"])
	await _espera(0.3)
	await _usa()
	_confere(Partida.missao == "cebola" and Partida.itens.size() == 6, "missão de coleta começa")
	await _pula_cena("cebola_inicio")
	while not Partida.itens.is_empty() and _tempo < 900.0:
		_por(Partida.itens[0])
		await _espera(0.2)
	_confere(Partida.passo == 1, "com seis, falta a do Seu Osvaldo", Partida.passo)
	_por(pt["banca_osvaldo"])
	await _espera(0.3)
	await _usa()
	await _pula_cena("cebola_osvaldo")
	_por(pt["mercado"])
	await _espera(0.3)
	_confere("cebola" in Partida.feitas, "cumpre a missão da cebola", Partida.dinheiro)
	await _pula_cena("cebola_fim")
	await _foto("13_fim_de_tarde", 0.9, -0.05)
	# a primeira noite
	jogo.chamar_turma()
	if _nova():
		_confere(not Jogo.aberta("primeira_noite"), "a primeira noite espera o dia de rolê")
	Partida.feitas.append("prologo_role")  # quem joga o rolê inteiro é a parte capitulos
	jogo.ceu.hora = 22.5
	_por(pt["portao_colegio"])
	p.vida = 100000.0  # um inspetor da rua pode aparecer durante a espera
	await _espera(5.0)
	_confere(jogo.gente.lista.size() < 6 and jogo.transito.limite == 2, "madrugada esvazia a rua")
	await _foto("14_madrugada", 0.25, 0.0)
	await _usa()
	_confere(Partida.missao == "primeira_noite", "a primeira noite começa")
	await _pula_cena("primeira_noite_inicio")
	_por(pt["entrada"] + Vector3(0, 0, 1))
	p.vida = 100000.0
	await _espera(0.4)
	_confere(Partida.passo == 1, "entra no colégio")
	await _foto("15_colegio", 0.2, -0.03)
	_confere(await _ir(pt["disjuntor"], 0.9), "acha o disjuntor")
	await _usa()
	if _nova():
		await _pula_cena("primeira_noite_luz")
	_confere(Partida.energia and jogo.inspetor.estado != Inspetor.Estado.DORMINDO, "luz liga, inspetor acorda")
	_confere(await _ir(pt["caderno"], 0.9, 60.0), "acha o caderno")
	await _usa()
	_confere(Partida.passo == 3, "pega o caderno")
	jogo.inspetor.global_position = pt["corredor_b"]
	jogo.inspetor.rotation.y = PI / 2
	_por(pt["corredor_a"])
	p.rotation.y = -PI / 2
	p.comando.olhar = -PI / 2
	jogo.local.virar_para(-PI / 2, 0.02)
	await _espera(0.45)
	_confere(jogo.inspetor.estado == Inspetor.Estado.PERSEGUE, "inspetor vê e persegue")
	await _foto("16_inspetor")
	var antes := p.vida
	await _espera(4.0)
	_confere(p.vida < antes, "inspetor alcança e fere")
	p.vida = 100.0
	Partida.passo = 3
	_limpar_rua(pt["portao_colegio"], 30.0)  # o E pega o carro mais perto, e um da rua pode estar passando
	var c := jogo.transito.criar("besouro", pt["portao_colegio"] + Vector3(0, 0, 5.4), -PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.2)
	await _usa()
	_confere(p.carro == c and Partida.passo == 4, "foge no besouro", "%s, passo %d, vida %.0f, a %.1f m" % [p.carro.dados.nome if p.carro else "a pé", Partida.passo, p.vida, p.global_position.distance_to(c.global_position)])
	await _espera(0.5)
	await _foto("17_fuga", p.carro.rotation.y + 0.35 if p.carro else 0.0, -0.12)
	c.global_position = pt["praca"] + Vector3(0, 0.2, 5)
	await _espera(0.3)
	_confere("primeira_noite" in Partida.feitas, "cumpre a primeira noite", Partida.dinheiro)
	await _pula_cena("primeira_noite_fim")
	if fotos:
		jogo.tela.abrir_mapa(true)
		await _foto("18_mapa")
		jogo.tela.abrir_mapa(false)
	if p.carro:
		c.velocidade = 0.0
		await _usa()
	for id in Jogo.TURMA:
		jogo.trocar(id)
	_confere(true, "os dez bonecos carregam")

func _escadaria() -> void:
	var p := jogo.jogador
	var base := jogo.cidade.centro(0, 3)
	_por(base + Vector3(0, 0, 36))
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(0, 1)
	await _espera(17.0)
	p.comando.mover = Vector2.ZERO

func _viela() -> float:
	## Na região, sobe a pé o pedaço mais íngreme de uma viela do Morro. Devolve a altura de onde saiu.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/predios/planta.json"))
	var melhor := []
	var mais := 0.0
	for v in d.vielas:
		var ao_contrario: Array = v.duplicate()
		ao_contrario.reverse()
		for volta in [v, ao_contrario]:
			for i in range(0, volta.size() - 17):
				var sobe: float = volta[i + 17][1] - volta[i][1]
				if sobe > mais:
					mais = sobe
					melhor = volta.slice(i, i + 18)
	var p := jogo.jogador
	var passos := melhor.map(func(q): return Vector3(q[0], q[1], q[2]))
	jogo.cidade.pedacos.garantir(passos[0], 60.0)
	_por(passos[0] + Vector3(0, 0.4, 0))
	await _espera(0.5)
	var de := p.global_position.y
	for q: Vector3 in passos.slice(1):
		var t := 0.0
		while _reto(q, p.global_position) > 0.7 and t < 4.0:
			var vai := q - p.global_position
			p.comando.olhar = atan2(-vai.x, -vai.z)
			p.comando.mover = Vector2(0, 1)
			await _espera(1.0 / 60.0)
			t += 1.0 / 60.0
		if t >= 4.0:
			print("    parou a caminho de %s, em %s, esbarra em %s" % [q, p.global_position, _esbarra(p)])
	p.comando.mover = Vector2.ZERO
	return de
