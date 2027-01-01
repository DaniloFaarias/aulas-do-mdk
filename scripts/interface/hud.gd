class_name HudBarras
extends Control
## As três barras do canto, entre a hora e o dinheiro: vida (coração, rosa), fôlego (raio, verde-água) e procurado (olho, roxo).
## Cada uma é um ícone num círculo escuro e uma barra fina e comprida. O procurado só aparece com polícia
## atrás, e tem cinco marquinhas, uma por estrela. Os poderes, em tela.gd, usam as mesmas peças daqui.

const ROSA := Color8(246, 164, 196)
const AGUA := Color8(112, 230, 206)
const LILAS := Color8(160, 130, 252)
const RAIO := 15.0        ## do círculo do ícone
const MIUDO := 10.0       ## o mesmo círculo, nas três barras do canto
const ALTO := 7.0         ## da barra
const LINHA := 23.0       ## de uma barra para a outra
const LARG := 190.0
const FUNDO := Color(0.03, 0.035, 0.045, 0.62)

var tela: Tela

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(LARG, LINHA * 3)

func linhas() -> Array:
	## [nome, ícone, cor, de 0 a 1, marquinhas, visível]. O robô lê daqui o que a tela desenha.
	var p := tela.jogo.jogador
	return [
		["vida", "coracao", ROSA, clampf(p.vida / 100.0, 0.0, 1.0), 0, true],
		["folego", "raio", AGUA, clampf(p.folego / 100.0, 0.0, 1.0), 0, true],
		["procurado", "olho", LILAS, clampf(Partida.procurado / 5.0, 0.0, 1.0), 5, Partida.procurado > 0.0]]

func trilho(i: int) -> Rect2:
	## Onde fica a barra da linha i (contando só as visíveis), em coordenadas do controle.
	var x := MIUDO * 2.0 + 8.0
	return Rect2(x, i * LINHA + LINHA / 2.0 - ALTO / 2.0, size.x - x - 2.0, ALTO)

func cheio(nome: String) -> float:
	## Largura pintada da barra, em pixels da tela; -1 se a barra não aparece.
	var n := 0
	for l in linhas():
		if not l[5]:
			continue
		if l[0] == nome:
			return trilho(n).size.x * l[3] * get_global_transform_with_canvas().get_scale().x
		n += 1
	return -1.0

func _process(_dt: float) -> void:
	var n := 0
	for l in linhas():
		n += int(l[5])
	var alto := n * LINHA
	if custom_minimum_size.y != alto:
		custom_minimum_size.y = alto
	queue_redraw()

func _draw() -> void:
	var p := tela.jogo.jogador
	var t := Time.get_ticks_msec() / 1000.0
	var n := 0
	for l in linhas():
		if not l[5]:
			continue
		var r := trilho(n)
		var cor: Color = l[2]
		var k: float = l[3]
		if l[0] == "vida" and k < 0.25:  # pouca vida pisca para o vermelho
			cor = cor.lerp(Estilo.VERMELHO, 0.5 + 0.5 * sin(t * 8.0))
		if l[0] == "folego" and p.efeitos.tem("folego"):
			cor = cor.lightened(0.25 + 0.15 * sin(t * 6.0))
		if l[0] == "procurado" and not tela.jogo.transito.viaturas.is_empty():
			cor = cor.lerp(Estilo.AZUL if int(t * 4.0) % 2 else Estilo.VERMELHO, 0.35)  # a sirene passa pela barra
		circulo(self, Vector2(MIUDO, r.get_center().y), l[1], l[2], MIUDO)
		barra(self, r, k, cor, l[4])
		if l[0] == "vida" and p.efeitos.tem("protegido"):
			_protecao(r, k)
		n += 1

func _protecao(r: Rect2, k: float) -> void:
	## Protegido: o resto da barra fica branco-translúcido, separado da vida pelo tracinho.
	var x := r.position.x + r.size.x * k
	if r.end.x - x > 3.0:
		draw_style_box(Estilo.caixa(Color(1, 1, 1, 0.42), 3, 0), Rect2(x, r.position.y, r.end.x - x, r.size.y))
	draw_rect(Rect2(x - 2.5, r.position.y - 3.0, 5.0, r.size.y + 6.0), FUNDO)
	draw_rect(Rect2(x - 1.0, r.position.y - 2.0, 2.0, r.size.y + 4.0), Estilo.CLARO)

# ---------- peças que os poderes também usam ----------

static func barra(c: CanvasItem, r: Rect2, k: float, cor: Color, marcas := 0) -> void:
	## Trilho escuro, a parte cheia por cima e, se pedir, os tracinhos que dividem em partes iguais.
	c.draw_style_box(Estilo.caixa(FUNDO, 4, 0), r.grow(2.0))
	c.draw_style_box(Estilo.caixa(Color(1, 1, 1, 0.09), 3, 0), r)
	var larg := r.size.x * clampf(k, 0.0, 1.0)
	if larg > 1.0:
		c.draw_style_box(Estilo.caixa(cor, 3, 0), Rect2(r.position, Vector2(larg, r.size.y)))
		c.draw_rect(Rect2(r.position + Vector2(2, 1), Vector2(maxf(larg - 4.0, 0.0), 1.5)), Color(1, 1, 1, 0.22))  # brilho fino em cima
	for i in range(1, marcas):
		var x := r.position.x + r.size.x * i / float(marcas)
		c.draw_rect(Rect2(x - 1.5, r.position.y - 1.0, 3.0, r.size.y + 2.0), FUNDO)

static func circulo(c: CanvasItem, p: Vector2, icone: String, cor: Color, raio := RAIO) -> void:
	c.draw_circle(p, raio, FUNDO, true, -1.0, true)
	c.draw_arc(p, raio, 0, TAU, 40, Color(1, 1, 1, 0.08), 1.2, true)
	var e := raio / 15.0
	match icone:
		"coracao":
			_coracao(c, p, 7.5 * e, Estilo.CLARO)
		"raio":
			_raio(c, p, 8.5 * e, cor)
		"olho":
			_olho(c, p, 9.0 * e, cor)

static func _coracao(c: CanvasItem, p: Vector2, s: float, cor: Color) -> void:
	## Dois círculos lado a lado e a ponta para baixo.
	var q := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		# a curva clássica do coração, achatada para caber no círculo
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		q.append(p + Vector2(x, y + 1.5) * s / 16.0)
	c.draw_colored_polygon(q, cor)
	c.draw_polyline(q, cor, 1.0, true)

static func _raio(c: CanvasItem, p: Vector2, s: float, cor: Color) -> void:
	var q := PackedVector2Array()
	for v in [Vector2(0.25, -1.0), Vector2(-0.6, 0.12), Vector2(-0.02, 0.12), Vector2(-0.3, 1.0), Vector2(0.62, -0.18), Vector2(0.05, -0.18)]:
		q.append(p + v * s)
	c.draw_colored_polygon(q, cor)
	q.append(q[0])
	c.draw_polyline(q, cor, 1.0, true)

static func _olho(c: CanvasItem, p: Vector2, s: float, cor: Color) -> void:
	## Amêndoa vazada com a pupila no meio.
	var q := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		q.append(p + Vector2(-cos(a), -sin(a) * 0.62) * s)
	for i in 17:
		var a := PI * i / 16.0
		q.append(p + Vector2(cos(a), sin(a) * 0.62) * s)
	c.draw_colored_polygon(q, cor)
	c.draw_circle(p, s * 0.42, FUNDO.lerp(Color.BLACK, 0.3), true, -1.0, true)
	c.draw_circle(p, s * 0.22, cor, true, -1.0, true)
