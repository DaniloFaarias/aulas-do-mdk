class_name JogoInspetor67
extends Minijogo
## Inspetor 67: o Danilo atravessa os corredores do colégio, pega as provas e sai pela porta de cima.
## Inspetor anda de lado com a lanterna; armário esconde.

const PASSO := 62.0
const LUZ := 62.0
const ANDARES := [44.0, 84.0, 124.0, 164.0]   ## o pé de cada corredor

var p := Vector2(160, 190)
var fase := 1
var provas: Array = []          ## Vector2
var guardas: Array = []         ## {x, y, v}
var armarios: Array = []        ## Vector2, o pé
var _anda := 0.0

func _init() -> void:
	_montar()

func _montar() -> void:
	p = Vector2(160, 192)
	provas.clear()
	guardas.clear()
	armarios.clear()
	for i in 4:
		for k in 2:
			provas.append(Vector2(24 + randf() * 272, ANDARES[i] - 6))
		var a := 50.0 + randf() * 60.0
		for k in 2:
			armarios.append(Vector2(a + k * (90 + randf() * 50), ANDARES[i]))
		for k in 1 + int(fase > 3 + i):
			guardas.append({"x": randf_range(20, 300), "y": ANDARES[i], "v": (26.0 + fase * 5.0 + i * 3.0) * [1.0, -1.0].pick_random()})

func escondido() -> bool:
	return armarios.any(func(a): return absf(a.x - p.x) < 9 and absf(a.y - p.y) < 12)

func _visto(g: Dictionary) -> bool:
	var d: float = (p.x - g.x) * signf(g.v)
	return absf(p.y - g.y) < 13 and d > -7 and d < LUZ

func passo(dt: float, d: Vector2, botao: bool, apertou: bool) -> void:
	super(dt, d, botao, apertou)
	if d != Vector2.ZERO:
		_anda += dt
	p += d.limit_length() * PASSO * dt
	p = p.clamp(Vector2(10, 26), Vector2(310, 196))
	for i in range(provas.size() - 1, -1, -1):
		if provas[i].distance_to(p - Vector2(0, 8)) < 13:
			provas.remove_at(i)
			pontos += 2
			som("ponto", 0.3, 1.6)
	var some_ := escondido()
	for g in guardas:
		g.x += g.v * dt
		if g.x < 12 or g.x > 308:
			g.v = -g.v
			g.x = clampf(g.x, 12, 308)
		if not some_ and _pisca <= 0.0 and _visto(g):
			perdeu()
			p = Vector2(160, 192)
			return
	if provas.is_empty() and p.y < 30 and absf(p.x - 160) < 18:
		pontos += 10
		fase += 1
		som("ponto", 0.5, 1.0)
		_montar()

func robo() -> Array:
	## Vai na prova mais perto; se há lanterna no corredor do caminho, espera.
	var alvo := Vector2(160, 26)
	if not provas.is_empty():
		alvo = provas[0] + Vector2(0, 8)
		for q in provas:
			if absf(q.y - p.y) * 2 + absf(q.x - p.x) < absf(alvo.y - 8 - p.y) * 2 + absf(alvo.x - p.x):
				alvo = q + Vector2(0, 8)
	var v := alvo - p
	for g in guardas:
		if absf(g.y - p.y) < 30 and (p.x - g.x) * g.v > -400 and absf(p.x - g.x) < 95:
			return [Vector2(0, 1) if g.y < p.y else Vector2(0, -1), false]
	return [v.normalized(), false]

func desenhar(c: CanvasItem) -> void:
	caixa(c, 0, 0, LARG, ALTO, Color8(58, 52, 74))
	for i in 4:
		var y: float = ANDARES[i]
		caixa(c, 0, y - 26, LARG, 30, Color8(150, 138, 120))
		for x in 20:
			caixa(c, x * 16 + (i % 2) * 8, y - 2, 15, 5, Color8(170, 156, 134))
		caixa(c, 0, y - 26, LARG, 2, Color8(104, 60, 60))
	var livre := provas.is_empty()
	caixa(c, 144, 2, 32, 18, Color8(96, 190, 96) if livre else Color8(120, 70, 50))
	texto(c, 148, 14, "SAÍDA" if livre else "67", Color8(20, 30, 20) if livre else Color8(220, 190, 120), 9)
	for a in armarios:
		caixa(c, a.x - 11, a.y - 27, 22, 28, Color8(60, 96, 120))
		caixa(c, a.x - 9, a.y - 25, 8, 24, Color8(84, 128, 154))
		caixa(c, a.x + 1, a.y - 25, 8, 24, Color8(84, 128, 154))
	for q in provas:
		caixa(c, q.x - 4, q.y - 6 + sin(t * 5 + q.x) * 1.5, 8, 10, Color8(248, 246, 230))
		caixa(c, q.x - 2, q.y - 3 + sin(t * 5 + q.x) * 1.5, 4, 1, Color8(200, 60, 50))
	var some_ := escondido()
	if not some():
		boneco(c, "danilo", p, false, false, Color(0.45, 0.5, 0.6) if some_ else Color.WHITE, absf(sin(_anda * 12.0)) * 2.0)
	for g in guardas:
		var s := signf(g.v)
		c.draw_colored_polygon(PackedVector2Array([Vector2(g.x + s * 6, g.y - 14), Vector2(g.x + s * LUZ, g.y - 25), Vector2(g.x + s * LUZ, g.y + 2)]), Color(1.0, 0.93, 0.5, 0.42))
		boneco(c, "inspetor", Vector2(g.x, g.y), false, s < 0, Color.WHITE, absf(sin(t * 8 + g.y)) * 1.5)
