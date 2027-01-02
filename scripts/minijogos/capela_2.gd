class_name JogoCapela2
extends Minijogo
## Capela 2: o Alizum guarda as três velas. Espírito desce em zigue-zague; o que chega embaixo apaga uma.
## A cada cinco levas vem o grandão, que só cai com muito sal.

const VEL := 120.0

var x := 160.0
var tiros: Array = []           ## Vector2
var almas: Array = []           ## {x, y, f, vida, grande, v, pisca}
var leva := 0
var _espera := 0.0
var _vem := 0.6
var _faltam := 0
var _anda := 0.0

func passo(dt: float, d: Vector2, botao: bool, apertou: bool) -> void:
	super(dt, d, botao, apertou)
	if absf(d.x) > 0.3:
		x = clampf(x + signf(d.x) * VEL * dt, 14, 306)
		_anda += dt
	_espera -= dt
	if (botao or apertou) and _espera <= 0.0:
		_espera = 0.28
		tiros.append(Vector2(x, 158))
		som("gude", 0.22, 1.4)
	if almas.is_empty() and _faltam == 0:
		leva += 1
		pontos += (leva - 1) * 2
		_faltam = 1 if leva % 5 == 0 else mini(4 + leva, 14)
		_vem = 1.0
	_vem -= dt
	if _vem <= 0.0 and _faltam > 0:
		_faltam -= 1
		_vem = maxf(0.35, 1.1 - leva * 0.06)
		var grande := leva % 5 == 0
		almas.append({"x": randf_range(40, 280), "y": -16.0, "f": randf() * TAU, "vida": 12 + leva if grande else (1 if leva < 4 else randi_range(1, 2)), "grande": grande, "v": (9.0 if grande else 15.0) + leva * 1.4, "pisca": 0.0})
	for i in range(tiros.size() - 1, -1, -1):
		tiros[i].y -= 210.0 * dt
		if tiros[i].y < -6:
			tiros.remove_at(i)
	for i in range(almas.size() - 1, -1, -1):
		var a: Dictionary = almas[i]
		a.y += a.v * dt
		a.pisca = maxf(0.0, a.pisca - dt)
		a.x = clampf(a.x + cos(t * 1.7 + a.f) * (46.0 if not a.grande else 60.0) * dt, 16, 304)
		var r := 18.0 if a.grande else 11.0
		for k in range(tiros.size() - 1, -1, -1):
			if tiros[k].distance_to(Vector2(a.x, a.y)) < r:
				tiros.remove_at(k)
				a.vida -= 1
				a.pisca = 0.12
		if a.vida <= 0:
			pontos += 15 if a.grande else 1
			som("sumir", 0.35, 1.3 if not a.grande else 0.7)
			almas.remove_at(i)
		elif a.y > 172:
			almas.remove_at(i)
			_pisca = 0.0
			perdeu()

func robo() -> Array:
	if almas.is_empty():
		return [Vector2.ZERO, false]
	var a: Dictionary = almas[0]
	for o in almas:
		if o.y > a.y:
			a = o
	var quer: float = a.x + cos(t * 1.7 + a.f) * 46.0 * (158.0 - a.y) / 210.0 * 0.8
	return [Vector2(signf(quer - x), 0) if absf(quer - x) > 4 else Vector2.ZERO, absf(quer - x) < 9]

func desenhar(c: CanvasItem) -> void:
	caixa(c, 0, 0, LARG, ALTO, Color8(30, 24, 52))
	for k in 3:  # os vitrais
		var vx := 50.0 + k * 90.0
		caixa(c, vx, 14, 40, 84, Color8(52, 42, 82))
		for i in 4:
			for j in 2:
				caixa(c, vx + 3 + j * 18, 18 + i * 20, 16, 17, [Color8(120, 54, 96), Color8(60, 92, 140), Color8(140, 110, 50), Color8(64, 112, 84)][(i + j + k) % 4].darkened(0.25 + 0.1 * sin(t * 2 + k)))
	caixa(c, 0, 176, LARG, 24, Color8(70, 56, 62))
	for i in 10:
		caixa(c, i * 32, 176, 30, 2, Color8(104, 84, 84))
	for k in 3:
		var vx := 70.0 + k * 90.0
		caixa(c, vx - 3, 180, 6, 14, Color8(240, 234, 214))
		if k < vidas:
			c.draw_circle(Vector2(vx, 176), 9 + sin(t * 9 + k), Color(1.0, 0.7, 0.3, 0.25))
			caixa(c, vx - 2, 171 + sin(t * 11 + k), 4, 8, Color8(255, 200, 80))
	for q in tiros:
		caixa(c, q.x - 1, q.y - 4, 3, 7, Color8(255, 252, 230))
	for a in almas:
		_alma(c, a)
	boneco(c, "alizum", Vector2(x, 180), true, false, Color.WHITE, absf(sin(_anda * 12)) * 2)
	texto(c, 4, 12, "leva %d" % maxi(leva, 1), Color8(220, 210, 240), 9)

func _alma(c: CanvasItem, a: Dictionary) -> void:
	var r := 16.0 if a.grande else 9.0
	var cor := Color.WHITE if a.pisca > 0.0 else (Color8(196, 96, 110) if a.grande else (Color8(150, 226, 210) if a.vida < 2 else Color8(170, 160, 240)))
	var p := Vector2(a.x, a.y)
	c.draw_circle(p, r, Color(cor, 0.9))
	var saia := PackedVector2Array([p + Vector2(-r, 0)])
	for k in 7:
		saia.append(p + Vector2(-r + r * 2 * k / 6.0, r * (1.5 if k % 2 == 0 else 1.05) + sin(t * 8 + k) * 1.5))
	saia.append(p + Vector2(r, 0))
	c.draw_colored_polygon(saia, Color(cor, 0.9))
	for s in [-1, 1]:
		caixa(c, p.x + s * r * 0.4 - 1.5, p.y - 2, 3, 4, Color8(30, 20, 44))
	if a.grande:  # o grandão vem de chapéu
		caixa(c, p.x - 18, p.y - 14, 36, 3, Color8(30, 26, 34))
		caixa(c, p.x - 10, p.y - 27, 20, 14, Color8(30, 26, 34))
