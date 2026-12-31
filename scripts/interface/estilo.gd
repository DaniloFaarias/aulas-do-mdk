class_name Estilo
extends RefCounted
## Cores, letras e peças iguais em toda a interface. Saíram de docs/conceito/tela_mapa.jpg.

const AMARELO := Color8(244, 190, 72)
const VERMELHO := Color8(226, 74, 58)
const AZUL := Color8(84, 156, 226)
const VERDE := Color8(96, 176, 108)
const ROXO := Color8(186, 92, 232)
const ROXO_ESCURO := Color8(70, 20, 96)
const CLARO := Color8(246, 243, 232)
const CINZA := Color8(164, 166, 164)
const ESCURO := Color8(20, 23, 27)
const PAINEL := Color(0.078, 0.09, 0.106, 0.9)

static var letra: Font = load("res://assets/fontes/Inter-Medium.ttf")
static var forte: Font = load("res://assets/fontes/Inter-Bold.ttf")
static var _caixas := {}

static func caixa(cor := PAINEL, canto := 10, margem := 12, borda := Color.TRANSPARENT) -> StyleBoxFlat:
	var chave := [cor, canto, margem, borda]
	if not _caixas.has(chave):
		var s := StyleBoxFlat.new()
		s.bg_color = cor
		s.set_corner_radius_all(canto)
		s.set_content_margin_all(margem)
		if borda.a > 0.0:
			s.border_color = borda
			s.set_border_width_all(2)
		_caixas[chave] = s
	return _caixas[chave]

static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = letra
	t.default_font_size = 15
	t.set_color("font_color", "Label", CLARO)
	t.set_stylebox("panel", "PanelContainer", caixa())
	for e in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(e, "Button", caixa({"hover": Color(1, 1, 1, 0.16), "pressed": AMARELO, "hover_pressed": AMARELO}.get(e, Color(1, 1, 1, 0.08)), 7, 8))
	for e in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(e, "Button", CLARO)
	for e in ["font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(e, "Button", ESCURO)
	return t

static func rotulo(texto := "", tam := 15, cor := CLARO, negrito := false, contorno := 0) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", forte if negrito else letra)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if contorno > 0:
		l.add_theme_color_override("font_outline_color", ESCURO)
		l.add_theme_constant_override("outline_size", contorno)
	return l

static func dinheiro(v: int) -> String:
	## 2350 vira "R$ 2.350".
	var s := str(absi(v))
	var r := ""
	while s.length() > 3:
		r = "." + s.right(3) + r
		s = s.left(-3)
	return "R$ " + ("-" if v < 0 else "") + s + r

static func escrever(c: CanvasItem, p: Vector2, t: String, tam: int, cor := CLARO, contorno := 0, negrito := true) -> void:
	## Texto centrado em p.
	var f := forte if negrito else letra
	var q := p + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x / 2, tam * 0.365)
	if contorno > 0:
		c.draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, contorno, ESCURO)
	c.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

static func icone(c: CanvasItem, p: Vector2, m: Dictionary) -> void:
	## forma: "o" redondo, "q" quadrado, "policia" com clarão em volta. raio, cor e letra.
	var r: float = m.raio
	var cor: Color = m.cor
	if m.forma == "q":
		c.draw_style_box(caixa(ESCURO, 6, 0), Rect2(p - Vector2.ONE * (r + 2), Vector2.ONE * (r + 2) * 2))
		c.draw_style_box(caixa(cor, 4, 0), Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2))
	else:
		if m.forma == "policia":
			c.draw_circle(p, r * 2.4, Color(cor, 0.35), true, -1.0, true)
		c.draw_circle(p, r + 2.0, ESCURO, true, -1.0, true)
		c.draw_circle(p, r, cor, true, -1.0, true)
	if m.letra != "":
		escrever(c, p, m.letra, roundi(r * (1.35 if m.letra.length() < 2 else 1.1)), ESCURO if cor.get_luminance() > 0.5 else CLARO)

static func seta(c: CanvasItem, p: Vector2, giro: float, t: float) -> void:
	## Quem joga. giro 0 aponta para cima.
	var s := PackedVector2Array()
	for q in [Vector2(0, -1.15), Vector2(0.8, 0.9), Vector2(0, 0.5), Vector2(-0.8, 0.9), Vector2(0, -1.15), Vector2(0.8, 0.9)]:
		s.append(p + (q * t).rotated(giro))
	c.draw_polyline(s, ESCURO, 5.0, true)
	c.draw_colored_polygon(s.slice(0, 4), CLARO)
	c.draw_polyline(s.slice(0, 5), CLARO, 1.0, true)
