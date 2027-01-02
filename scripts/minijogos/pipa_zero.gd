class_name JogoPipaZero
extends Minijogo
## Pipa Zero: segurar o botão dá linha e a pipa do Enzo sobe; soltar, ela desce. Pipa dos outros que passar pela
## linha cai e vale ponto. Poste, fio e urubu rasgam a sua.

const X := 96.0
const MAO := Vector2(20, 168)

var y := 90.0
var v := 0.0
var coisas: Array = []          ## {tipo, x, y, v, cor, cai}
var _prox := 1.0
var _chao := 0.0
var _anda := 0.0

func ritmo() -> float:
	return minf(58.0 + t * 0.9, 135.0)

func passo(dt: float, d: Vector2, botao: bool, apertou: bool) -> void:
	super(dt, d, botao, apertou)
	var sobe := botao or d.y < -0.3
	v = clampf(v + (-250.0 if sobe else 190.0) * dt, -105.0, 105.0)
	y += v * dt
	if y < 14:
		y = 14
		v = maxf(v, 0.0)
	if y > 172:
		y = 150
		v = -60.0
		perdeu()
	var r := ritmo()
	_chao = fposmod(_chao + r * dt, 32.0)
	_anda += r * dt
	if _anda > 120.0:
		_anda = 0.0
		pontos += 1
	_prox -= dt
	if _prox <= 0.0:
		_prox = randf_range(0.85, 1.5) * 80.0 / r
		var q := randf()
		if q < 0.52:
			coisas.append({"tipo": "pipa", "x": 335.0, "y": randf_range(40, 145), "v": randf_range(0.9, 1.25), "cor": [Color8(226, 74, 58), Color8(84, 156, 226), Color8(240, 200, 60), Color8(180, 90, 210)].pick_random(), "cai": false})
		elif q < 0.80:
			coisas.append({"tipo": "poste", "x": 340.0, "y": randf_range(96, 140), "v": 1.0, "cai": false})
		else:
			coisas.append({"tipo": "urubu", "x": 335.0, "y": randf_range(22, 110), "v": 1.45, "cai": false})
	for i in range(coisas.size() - 1, -1, -1):
		var o: Dictionary = coisas[i]
		o.x -= r * o.v * dt
		if o.cai:
			o.y += 70.0 * dt
			if o.y > 190:
				coisas.remove_at(i)
			continue
		if o.x < -20:
			coisas.remove_at(i)
			continue
		if o.tipo == "urubu":
			o.y += sin(t * 4 + o.v) * 14 * dt
		if o.tipo == "pipa" and o.x > MAO.x and o.x < X - 4:
			var k: float = (o.x - MAO.x) / (X - MAO.x)
			if absf(lerpf(MAO.y, y, k) - o.y) < 9:
				o.cai = true
				pontos += 5
				som("elastico", 0.5, 1.5)
				continue
		if _pisca <= 0.0 and absf(o.x - X) < (9 if o.tipo != "poste" else 7) and (o.y < y + 10 if o.tipo == "poste" else absf(o.y - y) < 11):
			perdeu()

func robo() -> Array:
	var quer := 80.0
	for o in coisas:
		if o.cai or o.x < X - 10 or o.x > X + 75:
			continue
		if o.tipo == "poste":
			quer = minf(quer, o.y - 28)
		elif absf(o.y - y) < 30:
			quer = o.y - 34 if o.y > 55 else o.y + 34
	return [Vector2.ZERO, y + v * 0.25 > quer]

func desenhar(c: CanvasItem) -> void:
	caixa(c, 0, 0, LARG, ALTO, Color8(118, 190, 226))
	caixa(c, 0, 120, LARG, 60, Color8(160, 212, 232))
	for i in 7:  # os barracos do morro, no fundo
		var x := fposmod(i * 52.0 - t * 12.0, 364.0) - 44.0
		var h := 24.0 + float(i * 37 % 30)
		caixa(c, x, 176 - h, 44, h, [Color8(196, 120, 84), Color8(214, 170, 96), Color8(150, 160, 120)][i % 3])
		caixa(c, x + 8, 182 - h, 8, 8, Color8(70, 60, 70))
		caixa(c, x + 26, 182 - h, 8, 8, Color8(70, 60, 70))
	caixa(c, 0, 176, LARG, 24, Color8(132, 96, 78))
	for i in 11:
		caixa(c, i * 32 - _chao, 176, 30, 3, Color8(170, 124, 98))
	for o in coisas:
		match o.tipo:
			"poste":
				caixa(c, o.x - 3, o.y, 6, 176 - o.y, Color8(110, 104, 100))
				caixa(c, o.x - 13, o.y + 4, 26, 3, Color8(80, 70, 66))
				caixa(c, o.x + 4, o.y + 12, 8, 12, Color8(70, 78, 88))
			"pipa":
				_pipa(c, Vector2(o.x, o.y), o.cor, 7.0, o.cai)
			"urubu":
				var bate: float = sin(t * 12 + o.y) * 5
				c.draw_polyline(PackedVector2Array([Vector2(o.x - 11, o.y - bate), Vector2(o.x, o.y), Vector2(o.x + 11, o.y - bate)]), Color8(30, 28, 32), 3.0)
				caixa(c, o.x - 6, o.y - 2, 7, 4, Color8(30, 28, 32))
				caixa(c, o.x - 9, o.y - 2, 3, 3, Color8(200, 90, 70))
	boneco(c, "enzo", Vector2(14, 182))
	c.draw_line(MAO, Vector2(X, y), Color(1, 1, 1, 0.95), 1.0)
	if not some():
		_pipa(c, Vector2(X, y), Color8(96, 200, 90), 10.0, false)

func _pipa(c: CanvasItem, p: Vector2, cor: Color, r: float, solta: bool) -> void:
	var g := sin(t * 5 + p.x * 0.05) * 0.18 + (t * 5 if solta else 0.0)
	var q := PackedVector2Array()
	for k in [Vector2(0, -1.15), Vector2(0.85, 0), Vector2(0, 1.0), Vector2(-0.85, 0)]:
		q.append(p + (k * r).rotated(g))
	c.draw_colored_polygon(q, cor)
	c.draw_line(q[0], q[2], cor.darkened(0.4), 1.0)
	c.draw_line(q[1], q[3], cor.darkened(0.4), 1.0)
	for k in 3:
		caixa(c, p.x - 1 - k * 4, p.y + r + 2 + k * 3 + sin(t * 8 + k) * 2, 3, 3, Color8(250, 246, 220))
