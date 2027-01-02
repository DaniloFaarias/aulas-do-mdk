class_name JogoBusaoCircular
extends Minijogo
## Busão Circular: o Kevin leva o ônibus pelas quatro faixas. Encostar na direita na hora do ponto pega quem espera.
## Buraco, cone e carro tiram uma vida; segurar o botão pisa fundo e vale o dobro.

const FAIXA := 40.0
const ESQ := 72.0              ## onde a pista começa

var faixa := 1
var x := 0.0
var coisas: Array = []          ## {tipo, f, y, v, gente}
var levados := 0
var _prox := 1.0
var _ponto := 3.0
var _rola := 0.0
var _troca := 0.0
var fundo := false

func _init() -> void:
	x = _x(faixa)

func _x(f: int) -> float:
	return ESQ + FAIXA * (f + 0.5)

func ritmo() -> float:
	return minf(80.0 + t * 1.3, 190.0) * (1.45 if fundo else 1.0)

func passo(dt: float, d: Vector2, botao: bool, apertou: bool) -> void:
	super(dt, d, botao, apertou)
	fundo = botao
	_troca -= dt
	if absf(d.x) > 0.5 and _troca <= 0.0:
		var nova := clampi(faixa + int(signf(d.x)), 0, 3)
		if nova != faixa:
			faixa = nova
			som("zunido", 0.25, 1.2)
		_troca = 0.17
	elif absf(d.x) <= 0.5:
		_troca = 0.0
	x = move_toward(x, _x(faixa), 260.0 * dt)
	var r := ritmo()
	_rola = fposmod(_rola + r * dt, 40.0)
	_prox -= dt * r / 80.0
	if _prox <= 0.0:
		_prox = randf_range(0.7, 1.15)
		var f := randi() % 4
		coisas.append({"tipo": ["buraco", "cone", "carro", "carro"].pick_random(), "f": f, "y": -30.0, "v": 1.0, "gente": 0})
		if coisas[-1].tipo == "carro":
			coisas[-1].v = randf_range(0.5, 0.7)
	_ponto -= dt * r / 80.0
	if _ponto <= 0.0:
		_ponto = randf_range(3.0, 4.6)
		coisas.append({"tipo": "ponto", "f": 4, "y": -36.0, "v": 1.0, "gente": randi_range(1, 4)})
	for i in range(coisas.size() - 1, -1, -1):
		var o: Dictionary = coisas[i]
		o.y += r * o.v * dt
		if o.y > 240:
			coisas.remove_at(i)
			continue
		if o.tipo == "ponto":
			if o.gente > 0 and faixa == 3 and absf(x - _x(3)) < 6 and absf(o.y - 150) < 22:
				levados += o.gente
				pontos += o.gente * (2 if fundo else 1)
				o.gente = 0
				som("ponto", 0.35, 1.5)
		elif _pisca <= 0.0 and absf(x - _x(o.f)) < 22 and absf(o.y - 150) < (34 if o.tipo == "carro" else 25):
			perdeu()

func robo() -> Array:
	## Faixa mais livre; com ponto chegando, a da direita.
	var notas := [0.0, 0.1, 0.1, 0.05]
	for o in coisas:
		if o.tipo == "ponto":
			if o.gente > 0 and o.y > 0 and o.y < 165:
				notas[3] += 1.0
		elif o.y < 185 and o.y > -10:
			notas[o.f] -= 2.0 + o.y / 100.0
	var melhor: int = notas.find(notas.max())
	return [Vector2(signf(melhor - faixa), 0) if _troca <= 0.0 else Vector2.ZERO, false]

func desenhar(c: CanvasItem) -> void:
	caixa(c, 0, 0, LARG, ALTO, Color8(96, 140, 78))
	for i in 7:
		caixa(c, 6 + (i * 29) % 44, fposmod(i * 34.0 + _rola * 1.0 + floorf(t) * 0.0, 220) - 20, 12, 12, Color8(70, 112, 60))
	caixa(c, ESQ - 10, 0, 180, ALTO, Color8(176, 168, 152))
	caixa(c, ESQ, 0, FAIXA * 4, ALTO, Color8(74, 74, 82))
	for f in 3:
		for k in 7:
			caixa(c, ESQ + FAIXA * (f + 1) - 1, k * 40 - 40 + _rola, 2, 20, Color8(240, 210, 90) if f == 1 else Color8(226, 226, 220))
	caixa(c, 250, 0, 70, ALTO, Color8(188, 180, 164))
	for k in 6:
		caixa(c, 250, k * 40 - 40 + _rola, 70, 1, Color8(150, 142, 128))
	for o in coisas:
		var ox := _x(o.f) if o.f < 4 else 262.0
		match o.tipo:
			"buraco":
				c.draw_circle(Vector2(ox, o.y), 11, Color8(44, 40, 42))
				c.draw_circle(Vector2(ox - 2, o.y - 1), 7, Color8(26, 22, 26))
			"cone":
				c.draw_colored_polygon(PackedVector2Array([Vector2(ox, o.y - 11), Vector2(ox + 8, o.y + 8), Vector2(ox - 8, o.y + 8)]), Color8(238, 120, 40))
				caixa(c, ox - 5, o.y - 1, 10, 3, Color8(245, 245, 240))
			"carro":
				caixa(c, ox - 11, o.y - 18, 22, 36, [Color8(196, 60, 52), Color8(70, 120, 190), Color8(220, 220, 214)][int(o.v * 100) % 3])
				caixa(c, ox - 8, o.y - 8, 16, 7, Color8(40, 52, 64))
				caixa(c, ox - 8, o.y + 9, 16, 5, Color8(40, 52, 64))
			"ponto":
				caixa(c, 252, o.y - 24, 3, 46, Color8(60, 90, 150))
				caixa(c, 252, o.y - 26, 46, 5, Color8(60, 90, 150))
				for k in o.gente:
					boneco(c, ["enzo", "davi", "negueba", "mauro"][k], Vector2(266 + k * 12, o.y + 16 + (k % 2) * 6))
	if not some():
		caixa(c, x - 15, 118, 30, 64, Color8(236, 190, 62))
		caixa(c, x - 15, 118, 30, 5, Color8(200, 150, 40))
		caixa(c, x - 12, 124, 24, 10, Color8(44, 58, 72))
		caixa(c, x - 15, 146, 30, 6, Color8(58, 120, 180))
		for k in 3:
			caixa(c, x - 10, 138 + k * 14, 20, 5, Color8(214, 168, 50))
		c.draw_texture_rect_region(_rosto(), Rect2(roundf(x) - 11, 121, 14, 12), Rect2(QUEM.find("kevin") * 24 + 5, 1, 14, 12))
	if fundo and not acabou:
		texto(c, 4, 194, "PISA FUNDO x2", Color8(255, 230, 120), 9)
	texto(c, 4, 12, "%d levados" % levados, Color8(250, 250, 240), 9)

func _rosto() -> Texture2D:
	if not Minijogo._turma:
		Minijogo._turma = load("res://assets/fliperama/turma.png")
	return Minijogo._turma
