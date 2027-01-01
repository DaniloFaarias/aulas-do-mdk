extends ParteRobo
## A Autopeças Laje Turbo: a loja existe perto da rua e abre o balcão; o nitro é comprado, cobra, acelera
## mais que sem ele, gasta uma carga e acaba sozinho; sem carga nada; pneu reforçado e suspensão mudam
## os números do carro e o pouso de lado; tudo fica salvo. Primeiro numa pista vazia, depois na região.
## Com "-- fotos autopecas": a loja por dentro e um carro com o nitro aceso.

var _pi: Pista
var _guarda := {}

func _init() -> void:
	ordem = 84
	precisa_da_cidade = false

func jogar() -> void:
	Carro.carregar()
	_guardar_partida()
	if not fotos:
		_pi = Pista.new()
		add_child(_pi)
		await _nitro()
		await _pneu()
		_pi.free()
	if not jogo or not jogo.cidade is CidadeNova:
		await robo._abrir_cidade(true, false)
	if fotos:
		await _fotos()
	else:
		await _loja()
		_salvo()
	_devolver_partida()

# ---------- ferramentas ----------

func _guardar_partida() -> void:
	_guarda = {"nitro": Partida.nitro, "pecas": Partida.pecas.duplicate(), "dinheiro": Partida.dinheiro}

func _devolver_partida() -> void:
	Partida.nitro = _guarda.nitro
	Partida.pecas = _guarda.pecas
	Partida.dinheiro = _guarda.dinheiro

func _motorista(c: Carro) -> Personagem:
	## Alguém da turma ao volante, contado como jogador (é o que liga as peças e o nitro).
	var g := _pi.pessoa(c.global_position + Vector3(4, 0, 0))
	g.entrar(c)
	Partida.jogadores.append(g)
	return g

func _soltar(gs: Array) -> void:
	for g in gs:
		Partida.jogadores.erase(g)
		g.free()
	_pi.limpa()

# ---------- pista ----------

func _nitro() -> void:
	var n := Carro.peca_da_loja("nitro")
	Partida.nitro = 2
	Partida.pecas = {"pneu": false, "suspensao": false}
	var com := _pi.carro("hatch", Vector3(0, 0, 0), 10.0)
	var sem := _pi.carro("hatch", Vector3(30, 0, 0), 10.0)
	var seco := _pi.carro("hatch", Vector3(60, 0, 0), 10.0)  # aperta o nitro sem carga
	var gs := [_motorista(com), _motorista(sem), _motorista(seco)]
	await _pi.passo()
	for c in [com, sem, seco]:
		c.velocidade = 10.0
		c.ultimo_comando().mover.y = 1.0
	com.ultimo_comando().nitro = true
	await _pi.passo()
	_confere(com.nitro_t > 0.0 and Partida.nitro == 1 and com.nitro_novo, "o Shift solta uma carga de nitro e gasta uma", "%.2f s, sobrou %d" % [com.nitro_t, Partida.nitro])
	var chama := com.get_node_or_null("casco/chama") as Node3D
	_confere(chama != null and chama.visible, "o escapamento solta chama com o nitro")
	# outro toque com o nitro aceso não gasta outra carga
	com.ultimo_comando().nitro = true
	await _pi.passo()
	_confere(Partida.nitro == 1, "apertar de novo com o nitro aceso não gasta outra carga", Partida.nitro)
	var de := [com.global_position, sem.global_position]
	var t := 0.0
	while t < 2.0:
		await _pi.passo()
		t += Pista.DT
	var ganho := [com.velocidade - 10.0, sem.velocidade - 10.0]
	var andou := [de[0].distance_to(com.global_position), de[1].distance_to(sem.global_position)]
	_confere(ganho[0] > ganho[1] + float(n.empurrao) * 1.2 and andou[0] > andou[1] + 8.0, "com nitro acelera bem mais que sem", "ganhou %.1f contra %.1f m/s, andou %.0f contra %.0f m" % [ganho[0], ganho[1], andou[0], andou[1]])
	_confere(com.velocidade > float(com.dados.vmax) * 0.99 or com.velocidade > sem.velocidade + 10.0, "o nitro passa do limite de sem nitro ou chega perto", "%.1f m/s, vmax %.1f" % [com.velocidade, com.dados.vmax])
	while t < float(n.segundos) + 0.3:
		await _pi.passo()
		t += Pista.DT
	_confere(com.nitro_t == 0.0 and not chama.visible and Partida.nitro == 1, "o nitro acaba sozinho e a chama apaga", "%.2f s" % com.nitro_t)
	var v0 := com.velocidade
	for i in 60:
		await _pi.passo()
	_confere(com.velocidade <= maxf(v0, float(com.dados.vmax)) + 0.01, "depois do nitro volta ao limite do carro", "%.1f para %.1f" % [v0, com.velocidade])
	_soltar(gs)
	# sem carga: nada
	Partida.nitro = 0
	var a := _pi.carro("hatch", Vector3(0, 0, 200), 10.0)
	var b := _pi.carro("hatch", Vector3(30, 0, 200), 10.0)
	gs = [_motorista(a), _motorista(b)]
	await _pi.passo()
	for c in [a, b]:
		c.velocidade = 10.0
		c.ultimo_comando().mover.y = 1.0
	a.ultimo_comando().nitro = true
	for i in 90:
		await _pi.passo()
	_confere(a.nitro_t == 0.0 and absf(a.velocidade - b.velocidade) < 0.3 and Partida.nitro == 0 and not a.ultimo_comando().nitro, "sem carga o nitro não acelera", "%.2f contra %.2f m/s" % [a.velocidade, b.velocidade])
	_soltar(gs)
	# carro sem ninguém da turma (o trânsito) não usa as cargas da turma
	Partida.nitro = 3
	var rua := _pi.carro("hatch", Vector3(0, 0, 400), 10.0)
	await _pi.passo()
	_confere(not rua.usar_nitro() and Partida.nitro == 3, "o trânsito não usa o nitro da turma")
	_pi.limpa()

func _pneu() -> void:
	var p := Carro.peca_da_loja("pneu")
	var s := Carro.peca_da_loja("suspensao")
	Partida.pecas = {"pneu": false, "suspensao": false}
	var c := _pi.carro("seda", Vector3(0, 0, 600))
	var gs := [_motorista(c)]
	await _pi.passo()
	var antes := [c.aderencia(), c.limite_pouso(), c.peca("pneu", "derrapa"), c.peca("suspensao", "mola"), c.peca("suspensao", "de_lado")]
	Partida.pecas.pneu = true
	Partida.pecas.suspensao = true
	var depois := [c.aderencia(), c.limite_pouso(), c.peca("pneu", "derrapa"), c.peca("suspensao", "mola"), c.peca("suspensao", "de_lado")]
	_confere(is_equal_approx(antes[0], float(c.dados.aderencia)) and is_equal_approx(depois[0], float(c.dados.aderencia) * float(p.aderencia)) and depois[1] > antes[1] * 1.5 and depois[2] < 1.0, "pneu reforçado aumenta a aderência e o pouso que o carro aguenta", [antes, depois])
	_confere(antes[3] == 1.0 and depois[3] == float(s.mola) and depois[4] == float(s.de_lado), "suspensão esportiva balança menos e aguenta mais pancada de lado", depois.slice(3))
	_soltar(gs)
	# pouso de lado, como caindo torto de uma rampa: sem pneu capota, com pneu aguenta
	var caiu := {}
	for com in [false, true]:
		var x := 1300.0 + (60.0 if com else 0.0)
		var q := _pi.carro("seda", Vector3(x, 8.0, 600), 8.0)
		var g := [_motorista(q)] if com else []
		for i in 5:
			await _pi.passo()
		q.lateral = 10.0
		q._giro = 0.0
		var virou := false
		for i in 200:
			await _pi.passo()
			virou = virou or q.capotado
		caiu[com] = virou
		_soltar(g)
	_confere(caiu[false] and not caiu[true], "pneu reforçado aguenta pouso torto que capotava", caiu)
	# na curva: com o pneu o carro derrapa menos
	var der := {}
	for com in [false, true]:
		Partida.pecas.pneu = com
		var q := _pi.carro("hatch", Vector3(0, 0, 900 + (80 if com else 0)), 22.0)
		var g := [_motorista(q)]
		await _pi.passo()
		q.velocidade = 22.0
		q.ultimo_comando().mover = Vector2(1.0, 1.0)
		var m := 0.0
		for i in 90:
			await _pi.passo()
			m = maxf(m, absf(q.lateral))
		der[com] = m
		_soltar(g)
	_confere(der[true] < der[false] * 0.9, "com pneu reforçado a curva escorrega menos", "%.1f contra %.1f m/s de lado" % [der[true], der[false]])
	Partida.pecas = {"pneu": false, "suspensao": false}

# ---------- a loja ----------

func _loja() -> void:
	var c: CidadeNova = jogo.cidade
	var it: Interiores = jogo.interiores
	var p := jogo.jogador
	var d: Dictionary = c.interiores.autopecas
	# perto da rua, longe das outras lojas
	var porta: Vector3 = d.onde * Vector3(0, 0, d.d / 2 + 1.0)
	var r := c.ruas.perto(porta, 40.0)
	_confere(not r.is_empty() and r.longe < 16.0, "a autopeças fica de frente para uma rua", r.get("longe", -1.0))
	var perto := []
	for n in c.interiores:
		if n != "autopecas" and (c.interiores[n].onde.origin as Vector3).distance_to(d.onde.origin) < 60.0:
			perto.append(n)
	_confere(perto.is_empty(), "a autopeças não encosta em outra loja", perto)
	var fora: Array = d.vaos.filter(func(v): return absf(v[0]) + v[1] / 2.0 > d.w / 2 - 0.25 or v[3] > d.alto)
	_confere(fora.is_empty(), "portas e vitrines da autopeças cabem na parede do lote", "lote de %.1f m: %s" % [d.w, fora])
	_confere(c.lugares.any(func(l): return l.nome == d.nome), "a autopeças está no mapa")
	jogo.transito.cegas = 9999.0
	Partida.missao = ""
	Partida.procurado = 0.0
	jogo.ceu.hora = 14.0
	Rotina.passar(14.0)
	# entra andando pela porta
	var v: Array = d.vaos.filter(func(q): return q[4] == "porta")[0]
	_por(d.onde * Vector3(v[0], 0, d.d / 2 + 3.0))
	c.pedacos.garantir(p.global_position, 40.0)
	var l := it.garantir("autopecas")
	await _espera(1.2)
	_por(d.onde * Vector3(v[0], 0, d.d / 2 + 2.4))
	await _espera(0.2)
	var alvo: Vector3 = d.onde * Vector3(v[0], 0, d.d / 2 - 1.8)
	var t := 0.0
	while t < 6.0 and _reto(alvo, p.global_position) > 0.45:
		var q := alvo - p.global_position
		p.comando.olhar = atan2(-q.x, -q.z)
		p.comando.mover = Vector2(0, 1)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	_confere(it.lugar_em(p.global_position + Vector3(0, 0.3, 0)) == "autopecas", "entra andando na autopeças", "%s, esbarra em %s" % [d.onde.affine_inverse() * p.global_position, _esbarra(p)])
	# o balcão
	var abriu := false
	for x: PontoLugar in l.find_children("*", "PontoLugar", true, false):
		_por(x.global_position + d.onde.basis * Vector3(0, -0.9, 0.35))
		await _espera(0.15)
		if jogo.usavel() == x:
			await _usa()
			abriu = it.servicos.aberto()
	_confere(abriu and get_tree().paused, "o balcão da autopeças abre e para o relógio")
	if not abriu:
		return
	var sv := it.servicos
	var idx := {}
	for i in sv._opcoes.size():
		idx[sv._opcoes[i].get("peca", sv._opcoes[i].faz)] = i
	var n := Carro.peca_da_loja("nitro")
	var pn := Carro.peca_da_loja("pneu")
	Partida.nitro = 0
	Partida.pecas = {"pneu": false, "suspensao": false}
	# sem dinheiro não compra
	Partida.dinheiro = 0
	for k in idx:
		sv.escolher(idx[k])
		sv.comprar()
	_confere(Partida.dinheiro == 0 and Partida.nitro == 0 and not Partida.pecas.pneu and not Partida.pecas.suspensao and sv._recado.text.contains("Faltam"), "sem dinheiro a autopeças não vende", sv._recado.text)
	# nitro: três cargas por compra, até o máximo
	Partida.dinheiro = 1000
	sv.escolher(idx.nitro)
	sv.comprar()
	_confere(Partida.nitro == int(n.cargas) and Partida.dinheiro == 1000 - int(n.preco), "comprar nitro dá cargas e cobra", "%d cargas, R$ %d" % [Partida.nitro, Partida.dinheiro])
	var vezes := 1
	while Partida.nitro + int(n.cargas) <= int(n.maximo):
		sv.comprar()
		vezes += 1
	var tinha := Partida.dinheiro
	sv.comprar()
	_confere(Partida.nitro <= int(n.maximo) and Partida.dinheiro == tinha and Partida.dinheiro == 1000 - vezes * int(n.preco), "o nitro para no máximo e não cobra a mais", "%d cargas" % Partida.nitro)
	# pneu: uma vez só
	sv.escolher(idx.pneu)
	tinha = Partida.dinheiro
	sv.comprar()
	_confere(Partida.pecas.pneu and Partida.dinheiro == tinha - int(pn.preco), "comprar pneu reforçado instala e cobra")
	tinha = Partida.dinheiro
	sv.comprar()
	_confere(Partida.dinheiro == tinha and Servicos.preco(pn) == 0, "o pneu não se compra duas vezes")
	sv.escolher(idx.suspensao)
	sv.comprar()
	_confere(Partida.pecas.suspensao, "comprar suspensão esportiva instala")
	sv.fechar()
	await _espera(0.1)
	_confere(not get_tree().paused, "o balcão da autopeças fecha")
	# dirigindo na região: o HUD mostra as cargas
	var car := jogo.transito.criar("hatch", d.onde * Vector3(0, 0.3, d.d / 2 + 9.0), 0.0)
	p.entrar(car)
	await _espera(0.3)
	jogo.tela._process(0.016)
	_confere(jogo.tela._txt.nitro.visible and jogo.tela._txt.nitro.text.contains("●"), "dirigindo, a tela mostra as cargas de nitro", jogo.tela._txt.nitro.text)
	p.sair()
	await _espera(0.2)
	jogo.transito.largar(car)
	car.free()
	jogo.tela._process(0.016)
	_confere(not jogo.tela._txt.nitro.visible, "a pé, a tela não mostra o nitro")

func _salvo() -> void:
	## Cargas e peças ficam no arquivo e voltam numa partida nova.
	var antes := [Partida.salvar, Partida.arquivo, Partida.jogadores.duplicate(), Partida.bolsas.duplicate(), Partida.dinheiro]
	Partida.arquivo = "user://robo_autopecas.json"
	Partida.salvar = true
	Partida.nitro = 5
	Partida.pecas = {"pneu": true, "suspensao": false}
	Partida._guardar()
	Partida.nitro = 0
	Partida.pecas = {"pneu": false, "suspensao": true}
	Partida.zerar()
	_confere(Partida.nitro == 5 and Partida.pecas.pneu and not Partida.pecas.suspensao, "o nitro e as peças ficam salvos", [Partida.nitro, Partida.pecas])
	DirAccess.remove_absolute(Partida.arquivo)
	Partida.salvar = false
	Partida.zerar()
	_confere(Partida.nitro == 0 and not Partida.pecas.pneu, "partida do zero começa sem nitro e sem peça")
	Partida.salvar = antes[0]
	Partida.arquivo = antes[1]
	Partida.jogadores.assign(antes[2])
	Partida.bolsas = antes[3]
	Partida.dinheiro = antes[4]

# ---------- fotos ----------

func _fotos() -> void:
	var c: CidadeNova = jogo.cidade
	var it: Interiores = jogo.interiores
	var p := jogo.jogador
	var d: Dictionary = c.interiores.autopecas
	jogo.ceu.hora = 15.0
	Rotina.passar(15.0)
	jogo.transito.cegas = 9999.0
	# por dentro: de perto da porta olhando o fundo, e do balcão olhando os pneus
	var cam := jogo.local.camera
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	for x in [["dentro", Vector3(-1.0, 2.2, 6.6), Vector3(0.5, 1.2, -4.0)], ["balcao", Vector3(1.6, 1.9, 0.8), Vector3(-5.0, 1.3, -5.2)], ["pneus", Vector3(-3.0, 1.9, 2.5), Vector3(8.5, 1.0, -1.0)], ["arara", Vector3(5.0, 1.7, -0.5), Vector3(9.5, 1.0, -4.0)], ["fora", Vector3(4.0, 2.0, 17.0), Vector3(0.0, 2.4, 7.5)]]:
		var de: Vector3 = d.onde * x[1]
		_por(de - Vector3(0, 1.4, 0))
		c.pedacos.garantir(de, 100.0)
		it.garantir("autopecas")
		await _espera(0.9)
		jogo.tela.visible = false
		jogo.local.set_process(false)
		jogo.local.set_physics_process(false)
		p.visible = false
		cam.fov = 72.0
		cam.global_position = de
		cam.look_at(d.onde * x[2])
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://testes/fotos/autopecas_%s.png" % x[0])
		RenderingServer.render_loop_enabled = false
	jogo.local.set_process(true)
	jogo.local.set_physics_process(true)
	p.visible = true
	jogo.tela.visible = true
	# o carro com o nitro aceso, numa rua reta da região
	var r := c.ruas.perto(d.onde * Vector3(0, 0, d.d / 2 + 6.0), 80.0)
	var curva: Curve3D = c.ruas.trechos[r.trecho].curva
	var ofs := clampf(float(r.d) - 25.0, 0.0, curva.get_baked_length())
	var a := curva.sample_baked(ofs)
	var b := curva.sample_baked(minf(ofs + 6.0, curva.get_baked_length()))
	var rumo := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var pe := a
	_limpar_rua(pe, 80.0)
	c.pedacos.garantir(pe, 90.0)
	await _espera(0.5)
	var car := jogo.transito.criar("esportivo", pe + Vector3(0, 0.4, 0), atan2(-rumo.x, -rumo.z))
	p.entrar(car)
	await _espera(0.5)
	Partida.nitro = 6
	p.comando.mover = Vector2(0, 1)
	car.velocidade = 8.0
	p.comando.nitro = true
	await _espera(0.7)
	jogo.ceu.hora = 19.3  # no fim da tarde a chama aparece mais
	await _foto("autopecas_nitro", atan2(-rumo.x, -rumo.z) + 0.5, -0.1)
	p.comando.mover = Vector2.ZERO
	p.sair()
	await _espera(0.3)
	jogo.transito.largar(car)
	car.free()
