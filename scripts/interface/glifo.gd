class_name Glifo
extends RefCounted
## O desenho de um botão do controle (veja Controles.NOMES): as letras coloridas, a cruz com a seta acesa,
## os gatilhos e as alavancas. No PlayStation, X, bola, quadrado e triângulo.

const CORES := {"A": Color8(92, 184, 92), "B": Color8(222, 78, 66), "X": Color8(74, 142, 226), "Y": Color8(240, 190, 60)}
const CORES_PS := {"A": Color8(120, 160, 230), "B": Color8(232, 96, 96), "X": Color8(228, 130, 190), "Y": Color8(96, 200, 170)}
const SETAS := {"CIMA": 0, "DIR": 1, "BAIXO": 2, "ESQ": 3}

static func largura(b: String, r: float) -> float:
	var q := b.trim_suffix("+")
	return r * (2.0 if CORES.has(q) or SETAS.has(q) else 2.9) + (r * 1.1 if b.ends_with("+") else 0.0)

static func desenhar(c: CanvasItem, p: Vector2, b: String, r: float, apagado := false) -> void:
	## Centrado em p. Com "+" no fim, três pontinhos embaixo: é para segurar.
	var q := b.trim_suffix("+")
	var claro := Estilo.CINZA if apagado else Estilo.CLARO
	if CORES.has(q):
		var cor: Color = (CORES_PS if Controles.play else CORES)[q]
		if apagado:
			cor = cor.darkened(0.45)
		c.draw_circle(p, r, Estilo.ESCURO, true, -1.0, true)
		c.draw_arc(p, r - 1.0, 0, TAU, 32, cor, 2.0, true)
		if Controles.play:
			_forma(c, p, q, r * 0.48, cor)
		else:
			Estilo.escrever(c, p, q, roundi(r * 1.25), cor)
	elif SETAS.has(q):
		var g := r * 0.36
		for k in 4:
			var d := Vector2.UP.rotated(k * PI / 2)
			var aceso: bool = k == SETAS[q]
			var braco := Rect2(p + d * (r * 0.62) - Vector2(g, g), Vector2(g, g) * 2.0)
			c.draw_style_box(Estilo.caixa((Estilo.CINZA if apagado else Estilo.AMARELO) if aceso else Color(0.34, 0.36, 0.39), 3, 0), braco)
		c.draw_rect(Rect2(p - Vector2(g, g), Vector2(g, g) * 2.0), Color(0.34, 0.36, 0.39))
	elif q in ["LS", "RS", "L3", "R3"]:
		c.draw_circle(p, r, Estilo.ESCURO, true, -1.0, true)
		c.draw_arc(p, r - 1.0, 0, TAU, 32, claro, 2.0, true)
		c.draw_circle(p, r * 0.68, Color(0.34, 0.36, 0.39), true, -1.0, true)
		Estilo.escrever(c, p, q, roundi(r * 0.78), claro)
	else:
		var t := Controles.escrito(q)
		var larg := maxf(r * 2.5, Estilo.forte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(r * 0.95)).x + r * 0.9)
		var caixa := Rect2(p - Vector2(larg / 2.0, r * 0.82), Vector2(larg, r * 1.64))
		c.draw_style_box(Estilo.caixa(Color(0.34, 0.36, 0.39), 6, 0, claro), caixa)
		Estilo.escrever(c, p, t, roundi(r * 0.95), claro)
	if b.ends_with("+"):
		for k in 3:
			c.draw_circle(p + Vector2((k - 1) * r * 0.42, r * 1.3), r * 0.13, claro, true, -1.0, true)

static func _forma(c: CanvasItem, p: Vector2, q: String, r: float, cor: Color) -> void:
	match q:
		"A":
			c.draw_line(p - Vector2(r, r), p + Vector2(r, r), cor, 2.2, true)
			c.draw_line(p + Vector2(r, -r), p + Vector2(-r, r), cor, 2.2, true)
		"B": c.draw_arc(p, r, 0, TAU, 24, cor, 2.2, true)
		"X": c.draw_rect(Rect2(p - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), cor, false, 2.2)
		"Y": c.draw_polyline(PackedVector2Array([p + Vector2(0, -r * 1.1), p + Vector2(r * 1.05, r * 0.8), p + Vector2(-r * 1.05, r * 0.8), p + Vector2(0, -r * 1.1)]), cor, 2.2, true)
