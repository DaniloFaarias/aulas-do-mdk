extends ParteRobo
## A história em capítulos: dados, prólogo e capítulo 1 jogados do começo ao fim, regra da noite, sede, rajada,
## aula da Raíssa, substituto, mortes, progresso de quem hospeda e a opção de menos sangue.

const NOVAS := ["prologo_role", "primeira_noite", "cebola", "enzo_camarote", "enzo_sede", "noite_fabrica"]

func _init() -> void:
	ordem = 7

func jogar() -> void:
	Partida.feitas.clear()
	Partida.mortes.clear()
	_dados()
	_sem_rosto()
	await _prologo()
	await _noite_um()
	await _osvaldo()
	await _camarote()
	await _sede()
	await _fabrica()
	await _depois()
	_visita()

func _dados() -> void:
	var h := Partida.historia
	var ruins := []
	for c in h.ordem:
		for m in h.capitulos[c].missoes:
			if not Partida.missoes.has(m):
				ruins.append(m)
	for c in h.conversas:
		for f in h.conversas[c]:
			if Partida.nome_de(f.quem) == f.quem:
				ruins.append("%s: %s não tem nome" % [c, f.quem])
	for id in Partida.missoes:
		for p in Partida.missoes[id].passos:
			for k in ["ao_entrar", "ao_cumprir"]:
				if p.has(k) and not h.conversas.has(p[k]):
					ruins.append(p[k])
			for k in p.get("no_meio", {}).values():
				if not h.conversas.has(k):
					ruins.append(k)
			if p.has("cena") and not Partida.cenas.has(p.cena):
				ruins.append(p.cena)
	_confere(ruins.is_empty(), "capítulos, conversas e cenas existem", ruins)
	_confere(Partida.capitulo == "prologo", "a partida nova começa no prólogo", Partida.capitulo)
	_confere(Jogo.aberta("prologo_role") and not Jogo.aberta("primeira_noite") and not Jogo.aberta("enzo_camarote") and not Jogo.aberta("noite_fabrica"), "a história vem em ordem")
	_confere(Jogo.aberta("cebola") and Jogo.aberta("capacete"), "o que já era livre continua livre")
	for nome in Historia.SONS:
		_confere(jogo.sons._tocadores.has(nome) and jogo.sons._tocadores[nome].stream != null, "som da história: " + nome)

func _sem_rosto() -> void:
	var v: Node3D = jogo.inspetor._visual
	var r := v.find_child("rosto", true, false)
	_confere(v.find_child("sem_rosto", true, false) != null and (r == null or not r.visible), "o inspetor tem um retângulo no lugar do rosto")

func _comeca(id: String, quem: String, hora: float) -> int:
	var p := jogo.jogador
	if p.carro:
		p.sair()
	p.comando = Comando.new()
	p.vida = 100.0
	Partida.procurado = 0.0
	jogo.ceu.hora = hora
	var o: Vector3 = jogo.cidade.pontos[Partida.missoes[id].inicio]
	jogo.cidade.pedacos.garantir(o, 60.0)
	_limpar_rua(o, 25.0)
	_por(o)
	await _espera(0.5)
	_confere(jogo.missao_aqui() == id, "o convite de %s aparece" % id, jogo.dica())
	var d := Partida.dinheiro
	await _usa()
	_confere(Partida.missao == id and p.id == quem, "%s começa com %s" % [id, quem], p.id)
	await _pula_cena(id + "_inicio")
	return d

func _acaba(id: String, antes: int) -> void:
	await _espera(0.3)
	_confere(id in Partida.feitas and Partida.missao == "" and Partida.dinheiro == antes + int(Partida.missoes[id].recompensa), "cumpre %s e recebe" % id, "passo %d de '%s'" % [Partida.passo, Partida.missao])
	await _pula_cena(id + "_fim")
	_confere(jogo.passos._pecas.is_empty() and jogo.passos.juntos.is_empty() and jogo.passos.passageiro == null and Partida.sede < 0.0 and Partida.regra == "", "%s não deixa nada para trás" % id)

func _usa_em(ponto: String, cena := "") -> void:
	_por(jogo.cidade.pontos[ponto])
	await _espera(0.3)
	var antes := Partida.passo
	_confere(jogo.dica() == "E  " + Partida.passo_atual().get("verbo", "?"), "dica em %s" % ponto, jogo.dica())
	await _usa()
	if cena != "":
		await _pula_cena(cena)
	_confere(Partida.passo == antes + 1 or Partida.missao == "", "usar %s conta" % ponto, Partida.passo)

func _prologo() -> void:
	var p := jogo.jogador
	var pt := jogo.cidade.pontos
	p.vestir("souza")
	for a in jogo.turma:
		a.queue_free()
	jogo.turma.clear()
	var d := await _comeca("prologo_role", "danilo", 15.0)
	_confere(absf(jogo.ceu.hora - 12.0) < 0.2, "o rolê começa ao meio-dia", jogo.ceu.relogio())
	_confere(not Jogo.liberado("souza"), "na história o Souza some")
	jogo.chamar_turma()
	_confere(not jogo.turma.any(func(a): return a.id == "souza"), "e não vem com a turma")
	jogo.chamar_turma()
	var c := jogo.transito.criar("besouro", p.global_position + Vector3(3, 0.3, 0), 0.0)
	_por(c.global_position - c.global_basis.x * 1.6)
	await _espera(0.2)
	await _usa()
	_confere(p.carro == c and Partida.passo == 1, "de carro, começa a busca", Partida.passo)
	for k in 3:
		var a: Vector3 = pt[Partida.passo_atual().alvo]
		jogo.cidade.pedacos.garantir(a, 60.0)
		_limpar_rua(a, 25.0)
		_confere(_livre_em(a), "%s espera em lugar livre" % Partida.passo_atual().quem)
		var r: Dictionary = jogo.cidade.ruas.perto(a, 30.0)
		_confere(a.distance_to(r.em) < 9.0, "dá para parar do lado de %s" % Partida.passo_atual().quem, "%.1f m" % a.distance_to(r.em))
		c.global_position = a.move_toward(r.em, 3.5) + Vector3(0, 0.3, 0)
		c.velocity = Vector3.ZERO
		c.velocidade = 0.0
		c.reset_physics_interpolation()
		await _espera(0.6)
		_confere(c.passageiros.size() == k + 1, "entra o %dº" % (k + 1), c.passageiros.map(func(x): return x.id))
	_confere(Partida.tempo > 200.0, "o relógio das 16h é um só", Partida.tempo)
	if fotos:
		await _foto("cap_carona", 0.6, -0.2)
	var m: Vector3 = pt["esfiha"]
	jogo.cidade.pedacos.garantir(m, 60.0)
	_limpar_rua(m, 25.0)
	c.global_position = m.move_toward(jogo.cidade.ruas.perto(m, 30.0).em, 4.0) + Vector3(0, 0.3, 0)
	c.velocity = Vector3.ZERO
	c.reset_physics_interpolation()
	await _espera(0.4)
	_confere(Partida.passo_atual().tipo == "comer" and jogo.passos._mesa.size() == 20 and jogo.passos._gente.size() == 3, "a mesa tem vinte esfihas e a turma em volta", jogo.passos._mesa.size())
	_confere(c.passageiros.is_empty(), "todo mundo desceu do carro")
	c.velocidade = 0.0
	await _usa()
	_confere(p.carro == null, "o Danilo também desce")
	_por(m + (jogo.cidade.ruas.perto(m, 30.0).em - m).normalized() * 1.5)
	await _espera(0.3)
	if fotos:
		await _foto("cap_esfiha", atan2(p.global_position.x - m.x, p.global_position.z - m.z), -0.3)
	var n := 0
	while Partida.missao == "prologo_role" and n < 40:
		n += 1
		await _usa()
		await _espera(0.25)
	_confere(n == 20, "vinte apertos, vinte esfihas", n)
	_confere("role_meio/0" in jogo.historia.ditas or jogo.historia._fila.any(func(f): return f[2] == "role_meio/0"), "a turma zoa o Souza na oitava", jogo.historia.ditas)
	await _acaba("prologo_role", d)
	_confere(jogo.ceu.madrugada(), "acaba às dez da noite", jogo.ceu.relogio())
	_confere(p.id == "souza", "fora da história, quem jogava com o Souza volta a ele", p.id)

func _noite_um() -> void:
	var d := await _comeca("primeira_noite", "danilo", 22.5)
	var pt := jogo.cidade.pontos
	var p := jogo.jogador
	p.vida = 100000.0
	_por(pt["entrada"])
	await _espera(0.3)
	await _usa_em("disjuntor")
	_confere(Partida.cena == "primeira_noite_luz", "a luz abre a cena do corredor")
	_confere(jogo.historia._paredes != null and jogo.historia._paredes.get_child_count() > 0, "o corredor está escrito")
	var antes := jogo.historia.risadas
	while Partida.cena != "":
		await get_tree().process_frame
		_tempo += 1.0 / 60.0
	_confere(jogo.sons._tocadores["risada"].volume_db > -40.0, "ouve-se a risada", antes)
	await _usa_em("caderno")
	Partida.aconteceu("dirigir", "besouro")
	_por(pt["praca"])
	await _acaba("primeira_noite", d)
	await _espera(0.1)
	_confere(jogo.historia._paredes == null, "o corredor volta ao normal")
	_confere(Partida.capitulo == "cap_1", "acabou o prólogo", Partida.capitulo)
	_confere(not Jogo.aberta("enzo_camarote"), "o camarote espera a cebola")

func _osvaldo() -> void:
	var p := jogo.jogador
	jogo.ceu.hora = 10.0
	var o: Vector3 = jogo.cidade.pontos["banca_osvaldo"]
	jogo.cidade.pedacos.garantir(o, 60.0)
	_por(o)
	await _espera(0.4)
	_confere(jogo.historia.osvaldo_aqui() and jogo.historia._osvaldo.visible, "o Seu Osvaldo está na banca de dia")
	_confere(jogo.dica() == "E  falar com o Seu Osvaldo", "dá para conversar com ele", jogo.dica())
	await _usa()
	await _espera(0.2)
	_confere("Seu Osvaldo:" in jogo.tela._txt.fala.text, "ele responde", jogo.tela._txt.fala.text)
	if fotos:
		await _foto("cap_osvaldo", atan2(p.global_position.x - jogo.historia._osvaldo.global_position.x, p.global_position.z - jogo.historia._osvaldo.global_position.z), -0.15)
	Partida.feitas.append("cebola")  # a cebola inteira é jogada na parte historia
	_confere(Jogo.aberta("enzo_camarote"), "com a cebola e a primeira noite, abre o camarote")

func _camarote() -> void:
	var p := jogo.jogador
	var d := await _comeca("enzo_camarote", "enzo", 15.0)
	_por(jogo.cidade.pontos["camarote_vista"])
	await _espera(0.3)
	_confere(Partida.passo == 1 and jogo.historia._casal.size() == 2, "o casal briga lá embaixo", jogo.historia._casal.size())
	if fotos:
		await _foto("cap_camarote", -PI / 2, -0.35)
	await _usa_em("camarote_vista", "enzo_camarote_raissa")
	var t := jogo.historia.treinadora
	_confere(t != null, "a Raíssa começa a aula")
	if not t:
		return
	p.vida = 100.0
	var esperou := 0.0
	while t.fez == 0 and p.vida == 100.0 and esperou < 15.0:  # parado, apanha
		await _espera(0.1)
		esperou += 0.1
	_confere(t.fez == 0 and p.vida < 100.0, "quem fica parado apanha", p.vida)
	if fotos:
		await _foto("cap_aula", atan2(p.global_position.x - t.global_position.x, p.global_position.z - t.global_position.z), -0.1)
	var tempo := 0.0
	while not t.virada() and tempo < 60.0:
		p.folego = 100.0
		if t._arma > 0.0 and t._arma < 0.25 and p.acao == "":
			p.comando.esquivar = true
		if p.global_position.distance_to(jogo.cidade.pontos["raissa"]) > 4.0:
			_por(jogo.cidade.pontos["raissa"])
		await _espera(1.0 / 60.0)
		tempo += 1.0 / 60.0
	_confere(t.virada(), "três esquivas bastam", "%d em %.0f s" % [t.fez, tempo])
	_confere("Aguente" in jogo.tela.objetivo(), "o texto muda na segunda aula", jogo.tela.objetivo())
	p.vida = 30.0
	tempo = 0.0
	while Partida.missao == "enzo_camarote" and tempo < 30.0:
		await _espera(0.1)
		tempo += 0.1
	_confere(p.vida >= 20.0, "ninguém morre de aula", p.vida)
	await _acaba("enzo_camarote", d)
	_confere(jogo.historia.treinadora == null, "a Raíssa vai embora")

func _sede() -> void:
	var p := jogo.jogador
	var d := await _comeca("enzo_sede", "enzo", 15.0)
	var antes := Partida.sede
	_confere(antes >= 0.0, "a sede começa", antes)
	jogo.interiores.garantir("boteco")
	await _usa_em("sede_balcao", "enzo_sede_areia")
	jogo.cidade.pedacos.garantir(jogo.cidade.pontos["sede_bebedouro"], 60.0)
	_confere(_livre_em(jogo.cidade.pontos["sede_bebedouro"]), "dá para chegar no bebedouro")
	_por(jogo.cidade.pontos["sede_bebedouro"])
	await _espera(2.0)
	_confere(Partida.sede > antes and jogo.historia.tela._barra.visible, "a sede sobe e aparece na tela", Partida.sede)
	if fotos:
		Partida.sede = 0.75
		jogo.historia.tela._viu = 0.75
		await _foto("cap_sede", 0.0, -0.2)
	await _usa_em("sede_bebedouro")
	jogo.cidade.pedacos.garantir(jogo.cidade.pontos["lago"], 60.0)
	await _usa_em("lago")
	Partida.sede = 0.799
	await _espera(2.0)
	_confere(Partida.sede <= 0.8 and p.vida == 100.0, "de dia a sede não mata", Partida.sede)
	jogo.interiores.garantir("boteco")
	await _usa_em("sede_espelho")
	await _acaba("enzo_sede", d)

func _fabrica() -> void:
	var p := jogo.jogador
	var pt := jogo.cidade.pontos
	var h := jogo.historia
	var d := await _comeca("noite_fabrica", "enzo", 22.5)
	await _espera(0.2)
	_confere(Partida.regra == "9" and "REGRA 9" in jogo.tela._txt.grande.text, "o alto-falante lê a regra 9", jogo.tela._txt.grande.text)
	if fotos:
		var fora: Transform3D = jogo.cidade.interiores.fabrica.onde
		_por(fora * Vector3(-2.0, 0, 24.0))
		await _foto("cap_fabrica_fora", fora.basis.get_euler().y, 0.02)
	var f: Node3D = jogo.interiores.garantir("fabrica")
	# a pé de verdade: da rua até dentro
	_por(pt["fabrica_frente"])
	await _anda(pt["fabrica_entrada"], 8.0)
	_confere(Partida.passo == 1, "entra pela porta, andando", p.global_position)
	_confere(f._noite.visible and f._plateia.size() == 21 and f._pendurados.size() == 20, "a secagem e a plateia estão lá")
	h._espera = 999.0
	# beber quebra a regra; cebola livra
	var fora := pt["fabrica_entrada"] as Vector3
	_por(f.to_global(Vector3(-13.6, 0, 5.6)))
	await _espera(0.3)
	_confere(jogo.dica() == "E  beber água", "a água tenta", jogo.dica())
	var antes := Partida.sede
	await _usa()
	_confere(Partida.regra_t > 0.0 and Partida.sede > antes and h.da_regra.size() == 3, "beber chama três inspetores e dá mais sede", h.da_regra.size())
	_confere(h.da_regra.all(func(i): return jogo.interiores.lugar_em(i.global_position) == "fabrica"), "eles nascem dentro da fábrica")
	p.vida = 100000.0
	var de: Vector3 = h.da_regra[0].global_position
	await _espera(4.0)
	_confere(h.da_regra.any(func(i): return i.estado != Inspetor.Estado.PATRULHA) and de.distance_to(h.da_regra[0].global_position) > 0.8, "e vêm atrás, pelo caminho", de.distance_to(h.da_regra[0].global_position))
	Partida.sede = 0.9
	_por(f.to_global(Vector3(-7.0, 0, 8.6)))
	await _espera(0.2)
	_confere(jogo.dica() == "E  comer uma cebola", "a cebola está do lado", jogo.dica())
	await _usa()
	await _espera(0.1)
	_confere(Partida.regra_t == 0.0 and h.da_regra.is_empty() and Partida.sede < 0.2, "a cebola tira a sede e manda os inspetores embora", Partida.sede)
	_confere(f.cebolas.size() == 7, "a cebola comida some", f.cebolas.size())
	# sozinha, a regra quebrada também acaba
	Partida.fato("beber")
	Partida.regra_t = 0.3
	await _espera(0.6)
	_confere(h.da_regra.is_empty(), "passado o tempo, eles vão embora")
	# a rajada
	p.vida = 100.0
	_por(f.to_global(Vector3(-3.2, 0, 6.2)))
	await _espera(0.2)
	_confere(f.no_vento(f.to_global(Vector3(-3.2, 0.9, 7.6))) and not f.no_vento(f.to_global(Vector3(-0.8, 0.9, 6.2))) and not f.no_vento(pt["fabrica_cracha"] + Vector3(0, 0.9, 0)), "atrás da coluna e no crachá não venta")
	_por(f.to_global(Vector3(-3.2, 0, 7.6)))
	h._espera = 0.0
	await _espera(1.0)
	_confere(h.rajada > 0.5 and p.vida == 100.0, "primeiro ronca", h.rajada)
	await _espera(1.2)
	_confere(p.vida < 100.0 and p.vida > 70.0, "depois arranca um pedaço, uma vez só", p.vida)
	_confere(f._bate > 0.0, "a plateia bate palma quando ele se machuca", f._bate)
	if fotos:
		await _foto("cap_secagem", -PI + 0.05, -0.05)
		for v in [["cap_plateia", Vector3(0.6, 0, 0.0)], ["cap_pendurados", Vector3(-3.9, 0, -2.6)]]:
			_por(f.to_global(v[1]))
			f.palmas(5.0)
			await _espera(0.3)
			await _foto(v[0], f.global_rotation.y - PI / 2 + (0.0 if v[0] == "cap_plateia" else 0.55), -0.05)
	await _espera(2.0)
	p.vida = 100.0
	_por(f.to_global(Vector3(-0.8, 0, 6.2)))
	h._espera = 0.0
	await _espera(3.0)
	_confere(p.vida == 100.0, "atrás da coluna a rajada não pega", p.vida)
	h._espera = 999.0
	h.rajada = -1.0
	# seco de tudo machuca, e morrer conta
	Partida.sede = 1.0
	await _espera(1.0)
	_confere(p.vida < 99.0, "seco, a vida vai embora", p.vida)
	var risos := h.risadas
	var mortes := int(Partida.mortes.get("cap_1", 0))
	p.vida = 100.0
	p.levar_dano(1000.0)
	await _espera(0.2)
	_confere(Partida.missao == "" and int(Partida.mortes.cap_1) == mortes + 1 and h.risadas == risos + 1, "morreu: a missão falha, o capítulo conta e alguém ri", Partida.mortes)
	var esperou := 0
	while p.vida <= 0.0 and esperou < 100:
		await get_tree().create_timer(0.1).timeout
		esperou += 1
	# de novo, até o fim
	d = await _comeca("noite_fabrica", "enzo", 22.5)
	f = jogo.interiores.garantir("fabrica")
	_por(pt["fabrica_entrada"])
	await _espera(0.4)
	_confere(f.cebolas.size() == 8, "tentando de novo, as cebolas voltam", f.cebolas.size())
	h._espera = 999.0
	p.vida = 100000.0
	jogo.ceu.hora = 4.9
	await _espera(0.2)
	_confere(jogo.ceu.hora <= 4.52, "não amanhece no meio da noite", jogo.ceu.relogio())
	# o caminho inteiro a pé
	_por(f.to_global(Vector3(-9.0, 0, 6.0)))
	for q in [Vector3(-3.6, 0, 6.0), Vector3(-1.6, 0, 4.6), Vector3(-1.6, 0, 0.9), Vector3(1.4, 0, -0.1), Vector3(1.9, 0, -3.6)]:
		_confere(await _anda(f.to_global(q), 8.0), "passa andando por %s" % q, f.to_local(p.global_position))
	await _usa_em("fabrica_cracha")
	_confere(await _anda(f.to_global(Vector3(-3.6, 0, -6.0)), 8.0) and await _anda(f.to_global(Vector3(-7.5, 0, -6.0)), 8.0), "chega à sala das máquinas", f.to_local(p.global_position))
	await _usa_em("fabrica_painel")
	_confere(not Partida.passo_atual().get("rajada", false), "desligado, não venta mais")
	Partida.sede = 0.1
	for k in 3:
		await _usa_em("fabrica_palco")
		if k < 2:
			_confere(f._bate > 0.0, "contando do jeito dele, a plateia aplaude")
	_confere(f.calada(), "com a verdade, ela se cala")
	f._bate = 0.0
	h.aplaudir(3.0)
	_confere(f._bate == 0.0, "e não bate mais palma")
	_por(pt["fabrica_frente"])
	await _acaba("noite_fabrica", d)
	_confere(jogo.ceu.hora > 6.0 and jogo.ceu.hora < 6.6, "sai de manhã", jogo.ceu.relogio())

func _anda(ate: Vector3, limite: float) -> bool:
	## Em linha reta, como quem empurra o direcional.
	var p := jogo.jogador
	var t := 0.0
	while _reto(p.global_position, ate) > 0.6 and t < limite:
		var v := ate - p.global_position
		p.comando.olhar = atan2(-v.x, -v.z)
		p.comando.mover = Vector2(0, 1)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return t < limite

func _depois() -> void:
	jogo.ceu.hora = 10.0
	_por(jogo.cidade.pontos["banca_osvaldo"])
	await _espera(0.3)
	_confere(Partida.sumiu("osvaldo") and not jogo.historia._osvaldo.visible and not "Osvaldo" in jogo.dica(), "depois do capítulo, a banca está vazia", jogo.dica())
	_confere(Partida.capitulo == "", "acabaram os capítulos", Partida.capitulo)
	_confere(Jogo.liberado("souza"), "na cidade livre o Souza continua")
	# menos sangue
	var f: Node3D = jogo.interiores.garantir("fabrica")
	_confere(not f._noite.visible, "de dia a fábrica é só uma fábrica")
	f._noite.visible = true
	Ajustes.sangue = false
	f._passou_a_noite()
	_confere(not f._sangue.visible, "com menos sangue, as manchas somem")
	Ajustes.sangue = true

func _visita() -> void:
	## Na partida de outro, a história é a dele; ao sair, volta a nossa.
	var minhas := Partida.feitas.duplicate()
	Partida.visitar({"feitas": ["prologo_role"], "mortes": {"prologo": 3}})
	_confere(Partida.capitulo == "prologo" and not Partida.sumiu("osvaldo") and Partida.mortes.prologo == 3, "na partida de outro vale o capítulo dele", Partida.capitulo)
	Partida.missao = "capacete"
	Partida.terminar(true)
	Partida.fechar_cena()
	Partida.missao = "primeira_noite"
	Partida.terminar(true)
	Partida.fechar_cena()
	_confere("capacete" in Partida.visita.feitas, "missão solta feita em grupo vale para quem visita")
	Partida.voltar_da_visita()
	_confere(Partida.feitas.size() == minhas.size() + 1 and Partida.capitulo == "", "e o progresso volta inteiro", Partida.feitas.size())
