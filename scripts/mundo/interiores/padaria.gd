extends Lugar
## Padaria Pão da Laje: vitrine de pão, estufa de salgado, máquina de café e três mesinhas.

func montar() -> void:
	passos.append_array([_casca, _balcoes, _paes, _mesas, _luz, _detalhes])

func _casca() -> void:
	var o := obra(0)
	var mad := o.foto("madeira", 1.2, Color(0.80, 0.58, 0.40))
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("ceramica", 1.7, Color(0.95, 0.86, 0.76), 0.45), "teto": o.foto("reboco", 3.0, Color(1, 0.98, 0.92)), "parede": o.foto("reboco", 2.4, Color(1.0, 0.86, 0.62)), "barra": 1.25, "mat_barra": o.foto("azulejo_branco", 0.9, Color(1.0, 0.98, 0.93), 0.3), "rodape": mad}, {"s": da_frente()})
	frente(o, 0, Color(0.50, 0.28, 0.16), mad)
	o.terminar(self, 90.0)

func _balcoes() -> void:
	## A vitrine curva de vidro com três andares, e a bancada de trás.
	var o := obra(0)
	var mad := o.foto("madeira", 1.2, Color(0.72, 0.48, 0.32))
	var pedra := o.foto("granilite", 1.0, Color(1.0, 0.97, 0.93), 0.3)
	var z := -1.7
	o.caixa(Vector3(5.4, 0.42, 0.8), Vector3(-1.4, 0.21, z), mad, false)
	o.colisor(Vector3(5.4, 1.35, 0.85), Vector3(-1.4, 0.67, z))
	for k in 6:
		o.caixa(Vector3(0.78, 0.26, 0.03), Vector3(-3.65 + k * 0.9, 0.22, z + 0.41), o.foto("madeira", 1.2, Color(0.55, 0.36, 0.24)), false)
	for y in [0.45, 0.78, 1.08]:
		o.caixa(Vector3(5.3, 0.025, 0.74 - (y - 0.45) * 0.4), Vector3(-1.4, y, z - 0.02 - (y - 0.45) * 0.18), o.cor(Color(0.90, 0.88, 0.82), 0.4), false)
	var v := ObraLugar.vidro()
	o.quad(v, Vector3(-4.1, 0.44, z + 0.42), Vector3(-4.1, 1.12, z + 0.34), Vector3(1.3, 1.12, z + 0.34), Vector3(1.3, 0.44, z + 0.42))
	o.quad(v, Vector3(-4.1, 1.12, z + 0.34), Vector3(-4.1, 1.34, z + 0.06), Vector3(1.3, 1.34, z + 0.06), Vector3(1.3, 1.12, z + 0.34))
	o.caixa(Vector3(5.42, 0.04, 0.5), Vector3(-1.4, 1.35, z - 0.17), pedra, false)
	for x in [-4.1, -2.3, -0.5, 1.3]:
		o.caixa(Vector3(0.035, 0.92, 0.7), Vector3(x, 0.88, z - 0.02), o.cor(Color(0.72, 0.60, 0.36), 0.3), false)
	o.caixa(Vector3(5.3, 0.03, 0.05), Vector3(-1.4, 1.3, z + 0.05), ObraLugar.brilho(Color(1.0, 0.90, 0.66)), false)
	# caixa, com o tampo mais baixo
	o.balcao(Vector3(2.35, 0, z), 1.9, mad, pedra, 0.0, 1.05, 0.75)
	o.peca("CashRegister_01", Vector3(2.6, 1.07, z - 0.05), PI, 0.72)
	# bancada do café na parede do fundo
	o.balcao(Vector3(-0.3, 0, -d + 0.38), 8.0, mad, pedra, 0.0, 0.95, 0.6)
	_maquina(o, Vector3(1.8, 0.98, -d + 0.4))
	o.peca("vintage_electric_kettle", Vector3(0.9, 0.98, -d + 0.4), 0.4, 1.0)
	for k in 14:
		o.torno([[0.02, 0.0], [0.03, 0.01], [0.042, 0.065], [0.036, 0.065], [0.0, 0.02]], Vector3(2.55 + (k % 7) * 0.1, 0.98 + (k / 7) * 0.062, -d + 0.4), o.cor(Color(0.95, 0.94, 0.90), 0.25), 10)
	for a in 2:  # prateleiras de cesto
		o.caixa(Vector3(5.4, 0.045, 0.42), Vector3(-1.4, 1.62 + a * 0.62, -d + 0.23), mad, false)
		for k in 5:
			o.peca("wicker_basket_02", Vector3(-3.6 + k * 1.1, 1.645 + a * 0.62, -d + 0.25), k * 0.7, 0.85 * 0.42 / maxf(0.1, o.medida("wicker_basket_02").size.x))
	o.terminar(self, 60.0)

func _maquina(o: ObraLugar, p: Vector3) -> void:
	## Máquina de café de duas bocas, com águia nenhuma.
	var inox := o.cor(Color(0.78, 0.79, 0.80), 0.22)
	o.caixa(Vector3(0.86, 0.12, 0.5), p + Vector3(0, 0.06, 0), inox, false)
	o.caixa(Vector3(0.86, 0.26, 0.34), p + Vector3(0, 0.45, -0.05), o.cor(Color(0.62, 0.12, 0.09), 0.3), false)
	o.caixa(Vector3(0.80, 0.24, 0.12), p + Vector3(0, 0.23, -0.17), inox, false)
	o.torno([[0.13, 0.0], [0.15, 0.06], [0.11, 0.2], [0.0, 0.25]], p + Vector3(0, 0.58, -0.05), inox, 14)
	for s: float in [-0.2, 0.2]:
		o.torno([[0.045, 0.0], [0.045, 0.07]], p + Vector3(s, 0.25, 0.08), inox, 10)
		o.tubo(p + Vector3(s, 0.28, 0.1), p + Vector3(s, 0.26, 0.27), 0.014, o.cor(Color(0.08, 0.07, 0.07)), 6)
		o.torno([[0.02, 0.0], [0.035, 0.06], [0.03, 0.06]], p + Vector3(s, 0.13, 0.08), o.cor(Color(0.95, 0.94, 0.9), 0.3), 9)

func _paes() -> void:
	var o := obra(0)
	var z := -1.7
	var crosta := [Color(0.80, 0.52, 0.22), Color(0.72, 0.42, 0.16), Color(0.88, 0.64, 0.32), Color(0.62, 0.34, 0.14)]
	for k in 20:  # pão francês, com o rasgo
		var p := Vector3(-3.9 + (k % 10) * 0.16, 0.49 + (k / 10) * 0.06, z + 0.14 - (k / 10) * 0.12)
		_pao(o, p, 0.075, acaso.randf_range(-0.3, 0.3), crosta[k % 3])
	for k in 9:
		o.peca("croissant", Vector3(-2.1 + (k % 5) * 0.32, 0.47, z + 0.16 - (k / 5) * 0.26), 0.5 + k, 1.0)
	for k in 8:  # sonho com creme
		var p := Vector3(-0.3 + (k % 4) * 0.38, 0.47, z + 0.17 - (k / 4) * 0.27)
		o.torno([[0.05, 0.0], [0.085, 0.03], [0.085, 0.045]], p, o.cor(crosta[1]), 12)
		o.torno([[0.08, 0.045], [0.082, 0.06]], p, o.cor(Color(0.98, 0.88, 0.50)), 12)
		o.torno([[0.085, 0.06], [0.075, 0.095], [0.0, 0.115]], p, o.cor(crosta[2].lightened(0.2)), 12)
	for k in 3:
		o.peca("carrot_cake", Vector3(-3.5 + k * 0.62, 0.795, z + 0.03), k * 1.1, 0.9)
	for k in 14:  # pão de queijo
		o.torno([[0.02, 0.0], [0.05, 0.02], [0.045, 0.06], [0.0, 0.08]], Vector3(-1.75 + (k % 7) * 0.15, 0.795, z + 0.13 - (k / 7) * 0.17), o.cor(Color(0.95, 0.80, 0.42).lerp(crosta[k % 3], 0.2)), 9)
	for k in 10:  # coxinha
		o.torno([[0.03, 0.0], [0.055, 0.03], [0.045, 0.07], [0.015, 0.12], [0.0, 0.13]], Vector3(-0.25 + (k % 5) * 0.27, 0.795, z + 0.12 - (k / 5) * 0.18), o.cor(crosta[k % 2]), 9)
	for k in 12:
		_pao(o, Vector3(-3.7 + k * 0.42, 1.115, z - 0.1), 0.085, 0.2 * (k % 3), crosta[(k + 1) % 4])
	for a in 2:  # dentro dos cestos
		for k in 5:
			for q in 5:
				_pao(o, Vector3(-3.6 + k * 1.1 + (q - 2) * 0.09, 1.80 + a * 0.62 + 0.03 * (q % 2), -d + 0.27 + 0.05 * (q % 3)), 0.07, 1.2 + q * 0.5, crosta[(k + a) % 4])
	for q in [[-3.2, "PÃO FRANCÊS"], [-1.4, "CROISSANT"], [0.4, "SONHO"]]:
		letra(q[1], Vector3(q[0], 0.40, z + 0.425), 0.09, 0.0, Color(0.98, 0.92, 0.75), 0)
	o.terminar(self, 40.0)

func _pao(o: ObraLugar, p: Vector3, r: float, giro: float, c: Color) -> void:
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, r * 0.7, 0))
	o.torno([[0.0, -r * 1.7], [r * 0.6, -r * 1.35], [r * 0.85, -r * 0.4], [r * 0.85, r * 0.4], [r * 0.6, r * 1.35], [0.0, r * 1.7]], Vector3.ZERO, o.cor(c), 9)
	o.t = antes

func _mesas() -> void:
	var o := obra(0)
	o.camada = 16
	for q in [[-3.3, 1.5], [-3.3, 3.8], [3.3, 2.6]]:
		var x: float = q[0]
		var z: float = q[1]
		o.torno([[0.24, 0.0], [0.24, 0.02], [0.03, 0.05], [0.03, 0.72], [0.38, 0.73], [0.38, 0.76], [0.0, 0.76]], Vector3(x, 0, z), o.foto("granilite", 0.8, Color(1.0, 0.95, 0.9), 0.35), 18)
		o.colisor(Vector3(0.6, 0.76, 0.6), Vector3(x, 0.38, z))
		for s: float in [-1.0, 1.0]:
			o.peca("painted_wooden_chair_01", Vector3(x, 0, z + s * 0.72), 0.0 if s < 0.0 else PI, 1.0, true)
		o.torno([[0.02, 0.0], [0.042, 0.065], [0.036, 0.065], [0.0, 0.05]], Vector3(x + 0.15, 0.765, z), o.cor(Color(0.95, 0.94, 0.9), 0.25), 10)
		o.torno([[0.0, 0.0], [0.09, 0.0], [0.11, 0.015]], Vector3(x - 0.12, 0.765, z + 0.05), o.cor(Color(0.95, 0.94, 0.9), 0.25), 14)
		_pao(o, Vector3(x - 0.12, 0.775, z + 0.05), 0.05, 0.6, Color(0.80, 0.52, 0.22))
	o.peca("wall_clock", Vector3(-w + 0.04, 2.3, 0.4), PI / 2, 1.5)
	# quadro de giz com os preços
	o.caixa(Vector3(0.05, 1.25, 1.9), Vector3(w - 0.03, 1.95, 0.0), o.foto("madeira", 1.0, Color(0.5, 0.33, 0.22)), false)
	o.caixa(Vector3(0.02, 1.1, 1.75), Vector3(w - 0.065, 1.95, 0.0), o.cor(Color(0.10, 0.13, 0.12)), false)
	letra("CAFÉ DA TURMA  20\nCAFEZINHO  3\nPÃO DE QUEIJO  6\nFIADO  jamais", Vector3(w - 0.08, 1.95, 0.0), 0.17, -PI / 2, Color(0.93, 0.93, 0.86), 0)
	letra("PÃO DA LAJE", Vector3(-1.4, 2.78, -d + 0.05), 0.34, 0.0, Color(0.62, 0.26, 0.12), 0)
	letra("quentinho às 6, às 11 e às 17", Vector3(2.9, 2.62, -d + 0.05), 0.13, 0.0, Color(0.45, 0.28, 0.16), 0)
	o.terminar(self, 45.0)
	atendente("gente_7", Vector3(1.5, 0, -2.75), 0.0)
	ponto(Vector3(1.6, 0.95, -1.1), 2.6, func(q): return "ver o balcão" if to_local(q.global_position).z > -1.6 else "", func(q): inter.servicos.abrir(q, self, "padaria"))

func _luz() -> void:
	var o := obra(0)
	for x in [-2.4, 2.0]:
		lampada(o, 0, Vector3(x, alto, 2.4), 1.0, 6.5, "globo", false, Color(1.0, 0.82, 0.56))
	lampada(o, 0, Vector3(-1.4, alto, -1.4), 1.25, 6.0, "globo", false, Color(1.0, 0.82, 0.56))
	lampada(o, 0, Vector3(0.6, alto, -3.9), 0.9, 5.0, "tubo", false, Color(1.0, 0.88, 0.68))
	o.terminar(self, 50.0)

func _detalhes() -> void:
	## Cartaz de oferta, extintor, ventilador de teto, fio aparente, caixa de pão e a sujeira do dia.
	var o := obra(0)
	o.placa("o_pao", Vector3(-w + 0.02, 1.75, 2.6), Vector3.RIGHT, 0.5)
	o.placa("o_sonho", Vector3(-w + 0.02, 1.7, 3.3), Vector3.RIGHT, 0.46)
	o.placa("c_cafe", Vector3(w - 0.02, 1.75, 2.0), Vector3.LEFT, 0.5)
	o.placa("fumar", Vector3(w - 0.02, 2.35, -1.6), Vector3.LEFT, 0.42)
	o.extintor(Vector3(-w, 0, -1.2), Vector3.RIGHT)
	o.manchas([Vector3(0.8, 0, d - 0.8), Vector3(1.4, 0, -0.6), Vector3(-1.0, 0, -0.7), Vector3(-3.0, 0, 2.4), Vector3(3.0, 0, 2.0), Vector3(0.2, 0, 1.2)], acaso, 0.6, 1.3)
	o.recorte("mancha2", Vector3(-2.6, alto - 0.004, 1.0), Vector3.DOWN, 1.4, 0.0, Vector3.FORWARD, Color(0.95, 0.9, 0.75))
	o.peca("ceiling_fan", Vector3(0.2, alto, 1.6), 0.4, 1.0)
	var fio := o.cor(Color(0.92, 0.92, 0.9), 0.5)  # conduíte branco de sobrepor, do interruptor ao forro
	o.caixa(Vector3(0.1, 0.12, 0.04), Vector3(w - 0.02, 1.3, d - 0.9), fio, false)
	o.tubo(Vector3(w - 0.03, 1.36, d - 0.9), Vector3(w - 0.03, alto - 0.04, d - 0.9), 0.012, fio, 5)
	o.tubo(Vector3(w - 0.03, alto - 0.04, d - 0.9), Vector3(2.0, alto - 0.04, d - 0.9), 0.012, fio, 5)
	o.peca("plastic_crate_02", Vector3(3.6, 0, -d + 1.3), 0.3, 1.0, true)
	o.peca("plastic_crate_02", Vector3(3.62, 0.29, -d + 1.32), 0.5, 1.0)
	o.peca("cardboard_box_01", Vector3(-4.2, 0, -d + 1.2), 0.4, 0.8, true)
	o.peca("metal_trash_can", Vector3(w - 0.35, 0, d - 0.5), 0.0, 0.8, true)
	o.terminar(self, 40.0)
