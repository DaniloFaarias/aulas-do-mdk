class_name Tela
extends CanvasLayer
## Radar, relógio, dinheiro, estrelas, objetivo, falas, nome do bairro e mapa grande.

const AMARELO := Color(0.96, 0.84, 0.36)

var jogo: Jogo
var filme := ShaderMaterial.new()
var mapa_aberto := false
var ponto := Vector3.INF     ## marcado no mapa
var _txt := {}
var _radar := Control.new()
var _barras := Control.new()
var _mapa := Control.new()
var _poderes := Control.new()
var _roda := Control.new()
var _clarao := 0.0
var _fala_t := 0.0
var _bairro_t := 0.0
var _grande_t := 0.0
var _versao_t := 15.0        ## a versão aparece no começo e no mapa
var _bairro := ""
var _faixas: Array[ColorRect] = []   ## em cima, embaixo e a tela toda
var _abre := 0.0                     ## 0 a 1, quanto as faixas já entraram

func _ready() -> void:
	filme.shader = load("res://shaders/filme.gdshader")
	var f := ColorRect.new()
	f.material = filme
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	_texto("objetivo", 21, Color(0.96, 0.95, 0.88), Control.PRESET_TOP_LEFT, Vector2(28, 22), HORIZONTAL_ALIGNMENT_LEFT)
	_txt.objetivo.custom_minimum_size.x = 480
	_txt.objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto("hora", 34, Color.WHITE, Control.PRESET_TOP_RIGHT, Vector2(-28, 14), HORIZONTAL_ALIGNMENT_RIGHT)
	_texto("grana", 28, Color(0.60, 0.88, 0.48), Control.PRESET_TOP_RIGHT, Vector2(-28, 54), HORIZONTAL_ALIGNMENT_RIGHT)
	_texto("estrelas", 27, AMARELO, Control.PRESET_TOP_RIGHT, Vector2(-28, 122), HORIZONTAL_ALIGNMENT_RIGHT)
	_texto("dica", 21, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Vector2(0, -150), HORIZONTAL_ALIGNMENT_CENTER)
	_texto("fala", 25, Color(0.97, 0.96, 0.92), Control.PRESET_BOTTOM_WIDE, Vector2(0, -84), HORIZONTAL_ALIGNMENT_CENTER)
	_txt.fala.offset_left = 290  # entre o radar e o nome do bairro
	_txt.fala.offset_right = -290
	_txt.fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt.fala.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_texto("bairro", 36, Color(0.97, 0.95, 0.86), Control.PRESET_BOTTOM_RIGHT, Vector2(-32, -74), HORIZONTAL_ALIGNMENT_RIGHT)
	_texto("grande", 58, AMARELO, Control.PRESET_CENTER, Vector2(0, -90), HORIZONTAL_ALIGNMENT_CENTER)
	_texto("versao", 15, Color(0.85, 0.88, 0.84), Control.PRESET_TOP_LEFT, Vector2(28, 100), HORIZONTAL_ALIGNMENT_LEFT)
	_txt.versao.text = versao()
	_radar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_radar.position += Vector2(30, -230)
	_radar.draw.connect(_desenha_radar)
	add_child(_radar)
	_barras.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_barras.position += Vector2(-228, 96)
	_barras.draw.connect(_desenha_barras)
	add_child(_barras)
	_poderes.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_poderes.position += Vector2(-228, 172)
	_poderes.draw.connect(_desenha_poderes)
	add_child(_poderes)
	_roda.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_roda.draw.connect(_desenha_roda)
	add_child(_roda)
	_mapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mapa.visible = false
	_mapa.draw.connect(_desenha_mapa)
	_mapa.gui_input.connect(_clique_mapa)
	add_child(_mapa)
	for i in 3:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		r.set_anchors_and_offsets_preset([Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE, Control.PRESET_FULL_RECT][i])
		_faixas.append(r)
	_texto("legenda", 27, Color(0.97, 0.96, 0.92), Control.PRESET_BOTTOM_WIDE, Vector2(0, -84), HORIZONTAL_ALIGNMENT_CENTER)
	_txt.legenda.offset_left = 60
	_txt.legenda.offset_right = -60
	_txt.legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto("pular", 17, Color(0.75, 0.75, 0.72), Control.PRESET_TOP_RIGHT, Vector2(-28, 20), HORIZONTAL_ALIGNMENT_RIGHT)
	_txt.pular.text = "Espaço pula a cena"
	_em_cena(false)
	Partida.cena_comecou.connect(func(_id): _em_cena(true))
	Partida.cena_acabou.connect(func(_id):
		_em_cena(false)
		_fala_t = 0.0)  # a cena já contou o que a fala ia dizer
	Partida.objetivo_mudou.connect(func(t): _txt.objetivo.text = t)
	Partida.falou.connect(falar)
	Partida.missao_comecou.connect(func(id): grande(Partida.missoes[id].titulo, 3.0))
	Partida.missao_acabou.connect(func(id, ok): grande("MISSÃO CUMPRIDA!\nR$ %d" % Partida.missoes[id].recompensa if ok else "MISSÃO FALHOU", 5.0))

static func versao() -> String:
	## Dia e hora em que a página foi publicada; no PC fica vazio.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("versao="):
			return "Versão de " + a.trim_prefix("versao=")
	return ""

func _texto(nome: String, tam: int, cor: Color, ancora: int, desvio: Vector2, alinha: int) -> void:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.04, 0.95))
	l.add_theme_constant_override("outline_size", 9)
	l.horizontal_alignment = alinha as HorizontalAlignment
	add_child(l)
	l.set_anchors_preset(ancora)
	l.offset_left = desvio.x
	l.offset_right = desvio.x
	l.offset_top = desvio.y
	l.offset_bottom = desvio.y
	l.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][alinha]
	_txt[nome] = l

func _em_cena(sim: bool) -> void:
	## Na cutscene só ficam as faixas e a legenda; o resto volta de onde parou.
	for nome in _txt:
		_txt[nome].visible = sim == (nome in ["legenda", "pular"])
	_radar.visible = not sim
	_barras.visible = not sim
	_poderes.visible = not sim
	_roda.visible = not sim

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

func clarao() -> void:
	## Flash de foto.
	_clarao = 1.0

func falar(t: String, dura := 6.0) -> void:
	_txt.fala.text = t
	_fala_t = dura

func grande(t: String, dura := 4.0) -> void:
	_txt.grande.text = t
	_grande_t = dura

func abrir_mapa(sim: bool) -> void:
	mapa_aberto = sim
	_mapa.visible = sim
	get_tree().paused = sim
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if sim else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if Partida.cena != "":
		return
	if e.is_action_pressed("mapa") or (mapa_aberto and e.is_action_pressed("soltar_mouse")):
		abrir_mapa(not mapa_aberto)
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	_cinema(dt)
	if Partida.cena != "":
		return
	_fala_t -= dt
	_grande_t -= dt
	_versao_t -= dt
	_txt.versao.visible = _versao_t > 0.0 or mapa_aberto
	_bairro_t -= dt
	_txt.fala.visible = _fala_t > 0.0 and not mapa_aberto
	_txt.grande.visible = _grande_t > 0.0 and not mapa_aberto
	var b := jogo.cidade.bairro(jogo.jogador.global_position)
	if b != _bairro:
		_bairro = b
		_bairro_t = 4.0
		_txt.bairro.text = b
	_txt.bairro.modulate.a = clampf(_bairro_t, 0.0, 1.0)
	_txt.hora.text = jogo.ceu.relogio()
	_txt.grana.text = "R$ %06d" % Partida.dinheiro
	var n := int(ceil(Partida.procurado))
	_txt.estrelas.text = "★".repeat(n)
	_txt.dica.text = jogo.dica()
	if Partida.tempo > 0.0:
		_txt.objetivo.text = "%s\n%d s" % [objetivo(), ceili(Partida.tempo)]
	elif Partida.missao != "":
		_txt.objetivo.text = objetivo()
	filme.set_shader_parameter("medo", jogo.medo)
	filme.set_shader_parameter("terror", jogo.ceu.terror)
	filme.set_shader_parameter("loucura", jogo.poderes.loucura)
	for c in [_radar, _barras, _poderes, _roda, _mapa]:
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
		"dancar":
			return "%s %d de %d no ritmo." % [p.texto, Partida.danca.get("acertos", 0), int(p.acertos)]
	return p.texto if jogo.passos.pode(p) or not p.has("falta") else p.falta

func _desenha_roda() -> void:
	## Seta grande no alto, com o anel que fecha quando o tempo acaba.
	if Partida.danca.is_empty():
		return
	var d := Partida.danca
	var c := Vector2(0, 190)
	var cor := AMARELO if d.veio == 0.0 else (Color(0.45, 0.85, 0.50) if d.veio > 0.0 else Color(0.95, 0.35, 0.25))
	_roda.draw_circle(c, 62, Color(0.02, 0.03, 0.04, 0.8))
	_roda.draw_arc(c, 62, 0, TAU, 48, cor, 4.0, true)
	if d.seta != 0:
		var k: float = clampf(d.t / d.dura, 0.0, 1.0)
		_roda.draw_arc(c, 53, -PI / 2, -PI / 2 + TAU * k, 48, Color.WHITE, 7.0, true)
		var a: float = [-PI / 2, PI, PI / 2, 0.0][d.seta - 1]
		var s := PackedVector2Array()
		for q in [[36, 0], [0, 30], [0, 12], [-32, 12], [-32, -12], [0, -12], [0, -30]]:
			s.append(c + Vector2(q[0], q[1]).rotated(a))
		_roda.draw_colored_polygon(s, AMARELO)
		_roda.draw_string(ThemeDB.fallback_font, c + Vector2(-60, 92), "WASD"[d.seta - 1], HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Color.WHITE)
	var total := int(Partida.passo_atual().quantos)
	for i in total:
		_roda.draw_circle(Vector2((i - (total - 1) / 2.0) * 17.0, 312), 5.5, Color(0.02, 0.03, 0.04))
		_roda.draw_circle(Vector2((i - (total - 1) / 2.0) * 17.0, 312), 4.0, Color(0.45, 0.85, 0.50) if i < d.acertos else (Color(0.95, 0.35, 0.25) if i < d.n else Color(0.5, 0.5, 0.5)))

func _desenha_barras() -> void:
	var p := jogo.jogador
	for b in [[0, p.vida, Color(0.82, 0.18, 0.16)], [14, p.folego, Color(0.40, 0.68, 0.78)]]:
		_barras.draw_rect(Rect2(-3, b[0] - 3, 206, 14), Color(0.02, 0.03, 0.04, 0.9))
		_barras.draw_rect(Rect2(0, b[0], 200.0 * clampf(b[1], 0, 100) / 100.0, 8), b[2])

func _desenha_poderes() -> void:
	## Tecla, nome e quanto falta. Verde enquanto o efeito dura, cinza enquanto recarrega, amarelo quando está pronto.
	var f := ThemeDB.fallback_font
	var p := jogo.jogador
	var l := Poderes.lista(p.id)
	for i in l.size():
		var d: Dictionary = l[i]
		var y := i * 32.0
		var falta := jogo.poderes.falta(p, i)
		var dura := jogo.poderes.durando(p, i)
		var pronto := falta <= 0.0 and not p.carro
		var c := Color(0.45, 0.85, 0.50) if dura > 0.0 else (AMARELO if pronto else Color(0.55, 0.58, 0.55))
		_poderes.draw_rect(Rect2(-3, y - 3, 206, 28), Color(0.02, 0.03, 0.04, 0.78))
		var cheio: float = clampf(dura / d.get("dura", 1.0), 0.0, 1.0) if dura > 0.0 else 1.0 - clampf(falta / d.recarga, 0.0, 1.0)
		_poderes.draw_rect(Rect2(26, y + 19, 174.0 * cheio, 3), c)
		_poderes.draw_rect(Rect2(0, y, 22, 22), c)
		_poderes.draw_string(f, Vector2(0, y + 17), "QRV"[i], HORIZONTAL_ALIGNMENT_CENTER, 22, 16, Color(0.03, 0.04, 0.05))
		_poderes.draw_string(f, Vector2(30, y + 14), d.nome, HORIZONTAL_ALIGNMENT_LEFT, 136, 15, Color(0.97, 0.96, 0.92) if pronto or dura > 0.0 else Color(0.68, 0.70, 0.67))
		if falta > 0.0 or dura > 0.0:
			_poderes.draw_string(f, Vector2(166, y + 14), "%d s" % ceili(dura if dura > 0.0 else falta), HORIZONTAL_ALIGNMENT_RIGHT, 34, 15, c)

func marcas() -> Array:
	## Tudo que aparece no radar e no mapa: [posição, cor, tamanho, prende na borda, letra]
	var r := []
	if Partida.missao == "":
		var o := jogo.jogador.global_position
		var ids := Partida.missoes.keys()
		ids.sort_custom(func(a, b): return jogo.cidade.pontos[Partida.missoes[a].inicio].distance_squared_to(o) < jogo.cidade.pontos[Partida.missoes[b].inicio].distance_squared_to(o))
		var na_borda := 0  # só as quatro mais perto ficam presas na borda do radar; o mapa mostra todas
		for id in ids:
			var m: Dictionary = Partida.missoes[id]
			var nova: bool = not id in Partida.feitas
			na_borda += int(nova)
			r.append([jogo.cidade.pontos[m.inicio], AMARELO if nova else Color(0.55, 0.58, 0.55), 7.0, nova and na_borda <= 4, Partida.personagens[m.dono].nome[0] if m.dono != "turma" else "★"])
	if Partida.passo_atual().get("tipo", "") == "derrubar":
		for i in jogo.passos.alvos():
			if i.na_rua:
				r.append([i.global_position, Color(0.95, 0.35, 0.25), 5.0, i.global_position.distance_to(jogo.jogador.global_position) < 80.0, ""])
	var escondido: bool = Partida.passo_atual().get("escondido", false)
	for i in Partida.itens:
		if not escondido or i.distance_to(jogo.jogador.global_position) < 55.0:
			r.append([i, Color(0.85, 0.65, 0.80), 4.0, true, ""])
	var a: Vector3 = jogo.alvo_atual()
	if a != Vector3.INF:
		r.append([a, Color(0.95, 0.35, 0.25), 7.0, true, ""])
	if ponto != Vector3.INF:
		r.append([ponto, Color(0.45, 0.75, 1.0), 6.0, true, "X"])
	for v in jogo.transito.viaturas:
		r.append([v.global_position, Color(0.95, 0.15, 0.15) if int(Time.get_ticks_msec() / 200) % 2 else Color(0.3, 0.5, 1.0), 5.0, true, ""])
	for i in jogo.gente.inspetores + [jogo.inspetor]:
		if i.estado == Inspetor.Estado.PERSEGUE and i.ameaca():
			r.append([i.global_position, Color(0.9, 0.1, 0.1), 5.0, true, ""])
	return r

func _marca(c: Control, p: Vector2, m: Array) -> void:
	var t: float = m[2]
	c.draw_rect(Rect2(p - Vector2.ONE * (t + 2), Vector2.ONE * (t * 2 + 4)), Color(0.02, 0.03, 0.04))
	c.draw_rect(Rect2(p - Vector2.ONE * t, Vector2.ONE * t * 2), m[1])
	if m[4] != "":
		c.draw_string(ThemeDB.fallback_font, p + Vector2(-t, 5), m[4], HORIZONTAL_ALIGNMENT_CENTER, t * 2, 14, Color(0.05, 0.05, 0.05))

func _seta(c: Control, p: Vector2, a: float, e: float) -> void:
	var s := PackedVector2Array()
	for q in [[0.0, 11.0], [2.5, 10.0], [PI, 4.0], [-2.5, 10.0]]:
		s.append(p + Vector2.from_angle(a + q[0]) * q[1] * e)
	c.draw_colored_polygon(s, Color.WHITE)
	s.append(s[0])
	c.draw_polyline(s, Color(0.02, 0.03, 0.04), 2.0)

func _desenha_radar() -> void:
	var r := 98.0
	var c := Vector2(r, r)
	var no_carro := jogo.jogador.carro
	var esc := 0.95 if no_carro and absf(no_carro.velocidade) > 9.0 else 1.45
	var p := jogo.jogador.global_position
	var giro: float = jogo.local.camera.global_rotation.y
	_radar.draw_circle(c, r + 5, Color(0.02, 0.03, 0.04, 0.95))
	_radar.draw_circle(c, r, Color(0.28, 0.42, 0.26))
	var circulo := PackedVector2Array()
	for i in 36:
		circulo.append(c + Vector2.from_angle(TAU * i / 36) * r)
	var tela := func(x: float, z: float) -> Vector2:
		return c + (Vector2(x - p.x, z - p.z) * esc).rotated(giro)
	var alcance := r / esc
	for q in jogo.cidade.plantas:
		var b: Rect2 = q[0]
		if not b.grow(alcance).has_point(Vector2(p.x, p.z)):
			continue
		var pol := PackedVector2Array([tela.call(b.position.x, b.position.y), tela.call(b.end.x, b.position.y), tela.call(b.end.x, b.end.y), tela.call(b.position.x, b.end.y)])
		for corte in Geometry2D.intersect_polygons(pol, circulo):
			if corte.size() > 2 and not Geometry2D.triangulate_polygon(corte).is_empty():
				_radar.draw_colored_polygon(corte, q[1])
	for m in marcas():
		var s: Vector2 = tela.call(m[0].x, m[0].z) - c
		if s.length() > r - 9:
			if not m[3]:
				continue
			s = s.normalized() * (r - 9)
		_marca(_radar, c + s, m)
	_seta(_radar, c, -(no_carro.rotation.y if no_carro else jogo.jogador.rotation.y) + giro - PI / 2, 1.0)
	_radar.draw_arc(c, r + 1, 0, TAU, 64, Color(0.02, 0.03, 0.04), 5.0, true)
	var norte := c + Vector2(0, -r).rotated(giro)
	_radar.draw_circle(norte, 11, Color(0.02, 0.03, 0.04))
	_radar.draw_string(ThemeDB.fallback_font, norte + Vector2(-6, 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16)

func _escala_mapa() -> Array:
	var t := jogo.cidade.limites()
	var area := _mapa.size - Vector2(120, 130)
	var e := minf(area.x / t.size.x, area.y / t.size.y)
	return [e, (_mapa.size - t.size * e) / 2 + Vector2(0, 22) - t.position * e]

func _desenha_mapa() -> void:
	if not mapa_aberto:
		return
	_mapa.draw_rect(Rect2(Vector2.ZERO, _mapa.size), Color(0.05, 0.10, 0.11, 0.97))
	var k := _escala_mapa()
	var e: float = k[0]
	var o: Vector2 = k[1]
	for q in jogo.cidade.plantas:
		var b: Rect2 = q[0]
		_mapa.draw_rect(Rect2(o + b.position * e, b.size * e), q[1])
	var fonte := ThemeDB.fallback_font
	for b in jogo.cidade.bairros:
		var p := o + Vector2(b[1] + b[3], b[2] + b[4]) / 2 * Cidade.P * e
		var linhas := [""]
		for pal in b[0].split(" "):  # quebra o nome para caber no bairro
			var junto: String = (linhas[-1] + " " + pal).strip_edges()
			if linhas[-1] != "" and fonte.get_string_size(junto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > (b[3] - b[1]) * Cidade.P * e - 8.0:
				linhas.append(pal)
			else:
				linhas[-1] = junto
		for n in linhas.size():
			var l := fonte.get_string_size(linhas[n], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var q := p + Vector2(-l / 2, 5 + (n - (linhas.size() - 1) / 2.0) * 17)
			_mapa.draw_string_outline(fonte, q, linhas[n], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 7, Color(0.02, 0.03, 0.04))
			_mapa.draw_string(fonte, q, linhas[n], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.97, 0.96, 0.90))
	for m in marcas():
		_marca(_mapa, o + Vector2(m[0].x, m[0].z) * e, m)
	var j := jogo.jogador
	_seta(_mapa, o + Vector2(j.global_position.x, j.global_position.z) * e, -(j.carro.rotation.y if j.carro else j.rotation.y) - PI / 2, 1.2)
	_mapa.draw_string(fonte, Vector2(o.x + jogo.cidade.limites().position.x * e, 44), "Mapa da cidade", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, AMARELO)
	_mapa.draw_string(fonte, Vector2(o.x + jogo.cidade.limites().position.x * e + 260, 42), "%d de %d missões, respeito %d. Clique para marcar um ponto, M fecha." % [Partida.feitas.size(), Partida.missoes.size(), Partida.respeito], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.85, 0.88, 0.84))

func _clique_mapa(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var k := _escala_mapa()
		var p: Vector2 = (e.position - k[1]) / k[0]
		var novo := Vector3(p.x, 0, p.y)
		ponto = Vector3.INF if ponto != Vector3.INF and ponto.distance_to(novo) < 12.0 else novo
