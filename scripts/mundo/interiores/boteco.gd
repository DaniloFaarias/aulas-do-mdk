extends Lugar
## Boteco do Jojo: azulejo até a metade, balcão de fórmica, mesa de sinuca, geladeira e santo nenhum.

func montar() -> void:
	passos.append_array([_casca, _balcao, _sinuca, _salao, _luz, _detalhes])

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("xadrez", 1.6, Color(0.86, 0.82, 0.74), 0.4), "teto": o.foto("tabua_velha", 1.6, Color(0.50, 0.42, 0.36)), "parede": o.foto("descascada", 2.4, Color(0.62, 0.80, 0.66)), "barra": 1.45, "mat_barra": o.foto("azulejo_branco", 0.8, Color(0.80, 0.90, 0.98), 0.3), "rodape": o.cor(Color(0.16, 0.28, 0.44), 0.5)}, {"s": da_frente()})
	frente(o, 0, Color(0.20, 0.42, 0.30), o.cor(Color(0.22, 0.36, 0.28), 0.5))
	for k in 5:
		o.caixa(Vector3(0.12, 0.16, d * 2), Vector3(-w + 0.9 + k * 1.75, alto - 0.08, 0), o.foto("madeira", 1.2, Color(0.42, 0.28, 0.18)), false)
	o.terminar(self, 90.0)

func _balcao() -> void:
	var o := obra(0)
	var z := -2.7
	o.balcao(Vector3(0.7, 0, z), 6.0, o.foto("azulejo_branco", 0.7, Color(0.92, 0.55, 0.30), 0.3), o.foto("madeira", 1.0, Color(0.55, 0.35, 0.22), 0.4), 0.0, 1.1, 0.6, o.cor(Color(0.20, 0.32, 0.46), 0.4))
	# estufa de salgado
	var v := ObraLugar.vidro()
	o.caixa(Vector3(1.1, 0.06, 0.42), Vector3(-1.4, 1.14, z), o.cor(Color(0.72, 0.72, 0.72), 0.3), false)
	for q in [[Vector3(0, 0, 0.21), Vector3.BACK, 1.1], [Vector3(0.55, 0, 0), Vector3.RIGHT, 0.42], [Vector3(-0.55, 0, 0), Vector3.LEFT, 0.42]]:
		o.face(Vector3(-1.4, 1.36, z) + q[0], q[1], q[2], 0.4, v)
	o.caixa(Vector3(1.14, 0.05, 0.46), Vector3(-1.4, 1.58, z), o.cor(Color(0.70, 0.14, 0.10), 0.4), false)
	o.caixa(Vector3(0.9, 0.03, 0.05), Vector3(-1.4, 1.54, z), ObraLugar.brilho(Color(1.0, 0.80, 0.45)), false)
	for k in 10:
		o.torno([[0.03, 0.0], [0.055, 0.03], [0.045, 0.07], [0.015, 0.12], [0.0, 0.13]], Vector3(-1.82 + (k % 5) * 0.2, 1.18, z + 0.08 - (k / 5) * 0.16), o.cor([Color(0.78, 0.46, 0.16), Color(0.66, 0.36, 0.12)][k % 2]), 9)
	# vidro de conserva: ovo rosa e cebola
	for k in 3:
		var p := Vector3(-0.3 + k * 0.3, 1.13, z)
		for b in 7:
			o.torno([[0.0, 0.0], [0.03, 0.015], [0.03, 0.04], [0.0, 0.055]], p + Vector3(cos(b * 2.4) * 0.045, 0.01 + b * 0.026, sin(b * 2.4) * 0.045), o.cor([Color(0.90, 0.45, 0.58), Color(0.94, 0.90, 0.80), Color(0.70, 0.40, 0.62)][k]), 8)
		o.torno([[0.095, 0.0], [0.1, 0.22], [0.08, 0.26]], p, v, 14)
		o.torno([[0.085, 0.26], [0.085, 0.29], [0.0, 0.29]], p, o.cor(Color(0.75, 0.62, 0.2), 0.3), 14)
	o.peca("CashRegister_01", Vector3(3.1, 1.12, z), PI, 0.7)
	# parede de garrafa
	for a in 3:
		var y := 1.35 + a * 0.5
		o.caixa(Vector3(5.2, 0.045, 0.3), Vector3(0.9, y, -d + 0.17), o.foto("madeira", 1.2, Color(0.55, 0.36, 0.24)), false)
		for k in 34:
			if acaso.randf() < 0.88:
				_garrafa(o, Vector3(-1.6 + k * 0.151, y + 0.022, -d + 0.18 + acaso.randf_range(-0.04, 0.04)), acaso.randf_range(0.8, 1.15), [Color(0.30, 0.16, 0.06), Color(0.10, 0.28, 0.12), Color(0.75, 0.72, 0.60), Color(0.55, 0.32, 0.08), Color(0.45, 0.08, 0.08)][acaso.randi() % 5])
	# pia e a geladeira de porta de vidro
	o.balcao(Vector3(0.9, 0, -d + 0.32), 5.2, o.cor(Color(0.42, 0.44, 0.44), 0.5), o.cor(Color(0.72, 0.73, 0.74), 0.25), 0.0, 0.92, 0.5)
	_geladeira(o, Vector3(-3.4, 0, -d + 0.42))
	o.terminar(self, 60.0)

func _garrafa(o: ObraLugar, p: Vector3, e: float, c: Color) -> void:
	o.torno([[0.038 * e, 0.0], [0.038 * e, 0.17 * e], [0.014 * e, 0.24 * e], [0.014 * e, 0.31 * e], [0.0, 0.31 * e]], p, o.cor(c, 0.15), 8)
	o.torno([[0.0395 * e, 0.05 * e], [0.0395 * e, 0.13 * e]], p, o.cor(Color(0.93, 0.88, 0.72)), 8)

func _geladeira(o: ObraLugar, p: Vector3) -> void:
	var lata := o.cor(Color(0.78, 0.12, 0.10), 0.35)
	o.colisor(Vector3(1.3, 2.05, 0.7), p + Vector3(0, 1.02, 0))
	o.caixa(Vector3(1.3, 0.22, 0.7), p + Vector3(0, 0.11, 0), lata, false)
	o.caixa(Vector3(1.3, 0.36, 0.7), p + Vector3(0, 1.87, 0), lata, false)
	o.caixa(Vector3(1.3, 1.5, 0.05), p + Vector3(0, 0.95, -0.32), o.cor(Color(0.9, 0.92, 0.95)), false)
	for s: float in [-1.0, 0.0, 1.0]:
		o.caixa(Vector3(0.05, 1.5, 0.66), p + Vector3(s * 0.625, 0.95, 0), lata if s != 0.0 else o.cor(Color(0.7, 0.7, 0.7), 0.3), false)
	for a in 4:
		o.caixa(Vector3(1.2, 0.02, 0.5), p + Vector3(0, 0.26 + a * 0.36, -0.03), o.cor(Color(0.85, 0.85, 0.85), 0.4), false)
		for k in 11:
			_garrafa(o, p + Vector3(-0.55 + k * 0.11, 0.27 + a * 0.36, 0.1), 0.95, [Color(0.35, 0.18, 0.06), Color(0.12, 0.42, 0.16), Color(0.85, 0.50, 0.10)][(a + k / 4) % 3])
	o.face(p + Vector3(0, 0.95, 0.34), Vector3.BACK, 1.2, 1.46, ObraLugar.vidro())
	o.caixa(Vector3(1.15, 0.04, 0.04), p + Vector3(0, 1.66, 0.28), ObraLugar.brilho(Color(0.85, 0.95, 1.0)), false)
	letra("GELADA", p + Vector3(0, 1.87, 0.36), 0.26, 0.0, Color(1.0, 0.95, 0.85), 0)

func _sinuca() -> void:
	## Mesa de sinuca com as bolas onde alguém desistiu, tacos na parede e placar.
	var o := obra(0)
	o.camada = 16
	var p := Vector3(-1.6, 0, 1.6)
	var mad := o.foto("madeira", 1.0, Color(0.50, 0.26, 0.15), 0.4)
	var pano_ := o.cor(Color(0.08, 0.38, 0.22), 1.0)
	o.colisor(Vector3(1.35, 0.86, 2.3), p + Vector3(0, 0.43, 0))
	o.caixa(Vector3(1.2, 0.2, 2.14), p + Vector3(0, 0.68, 0), mad, false)
	o.caixa(Vector3(1.06, 0.02, 2.0), p + Vector3(0, 0.79, 0), pano_, false)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.12, 0.11, 2.3), p + Vector3(s * 0.62, 0.815, 0), mad, false)
		o.caixa(Vector3(1.36, 0.11, 0.12), p + Vector3(0, 0.815, s * 1.09), mad, false)
		o.caixa(Vector3(0.04, 0.05, 2.0), p + Vector3(s * 0.54, 0.82, 0), pano_, false)
		o.caixa(Vector3(1.04, 0.05, 0.04), p + Vector3(0, 0.82, s * 1.01), pano_, false)
		for z: float in [-1.0, 0.0, 1.0]:  # caçapa
			o.torno([[0.0, 0.0], [0.062, 0.0]], p + Vector3(s * 0.545, 0.846, z * 1.015), o.cor(Color(0.02, 0.02, 0.02)), 14)
			o.torno([[0.062, 0.0], [0.075, 0.01], [0.062, 0.012]], p + Vector3(s * 0.545, 0.866, z * 1.015), o.cor(Color(0.75, 0.62, 0.3), 0.3), 14)
		for z: float in [-0.85, 0.85]:
			o.torno([[0.05, 0.0], [0.07, 0.05], [0.055, 0.3], [0.09, 0.5], [0.09, 0.6]], p + Vector3(s * 0.48, 0, z), mad, 12)
	var cores := [Color(0.94, 0.92, 0.86), Color(0.86, 0.68, 0.10), Color(0.12, 0.22, 0.55), Color(0.70, 0.10, 0.08), Color(0.35, 0.14, 0.42), Color(0.88, 0.42, 0.08), Color(0.08, 0.36, 0.18), Color(0.42, 0.10, 0.10), Color(0.05, 0.05, 0.06)]
	for k in cores.size():
		var q := p + Vector3([0.1, -0.3, 0.25, -0.1, 0.38, -0.42, 0.05, 0.3, -0.2][k], 0.80, [0.7, -0.5, -0.2, 0.1, -0.75, 0.45, -0.85, 0.3, -0.3][k])
		o.torno([[0.0, 0.0], [0.02, 0.006], [0.029, 0.028], [0.02, 0.05], [0.0, 0.056]], q, o.cor(cores[k], 0.12), 12)
	o.tubo(p + Vector3(-0.2, 0.86, 1.3), p + Vector3(0.06, 0.835, 0.82), 0.011, o.cor(Color(0.80, 0.62, 0.38), 0.4), 6)
	for k in 4:  # tacos
		o.tubo(Vector3(-w + 0.1, 0.5, 0.9 + k * 0.16), Vector3(-w + 0.06, 1.95, 0.9 + k * 0.16), 0.014, o.cor(Color(0.78, 0.58, 0.34), 0.4), 6)
	o.caixa(Vector3(0.06, 0.08, 0.8), Vector3(-w + 0.05, 1.6, 1.14), mad, false)
	o.caixa(Vector3(0.04, 0.7, 1.0), Vector3(-w + 0.03, 1.95, 2.4), o.cor(Color(0.09, 0.12, 0.11)), false)
	letra("JOJO    67\nRESTO    0", Vector3(-w + 0.06, 1.95, 2.4), 0.2, PI / 2, Color(0.93, 0.92, 0.85), 0)
	o.terminar(self, 45.0)
	ponto(p + Vector3(0, 0.9, 0), 1.9, "dar uma tacada", _tacada)

var _tacadas := 0

func _tacada(quem: Node3D) -> void:
	_tacadas += 1
	som("tacada", 0.35, 1.5, global_position)
	avisar(quem, ["A bola branca caiu. O Jojo anotou.", "Bateu em tudo, não caiu nada. Estilo.", "Caiu a oito. Perdeu, mas foi bonito.", "O taco é torto. A mesa também. Você, um pouco.", "Encaçapou! O placar do Jojo não mudou."][_tacadas % 5])

func _salao() -> void:
	var o := obra(0)
	o.camada = 16
	for q in [[2.6, 0.2], [2.7, 3.2]]:
		var p := Vector3(q[0], 0, q[1])
		o.mesa(p, Vector3(0.8, 0.74, 0.8), o.cor(Color(0.86, 0.66, 0.10), 0.5), o.cor(Color(0.86, 0.66, 0.10), 0.5))
		for k in 4:
			if k != int(q[1]) % 4:
				o.peca("plastic_monobloc_chair_01", p + Vector3(sin(k * PI / 2), 0, cos(k * PI / 2)) * 0.82, k * PI / 2 + PI, 1.0, true)
		_garrafa(o, p + Vector3(0.1, 0.74, 0.1), 1.0, Color(0.30, 0.16, 0.06))
		for k in 3:
			o.torno([[0.025, 0.0], [0.032, 0.09], [0.028, 0.09], [0.0, 0.02]], p + Vector3(-0.2 + k * 0.18, 0.74, -0.15), o.cor(Color(0.85, 0.65, 0.25), 0.15), 9)
	for k in 5:
		o.peca("metal_stool_02", Vector3(-1.6 + k * 1.15, 0, -1.95), k * 0.8, 1.0)
	# televisão no canto e os quadros
	o.caixa(Vector3(0.6, 0.05, 0.5), Vector3(w - 0.32, 2.05, -1.5), o.cor(Color(0.2, 0.2, 0.2)), false)
	o.peca("Television_01", Vector3(w - 0.36, 2.08, -1.5), -PI / 2 - 0.3, 0.9)
	o.caixa(Vector3(0.03, 0.5, 0.7), Vector3(w - 0.02, 1.95, 1.3), o.cor(Color(0.90, 0.86, 0.72)), false)
	letra("O JOJO É MÉDICO.\nA COXINHA NÃO\nÉ RECEITA.", Vector3(w - 0.045, 1.95, 1.3), 0.1, -PI / 2, Color(0.55, 0.10, 0.08), 0)
	letra("FIADO SÓ PARA MAIORES DE 90\nACOMPANHADOS DOS PAIS", Vector3(0.9, 2.86, -d + 0.05), 0.13, 0.0, Color(0.95, 0.88, 0.62), 0)
	o.terminar(self, 45.0)
	atendente("gente_2", Vector3(0.6, 0, -3.6), 0.0)
	ponto(Vector3(0.7, 0.95, -2.2), 2.6, func(q): return "ver o cardápio" if to_local(q.global_position).z > -2.6 else "", func(q): inter.servicos.abrir(q, self, "boteco"))

func _luz() -> void:
	var o := obra(0)
	lampada(o, 0, Vector3(-1.6, alto - 0.1, 1.6), 1.5, 5.5, "globo", false, Color(1.0, 0.80, 0.50))
	lampada(o, 0, Vector3(2.6, alto - 0.1, 1.7), 1.0, 6.0, "globo", false, Color(1.0, 0.80, 0.50))
	lampada(o, 0, Vector3(1.0, alto - 0.1, -3.4), 1.0, 6.0, "tubo", true, Color(0.92, 1.0, 0.88))
	o.terminar(self, 50.0)

func _detalhes() -> void:
	## Cartaz do torneio, aviso de menor, oferta de pinga, engradado, ventilador e o chão de boteco.
	var o := obra(0)
	o.placa("c_torneio", Vector3(-w + 0.02, 1.8, 0.9), Vector3.RIGHT, 0.5)
	# o espelho do canto, com a prateleira de quem só veio lavar a mão
	o.caixa(Vector3(0.05, 1.0, 0.72), Vector3(-w + 0.025, 1.55, -1.7), o.foto("madeira", 1.0, Color(0.34, 0.22, 0.14)), false)
	o.face(Vector3(-w + 0.055, 1.55, -1.7), Vector3.RIGHT, 0.62, 0.9, o.cor(Color(0.66, 0.74, 0.76), 0.06))
	o.caixa(Vector3(0.24, 0.05, 0.72), Vector3(-w + 0.12, 0.98, -1.7), o.foto("azulejo_branco", 0.8, Color(0.82, 0.84, 0.82)), false)
	o.placa("c_menor", Vector3(-2.6, 2.3, -d + 0.03), Vector3.BACK, 0.6)
	o.placa("o_pinga", Vector3(w - 0.02, 1.8, 2.5), Vector3.LEFT, 0.42)
	o.placa("o_cerveja", Vector3(w - 0.02, 1.75, 3.1), Vector3.LEFT, 0.42)
	o.placa("fiado", Vector3(2.6, 2.3, -d + 0.03), Vector3.BACK, 0.5)
	o.placa("c_vote", Vector3(-w + 0.02, 1.75, -0.2), Vector3.RIGHT, 0.45)
	o.extintor(Vector3(w, 0, -0.2), Vector3.LEFT)
	o.manchas([Vector3(-1.5, 0, 2.2), Vector3(0.4, 0, -1.2), Vector3(1.8, 0, -1.4), Vector3(2.5, 0, 1.6), Vector3(-0.2, 0, 3.4), Vector3(2.9, 0, 3.6), Vector3(-2.6, 0, -0.6), Vector3(1.0, 0, 0.6)], acaso, 0.6, 1.5)
	o.recorte("mancha1", Vector3(-0.8, alto - 0.004, -1.5), Vector3.DOWN, 1.8, 0.0, Vector3.FORWARD, Color(0.8, 0.72, 0.55))
	o.peca("ceiling_fan", Vector3(1.0, alto, 1.0), 0.0, 1.0)
	for k in 4:  # engradado de cerveja empilhado no canto
		o.peca("plastic_crate_02", Vector3(-w + 0.45, k * 0.29, d - 0.9 + (k % 2) * 0.04), 0.05 * k, 1.0, k == 0)
	o.peca("plastic_crate_02", Vector3(-w + 0.45, 0, d - 1.5), 0.2, 1.0, true)
	o.peca("trashbag", Vector3(w - 0.4, 0, d - 0.6), 0.5, 1.0)
	var preto := o.cor(Color(0.06, 0.06, 0.06), 0.6)
	o.fio(Vector3(w - 0.05, alto - 0.05, -1.5), Vector3(1.0, alto - 0.1, 1.0), 0.2, preto)  # a gambiarra da TV e do ventilador
	o.fio(Vector3(w - 0.05, alto - 0.05, -1.5), Vector3(w - 0.05, 2.2, -1.5), 0.02, preto)
	o.terminar(self, 40.0)
