extends Lugar
## Boné e Cia, na Avenida Beira-Mar: parede de bonés, duas araras de camisa, prateleira de camiseta
## dobrada, provador de cortina, espelho grande e o balcão com vitrine de óculos e corrente.
## O que se compra fica no boneco de quem está jogando (veja scripts/personagem/roupas.gd).

const CORES := [Color(0.11, 0.11, 0.13), Color(0.70, 0.15, 0.12), Color(0.17, 0.31, 0.62), Color(0.90, 0.89, 0.85), Color(0.18, 0.48, 0.25),
	Color(0.78, 0.69, 0.52), Color(0.93, 0.74, 0.18), Color(0.45, 0.22, 0.50), Color(0.88, 0.45, 0.16), Color(0.32, 0.33, 0.36)]

func montar() -> void:
	passos.append_array([_casca, _parede_de_bones, _araras, _prateleira, _provador, _balcao, _vitrines, _luz])

func _casca() -> void:
	var o := obra(0)
	var mad := o.foto("madeira", 1.3, Color(0.62, 0.44, 0.30), 0.75)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("madeira", 1.1, Color(0.78, 0.60, 0.44), 0.6), "teto": o.foto("teto", 3.0, Color(0.90, 0.90, 0.88)), "parede": o.foto("reboco", 2.6, Color(0.93, 0.92, 0.88)), "barra": 1.1, "mat_barra": o.foto("reboco", 2.6, Color(0.24, 0.31, 0.48)), "rodape": mad}, {"s": da_frente()})
	frente(o, 0, Color(0.24, 0.31, 0.48), o.cor(Color(0.13, 0.13, 0.15), 0.4))
	# faixa vermelha no alto das paredes, como a do toldo
	for q in [[Vector3(2 * w, 0.18, 0.02), Vector3(0, alto - 0.3, -d + 0.01)], [Vector3(0.02, 0.18, 2 * d), Vector3(-w + 0.01, alto - 0.3, 0)], [Vector3(0.02, 0.18, 2 * d), Vector3(w - 0.01, alto - 0.3, 0)]]:
		o.caixa(q[0], q[1], o.cor(Color(0.76, 0.23, 0.17), 0.6), false)
	o.terminar(self, 90.0)

func _bone_mini(o: ObraLugar, p: Vector3, giro: float, c: Color, aba: Color, e := 1.0) -> void:
	## Um boné de vitrine: copa de gomos, botão e aba para +z (girada por giro).
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * e), p)
	o.torno([[0.105, 0.0], [0.104, 0.03], [0.094, 0.06], [0.07, 0.088], [0.035, 0.103], [0.0, 0.107]], Vector3.ZERO, o.cor(c, 0.85), 14)
	o.torno([[0.012, 0.104], [0.01, 0.112], [0.0, 0.114]], Vector3.ZERO, o.cor(c.darkened(0.2), 0.8), 6)
	o.caixa(Vector3(0.17, 0.01, 0.11), Vector3(0, 0.006, 0.135), o.cor(aba, 0.8), false)
	o.caixa(Vector3(0.05, 0.035, 0.004), Vector3(0, 0.05, 0.103), o.cor(aba.lightened(0.5), 0.8), false)
	o.t = antes

func _parede_de_bones() -> void:
	## Painel perfurado no fundo com quatro andares de bonés, cada um num gancho.
	var o := obra(0)
	o.camada = 16
	var x0 := -w + 0.4
	var x1 := 1.0
	var painel := o.cor(Color(0.55, 0.42, 0.30), 0.8)
	o.caixa(Vector3(x1 - x0 + 0.2, 2.0, 0.03), Vector3((x0 + x1) / 2, 1.45, -d + 0.02), painel, false)
	for k in 30:  # furinhos do painel
		var x := x0 + (k % 15 + 0.5) * (x1 - x0) / 15
		o.face(Vector3(x, 0.52 + (k / 15) * 1.85, -d + 0.04), Vector3.BACK, 0.025, 0.025, o.cor(Color(0.20, 0.15, 0.10)))
	var n := 12
	for a in 5:
		var y := 0.6 + a * 0.38
		o.caixa(Vector3(x1 - x0, 0.025, 0.2), Vector3((x0 + x1) / 2, y, -d + 0.12), o.cor(Color(0.92, 0.92, 0.90), 0.4), false)
		for k in n:
			var x := x0 + (k + 0.5) * (x1 - x0) / n
			var c: Color = CORES[(k * 3 + a * 7) % CORES.size()]
			var aba: Color = c if (k + a) % 3 else CORES[(k + a + 4) % CORES.size()]
			_bone_mini(o, Vector3(x, y + 0.013, -d + 0.11), 0.0, c, aba)
		# etiqueta de preço na beira da prateleira
		for k in 4:
			o.face(Vector3(x0 + (k + 0.5) * (x1 - x0) / 4, y - 0.02, -d + 0.225), Vector3.BACK, 0.12, 0.035, o.cor(Color(0.98, 0.86, 0.22)))
		for k in n - 1:  # divisória de acrílico entre um boné e outro
			o.face(Vector3(x0 + (k + 1.0) * (x1 - x0) / n, y + 0.08, -d + 0.13), Vector3.RIGHT, 0.2, 0.14, ObraLugar.vidro())
	letra("BONÉS", Vector3((x0 + x1) / 2, 2.72, -d + 0.06), 0.34, 0.0, Color(0.76, 0.23, 0.17), 0, 6)
	for q in [[-2.4, "R$ 20 a 40"], [0.2, "aba reta • aba curva"]]:
		letra(q[1], Vector3(q[0] - 0.8, 2.5, -d + 0.06), 0.11, 0.0, Color(0.20, 0.22, 0.30), 0)
	# mesinha no meio com pilha de boné
	o.torno([[0.32, 0.0], [0.32, 0.03], [0.05, 0.06], [0.05, 0.7], [0.46, 0.71], [0.46, 0.75], [0.0, 0.75]], Vector3(0.6, 0, -2.3), o.foto("madeira", 0.8, Color(0.55, 0.38, 0.26), 0.6), 18)
	o.colisor(Vector3(0.9, 0.75, 0.9), Vector3(0.6, 0.375, -2.3))
	for k in 5:
		var a := TAU * k / 5
		for h in 3:
			_bone_mini(o, Vector3(0.6 + cos(a) * 0.25, 0.755 + h * 0.03, -2.3 + sin(a) * 0.25), -a + PI / 2, CORES[(k * 2 + 1) % CORES.size()], CORES[(k * 2 + 1) % CORES.size()].darkened(0.2))
	o.terminar(self, 45.0)

func _araras() -> void:
	## Duas araras de camisa no meio da loja, com cabide e camisa de cor sorteada.
	var o := obra(0)
	o.camada = 16
	var cromo := o.cor(Color(0.72, 0.73, 0.75), 0.3)
	for z: float in [-1.2, 1.5]:
		var xa := -w + 1.6
		var xb := -1.6
		o.tubo(Vector3(xa, 1.55, z), Vector3(xb, 1.55, z), 0.016, cromo, 8)
		for x: float in [xa, xb]:
			o.tubo(Vector3(x, 0.02, z), Vector3(x, 1.56, z), 0.02, cromo, 8)
			o.tubo(Vector3(x, 0.03, z - 0.3), Vector3(x, 0.03, z + 0.3), 0.018, cromo, 6)
			for s: float in [-0.3, 0.3]:
				o.cilindro(0.025, 0.025, 0.03, Vector3(x, 0.015, z + s), o.cor(Color(0.1, 0.1, 0.1)), 8)
		o.colisor(Vector3(xb - xa + 0.1, 1.2, 0.5), Vector3((xa + xb) / 2, 0.9, z))
		var n := 14
		for k in n:
			var x := xa + 0.15 + (xb - xa - 0.3) * k / (n - 1)
			var c: Color = CORES[acaso.randi() % CORES.size()]
			var comprida := acaso.randf() < 0.3
			var h := 0.72 if comprida else 0.58
			# cabide
			o.tubo(Vector3(x, 1.55, z), Vector3(x, 1.5, z), 0.006, cromo, 4)
			o.tubo(Vector3(x, 1.5, z - 0.2), Vector3(x, 1.47, z), 0.007, o.cor(Color(0.2, 0.15, 0.1)), 4)
			o.tubo(Vector3(x, 1.47, z), Vector3(x, 1.5, z + 0.2), 0.007, o.cor(Color(0.2, 0.15, 0.1)), 4)
			# a camisa: corpo e as mangas caídas
			o.caixa(Vector3(0.035, h, 0.44), Vector3(x, 1.47 - h / 2, z), o.cor(c, 0.95), false)
			for s: float in [-1.0, 1.0]:
				o.caixa(Vector3(0.03, 0.2, 0.1), Vector3(x, 1.38, z + s * 0.26), o.cor(c.darkened(0.08), 0.95), false, 0.0)
			o.caixa(Vector3(0.037, 0.05, 0.14), Vector3(x, 1.45, z), o.cor(c.darkened(0.25), 0.95), false)  # gola
		letra("CAMISAS" if z < 0.0 else "JAQUETAS", Vector3((xa + xb) / 2, 1.75, z), 0.13, 0.0, Color(0.95, 0.93, 0.88), 0, 6)
	o.terminar(self, 45.0)

func _prateleira() -> void:
	## Prateleira na parede da esquerda com camiseta dobrada em pilha.
	var o := obra(0)
	o.camada = 16
	var mad := o.foto("madeira", 1.0, Color(0.55, 0.38, 0.26), 0.7)
	var x := -w + 0.25
	o.caixa(Vector3(0.45, 2.2, 0.04), Vector3(x, 1.1, 3.9), mad)
	o.caixa(Vector3(0.45, 2.2, 0.04), Vector3(x, 1.1, -0.3), mad)
	for a in 5:
		var y := 0.1 + a * 0.5
		o.caixa(Vector3(0.45, 0.03, 4.2), Vector3(x, y, 1.8), mad, a == 0)
		if a == 4:
			continue
		for k in 6:
			var z := -0.0 + k * 0.66
			var c: Color = CORES[(k * 5 + a * 3) % CORES.size()]
			var pilha := 3 + (k + a) % 4
			for h in pilha:
				o.caixa(Vector3(0.36, 0.055, 0.32), Vector3(x + 0.01 * (h % 2), y + 0.045 + h * 0.058, z + 0.01 * ((h + 1) % 2)), o.cor(c.lerp(Color.WHITE, 0.08 * (h % 2)), 0.95), false)
	o.colisor(Vector3(0.45, 2.2, 4.2), Vector3(x, 1.1, 1.8))
	letra("CAMISETA\n3 POR 100", Vector3(-w + 0.03, 2.55, 1.8), 0.15, PI / 2, Color(0.24, 0.31, 0.48), 0)
	o.terminar(self, 45.0)

func _provador() -> void:
	## Duas cabines com cortina vermelha no canto do fundo, e o espelho grande na parede da direita.
	var o := obra(0)
	o.camada = 16
	var divisa := o.foto("reboco", 2.0, Color(0.86, 0.84, 0.80))
	var x0 := 3.2
	var fundo := 1.6
	var z1 := -d + fundo
	for x: float in [x0, (x0 + w) / 2]:
		o.caixa(Vector3(0.08, 2.3, fundo), Vector3(x, 1.15, -d + fundo / 2), divisa)
	var cromo := o.cor(Color(0.72, 0.73, 0.75), 0.3)
	o.tubo(Vector3(x0, 2.2, z1), Vector3(w, 2.2, z1), 0.014, cromo, 6)
	var pano := o.cor(Color(0.64, 0.13, 0.12), 0.95)
	var pano2 := o.cor(Color(0.52, 0.10, 0.10), 0.95)
	var meio := (x0 + w) / 2
	for cab in 2:
		var a := x0 + 0.05 if cab == 0 else meio + 0.05
		var b := meio - 0.05 if cab == 0 else w - 0.05
		# cortina puxada de um lado: pregas em zigue-zague
		var fim := lerpf(a, b, 0.55 if cab == 0 else 0.35)
		var n := 9
		for k in n:
			var xa := lerpf(a, fim, float(k) / n)
			var xb := lerpf(a, fim, float(k + 1) / n)
			var za := z1 + (0.05 if k % 2 else -0.05)
			var zb := z1 + (0.05 if (k + 1) % 2 else -0.05)
			o.quad(pano if k % 2 else pano2, Vector3(xa, 0.12, za), Vector3(xa, 2.18, za), Vector3(xb, 2.18, zb), Vector3(xb, 0.12, zb))
			o.quad(pano if k % 2 else pano2, Vector3(xb, 0.12, zb), Vector3(xb, 2.18, zb), Vector3(xa, 2.18, za), Vector3(xa, 0.12, za))
		o.caixa(Vector3(0.32, 0.45, 0.32), Vector3((a + b) / 2 + 0.15, 0.225, -d + 0.4), o.foto("madeira", 0.8, Color(0.55, 0.38, 0.26)))  # banquinho
		o.caixa(Vector3(0.5, 1.2, 0.02), Vector3((a + b) / 2, 1.4, -d + 0.02), o.cor(Color(0.72, 0.78, 0.82), 0.05), false)
		o.tubo(Vector3(b - 0.1, 1.7, -d + 0.02), Vector3(b - 0.1, 1.7, -d + 0.12), 0.01, cromo, 4)  # gancho
	letra("PROVADOR", Vector3((x0 + w) / 2, 2.45, z1 + 0.01), 0.16, 0.0, Color(0.95, 0.93, 0.88), 0, 6)
	# espelho de corpo inteiro na parede da direita, de moldura dourada
	var zm := 2.5
	o.caixa(Vector3(0.05, 2.0, 1.1), Vector3(w - 0.03, 1.15, zm), o.cor(Color(0.72, 0.56, 0.24), 0.35), false)
	o.face(Vector3(w - 0.06, 1.15, zm), Vector3.LEFT, 0.96, 1.86, o.cor(Color(0.52, 0.60, 0.66), 0.04))
	for q in [[0.25, 0.10], [0.0, 0.05]]:  # os reflexos riscados, de espelho de loja
		var a := Vector3(w - 0.065, 0.5, zm + 0.45 - q[0])
		var b := Vector3(w - 0.065, 1.9, zm - 0.45 - q[0])
		o.quad(o.cor(Color(0.82, 0.88, 0.92), 0.04), a, b, b + Vector3(0, 0, q[1]), a + Vector3(0, 0, q[1]))
	# puff na frente do espelho e o tapete redondo do meio da loja
	o.torno([[0.3, 0.0], [0.32, 0.05], [0.32, 0.38], [0.28, 0.43], [0.0, 0.44]], Vector3(w - 1.4, 0, zm), o.cor(Color(0.62, 0.14, 0.12), 0.9), 16)
	o.colisor(Vector3(0.6, 0.44, 0.6), Vector3(w - 1.4, 0.22, zm))
	o.torno([[1.6, 0.0], [1.6, 0.012], [0.0, 0.012]], Vector3(-0.4, 0, 0.2), o.cor(Color(0.24, 0.31, 0.48), 0.95), 28)
	o.torno([[1.35, 0.013], [1.35, 0.016], [0.0, 0.016]], Vector3(-0.4, 0, 0.2), o.cor(Color(0.76, 0.23, 0.17), 0.95), 28)
	o.torno([[1.15, 0.017], [1.15, 0.02], [0.0, 0.02]], Vector3(-0.4, 0, 0.2), o.cor(Color(0.24, 0.31, 0.48), 0.95), 28)
	# torre de óculos que gira, perto do balcão
	var tp := Vector3(1.9, 0, 2.4)
	o.cilindro(0.22, 0.24, 0.04, tp + Vector3(0, 0.02, 0), o.cor(Color(0.12, 0.12, 0.14), 0.5), 16)
	o.cilindro(0.025, 0.025, 1.7, tp + Vector3(0, 0.87, 0), o.cor(Color(0.72, 0.73, 0.75), 0.3), 8)
	o.caixa(Vector3(0.18, 1.2, 0.18), tp + Vector3(0, 1.1, 0), o.cor(Color(0.92, 0.92, 0.90), 0.5), false, PI / 4)
	o.colisor(Vector3(0.45, 1.8, 0.45), tp + Vector3(0, 0.9, 0))
	for lado in 4:
		var g := PI / 4 + lado * PI / 2
		var n := Vector3(sin(g), 0, cos(g))
		for k in 4:
			var p := tp + Vector3(0, 0.7 + k * 0.28, 0) + n * 0.135
			var u := n.cross(Vector3.UP)
			for s: float in [-1.0, 1.0]:
				o.face(p + u * s * 0.038, n, 0.065, 0.04, o.cor([Color(0.08, 0.09, 0.10), Color(0.40, 0.62, 0.74), Color(0.45, 0.25, 0.12)][(k + lado) % 3], 0.1))
			o.face(p - n * 0.002, n, 0.16, 0.012, o.cor(Color(0.05, 0.05, 0.05)))
	letra("ÓCULOS", tp + Vector3(0, 1.82, 0), 0.09, 0.0, Color(0.76, 0.23, 0.17), 0, 4)
	letra("ESPELHO GRÁTIS", Vector3(w - 0.07, 2.32, zm), 0.1, -PI / 2, Color(0.24, 0.31, 0.48), 0)
	o.terminar(self, 45.0)

func _balcao() -> void:
	## O balcão de frente para a porta, com vitrine de óculos e corrente, caixa e o rádio do vendedor.
	var o := obra(0)
	o.camada = 16
	var cx := 3.9
	var cz := 0.0
	o.balcao(Vector3(cx, 0, cz), 2.6, o.cor(Color(0.24, 0.31, 0.48), 0.6), o.foto("granilite", 1.0, Color(0.95, 0.94, 0.92), 0.3), 0.0, 1.0, 0.7)
	# a parte de vidro em cima, com óculos e corrente dentro
	var v := ObraLugar.vidro()
	var y := 1.02
	o.caixa(Vector3(1.3, 0.02, 0.5), Vector3(cx - 0.55, y + 0.01, cz), o.cor(Color(0.12, 0.12, 0.14), 0.7), false)
	o.face(Vector3(cx - 0.55, y + 0.13, cz + 0.25), Vector3.BACK, 1.3, 0.24, v)
	o.face(Vector3(cx - 0.55, y + 0.25, cz), Vector3.UP, 1.3, 0.5, v)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.02, 0.26, 0.5), Vector3(cx - 0.55 + s * 0.65, y + 0.13, cz), o.cor(Color(0.72, 0.73, 0.75), 0.3), false)
	for k in 4:  # óculos deitados
		var p := Vector3(cx - 1.05 + k * 0.24, y + 0.035, cz - 0.05)
		for s: float in [-1.0, 1.0]:
			o.cilindro(0.035, 0.035, 0.012, p + Vector3(s * 0.045, 0, 0), o.cor(Color(0.08, 0.10, 0.12) if k % 2 else Color(0.35, 0.60, 0.75), 0.1), 10)
		o.caixa(Vector3(0.03, 0.006, 0.006), p + Vector3(0, 0.004, 0), o.cor(Color(0.1, 0.1, 0.1)), false)
	var ouro := o.cor(Color(0.85, 0.66, 0.20), 0.3)
	for k in 3:  # correntes enroladas
		var p := Vector3(cx - 0.95 + k * 0.32, y + 0.025, cz + 0.13)
		o.torno([[0.06, 0.0], [0.065, 0.008], [0.06, 0.016], [0.045, 0.016], [0.045, 0.0]], p, ouro, 14)
	o.peca("CashRegister_01", Vector3(cx + 0.55, 1.02, cz - 0.05), PI, 0.7)
	o.peca("boombox", Vector3(cx + 1.05, 1.02, cz - 0.15), PI + 0.3, 0.6)
	o.peca("yellow_onion", Vector3(cx + 0.2, 1.02, cz + 0.15), 0.4, 1.0)  # a cebola da sorte do vendedor
	# vitrine de parede atrás do vendedor, com mais boné e óculos
	var mad := o.foto("madeira", 1.0, Color(0.55, 0.38, 0.26), 0.7)
	o.caixa(Vector3(0.4, 2.0, 2.0), Vector3(w - 0.2, 1.0, -2.2), mad)
	for a in 3:
		var yy := 0.9 + a * 0.45
		o.caixa(Vector3(0.36, 0.02, 1.9), Vector3(w - 0.38, yy, -2.2), o.cor(Color(0.92, 0.92, 0.90), 0.4), false)
		for k in 4:
			var z := -2.9 + k * 0.46
			if a == 1:
				for s: float in [-1.0, 1.0]:
					o.cilindro(0.035, 0.035, 0.012, Vector3(w - 0.45, yy + 0.05, z + s * 0.045), o.cor(Color(0.08, 0.10, 0.12), 0.1), 10)
			else:
				_bone_mini(o, Vector3(w - 0.42, yy + 0.012, z), -PI / 2, CORES[(k + a * 3) % CORES.size()], CORES[(k + a * 3 + 2) % CORES.size()])
	o.caixa(Vector3(0.02, 0.5, 1.6), Vector3(w - 0.02, 2.55, -2.2), o.cor(Color(0.98, 0.97, 0.93)), false)
	letra("ÓCULOS 45 • ESPELHADO 60\nCORRENTE 55 • COLETE 50\nJAQUETA 60", Vector3(w - 0.04, 2.55, -2.2), 0.085, -PI / 2, Color(0.14, 0.14, 0.18), 0)
	# cartaz da promoção na parede da frente, ao lado da porta
	o.caixa(Vector3(1.1, 0.75, 0.02), Vector3(-1.5, 1.85, d - 0.02), o.cor(Color(0.98, 0.86, 0.22)), false)
	letra("PROMOÇÃO\nLEVE 1\nPAGUE 1", Vector3(-1.5, 1.85, d - 0.04), 0.13, PI, Color(0.70, 0.15, 0.12), 0)
	o.peca("wall_clock", Vector3(1.4, 2.5, d - 0.04), PI, 1.3)
	o.terminar(self, 50.0)
	atendente("gente_5", Vector3(cx, 0, cz - 0.85), 0.0)
	ponto(Vector3(cx, 0.95, cz + 0.6), 2.4, func(q): return "falar com o vendedor" if to_local(q.global_position).z > cz + 0.3 else "", func(q): inter.servicos.abrir(q, self, "bone"))

func _vitrines() -> void:
	## Atrás de cada vidro da frente, um busto de isopor de boné e um manequim de colete.
	var o := obra(0)
	o.camada = 16
	var z := d - 0.75
	for v in dados.vaos:
		if v[4] != "vidro":
			continue
		var x: float = v[0]
		o.caixa(Vector3(v[1] - 0.3, 0.5, 0.7), Vector3(x, 0.25, z + 0.15), o.cor(Color(0.92, 0.92, 0.90), 0.5))
		for s: float in [-1.0, 1.0]:
			var p := Vector3(x + s * (v[1] / 4), 0.5, z + 0.15)
			var c: Color = CORES[int(x + s * 3 + 10) % CORES.size()]
			if s < 0.0:  # cabeça de isopor com boné
				o.cilindro(0.05, 0.07, 0.35, p + Vector3(0, 0.175, 0), o.cor(Color(0.95, 0.95, 0.93)), 10)
				o.torno([[0.0, 0.0], [0.09, 0.02], [0.13, 0.1], [0.135, 0.18], [0.12, 0.27], [0.08, 0.32], [0.0, 0.34]], p + Vector3(0, 0.34, 0), o.cor(Color(0.95, 0.95, 0.93)), 14)
				_bone_mini(o, p + Vector3(0, 0.56, 0.0), PI, c, c.darkened(0.3), 1.35)
			else:  # meio manequim de colete
				o.cilindro(0.02, 0.02, 0.4, p + Vector3(0, 0.2, 0), o.cor(Color(0.2, 0.2, 0.2)), 6)
				o.torno([[0.13, 0.0], [0.16, 0.15], [0.19, 0.38], [0.22, 0.48], [0.08, 0.56], [0.05, 0.62], [0.0, 0.63]], p + Vector3(0, 0.4, 0), o.cor(Color(0.93, 0.92, 0.88)), 16)
				o.torno([[0.145, 0.02], [0.17, 0.15], [0.2, 0.38], [0.23, 0.47]], p + Vector3(0, 0.4, 0), o.cor(Color(0.24, 0.36, 0.55), 0.95), 16, 0.0)
		letra("NOVIDADE", Vector3(x, 0.38, z + 0.51), 0.09, PI, Color(0.76, 0.23, 0.17), 0)
	o.terminar(self, 45.0)

func _luz() -> void:
	var o := obra(0)
	for q in [[-3.2, -2.2], [-3.2, 2.0], [2.6, -2.2], [2.6, 2.0]]:
		lampada(o, 0, Vector3(q[0], alto, q[1]), 1.7, 8.0, "tubo", false, Color(1.0, 0.96, 0.90), PI / 2)
	o.peca("ceiling_fan", Vector3(0.3, alto - 0.02, 0.4), 0.0, 0.9)
	o.terminar(self, 55.0)
