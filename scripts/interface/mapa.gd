class_name TelaMapa
extends Control
## A tela do mapa, com as abas. Aberta, o jogo está parado.
## Roda do mouse aproxima no cursor, arrastar move, clique marca a rota.

const ALTO := 50.0           ## barra de cima
const BAIXO := 36.0
const PAINEL := 250.0        ## largura do painel da direita
const ABAS := ["Mapa", "Missões", "Turma", "Poderes", "Ajustes", "Controles"]
const MAIOR := 7.0           ## pontos por metro, no zoom mais perto

var tela: Tela
var aba := 0
var escala := 2.0
var centro := Vector2.ZERO           ## metros, no meio da tela
var nomes: Array[Rect2] = []         ## onde ficou cada nome de lugar, sem um por cima do outro
var desenho: DesenhoMapa
var _quer := 2.0                     ## escala para onde o zoom está indo
var _ancora := Vector2.ZERO          ## ponto da tela que não sai do lugar no zoom
var _apertou := Vector2.INF
var _arrasta := false
var _cursor := Vector2.INF
var etiqueta := ""                   ## nome do ícone debaixo do cursor
var _cima := Control.new()
var _botoes: Array[Button] = []
var _hora := Estilo.rotulo("", 17, Estilo.CLARO, true)
var _grana := Estilo.rotulo("", 17, Estilo.CLARO, true)
var _teclas := Estilo.rotulo("", 13)
var _painel := PanelContainer.new()
var _missao := Estilo.rotulo("", 16, Estilo.CLARO, true)
var _objetivo := Estilo.rotulo("", 13, Color(0.82, 0.83, 0.8))
var _pagina: Paginas

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	desenho = DesenhoMapa.new([tela.malha, tela.rota.borda, tela.rota.miolo], tela.fundo_mapa)
	add_child(desenho)
	mouse_exited.connect(func(): _cursor = Vector2.INF)
	_cima.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cima.draw.connect(_desenhar)
	add_child(_cima)
	_montar_painel()
	_pagina = Paginas.new()
	_pagina.mapa = self
	add_child(_pagina)
	_montar_barras()
	trocar_aba(0)

func _barra(em_cima: bool) -> HBoxContainer:
	var p := PanelContainer.new()
	var s := Estilo.caixa(Color(Estilo.ESCURO, 0.95), 0, 0).duplicate()
	s.content_margin_left = 24
	s.content_margin_right = 24
	p.add_theme_stylebox_override("panel", s)
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if em_cima else Control.PRESET_BOTTOM_WIDE)
	if em_cima:
		p.offset_bottom = ALTO
	else:
		p.offset_top = -BAIXO
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	return h

func _montar_barras() -> void:
	var h := _barra(true)
	for i in ABAS.size():
		var b := Button.new()
		b.text = ABAS[i]
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(trocar_aba.bind(i))
		h.add_child(b)
		_botoes.append(b)
	var meio := Control.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(meio)
	h.add_child(_hora)
	h.add_child(_grana)
	h.add_theme_constant_override("separation", 20)
	h = _barra(false)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(_teclas)

func _montar_painel() -> void:
	add_child(_painel)
	_painel.add_theme_stylebox_override("panel", Estilo.caixa(Color(Estilo.ESCURO, 0.96), 10, 16))
	_painel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_painel.offset_left = -PAINEL - 16.0
	_painel.offset_right = -16.0
	_painel.offset_top = ALTO + 16.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	_painel.add_child(v)
	v.add_child(Estilo.rotulo("Missão atual", 12, Estilo.CINZA))
	for l: Label in [_missao, _objetivo]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = PAINEL - 32.0
		v.add_child(l)
	var risco := ColorRect.new()
	risco.color = Color(1, 1, 1, 0.18)
	risco.custom_minimum_size.y = 1
	v.add_child(risco)
	for l in Tela.LEGENDA:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var c := Control.new()
		c.custom_minimum_size = Vector2(26, 25)
		c.draw.connect(_icone_da_legenda.bind(c, l))
		h.add_child(c)
		h.add_child(Estilo.rotulo(l[0], 13))
		v.add_child(h)

func _icone_da_legenda(c: Control, l: Array) -> void:
	var p := Vector2(13, 13)
	match l[1]:
		"seta": Estilo.seta(c, p, 0.0, 8.0)
		"policia":
			for k in 2:
				Estilo.icone(c, p + Vector2(k * 11 - 5.5, 0), {"forma": "o", "raio": 5.0, "cor": [Estilo.VERMELHO, Estilo.AZUL][k], "letra": ""})
		_: Estilo.icone(c, p, {"forma": l[1], "raio": 8.5, "cor": l[2], "letra": l[3]})

# ---------- abrir, trocar de aba ----------

func abrir() -> void:
	var o := tela.jogo.jogador.global_position
	centro = Vector2(o.x, o.z)
	escala = 2.0
	_quer = escala
	_apertou = Vector2.INF
	_cursor = Vector2.INF
	_arrasta = false
	trocar_aba(0)
	_process(0.0)

func trocar_aba(i: int) -> void:
	aba = posmod(i, ABAS.size())
	for k in _botoes.size():
		var b := _botoes[k]
		var sim := k == aba
		b.text = ABAS[k].to_upper() if sim else ABAS[k]
		b.add_theme_font_override("font", Estilo.forte if sim else Estilo.letra)
		b.add_theme_font_size_override("font_size", 19 if sim else 15)
		for e in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(e, Estilo.AMARELO if sim else (Estilo.CLARO if "hover" in e else Estilo.CINZA))
		for e in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(e, _risca if sim else StyleBoxEmpty.new())
	_painel.visible = aba == 0
	if Controles.no_controle:
		_teclas.text = Controles.texto("{re} e {acelerar}  zoom      {andar}  mover      {ok}  marcar rota      {aba_anterior} e {aba_proxima}  trocar de aba      {voltar}  voltar ao jogo" if aba == 0 else "{escolhem}  escolher      {ok}  apertar      {aba_anterior} e {aba_proxima}  trocar de aba      {voltar}  voltar ao jogo")
	else:
		_teclas.text = "Roda do mouse  zoom      Arrastar ou WASD  mover      Clique  marcar rota      Q e E  trocar de aba      M  voltar ao jogo" if aba == 0 else "Q e E  trocar de aba      M  voltar ao jogo"
	_pagina.mostrar(aba)

var _risca := _nova_risca()

func _nova_risca() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = Estilo.AMARELO
	s.border_width_bottom = 4
	return s

func tecla(e: InputEvent) -> bool:
	if e is InputEventAction:  # a alavanca ou a cruz do controle, pedindo para andar no menu
		var d: Vector2 = {"cima": Vector2.UP, "baixo": Vector2.DOWN, "esquerda": Vector2.LEFT, "direita": Vector2.RIGHT}.get(Controles.menu(e), Vector2.ZERO)
		if aba > 0 and d != Vector2.ZERO:
			_pagina.nav.andar(d)
		return d != Vector2.ZERO
	if e is InputEventJoypadButton and e.pressed:  # no controle, LB e RB trocam de aba
		if e.is_action("aba_anterior"):
			trocar_aba(aba - 1)
			return true
		if e.is_action("aba_proxima"):
			trocar_aba(aba + 1)
			return true
		if e.is_action("menu_ok"):
			if aba > 0:
				_pagina.nav.apertar()
			else:
				marcar(size / 2)
			return true
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_Q: trocar_aba(aba - 1)
			KEY_E: trocar_aba(aba + 1)
			KEY_EQUAL, KEY_KP_ADD: aproximar(1.5, size / 2)
			KEY_MINUS, KEY_KP_SUBTRACT: aproximar(1.0 / 1.5, size / 2)
			_: return false
		return true
	return false

# ---------- contas ----------

func para_tela(p: Vector3) -> Vector2:
	return size / 2 + (Vector2(p.x, p.z) - centro) * escala

func para_mundo(q: Vector2) -> Vector3:
	var p := centro + (q - size / 2) / escala
	return Vector3(p.x, 0, p.y)

func menor() -> float:
	## Zoom em que a cidade toda cabe entre as barras.
	var t := tela.jogo.cidade.limites().size
	return minf((size.x - PAINEL - 60.0) / t.x, (size.y - ALTO - BAIXO - 30.0) / t.y)

func aproximar(vezes: float, em: Vector2) -> void:
	_quer = clampf(_quer * vezes, menor(), MAIOR)
	_ancora = em

func ir_para(p: Vector3) -> void:
	centro = Vector2(p.x, p.z)
	_prender()

func enquadrar(a: Vector3, b: Vector3) -> void:
	## Os dois pontos na parte livre da tela, à esquerda do painel.
	var t := Vector2(absf(a.x - b.x), absf(a.z - b.z)) + Vector2.ONE * 60.0
	var livre := Vector2(size.x - PAINEL - 40.0, size.y - ALTO - BAIXO)
	escala = clampf(minf(livre.x / t.x, livre.y / t.y), menor(), 3.0)
	_quer = escala
	centro = Vector2(a.x + b.x, a.z + b.z) / 2 + Vector2(PAINEL / 2 + 8.0, 0) / escala
	_prender()

func _prender() -> void:
	var t := tela.jogo.cidade.limites()
	centro = centro.clamp(t.position, t.end)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_hora.text = tela.jogo.ceu.relogio()
	_grana.text = Estilo.dinheiro(Partida.dinheiro)
	if aba != 0:
		return
	if absf(_quer - escala) > 0.0001:
		var fica := para_mundo(_ancora)
		escala = _quer if absf(_quer / escala - 1.0) < 0.004 else lerpf(escala, _quer, 1.0 - exp(-dt * 16.0))
		centro = Vector2(fica.x, fica.z) - (_ancora - size / 2) / escala
		_prender()
	var anda := Vector2(Input.get_axis("esquerda", "direita"), Input.get_axis("frente", "tras"))
	if Controles.no_controle:  # os gatilhos dão o zoom e o alvo fica no meio da tela
		_cursor = size / 2
		var z := Input.get_action_strength("acelerar") - Input.get_action_strength("re")
		if absf(z) > 0.1:
			aproximar(1.0 + z * dt * 2.2, size / 2)
	if anda != Vector2.ZERO:
		centro += anda.limit_length() * 620.0 * dt / escala
		_prender()
	_missao.text = Partida.missoes[Partida.missao].titulo if Partida.missao != "" else "Nenhuma"
	_objetivo.text = tela.objetivo() if Partida.missao != "" else "%d de %d feitas, respeito %d. Escolha uma letra amarela." % [Partida.feitas.size(), Partida.missoes.size(), Partida.respeito]
	desenho.apontar(centro, size / 2, escala)
	_cima.queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_cursor = e.position
	if aba != 0:
		return
	if e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			aproximar(1.25, e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aproximar(0.8, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_apertou = e.position
				_arrasta = false
			elif _apertou != Vector2.INF:
				if not _arrasta:
					marcar(e.position)
				_apertou = Vector2.INF
	elif e is InputEventMouseMotion and _apertou != Vector2.INF:
		if not _arrasta and e.position.distance_to(_apertou) > 5.0:
			_arrasta = true
			centro -= (e.position - _apertou) / escala
		elif _arrasta:
			centro -= e.relative / escala
		_prender()

func marcar(q: Vector2) -> void:
	## Em cima da marca, tira. Em cima de um ícone, vai para o lugar dele.
	if tela.ponto != Vector3.INF and para_tela(tela.ponto).distance_to(q) < 14.0:
		tela.ponto = Vector3.INF
		return
	var p := para_mundo(q)
	var t := tela.jogo.cidade.limites()
	p = Vector3(clampf(p.x, t.position.x, t.end.x), 0, clampf(p.z, t.position.y, t.end.y))
	var perto := 11.0
	for m in _no_mapa():
		if m[5] != "policia" and m[6].distance_to(q) < perto:
			perto = m[6].distance_to(q)
			p = Vector3(m[0].x, 0, m[0].z)
	tela.ponto = p

# ---------- desenho ----------

func _no_mapa() -> Array:
	## As marcas com o lugar na tela em [6]. Ícone de loja sai de cima do de missão.
	var r := []
	for m in tela.marcas():
		r.append(m + [para_tela(m[0])])
	for l in tela.lugares():
		var p := para_tela(l[0])
		for d in [Vector2.ZERO, Vector2(22, 0), Vector2(-22, 0), Vector2(0, -22), Vector2(0, 22), Vector2(22, -22), Vector2(-22, -22)]:
			if r.all(func(o): return o[6].distance_to(p + d) > 20.0):
				r.push_front(l + [p + d])
				break
	return r

func _desenhar() -> void:
	var ic := _no_mapa()
	var ocupado: Array[Rect2] = []
	for m in ic:
		ocupado.append(Rect2(m[6] - Vector2.ONE * (m[2] + 2), Vector2.ONE * (m[2] + 2) * 2))
	var j := tela.jogo.jogador
	var eu := para_tela(j.global_position)
	ocupado.append(Rect2(eu - Vector2.ONE * 14, Vector2.ONE * 28))
	ocupado.append(_painel.get_rect())
	_nomes(ocupado)
	for m in ic:
		Estilo.icone(_cima, m[6], {"forma": m[5], "raio": m[2], "cor": m[1], "letra": m[4]})
	Estilo.seta(_cima, eu, -(j.carro.rotation.y if j.carro else j.rotation.y), 13.0)
	if Controles.no_controle:
		for k in 4:
			var n := Vector2.RIGHT.rotated(k * PI / 2)
			_cima.draw_line(size / 2 + n * 9.0, size / 2 + n * 24.0, Estilo.ESCURO, 5.0, true)
			_cima.draw_line(size / 2 + n * 10.0, size / 2 + n * 23.0, Estilo.CLARO, 2.2, true)
	_etiqueta(ic)

func _nomes(ocupado: Array[Rect2]) -> void:
	## Do bairro maior para o menor, sempre do mesmo tamanho de letra; quem não cabe espera o zoom.
	nomes.clear()
	var l := []
	for b in tela.jogo.cidade.bairros:
		l.append([b[0], Rect2(b[1], b[2], b[3] - b[1], b[4] - b[2])])
	l.sort_custom(func(a, b): return a[1].get_area() > b[1].get_area())
	var tela_toda := Rect2(0, ALTO, size.x, size.y - ALTO - BAIXO)
	for b in l:
		var colegio: bool = b[0] == "Colégio MDK"
		var tam := 19 if colegio else 14
		var cabe: float = b[1].size.x * Cidade.P * escala - 6.0
		var linhas := [""]
		for pal in (b[0].to_upper() if colegio else b[0]).split(" "):
			var junto: String = (linhas[-1] + " " + pal).strip_edges()
			if linhas[-1] != "" and Estilo.forte.get_string_size(junto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > cabe:
				linhas.append(pal)
			else:
				linhas[-1] = junto
		var larg := 0.0
		for t in linhas:
			larg = maxf(larg, Estilo.forte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
		var caixa := Vector2(larg + 6, linhas.size() * (tam + 3) + 4)
		var meio: Vector2 = (b[1].get_center() * Cidade.P - centro) * escala + size / 2
		for d in [Vector2.ZERO, Vector2(0, 20), Vector2(0, -20), Vector2(0, 40), Vector2(0, -40), Vector2(0, 60), Vector2(0, -60), Vector2(46, 0), Vector2(-46, 0), Vector2(46, 24), Vector2(-46, 24), Vector2(46, -24), Vector2(-46, -24), Vector2(80, 0), Vector2(-80, 0), Vector2(0, 86), Vector2(0, -86), Vector2(110, 0), Vector2(-110, 0), Vector2(100, 50), Vector2(-100, 50)]:
			var r := Rect2(meio + d - caixa / 2, caixa)
			if not tela_toda.encloses(r) or ocupado.any(func(o): return o.intersects(r)):
				continue
			ocupado.append(r)
			nomes.append(r)
			for n in linhas.size():
				Estilo.escrever(_cima, Vector2(meio.x + d.x, r.position.y + 2 + (n + 0.5) * (tam + 3)), linhas[n], tam, Estilo.CLARO, 7)
			break

func _etiqueta(ic: Array) -> void:
	## O nome do ícone debaixo do cursor.
	var q := _cursor
	etiqueta = ""
	if _arrasta or q == Vector2.INF:
		return
	for m in ic:
		if m[6].distance_to(q) < 12.0:
			var t := tela.nome_da_marca(m)
			etiqueta = t
			if t != "":
				var larg := Estilo.letra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				var p: Vector2 = m[6] + Vector2(0, -30)
				p.x = clampf(p.x, larg / 2 + 14, size.x - larg / 2 - 14)
				_cima.draw_style_box(Estilo.caixa(Color(Estilo.ESCURO, 0.95), 6, 0), Rect2(p - Vector2(larg / 2 + 9, 13), Vector2(larg + 18, 26)))
				Estilo.escrever(_cima, p, t, 13, Estilo.CLARO, 0, false)
			return
