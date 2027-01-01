extends ParteRobo
## Armas: o efeito de cada uma, a loja, o portão do colégio, o teclado e o que fica gravado.
## Os lugares dos testes de rua são o gramado da praça, longe do trânsito.

var _palco_em := Vector3.ZERO
var _rec := ""        ## o último aviso que apareceu na tela

func _init() -> void:
	ordem = 7

func jogar() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	jogo.local.set_physics_process(false)
	jogo.ceu.hora = 10.0
	jogo.inspetor.dormir()
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	if jogo.cidade is CidadeNova:
		await _loja_por_dentro()
		await _fotos_da_loja()
		return
	_palco_em = jogo.cidade.pontos["praca"] + Vector3(2, 0, 21)
	_dados()
	await _limpo()
	await _compras()
	await _de_fogo()
	await _municao()
	await _de_zoeira()
	await _no_carro()
	await _guardar_direito()
	await _outro_usa()
	await _teclado()
	await _portao()
	_progresso()
	await _loja_por_dentro()
	_no_mapa()
	if fotos:
		await _fotos_da_loja()
		await _fotos_da_rua()
	Partida.bolsas.clear()
	Partida.procurado = 0.0
	p.comando = Comando.new()
	a.painel.visible = false
	p.vida = 100.0

# ---------- ajudas ----------

func _limpo(id := "") -> void:
	## Gramado vazio, jogador inteiro de costas para o sul, só com a arma pedida.
	jogo.poderes.encerrar_tudo()
	for i in get_tree().get_nodes_in_group("inimigos"):
		if i != jogo.inspetor:
			i.free()
	for g in jogo.gente.lista:
		g.no.free()
	jogo.gente.lista.clear()
	for s in get_tree().get_nodes_in_group("sujeira"):
		s.free()
	_limpar_rua(_palco_em, 45.0)
	var p := jogo.jogador
	p.comando = Comando.new()
	p.vida = 100.0
	p.folego = 100.0
	p.lanterna.visible = false  # acesa, o inspetor enxerga longe
	Partida.procurado = 0.0
	Partida.bolsas.erase(p)
	jogo.armas._vestir(p, jogo.armas._estado(p), "")
	jogo.armas._quem.erase(p)
	_por(_palco_em)
	p.rotation.y = 0.0
	if id != "":
		jogo.armas.dar(p, id)
		p.comando.sacar = id
	await _espera(0.5)

func _bicho(longe: Vector3) -> Inspetor:
	var i := Inspetor.new()
	i.na_rua = true
	i.rota = [_palco_em + longe]
	jogo.add_child(i)
	i.global_position = _palco_em + longe + Vector3(0, 0.2, 0)
	i.rotation.y = PI if longe.z > 0.0 else 0.0  # de costas para quem joga, para não vir na hora
	i.reset_physics_interpolation()
	i.acordar()
	return i

func _pedestre(longe: Vector3) -> Dictionary:
	var q := Vector2i(int(_palco_em.x / Cidade.P), int(_palco_em.z / Cidade.P))
	jogo.gente.criar(q, 0.5, "gente_4", 0.0)
	var g: Dictionary = jogo.gente.lista[-1]
	g.fora = _palco_em + longe - jogo.gente._lugar(q, 0.5)[0]
	g.para = 60.0
	g.no.global_position = _palco_em + longe
	return g

func _segura(g: Dictionary, longe: Vector3) -> void:
	## O pedestre volta sozinho para a calçada; aqui ele fica no lugar do teste.
	g.fora = _palco_em + longe - jogo.gente._lugar(g.q, g.s)[0]
	g.no.global_position = _palco_em + longe

func _usa(vezes := 1, alvo := Vector3.INF) -> void:
	var c := jogo.jogador.comando
	c.mirar = true
	c.alvo = alvo
	await _espera(0.25)
	for k in vezes:
		c.atirar = true
		await _espera(0.05)
		c.atirar = false
		if k < vezes - 1:
			await _espera(Armas.tabela[Partida.bolsa(jogo.jogador).mao].cadencia + 0.05)

func _botao(b: MouseButton, liga: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = liga
	Input.parse_input_event(e)

func _tecla_de(t: Key, liga: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = t
	e.keycode = t
	e.pressed = liga
	Input.parse_input_event(e)

func _toque(t: Key) -> void:
	_tecla_de(t, true)
	await _espera(0.08)
	_tecla_de(t, false)
	await _espera(0.12)

# ---------- os dados ----------

func _dados() -> void:
	Armas.carregar()
	var ruins := []
	for id in Armas.tabela:
		var d: Dictionary = Armas.tabela[id]
		if not id in Armas.ordem or not jogo.sons._tocadores.has(d.som) or d.nome == "" or d.preco <= 0 or not ResourceLoader.exists("res://assets/armas/icones/%s.png" % id) or ArmaModelo.malha(id).get_aabb().size.length() < 0.05:
			ruins.append(id)
		if (d.tipo == "fogo") != ("colegio" in d.proibido):
			ruins.append(id + " no portão")
	_confere(Armas.tabela.size() == 11 and ruins.is_empty(), "11 armas com nome, preço, som, figura e modelo", ruins)
	var mudos := Sons.ARMAS.filter(func(n): return not jogo.sons._tocadores[n].stream is AudioStreamOggVorbis)
	_confere(mudos.is_empty(), "sons das armas carregam", mudos)
	_confere(Armas.arco(Vector3.ZERO, Vector3(0, 0, -10), 15.0).y < Armas.arco(Vector3.ZERO, Vector3(0, 0, -14), 15.0).y, "mais longe, o arco sobe mais")

# ---------- comprar ----------

func _compras() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	var antes := Partida.dinheiro
	Partida.dinheiro = 100
	var erro := a.comprar(p, "pistola")
	_confere(erro != "" and not a.tem(p, "pistola") and Partida.dinheiro == 100, "sem dinheiro não leva", erro)
	Partida.dinheiro = 400
	erro = a.comprar(p, "pistola")
	var i: Dictionary = Partida.bolsa(p).itens.get("pistola", {})
	_confere(erro == "" and Partida.dinheiro == 50 and i.get("pente") == 10 and i.get("reserva") == 20, "com dinheiro leva a arma carregada e paga", [Partida.dinheiro, i])
	_confere(a.comprar(p, "pistola") != "" and Partida.dinheiro == 50, "não compra a mesma arma duas vezes")
	_confere(a.comprar_municao(p, "pistola") == "" and i.reserva == 40 and Partida.dinheiro == 20, "munição avulsa entra na reserva", i)
	_confere(a.comprar_municao(p, "pistola") != "" and i.reserva == 40, "sem dinheiro não leva munição")
	Partida.dinheiro = 9999
	for k in 5:
		a.comprar_municao(p, "pistola")
	_confere(i.reserva == 60 and Partida.dinheiro == 9999 - 30, "a reserva tem limite, e o que não cabe não é cobrado", [i.reserva, Partida.dinheiro])
	_confere(a.comprar_municao(p, "fuzil") != "", "não vende munição de arma que não se tem")
	Partida.dinheiro = antes

# ---------- armas de fogo ----------

func _de_fogo() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	for id in ["pistola", "escopeta", "submetralhadora", "fuzil"]:
		await _limpo(id)
		var d: Dictionary = Armas.tabela[id]
		var e := a._estado(p)
		_confere(is_instance_valid(e.no) and p._visual.is_ancestor_of(e.no), "%s aparece na mão" % d.nome)
		var i := _bicho(Vector3(0, 0, -6))
		var pente: int = Partida.bolsa(p).itens[id].pente
		var solto := a.espalha(p)
		await _usa(1, i.global_position + Vector3(0, 1.1, 0))
		_confere(i._aguenta < 5 and Partida.bolsa(p).itens[id].pente < pente and p.mirando, "%s acerta o inspetor e gasta munição" % d.nome, "aguenta %d, pente %d" % [i._aguenta, Partida.bolsa(p).itens[id].pente])
		_confere(Partida.procurado >= 1.0, "%s: atirar dá uma estrela" % d.nome, Partida.procurado)
		_confere(solto > a._estado(p).abre * 1.8, "%s: mirar fecha o espalhamento" % d.nome, "%.1f e %.1f" % [solto, a._estado(p).abre])
		for k in 12:
			if i._caido:
				break
			await _usa(1, i.global_position + Vector3(0, 1.1, 0))
			await _espera(d.cadencia)
		_confere(i._caido, "%s derruba o inspetor" % d.nome)
		if id == "pistola":
			await _espera(7.6)
			_confere(not i._caido and i.estado != Inspetor.Estado.DORMINDO, "o inspetor sempre levanta")
			_confere(i._aguenta == 5, "e levanta inteiro", i._aguenta)
	# pedestre: cai, os outros correm e sobe mais estrela
	await _limpo("pistola")
	var g := _pedestre(Vector3(0, 0, -7))
	var outro := _pedestre(Vector3(6, 0, -9))
	await _usa(1, g.no.global_position + Vector3(0, 1.0, 0))
	_confere(g.get("caido", 0.0) > 0.0 and outro.medo > 0.0, "tiro derruba o pedestre e os outros correm", "medo %.1f" % outro.medo)
	_confere(Partida.procurado >= 1.4, "acertar pedestre pesa mais que atirar para cima", Partida.procurado)
	# barulho chama inspetor de longe
	await _limpo("pistola")
	var longe := _bicho(Vector3(18, 0, 18))
	await _usa(1, _palco_em + Vector3(0, 6, -30))
	_confere(longe.estado == Inspetor.Estado.INVESTIGA, "o inspetor vem ver o barulho do tiro", longe.estado)
	# a turma não leva tiro
	await _limpo("pistola")
	jogo.chamar_turma()
	await _espera(0.3)
	var amigo := jogo.turma[0]
	for t in jogo.turma:
		t.amigo_de = p
		t.set_physics_process(false)
		t.global_position = _palco_em + Vector3(jogo.turma.find(t) * 3.0, 0.1, -4)
	await _espera(0.1)
	await _usa(2, amigo.global_position + Vector3(0, 1.1, 0))
	_confere(amigo.vida == 100.0, "tiro atravessa a turma", amigo.vida)
	jogo.chamar_turma()
	# marcas com limite
	var ef := a.efeitos
	for k in ArmaEfeitos.MARCAS + 30:
		ef.marca(_palco_em + Vector3(k * 0.05, 1, -20), Vector3.BACK)
	_confere(ef.marcas.multimesh.visible_instance_count == ArmaEfeitos.MARCAS, "marcas de tiro têm limite", ef.marcas.multimesh.visible_instance_count)
	var antes := ef.marcas.feitos
	await _limpo("pistola")
	await _usa(1, _palco_em + Vector3(0, 0, -5))
	_confere(ef.marcas.feitos > antes, "tiro no chão deixa marca")
	await _espera(1.2)
	_confere(not ef._fogo.visible and ef._riscos.all(func(r): return not r.visible), "clarão e risco somem na hora")
	# arma na mão perto de viatura
	await _limpo("pistola")
	var v := jogo.transito.criar("viatura", _palco_em + Vector3(9, 0.2, 0), 0.0)
	await _espera(1.5)
	var com: float = Partida.procurado
	await _limpo()
	v = jogo.transito.criar("viatura", _palco_em + Vector3(9, 0.2, 0), 0.0)
	await _espera(1.5)
	_confere(com > 0.2 and Partida.procurado == 0.0, "arma na mão perto da viatura chama atenção; mão vazia, não", com)
	v.free()

func _municao() -> void:
	var p := jogo.jogador
	await _limpo("pistola")
	var i: Dictionary = Partida.bolsa(p).itens.pistola
	i.pente = 2
	i.reserva = 7
	await _usa(2, _palco_em + Vector3(0, 8, -20))
	_confere(i.pente == 0, "o pente acaba", i)
	await _espera(0.4)
	await _usa()
	await _espera(0.2)
	_confere(jogo.armas._estado(p).recarga > 0.0 and i.pente == 0, "puxar o gatilho sem bala recarrega sozinho")
	await _espera(1.3)
	_confere(i.pente == 7 and i.reserva == 0, "recarregar passa da reserva para o pente", i)
	i.pente = 3
	i.reserva = 50
	p.comando.recarregar = true
	await _espera(1.4)
	_confere(i.pente == 10 and i.reserva == 43, "pedir a recarga completa o pente", i)
	i.pente = 0
	i.reserva = 0
	var tiros := [0]
	var conta := func(_p, _id): tiros[0] += 1
	jogo.armas.usou.connect(conta)
	await _usa(2)
	_confere(tiros[0] == 0 and i.pente == 0 and "Acabou" in jogo.tela._txt.fala.text, "sem munição só faz clique e avisa", jogo.tela._txt.fala.text)
	# segurar: a automática repete, a pistola não
	await _limpo("submetralhadora")
	tiros[0] = 0
	p.comando.atirar = true
	await _espera(0.6)
	p.comando.atirar = false
	var auto: int = tiros[0]
	await _limpo("pistola")
	tiros[0] = 0
	p.comando.atirar = true
	await _espera(0.9)
	p.comando.atirar = false
	_confere(auto > 4 and tiros[0] == 1, "segurar o gatilho repete só na automática", [auto, tiros[0]])
	jogo.armas.usou.disconnect(conta)

# ---------- as de zoeira ----------

func _de_zoeira() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	# estilingue
	await _limpo("estilingue")
	var i := _bicho(Vector3(0, 0, -9))
	await _usa(1, i.global_position + Vector3(0, 1.1, 0))
	await _espera(1.0)
	_confere(i._aguenta < 5 and Partida.procurado == 0.0, "estilingue acerta em arco e não dá estrela", i._aguenta)
	# ovo
	await _limpo("ovo")
	i = _bicho(Vector3(0, 0, -8))
	await _usa(1, i.global_position + Vector3(0, 1.3, 0))
	await _espera(1.0)
	_confere(i.efeitos.tem("cego") and i.find_child("gema", true, false) != null, "ovo na cara suja e cega o inspetor")
	await _limpo("ovo")
	i = _bicho(Vector3(7, 0, -14))
	await _usa(1, _palco_em + Vector3(0, 0, -9))
	await _espera(1.2)
	_confere(i.estado == Inspetor.Estado.INVESTIGA and i._nav.target_position.distance_to(_palco_em + Vector3(0, 0, -9)) < 3.0 and a.efeitos.manchas.feitos > 0, "ovo no chão distrai o inspetor e deixa mancha", i.estado)
	# bombinha
	await _limpo("bombinha")
	i = _bicho(Vector3(0, 0, -10))
	var g := _pedestre(Vector3(7, 0, -9))
	await _usa(1, _palco_em + Vector3(0, 0, -9))
	await _espera(0.9)
	_confere(not i._caido, "a bombinha tem pavio")
	i.global_position = _palco_em + Vector3(0, 0.2, -10)
	await _espera(1.2)
	_confere(i._caido and g.medo > 0.0, "bombinha estoura, derruba quem está perto e assusta o resto", "medo %.1f" % g.medo)
	# fedor
	await _limpo("fedor")
	i = _bicho(Vector3(0, 0, -9))
	g = _pedestre(Vector3(2, 0, -10))
	await _usa(1, _palco_em + Vector3(0, 0, -8))
	await _espera(1.6)
	var d := i.global_position.distance_to(_palco_em + Vector3(0, 0, -8))
	_confere(i.efeitos.tem("fugindo") and d > 1.5 and g.medo > 0.0 and i.presa == null, "fedor faz todo mundo fugir, até o inspetor", "a %.1f m" % d)
	_por(_palco_em + Vector3(0, 0, -8))
	await _espera(1.5)
	_confere(p.folego < 75.0, "quem fica no fedor perde o fôlego", p.folego)
	await _espera(9.5)
	_confere(get_tree().get_nodes_in_group("sujeira").is_empty(), "a nuvem passa")
	# gude
	await _limpo("gude")
	await _usa(1, _palco_em + Vector3(0, 0, -6))
	await _espera(1.0)
	var chao: Vector3 = get_tree().get_nodes_in_group("sujeira")[0].global_position - _palco_em
	i = _bicho(chao + Vector3(0, 0, -3.5))
	i.rota = [_palco_em + chao + Vector3(0, 0, 3)]
	p.comando.mirar = false
	p.global_position = _palco_em + Vector3(14, 0.2, 14)
	for k in 40:
		await _espera(0.1)
		if i._caido:
			break
	_confere(i._caido, "inspetor pisa nas bolinhas e cai")
	g = _pedestre(chao)
	await _espera(0.1)
	_segura(g, chao)
	await _espera(0.1)
	_confere(g.get("caido", 0.0) > 0.0 and Partida.procurado == 0.0, "pedestre também, e ninguém culpa o jogador")
	i.free()
	for corre in [false, true]:
		_por(_palco_em + chao + Vector3(0, 0, 4.5))
		p.comando.olhar = 0.0
		p.comando.mover = Vector2(0, 1)
		p.comando.correr = corre
		var caiu := false
		for k in 45 if corre else 200:
			await _espera(1.0 / 60.0)
			caiu = caiu or p.acao == "escorrega"
		p.comando.mover = Vector2.ZERO
		_confere(caiu == corre, "quem joga escorrega correndo" if corre else "andando devagar dá para passar pelas bolinhas")
	await _espera(1.8)
	_confere(p.acao == "" and p.vida == 100.0, "e levanta sozinho")
	for k in 5:
		ArmaSujeira.gude(a, _palco_em + Vector3(k * 4, 0.2, 0), Vector3.ZERO, Armas.tabela.gude)
	await _espera(0.8)
	var quantos := get_tree().get_nodes_in_group("sujeira").size()
	_confere(quantos <= ArmaSujeira.GUDES, "punhados de gude têm limite", quantos)
	# taco
	await _limpo("taco")
	i = _bicho(Vector3(0, 0, -1.6))
	g = _pedestre(Vector3(0.9, 0, -1.4))
	var de := i.global_position
	p.comando.atirar = true
	await _espera(0.05)
	p.comando.atirar = false
	await _espera(0.7)
	_confere(i._aguenta <= 3 and i.global_position.distance_to(de) > 1.2 and g.get("caido", 0.0) > 0.0, "taco acerta quem está na frente e joga longe", "%.1f m" % i.global_position.distance_to(de))
	# extintor
	await _limpo("extintor")
	i = _bicho(Vector3(0, 0, -3.5))
	var atras := _bicho(Vector3(0, 0, 3.5))
	var pode_ver := i.ve(p)
	p.comando.mirar = true
	p.comando.atirar = true
	await _espera(0.6)
	var solta: bool = a.efeitos._jatos[p].emitting
	p.comando.atirar = false
	await _espera(0.2)
	_confere(i.efeitos.tem("cego") and not i.ve(p) and not atras.efeitos.tem("cego"), "extintor cega só quem está na frente", pode_ver)
	_confere(solta and not a.efeitos._jatos[p].emitting and Partida.bolsa(p).itens.extintor.reserva < 100, "o jato para quando solta, e gasta o pó", Partida.bolsa(p).itens.extintor)

# ---------- carro ----------

func _no_carro() -> void:
	var p := jogo.jogador
	await _limpo("fuzil")
	var c := jogo.transito.criar("hatch", _palco_em + Vector3(0, 0.1, -8), PI / 2)
	await _espera(0.5)
	var vmax: float = c.dados.vmax
	await _usa(3, c.global_position + Vector3(0, 0.75, 0))
	_confere(c.estrago > 0.0 and c._mossas > 0, "tiro amassa a lataria", c.estrago)
	# o peso dos dados é relativo: tratado como quilos, um tiro jogava o carro a 640 m/s
	var q := jogo.transito.criar("hatch", _palco_em + Vector3(0, 0.1, -16), PI / 2)
	await _espera(0.5)
	var trancos := {}
	for arma in Armas.tabela:
		if Armas.tabela[arma].has("lataria"):
			q.velocidade = 0.0
			q.lateral = 0.0
			jogo.armas._na_lataria(q, q.global_position + Vector3(0, 0.8, 0), Vector3.FORWARD, Armas.tabela[arma])
			trancos[arma] = snappedf(q.plano().length(), 0.01)
	q.velocidade = 0.0
	q.lateral = 0.0
	ArmaSujeira.estourar(jogo.armas, q.global_position + Vector3(2, 0, 0), Armas.tabela.bombinha, p)
	trancos["bombinha"] = snappedf(q.plano().length(), 0.01)
	_confere(trancos.size() >= 5 and trancos.values().max() < 5.0 and trancos.values().min() > 0.2, "tiro e bombinha dão um tranco no carro, sem jogar longe", trancos)
	q.velocidade = 0.0
	q.lateral = 0.0
	q.empurrar(Vector3(900, 0, 0))
	_confere(q.plano().length() <= Carro.TRANCO_MAIOR + 0.1, "nenhum empurrão lança o carro pelo mapa", q.plano().length())
	q.queue_free()
	await _usa(1, c._rodas[0].global_position + Vector3(0, 0, 0.1))
	await _espera(0.2)
	jogo.armas.furar(c, 1)
	_confere(c.get_meta("furados", []).size() >= 1 and c.dados.vmax < vmax and Carro.tipos.hatch.vmax == vmax, "pneu furado deixa só este carro mais lento", [c.get_meta("furados", []), c.dados.vmax])
	Partida.bolsa(p).itens.fuzil.pente = 24
	p.comando.alvo = c.global_position + Vector3(0, 0.75, 0)
	p.comando.atirar = true
	await _espera(3.0)
	p.comando.atirar = false
	_confere(c._casco.has_node("fumaca"), "muito tiro faz o motor fumar", c.estrago)
	# dentro do carro não atira, e a arma volta quando sai
	p.comando = Comando.new()
	p.entrar(c)
	await _espera(0.2)
	var antes: int = Partida.bolsa(p).itens.fuzil.pente + Partida.bolsa(p).itens.fuzil.reserva
	p.comando.atirar = true
	await _espera(0.5)
	p.comando.atirar = false
	_confere(Partida.bolsa(p).itens.fuzil.pente + Partida.bolsa(p).itens.fuzil.reserva == antes and jogo.armas._estado(p).no == null, "dentro do carro a arma some e não atira")
	p.sair()
	await _espera(0.2)
	_confere(is_instance_valid(jogo.armas._estado(p).no), "fora do carro ela volta para a mão")
	c.free()

# ---------- guardar direito ----------

func _guardar_direito() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	await _limpo("pistola")
	var i: Dictionary = Partida.bolsa(p).itens.pistola
	# cutscene
	Partida.abrir_cena("primeira_noite_inicio")
	await _espera(0.5)
	p.comando.atirar = true
	await _espera(0.3)
	p.comando.atirar = false
	_confere(Partida.cena != "" and i.pente == 10 and a._estado(p).no == null, "na cutscene a arma some e não atira", i)
	p.comando.pular = true
	await _espera(0.8)
	_confere(Partida.cena == "" and is_instance_valid(a._estado(p).no), "depois da cena ela volta")
	_por(_palco_em)
	# trocar de personagem guarda, e o que se tem continua com o jogador
	var era := p.id
	jogo.trocar("mauro")
	await _espera(0.2)
	_confere(Partida.bolsa(p).mao == "" and a.tem(p, "pistola") and p._visual.find_children("*", "ArmaNaMao", true, false).is_empty(), "trocar de personagem guarda a arma sem perder")
	p.comando.sacar = "pistola"
	await _espera(0.3)
	_confere(is_instance_valid(a._estado(p).no) and p._visual.is_ancestor_of(a._estado(p).no), "e o outro personagem saca a mesma")
	# mandando no inspetor
	var b := _bicho(Vector3(0, 0, -5))
	b.enfeiticar("controlado", 5.0, p)
	p.controla = b
	p.comando.atirar = true
	await _espera(0.3)
	p.comando.atirar = false
	_confere(i.pente == 10 and a._estado(p).no == null, "controlando o inspetor, não atira")
	p.controla = null
	b.free()
	jogo.trocar(era)
	# todos os dez seguram
	var sem := []
	for id in Jogo.TURMA:
		p.vestir(id)
		await _espera(0.05)
		p.comando.sacar = "pistola"
		await _espera(0.1)
		if not is_instance_valid(a._estado(p).no) or not p._visual.is_ancestor_of(a._estado(p).no):
			sem.append(id)
	_confere(sem.is_empty(), "os dez da turma seguram arma", sem)
	p.vestir(era)
	# caiu
	p.comando.sacar = "pistola"
	await _espera(0.2)
	p.vida = 0.0
	await _espera(0.1)
	_confere(Partida.bolsa(p).mao == "" and a.tem(p, "pistola"), "quem cai guarda a arma")
	p.vida = 100.0

func _outro_usa() -> void:
	## Ninguém é especial: outro Personagem, com o seu próprio Comando.
	await _limpo()
	var q := Personagem.new()
	q.id = "enzo"
	jogo.add_child(q)
	q.global_position = _palco_em + Vector3(5, 0.2, 0)
	q.reset_physics_interpolation()
	jogo.armas.dar(q, "escopeta")
	q.comando.sacar = "escopeta"
	await _espera(0.4)
	var i := _bicho(Vector3(5, 0, -4))
	q.comando.mirar = true
	await _espera(0.3)
	q.comando.atirar = true
	await _espera(0.1)
	q.comando.atirar = false
	_confere(i._aguenta < 5 and Partida.bolsa(q).itens.escopeta.pente == 5 and Partida.bolsa(jogo.jogador).itens.is_empty(), "outro personagem atira pelo Comando, com a bolsa dele", i._aguenta)
	_confere(absf(angle_difference(q.rotation.y, q.comando.olhar)) < 0.1, "o corpo vira para onde mira")
	_confere(Partida.procurado == 0.0, "e a conta não vai para quem joga", Partida.procurado)
	q.free()
	await _espera(0.1)
	_confere(Partida.bolsas.keys().all(is_instance_valid), "quem sai do jogo não deixa bolsa para trás")

# ---------- teclado e mouse de verdade ----------

func _teclado() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	await _limpo()
	jogo.local.virar_para(0.0, -0.05)
	jogo.local.set_physics_process(true)
	var fez := [""]
	var ouve := func(n): fez[0] = n
	p.agiu.connect(ouve)
	# de mãos vazias, tudo como sempre
	for t in [[MOUSE_BUTTON_LEFT, ["soco"]], [MOUSE_BUTTON_RIGHT, ["recuo", "esquiva"]]]:
		fez[0] = ""
		_botao(t[0], true)
		await _espera(0.08)
		_botao(t[0], false)
		await _espera(1.0)
		_confere(fez[0] in t[1], "sem arma, o botão %d faz %s" % [t[0], t[1][0]], fez[0])
	_botao(MOUSE_BUTTON_WHEEL_DOWN, true)
	_botao(MOUSE_BUTTON_WHEEL_DOWN, false)
	await _espera(0.2)
	_confere(Partida.bolsa(p).mao == "", "sem nada na bolsa a roda do mouse não faz nada")
	a.dar(p, "ovo")
	a.dar(p, "pistola")
	for quer in ["ovo", "pistola", "", "ovo"]:
		_botao(MOUSE_BUTTON_WHEEL_DOWN, true)
		_botao(MOUSE_BUTTON_WHEEL_DOWN, false)
		await _espera(0.15)
		_confere(Partida.bolsa(p).mao == quer, "roda do mouse saca: %s" % (quer if quer != "" else "mãos vazias"), Partida.bolsa(p).mao)
	_botao(MOUSE_BUTTON_WHEEL_DOWN, true)
	_botao(MOUSE_BUTTON_WHEEL_DOWN, false)
	await _espera(0.4)
	# mirar e atirar
	var i: Dictionary = Partida.bolsa(p).itens.pistola
	fez[0] = ""
	var longe := jogo.local.camera.global_position.distance_to(p.global_position)
	_botao(MOUSE_BUTTON_RIGHT, true)
	await _espera(0.6)
	_confere(p.mirando and jogo.local.mira > 0.9 and jogo.local.camera.fov < 56.0 and fez[0] == "", "botão direito mira em vez de esquivar", "câmera a %.1f m, antes %.1f" % [jogo.local.camera.global_position.distance_to(p.global_position), longe])
	_botao(MOUSE_BUTTON_LEFT, true)
	await _espera(0.1)
	_botao(MOUSE_BUTTON_LEFT, false)
	await _espera(0.1)
	_confere(i.pente == 9 and fez[0] == "", "botão esquerdo atira em vez de socar", i)
	_botao(MOUSE_BUTTON_RIGHT, false)
	await _espera(0.8)
	_confere(not p.mirando and jogo.local.mira < 0.1, "soltou o botão, a câmera volta")
	await _toque(KEY_N)
	_confere(a._estado(p).recarga > 0.0, "N recarrega")
	await _espera(1.3)
	_confere(i.pente == 10, "e o pente enche", i)
	await _toque(KEY_J)
	await _espera(0.6)
	_confere(fez[0] == "soco" and i.pente == 10, "J continua socando com arma na mão", fez[0])
	fez[0] = ""
	await _toque(KEY_X)
	await _espera(0.8)
	_confere(fez[0] in ["recuo", "esquiva"], "X continua esquivando", fez[0])
	await _toque(KEY_Z)
	_confere(Partida.bolsa(p).mao == "", "Z guarda")
	await _toque(KEY_Z)
	_confere(Partida.bolsa(p).mao == "pistola", "Z saca a última", Partida.bolsa(p).mao)
	# a roda de escolha
	_tecla_de(KEY_B, true)
	await _espera(0.1)
	var aberta := jogo.local.roda
	var giro := jogo.local._giro
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(60, 34)  # a segunda fatia de três
	Input.parse_input_event(m)
	await _espera(0.1)
	_tecla_de(KEY_B, false)
	await _espera(0.15)
	_confere(aberta and not jogo.local.roda and Partida.bolsa(p).mao == "ovo" and jogo.local._giro == giro, "B abre a roda e o mouse escolhe sem virar a câmera", Partida.bolsa(p).mao)
	# com o mapa aberto e com a loja aberta nada sai
	await _toque(KEY_Z)
	p.comando.sacar = "pistola"
	await _espera(0.4)
	jogo.tela.abrir_mapa(true)
	for k in 2:
		_botao(MOUSE_BUTTON_LEFT, true)
		await _espera(0.1)
		_botao(MOUSE_BUTTON_LEFT, false)
		await _espera(0.1)
	jogo.tela.abrir_mapa(false)
	await _espera(0.5)
	_confere(i.pente == 10, "com o mapa aberto não atira", i)
	# a tecla E no balcão, e a compra pelo teclado e pelo mouse
	jogo.local.set_physics_process(true)
	Partida.dinheiro += 5000
	var tinha := Partida.dinheiro
	_por(a.loja.to_global(Vector3(0, 0.1, -0.9)))
	await _espera(0.4)
	_confere("ver as armas" in jogo.dica(), "no balcão aparece o que o E faz", jogo.dica())
	await _toque(KEY_E)
	_confere(a.painel.aberto() and get_tree().paused, "E no balcão abre a loja")
	await _foto("arma_painel")
	a.painel.escolher("taco")
	await _toque(KEY_ENTER)
	_confere(a.tem(p, "taco") and Partida.dinheiro == tinha - 90, "Enter compra", Partida.dinheiro)
	await _toque(KEY_DOWN)
	_confere(a.painel.escolhida == "extintor", "seta desce na lista", a.painel.escolhida)
	a.painel._compra.pressed.emit()
	_confere(a.tem(p, "extintor") and "Já" in a.painel._compra.text and a.painel._compra.disabled, "o botão compra e muda de cara")
	await _toque(KEY_M)
	_confere(not jogo.tela.mapa_aberto, "com a loja aberta o mapa não abre por cima")
	await _toque(KEY_ESCAPE)
	_confere(not a.painel.aberto() and not get_tree().paused and jogo.tela._hud.visible, "Esc fecha a loja")
	Partida.dinheiro = tinha - 5000
	p.agiu.disconnect(ouve)
	jogo.local.set_physics_process(false)
	p.comando = Comando.new()

# ---------- o portão ----------

func _portao() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	await _limpo("pistola")
	a.dar(p, "ovo")
	a.dar(p, "fuzil")
	var i: Dictionary = Partida.bolsa(p).itens.pistola
	i.pente = 4
	var portao: Vector3 = jogo.cidade.pontos["portao_colegio"]
	_por(portao + Vector3(0, 0, 1))
	await _espera(0.4)
	_confere(Partida.bolsa(p).mao == "pistola", "na calçada do colégio a arma continua na mão")
	_por(portao + Vector3(0, 0, -7))
	await _espera(0.25)
	await _foto("arma_portao_toma", PI, -0.1)
	await _espera(0.1)
	var b := Partida.bolsa(p)
	_confere(b.mao == "" and b.itens.keys() == ["ovo"] and b.guardadas.size() == 2 and "maleta" in jogo.tela._txt.fala.text, "no portão as de fogo ficam, e avisa", jogo.tela._txt.fala.text)
	p.comando.sacar = "pistola"
	await _espera(0.2)
	_confere(b.mao == "", "lá dentro não dá para sacar")
	p.comando.sacar = "ovo"
	await _espera(0.4)
	_confere(b.mao == "ovo" and is_instance_valid(a._estado(p).no), "a de zoeira entra e funciona")
	_confere(a.portao._aviso.text == "2 guardadas" and a.portao._guarda.visible, "a maleta mostra quantas guarda", a.portao._aviso.text)
	# entrando pelo muro caído, vale igual
	_por(portao + Vector3(0, 0, 1))
	await _espera(0.4)
	_confere(b.guardadas.is_empty() and b.itens.size() == 3 and b.itens.pistola.pente == 4, "saindo, volta tudo com a mesma munição", b.itens)
	_por(jogo.cidade.pontos["entrada"])
	await _espera(0.2)
	_confere(b.guardadas.size() == 2, "por qualquer caminho a regra é a mesma")
	_por(_palco_em)
	await _espera(0.2)
	_confere(b.itens.size() == 3, "e devolve também")

# ---------- gravar ----------

func _progresso() -> void:
	## O que vai para o arquivo volta igual; arquivo antigo ou estragado não derruba o jogo.
	var p := jogo.jogador
	var arq := "user://progresso_teste.json"
	Partida.bolsas.clear()
	jogo.armas.dar(p, "escopeta")
	jogo.armas.dar(p, "gude")
	Partida.bolsa(p).guardadas["pistola"] = {"pente": 3, "reserva": 8}
	var f := FileAccess.open(arq, FileAccess.WRITE)
	f.store_string(JSON.stringify({"bolsas": Partida.jogadores.map(Partida.bolsa)}))
	f.close()
	var queria := JSON.stringify([Partida.bolsa(p).itens, Partida.bolsa(p).guardadas], "", true)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arq))
	Partida.bolsas.clear()
	Partida._bolsas_lidas = d.bolsas
	var voltou := JSON.stringify([Partida.bolsa(p).itens, Partida.bolsa(p).guardadas], "", true)
	_confere(voltou == queria and Partida.bolsa(p).mao == "", "armas e munição voltam do arquivo", voltou)
	Partida.bolsas.clear()
	Partida._bolsas_lidas = ["lixo", 3]
	_confere(Partida.bolsa(p).itens.is_empty(), "arquivo estragado vira bolsa vazia")
	Partida.bolsas.clear()
	Partida._bolsas_lidas = [{"itens": {"canhao": {"pente": 1, "reserva": 1}, "ovo": {"pente": 0, "reserva": 5}}}]
	jogo.armas.arrumar()
	_confere(Partida.bolsa(p).itens.keys() == ["ovo"], "arma que não existe mais sai da bolsa", Partida.bolsa(p).itens)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
	Partida._bolsas_lidas = []
	Partida.bolsas.clear()

# ---------- a loja ----------

func _loja_por_dentro() -> void:
	## Entra andando pela porta, vai até o balcão e sai.
	var p := jogo.jogador
	var l := jogo.armas.loja
	p.comando = Comando.new()
	var fora := l.to_global(Vector3(0, 0, 9.0))
	jogo.cidade.pedacos.garantir(fora, 60.0)
	if jogo.cidade.has_method("chao"):
		fora.y = jogo.cidade.chao(fora.x, fora.z)
	_por(fora)
	_limpar_rua(fora, 25.0)
	await _espera(0.5)
	_confere(not l._trava.disabled, "a porta está fechada sem ninguém")
	for vai in [["entra pela porta", Vector3(0, 0, -1.0)], ["sai pela porta", Vector3(0, 0, 8.5)]]:
		var para := l.to_global(vai[1])
		for k in 60 * 8:
			var d := para - p.global_position
			d.y = 0.0
			if d.length() < 0.5:
				break
			p.comando.olhar = atan2(-d.x, -d.z)
			p.comando.mover = Vector2(0, 1)
			await _espera(1.0 / 60.0)
		p.comando.mover = Vector2.ZERO
		var q := l.to_local(p.global_position)
		_confere(Vector2(q.x - vai[1].x, q.z - vai[1].z).length() < 0.6, vai[0], "%s, esbarra em %s" % [q, _esbarra(p)])
		if vai[1].z < 0.0:
			_confere(absf(q.y - LojaArmas.PISO) < 0.15 and l.balcao.dica(p) != "" and jogo.usavel() == l.balcao, "pisa no xadrez e alcança o balcão", q)
			_confere(l._vendedor.visible, "tem vendedor")

func _no_mapa() -> void:
	var l := jogo.cidade.lugares.filter(func(x): return x.tipo == "armas")
	_confere(l.size() == 1 and jogo.cidade.limites().has_point(Vector2(l[0].em.x, l[0].em.z)), "a loja está nos lugares do mapa", l)
	_confere(jogo.tela.lugares().any(func(m): return m[0] == l[0].em and m[4] == "A"), "e tem ícone")
	# não pode encostar em âncora de missão nem em vaga
	var perto := []
	for n in jogo.cidade.pontos:
		var q := jogo.armas.loja.to_local(jogo.cidade.pontos[n])
		if absf(q.x) < 9.5 and absf(q.z) < 7.0 and absf(q.y) < 3.0:
			perto.append(n)
	for v in jogo.cidade.vagas:
		var q := jogo.armas.loja.to_local(v[0])
		if absf(q.x) < 11.0 and absf(q.z) < 8.5:
			perto.append(v)
	_confere(perto.is_empty(), "nenhuma âncora ou vaga em cima da loja", perto)

# ---------- fotos ----------

func _de(o: Vector3, para: Vector3, nome: String, campo := 60.0) -> void:
	var cam := jogo.local.camera
	jogo.local.set_process(false)
	cam.fov = campo
	cam.global_position = o
	cam.look_at(para)
	await _foto(nome)

func _parte_da_foto(n: int) -> bool:
	## "fotos armas 2de3" tira só a segunda terça parte: foto aqui demora.
	var f := _fatia()
	return (n - 1) % f[1] == f[0] - 1

func _fotos_da_loja() -> void:
	if not fotos or not _parte_da_foto(1):
		return
	var l := jogo.armas.loja
	jogo.tela.visible = false
	_por(l.to_global(Vector3(-0.8, 0.1, -0.6)))
	jogo.jogador.rotation.y = l.rotation.y
	await _espera(0.6)
	for f in [["arma_loja_fora", Vector3(-10, 3.2, 16), Vector3(0, 2.2, 0)], ["arma_loja_dentro", Vector3(-4.2, 2.0, 3.6), Vector3(1.0, 1.4, -4)], ["arma_loja_canto", Vector3(6.0, 2.2, -1.0), Vector3(-6, 1.0, 1.0)]]:
		await _de(l.to_global(f[1]), l.to_global(f[2]), f[0] + ("_nova" if jogo.cidade is CidadeNova else ""))
	jogo.tela.visible = true
	jogo.local.set_process(true)

func _fotos_da_rua() -> void:
	var p := jogo.jogador
	var a := jogo.armas
	if _parte_da_foto(2):
		await _limpo("fuzil")
		a.dar(p, "ovo")
		a.dar(p, "pistola")
		a.dar(p, "extintor")
		var i := _bicho(Vector3(1.5, 0, -9))
		jogo.local.virar_para(-0.16, -0.03)
		p.comando.olhar = -0.16
		p.comando.mirar = true
		p.comando.alvo = i.global_position + Vector3(0, 1.1, 0)
		await _espera(0.8)
		p.comando.atirar = true
		await _espera(0.1)
		await _foto("arma_mira")
		p.comando.atirar = false
		jogo.local.roda = true
		jogo.local.roda_mira = Vector2(50, -20)
		await _foto("arma_roda")
		jogo.local.roda = false
		await _limpo("bombinha")
		jogo.local.virar_para(0.0, -0.18)
		p.comando.mirar = true
		await _espera(0.8)
		p.comando.alvo = jogo.local._para_onde()
		await _foto("arma_arco")
	if _parte_da_foto(3):
		await _limpo()
		_por(jogo.cidade.pontos["portao_colegio"] + Vector3(5.6, 0, 1.4))
		await _espera(0.4)
		await _de(jogo.cidade.pontos["portao_colegio"] + Vector3(4.0, 2.0, 4.4), jogo.armas.portao.global_position + Vector3(0.3, 0.9, 0), "arma_portao")
		await _limpo("fedor")
		var i := _bicho(Vector3(1, 0, -8))
		_pedestre(Vector3(-3, 0, -9))
		await _usa(1, _palco_em + Vector3(0, 0, -8))
		await _espera(2.6)
		p.comando.mirar = false
		await _de(_palco_em + Vector3(4, 2.4, 1), _palco_em + Vector3(0, 0.8, -8), "arma_fedor")
		await _limpo("gude")
		await _usa(1, _palco_em + Vector3(0, 0, -5))
		await _espera(1.0)
		p.comando.mirar = false
		var c: Vector3 = get_tree().get_nodes_in_group("sujeira")[0].global_position
		i = _bicho(c - _palco_em + Vector3(0, 0, -2.6))
		i.rota = [c + Vector3(0, 0, 4)]
		for k in 40:
			await _espera(0.1)
			if i._caido:
				break
		await _espera(0.5)
		await _de(c + Vector3(3.0, 1.7, 2.2), c + Vector3(0, 0.4, 0), "arma_gude")
		await _limpo("extintor")
		_bicho(Vector3(0, 0, -4))
		p.comando.mirar = true
		p.comando.atirar = true
		await _espera(0.12)
		await _de(_palco_em + Vector3(4.6, 1.9, 0.4), _palco_em + Vector3(0, 1.0, -2), "arma_extintor")
	if _parte_da_foto(4):
		await _limpo()
		_por(_palco_em + Vector3(0, 0, 12))
		var fila: Array[Personagem] = []
		for k in Armas.ordem.size():
			var q := Personagem.new()
			q.id = Jogo.TURMA[k % 10]
			jogo.add_child(q)
			q.lanterna.visible = false
			q.global_position = _palco_em + Vector3((k % 6 - 2.5 + k / 6 * 0.5) * 1.35, 0.1, -5.0 - k / 6 * 2.0)
			q.comando.olhar = PI + 0.75
			q.rotation.y = q.comando.olhar
			q.reset_physics_interpolation()
			a.dar(q, Armas.ordem[k])
			q.comando.sacar = Armas.ordem[k]
			fila.append(q)
		jogo.tela.visible = false
		await _espera(0.8)
		await _de(_palco_em + Vector3(0, 2.1, 0.6), _palco_em + Vector3(0, 0.75, -5.5), "arma_todas")
		for q in fila:
			q.comando.mirar = true
		await _espera(0.6)
		await _foto("arma_todas_mirando")
		for q in fila:
			q.free()
		jogo.tela.visible = true
		jogo.tela.abrir_mapa(true)
		await _foto("arma_mapa")
		jogo.tela.abrir_mapa(false)
	jogo.local.set_process(true)
