extends Lugar
## Mercado do Centro: quatro corredores de gôndola, hortifrúti na entrada, frios no fundo e dois caixas.

const CORES := [Color(0.74, 0.14, 0.10), Color(0.13, 0.32, 0.58), Color(0.86, 0.64, 0.14), Color(0.16, 0.46, 0.24), Color(0.58, 0.40, 0.24), Color(0.84, 0.82, 0.74), Color(0.52, 0.18, 0.42), Color(0.90, 0.46, 0.14), Color(0.20, 0.52, 0.56)]

func montar() -> void:
	passos.append_array([_casca, _gondolas.bind(0), _gondolas.bind(1), _feira, _frios, _caixas, _luz, _cartazes, _chao, _miudeza])

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("ceramica", 2.2, Color(0.96, 0.94, 0.88), 0.35), "teto": o.foto("teto", 3.0, Color(0.95, 0.95, 0.92)), "parede": o.foto("reboco", 2.6, Color(1.0, 0.97, 0.86)), "barra": 1.1, "mat_barra": o.foto("reboco", 2.6, Color(0.30, 0.52, 0.36)), "rodape": o.cor(Color(0.72, 0.20, 0.14), 0.5)}, {"s": da_frente()})
	frente(o, 0, Color(0.72, 0.72, 0.70), o.cor(Color(0.78, 0.78, 0.76), 0.4))
	o.terminar(self, 100.0)

func _gondolas(parte: int) -> void:
	var o := obra(0)
	for k in 4:
		if k % 2 == parte:
			o.gondola(Vector3(-5.0 + k * 2.75, 0, -1.6), 6.4, PI / 2, acaso, CORES)
	for k in 4 if parte == 0 else 0:  # placa de corredor
		var x := -6.4 + k * 2.75
		var t_: String = ["ENLATADO", "LIMPEZA E SUSTO", "BISCOITO", "O QUE SOBROU"][k]
		o.caixa(Vector3(1.9, 0.36, 0.04), Vector3(x, 2.75, 1.5), o.cor(Color(0.18, 0.42, 0.28), 0.5), false)
		for s: float in [-0.8, 0.8]:
			o.tubo(Vector3(x + s, 2.9, 1.5), Vector3(x + s, alto, 1.5), 0.008, o.cor(Color(0.4, 0.4, 0.4)), 4)
		letra(t_, Vector3(x, 2.75, 1.525), 0.16, 0.0, Color(0.98, 0.95, 0.85), 0)
		letra(t_, Vector3(x, 2.75, 1.475), 0.16, PI, Color(0.98, 0.95, 0.85), 0)
	o.terminar(self, 55.0)

func _feira() -> void:
	## Banca de madeira com caixote: cebola em destaque, quase vazia.
	var o := obra(0)
	o.camada = 16
	var mad := o.foto("madeira", 1.0, Color(0.85, 0.66, 0.46))
	var p := Vector3(-6.4, 0, 4.6)
	o.caixa(Vector3(4.2, 0.62, 1.3), p + Vector3(0, 0.31, 0), mad)
	for k in 5:
		var x := p.x - 1.64 + k * 0.82
		for z in 2:
			var q := Vector3(x, 0.66 + z * 0.12, p.z + 0.32 - z * 0.62)
			o.caixa(Vector3(0.78, 0.03, 0.58), q, mad, false)
			for s: float in [-1.0, 1.0]:
				o.caixa(Vector3(0.78, 0.15, 0.025), q + Vector3(0, 0.07, s * 0.29), mad, false)
				o.caixa(Vector3(0.025, 0.15, 0.58), q + Vector3(s * 0.385, 0.07, 0), mad, false)
			var tipo := (k + z * 2) % 5
			if tipo == 0:  # a caixa da cebola: três sobraram
				for i in 3:
					o.peca("yellow_onion", q + Vector3(-0.2 + i * 0.17, 0.02, 0.1 * (i % 2)), i * 1.3, 1.1)
				continue
			for i in 15:
				var e := q + Vector3(-0.29 + (i % 5) * 0.145, 0.055 + 0.05 * (i % 2), -0.18 + (i / 5) * 0.18)
				if tipo == 1:
					o.peca("lemon", e - Vector3(0, 0.04, 0), i * 1.1, 1.25)
				else:
					var c: Color = [Color(0.72, 0.12, 0.08), Color(0.48, 0.62, 0.18), Color(0.88, 0.50, 0.12)][tipo - 2]
					o.torno([[0.0, -0.05], [0.045, -0.035], [0.062, 0.0], [0.05, 0.035], [0.012, 0.042], [0.0, 0.03]], e, o.cor(c.lightened(acaso.randf() * 0.12), 0.4), 9)
	letra("CEBOLA\nacabou de acabar", p + Vector3(-1.64, 1.18, 0.62), 0.12, 0.0, Color(0.62, 0.10, 0.08), 0)
	for k in 3:
		o.peca("plastic_crate_02", Vector3(-8.9, 0.0 + k * 0.29, 2.2), 0.1 * k, 1.0)
	o.peca("hand_truck", Vector3(-8.7, 0, 0.9), 2.2)
	o.terminar(self, 45.0)

func _frios() -> void:
	var o := obra(0)
	for k in 5:
		_freezer(o, Vector3(-6.6 + k * 2.4, 0, -d + 0.45))
	o.peca("cardboard_box_01", Vector3(7.9, 0, -6.2), 0.3, 1.0, true)
	o.peca("cardboard_box_01", Vector3(7.9, 0, -5.3), 1.2, 1.0, true)
	o.peca("WetFloorSign_01", Vector3(-8.1, 0, -2.2), 0.6)
	letra("FRIOS E ARREPIOS", Vector3(-1.8, 2.75, -d + 0.05), 0.42, 0.0, Color(0.16, 0.36, 0.56), 0)
	o.terminar(self, 55.0)

func _freezer(o: ObraLugar, p: Vector3) -> void:
	## Geladeira de parede com porta de vidro, acesa por dentro.
	var b := o.cor(Color(0.90, 0.91, 0.90), 0.35)
	o.colisor(Vector3(2.3, 2.1, 0.85), p + Vector3(0, 1.05, 0))
	o.caixa(Vector3(2.34, 0.28, 0.85), p + Vector3(0, 0.14, 0), b, false)
	o.caixa(Vector3(2.34, 0.24, 0.85), p + Vector3(0, 2.0, 0), b, false)
	o.caixa(Vector3(2.3, 1.7, 0.04), p + Vector3(0, 1.0, -0.38), ObraLugar.brilho(Color(0.62, 0.76, 0.84)), false)  # fundo aceso da geladeira
	for s: float in [-1.15, 0.0, 1.15]:
		o.caixa(Vector3(0.06, 1.62, 0.8), p + Vector3(s, 1.08, 0), b, false)
	for a in 4:
		o.caixa(Vector3(2.2, 0.025, 0.62), p + Vector3(0, 0.34 + a * 0.4, -0.05), b, false)
		var x := -1.06
		while x < 1.0:
			var c: Color = CORES[acaso.randi() % CORES.size()]
			var l := acaso.randf_range(0.1, 0.22)
			if absf(x + l / 2) > 0.1 + l / 2:
				o._embalagem(p + Vector3(x + l / 2, 0.355 + a * 0.4 + 0.13, 0.08), Vector3(l - 0.02, acaso.randf_range(0.16, 0.28), 0.2), 1.0, c.lightened(0.2))
			x += l
	o.caixa(Vector3(2.2, 0.03, 0.05), p + Vector3(0, 1.86, 0.3), ObraLugar.brilho(Color(0.86, 0.95, 1.0)), false)
	for s: float in [-0.575, 0.575]:
		o.face(p + Vector3(s, 1.08, 0.41), Vector3.BACK, 1.08, 1.6, ObraLugar.vidro())
		o.tubo(p + Vector3(s * 0.2, 0.8, 0.44), p + Vector3(s * 0.2, 1.3, 0.44), 0.014, o.cor(Color(0.3, 0.3, 0.3), 0.3), 5)

func _caixas() -> void:
	var o := obra(0)
	o.camada = 16
	for k in 2:
		_caixa_de_mercado(o, Vector3(4.4 + k * 2.6, 0, 4.4), k)
	o.terminar(self, 50.0)
	atendente("gente_11", Vector3(3.55, 0, 4.0), PI / 2)
	ponto(Vector3(5.1, 0.95, 4.4), 2.0, "passar no caixa", func(q): inter.servicos.abrir(q, self, nome))

func _caixa_de_mercado(o: ObraLugar, p: Vector3, k: int) -> void:
	## Esteira, registradora e o número aceso no poste.
	o.balcao(p, 2.4, o.cor(Color(0.86, 0.85, 0.80), 0.5), o.cor(Color(0.62, 0.63, 0.63), 0.3), PI / 2, 0.92, 0.62, o.cor(Color(0.72, 0.18, 0.12), 0.4))
	o.caixa(Vector3(0.46, 0.015, 1.4), p + Vector3(0.02, 0.945, -0.3), o.cor(Color(0.07, 0.07, 0.08), 0.6), false)
	o.peca("CashRegister_01", p + Vector3(0, 0.95, 0.8), -PI / 2, 0.7)
	o.tubo(p + Vector3(-0.3, 0.9, 1.1), p + Vector3(-0.3, 2.2, 1.1), 0.025, o.cor(Color(0.6, 0.6, 0.6), 0.3), 6)
	o.caixa(Vector3(0.36, 0.36, 0.12), p + Vector3(-0.3, 2.3, 1.1), ObraLugar.brilho(Color(0.95, 0.86, 0.45) if k == 0 else Color(0.35, 0.34, 0.30)), false)
	for f: float in [1.0, -1.0]:
		letra(str(6 + k), p + Vector3(-0.3, 2.3, 1.1 + f * 0.065), 0.26, 0.0 if f > 0 else PI, Color(0.15, 0.1, 0.05), 0)

func _luz() -> void:
	var o := obra(0)
	var n := 0
	for x in [-6.0, 0.0, 6.0]:
		for z in [-4.2, 2.2]:
			lampada(o, 0, Vector3(x, alto, z), 1.35, 8.0, "tubo", n == 3, Color(1.0, 0.96, 0.86))
			n += 1
	o.terminar(self, 60.0)

# ---------- o que faz parecer um mercado de verdade ----------

func _conta(n: int) -> void:
	set_meta("detalhes", get_meta("detalhes", 0) + n)

func _cartazes() -> void:
	## Oferta colada na vitrine (de fora se lê, de dentro se vê ao contrário), cartaz na ponta de cada
	## gôndola, placa de saída acesa, extintor e o proibido fumar.
	var o := obra(0)
	var zf := float(dados.d) / 2 - PAREDE / 2
	var ofertas := ["o_arroz", "o_feijao", "o_oleo", "o_cebola", "o_leite", "o_cafe"]
	var n := 0
	for v in dados.vaos:
		if v[4] != "vidro":
			continue
		for k in 3:
			var x: float = v[0] - v[1] * 0.32 + k * v[1] * 0.3 + acaso.randf_range(-0.2, 0.2)
			o.placa(ofertas[(n + k) % ofertas.size()], Vector3(x, acaso.randf_range(1.45, 1.75), zf - 0.025), Vector3.BACK, 0.62)
		n += 3
		o.placa("c_leve3", Vector3(v[0] + v[1] * 0.42, 1.2, zf - 0.025), Vector3.BACK, 0.55)
	for k in 4:  # ponta da gôndola, virada para a entrada
		o.placa(ofertas[(k * 2 + 1) % ofertas.size()], Vector3(-5.0 + k * 2.75, 1.25, 1.66), Vector3.BACK, 0.5)
	o.recorte("saida", Vector3(0, 2.86, zf - PAREDE / 2 - 0.06), Vector3.FORWARD, 0.62, 0.0, Vector3.UP, Color.WHITE, Rect2(0, 0, 1, 1), true)
	o.caixa(Vector3(0.66, 0.26, 0.05), Vector3(0, 2.86, zf - PAREDE / 2 - 0.03), o.cor(Color(0.9, 0.9, 0.88)), false)
	o.recorte("saida", Vector3(-w + 0.04, 2.6, -3.6), Vector3.RIGHT, 0.5, 0.0, Vector3.UP, Color.WHITE, Rect2(0, 0, 1, 1), true)
	o.extintor(Vector3(-w, 0, 0.6), Vector3.RIGHT)
	o.placa("fumar", Vector3(w - 0.02, 2.1, 3.0), Vector3.LEFT, 0.5)
	o.placa("c_menor", Vector3(w - 0.02, 1.55, 3.0), Vector3.LEFT, 0.55)
	o.placa("PROMOÇÃO FINAL: SOBREVIVA", Vector3(w - 0.03, 2.65, -1.6), Vector3.LEFT, 2.4)
	o.terminar(self, 40.0)
	_conta(20)

func _chao() -> void:
	## Mancha no piso (mais na entrada, no caixa e na frente do freezer que pinga) e no forro.
	var o := obra(0)
	var lugares := [Vector3(0, 0, 5.6), Vector3(0.6, 0, 4.2), Vector3(5.2, 0, 3.4), Vector3(-6.4, 0, 3.4), Vector3(-3.0, 0, -6.2), Vector3(1.2, 0, -6.4), Vector3(-0.9, 0, -1.0), Vector3(1.9, 0, 0.4), Vector3(7.4, 0, -4.0), Vector3(-8.2, 0, -5.6), Vector3(4.4, 0, -2.4), Vector3(-3.6, 0, 1.4)]
	o.manchas(lugares, acaso)
	for q: Vector3 in [Vector3(-4.0, alto - 0.004, -5.0), Vector3(6.2, alto - 0.004, 1.0)]:  # infiltração no forro
		o.recorte("mancha2", q, Vector3.DOWN, 1.8, 0.0, Vector3.FORWARD, Color(0.9, 0.85, 0.7))
	o.terminar(self, 40.0)
	_conta(14)

func _miudeza() -> void:
	## Carrinho, caixa de papelão aberta, fio pelo forro, relógio, lixo e produto caído.
	var o := obra(0)
	o.camada = 16
	_carrinho_arame(o, Vector3(1.9, 0, 5.2), 0.3)
	_carrinho_arame(o, Vector3(2.55, 0, 5.35), 0.35)
	_carrinho_arame(o, Vector3(-0.9, 0, -3.4), 1.9, 0.05)  # largado no corredor
	for q in [[Vector3(6.2, 0, -5.9), 0.2], [Vector3(6.3, 0.34, -5.85), 0.5], [Vector3(5.5, 0, -6.0), 1.1], [Vector3(-8.6, 0, -1.2), 0.4], [Vector3(-8.5, 0, -0.5), 1.3], [Vector3(-8.55, 0.34, -0.85), 0.9]]:
		o.peca("cardboard_box_01", q[0], q[1], 1.0, q[0].y < 0.1)
	o.peca("wooden_crate_02", Vector3(8.4, 0, -1.6), 0.3, 0.9, true)
	o.peca("long_life_food", Vector3(8.4, 0.5, -1.6), 0.2, 1.0)
	o.peca("russian_food_cans_01", Vector3(6.2, 0.68, -5.8), 0.7, 1.0)
	o.peca("metal_trash_can", Vector3(8.6, 0, 4.9), 0.0, 1.0, true)
	o.peca("wall_clock", Vector3(5.6, 2.7, -d + 0.03), 0.0, 1.0)
	for k in 5:  # lata e caixa caídas no corredor
		var c: Color = CORES[acaso.randi() % CORES.size()]
		var q := Vector3(-3.6 + acaso.randf_range(-0.3, 0.3), 0, -2.4 + k * 0.5 + acaso.randf_range(-0.2, 0.2))
		if k % 2:
			o.caixa(Vector3(0.16, 0.24, 0.08), q + Vector3(0, 0.04, 0), o.cor(c, 0.55), false, acaso.randf() * TAU)
		else:
			o.torno([[0.045, 0.0], [0.045, 0.12], [0.0, 0.12]], q, o.cor(c, 0.4), 7)
	# fio e conduíte: do quadro na parede até as lâmpadas, com um pedaço solto
	var cinza := o.cor(Color(0.55, 0.55, 0.53), 0.5)
	var preto := o.cor(Color(0.05, 0.05, 0.06), 0.6)
	o.caixa(Vector3(0.36, 0.5, 0.12), Vector3(w - 0.08, 1.7, -5.0), o.cor(Color(0.62, 0.62, 0.58), 0.5), false)  # quadro de luz
	o.tubo(Vector3(w - 0.06, 1.95, -5.0), Vector3(w - 0.06, alto - 0.05, -5.0), 0.018, cinza, 6)
	o.tubo(Vector3(w - 0.06, alto - 0.05, -5.0), Vector3(-6.0, alto - 0.05, -5.0), 0.018, cinza, 6)
	o.tubo(Vector3(w - 0.06, alto - 0.05, 1.5), Vector3(-6.0, alto - 0.05, 1.5), 0.018, cinza, 6)
	for x: float in [-6.0, 0.0, 6.0]:
		o.fio(Vector3(x, alto - 0.05, -5.0), Vector3(x + 0.6, alto - 0.08, -4.3), 0.12, preto)
	o.fio(Vector3(-2.0, alto - 0.05, -5.0), Vector3(-2.3, alto - 0.9, -5.3), 0.05, preto)  # solto, pendurado
	o.fio(Vector3(4.2, alto - 0.05, 1.5), Vector3(4.6, 2.3, 4.2), 0.25, preto)  # do forro ao poste do caixa
	o.terminar(self, 40.0)
	_conta(22)

func _carrinho_arame(o: ObraLugar, p: Vector3, giro: float, torto := 0.0) -> void:
	## Carrinho de arame: cesto trapezoidal, quatro rodinhas e a alça de plástico vermelho.
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.BACK, torto), p)
	var aco := o.cor(Color(0.72, 0.73, 0.72), 0.35)
	var fino := 0.007
	var c0 := [Vector3(-0.24, 0.42, -0.42), Vector3(0.24, 0.42, -0.42), Vector3(0.26, 0.42, 0.36), Vector3(-0.26, 0.42, 0.36)]
	var c1 := [Vector3(-0.27, 0.92, -0.5), Vector3(0.27, 0.92, -0.5), Vector3(0.29, 0.92, 0.44), Vector3(-0.29, 0.92, 0.44)]
	for i in 4:
		o.tubo(c0[i], c0[(i + 1) % 4], fino * 1.6, aco, 4)
		o.tubo(c1[i], c1[(i + 1) % 4], fino * 1.8, aco, 4)
		o.tubo(c0[i], c1[i], fino * 1.6, aco, 4)
	for k in range(1, 7):  # grade dos lados
		var t_ := k / 7.0
		for pr in [[0, 3], [1, 2]]:
			o.tubo((c0[pr[0]] as Vector3).lerp(c0[pr[1]], t_), (c1[pr[0]] as Vector3).lerp(c1[pr[1]], t_), fino, aco, 3)
	for k in range(1, 5):
		var t_ := k / 5.0
		o.tubo((c0[0] as Vector3).lerp(c0[1], t_), (c1[0] as Vector3).lerp(c1[1], t_), fino, aco, 3)
		o.tubo((c0[3] as Vector3).lerp(c0[2], t_), (c1[3] as Vector3).lerp(c1[2], t_), fino, aco, 3)
		o.tubo((c0[0] as Vector3).lerp(c0[3], t_), (c0[1] as Vector3).lerp(c0[2], t_), fino, aco, 3)
	for s_: float in [-1.0, 1.0]:  # chassi e rodinhas
		o.tubo(Vector3(s_ * 0.22, 0.1, -0.4), Vector3(s_ * 0.24, 0.1, 0.42), 0.012, aco, 5)
		o.tubo(Vector3(s_ * 0.22, 0.1, -0.4), c0[0 if s_ < 0 else 1], 0.012, aco, 5)
		o.tubo(Vector3(s_ * 0.24, 0.1, 0.42), c1[3 if s_ < 0 else 2], 0.012, aco, 5)
		for z: float in [-0.38, 0.4]:
			o.torno([[0.0, 0.0], [0.045, 0.02], [0.05, 0.05], [0.045, 0.08], [0.0, 0.1]], Vector3(s_ * 0.23, -0.0, z), o.cor(Color(0.1, 0.1, 0.1), 0.6), 8)
	o.tubo(Vector3(-0.3, 1.0, 0.5), Vector3(0.3, 1.0, 0.5), 0.02, o.cor(Color(0.72, 0.12, 0.08), 0.4), 6)
	for s_: float in [-1.0, 1.0]:
		o.tubo(Vector3(s_ * 0.29, 0.92, 0.44), Vector3(s_ * 0.3, 1.0, 0.5), 0.01, aco, 4)
	o.colisor(Vector3(0.6, 1.0, 1.0), Vector3(0, 0.5, 0))
	o.t = antes
