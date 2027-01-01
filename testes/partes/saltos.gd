extends ParteRobo
## As rampas da cidade: cada uma fora da rua, com pista antes e chão livre depois; o voo conta e o prêmio paga uma vez só.

func _init() -> void:
	ordem = 7

func jogar() -> void:
	var s: Saltos = jogo.saltos
	_confere(s != null and s.lista.size() >= 4, "a cidade tem rampas de salto", s.lista.size() if s else 0)
	Partida.saltos.clear()
	var rua: Ruas = jogo.cidade.ruas
	var na_rua := []
	for x in s.lista:
		var pe: Vector3 = x.no.global_position
		for t in [0.0, 3.0, 6.0]:
			var r := rua.perto(pe + x.rumo * t, 30.0)
			if not r.is_empty() and r.longe < rua.trechos[r.trecho].largura / 2 + 0.5:
				na_rua.append(x.nome)
				break
	_confere(na_rua.is_empty(), "nenhuma rampa em cima da rua", na_rua)
	_confere(jogo.tela.marcas().filter(func(m): return m[4] == "S" and m[5] == "q" and m[1] == Tela.LEGENDA[12][2]).size() == s.lista.size(), "o mapa mostra as rampas")
	for i in s.lista.size():
		await _salta(i, true)
	_confere(jogo.tela.marcas().filter(func(m): return m[4] == "S" and m[5] == "q" and m[1] == Tela.LEGENDA[12][2]).is_empty(), "rampa que já pagou sai do mapa")
	await _salta(0, false)  # a segunda vez não paga

func _salta(i: int, paga: bool) -> void:
	var s: Saltos = jogo.saltos
	var x: Dictionary = s.lista[i]
	var p := jogo.jogador
	if p.carro:
		var velho := p.carro
		p.sair()
		await _espera(0.2)
		jogo.transito.largar(velho)
		velho.free()
	p.vida = 100.0
	var pe: Vector3 = x.no.global_position
	var de: Vector3 = pe - x.rumo * 28.0
	de.y = jogo.cidade.regiao.altura(de.x, de.z)
	_limpar_rua(pe, 60.0)
	for k in range(-2, 7):  # a pista e o chão do pouso montados, mesmo com a máquina ocupada
		jogo.cidade.pedacos.garantir(pe + x.rumo * k * 10.0, 5.0)
	var c := jogo.transito.criar("esportivo", de + Vector3(0, 0.4, 0), atan2(-x.rumo.x, -x.rumo.z))
	p.entrar(c)
	await _espera(0.6)
	if fotos and paga:
		await _foto("salto_%d" % i, atan2(-x.rumo.x, -x.rumo.z), -0.12)
	var d0 := Partida.dinheiro
	s.ultimo = {}
	c.velocidade = 20.0
	p.comando.mover = Vector2(0, 1)
	var t := 0.0
	var voou := 0.0
	while s.ultimo.is_empty() and t < 8.0:
		await _espera(0.05)
		t += 0.05
		if c._ar > 0.0:
			voou += 0.05
			if fotos and paga and absf(voou - 0.4) < 0.01:
				await _foto("salto_%d_voo" % i, atan2(-x.rumo.x, -x.rumo.z), -0.05)
	p.comando.mover = Vector2.ZERO
	var u: Dictionary = s.ultimo
	_confere(not u.is_empty() and u.i == i, "%s: o carro sai da rampa e o voo conta" % x.nome, "%.1f s no ar, %s" % [voou, u])
	if u.is_empty():
		return
	_confere(not u.caiu and u.metros >= x.minimo, "%s: voa %.0f m e pousa de rodas" % [x.nome, u.metros], "capotou %s" % u.caiu)
	if paga:
		_confere(u.pagou and Partida.dinheiro == d0 + x.premio and x.nome in Partida.saltos, "%s paga o prêmio" % x.nome, Partida.dinheiro - d0)
	else:
		_confere(not u.pagou and Partida.dinheiro == d0, "%s não paga duas vezes" % x.nome, Partida.dinheiro - d0)
	await _espera(1.0)
