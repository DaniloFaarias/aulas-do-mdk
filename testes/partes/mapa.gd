extends ParteRobo
## Tela do mapa, radar, rota, abas e textos, com mouse e teclado de verdade.

var t: Tela
var m: TelaMapa

func _init() -> void:
	ordem = 3

func jogar() -> void:
	_letras()
	t = jogo.tela
	m = t._mapa
	jogo.ceu.hora = 15.0
	var antes := Ajustes.arquivo
	Ajustes.arquivo = "user://ajustes_teste.json"
	var janela := get_window().size
	get_window().size = Vector2i(1280, 720)  # sem janela, a tela nasce quadrada
	await _quadros()
	await _abrir()
	await _zoom_e_arrasto()
	await _rota()
	await _radar()
	await _abas()
	await _ajustes()
	await _textos()
	await _livre_para_o_clique()
	if fotos:
		await _fotos()
	get_window().size = janela
	DirAccess.remove_absolute(Ajustes.arquivo)
	Ajustes.arquivo = antes

# ---------- mouse e teclado ----------

func _quadros(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _tecla(k: Key, dura := 0.05) -> void:
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(dura)

func _mover(p: Vector2, vem := Vector2.ZERO, apertado := false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = vem
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
	get_viewport().push_input(e, true)

func _botao(p: Vector2, b: MouseButton, liga: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = b
	e.pressed = liga
	get_viewport().push_input(e, true)

func _clicar(p: Vector2) -> void:
	_mover(p)
	await _quadros(1)
	_botao(p, MOUSE_BUTTON_LEFT, true)
	await _quadros(1)
	_botao(p, MOUSE_BUTTON_LEFT, false)
	await _quadros(3)

func _roda(p: Vector2, b: MouseButton, vezes: int) -> void:
	_mover(p)
	for i in vezes:
		_botao(p, b, true)
		_botao(p, b, false)
	await _quadros(60)

func _vazio() -> Vector2:
	## Um ponto do mapa longe de ícone, para o clique não grudar em nada.
	for y in range(200, 600, 40):
		for x in range(200, 900, 40):
			if m._no_mapa().all(func(i): return i[6].distance_to(Vector2(x, y)) > 40.0) and jogo.cidade.limites().has_point(Vector2(m.para_mundo(Vector2(x, y)).x, m.para_mundo(Vector2(x, y)).z)):
				return Vector2(x, y)
	return Vector2(400, 300)

func _plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# ---------- as provas ----------

func _abrir() -> void:
	for k in [KEY_M, KEY_TAB]:
		await _tecla(k)
		var abriu := t.mapa_aberto and m.is_visible_in_tree() and get_tree().paused and not t._hud.visible
		_confere(abriu and m.para_tela(jogo.jogador.global_position).distance_to(m.size / 2) < 1.0, "%s abre o mapa centrado em você, com o jogo parado" % OS.get_keycode_string(k), m.para_tela(jogo.jogador.global_position))
		await _tecla(KEY_ESCAPE if k == KEY_TAB else k)
		_confere(not t.mapa_aberto and not m.visible and not get_tree().paused and t._hud.visible, "%s volta ao jogo" % ("Esc" if k == KEY_TAB else "M"))
	await _tecla(KEY_TAB)
	await _tecla(KEY_TAB)
	_confere(not t.mapa_aberto, "Tab também volta")

func _zoom_e_arrasto() -> void:
	t.abrir_mapa(true)
	await _quadros()
	var p := Vector2(500, 400)
	var mundo := m.para_mundo(p)
	_confere(m.para_tela(mundo).distance_to(p) < 0.01, "tela e mundo dão a volta certa")
	var era := m.escala
	await _roda(p, MOUSE_BUTTON_WHEEL_UP, 3)
	_confere(m.escala > era * 1.8 and m.para_tela(mundo).distance_to(p) < 1.0, "a roda aproxima no ponto debaixo do cursor", "%.2f para %.2f, saiu %.2f" % [era, m.escala, m.para_tela(mundo).distance_to(p)])
	var letra := m.nomes.duplicate()
	await _roda(p, MOUSE_BUTTON_WHEEL_UP, 30)
	_confere(absf(m.escala - TelaMapa.MAIOR) < 0.01, "o zoom tem limite de perto", m.escala)
	await _roda(m.size / 2, MOUSE_BUTTON_WHEEL_DOWN, 40)
	var toda := jogo.cidade.limites().size * m.escala
	_confere(absf(m.escala - m.menor()) < 0.01 and toda.x < m.size.x and toda.y < m.size.y, "e de longe, com a cidade toda na tela", m.escala)
	letra.append_array(m.nomes)
	_confere(letra.all(func(r): return r.size.y < 60.0), "nome de bairro não cresce com o zoom")
	# em todo zoom, nenhum nome por cima de outro
	var batem := 0
	var menos := 99
	for e in [m.menor(), 1.5, 2.2, 3.5, 6.0]:
		m.escala = e
		m._quer = e
		m.ir_para(jogo.cidade.pontos["praca"] if _nova() else Vector3(230, 0, 200))
		await _quadros(3)
		menos = mini(menos, m.nomes.size())
		for i in m.nomes.size():
			for k in i:
				batem += int(m.nomes[i].intersects(m.nomes[k]))
	_confere(batem == 0 and menos >= 1, "nomes dos bairros não se sobrepõem", "%d batidas, no mínimo %d nomes" % [batem, menos])
	m.escala = m.menor()
	m._quer = m.escala
	await _quadros(3)
	_confere(m.nomes.size() >= ceili(jogo.cidade.bairros.size() * 0.8), "de longe dá para ler quase todos os bairros", "%d de %d" % [m.nomes.size(), jogo.cidade.bairros.size()])
	# arrastar
	m.escala = 3.0
	m._quer = 3.0
	m.ir_para(jogo.cidade.pontos["praca"] if _nova() else Vector3(230, 0, 200))
	await _quadros()
	var antes := t.ponto
	mundo = m.para_mundo(p)
	_mover(p)
	_botao(p, MOUSE_BUTTON_LEFT, true)
	for i in 10:
		_mover(p + Vector2(12, -8) * (i + 1), Vector2(12, -8), true)
		await _quadros(1)
	_botao(p + Vector2(120, -80), MOUSE_BUTTON_LEFT, false)
	await _quadros()
	_confere(m.para_tela(mundo).distance_to(p + Vector2(120, -80)) < 1.5 and t.ponto == antes, "arrastar leva o mapa junto e não marca nada", m.para_tela(mundo))
	var x := m.centro.x
	await _tecla(KEY_D, 0.4)
	_confere(m.centro.x > x + 20.0, "D anda para leste no mapa", "%.0f m" % (m.centro.x - x))
	t.abrir_mapa(false)
	await _quadros()

func _na_rua(p: Vector3) -> float:
	## Distância do ponto até a rua mais perto.
	if _nova():  # a linha corta a curva de 14 em 14 m, e aí sai um palmo do eixo
		return maxf(0.0, jogo.cidade.ruas.perto(p).get("longe", 99.0) - 0.8)
	return minf(absf(p.x - roundf(p.x / Cidade.P) * Cidade.P), absf(p.z - roundf(p.z / Cidade.P) * Cidade.P))

func _rota() -> void:
	var c := jogo.cidade
	Partida.missao = ""
	t.ponto = Vector3.INF
	_por(c.pontos["praca"])
	await _espera(0.2)
	_confere(t.rota.caminho.is_empty() and t.rota.borda.visible_instance_count == 0, "sem marca nem missão não há rota")
	t.abrir_mapa(true)
	await _quadros()
	var q := _vazio()
	var mundo := m.para_mundo(q)
	await _clicar(q)
	_confere(t.ponto != Vector3.INF and t.ponto.distance_to(mundo) < 0.5, "clique marca o lugar certo do mundo", "%s, esperado %s" % [t.ponto, mundo])
	var r := t.rota.resta()
	var fora := 0
	for k in r.size() - 2:
		for i in 10:
			fora += int(_na_rua(r[k].lerp(r[k + 1], i / 10.0)) > 0.2)
	_confere(r.size() >= 2 and fora == 0 and _plano(r[-1]).distance_to(_plano(t.ponto)) < 0.1, "a rota segue as ruas e chega na marca", "%d pontos, %d fora da rua" % [r.size(), fora])
	_confere(t.rota.miolo.visible_instance_count == t.rota.caminho.size() - 1 and t.rota.borda.visible_instance_count == t.rota.miolo.visible_instance_count, "a linha está desenhada, com contorno", t.rota.miolo.visible_instance_count)
	await _clicar(q)
	_confere(t.ponto == Vector3.INF and t.rota.caminho.is_empty(), "clicar em cima da marca tira a rota")
	# em cima de um ícone, a marca vai para o lugar dele
	var ic: Array = m._no_mapa().filter(func(i): return i[4] == "$" and Rect2(60, 80, 850, 560).has_point(i[6]))
	_confere(not ic.is_empty(), "há loja no mapa perto da praça")
	if ic.is_empty():
		return
	_mover(ic[0][6] + Vector2(3, 2))
	await _quadros(3)
	_confere(m.etiqueta in jogo.cidade.lugares.map(func(l): return l.nome), "o cursor em cima do ícone mostra o nome", m.etiqueta)
	await _clicar(ic[0][6] + Vector2(3, 2))
	_confere(_plano(t.ponto).distance_to(_plano(ic[0][0])) < 0.1, "clicar num ícone marca o lugar dele")
	# o painel cobre o mapa: clique nele não marca
	t.ponto = Vector3.INF
	await _clicar(m._painel.get_global_rect().get_center())
	_confere(t.ponto == Vector3.INF, "clique no painel não marca o mapa")
	t.abrir_mapa(false)
	# andando
	t.ponto = c.no(5, 3)
	_por(c.no(2, 1))
	await _espera(0.2)
	var quantas := t.rota.refeitas
	var inteira := Rotas.comprimento(t.rota.resta())
	var anda := t.rota.resta()
	for k in anda.size() - 1:
		var passos := ceili(anda[k].distance_to(anda[k + 1]) / 6.0)
		for i in passos:
			var onde := anda[k].lerp(anda[k + 1], float(i) / passos)
			if onde.distance_to(t.ponto) > 30.0:
				_por(onde)
				await _quadros(1)
	var falta := Rotas.comprimento(t.rota.resta())
	_confere(t.rota.refeitas == quantas and falta < inteira * 0.3, "a linha encurta conforme se anda, sem procurar de novo", "%.0f m para %.0f m" % [inteira, falta])
	_por(_cruzamento(0, 4))
	await _espera(0.7)
	_confere(t.rota.refeitas > quantas and _plano(t.rota.resta()[0]).distance_to(_plano(_cruzamento(0, 4))) < 6.0, "fora do caminho, procura outro", "%d vezes" % (t.rota.refeitas - quantas))
	_por(t.ponto + Vector3(3, 0, 0))
	await _espera(0.3)
	_confere(t.ponto == Vector3.INF and t.rota.caminho.is_empty() and t.rota.borda.visible_instance_count == 0, "a rota some ao chegar")
	# com missão e sem marca, vai para o objetivo
	_por(c.pontos["praca"])
	Partida.missao = "regra67"
	Partida.passo = 1
	await _espera(0.2)
	_confere(_plano(t.rota.resta()[-1]).distance_to(_plano(c.pontos["atacadao"])) < 0.1, "sem marca, a rota vai ao objetivo da missão")
	Partida.missao = ""
	Partida.passo = 0
	await _espera(0.1)
	# estrada curva: o desenho aceita qualquer polilinha
	var reg := Regiao.new()
	var curva := PackedVector2Array()
	for p in reg.estradas[0].curva.get_baked_points():
		curva.append(_plano(p))
	var bordas := DesenhoMapa.Pecas.new()
	var miolos := DesenhoMapa.Pecas.new()
	DesenhoMapa.estrada(bordas, miolos, curva, reg.estradas[0].largura, true)
	var solta := 0
	for k in miolos.lista.size():  # a ponta redonda de cada pedaço cai no ponto da curva
		var meia: float = miolos.lista[k][2].r - miolos.lista[k][2].g
		solta += int((miolos.lista[k][0] * Vector2(meia, 0)).distance_to(curva[k + 1]) > 0.01)
	_confere(miolos.lista.size() == curva.size() - 1 and solta == 0, "estrada curva da região sai inteira no desenho", "%d pedaços" % miolos.lista.size())

func _radar() -> void:
	var r: Radar = t._radar
	_por(_cruzamento(3, 2))
	await _espera(0.2)
	jogo.local.virar_para(0.0)
	await _quadros(4)
	var o := jogo.jogador.global_position
	var c := Vector2.ONE * Radar.RAIO
	var norte := r.onde(o + Vector3(0, 0, -30)) - c
	_confere(norte.normalized().distance_to(Vector2.UP) < 0.1, "olhando para o norte, o norte fica em cima", norte)
	jogo.local.virar_para(PI / 2)  # oeste
	await _quadros(4)
	var oeste := r.onde(o + Vector3(-30, 0, 0)) - c
	norte = r.onde(o + Vector3(0, 0, -30)) - c
	_confere(oeste.normalized().distance_to(Vector2.UP) < 0.1 and norte.normalized().distance_to(Vector2.RIGHT) < 0.1, "o radar gira com a câmera", "oeste em %s, norte em %s" % [oeste, norte])
	var desenhado: Vector2 = r.desenho.transform * Vector2(o.x - 30.0, o.z)
	_confere(desenhado.distance_to(oeste + c) < 0.5, "as ruas do radar giram junto com os ícones", desenhado)
	var longe := r.na_borda(r.onde(o + Vector3(400, 0, 0)))
	_confere(absf(longe.distance_to(c) - (Radar.RAIO - 8.0)) < 0.1 and (longe - c).normalized().distance_to((r.onde(o + Vector3(400, 0, 0)) - c).normalized()) < 0.01, "alvo longe fica preso na borda, na direção certa", longe)
	_confere(r.na_borda(c + Vector2(10, 5)) == c + Vector2(10, 5), "alvo perto fica no lugar")
	# velocidade abre o radar
	_limpar_rua(o, 60.0)
	var parado := r.escala
	var carro := jogo.transito.criar("hatch", Vector3(140, 0.2, 2.3) if _nova() else jogo.cidade.no(1, 2) + Vector3(12, 0.2, 2.3), -PI / 2)
	jogo.jogador.entrar(carro)
	for i in 100:
		carro.velocidade = 26.0
		await get_tree().physics_frame
	await _quadros(2)
	_confere(r.escala < parado * 0.85, "o radar abre com a velocidade", "%.2f para %.2f" % [parado, r.escala])
	carro.velocidade = 0.0
	# polícia
	Partida.procurado = 0.0
	Partida.aprontou(3.0)
	for i in 20:
		await _espera(0.5)
		Partida.procurado = 3.0
		if not jogo.transito.viaturas.is_empty():
			break
	var cores := {}
	for i in 40:
		for x in t.marcas():
			if x[5] == "policia":
				cores[x[1]] = x[3]
		OS.delay_msec(15)
	_confere(cores.has(Estilo.VERMELHO) and cores.has(Estilo.AZUL) and cores.values().all(func(v): return v), "polícia pisca vermelho e azul no radar", "%d viaturas, %d cores" % [jogo.transito.viaturas.size(), cores.size()])
	print("    radar: %.0f microssegundos por quadro" % r.custo)
	_confere(r.custo < 1500.0, "o radar é leve", "%.0f us" % r.custo)
	Partida.procurado = 0.0
	jogo.jogador.sair()
	carro.free()
	await _espera(0.5)

func _abas() -> void:
	_por(jogo.cidade.pontos["praca"])
	t.abrir_mapa(true)
	await _quadros(4)
	for i in [1, 2, 3, 4, 5, 0]:
		await _clicar(m._botoes[i].get_global_rect().get_center())
		_confere(m.aba == i and m._pagina.visible == (i > 0) and m._painel.visible == (i == 0), "clique abre a aba " + TelaMapa.ABAS[i])
	await _tecla(KEY_E)
	_confere(m.aba == 1, "E passa para a próxima aba")
	await _tecla(KEY_Q)
	await _tecla(KEY_Q)
	_confere(m.aba == TelaMapa.ABAS.size() - 1, "Q volta, dando a volta")
	m.trocar_aba(1)
	await _quadros(4)
	var linhas := m._pagina.find_children("missao_*", "PanelContainer", true, false)
	_confere(linhas.size() == Partida.missoes.size() and linhas.all(func(l): return m._pagina.get_global_rect().encloses(l.get_global_rect())), "todas as missões cabem na aba", linhas.size())
	var linha: Control = linhas.filter(func(l): return l.name == "missao_plantao")[0]
	await _clicar(linha.get_global_rect().get_center())
	var onde: Vector3 = jogo.cidade.pontos[Partida.missoes["plantao"].inicio]
	_confere(m.aba == 0 and _plano(t.ponto).distance_to(_plano(onde)) < 0.1 and _plano(t.rota.resta()[-1]).distance_to(_plano(onde)) < 0.1, "clicar numa missão marca a rota até ela", t.ponto)
	var livre := Rect2(0, TelaMapa.ALTO, m.size.x - TelaMapa.PAINEL, m.size.y - TelaMapa.ALTO - TelaMapa.BAIXO)
	_confere(livre.has_point(m.para_tela(onde)) and livre.has_point(m.para_tela(jogo.jogador.global_position)), "e mostra você e a missão na tela")
	t.ponto = Vector3.INF
	m.trocar_aba(2)
	await _quadros(4)
	linhas = m._pagina.find_children("turma_*", "PanelContainer", true, false)
	_confere(linhas.size() == 10, "a aba da turma mostra os dez")
	linha = linhas.filter(func(l): return l.name == "turma_kevin")[0]
	await _clicar(linha.get_global_rect().get_center())
	_confere(jogo.jogador.id == "kevin" and t.mapa_aberto, "clicar em alguém da turma troca para ele")
	m.trocar_aba(3)
	await _quadros(4)
	var escrito := " ".join(m._pagina.find_children("*", "Label", true, false).map(func(l): return l.text))
	_confere(Poderes.lista("kevin").all(func(d): return d.nome in escrito and "recarga %d s" % int(d.recarga) in escrito), "a aba dos poderes é a de quem está jogando")
	_confere(Jogo.TURMA.all(func(id): return Paginas.FAZ[id].size() == Poderes.lista(id).size()), "todo poder tem explicação")
	jogo.trocar("danilo")
	t.abrir_mapa(false)
	await _quadros()

func _ajustes() -> void:
	var era := [Ajustes.volume, Ajustes.sensibilidade, Ajustes.escala, Ajustes.sombra]
	t.abrir_mapa(true)
	m.trocar_aba(4)
	await _quadros(4)
	var s: HSlider = m._pagina.find_child("volume", true, false)
	await _clicar(s.get_global_rect().position + s.size * Vector2(0.3, 0.5))
	_confere(absf(Ajustes.volume - 0.3) < 0.06 and absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - Ajustes.volume) < 0.01, "o volume muda o som do jogo", Ajustes.volume)
	s = m._pagina.find_child("sensibilidade", true, false)
	await _clicar(s.get_global_rect().position + s.size * Vector2(0.8, 0.5))
	_confere(Ajustes.sensibilidade > 2.0, "a sensibilidade muda", Ajustes.sensibilidade)
	await _clicar(m._pagina.find_child("escala_0_5", true, false).get_global_rect().get_center())
	await _clicar(m._pagina.find_child("sombra_0", true, false).get_global_rect().get_center())
	_confere(get_viewport().scaling_3d_scale == 0.5 and not jogo.ceu._sol.shadow_enabled, "resolução e sombra valem na hora")
	var quis := [Ajustes.volume, Ajustes.sensibilidade, Ajustes.escala, Ajustes.sombra]
	Ajustes.volume = 1.0
	Ajustes.sensibilidade = 1.0
	Ajustes.escala = 1.0
	Ajustes.sombra = 2
	Ajustes.carregar()
	_confere(quis == [Ajustes.volume, Ajustes.sensibilidade, Ajustes.escala, Ajustes.sombra], "os ajustes são guardados e lidos", quis)
	Ajustes.volume = era[0]
	Ajustes.sensibilidade = era[1]
	Ajustes.escala = era[2]
	Ajustes.sombra = era[3]
	Ajustes.aplicar(jogo)
	t.abrir_mapa(false)
	await _quadros()

func _batidas() -> Array:
	## Pares de textos visíveis que caem um em cima do outro, e textos que saem da tela.
	var l: Array = t.find_children("*", "Label", true, false).filter(func(x): return x.is_visible_in_tree() and x.text != "" and x.modulate.a > 0.0)
	var r := []
	var tudo := get_viewport().get_visible_rect().grow(1.0)
	for i in l.size():
		var a: Rect2 = l[i].get_global_rect()
		var rola: Node = l[i].get_parent()
		while rola and not rola is ScrollContainer:
			rola = rola.get_parent()
		if not rola and not tudo.encloses(a):
			r.append("'%s' sai da tela" % l[i].text)
		if rola:  # dentro da rolagem só conta o pedaço que aparece; o resto está escondido pelo corte
			a = a.intersection((rola as Control).get_global_rect())
			if not a.has_area():
				continue
		for k in i:
			var b: Rect2 = l[k].get_global_rect()
			var rola_k: Node = l[k].get_parent()
			while rola_k and not rola_k is ScrollContainer:
				rola_k = rola_k.get_parent()
			if rola_k:
				b = b.intersection((rola_k as Control).get_global_rect())
			if b.size.x <= 2.0 or b.size.y <= 2.0 or a.size.x <= 2.0 or a.size.y <= 2.0:
				continue
			if a.grow(-1.0).intersects(b.grow(-1.0)):
				r.append("'%s' com '%s'" % [l[i].text, l[k].text])
	return r

func _textos() -> void:
	var janela := get_window().size
	var base := get_window().content_scale_size
	jogo.gente.lista.map(func(g): g.no.free())
	jogo.gente.lista.clear()
	# a pior hora: missão com relógio, título, fala comprida, dica, estrelas e bairro ao mesmo tempo
	for tam in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1024, 768)]:
		get_window().size = tam
		get_window().content_scale_size = tam if tam.x > 1280 else base  # sem esticar, para medir no tamanho cheio
		_por(jogo.cidade.pontos["mercado"])
		Partida.missao = ""
		await _quadros(3)
		t.grande("Jantar da Liga da Justiça")
		t.falar("Regra nova: chegar no Atacadão em 67 segundos. Quem não chegar, votou contra. A cidade é de vocês. M abre o mapa, E entra nos carros, Espaço pula, clique soca.")
		t._bairro = ""
		Partida.procurado = 5.0
		t._ve_poderes = 9.0  # a pior hora é com os poderes à mostra
		await _quadros(4)
		var dica: bool = t._dica.visible and t._txt.tecla.text == "E"
		Partida.missao = "procedimento"
		Partida.tempo = 67.0
		await _quadros(3)
		var ruim := _batidas()
		var paineis := [t._missao, t._estado, t._poderes, t._fala, t._radar, t._titulo]
		for i in paineis.size():
			if not get_viewport().get_visible_rect().encloses(paineis[i].get_global_rect()):
				ruim.append("painel %d sai da tela" % i)
			for k in i:
				if paineis[i].get_global_rect().intersects(paineis[k].get_global_rect()):
					ruim.append("painel %d com %d" % [i, k])
		var meio := get_viewport().get_visible_rect().size.y * 0.4
		_confere(dica and t._fala.visible and t._txt.grande.is_visible_in_tree() and ruim.is_empty(), "textos do jogo não se atropelam em %dx%d" % [tam.x, tam.y], "%s %s" % [get_viewport().get_visible_rect().size, ruim])
		_confere(t._titulo.get_global_rect().end.y < meio, "o título não cobre o personagem em %dx%d" % [tam.x, tam.y], t._titulo.get_global_rect())
		t.abrir_mapa(true)
		for i in TelaMapa.ABAS.size():
			m.trocar_aba(i)
			await _quadros(4)
			ruim = _batidas()
			_confere(ruim.is_empty(), "aba %s limpa em %dx%d" % [TelaMapa.ABAS[i], tam.x, tam.y], ruim)
		t.abrir_mapa(false)
		Partida.missao = ""
		Partida.tempo = 0.0
		Partida.procurado = 0.0
	get_window().size = janela
	get_window().content_scale_size = base
	t._grande_t = 0.0
	t._fala_t = 0.0
	await _quadros(3)
	_confere(not t._fala.visible and not t._missao.visible, "sem o que dizer, os painéis somem")

func _livre_para_o_clique() -> void:
	var param := t._hud.find_children("*", "Control", true, false).filter(func(c): return c.mouse_filter != Control.MOUSE_FILTER_IGNORE)
	_confere(param.is_empty(), "nada na tela do jogo segura o clique do soco", param)

# ---------- fotos ----------

func _fotos() -> void:
	var c := jogo.cidade
	var janela := get_window().size
	get_window().size = Vector2i(1280, 720)
	_por(c.pontos["praca"])
	Partida.dinheiro = 2350
	await _espera(1.0)
	await _foto("mapa_radar_a_pe", 0.6)
	t.abrir_mapa(true)
	m.escala = m.menor()
	m._quer = m.escala
	m.centro = c.limites().get_center() + Vector2(120, 0)
	await _foto("mapa_inteiro")
	Partida.missao = "regra67"
	Partida.passo = 1
	_por(c.pontos["lan"])
	await _quadros(3)
	m.enquadrar(jogo.jogador.global_position, c.pontos["atacadao"])
	await _foto("mapa_rota")
	m.escala = 4.0
	m._quer = 4.0
	m.ir_para(c.pontos["praca"])
	await _foto("mapa_perto")
	for i in range(1, TelaMapa.ABAS.size()):
		m.trocar_aba(i)
		await _foto("mapa_aba_%d" % i)
	get_window().size = Vector2i(1920, 1080)
	m.trocar_aba(0)
	m.enquadrar(jogo.jogador.global_position, c.pontos["atacadao"])
	await _foto("mapa_rota_1080")
	get_window().size = Vector2i(1280, 720)
	t.abrir_mapa(false)
	# de carro, com rota e polícia
	_por(c.no(2, 3))
	_limpar_rua(c.no(2, 3), 90.0)
	var carro := jogo.transito.criar("hatch", c.no(1, 3) + Vector3(14, 0.2, 2.3), -PI / 2)
	jogo.jogador.entrar(carro)
	Partida.aprontou(3.0)
	for i in 30:
		Partida.procurado = 3.0
		await _espera(0.5)
		if jogo.transito.viaturas.any(func(v): return v.global_position.distance_to(carro.global_position) < 70.0):
			break
	t.falar("Regra nova: chegar no Atacadão em 67 segundos. Quem não chegar, votou contra.")
	Partida.tempo = 52.0
	for i in 60:
		carro.velocidade = 15.0
		await get_tree().physics_frame
	await _foto("mapa_radar_carro", carro.rotation.y, -0.17)
	Partida.missao = ""
	Partida.passo = 0
	Partida.tempo = 0.0
	Partida.procurado = 0.0
	carro.velocidade = 0.0
	carro.lateral = 0.0
	jogo.jogador.sair()
	carro.free()
	_por(c.pontos["mercado"])
	t.grande("MISSÃO CUMPRIDA!\nR$ 500", 5.0)
	await _espera(0.5)
	await _foto("mapa_textos", 0.6)
	t._grande_t = 0.0
	t._fala_t = 0.0
	# a roda de break, com o título na tela
	_por(c.pontos["roda"])
	Partida.missao = "roda_de_break"
	Partida.danca = {"seta": 2, "t": 0.5, "dura": 1.2, "veio": 0.0, "n": 5, "acertos": 3}
	t.grande("Roda de break")
	await _quadros(3)
	await _foto("mapa_roda", 0.6)
	Partida.missao = ""
	Partida.danca.clear()
	t._grande_t = 0.0
	Partida.abrir_cena("regra67_inicio")
	await _espera(2.0)
	await _foto("mapa_cena")
	Partida.jogadores[0].comando.pular = true
	await _espera(0.6)
	get_window().size = janela
	_por(c.nasce)
	await _espera(0.3)

func _letras() -> void:
	## Cada dono de missão tem a sua letra no mapa.
	var de := {}
	var iguais := []
	for id in Partida.missoes:
		var m: Dictionary = Partida.missoes[id]
		var l := Tela.letra_da_missao(m)
		if de.get(l, m.dono) != m.dono:
			iguais.append("%s: %s e %s" % [l, de[l], m.dono])
		de[l] = m.dono
	_confere(iguais.is_empty() and de.size() > 8, "cada dono de missão tem a sua letra", iguais)
