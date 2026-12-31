class_name JogoCebola
extends CanvasLayer
## Cebola na Tábua: a faca corre de um lado para o outro e se corta quando ela passa pelo verde. Cada corte
## aperta a faixa e apressa a faca. Três erros e acabou. Paga em respeito, com limite por dia.
## Espaço ou clique corta; Esc sai. O jogo de fora fica parado, como nos outros painéis.

var inter: Interiores
var quem: Personagem
var cortes := 0
var erros := 0
var jogando := false
var faca := 0.0               ## de -1 a 1
var alvo := 0.2
var largura := 0.3
var ganhou := 0               ## respeito desta partida
var _vai := 1.0
var _pisca := 0.0
var _certo := false
var _hoje := 0                ## respeito já pago neste dia
var _dia := -1.0
var _lascas: Array = []       ## [posição, velocidade, giro]
var _area := Control.new()
var _placar := Estilo.rotulo("", 22, Estilo.AMARELO, true)
var _recado := Estilo.rotulo("", 16)

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.62)
	f.theme = Estilo.tema()
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var meio := CenterContainer.new()
	f.add_child(meio)
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.10, 0.08, 0.15, 0.98), 16, 22, Color8(214, 84, 150)))
	meio.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := Estilo.rotulo("Cebola na Tábua", 26, Color8(150, 220, 110), true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(_placar)
	_area.custom_minimum_size = Vector2(640, 300)
	_area.draw.connect(_desenhar)
	v.add_child(_area)
	_recado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_recado)

func aberto() -> bool:
	return visible

func abrir(p: Personagem, l: Lugar) -> void:
	if visible or Partida.cena != "" or p.vida <= 0.0:
		return
	quem = p
	var erro := _ficha()
	if erro != "":
		l.avisar(p, erro)
		return
	visible = true
	get_tree().paused = true
	inter.jogo.tela._hud.visible = false

func _ficha() -> String:
	var erro := inter.servicos.cobrar(int(Servicos.dados.fliperama.preco))
	if erro != "":
		return erro
	cortes = 0
	erros = 0
	ganhou = 0
	largura = 0.34
	faca = -1.0
	_vai = 1.0
	alvo = 0.1
	jogando = true
	_lascas.clear()
	_recado.text = "Espaço corta quando a faca passar no verde. Esc sai."
	return ""

func fechar() -> void:
	if jogando:
		_acabar()
	visible = false
	get_tree().paused = false
	inter.jogo.tela._hud.visible = true

func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey or e is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not e.pressed or e.is_echo():
		return
	if e.is_action("soltar_mouse") or e.is_action("usar"):
		fechar()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventKey and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if jogando:
			cortar()
		else:
			var erro := _ficha()
			if erro != "":
				_recado.text = erro

func cortar() -> bool:
	_certo = absf(faca - alvo) <= largura / 2
	_pisca = 0.25
	if _certo:
		cortes += 1
		largura = maxf(0.09, largura * 0.955)
		alvo = randf_range(-0.8, 0.8)
		for k in 5:
			_lascas.append([Vector2(faca * 270.0, 30.0), Vector2(randf_range(-120, 120), randf_range(-260, -120)), randf() * TAU])
		inter.jogo.sons.tocar("tacada", 0.35, 1.7 + cortes * 0.02)
	else:
		erros += 1
		inter.jogo.sons.tocar("vazio", 0.4, 0.6)
		if erros >= 3:
			_acabar()
	return _certo

static func premio(cortes_: int) -> int:
	var r := 0
	for q in Servicos.carregar().fliperama.respeito:
		if cortes_ >= int(q[0]):
			r = int(q[1])
	return r

func _acabar() -> void:
	jogando = false
	if inter.jogo.ceu.hora < _dia:  # virou o dia
		_hoje = 0
	_dia = inter.jogo.ceu.hora
	ganhou = mini(premio(cortes), maxi(0, int(Servicos.dados.fliperama.por_dia) - _hoje))
	_hoje += ganhou
	if ganhou > 0:
		Partida.respeito += ganhou
		Partida._guardar()
		inter.jogo.sons.tocar("ponto", 0.5)
	_recado.text = "A cebola ganhou. %d cortes, +%d de respeito. Espaço põe outra ficha, Esc sai." % [cortes, ganhou]

func _process(dt: float) -> void:
	if not visible:
		return
	_pisca = maxf(0.0, _pisca - dt)
	if jogando:
		faca += _vai * dt * (1.15 + cortes * 0.055)
		if absf(faca) > 1.0:
			faca = signf(faca)
			_vai = -_vai
	for l in _lascas:
		l[0] += l[1] * dt
		l[1].y += 620.0 * dt
		l[2] += dt * 6.0
	_lascas = _lascas.filter(func(l): return l[0].y < 200.0)
	_placar.text = "%d cortes   %s" % [cortes, "X ".repeat(erros) + "o ".repeat(3 - erros)]
	_area.queue_redraw()

func _desenhar() -> void:
	var c := _area.size / 2
	var a := _area
	# tábua
	a.draw_style_box(Estilo.caixa(Color(0.50, 0.33, 0.18), 18, 0), Rect2(c.x - 310, c.y - 10, 620, 130))
	for k in 6:
		a.draw_line(Vector2(c.x - 296, c.y + 8 + k * 20), Vector2(c.x + 296, c.y + 6 + k * 20), Color(0.40, 0.25, 0.13), 2.0)
	# cebola: camadas, com o que já foi cortado sumindo
	var r := 62.0
	for k in 5:
		a.draw_circle(c + Vector2(0, 38), r - k * 12.0, [Color(0.55, 0.28, 0.52), Color(0.82, 0.66, 0.80), Color(0.93, 0.86, 0.92), Color(0.80, 0.62, 0.78), Color(0.95, 0.92, 0.88)][k], true, -1.0, true)
	for k in cortes % 10:
		a.draw_line(c + Vector2(-54 + k * 12, -14), c + Vector2(-54 + k * 12, 92), Color(0.50, 0.33, 0.18), 3.0)
	# régua com a faixa verde
	var y := c.y - 118
	a.draw_style_box(Estilo.caixa(Color(1, 1, 1, 0.14), 8, 0), Rect2(c.x - 280, y, 560, 22))
	a.draw_style_box(Estilo.caixa(Color8(120, 205, 90), 6, 0), Rect2(c.x + (alvo - largura / 2) * 270.0, y, largura * 270.0, 22))
	# faca
	var x := c.x + faca * 270.0
	var desce := 74.0 * sin(clampf(_pisca / 0.25, 0.0, 1.0) * PI)
	var cor := Color(0.86, 0.88, 0.92) if _pisca <= 0.0 else (Color8(150, 235, 120) if _certo else Color8(240, 90, 70))
	a.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, y + 26 + desce), Vector2(x + 26, y + 26 + desce), Vector2(x + 24, y + 104 + desce), Vector2(x - 5, y + 118 + desce)]), cor)
	a.draw_style_box(Estilo.caixa(Color(0.18, 0.12, 0.10), 5, 0), Rect2(x - 5, y - 22 + desce, 18, 50))
	a.draw_line(Vector2(x, y - 4), Vector2(x, y + 26), Color(1, 1, 1, 0.9), 2.0)
	for l in _lascas:
		var g := Vector2(9, 0).rotated(l[2])
		a.draw_line(c + l[0] - g, c + l[0] + g, Color(0.90, 0.78, 0.90), 5.0, true)
