extends Lugar
## Lan house do Danilo: baias com monitor de tubo, o servidor piscando atrás e um cabo que atravessa tudo.

func montar() -> void:
	passos.append_array([_casca, _baias.bind(0), _baias.bind(1), _servidor, _balcao, _luz])

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("linoleo", 1.8, Color(0.52, 0.56, 0.66), 0.5), "teto": o.foto("teto", 3.0, Color(0.80, 0.82, 0.86)), "parede": o.foto("reboco", 2.6, Color(0.52, 0.62, 0.74)), "barra": 1.0, "mat_barra": o.foto("reboco", 2.6, Color(0.24, 0.30, 0.42)), "rodape": o.cor(Color(0.22, 0.75, 0.42), 0.5)}, {"s": da_frente()})
	frente(o, 0, Color(0.20, 0.22, 0.26), o.cor(Color(0.16, 0.18, 0.22), 0.4))
	o.terminar(self, 90.0)

func _baias(lado: int) -> void:
	## Duas fileiras de mesa com divisória. Cada tela mostra uma coisa.
	var o := obra(0)
	o.camada = 16
	var s := -1.0 if lado == 0 else 1.0
	var tampo := o.foto("madeira", 1.2, Color(0.66, 0.60, 0.56), 0.5)
	var perna := o.cor(Color(0.13, 0.14, 0.16), 0.5)
	for k in 5:
		var z := -3.6 + k * 1.25
		var p := Vector3(s * (w - 0.42), 0, z)
		o.mesa(p, Vector3(0.8, 0.74, 1.2), tampo, perna)
		o.caixa(Vector3(0.8, 0.5, 0.03), p + Vector3(0, 0.98, 0.61), o.cor(Color(0.20, 0.26, 0.36), 0.6), false)
		_monitor(o, p + Vector3(s * 0.12, 0.74, 0), -s * PI / 2, k + lado * 5)
		o.caixa(Vector3(0.17, 0.02, 0.42), p + Vector3(-s * 0.24, 0.75, 0.02), o.cor(Color(0.78, 0.76, 0.68), 0.6), false)
		for i in 4:
			o.caixa(Vector3(0.026, 0.012, 0.37), p + Vector3(-s * (0.18 + i * 0.038), 0.765, 0.02), o.cor(Color(0.60, 0.58, 0.52), 0.6), false)
		o.torno([[0.022, 0.0], [0.028, 0.012], [0.018, 0.03], [0.0, 0.034]], p + Vector3(-s * 0.24, 0.74, -0.33), o.cor(Color(0.78, 0.76, 0.68), 0.5), 8)
		o.caixa(Vector3(0.44, 0.42, 0.19), p + Vector3(s * 0.05, 0.22, 0.42), o.cor(Color(0.76, 0.74, 0.66), 0.6), false)
		o.caixa(Vector3(0.012, 0.02, 0.02), p + Vector3(-s * 0.176, 0.32, 0.42), ObraLugar.brilho(Color(0.35, 1.0, 0.5)), false)
		if k != 2 or lado == 0:
			o.cadeira_giratoria(Vector3(s * (w - 1.35), 0, z + acaso.randf_range(-0.1, 0.1)), s * PI / 2 + acaso.randf_range(-0.4, 0.4), Color(0.16, 0.42, 0.30) if (k + lado) % 3 else Color(0.62, 0.16, 0.14))
	o.terminar(self, 50.0)

func _monitor(o: ObraLugar, p: Vector3, giro: float, n: int) -> void:
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro), p)
	var bege := o.cor(Color(0.80, 0.77, 0.68), 0.6)
	o.torno([[0.13, 0.0], [0.12, 0.02], [0.05, 0.03], [0.05, 0.06]], Vector3(0, 0, -0.02), bege, 12)
	o.caixa(Vector3(0.46, 0.40, 0.10), Vector3(0, 0.26, 0.06), bege, false)
	o.caixa(Vector3(0.36, 0.31, 0.24), Vector3(0, 0.26, -0.10), o.cor(Color(0.66, 0.63, 0.55), 0.6), false)
	var fundo_: Color = [Color(0.05, 0.10, 0.07), Color(0.10, 0.26, 0.50), Color(0.05, 0.05, 0.08), Color(0.42, 0.22, 0.10)][n % 4]
	o.face(Vector3(0, 0.27, 0.112), Vector3.BACK, 0.37, 0.29, ObraLugar.brilho(fundo_))
	match n % 4:
		0:  # terminal
			for i in 8:
				var l := 0.06 + fposmod(n * 0.07 + i * 0.113, 0.24)
				o.face(Vector3(-0.17 + l / 2, 0.39 - i * 0.032, 0.114), Vector3.BACK, l, 0.012, ObraLugar.brilho(Color(0.35, 0.95, 0.48)))
		1:  # janelas
			for i in 3:
				o.face(Vector3(-0.07 + i * 0.06, 0.32 - i * 0.05, 0.114 + i * 0.002), Vector3.BACK, 0.19, 0.12, ObraLugar.brilho(Color(0.88, 0.88, 0.84)))
				o.face(Vector3(-0.07 + i * 0.06, 0.372 - i * 0.05, 0.115 + i * 0.002), Vector3.BACK, 0.19, 0.018, ObraLugar.brilho(Color(0.16, 0.28, 0.66)))
		2:  # jogo de corrida
			o.face(Vector3(0, 0.35, 0.113), Vector3.BACK, 0.37, 0.12, ObraLugar.brilho(Color(0.85, 0.45, 0.30)))
			o.quad(ObraLugar.brilho(Color(0.22, 0.22, 0.26)), Vector3(-0.16, 0.128, 0.114), Vector3(-0.02, 0.29, 0.114), Vector3(0.02, 0.29, 0.114), Vector3(0.16, 0.128, 0.114))
			o.face(Vector3(0.03, 0.165, 0.116), Vector3.BACK, 0.07, 0.04, ObraLugar.brilho(Color(0.95, 0.85, 0.2)))
		3:  # planilha de cebola
			for i in 6:
				var h := 0.04 + fposmod(i * 0.37 + n * 0.2, 0.17)
				o.face(Vector3(-0.14 + i * 0.056, 0.14 + h / 2, 0.114), Vector3.BACK, 0.036, h, ObraLugar.brilho(Color(0.90, 0.72, 0.90)))
	o.t = antes

func _servidor() -> void:
	## O armário do Danilo, com mais luz piscando do que precisa, e os cabos.
	var o := obra(0)
	for k in 3:
		var p := Vector3(-4.6 + k * 0.95, 0, -d + 0.5)
		o.caixa(Vector3(0.86, 2.1, 0.8), p + Vector3(0, 1.05, 0), o.cor(Color(0.07, 0.08, 0.09), 0.4))
		for a in 9:
			var y := 0.22 + a * 0.21
			o.caixa(Vector3(0.72, 0.17, 0.03), p + Vector3(0, y, 0.40), o.cor(Color(0.17, 0.19, 0.22), 0.35), false)
			for i in 5:
				o.caixa(Vector3(0.02, 0.02, 0.01), p + Vector3(-0.28 + i * 0.05, y + 0.03, 0.42), ObraLugar.brilho([Color(0.3, 1.0, 0.5), Color(0.3, 1.0, 0.5), Color(1.0, 0.6, 0.2), Color(0.3, 0.7, 1.0)][(a * 3 + i + k) % 4]), false)
	var c := [Color(0.16, 0.40, 0.80), Color(0.85, 0.72, 0.14), Color(0.75, 0.16, 0.14), Color(0.2, 0.6, 0.3)]
	for k in 8:  # cabo que sobe e corre pelo teto
		var x := -4.9 + k * 0.28
		var ant := Vector3(x, 2.1, -d + 0.4)
		for q in [Vector3(x, alto - 0.12, -d + 0.35 + k * 0.03), Vector3(x + (w - 1.4 if k % 2 else -1.0), alto - 0.10 - 0.03 * (k % 3), -d + 0.7 + k * 0.05), Vector3((w - 0.5) * (1.0 if k % 2 else -1.0), alto - 0.1, 2.0 - k * 0.3)]:
			o.tubo(ant, q, 0.012, o.cor(c[k % 4], 0.5), 4)
			ant = q
	letra("NÃO DESLIGUE.\nSÉRIO, KEVIN.", Vector3(-3.65, 2.4, -d + 0.05), 0.17, 0.0, Color(0.95, 0.85, 0.40), 0)
	o.caixa(Vector3(2.4, 1.3, 0.05), Vector3(0.9, 1.95, -d + 0.04), o.cor(Color(0.88, 0.87, 0.80)), false)
	letra("REGRAS DA CASA\n1. SENHA NÃO SE PEDE\n2. LANCHE LONGE DO TECLADO\n3. QUEM PERDE, PAGA\n4. O MAPA DA ESCOLA NÃO EXISTE", Vector3(0.9, 1.95, -d + 0.075), 0.145, 0.0, Color(0.14, 0.18, 0.28), 0)
	o.terminar(self, 55.0)

func _balcao() -> void:
	var o := obra(0)
	o.camada = 16
	o.balcao(Vector3(3.6, 0, -4.1), 3.4, o.cor(Color(0.18, 0.22, 0.30), 0.5), o.cor(Color(0.24, 0.72, 0.42), 0.35), 0.0, 1.05, 0.7, o.cor(Color(0.10, 0.12, 0.16), 0.5))
	o.peca("classic_laptop", Vector3(3.3, 1.05, -4.1), PI, 1.0)
	_monitor(o, Vector3(4.5, 1.05, -4.1), PI, 0)
	_monitor(o, Vector3(2.4, 1.05, -4.2), PI + 0.3, 4)
	for k in 4:  # salgadinho e fone pendurado
		o.caixa(Vector3(0.16, 0.24, 0.06), Vector3(2.35 + k * 0.2, 1.75, -d + 0.1), o.cor([Color(0.85, 0.30, 0.10), Color(0.90, 0.70, 0.10), Color(0.30, 0.55, 0.20), Color(0.55, 0.25, 0.55)][k], 0.4), false)
	letra("LAN DO DANILO", Vector3(4.0, 2.6, -d + 0.06), 0.36, 0.0, Color(0.40, 1.0, 0.58), -1, 10)
	# ilha do meio: a mesa do campeonato
	for k in 2:
		o.mesa(Vector3(0, 0, 0.0 + k * 1.3), Vector3(1.5, 0.74, 1.2), o.foto("madeira", 1.2, Color(0.66, 0.60, 0.56), 0.5), o.cor(Color(0.13, 0.14, 0.16), 0.5))
		for s: float in [-1.0, 1.0]:
			_monitor(o, Vector3(s * 0.28, 0.74, k * 1.3), s * PI / 2, k * 2 + int(s > 0.0) + 1)
			o.cadeira_giratoria(Vector3(s * 1.25, 0, k * 1.3), -s * PI / 2, Color(0.16, 0.30, 0.52))
	o.terminar(self, 50.0)
	atendente("gente_3", Vector3(3.6, 0, -5.0), 0.0)
	ponto(Vector3(3.6, 0.95, -3.4), 2.4, func(q): return "pedir uma máquina" if to_local(q.global_position).z > -4.0 else "", func(q): inter.servicos.abrir(q, self, "lan"))

func _luz() -> void:
	var o := obra(0)
	for x in [-3.8, 3.8]:
		lampada(o, 0, Vector3(x, alto, 2.6), 2.2, 9.0, "tubo", false, Color(0.80, 0.92, 1.0), PI / 2)
	lampada(o, 0, Vector3(0.0, alto, -1.6), 2.2, 9.0, "tubo", false, Color(0.85, 0.95, 1.0))
	lampada(o, 0, Vector3(-3.6, 2.2, -4.4), 0.8, 4.0, "", false, Color(0.35, 1.0, 0.55))
	o.terminar(self, 55.0)

