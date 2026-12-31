extends LugarDoTerror
## A capela do Cemitério e, embaixo da laje atrás do altar, a cripta: nave de pedra, dois braços com nichos e
## a câmara do fundo, onde a vela nunca acaba.

const B := -9.0

func montar() -> void:
	caixa_nav = AABB(Vector3(-8.0, B - 0.4, -18.0), Vector3(16.0, 3.4, 19.5))
	passos.append_array([_capela, _nave, _bracos, _camara, _passagem, _luz, assar])

func _capela() -> void:
	var o := obra(0)
	var m := parede_velha(o, Color(0.78, 0.74, 0.62), Color(0.50, 0.46, 0.38))
	m.piso = o.foto("ceramica", 1.6, Color(0.50, 0.42, 0.34), 0.6)
	m.teto = o.foto("tabua_velha", 1.6, Color(0.44, 0.36, 0.28))
	m.mat_barra = o.foto("lambri", 1.6, Color(0.46, 0.40, 0.34))
	comodo(o, -w, w, -d, d, 0.0, alto, m, {"s": da_frente()})
	frente(o, 0, Color(0.44, 0.32, 0.24), o.foto("tabua_velha", 1.3, Color(0.42, 0.34, 0.26)))
	for k in 3:
		o.caixa(Vector3(w * 2, 0.2, 0.18), Vector3(0, alto - 0.1, -2.4 + k * 2.2), o.foto("tabua_velha", 1.3, Color(0.36, 0.28, 0.22)), false)
	o.camada = 16
	for k in 2:
		for s: float in [-1.0, 1.0]:
			o.peca("painted_wooden_bench", Vector3(s * 1.75, 0, 1.0 + k * 1.15), PI + s * 0.04, 1.05, true)
	o.caixa(Vector3(1.9, 0.95, 0.7), Vector3(-1.0, 0.475, -2.7), o.foto("pedra_velha", 1.2, Color(1.0, 0.96, 0.9)))
	o.caixa(Vector3(2.0, 0.03, 0.5), Vector3(-1.0, 0.965, -2.7), o.cor(Color(0.50, 0.46, 0.38)), false)
	for k in 5:
		vela(o, Vector3(-1.7 + k * 0.34, 0.98, -2.65), 0.08 + 0.05 * (k % 3))
	chama(o, Vector3(-1.02, 1.17, -2.65))
	chama(o, Vector3(-1.36, 1.12, -2.65))
	o.caixa(Vector3(0.12, 1.5, 0.09), Vector3(-1.0, 2.3, -d + 0.06), o.foto("tabua_velha", 1.0, Color(0.32, 0.23, 0.17)), false)
	o.caixa(Vector3(0.8, 0.12, 0.09), Vector3(-1.0, 2.6, -d + 0.06), o.foto("tabua_velha", 1.0, Color(0.32, 0.23, 0.17)), false)
	o.peca("marble_bust_01", Vector3(2.75, 0, 3.2), PI + 0.5, 1.2, true)
	sessenta_e_sete(o, Vector3(-w, 1.9, 0.6), Vector3.RIGHT, 1.1)
	entulho(o, -w + 0.3, w - 0.3, -d + 0.4, d - 0.4, 0.0, 22)
	o.terminar(self, 55.0)
	poeira(Vector3(0, 1.8, 0), Vector3(6, 3, 7))

func _pedra(o: ObraLugar) -> Dictionary:
	return {"piso": o.foto("laje_pedra", 2.0, Color(0.86, 0.84, 0.80)), "teto": o.foto("pedra_velha", 2.0), "parede": o.foto("pedra_velha", 2.2, Color(1.0, 0.98, 0.92)), "barra": 0.0, "rodape": o.foto("laje_pedra", 1.4, Color(0.7, 0.68, 0.64))}

func _nave() -> void:
	var o := obra(1)
	var m := _pedra(o)
	o.pe = B
	o.quad(m.piso, Vector3(-2.1, B, -12.4), Vector3(2.1, B, -12.4), Vector3(2.1, B, 0.6), Vector3(-2.1, B, 0.6))
	o.colisor(Vector3(16.0, 0.4, 19.0), Vector3(0, B - 0.2, -8.2))
	pano(o, "s", -2.1, 2.1, -12.4, 0.6, B, B + 2.4 + 1.5, m)
	pano(o, "n", -2.1, 2.1, -12.4, 0.6, B, B + 2.4 + 1.5, m, [[0.0, 1.7, B, B + 2.2]])
	for l in ["o", "l"]:
		pano(o, l, -2.1, 2.1, -12.4, 0.6, B, B + 2.4, m, [[-8.0, 2.6, B, B + 2.3]])
	arco(o, -2.1, 2.1, -12.4, 0.6, B + 2.4, 1.4, m.teto, false)
	o.colisor(Vector3(4.2, 0.3, 13.0), Vector3(0, B + 3.95, -5.9))
	for k in 5:  # colunas meio enterradas na parede
		for s: float in [-1.0, 1.0]:
			var z := -0.4 - k * 2.9
			if absf(z + 8.0) > 1.5:
				o.torno([[0.26, 0.0], [0.26, 0.14], [0.18, 0.22], [0.17, 2.1], [0.27, 2.32], [0.27, 2.42]], Vector3(s * 2.02, B, z), o.foto("pedra_velha", 1.2, Color(1.3, 1.26, 1.18).clamp()), 12)
	_nichos(o, Vector3(-2.1, B, -3.2), Vector3.RIGHT, 2)
	_nichos(o, Vector3(2.1, B, -3.2), Vector3.LEFT, 2)
	entulho(o, -1.8, 1.8, -12.0, 0.2, B, 40)
	pichar("VOLTA", Vector3(-1.2, B + 1.6, 0.58), PI, 0.4, 1)
	o.terminar(self, 55.0)
	sombra_de_cima(-7.5, 7.5, -17.6, 0.8, B + 5.0)
	poeira(Vector3(0, B + 1.5, -6), Vector3(4, 2.4, 12))

func _nichos(o: ObraLugar, p: Vector3, n: Vector3, quantos: int) -> void:
	## Gavetas de pedra na parede, com nome gasto.
	var u := Vector3.UP.cross(n)
	for a in 2:
		for k in quantos:
			var c := p + u * ((k - (quantos - 1) / 2.0) * 1.35) + Vector3(0, 0.55 + a * 0.85, 0)
			var tam := u.abs() * 1.15 + n.abs() * 0.12 + Vector3(0, 0.66, 0)
			o.caixa(tam, c + n * 0.05, o.foto("cimento", 1.2, Color(0.60, 0.59, 0.55)), false)
			o.face(c + n * 0.115, n, 0.62, 0.28, o.cor(Color(0.30, 0.29, 0.27)))
			var l := letra(["AQUI JAZ\nNINGUÉM", "1867 - 1967", "FAMÍLIA CEBOLA", "NÃO ABRIR", "67"][acaso.randi() % 5], c + n * 0.12, 0.075, atan2(n.x, n.z), Color(0.62, 0.58, 0.46), 1 if absf(p.x) < 3.0 else 2)
			l.visibility_range_end = 12.0

func _bracos() -> void:
	var o := obra(2)
	var m := _pedra(o)
	o.pe = B
	for s: float in [-1.0, 1.0]:
		var a := minf(s * 2.3, s * 7.2)
		var b := maxf(s * 2.3, s * 7.2)
		comodo(o, a, b, -10.2, -5.8, B, B + 2.6, m, {"l" if s < 0.0 else "o": [[-8.0, 2.6, B, B + 2.3]]})
		o.caixa(Vector3(0.24, 0.3, 3.0), Vector3(s * 2.2, B + 2.42, -8.0), o.foto("pedra_velha", 1.0, Color(1, 1, 1)), false)
		_nichos(o, Vector3(s * 7.2, B, -8.0), Vector3(-s, 0, 0), 3)
		_nichos(o, Vector3(s * 4.9, B, -10.2), Vector3.BACK, 2)
		# sarcófago, um deles com a tampa fora do lugar
		var p := Vector3(s * 5.0, B, -7.4)
		o.caixa(Vector3(2.1, 0.7, 0.95), p + Vector3(0, 0.35, 0), o.foto("pedra_velha", 1.3, Color(1, 1, 0.96)))
		o.caixa(Vector3(2.25, 0.14, 1.08), p + (Vector3(0, 0.77, 0) if s < 0.0 else Vector3(0.25, 0.77, 0.42)), o.foto("cimento", 1.2, Color(0.62, 0.61, 0.57)), false, 0.0 if s < 0.0 else 0.25)
		if s > 0.0:
			o.quad(o.cor(Color(0.0, 0.0, 0.0)), p + Vector3(-0.95, 0.705, 0.0), p + Vector3(-0.95, 0.705, -0.42), p + Vector3(0.95, 0.705, -0.42), p + Vector3(0.95, 0.705, 0.0))
	o.peca("wooden_crate_02", Vector3(-6.6, B, -6.4), 0.4, 0.9, true)
	entulho(o, -6.9, -2.6, -9.9, -6.1, B, 18)
	entulho(o, 2.6, 6.9, -9.9, -6.1, B, 18)
	o.terminar(self, 50.0)

func _camara() -> void:
	var o := obra(3)
	comodo(o, -4.2, 4.2, -17.2, -12.6, B, B + 3.2, _pedra(o), {"s": [[0.0, 1.7, B, B + 2.2]]})
	batente(o, Vector3(0, B, -12.5), 0.0, 1.7, 2.2, o.foto("pedra_velha", 1.0, Color(1, 1, 0.95)), 0.3)
	o.caixa(Vector3(2.2, 0.9, 0.9), Vector3(0, B + 0.45, -16.2), o.foto("pedra_velha", 1.3, Color(1, 1, 0.96)))
	for k in 11:
		var a := PI * k / 10
		var p := Vector3(cos(a) * 1.7, B, -15.3 + sin(a) * 1.3)
		vela(o, p, 0.06 + 0.05 * (k % 3))
		if k % 2 == 0:
			chama(o, p + Vector3(0, 0.07 + 0.05 * (k % 3), 0))
	o.disco(Vector2(1.25, 1.0), Vector3(0, B + 0.006, -14.9), o.cor(Color(0.26, 0.05, 0.05), 0.6), 24)
	o.disco(Vector2(1.12, 0.88), Vector3(0, B + 0.008, -14.9), o.foto("laje_pedra", 2.0, Color(0.7, 0.68, 0.64)), 24)
	for k in 9:
		pichar("67", Vector3(-3.4 + k * 0.85, B + 1.5 + 0.5 * sin(k * 1.9), -17.18), 0.0, 0.3 + 0.22 * (k % 2), 3)
	o.terminar(self, 50.0)

func _passagem() -> void:
	var o := obra(0)
	var a := Vector3(1.7, 0, -2.9)
	o.caixa(Vector3(1.15, 0.12, 1.15), a + Vector3(0.45, 0.06, 0.2), o.foto("laje_pedra", 1.0, Color(0.8, 0.78, 0.74)), false, 0.35)
	o.quad(o.cor(Color(0.0, 0.0, 0.0)), a + Vector3(-0.75, 0.006, 0.55), a + Vector3(-0.75, 0.006, -0.55), a + Vector3(0.3, 0.006, -0.55), a + Vector3(0.3, 0.006, 0.55))
	for k in 3:
		o.caixa(Vector3(0.24, 0.01, 1.0), a + Vector3(-0.6 + k * 0.26, 0.009, 0), o.cor(Color(0.10, 0.10, 0.09).darkened(0.3 * k)), false)
	o.terminar(self, 45.0)
	var b := obra(1)
	for k in 7:  # a escada que se vê de baixo
		b.caixa(Vector3(1.5, 0.3 * (k + 1), 0.3), Vector3(1.2, B + 0.15 * (k + 1), -1.6 + k * 0.3), b.foto("laje_pedra", 1.4, Color(0.8, 0.78, 0.74)), false)
	b.colisor(Vector3(1.5, 2.0, 2.0), Vector3(1.2, B + 1.0, -0.6))
	b.terminar(self, 45.0)
	ponto(a + Vector3(0, 0.4, 0.4), 1.7, "descer para a cripta", func(q): inter.levar(q, to_global(Vector3(-0.6, B, -1.2))))
	ponto(Vector3(1.0, B + 0.9, -1.9), 1.8, "subir para a capela", func(q): inter.levar(q, to_global(Vector3(1.5, 0.0, -1.6))))

func _luz() -> void:
	var o := obra(0)
	lampada(o, 0, Vector3(-1.1, 1.9, -2.3), 0.65, 4.5, "", true, Color(1.0, 0.58, 0.24))
	o.terminar(self, 40.0)
	o = obra(3)
	lampada(o, 3, Vector3(0, B + 1.0, -14.9), 0.9, 5.5, "", true, Color(1.0, 0.52, 0.20))
	o.terminar(self, 40.0)
	o = obra(1)
	lampada(o, 1, Vector3(0, B + 3.6, -8.0), 0.45, 5.0, "bulbo", true, Color(0.75, 1.0, 0.75))
	o.terminar(self, 40.0)
