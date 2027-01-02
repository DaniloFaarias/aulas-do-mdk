class_name Tela
extends CanvasLayer
## Tudo que se vê por cima do jogo. O radar está em radar.gd, o mapa e as abas em mapa.gd e
## paginas.gd, cores e letras em estilo.gd. Os textos moram em pilhas, para um nunca cair em cima do outro.

const LEGENDA := [["Objetivo e rota", "o", Estilo.ROXO, "!"], ["Missão da turma", "o", Estilo.AMARELO, "N"],
	["Loja", "q", Estilo.VERDE, "$"], ["Oficina", "q", Estilo.AZUL, "O"], ["Hospital", "q", Estilo.VERMELHO, "+"],
	["Diversão", "q", Color8(58, 142, 138), "D"], ["Estação", "q", Color8(110, 112, 118), "E"], ["Cemitério", "q", Color8(74, 68, 84), "†"],
	["Polícia atrás de você", "policia", Estilo.VERMELHO, ""], ["Inspetor atrás de você", "o", Color8(150, 30, 30), "I"], ["Você", "seta", Estilo.CLARO, ""],
	["Loja de armas", "q", Color8(196, 110, 52), "A"], ["Salto", "q", Color8(240, 200, 60), "S"],
	["Heliponto, pista e jetpack", "q", Color8(92, 170, 214), "H"]]
const LUGAR := {"loja": 2, "oficina": 3, "hospital": 4, "lazer": 5, "estacao": 6, "terror": 7, "armas": 11}  ## tipo do lugar -> linha da legenda

const LEVE := Color(0.078, 0.09, 0.106, 0.0)   ## o canto não tem painel: cada peça traz o seu fundo escuro
const TEMPO_PODERES := 1.5                    ## quanto os poderes ficam depois de soltar a tecla ou usar um
const PODER := 36.0                          ## altura de uma linha de poder

var jogo: Jogo
var filme := ShaderMaterial.new()
var delirio := 0.0            ## segundos de alucinação da história; a passos.gd quem liga
var mapa_aberto := false
var ponto := Vector3.INF     ## marcado no mapa
var malha: MultiMesh         ## a cidade desenhada, a mesma no mapa e no radar
var rota := RotaMapa.new()
var _txt := {}
var _hud := Control.new()
var _radar := Radar.new()
var _mapa := TelaMapa.new()
var _barras := HudBarras.new()    ## vida, fôlego e procurado, em hud.gd
var _poderes := Control.new()
var dicas := Dicas.new()          ## a caixinha que ensina os controles, em dicas.gd
var _roda := Control.new()
var _armas := ArmaTela.new()
var _missao := PanelContainer.new()   ## em cima, à esquerda, debaixo do _estado
var _estado := PanelContainer.new()   ## em cima, à esquerda: arma, hora, barras e dinheiro
var _titulo := PanelContainer.new()
var _fala := PanelContainer.new()
var _dica := PanelContainer.new()
var _tecla := PanelContainer.new()
var _glifo := Control.new()           ## no controle, o desenho do botão no lugar da tecla
var _botao := "Y"
var _fala_crua := ""
var _ve_poderes := 0.0                ## segundos que os poderes ainda ficam na tela
var _pilhas: Array[VBoxContainer] = []
var _clarao := 0.0
var _fala_t := 0.0
var _bairro_t := 0.0
var _grande_t := 0.0
var _versao_t := 15.0        ## a versão aparece no começo
var _bairro := ""
var fundo_mapa: ArrayMesh            ## terra e água da região, atrás das ruas
var _faixas: Array[ColorRect] = []   ## em cima, embaixo e a tela toda
var _abre := 0.0                     ## 0 a 1, quanto as faixas já entraram

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Ajustes.carregar()
	Ajustes.aplicar(jogo)
	malha = DesenhoMapa.base(jogo.cidade)
	fundo_mapa = DesenhoMapa.fundo(jogo.cidade)
	rota.tela = self
	filme.shader = load("res://shaders/filme.gdshader")
	var f := ColorRect.new()
	f.material = filme
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var louco := LoucuraTela.new()  # os 67, a pichação e os decretos da Loucura do Souza
	louco.jogo = jogo
	add_child(louco)
	_hud.theme = Estilo.tema()
	_mapa.theme = _hud.theme
	_mapa.tela = self
	for c in [_hud, _mapa]:
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(c)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar_hud()
	for c in _hud.find_children("*", "Control", true, false) + [_hud]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE  # o clique do jogo é soco, e não pode parar aqui
	_mapa.visible = false
	for i in 3:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		r.set_anchors_and_offsets_preset([Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE, Control.PRESET_FULL_RECT][i])
		_faixas.append(r)
	var legenda := _texto(self, "legenda", 23, Estilo.CLARO, false, 8)
	legenda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	legenda.offset_left = 80
	legenda.offset_right = -80
	legenda.offset_top = -92
	legenda.offset_bottom = -4
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legenda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pular := _texto(self, "pular", 14, Estilo.CINZA, false, 6)
	pular.text = Controles.texto("{pular_cena} pula a cena")
	pular.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pular.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pular.offset_left = -24
	pular.offset_right = -24
	pular.offset_top = 20
	Controles.trocou.connect(func():  # passou do teclado para o controle: os textos trocam de botão
		pular.text = Controles.texto("{pular_cena} pula a cena")
		_txt.fala.text = Controles.texto(_fala_crua)
		_ajustar(_txt.fala, Estilo.letra, 18, 620.0)
		if mapa_aberto:
			_mapa.trocar_aba(_mapa.aba))
	_em_cena(false)
	Partida.cena_comecou.connect(func(_id): _em_cena(true))
	Partida.cena_acabou.connect(func(_id):
		_em_cena(false)
		_fala_t = 0.0)  # a cena já contou o que a fala ia dizer
	Partida.falou.connect(falar)
	Partida.missao_comecou.connect(func(id):
		ponto = Vector3.INF  # daqui a rota é a da missão
		grande(Partida.missoes[id].titulo, 3.0))
	Partida.missao_acabou.connect(func(id, ok): grande("MISSÃO CUMPRIDA!\n%s" % Estilo.dinheiro(Partida.missoes[id].recompensa) if ok else "MISSÃO FALHOU", 5.0))

static func versao() -> String:
	## Dia e hora em que a página ou o zip foi publicado; no editor fica vazio.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("versao="):
			return "Versão de " + a.trim_prefix("versao=")
	var f := Atualizador.ficha_daqui()
	return "Versão de " + f.texto if not f.is_empty() else ""

func _texto(pai: Node, nome: String, tam: int, cor := Estilo.CLARO, negrito := false, contorno := 0) -> Label:
	var l := Estilo.rotulo("", tam, cor, negrito, contorno)
	if not pai is Control:  # fora do _hud não há tema de onde herdar
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pai.add_child(l)
	_txt[nome] = l
	return l

func _pilha(ancora: int, lado: int, desvio: Rect2) -> VBoxContainer:
	## Coluna presa num canto. desvio: esquerda, cima, direita e embaixo, a partir da âncora.
	var v := VBoxContainer.new()
	_hud.add_child(v)
	v.set_anchors_preset(ancora)
	v.grow_horizontal = lado as Control.GrowDirection
	v.offset_left = desvio.position.x
	v.offset_top = desvio.position.y
	v.offset_right = desvio.size.x
	v.offset_bottom = desvio.size.y
	v.add_theme_constant_override("separation", 8)
	_pilhas.append(v)
	return v

func _montar_hud() -> void:
	# em cima, à esquerda, no jeito dos jogos de 2004: o símbolo da arma e, do lado, hora, barras e dinheiro.
	# Debaixo, o que fazer na missão.
	var v := _pilha(Control.PRESET_TOP_LEFT, Control.GROW_DIRECTION_END, Rect2(20, 16, 20, 16))
	_estado.add_theme_stylebox_override("panel", Estilo.caixa(LEVE, 12, 0))
	_estado.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(_estado)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_estado.add_child(h)
	_armas.tela = self
	_hud.add_child(_armas)
	var rt := RodaTurma.new()
	rt.tela = self
	_hud.add_child(rt)
	_armas.caixa.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(_armas.caixa)
	var m := VBoxContainer.new()
	m.add_theme_constant_override("separation", 1)
	h.add_child(m)
	_texto(m, "hora", 22, Estilo.CLARO, true, 7)
	_barras.tela = self
	m.add_child(_barras)
	_texto(m, "grana", 22, Color8(140, 226, 150), true, 7)
	_texto(m, "nitro", 14, Color(0.45, 0.75, 1.0), true, 5)  # cargas de nitro, só dentro do carro
	v.add_child(_missao)
	m = VBoxContainer.new()
	m.add_theme_constant_override("separation", 3)
	_missao.add_child(m)
	_texto(m, "missao", 12, Estilo.CINZA)
	_texto(m, "objetivo", 16)
	_txt.objetivo.custom_minimum_size.x = 340
	_txt.objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto(m, "tempo", 22, Estilo.AMARELO, true)
	_texto(v, "versao", 12, Estilo.CLARO, false, 5)
	_txt.versao.text = versao()
	# em cima, à direita: os poderes, só quando se pede
	v = _pilha(Control.PRESET_TOP_RIGHT, Control.GROW_DIRECTION_BEGIN, Rect2(-20, 18, -20, 18))
	_poderes.custom_minimum_size.x = 272
	_poderes.draw.connect(_desenha_poderes)
	jogo.poderes.usou.connect(func(p, _d):  # usou: mostra um instante a recarga começando
		if p == jogo.jogador:
			_ve_poderes = TEMPO_PODERES)
	v.add_child(_poderes)
	dicas.jogo = jogo  # debaixo dos poderes, na mesma pilha: nunca um em cima do outro
	v.add_child(dicas)
	# em cima, no meio: título e a roda de break. Fica acima da cabeça de quem joga.
	v = _pilha(Control.PRESET_CENTER_TOP, Control.GROW_DIRECTION_BOTH, Rect2(-225, 22, 225, 22))
	_titulo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_titulo)
	_texto(_titulo, "grande", 32, Estilo.AMARELO, true)
	_txt.grande.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_txt.grande.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roda.custom_minimum_size = Vector2(300, 190)
	_roda.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_roda.draw.connect(_desenha_roda)
	v.add_child(_roda)
	# embaixo, no meio: a fala e, debaixo dela, o que o E faz
	v = _pilha(Control.PRESET_BOTTOM_WIDE, Control.GROW_DIRECTION_BOTH, Rect2(250, -22, -250, -22))
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.alignment = BoxContainer.ALIGNMENT_END
	_fala.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_fala)
	_texto(_fala, "fala", 18)
	_txt.fala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_txt.fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dica.add_theme_stylebox_override("panel", Estilo.caixa(Estilo.PAINEL, 10, 7))
	v.add_child(_dica)
	h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	_dica.add_child(h)
	_tecla.add_theme_stylebox_override("panel", Estilo.caixa(Estilo.AMARELO, 5, 2))
	_tecla.custom_minimum_size.x = 26
	h.add_child(_tecla)
	_texto(_tecla, "tecla", 16, Estilo.ESCURO, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glifo.draw.connect(func(): Glifo.desenhar(_glifo, _glifo.size / 2.0, _botao, 13.0))
	h.add_child(_glifo)
	_texto(h, "dica", 16)
	# nos cantos de baixo: radar e nome do bairro
	_radar.tela = self
	_hud.add_child(_radar)
	_radar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_radar.offset_left = 28
	_radar.offset_right = 28 + Radar.RAIO * 2
	_radar.offset_top = -28 - Radar.RAIO * 2
	_radar.offset_bottom = -28
	var b := _texto(_hud, "bairro", 24, Estilo.CLARO, true, 9)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	b.offset_left = -24
	b.offset_right = -24
	b.offset_top = -20
	b.offset_bottom = -20

func _em_cena(sim: bool) -> void:
	## Na cutscene só ficam as faixas e a legenda; o resto volta de onde parou.
	for nome in ["legenda", "pular"]:
		_txt[nome].visible = sim
	for c in _pilhas + [_radar, _armas, _txt.bairro]:
		c.visible = not sim
	if sim:  # os poderes só voltam quando alguém pedir de novo
		_ve_poderes = 0.0
		_poderes.visible = false

func _cinema(dt: float) -> void:
	_clarao = maxf(0.0, _clarao - dt * 1.6)
	_abre = move_toward(_abre, 1.0 if Partida.cena != "" else 0.0, dt * 4.0)
	var alto := get_viewport().get_visible_rect().size.y * 0.13 * _abre
	_faixas[0].offset_bottom = alto
	_faixas[1].offset_top = -alto
	# depois da cena a tela clareia sozinha
	_faixas[2].color.a = jogo.cena.preto if Partida.cena != "" else move_toward(_faixas[2].color.a, 0.0, dt * 3.5)
	if _clarao > 0.0 and Partida.cena == "":
		_faixas[2].color = Color(1, 1, 1, _clarao)
	else:
		_faixas[2].color = Color(0, 0, 0, _faixas[2].color.a)
	_txt.legenda.text = jogo.cena.fala() if Partida.cena != "" else ""

func cortar() -> void:
	## Corta para o preto, que depois abre sozinho: esconde a mudança de lugar.
	_faixas[2].color = Color.BLACK

func clarao() -> void:
	## Flash de foto.
	_clarao = 1.0

func falar(t: String, dura := 6.0) -> void:
	_fala_crua = t
	t = Controles.texto(t)
	_txt.fala.text = t
	_ajustar(_txt.fala, Estilo.letra, 18, 620.0)
	_fala_t = dura

func falando() -> bool:
	## Fala ou título na tela, ou a voz de alguém tocando.
	return _fala_t > 0.0 and _txt.fala.text != "" or _grande_t > 0.0 or jogo.sons.voz.playing

func _ajustar(l: Label, f: Font, tam: int, maior: float) -> void:
	## Frase curta, painel curto; a comprida quebra linha.
	var larg := 0.0
	for linha in l.text.split("\n"):
		larg = maxf(larg, f.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	l.custom_minimum_size.x = minf(larg + 4.0, maior)

func grande(t: String, dura := 4.0) -> void:
	_txt.grande.text = t
	_ajustar(_txt.grande, Estilo.forte, 32, 420.0)
	_grande_t = dura

func abrir_mapa(sim: bool) -> void:
	mapa_aberto = sim
	_mapa.visible = sim
	_hud.visible = not sim
	Partida.pausar(sim)
	if sim:
		_mapa.abrir()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if sim else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if Partida.cena != "":
		return
	if mapa_aberto and e is InputEventJoypadButton and e.is_action_pressed("voltar") and _mapa._pagina.nav.fechar_teclado():
		get_viewport().set_input_as_handled()  # o B fecha primeiro o teclado de números
	elif e.is_action_pressed("mapa") or (mapa_aberto and (e.is_action_pressed("soltar_mouse") or e is InputEventJoypadButton and e.is_action_pressed("voltar"))):
		abrir_mapa(not mapa_aberto)
		get_viewport().set_input_as_handled()
	elif mapa_aberto and _mapa.tecla(e):
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	_cinema(dt)
	dicas.atualizar(dt)
	if Partida.cena != "":
		return
	rota.atualizar(dt)
	if mapa_aberto:
		return
	_fala_t -= dt
	_grande_t -= dt
	delirio = maxf(0.0, delirio - dt)
	_versao_t -= dt
	_bairro_t -= dt
	_txt.versao.visible = _versao_t > 0.0
	_fala.visible = _fala_t > 0.0 and _txt.fala.text != ""
	_titulo.visible = _grande_t > 0.0
	_roda.visible = not Partida.danca.is_empty()
	var b := jogo.cidade.bairro(jogo.jogador.global_position)
	if b != _bairro:
		_bairro = b
		_bairro_t = 4.0
		_txt.bairro.text = b
	_txt.bairro.modulate.a = clampf(_bairro_t, 0.0, 1.0)
	_ve_poderes = TEMPO_PODERES if Input.is_action_pressed("ver_poderes") else maxf(0.0, _ve_poderes - dt)
	_poderes.visible = _ve_poderes > 0.0 and not jogo.jogador.carro  # no carro o LT é o freio, e não se usa poder
	_poderes.modulate.a = clampf(_ve_poderes * 4.0, 0.0, 1.0)
	_txt.hora.text = jogo.ceu.relogio()
	_txt.grana.text = "R$ %08d" % Partida.dinheiro
	var car: Carro = jogo.jogador.carro
	_txt.nitro.visible = car != null and (Partida.nitro > 0 or car.nitro_t > 0.0)
	if _txt.nitro.visible:
		_txt.nitro.text = ("NITRO!  " if car.nitro_t > 0.0 else "NITRO  ") + "●".repeat(mini(Partida.nitro, 9)) + "  " + Controles.nome("nitro")
	if car and car.jocar and car.motorista == jogo.jogador:
		var j := car.jocar
		_txt.nitro.visible = true
		_txt.nitro.text = "%s canhão%s\n%s oxigênio %d%%" % [Controles.escrito("LB") if Controles.no_controle else "Clique", "" if j.espera <= 0.0 else " ...", Controles.nome("nitro"), roundi(j.oxigenio * 100.0)]
	var d := jogo.dica()
	_dica.visible = d != ""
	var usa := Controles.nome("usar") + "  "
	var tecla := usa.strip_edges() if d.begins_with(usa) else ""  # "E  entrar: Besouro"
	_tecla.visible = tecla != "" and not Controles.no_controle
	_glifo.visible = tecla != "" and Controles.no_controle
	_botao = Controles.botao("usar")
	_glifo.custom_minimum_size = Vector2(Glifo.largura(_botao, 13.0), 26)
	_txt.tecla.text = tecla
	_txt.dica.text = d.substr(usa.length()) if tecla != "" else d
	_missao.visible = Partida.missao != "" or jogo.bicos.atual != ""
	if jogo.bicos.atual != "" and Partida.missao == "":
		_txt.missao.text = "%s  %dª" % [Bicos.tabela[jogo.bicos.atual].titulo, jogo.bicos.feitas + 1]
		_txt.objetivo.text = jogo.bicos.texto()
		_txt.tempo.visible = true
		_txt.tempo.text = "%d s" % ceili(jogo.bicos.tempo)
	if Partida.missao != "":
		_txt.missao.text = Partida.missoes[Partida.missao].titulo
		_txt.objetivo.text = objetivo()
		_txt.tempo.visible = Partida.tempo > 0.0
		_txt.tempo.text = "%d s" % ceili(Partida.tempo)
	filme.set_shader_parameter("medo", jogo.medo)
	filme.set_shader_parameter("terror", jogo.ceu.terror)
	filme.set_shader_parameter("loucura", maxf(jogo.poderes.loucura, clampf(delirio, 0.0, 1.0)))
	for c in [_poderes, _roda]:
		c.queue_redraw()

func objetivo() -> String:
	## O texto do passo, com o que falta contar ou cumprir.
	var p := Partida.passo_atual()
	if p.is_empty():
		return ""
	match p.tipo:
		"coletar":
			var t: String = "%s Faltam %d." % [p.texto, Partida.itens.size()]
			if p.get("escondido", false) and not Partida.itens.is_empty():
				var perto := Partida.itens[0]
				for i in Partida.itens:
					if i.distance_to(jogo.jogador.global_position) < perto.distance_to(jogo.jogador.global_position):
						perto = i
				t += "\nO mais perto: %s." % jogo.cidade.bairro(perto)
			return t
		"derrubar":
			return "%s %d de %d." % [p.texto, Partida.conta, int(p.quantos)]
		"comer":
			return Controles.texto("%s %d de %d." % [p.texto, Partida.conta, int(p.quantos)])
		"apanhar":
			var t := jogo.historia.treinadora
			if not t:
				return Controles.texto(p.texto)
			return Controles.texto(p.depois_de_esquivar if t.virada() else "%s %d de %d." % [p.texto, t.fez, t.esquivas])
		"dancar":
			return "%s %d de %d no ritmo." % [p.texto, Partida.danca.get("acertos", 0), int(p.acertos)]
	return Controles.texto(p.texto if jogo.passos.pode(p) or not p.has("falta") else p.falta)

func _desenha_roda() -> void:
	## Seta grande no alto, com o anel que fecha quando o tempo acaba.
	if Partida.danca.is_empty():
		return
	var d := Partida.danca
	var c := Vector2(150, 70)
	var cor := Estilo.AMARELO if d.veio == 0.0 else (Estilo.VERDE if d.veio > 0.0 else Estilo.VERMELHO)
	_roda.draw_circle(c, 62, Estilo.PAINEL, true, -1.0, true)
	_roda.draw_arc(c, 62, 0, TAU, 48, cor, 4.0, true)
	if d.seta != 0:
		var k: float = clampf(d.t / d.dura, 0.0, 1.0)
		_roda.draw_arc(c, 53, -PI / 2, -PI / 2 + TAU * k, 48, Color.WHITE, 7.0, true)
		var a: float = [-PI / 2, PI, PI / 2, 0.0][d.seta - 1]
		var s := PackedVector2Array()
		for q in [[36, 0], [0, 30], [0, 12], [-32, 12], [-32, -12], [0, -12], [0, -30]]:
			s.append(c + Vector2(q[0], q[1]).rotated(a))
		_roda.draw_colored_polygon(s, Estilo.AMARELO)
		if Controles.no_controle:
			Glifo.desenhar(_roda, c + Vector2(0, 84), "LS", 13.0)
		else:
			Estilo.escrever(_roda, c + Vector2(0, 82), "WASD"[d.seta - 1], 24, Estilo.CLARO, 7)
	var total := int(Partida.passo_atual().quantos)
	for i in total:
		var p := c + Vector2((i - (total - 1) / 2.0) * 17.0, 110)
		_roda.draw_circle(p, 6.0, Estilo.ESCURO, true, -1.0, true)
		_roda.draw_circle(p, 4.0, Estilo.VERDE if i < d.acertos else (Estilo.VERMELHO if i < d.n else Color(0.5, 0.5, 0.5)), true, -1.0, true)

func _desenha_poderes() -> void:
	## Cada poder como as barras de cima: a tecla num círculo e uma barra fina de recarga.
	## Verde enquanto o efeito dura, cinza enquanto recarrega, amarelo quando está pronto.
	var p := jogo.jogador
	var l := Poderes.lista(p.id)
	var alto := l.size() * PODER + 14.0
	_poderes.custom_minimum_size.y = alto
	var larg := _poderes.size.x
	_poderes.draw_style_box(Estilo.caixa(LEVE, 12, 0), Rect2(0, 0, larg, alto))
	for i in l.size():
		var d: Dictionary = l[i]
		var y := i * PODER + 7.0
		var falta := jogo.poderes.falta(p, i)
		var dura := jogo.poderes.durando(p, i)
		var pronto := falta <= 0.0 and not p.carro
		var c := Estilo.VERDE if dura > 0.0 else (Estilo.AMARELO if pronto else Estilo.CINZA)
		var cheio: float = clampf(dura / d.get("dura", 1.0), 0.0, 1.0) if dura > 0.0 else 1.0 - clampf(falta / d.recarga, 0.0, 1.0)
		var o := Vector2(10.0 + HudBarras.RAIO, y + PODER / 2.0)
		HudBarras.circulo(_poderes, o, "", c)
		if cheio < 1.0 or dura > 0.0:  # o anel em volta fecha junto com a barra
			_poderes.draw_arc(o, HudBarras.RAIO - 1.5, -PI / 2, -PI / 2 + TAU * cheio, 32, c, 2.5, true)
		if Controles.no_controle:
			Glifo.desenhar(_poderes, o, Controles.botao("poder_%d" % (i + 1)), 12.5, not pronto and dura <= 0.0)
		else:
			Estilo.escrever(_poderes, o, "QRV"[i], 14, c)
		var x := 10.0 + HudBarras.RAIO * 2.0 + 10.0
		_poderes.draw_string_outline(Estilo.letra, Vector2(x, y + 15), d.nome, HORIZONTAL_ALIGNMENT_LEFT, larg - x - 50.0, 14, 5, Color(Estilo.ESCURO, 0.8))
		_poderes.draw_string(Estilo.letra, Vector2(x, y + 15), d.nome, HORIZONTAL_ALIGNMENT_LEFT, larg - x - 50.0, 14, Estilo.CLARO if pronto or dura > 0.0 else Estilo.CINZA)
		if falta > 0.0 or dura > 0.0:
			_poderes.draw_string_outline(Estilo.forte, Vector2(larg - 52.0, y + 15), "%d s" % ceili(dura if dura > 0.0 else falta), HORIZONTAL_ALIGNMENT_RIGHT, 40, 13, 5, Color(Estilo.ESCURO, 0.8))
			_poderes.draw_string(Estilo.forte, Vector2(larg - 52.0, y + 15), "%d s" % ceili(dura if dura > 0.0 else falta), HORIZONTAL_ALIGNMENT_RIGHT, 40, 13, c)
		HudBarras.barra(_poderes, Rect2(x, y + 22, larg - x - 12.0, 5), cheio, c)

# ---------- o que aparece no radar e no mapa ----------

static func letra_da_missao(m: Dictionary) -> String:
	if m.dono == "turma":
		return "★"
	var p: Dictionary = Partida.personagens[m.dono]
	return p.get("sigla", p.nome[0])  # três da turma começam com D

func marcas() -> Array:
	## [posição, cor, tamanho, prende na borda, letra, forma]
	var r := []
	if Partida.missao == "":
		var o := jogo.jogador.global_position
		var ids := Partida.missoes.keys()
		ids.sort_custom(func(a, b): return jogo.cidade.pontos[Partida.missoes[a].inicio].distance_squared_to(o) < jogo.cidade.pontos[Partida.missoes[b].inicio].distance_squared_to(o))
		var na_borda := 0  # só as quatro mais perto ficam presas na borda do radar; o mapa mostra todas
		for id in ids:
			if not Jogo.aberta(id):  # a história vem em ordem: a próxima só aparece quando a anterior acaba
				continue
			var m: Dictionary = Partida.missoes[id]
			var nova: bool = not id in Partida.feitas
			na_borda += int(nova)
			r.append([jogo.cidade.pontos[m.inicio], Estilo.AMARELO if nova else Estilo.CINZA, 8.5, nova and na_borda <= 4, letra_da_missao(m), "o"])
	if Partida.passo_atual().get("tipo", "") == "derrubar":
		for i in jogo.passos.alvos():
			if i.na_rua:
				r.append([i.global_position, Estilo.VERMELHO, 5.0, i.global_position.distance_to(jogo.jogador.global_position) < 80.0, "", "o"])
	var escondido: bool = Partida.passo_atual().get("escondido", false)
	for i in Partida.itens:
		if not escondido or i.distance_to(jogo.jogador.global_position) < 55.0:
			r.append([i, Color8(224, 160, 214), 4.5, true, "", "o"])
	if jogo.saltos:  # rampa que ainda não pagou
		for x in jogo.saltos.lista:
			if not x.nome in Partida.saltos:
				r.append([x.no.global_position, LEGENDA[12][2], 6.0, false, "S", "q"])
	if jogo.voo:  # heliponto e pista de pouso
		r.append_array(jogo.voo.marcas())
	for v in jogo.transito.viaturas:
		r.append([v.global_position, Estilo.VERMELHO if int(Time.get_ticks_msec() / 220) % 2 else Estilo.AZUL, 5.0, true, "", "policia"])
	for i in jogo.gente.inspetores + [jogo.inspetor]:
		if i.estado == Inspetor.Estado.PERSEGUE and i.ameaca():
			r.append([i.global_position, LEGENDA[9][2], 6.5, true, "I", "o"])
	var a: Vector3 = jogo.alvo_atual()
	if a != Vector3.INF:
		r.append([a, Estilo.ROXO, 9.5, true, "!", "o"])
	if ponto != Vector3.INF:
		r.append([ponto, Estilo.ROXO, 8.0, true, "×", "o"])
	return r

func lugares() -> Array:
	## Loja, oficina, hospital... no mesmo formato das marcas. O colégio já tem o nome no mapa.
	var r := []
	for l in jogo.cidade.lugares:
		if LUGAR.has(l.tipo):
			var d: Array = LEGENDA[LUGAR[l.tipo]]
			r.append([l.em, d[2], 7.5, false, d[3], d[1]])
	return r

func nome_da_marca(m: Array) -> String:
	if m[5] == "q":
		for l in jogo.cidade.lugares:
			if l.em == m[0]:
				return l.nome
	if m[0] == ponto:
		return "Sua marca. %s para tirar." % ("Clique" if not Controles.no_controle else Controles.escrito("A"))
	if Partida.missao == "":
		if jogo.bicos.atual != "" and m[0] == jogo.bicos.alvo:
			return Bicos.tabela[jogo.bicos.atual].titulo
		for id in Partida.missoes:
			if jogo.cidade.pontos[Partida.missoes[id].inicio] == m[0]:
				return Partida.missoes[id].titulo
	elif m[0] == jogo.alvo_atual():
		return Partida.missoes[Partida.missao].titulo
	return ""
