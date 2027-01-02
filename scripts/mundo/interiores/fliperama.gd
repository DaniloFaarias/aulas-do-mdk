extends Lugar
## Fliperama: carpete, neon e fileira de máquina com jogo inventado. Cinco das do fundo funcionam.

const JOGOS := [["CEBOLA NA TÁBUA", Color(0.42, 0.72, 0.30)], ["INSPETOR 67", Color(0.70, 0.18, 0.16)], ["LAJE KOMBAT NÃO", Color(0.86, 0.52, 0.14)], ["PIPA ZERO", Color(0.20, 0.50, 0.80)], ["BUSÃO CIRCULAR", Color(0.86, 0.74, 0.20)], ["CAPELA 2", Color(0.45, 0.25, 0.60)], ["DOMINÓ TURBO", Color(0.20, 0.60, 0.54)]]

func montar() -> void:
	passos.append_array([_casca, _neon])
	for k in 5:
		passos.append(_fileira.bind(k))
	passos.append_array([_balcao, _sinuca_e_futebol, _luz])

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, w, -d, d, 0.0, alto, {"piso": o.foto("tapete", 1.6, Color(0.70, 0.62, 1.0)), "teto": o.cor(Color(0.24, 0.20, 0.32)), "parede": o.foto("reboco", 2.6, Color(0.58, 0.46, 0.80)), "barra": 1.2, "mat_barra": o.foto("lambri", 1.6, Color(0.42, 0.34, 0.46)), "rodape": o.cor(Color(0.10, 0.08, 0.12))}, {"s": da_frente()})
	frente(o, 0, Color(0.24, 0.20, 0.34), o.cor(Color(0.20, 0.16, 0.28), 0.4))
	for x in [-6.0, 6.0]:
		o.caixa(Vector3(0.55, alto, 0.55), Vector3(x, alto / 2, 0.0), o.foto("lambri", 1.6, Color(0.42, 0.34, 0.46)))
	for k in 60:  # respingo colorido do carpete
		var r := acaso.randf_range(0.05, 0.16)
		var p := Vector3(acaso.randf_range(-w + 0.4, w - 0.4), 0.004 + k * 0.0002, acaso.randf_range(-d + 0.4, d - 0.4))
		var c: Color = [Color(0.75, 0.25, 0.50), Color(0.25, 0.60, 0.65), Color(0.80, 0.62, 0.20)][k % 3]
		if k % 2:
			o.disco(Vector2(r, r), p, o.cor(c), 10)
		else:
			var g := Basis(Vector3.UP, acaso.randf() * TAU)
			o.quad(o.cor(c), p + g * Vector3(-r * 2, 0, 0.03), p + g * Vector3(-r * 2, 0, -0.03), p + g * Vector3(r * 2, 0, -0.03), p + g * Vector3(r * 2, 0, 0.03))
	o.terminar(self, 110.0)

func _neon() -> void:
	## Tubo aceso correndo a sala, e o letreiro do fundo.
	var o := obra(0)
	for q in [[2.95, Color(1.0, 0.28, 0.62)], [3.15, Color(0.25, 0.85, 1.0)]]:
		var m := ObraLugar.brilho(q[1])
		var y: float = q[0]
		o.tubo(Vector3(-w + 0.07, y, -d + 0.07), Vector3(w - 0.07, y, -d + 0.07), 0.022, m, 6)
		o.tubo(Vector3(-w + 0.07, y, -d + 0.07), Vector3(-w + 0.07, y, d - 0.07), 0.022, m, 6)
		o.tubo(Vector3(w - 0.07, y, -d + 0.07), Vector3(w - 0.07, y, d - 0.07), 0.022, m, 6)
	letra("FLIPERAMA DO MDK", Vector3(0, 2.35, -d + 0.08), 0.62, 0.0, Color(1.0, 0.80, 0.35), -1, 18)
	o.terminar(self, 80.0)

func _fileira(k: int) -> void:
	var o := obra(0)
	match k:
		0:
			for i in 8:
				_maquina(o, Vector3(-w + 0.5, 0, -6.6 + i * 1.32), PI / 2, i)
		1:
			for i in 8:
				_maquina(o, Vector3(w - 0.5, 0, -6.6 + i * 1.32), -PI / 2, i + 3)
		2, 3:  # costas com costas no meio
			var x := -4.2 if k == 2 else 4.2
			for i in 5:
				_maquina(o, Vector3(x - 0.42, 0, -5.6 + i * 1.15), -PI / 2, i + k)
				_maquina(o, Vector3(x + 0.42, 0, -5.6 + i * 1.15), PI / 2, i + k * 2)
		4:
			for i in 7:
				_maquina(o, Vector3(-3.3 + i * 1.1, 0, -d + 0.5), 0.0, i)
	o.terminar(self, 60.0)
	if k == 4:
		var m := ponto(Vector3(-3.3, 0.95, -d + 1.3), 1.5, "jogar Cebola na Tábua (%s)" % Estilo.dinheiro(int(Servicos.carregar().fliperama.preco)), func(q): inter.jogo_da_cebola.abrir(q, self))
		m.name = "maquina"
		for q in [[1, "inspetor_67"], [3, "pipa_zero"], [4, "busao_circular"], [5, "capela_2"]]:
			var j := ponto(Vector3(-3.3 + q[0] * 1.1, 0.95, -d + 1.3), 1.5, "jogar %s (%s)" % [MaquinaTela.dados_de(q[1]).titulo, Estilo.dinheiro(int(Servicos.carregar().minijogos.preco))], func(p): inter.maquina.abrir(p, self, q[1]))
			j.name = "maquina_" + q[1]

func _maquina(o: ObraLugar, p: Vector3, giro: float, n: int) -> void:
	## Gabinete de perfil recortado: base, painel inclinado, tela funda, testeira acesa.
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro), p)
	var j: Array = JOGOS[n % JOGOS.size()]
	var c: Color = j[1]
	var lado := o.cor(c.darkened(0.45), 0.5)
	var preto := o.cor(Color(0.07, 0.07, 0.08), 0.5)
	var perfil := [Vector2(-0.40, 0.0), Vector2(0.36, 0.0), Vector2(0.36, 0.78), Vector2(0.44, 0.88), Vector2(0.42, 0.98), Vector2(0.10, 1.06), Vector2(-0.02, 1.58), Vector2(0.24, 1.70), Vector2(0.24, 1.92), Vector2(-0.40, 1.92)]
	for s: float in [-1.0, 1.0]:  # lateral: leque de triângulos em dois pedaços
		var x := s * 0.36
		for q in [[0, 1, 2, 5], [2, 3, 4, 5], [0, 5, 6, 9], [6, 7, 8, 9]]:
			var v: Array = q.map(func(i): return Vector3(x, perfil[i].y, perfil[i].x))
			if s < 0.0:
				o.quad(lado, v[1], v[0], v[3], v[2])
			else:
				o.quad(lado, v[0], v[1], v[2], v[3])
		o.caixa(Vector3(0.02, 0.9, 0.05), Vector3(x * 1.01, 1.0, -0.25), o.cor(c.lightened(0.2), 0.4), false)
	var tira := func(a: Vector2, b: Vector2, m: Material) -> void:
		o.quad(m, Vector3(-0.36, a.y, a.x), Vector3(-0.36, b.y, b.x), Vector3(0.36, b.y, b.x), Vector3(0.36, a.y, a.x))
	tira.call(perfil[1], perfil[2], o.cor(c.darkened(0.3), 0.5))
	tira.call(perfil[2], perfil[3], preto)
	tira.call(perfil[3], perfil[4], o.cor(Color(0.6, 0.6, 0.62), 0.3))
	tira.call(perfil[4], perfil[5], preto)
	tira.call(perfil[5], perfil[6], preto)
	tira.call(perfil[6], perfil[7], preto)
	tira.call(perfil[8], perfil[9], preto)
	# testeira e tela
	o.quad(ObraLugar.brilho(c.lightened(0.15)), Vector3(-0.35, 1.71, 0.243), Vector3(-0.35, 1.91, 0.243), Vector3(0.35, 1.91, 0.243), Vector3(0.35, 1.71, 0.243))
	var nn := Vector3(0, 0.12, 0.52).normalized()
	var em_ := func(x: float, y: float, f: float) -> Vector3: return Vector3(x, 1.09 + y * 0.46, 0.093 - y * 0.106) + nn * f
	o.quad(ObraLugar.brilho(Color(0.03, 0.05, 0.12)), em_.call(-0.29, 0, 0.006), em_.call(-0.29, 1, 0.006), em_.call(0.29, 1, 0.006), em_.call(0.29, 0, 0.006))
	for i in 7:  # o jogo na tela, em blocos
		var x := -0.24 + fposmod(n * 0.37 + i * 0.19, 0.44)
		var y := fposmod(n * 0.23 + i * 0.31, 0.8) + 0.05
		var a := 0.03 + 0.05 * float((i + n) % 3)
		o.quad(ObraLugar.brilho([c.lightened(0.3), Color(1.0, 0.9, 0.4), Color(0.4, 0.9, 1.0)][i % 3]), em_.call(x, y, 0.01), em_.call(x, y + 0.09, 0.01), em_.call(x + a, y + 0.09, 0.01), em_.call(x + a, y, 0.01))
	o.quad(ObraLugar.brilho(c.darkened(0.1)), em_.call(-0.29, 0.0, 0.009), em_.call(-0.29, 0.07, 0.009), em_.call(0.29, 0.07, 0.009), em_.call(0.29, 0.0, 0.009))
	# manche e botões
	o.tubo(Vector3(-0.18, 1.01, 0.26), Vector3(-0.18, 1.12, 0.27), 0.009, o.cor(Color(0.7, 0.7, 0.7), 0.3), 5)
	o.torno([[0.0, 0.0], [0.024, 0.01], [0.024, 0.035], [0.0, 0.045]], Vector3(-0.18, 1.11, 0.27), o.cor(Color(0.80, 0.12, 0.10), 0.25), 8)
	for i in 4:
		o.torno([[0.024, 0.0], [0.02, 0.018], [0.0, 0.02]], Vector3(0.02 + (i % 2) * 0.09, 1.005 + 0.022 * (i / 2), 0.33 - (i / 2) * 0.09), o.cor([Color(0.9, 0.75, 0.15), Color(0.15, 0.5, 0.85), Color(0.85, 0.2, 0.15), Color(0.2, 0.7, 0.3)][i], 0.25), 8)
	o.caixa(Vector3(0.24, 0.26, 0.02), Vector3(0, 0.42, 0.365), preto, false)
	for s: float in [-0.055, 0.055]:
		o.caixa(Vector3(0.03, 0.06, 0.02), Vector3(s, 0.46, 0.377), ObraLugar.brilho(Color(0.95, 0.35, 0.12)), false)
	o.colisor(Vector3(0.74, 1.92, 0.84), Vector3(0, 0.96, 0.0))
	var l := letra(j[0], o.t * Vector3(0, 1.81, 0.255), 0.082 if j[0].length() < 13 else 0.064, giro, Color(0.08, 0.05, 0.10), -1, 0)
	l.visibility_range_end = 16.0
	o.t = antes

func _balcao() -> void:
	var o := obra(0)
	o.camada = 16
	o.balcao(Vector3(8.6, 0, 4.6), 4.4, o.foto("lambri", 1.5, Color(0.55, 0.42, 0.52)), o.cor(Color(0.72, 0.24, 0.48), 0.3), PI)
	o.peca("CashRegister_01", Vector3(7.2, 1.05, 4.6), 0.0, 0.72)
	# vitrine de prêmio na parede
	for a in 3:
		o.caixa(Vector3(3.6, 0.04, 0.34), Vector3(9.6, 1.2 + a * 0.5, 7.4 + 1.13), o.foto("madeira", 1.0, Color(0.55, 0.40, 0.50)), false)
		for k in 8:
			var c: Color = JOGOS[(k + a * 3) % 7][1]
			o.torno([[0.0, 0.0], [0.09, 0.04], [0.1, 0.12], [0.06, 0.2], [0.085, 0.27], [0.06, 0.34], [0.0, 0.36]], Vector3(8.1 + k * 0.43, 1.22 + a * 0.5, 8.53), o.cor(c.lightened(0.2)), 10)
	letra("67 FICHAS = 1 URSO.  1 FICHA = 1 OLHAR DE PENA.", Vector3(9.4, 2.78, d - 0.04), 0.15, PI, Color(1.0, 0.9, 0.6), 0)
	o.terminar(self, 50.0)
	atendente("gente_12", Vector3(8.6, 0, 5.6), PI)
	ponto(Vector3(8.6, 0.95, 3.9), 2.2, "falar com o caixa", func(q): avisar(q, "As do fundo funcionam: Cebola na Tábua, Inspetor 67, Pipa Zero, Busão Circular e Capela 2. As outras estão de enfeite desde 2004."))

func _sinuca_e_futebol() -> void:
	## Pebolim e hóquei de mesa perto da vitrine.
	var o := obra(0)
	o.camada = 16
	var p := Vector3(-8.6, 0, 5.0)
	o.mesa(p, Vector3(1.5, 0.86, 0.8), o.cor(Color(0.12, 0.44, 0.24), 0.7), o.foto("madeira", 1.0, Color(0.50, 0.30, 0.20)))
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(1.5, 0.16, 0.05), p + Vector3(0, 0.93, s * 0.39), o.foto("madeira", 1.0, Color(0.50, 0.30, 0.20)), false)
		o.caixa(Vector3(0.05, 0.16, 0.8), p + Vector3(s * 0.74, 0.93, 0), o.foto("madeira", 1.0, Color(0.50, 0.30, 0.20)), false)
	for k in 6:
		var x := -0.58 + k * 0.232
		o.tubo(p + Vector3(x, 0.98, -0.62), p + Vector3(x, 0.98, 0.62), 0.01, o.cor(Color(0.75, 0.75, 0.75), 0.25), 5)
		for i in 3:
			o.caixa(Vector3(0.05, 0.13, 0.035), p + Vector3(x, 0.94, -0.22 + i * 0.22), o.cor(Color(0.76, 0.14, 0.12) if k % 2 else Color(0.14, 0.26, 0.60), 0.4), false)
	var q := Vector3(-4.4, 0, 5.2)
	o.caixa(Vector3(2.2, 0.72, 1.15), q + Vector3(0, 0.40, 0), o.cor(Color(0.18, 0.16, 0.34), 0.4))
	o.caixa(Vector3(2.06, 0.02, 1.0), q + Vector3(0, 0.77, 0), o.cor(Color(0.86, 0.92, 0.98), 0.15), false)
	o.caixa(Vector3(0.03, 0.006, 1.0), q + Vector3(0, 0.782, 0), o.cor(Color(0.75, 0.15, 0.12)), false)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(2.2, 0.1, 0.06), q + Vector3(0, 0.80, s * 0.54), ObraLugar.brilho(Color(0.30, 0.75, 0.95)), false)
		o.torno([[0.07, 0.0], [0.07, 0.03], [0.03, 0.035], [0.025, 0.08], [0.0, 0.085]], q + Vector3(s * 0.7, 0.78, s * 0.2), o.cor(Color(0.85, 0.25, 0.20), 0.3), 12)
	for k in 6:
		o.peca("metal_stool_02", Vector3(-w + 1.55, 0, -6.6 + k * 1.75), k * 0.7, 1.0)
	o.terminar(self, 50.0)

func _luz() -> void:
	var o := obra(0)
	for q in [[-8.4, -3.0, Color(0.95, 0.45, 0.85)], [8.4, -3.0, Color(0.45, 0.75, 1.0)], [0.0, -4.6, Color(1.0, 0.72, 0.45)], [-7.0, 5.0, Color(1.0, 0.85, 0.68)], [7.6, 5.0, Color(1.0, 0.85, 0.68)], [0.0, 5.0, Color(0.85, 0.65, 1.0)]]:
		lampada(o, 0, Vector3(q[0], alto, q[1]), 3.0, 11.0, "", false, q[2])
		o.torno([[0.09, 0.0], [0.11, -0.14], [0.0, -0.14]], Vector3(q[0], alto, q[1]), _luzes[-1][3], 12)
	o.terminar(self, 60.0)
