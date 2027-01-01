extends Lugar
## Academia do Bairro, no prédio que era a adega: aparelho enferrujado, espelho, saco de pancada e o
## professor no balcão. Treino de corrida e treino de força valem para a turma inteira e ficam salvos.

func montar() -> void:
	passos.append_array([_casca, _pesos, _cardio, _balcao, _luz])

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("linoleo", 1.4, Color(0.22, 0.23, 0.25), 0.7), "teto": o.foto("teto", 3.0, Color(0.82, 0.82, 0.80)), "parede": o.foto("reboco", 2.6, Color(0.86, 0.84, 0.78)), "barra": 1.2, "mat_barra": o.foto("reboco", 2.6, Color(0.70, 0.18, 0.14)), "rodape": o.cor(Color(0.12, 0.12, 0.12), 0.5)}, {"s": da_frente()})
	frente(o, 0, Color(0.70, 0.18, 0.14), o.cor(Color(0.14, 0.14, 0.15), 0.4))
	# espelho na parede do fundo
	o.caixa(Vector3(7.0, 1.9, 0.04), Vector3(-1.6, 1.45, -d + 0.03), o.cor(Color(0.72, 0.78, 0.82), 0.05), false)
	letra("SEM DOR, SEM CEBOLA", Vector3(-1.6, 2.7, -d + 0.06), 0.24, 0.0, Color(0.95, 0.85, 0.30), 0, 8)
	o.terminar(self, 90.0)

func _pesos() -> void:
	## Supino, banco, rack de halter e anilha no chão.
	var o := obra(0)
	o.camada = 16
	var ferro := o.cor(Color(0.20, 0.21, 0.22), 0.35)
	var couro := o.cor(Color(0.12, 0.12, 0.13), 0.6)
	var anilha := o.cor(Color(0.08, 0.08, 0.09), 0.5)
	for k in 2:  # dois supinos
		var x := -4.8 + k * 2.6
		o.caixa(Vector3(0.32, 0.08, 1.3), Vector3(x, 0.45, -2.6), couro)
		o.caixa(Vector3(0.06, 0.42, 0.06), Vector3(x, 0.21, -2.1), ferro, false)
		o.caixa(Vector3(0.06, 0.42, 0.06), Vector3(x, 0.21, -3.1), ferro, false)
		for s: float in [-1.0, 1.0]:
			o.tubo(Vector3(x + s * 0.32, 0, -3.3), Vector3(x + s * 0.32, 1.15, -3.3), 0.03, ferro, 6)
		o.tubo(Vector3(x - 1.0, 1.12, -3.3), Vector3(x + 1.0, 1.12, -3.3), 0.018, ferro, 6)
		for s: float in [-1.0, 1.0]:
			o.cilindro(0.22, 0.22, 0.05, Vector3(x + s * 0.8, 1.12, -3.3), anilha, 14)
	# rack de halteres encostado na parede da esquerda
	o.caixa(Vector3(0.5, 0.06, 3.0), Vector3(-w + 0.45, 0.55, 1.0), ferro)
	o.caixa(Vector3(0.5, 0.06, 3.0), Vector3(-w + 0.45, 0.25, 1.0), ferro, false)
	for k in 8:
		var z := -0.3 + k * 0.37
		var r := 0.05 + k * 0.006
		for y: float in [0.62, 0.32]:
			o.tubo(Vector3(-w + 0.45, y + r, z - 0.12), Vector3(-w + 0.45, y + r, z + 0.12), 0.016, ferro, 5)
			for s: float in [-1.0, 1.0]:
				o.cilindro(r, r, 0.05, Vector3(-w + 0.45, y + r, z + s * 0.12), anilha, 10)
	for k in 5:  # pilha de anilha
		o.cilindro(0.24, 0.24, 0.05, Vector3(-w + 0.6, 0.03 + k * 0.055, 3.6), anilha, 14)
	# saco de pancada
	o.tubo(Vector3(3.4, alto, -1.0), Vector3(3.4, 2.1, -1.0), 0.012, ferro, 4)
	o.cilindro(0.2, 0.2, 1.1, Vector3(3.4, 1.55, -1.0), o.cor(Color(0.55, 0.12, 0.10), 0.6), 12)
	o.terminar(self, 50.0)

func _cardio() -> void:
	## Esteira velha e bicicleta ergométrica perto da vitrine.
	var o := obra(0)
	o.camada = 16
	var ferro := o.cor(Color(0.30, 0.31, 0.33), 0.4)
	for k in 2:
		var x := -4.6 + k * 1.3
		o.caixa(Vector3(0.75, 0.16, 1.7), Vector3(x, 0.1, 3.9), o.cor(Color(0.10, 0.10, 0.11), 0.7))
		o.tubo(Vector3(x - 0.33, 0.15, 3.15), Vector3(x - 0.33, 1.25, 3.05), 0.025, ferro, 6)
		o.tubo(Vector3(x + 0.33, 0.15, 3.15), Vector3(x + 0.33, 1.25, 3.05), 0.025, ferro, 6)
		o.caixa(Vector3(0.75, 0.25, 0.12), Vector3(x, 1.3, 3.05), ferro, false)
		o.face(Vector3(x, 1.32, 3.12), Vector3.BACK, 0.3, 0.12, ObraLugar.brilho(Color(0.35, 0.95, 0.5)))
	for k in 2:  # bicicletas
		var x := 1.2 + k * 1.2
		o.caixa(Vector3(0.12, 0.08, 1.0), Vector3(x, 0.05, 4.0), ferro)
		o.tubo(Vector3(x, 0.05, 4.3), Vector3(x, 0.85, 4.15), 0.03, ferro, 6)
		o.caixa(Vector3(0.22, 0.06, 0.3), Vector3(x, 0.88, 4.15), o.cor(Color(0.1, 0.1, 0.1), 0.6), false)
		o.tubo(Vector3(x, 0.05, 3.7), Vector3(x, 1.05, 3.6), 0.03, ferro, 6)
		o.tubo(Vector3(x - 0.22, 1.05, 3.6), Vector3(x + 0.22, 1.05, 3.6), 0.02, ferro, 6)
		o.cilindro(0.2, 0.2, 0.06, Vector3(x, 0.32, 3.75), o.cor(Color(0.7, 0.15, 0.12), 0.5), 12)
	o.terminar(self, 50.0)

func _balcao() -> void:
	var o := obra(0)
	o.camada = 16
	o.balcao(Vector3(4.2, 0, -4.0), 2.8, o.cor(Color(0.60, 0.16, 0.12), 0.5), o.cor(Color(0.15, 0.15, 0.16), 0.35), 0.0, 1.05, 0.7)
	for k in 4:  # garrafinha de água e pote de suplemento de mentira
		o.cilindro(0.04, 0.04, 0.22, Vector3(3.3 + k * 0.18, 1.16, -4.0), o.cor([Color(0.3, 0.6, 0.9), Color(0.9, 0.9, 0.9)][k % 2], 0.3), 8)
	o.cilindro(0.1, 0.1, 0.24, Vector3(5.0, 1.17, -4.0), o.cor(Color(0.85, 0.55, 0.15), 0.5), 10)
	o.caixa(Vector3(2.4, 1.4, 0.05), Vector3(4.3, 1.95, -d + 0.04), o.cor(Color(0.90, 0.89, 0.84)), false)
	letra("PLANO DA CASA\nCORRIDA: MAIS FÔLEGO\nFORÇA: AGUENTA MAIS\nTRÊS NÍVEIS DE CADA", Vector3(4.3, 1.95, -d + 0.075), 0.14, 0.0, Color(0.14, 0.14, 0.16), 0)
	letra("ACADEMIA DO BAIRRO", Vector3(0.0, 2.75, -d + 0.06), 0.3, 0.0, Color(0.95, 0.30, 0.22), -1, 10)
	o.terminar(self, 50.0)
	atendente("gente_2", Vector3(4.2, 0, -4.9), 0.0)
	ponto(Vector3(4.2, 0.95, -3.3), 2.4, func(q): return "falar com o professor" if to_local(q.global_position).z > -3.9 else "", func(q): inter.servicos.abrir(q, self, "academia"))

func _luz() -> void:
	var o := obra(0)
	for x in [-3.5, 3.5]:
		lampada(o, 0, Vector3(x, alto, 1.5), 2.3, 9.0, "tubo", false, Color(0.92, 0.95, 1.0), PI / 2)
	# a do meio pisca, como em toda academia de bairro
	lampada(o, 0, Vector3(0.0, alto, -2.5), 2.3, 9.0, "tubo", true, Color(0.92, 0.95, 1.0))
	o.terminar(self, 55.0)
