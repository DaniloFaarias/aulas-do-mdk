extends "res://scripts/mundo/interiores/mercado.gd"
## Atacadão Cósmico: galpão alto, estante de palete até perto do telhado, ilha de promoção e um foguete de
## papelão que ninguém sabe quem encomendou.

func montar() -> void:
	passos.append_array([_casca, _portas_do_fundo])
	for k in 6:
		passos.append(_estante.bind(k))
	passos.append_array([_gondolas.bind(0), _gondolas.bind(1), _ilhas, _foguete, _caixas, _luz])

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("garagem", 3.6, Color(1.0, 0.99, 0.95), 0.45), "teto": o.foto("zinco", 2.6, Color(1, 1, 1)), "parede": o.foto("reboco", 3.0, Color(0.98, 0.94, 0.84)), "barra": 1.3, "mat_barra": o.foto("reboco", 3.0, Color(0.84, 0.36, 0.16)), "rodape": o.cor(Color(0.18, 0.14, 0.34), 0.5)}, {"s": da_frente()})
	frente(o, 0, Color(0.80, 0.34, 0.18), o.cor(Color(0.72, 0.30, 0.18), 0.4))
	for k in 8:  # tesoura do telhado
		var x := -18.0 + k * 5.14
		o.caixa(Vector3(0.16, 0.34, d * 2), Vector3(x, alto - 0.17, 0), o.cor(Color(0.86, 0.84, 0.78), 0.5), false)
	o.terminar(self, 130.0)

func _portas_do_fundo() -> void:
	var o := obra(0)
	for x in [-15.0, 15.0]:
		o.face(Vector3(x, 1.8, -d + 0.02), Vector3.BACK, 4.4, 3.6, o.foto("porta_enrolar", 1.4, Color(0.72, 0.74, 0.76), 0.5))
		for s: float in [-1.0, 1.0]:
			o.caixa(Vector3(0.3, 3.7, 0.2), Vector3(x + s * 2.3, 1.85, -d + 0.1), o.cor(Color(0.86, 0.66, 0.12), 0.5))
	letra("ATACADÃO CÓSMICO", Vector3(0, 5.1, -d + 0.06), 1.0, 0.0, Color(0.52, 0.16, 0.36), 0)
	letra("O UNIVERSO É GRANDE. O DESCONTO, NEM TANTO.", Vector3(0, 4.2, -d + 0.06), 0.34, 0.0, Color(0.30, 0.24, 0.40), 0)
	o.terminar(self, 90.0)

func _estante(k: int) -> void:
	## Porta-palete: longarina laranja, montante azul e carga em cima.
	var o := obra(0)
	var x := [-19.4, -15.6, -11.8, 11.8, 15.6, 19.4][k] as float
	var azul := o.cor(Color(0.14, 0.24, 0.48), 0.5)
	var lar := o.cor(Color(0.88, 0.42, 0.10), 0.5)
	var comp := 13.0
	var z0 := -2.6
	o.colisor(Vector3(1.25, 4.6, comp), Vector3(x, 2.3, z0))
	o.tapume(Vector3(0.8, 2.2, comp - 1.0), Vector3(x, 1.1, z0))
	for i in 5:
		var z := z0 - comp / 2 + i * comp / 4
		for s: float in [-0.55, 0.55]:
			o.caixa(Vector3(0.1, 4.8, 0.1), Vector3(x + s, 2.4, z), azul, false)
		for a in 5:
			o.tubo(Vector3(x - 0.55, 0.3 + a * 0.9, z), Vector3(x + 0.55, 1.1 + a * 0.9, z), 0.016, azul, 4)
	for a in 3:
		var y := 1.55 * (a + 1)
		if a < 3:
			for s: float in [-0.55, 0.55]:
				o.caixa(Vector3(0.05, 0.13, comp), Vector3(x + s, y, z0), lar, false)
	for a in 3:
		var y := 0.02 if a == 0 else 1.55 * a + 0.07
		for i in 8:
			var z := z0 - comp / 2 + (i + 0.5) * comp / 8
			if acaso.randf() < 0.1:
				continue
			o.caixa(Vector3(1.05, 0.12, 1.25), Vector3(x, y + 0.06, z), o.foto("madeira", 1.0, Color(0.86, 0.68, 0.46)), false)
			var c: Color = CORES[acaso.randi() % CORES.size()]
			var h := acaso.randf_range(0.6, 1.15)
			if acaso.randf() < 0.4:  # caixa de papelão empilhada
				for q in 8:
					if q < 6 or h > 0.8:
						var cx := Vector3(x - 0.25 + 0.5 * (q % 2), y + 0.12 + 0.18 + 0.36 * (q / 4), z - 0.29 + 0.58 * ((q / 2) % 2))
						o.caixa(Vector3(0.48, 0.35, 0.56), cx, o.cor(Color(0.68, 0.50, 0.32).darkened(0.12 * (q % 3))), false)
						for f: float in [-1.0, 1.0]:
							o.face(cx + Vector3(f * 0.245, 0.02, 0), Vector3(f, 0, 0), 0.3, 0.14, o.cor(c))
			else:  # fardo no plástico: faixas de produto
				var fil := int(h / 0.2)
				for q in fil:
					o.caixa(Vector3(0.98, 0.18, 1.15), Vector3(x, y + 0.22 + q * 0.2, z), o.cor(c.lightened(0.12 * (q % 2)), 0.3), false)
					for f: float in [-1.0, 1.0]:
						for v in 6:
							o.face(Vector3(x + f * 0.495, y + 0.22 + q * 0.2, z - 0.48 + v * 0.19), Vector3(f, 0, 0), 0.13, 0.11, o.cor(c.lerp(Color(1, 0.96, 0.86), 0.75), 0.4))
	o.terminar(self, 80.0)

func _gondolas(parte: int) -> void:
	var o := obra(0)
	for k in 4:
		if k % 2 == parte:
			o.gondola(Vector3(-6.0 + k * 4.0, 0, -3.4), 8.0, PI / 2, acaso, CORES, true, 2.1)
	for k in 5 if parte == 0 else 0:
		var x := -8.0 + k * 4.0
		o.caixa(Vector3(2.2, 0.5, 0.05), Vector3(x, 3.5, 1.2), o.cor(Color(0.30, 0.16, 0.42), 0.5), false)
		for s: float in [-0.9, 0.9]:
			o.tubo(Vector3(x + s, 3.7, 1.2), Vector3(x + s, alto, 1.2), 0.01, o.cor(Color(0.4, 0.4, 0.4)), 4)
		for f: float in [1.0, -1.0]:
			letra("%d  %s" % [k + 1, ["ARROZ DE SATURNO", "ÓLEO E GRAXA", "DOCE EM FARDO", "LIMPA-COSMO", "RAÇÃO E PIPA"][k]], Vector3(x, 3.5, 1.2 + f * 0.03), 0.2, 0.0 if f > 0.0 else PI, Color(1.0, 0.86, 0.45), 0)
	o.terminar(self, 70.0)

func _ilhas() -> void:
	var o := obra(0)
	o.camada = 16
	for k in 3:
		var p := Vector3(-10.0 + k * 3.2, 0, 5.4)
		o.caixa(Vector3(1.5, 0.75, 1.5), p + Vector3(0, 0.375, 0), o.cor(Color(0.86, 0.70, 0.12), 0.6))
		for i in 4:
			var n := 5 - i
			for j in n * n:
				var c: Color = [Color(0.74, 0.12, 0.10), Color(0.16, 0.42, 0.24), Color(0.30, 0.20, 0.52)][k]
				var q := p + Vector3((j % n - (n - 1) / 2.0) * 0.2, 0.75 + i * 0.22, (j / n - (n - 1) / 2.0) * 0.2)
				if j % n in [0, n - 1] or j / n in [0, n - 1] or i == 3:
					o.torno([[0.085, 0.0], [0.09, 0.01], [0.09, 0.19], [0.085, 0.2], [0.0, 0.2]], q, o.cor(c, 0.35), 9)
					o.torno([[0.091, 0.05], [0.091, 0.14]], q, o.cor(c.lerp(Color(1, 0.95, 0.8), 0.7), 0.4), 9)
		letra(["67% MAIS CARO", "LEVE 1 PAGUE 2", "ÚLTIMAS 900"][k], p + Vector3(0, 1.95, 0.0), 0.22, 0.0, Color(0.75, 0.12, 0.08), -1, 10)
	o.peca("hand_truck", Vector3(8.6, 0, 6.0), 1.0)
	for k in 5:  # carrinhos encaixados
		_carrinho(o, Vector3(-17.0 + k * 0.42, 0, 7.6))
	o.terminar(self, 60.0)

func _carrinho(o: ObraLugar, p: Vector3) -> void:
	var f := o.cor(Color(0.72, 0.73, 0.75), 0.3)
	for z: float in [-0.27, 0.27]:
		o.tubo(p + Vector3(-0.4, 0.95, z), p + Vector3(0.42, 0.85, z), 0.014, f, 5)
		o.tubo(p + Vector3(-0.32, 0.5, z), p + Vector3(0.36, 0.55, z), 0.012, f, 5)
		o.tubo(p + Vector3(-0.4, 0.95, z), p + Vector3(-0.3, 0.12, z), 0.014, f, 5)
		o.tubo(p + Vector3(-0.3, 0.14, z), p + Vector3(0.4, 0.14, z), 0.014, f, 5)
		for k in 6:
			o.tubo(p + Vector3(-0.3 + k * 0.135, 0.5, z), p + Vector3(-0.36 + k * 0.155, 0.92, z), 0.006, f, 3)
	for k in 5:
		o.tubo(p + Vector3(0.36, 0.55, -0.24 + k * 0.12), p + Vector3(0.42, 0.85, -0.24 + k * 0.12), 0.006, f, 3)
	o.tubo(p + Vector3(-0.42, 0.97, -0.28), p + Vector3(-0.42, 0.97, 0.28), 0.02, o.cor(Color(0.76, 0.18, 0.12), 0.4), 6)

func _foguete() -> void:
	var o := obra(0)
	var p := Vector3(0, 0, -8.2)
	o.torno([[0.62, 0.35], [0.66, 0.6], [0.66, 2.4], [0.5, 3.0], [0.22, 3.5], [0.0, 3.75]], p, o.cor(Color(0.90, 0.89, 0.84), 0.5), 20)
	o.torno([[0.665, 1.15], [0.665, 1.35]], p, o.cor(Color(0.72, 0.16, 0.12)), 20)
	o.torno([[0.51, 2.99], [0.225, 3.5], [0.0, 3.76]], p + Vector3(0, 0.01, 0), o.cor(Color(0.72, 0.16, 0.12)), 20)
	o.torno([[0.3, 0.0], [0.4, 0.05], [0.5, 0.36]], p, o.cor(Color(0.25, 0.25, 0.28), 0.4), 16)
	for k in 3:
		var g := Basis(Vector3.UP, k * TAU / 3)
		o.quad(o.cor(Color(0.72, 0.16, 0.12)), p + g * Vector3(0.6, 0.6, 0), p + g * Vector3(0.6, 1.5, 0), p + g * Vector3(1.3, 0.7, 0), p + g * Vector3(1.3, 0.0, 0))
		o.quad(o.cor(Color(0.72, 0.16, 0.12)), p + g * Vector3(1.3, 0.0, 0), p + g * Vector3(1.3, 0.7, 0), p + g * Vector3(0.6, 1.5, 0), p + g * Vector3(0.6, 0.6, 0))
	o.colisor(Vector3(1.4, 3.6, 1.4), p + Vector3(0, 1.8, 0))
	letra("MDK-67", p + Vector3(0, 1.9, 0.69), 0.3, 0.0, Color(0.20, 0.18, 0.40), 0)
	o.terminar(self, 70.0)

func _caixas() -> void:
	var o := obra(0)
	o.camada = 16
	for k in 4:
		_caixa_de_mercado(o, Vector3(4.6 + k * 2.6, 0, 5.8), k % 2)
	o.terminar(self, 60.0)
	atendente("gente_5", Vector3(3.75, 0, 5.4), PI / 2)
	ponto(Vector3(5.3, 0.95, 5.8), 2.0, "passar no caixa", func(q): inter.servicos.abrir(q, self, nome))

func _luz() -> void:
	var o := obra(0)
	for x in [-13.7, 0.0, 13.7]:
		for z in [-5.0, 4.4]:
			lampada(o, 0, Vector3(x, 5.4, z), 2.4, 13.5, "", false, Color(1.0, 0.95, 0.84))
			o.torno([[0.05, 0.45], [0.12, 0.4], [0.42, 0.06], [0.42, 0.0]], Vector3(x, 5.2, z), o.cor(Color(0.30, 0.42, 0.36), 0.4), 16)
			o.torno([[0.0, 0.0], [0.38, 0.02], [0.40, 0.03]], Vector3(x, 5.17, z), _luzes[-1][3], 16)
			o.tubo(Vector3(x, 5.6, z), Vector3(x, alto, z), 0.012, o.cor(Color(0.2, 0.2, 0.2)), 4)
	o.terminar(self, 90.0)
