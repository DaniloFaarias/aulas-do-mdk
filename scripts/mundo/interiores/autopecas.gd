extends Lugar
## Autopeças Laje Turbo: prateleira de aço até o forro com caixa de peça, parede de escapamento, pneu
## empilhado perto da porta de enrolar, bateria, óleo e o balcão com a vitrine do nitro. O que se compra
## (nitro, pneu reforçado, suspensão) vale em qualquer carro que a turma dirigir: veja Carro.peca().

const DEITADO := Vector3(PI / 2, 0, 0)  ## o pneu vem em pé; assim fica deitado na pilha
const CAIXAS := [Color(0.82, 0.16, 0.12), Color(0.12, 0.30, 0.62), Color(0.92, 0.72, 0.12), Color(0.18, 0.50, 0.26), Color(0.90, 0.90, 0.86), Color(0.10, 0.10, 0.11), Color(0.88, 0.42, 0.10)]

func montar() -> void:
	passos.append_array([_casca, _estantes, _escapamentos, _pneus, _balcao, _miudezas, _cartazes, _luz])

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("garagem", 2.2, Color(0.62, 0.62, 0.60), 0.8), "teto": o.foto("teto", 3.0, Color(0.78, 0.78, 0.76)), "parede": o.foto("reboco", 2.6, Color(0.88, 0.88, 0.84)), "barra": 1.1, "mat_barra": o.foto("azulejo_sujo", 0.8, Color(0.75, 0.80, 0.82), 0.4), "rodape": o.cor(Color(0.14, 0.14, 0.15), 0.5)}, {"s": da_frente()})
	frente(o, 0, Color(0.70, 0.14, 0.10), o.cor(Color(0.16, 0.16, 0.17), 0.4))
	# faixa amarela no chão marcando onde encosta o carro, atrás da porta de enrolar
	var faixa := o.cor(Color(0.92, 0.74, 0.10), 0.7)
	for x: float in [2.0, 7.2]:
		o.caixa(Vector3(0.12, 0.006, 4.0), Vector3(x, 0.004, d - 2.2), faixa, false)
	o.caixa(Vector3(5.3, 0.006, 0.12), Vector3(4.6, 0.004, d - 4.2), faixa, false)
	# mancha de óleo, que toda autopeças tem
	o.face(Vector3(4.2, 0.008, d - 2.6), Vector3.UP, 1.4, 0.9, o.cor(Color(0.08, 0.08, 0.09, 1.0), 0.2))
	o.terminar(self, 90.0)

func _estante(o: ObraLugar, p: Vector3, comp: float, giro: float, andares: int, alto_: float) -> void:
	## Estante de aço de cantoneira furada, cheia de caixa de peça, filtro e lata de óleo.
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro), p)
	var aco := o.cor(Color(0.30, 0.42, 0.58), 0.45)
	var prat := o.cor(Color(0.62, 0.64, 0.66), 0.5)
	var fundo := 0.55
	for x: float in [-comp / 2, comp / 2]:
		for z: float in [-fundo / 2, fundo / 2]:
			o.caixa(Vector3(0.05, alto_, 0.05), Vector3(x, alto_ / 2, z), aco, false)
	o.colisor(Vector3(comp, alto_, fundo), Vector3(0, alto_ / 2, 0))
	for a in andares:
		var y := 0.12 + a * (alto_ - 0.2) / andares
		o.caixa(Vector3(comp, 0.03, fundo), Vector3(0, y, 0), prat, false)
		o.caixa(Vector3(comp, 0.05, 0.02), Vector3(0, y - 0.01, fundo / 2), aco, false)
		var x := -comp / 2 + 0.08
		while x < comp / 2 - 0.25:
			var tipo := acaso.randi() % 4
			var c: Color = CAIXAS[acaso.randi() % CAIXAS.size()]
			match tipo:
				0, 1:  # caixa de peça, em pilha
					var s := Vector3(acaso.randf_range(0.22, 0.42), acaso.randf_range(0.14, 0.28), acaso.randf_range(0.24, 0.42))
					var n := acaso.randi_range(1, 2)
					for k in n:
						o.caixa(s, Vector3(x + s.x / 2, y + 0.015 + s.y * (k + 0.5), -0.02), o.cor(c, 0.75), false)
						o.face(Vector3(x + s.x / 2, y + 0.015 + s.y * (k + 0.5), -0.02 + s.z / 2 + 0.003), Vector3.BACK, s.x * 0.7, s.y * 0.35, o.cor(c.lerp(Color(1, 1, 1), 0.8), 0.7))
					x += s.x + 0.04
				2:  # filtro de óleo: latinha redonda em fila
					for k in 3:
						o.torno([[0.05, 0.0], [0.05, 0.12], [0.03, 0.125], [0.0, 0.125]], Vector3(x + 0.055 + k * 0.11, y + 0.015, 0.1), o.cor(c, 0.35), 10)
						o.torno([[0.051, 0.03], [0.051, 0.09]], Vector3(x + 0.055 + k * 0.11, y + 0.015, 0.1), o.cor(Color(0.95, 0.95, 0.92), 0.4), 10)
					x += 0.36
				3:  # galão de óleo de um litro
					for k in 4:
						var q := Vector3(x + 0.05 + k * 0.1, y + 0.015, 0.08)
						o.caixa(Vector3(0.085, 0.2, 0.06), q + Vector3(0, 0.1, 0), o.cor(c, 0.3), false)
						o.torno([[0.016, 0.0], [0.016, 0.03]], q + Vector3(0.02, 0.2, 0), o.cor(Color(0.1, 0.1, 0.1)), 6)
						o.face(q + Vector3(0, 0.09, 0.031), Vector3.BACK, 0.07, 0.08, o.cor(Color(0.96, 0.94, 0.88), 0.6))
					x += 0.44
	o.t = antes

func _estantes() -> void:
	## Duas estantes altas no fundo e uma corrida no meio da loja, de costas para o balcão.
	var o := obra(0)
	o.camada = 16
	_estante(o, Vector3(3.2, 0, -d + 0.35), 4.8, 0.0, 5, 2.9)
	_estante(o, Vector3(7.7, 0, -d + 0.35), 3.6, 0.0, 5, 2.9)
	_estante(o, Vector3(1.6, 0, -1.2), 4.2, 0.0, 4, 1.9)
	_estante(o, Vector3(1.6, 0, -0.6), 4.2, PI, 4, 1.9)
	o.terminar(self, 55.0)

func _escapamentos() -> void:
	## Parede da esquerda: painel de chapa furada com silencioso deitado em gancho e ponteira cromada.
	var o := obra(0)
	o.camada = 16
	var x0 := -w + 0.06
	var cromo := o.cor(Color(0.80, 0.82, 0.84), 0.12)
	var preto := o.cor(Color(0.16, 0.16, 0.17), 0.55)
	var ferrugem := o.foto("ferrugem", 0.6, Color(0.8, 0.6, 0.5), 0.8)
	o.caixa(Vector3(0.03, 1.5, 6.4), Vector3(x0 + 0.015, 2.05, 0.2), o.cor(Color(0.36, 0.38, 0.40), 0.6), false)
	for k in 64:  # os furos da chapa, em fileiras
		o.face(Vector3(x0 + 0.032, 1.42 + (k / 16) * 0.42, -2.8 + (k % 16) * 0.4), Vector3.RIGHT, 0.03, 0.03, o.cor(Color(0.08, 0.08, 0.09)))
	for k in 6:
		var z := -2.5 + k * 1.05
		for a in 2:
			var y := 2.45 - a * 0.7
			var r := 0.1 + ((k + a) % 3) * 0.025
			for s_: float in [-0.25, 0.25]:  # os dois ganchos
				o.tubo(Vector3(x0, y + r + 0.06, z + s_), Vector3(x0 + 0.2, y + r + 0.06, z + s_), 0.01, preto, 4)
			# silencioso deitado ao comprido, com o cano entrando de um lado e a ponteira saindo do outro
			o.tubo(Vector3(x0 + 0.2, y, z - 0.34), Vector3(x0 + 0.2, y, z + 0.34), r, ferrugem if (k + a) % 4 == 1 else preto, 12)
			o.tubo(Vector3(x0 + 0.2, y, z - 0.34), Vector3(x0 + 0.2, y, z - 0.5), 0.026, preto, 8)
			o.tubo(Vector3(x0 + 0.2, y, z + 0.34), Vector3(x0 + 0.2, y - 0.02, z + 0.48), 0.034, cromo, 10)
	# ponteiras cromadas numa grade, embaixo
	for k in 8:
		o.tubo(Vector3(x0 + 0.03, 1.0 + (k / 4) * 0.2, 3.3 + (k % 4) * 0.3), Vector3(x0 + 0.32, 1.0 + (k / 4) * 0.2, 3.3 + (k % 4) * 0.3), 0.045, cromo, 10)
	# um escapamento inteiro, deitado no chão
	o.tubo(Vector3(-w + 0.5, 0.08, -4.6), Vector3(-w + 0.5, 0.08, -1.8), 0.03, preto, 6)
	o.tubo(Vector3(-w + 0.5, 0.11, -3.6), Vector3(-w + 0.5, 0.11, -2.8), 0.11, preto, 10)
	o.terminar(self, 50.0)
	letra("ESCAPAMENTO  ·  INSTALAÇÃO NA HORA", Vector3(x0 + 0.05, 3.0, 0.2), 0.2, PI / 2, Color(0.96, 0.82, 0.24), 0, 6)

func _pneus() -> void:
	## Pilha de pneu novo perto da porta de enrolar e a arara de pneu em pé na parede da direita.
	var o := obra(0)
	o.camada = 16
	for t_ in [[w - 0.6, 3.6, 6], [w - 0.6, 2.8, 5], [w - 1.4, 3.6, 4], [w - 0.6, 1.6, 6]]:
		for k in t_[2]:
			o.peca("old_tyre", Vector3(t_[0] + acaso.randf_range(-0.03, 0.03), 0.085 + k * 0.168, t_[1] + acaso.randf_range(-0.03, 0.03)), acaso.randf() * TAU, 1.0, false, DEITADO)
		o.colisor(Vector3(0.72, t_[2] * 0.18, 0.72), Vector3(t_[0], t_[2] * 0.09, t_[1]))
		# etiqueta de preço pendurada no de cima
		o.face(Vector3(t_[0], t_[2] * 0.168 - 0.05, t_[1] + 0.37), Vector3.BACK, 0.18, 0.1, o.cor(Color(0.98, 0.86, 0.20), 0.6))
	for t_ in [[-3.4, 4.6, 5], [-4.2, 5.1, 3], [-3.6, 5.5, 4]]:  # exposição perto da vitrine
		for k in t_[2]:
			o.peca("old_tyre", Vector3(t_[0], 0.085 + k * 0.168, t_[1]), acaso.randf() * TAU, 1.0, false, DEITADO)
		o.colisor(Vector3(0.72, t_[2] * 0.18, 0.72), Vector3(t_[0], t_[2] * 0.09, t_[1]))
	o.caixa(Vector3(0.5, 0.35, 0.02), Vector3(-3.4, 1.15, 5.0), o.cor(Color(0.98, 0.86, 0.20), 0.6), false)
	# arara: dois tubos e os pneus em pé, um encostado no outro
	var aco := o.cor(Color(0.22, 0.22, 0.24), 0.4)
	for y: float in [0.5, 1.7]:
		o.tubo(Vector3(w - 0.5, y, -5.5), Vector3(w - 0.5, y, -1.9), 0.025, aco, 6)
	for y: float in [0.0, 1.2]:
		for k in 13:  # o pneu do Poly Haven já vem em pé, com o furo para z
			o.peca("old_tyre", Vector3(w - 0.45, y + 0.33, -5.3 + k * 0.26), 0.0, 1.0, false, Vector3(0.12, 0, 0))
	o.colisor(Vector3(0.8, 2.4, 3.6), Vector3(w - 0.45, 1.2, -3.75))
	o.terminar(self, 50.0)
	letra("PNEU REFORÇADO\nAGUENTA RAMPA", Vector3(w - 0.06, 2.8, -3.75), 0.22, -PI / 2, Color(0.96, 0.96, 0.92), 0, 6)
	letra("R$ 220", Vector3(-3.4, 1.15, 5.015), 0.11, 0.0, Color(0.12, 0.12, 0.13), 0)

func _balcao() -> void:
	## Balcão com tampo de fórmica, caixa registradora, catálogo de peça e, atrás, a vitrine do nitro.
	var o := obra(0)
	o.camada = 16
	var corpo := o.cor(Color(0.66, 0.13, 0.10), 0.5)
	var tampo := o.foto("granilite", 1.0, Color(0.78, 0.78, 0.76), 0.35)
	o.balcao(Vector3(-4.4, 0, -3.6), 4.0, corpo, tampo, 0.0, 1.05, 0.7, o.cor(Color(0.85, 0.85, 0.82), 0.3))
	o.peca("CashRegister_01", Vector3(-5.6, 1.07, -3.65), PI, 0.72)
	# catálogo aberto e uma vela de ignição de amostra
	o.caixa(Vector3(0.42, 0.03, 0.3), Vector3(-4.2, 1.095, -3.5), o.cor(Color(0.95, 0.93, 0.86), 0.7), false, 0.2)
	o.caixa(Vector3(0.01, 0.031, 0.3), Vector3(-4.2, 1.096, -3.5), o.cor(Color(0.3, 0.3, 0.3)), false, 0.2)
	o.tubo(Vector3(-3.5, 1.09, -3.4), Vector3(-3.38, 1.09, -3.5), 0.012, o.cor(Color(0.9, 0.9, 0.9), 0.3), 6)
	# vitrine do nitro na parede de trás do balcão: garrafas azuis com luz por baixo
	var zf := -d + 0.3
	var mad := o.cor(Color(0.12, 0.12, 0.13), 0.4)
	o.caixa(Vector3(2.6, 2.1, 0.04), Vector3(-4.4, 1.05, zf - 0.23), o.cor(Color(0.08, 0.14, 0.30), 0.5), false)  # fundo azul
	for x: float in [-5.68, -3.12]:
		o.caixa(Vector3(0.04, 2.1, 0.5), Vector3(x, 1.05, zf), mad, false)
	o.caixa(Vector3(2.6, 0.12, 0.5), Vector3(-4.4, 2.1, zf), mad, false)
	o.caixa(Vector3(2.6, 0.4, 0.5), Vector3(-4.4, 0.2, zf), mad, false)
	o.colisor(Vector3(2.6, 2.1, 0.5), Vector3(-4.4, 1.05, zf))
	for a in 3:
		var y := 0.55 + a * 0.55
		o.caixa(Vector3(2.4, 0.02, 0.42), Vector3(-4.4, y, zf + 0.02), o.cor(Color(0.85, 0.9, 0.95), 0.1), false)
		o.caixa(Vector3(2.4, 0.015, 0.02), Vector3(-4.4, y + 0.01, zf + 0.22), ObraLugar.brilho(Color(0.35, 0.6, 1.0)), false)
		for k in 7:
			var q := Vector3(-5.45 + k * 0.35, y + 0.012, zf + 0.04)
			o.torno([[0.065, 0.0], [0.065, 0.32], [0.035, 0.40], [0.018, 0.42], [0.018, 0.46], [0.0, 0.46]], q, o.cor(Color(0.12, 0.32, 0.82), 0.15), 12)
			o.torno([[0.066, 0.1], [0.066, 0.2]], q, o.cor(Color(0.95, 0.95, 0.95), 0.4), 12)
			o.torno([[0.022, 0.46], [0.022, 0.5], [0.0, 0.5]], q, o.cor(Color(0.8, 0.8, 0.82), 0.15), 8)
	o.face(Vector3(-4.4, 1.05, zf + 0.252), Vector3.BACK, 2.44, 1.7, ObraLugar.vidro())
	o.terminar(self, 50.0)
	letra("NITRO", Vector3(-4.4, 2.3, zf + 0.26), 0.36, 0.0, Color(0.40, 0.70, 1.0), -1, 10)
	atendente("gente_6", Vector3(-4.4, 0, -4.5), 0.0)
	ponto(Vector3(-4.4, 0.95, -2.9), 2.4, func(q): return "falar com o balconista" if to_local(q.global_position).z > -3.5 else "", func(q): inter.servicos.abrir(q, self, "autopecas"))

func _miudezas() -> void:
	## Bateria em pilha, tambor de óleo, carrinho de mão, motor velho no palete e o banco de espera.
	var o := obra(0)
	o.camada = 16
	for k in 6:  # baterias
		var q := Vector3(-1.2 + (k % 3) * 0.34, 0.11 + (k / 3) * 0.22, -d + 0.5)
		o.caixa(Vector3(0.3, 0.2, 0.18), q, o.cor(Color(0.10, 0.10, 0.11), 0.5), false)
		o.caixa(Vector3(0.3, 0.04, 0.18), q + Vector3(0, 0.1, 0), o.cor(Color(0.85, 0.15, 0.12), 0.5), false)
		for s: float in [-0.09, 0.09]:
			o.torno([[0.018, 0.0], [0.014, 0.03]], q + Vector3(s, 0.12, 0), o.cor(Color(0.7, 0.62, 0.35), 0.3), 6)
	o.colisor(Vector3(1.1, 0.45, 0.3), Vector3(-0.86, 0.22, -d + 0.5))
	o.peca("barrel_03", Vector3(w - 0.6, 0, -1.0), 0.4, 1.0, true)
	o.peca("metal_jerrycan_green", Vector3(w - 1.3, 0, -0.9), 1.2, 1.1)
	o.peca("hand_truck", Vector3(w - 1.2, 0, 0.6), -PI / 2, 1.0)
	o.peca("metal_tool_chest", Vector3(-w + 0.5, 0, 5.2), PI / 2, 1.0, true)
	# motor de fusca no palete, com as velas para fora
	var pal := o.foto("madeira", 1.0, Color(0.72, 0.58, 0.40))
	o.caixa(Vector3(1.1, 0.14, 0.9), Vector3(-1.4, 0.07, 2.4), pal, true)
	var bloco := o.cor(Color(0.42, 0.44, 0.45), 0.35)
	o.caixa(Vector3(0.6, 0.42, 0.55), Vector3(-1.4, 0.35, 2.4), bloco, true)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.18, 0.3, 0.5), Vector3(-1.4 + s * 0.38, 0.38, 2.4), bloco, false)
		for k in 2:
			o.tubo(Vector3(-1.4 + s * 0.47, 0.42, 2.27 + k * 0.26), Vector3(-1.4 + s * 0.56, 0.42, 2.27 + k * 0.26), 0.014, o.cor(Color(0.9, 0.9, 0.88)), 6)
	o.torno([[0.16, 0.0], [0.16, 0.08], [0.0, 0.08]], Vector3(-1.4, 0.56, 2.4), o.cor(Color(0.22, 0.22, 0.24), 0.4), 14)
	o.placa("preco", Vector3(-1.4, 0.55, 2.68), Vector3.BACK, 0.3)
	# banco de espera e o bebedouro
	for k in 3:
		o.peca("plastic_monobloc_chair_01", Vector3(-7.2 + k * 0.7, 0, 3.4), PI, 1.0, true)
	o.caixa(Vector3(0.35, 1.0, 0.35), Vector3(-8.9, 0.5, 1.2), o.cor(Color(0.86, 0.86, 0.84), 0.35), true)
	o.torno([[0.13, 0.0], [0.13, 0.32], [0.08, 0.38], [0.0, 0.38]], Vector3(-8.9, 1.0, 1.2), o.cor(Color(0.55, 0.75, 0.9), 0.1), 12)
	o.terminar(self, 45.0)

func _cartaz(o: ObraLugar, p: Vector3, tam: Vector2, giro: float, fundo: Color, faixa: Color, titulo: String, corpo: String, cor_titulo: Color, cor_corpo: Color) -> void:
	## Cartaz impresso, de papel: margem branca, faixa de cor, fita nos cantos e as letras sem brilho.
	var b := Basis(Vector3.UP, giro)
	var n := b * Vector3.BACK
	o.face(p, n, tam.x, tam.y, o.cor(Color(0.93, 0.92, 0.88), 0.9))
	o.face(p + n * 0.002, n, tam.x - 0.06, tam.y - 0.06, o.cor(fundo, 0.9))
	o.face(p + n * 0.004 + Vector3(0, tam.y * 0.28, 0), n, tam.x - 0.06, tam.y * 0.28, o.cor(faixa, 0.9))
	for s: float in [-1.0, 1.0]:  # durex amarelado nos cantos de cima
		o.face(p + n * 0.006 + b * Vector3(s * (tam.x / 2 - 0.03), tam.y / 2 - 0.02, 0), n, 0.1, 0.035, o.cor(Color(0.92, 0.86, 0.62), 0.3))
	letra(titulo, p + n * 0.008 + Vector3(0, tam.y * 0.28, 0), tam.y * 0.13, giro, cor_titulo, 0, 0)
	letra(corpo, p + n * 0.008 - Vector3(0, tam.y * 0.14, 0), tam.y * 0.075, giro, cor_corpo, 0, 0)

func _cartazes() -> void:
	## Tabela de preço de quadro branco, cartaz do nitro e o de óleo, com letra de gráfica e não de neon.
	var o := obra(0)
	# quadro branco com preço escrito à mão, atrás do balcão, do lado da vitrine
	var zf := -d + 0.02
	o.caixa(Vector3(1.9, 1.2, 0.03), Vector3(-1.9, 1.75, zf + 0.015), o.cor(Color(0.55, 0.55, 0.56), 0.3), false)
	o.face(Vector3(-1.9, 1.75, zf + 0.032), Vector3.BACK, 1.8, 1.1, o.cor(Color(0.96, 0.96, 0.95), 0.25))
	letra("TABELA DA SEMANA\n\nNITRO (3)........R$ 60\nPNEU REFORÇADO...R$ 220\nSUSPENSÃO........R$ 160\n\nFIADO: NÃO", Vector3(-1.9, 1.75, zf + 0.036), 0.085, 0.0, Color(0.10, 0.18, 0.55), 0)
	_cartaz(o, Vector3(-7.6, 1.85, zf + 0.01), Vector2(1.0, 1.4), 0.0, Color(0.06, 0.08, 0.16), Color(0.15, 0.40, 0.90), "NITRO", "3 SEGUNDOS\nDE CORAGEM\n\nUSE COM JUÍZO\n(OU NÃO)", Color(1, 1, 1), Color(0.75, 0.85, 1.0))
	_cartaz(o, Vector3(6.0, 2.95, zf + 0.01), Vector2(1.5, 0.7), 0.0, Color(0.95, 0.80, 0.12), Color(0.12, 0.12, 0.13), "ÓLEO LAJEMAX", "TROCA GRÁTIS NA COMPRA DE 4", Color(0.98, 0.82, 0.12), Color(0.12, 0.12, 0.13))
	_cartaz(o, Vector3(w - 0.02, 1.7, 1.6), Vector2(0.8, 1.1), -PI / 2, Color(0.90, 0.90, 0.86), Color(0.70, 0.14, 0.10), "SUSPENSÃO", "REBAIXA E\nNÃO CAPOTA\n\nPERGUNTE\nNO BALCÃO", Color(1, 1, 1), Color(0.15, 0.15, 0.16))
	# relógio de parede de marca de vela
	o.torno([[0.2, 0.0], [0.2, 0.04], [0.0, 0.04]], Vector3(-w + 0.02, 2.75, -4.2), o.cor(Color(0.92, 0.92, 0.9), 0.3), 18)
	o.terminar(self, 40.0)
	letra("AUTOPEÇAS LAJE TURBO", Vector3(3.0, 3.25, -d + 0.06), 0.26, 0.0, Color(0.95, 0.28, 0.18), -1, 10)

func _luz() -> void:
	var o := obra(0)
	for q in [[-5.0, -1.5], [0.5, -1.5], [5.5, -1.5], [-5.0, 3.5], [0.5, 3.5], [5.5, 3.5]]:
		lampada(o, 0, Vector3(q[0], alto, q[1]), 1.7, 8.5, "tubo", q[0] == 5.5 and q[1] > 0.0, Color(0.93, 0.96, 1.0), PI / 2)
	o.terminar(self, 55.0)
