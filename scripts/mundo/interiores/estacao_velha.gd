extends LugarDoTerror
## Estação velha: saguão com o quadro de partidas parado, bilheteria e, pelo alçapão do canto, o túnel onde
## o último trem ficou.

const S := -2.8              ## divisa da bilheteria
const B := -10.0             ## piso do túnel

func montar() -> void:
	caixa_nav = AABB(Vector3(-18.0, B - 0.4, -12.0), Vector3(29.0, 3.4, 12.0))
	passos.append_array([_saguao, _bilheteria, _tunel, _trem, _casa_de_maquinas, _escadas, _luz, assar])

func _saguao() -> void:
	var o := obra(0)
	var m := parede_velha(o, Color(0.66, 0.60, 0.46), Color(0.48, 0.52, 0.42))
	m.piso = o.foto("ceramica", 1.8, Color(0.50, 0.46, 0.40), 0.6)
	m.teto = o.foto("tabua_velha", 1.6, Color(0.40, 0.34, 0.28))
	comodo(o, S + 0.2, w, -d, d, 0.0, alto, m, {"s": da_frente(S, INF), "o": [[-2.6, 1.1, 0.0, 2.1], [1.0, 2.2, 1.05, 2.1]]})
	var z := float(dados.d) / 2 - PAREDE / 2
	var mad := o.foto("tabua_velha", 1.3, Color(0.42, 0.40, 0.32))
	for v in dados.vaos:
		if v[0] > S:
			batente(o, Vector3(v[0], 0, z), 0.0, v[1], v[3], mad, PAREDE + 0.04, v[2])
	folha_caida(o, Vector3(0.5, 0, z), 2.0, 0.88, 2.5)   # as folhas da entrada, penduradas
	folha_caida(o, Vector3(2.3, 0.02, z - 0.1), 1.9, 0.88, 2.5, 0.12)
	_tabuas(o, 7.0, z)
	var v0: Array = dados.vaos[0]
	var sobe: float = dados.piso
	o.colisor(Vector3(v0[1] + 0.3, 0.1, 1.1), Vector3(v0[0], -sobe / 2 - 0.05, z + PAREDE / 2 + 0.45), 0.0, atan2(sobe + 0.02, 1.0))
	o.camada = 16
	for q in [[3.6, -1.0, 0.0], [6.4, 1.6, 0.2], [3.0, 2.6, PI + 0.1]]:
		o.peca("painted_wooden_bench", Vector3(q[0], 0, q[1]), q[2], 1.5, true)
	o.peca("vintage_suitcase", Vector3(4.5, 0, -0.5), 0.5, 1.0)
	o.peca("vintage_suitcase", Vector3(4.8, 0.05, 0.1), 1.9, 1.0, false, Vector3(PI / 2, 0, 0))
	o.peca("vintage_grandfather_clock_01", Vector3(0.2, 0, -d + 0.3), 0.0, 1.0, true)
	# quadro de partidas
	o.caixa(Vector3(3.4, 1.1, 0.09), Vector3(4.2, 2.6, -d + 0.05), o.cor(Color(0.05, 0.05, 0.05)), false)
	letra("DESTINO          HORA     SITUAÇÃO\nMANDRAKE        22:00    ATRASADO\nCEBOLA            03:67    NO LUGAR\nNÃO CONSTA      --:--    VEM VINDO", Vector3(4.2, 2.6, -d + 0.1), 0.15, 0.0, Color(0.62, 0.56, 0.38), 0)
	sessenta_e_sete(o, Vector3(w, 1.7, 0.8), Vector3.LEFT, 1.7)
	pichar("O DAS 22 AINDA VEM", Vector3(-0.8, 1.7, -d + 0.02), 0.0, 0.26, 0)
	entulho(o, S + 0.6, w - 0.4, -d + 0.4, d - 0.4, 0.0, 46)
	o.terminar(self, 60.0)
	poeira(Vector3(4, 1.6, 0), Vector3(12, 2.6, 7))

func _tabuas(o: ObraLugar, x: float, z: float) -> void:
	for k in 3:
		o.caixa(Vector3(1.75, 0.2, 0.05), Vector3(x, 1.32 + k * 0.44, z - PAREDE / 2 - 0.02), o.foto("madeira", 1.2, Color(0.50, 0.42, 0.34)), false, 0.0)
	o.colisor(Vector3(1.5, 1.5, 0.1), Vector3(x, 1.75, z))

func _bilheteria() -> void:
	var o := obra(1)
	var m := parede_velha(o, Color(0.52, 0.58, 0.46), Color(0.44, 0.40, 0.32))
	m.mat_barra = o.foto("lambri", 1.6, Color(0.44, 0.40, 0.34))
	m.piso = o.foto("tabua_velha", 1.6, Color(0.46, 0.38, 0.32))
	comodo(o, -w, S, -d, d, 0.0, alto, m, {"s": da_frente(-INF, S), "l": [[-2.6, 1.1, 0.0, 2.1], [1.0, 2.2, 1.05, 2.1]]})
	var mad := o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.28))
	batente(o, Vector3(S + 0.1, 0, -2.6), PI / 2, 1.1, 2.1, mad, DIVISA + 0.04)
	batente(o, Vector3(S + 0.1, 0, 1.0), PI / 2, 2.2, 2.1, mad, DIVISA + 0.06, 1.05)
	batente(o, Vector3(-5.0, 0, float(dados.d) / 2 - PAREDE / 2), 0.0, 1.5, 2.5, mad, PAREDE + 0.04, 1.0)
	_tabuas(o, -5.0, float(dados.d) / 2 - PAREDE / 2)
	for k in 9:  # grade do guichê
		o.tubo(Vector3(S + 0.1, 1.05, -0.02 + k * 0.255), Vector3(S + 0.1, 2.1, -0.02 + k * 0.255), 0.012, o.foto("ferrugem", 0.7, Color(0.55, 0.48, 0.38)), 5)
	o.colisor(Vector3(0.1, 1.1, 2.2), Vector3(S + 0.1, 1.6, 1.0))
	o.camada = 16
	o.balcao(Vector3(S - 0.45, 0, 1.0), 2.4, mad, o.foto("tabua_velha", 1.3, Color(0.34, 0.28, 0.22)), -PI / 2, 1.0, 0.6)
	o.peca("CashRegister_01", Vector3(S - 0.45, 1.0, 1.6), -PI / 2, 0.75)
	for a in 8:  # bilhetes nos escaninhos
		for k in 14:
			o.caixa(Vector3(0.2, 0.02, 0.02), Vector3(-9.6 + k * 0.24, 1.2 + a * 0.16, -d + 0.14), mad, false)
			if acaso.randf() < 0.6:
				o.caixa(Vector3(0.12, 0.07, 0.05), Vector3(-9.6 + k * 0.24, 1.245 + a * 0.16, -d + 0.09), o.cor([Color(0.58, 0.50, 0.34), Color(0.46, 0.28, 0.22), Color(0.36, 0.42, 0.34)][acaso.randi() % 3]), false)
	o.caixa(Vector3(3.6, 1.4, 0.04), Vector3(-8.0, 1.8, -d + 0.03), o.foto("tabua_velha", 1.3, Color(0.30, 0.24, 0.20)), false)
	o.peca("metal_office_desk", Vector3(-8.6, 0, 2.6), 0.1, 1.0, true)
	o.peca("painted_wooden_chair_01", Vector3(-8.4, 0, 1.6), 0.4, 1.0, true)
	o.peca("drawer_cabinet", Vector3(-w + 0.35, 0, 0.0), PI / 2, 1.0, true)
	pichar("ASSENTO 67\nJÁ VENDIDO", Vector3(-w + 0.02, 2.1, -2.2), PI / 2, 0.28, 1)
	entulho(o, -w + 0.4, S - 0.4, -d + 0.4, d - 0.4, 0.0, 34)
	o.terminar(self, 55.0)

func _tunel() -> void:
	var o := obra(2)
	var pedra := o.foto("pedra_velha", 2.2, Color(1.0, 0.98, 0.94))
	var chao := o.foto("brita", 2.0, Color(0.62, 0.60, 0.56))
	var x0 := -17.0
	var x1 := 10.0
	var z0 := -8.0
	var z1 := -0.8
	o.pe = B
	o.quad(chao, Vector3(x0, B, z0), Vector3(x1, B, z0), Vector3(x1, B, z1), Vector3(x0, B, z1))
	o.colisor(Vector3(x1 - x0 + 1, 0.4, z1 - z0 + 1), Vector3((x0 + x1) / 2, B - 0.2, (z0 + z1) / 2))
	o.caixa(Vector3(x1 - x0, 0.32, 1.7), Vector3((x0 + x1) / 2, B + 0.16, z1 - 0.85), o.foto("cimento", 1.6, Color(0.55, 0.55, 0.52)))  # plataforma
	o.quad(o.cor(Color(0.42, 0.34, 0.10)), Vector3(x0, B + 0.325, z1 - 1.7), Vector3(x1, B + 0.325, z1 - 1.7), Vector3(x1, B + 0.325, z1 - 1.55), Vector3(x0, B + 0.325, z1 - 1.55))
	var m := {"parede": pedra, "barra": 0.0, "rodape": o.foto("cimento", 1.6, Color(0.4, 0.4, 0.38))}
	pano(o, "n", x0, x1, z0, z1, B, B + 2.6, m, [[-14.6, 1.6, B, B + 2.2]])
	pano(o, "s", x0, x1, z0, z1, B, B + 2.6, m)
	arco(o, x0, x1, z0, z1, B + 2.6, 1.7, pedra)
	o.colisor(Vector3(x1 - x0, 0.3, z1 - z0), Vector3((x0 + x1) / 2, B + 4.4, (z0 + z1) / 2))
	for s in [[x1, "l"], [x0, "o"]]:  # as duas pontas desabadas
		pano(o, s[1], x0, x1, z0, z1, B, B + 4.4, m)
		for k in 16:
			var r := acaso.randf_range(0.35, 0.95)
			o.torno([[0.0, -r * 0.6], [r * 0.8, -r * 0.4], [r, 0.1 * r], [r * 0.6, r * 0.6], [0.0, r * 0.75]], Vector3(s[0] - signf(s[0]) * acaso.randf_range(0.2, 1.3), B + acaso.randf_range(0.1, 1.9) * (1.0 if k % 2 else 0.3), acaso.randf_range(z0 + 0.6, z1 - 2.6)), o.foto("pedra_velha", 1.2, Color(0.9, 0.88, 0.84)), 6)
	for k in 6:  # costela de tijolo
		var x := x0 + 2.4 + k * 4.4
		for s: float in [z0 + 0.12, z1 - 0.12]:
			o.caixa(Vector3(0.5, 2.7, 0.26), Vector3(x, B + 1.35, s), o.foto("tijolo", 1.6, Color(0.60, 0.52, 0.48)), false)
	for s: float in [-4.85, -3.35]:  # trilho e dormente
		o.caixa(Vector3(x1 - x0, 0.12, 0.07), Vector3((x0 + x1) / 2, B + 0.14, s), o.foto("ferrugem", 0.8, Color(0.55, 0.48, 0.42)), false)
	for k in 38:
		o.caixa(Vector3(0.22, 0.09, 2.4), Vector3(x0 + 0.4 + k * 0.71, B + 0.045, -4.1), o.foto("tabua_velha", 1.0, Color(0.36, 0.30, 0.26)), false)
	sessenta_e_sete(o, Vector3(5.4, B + 1.6, z1), Vector3.FORWARD, 1.6, 1)
	sessenta_e_sete(o, Vector3(-3.0, B + 1.5, z0), Vector3.BACK, 1.8, 2)
	letra("CEBOLA", Vector3(1.0, B + 2.1, z1 - 0.02), 0.5, PI, Color(0.44, 0.42, 0.34), 2)
	pichar("NÃO OLHA PELA JANELA DO TREM", Vector3(-9.0, B + 1.5, z1 - 0.02), PI, 0.3, 2)
	entulho(o, x0 + 0.5, x1 - 0.5, z0 + 0.4, z1 - 2.0, B, 60)
	o.terminar(self, 60.0)
	sombra_de_cima(x0, x1, z0, z1, B + 5.2)
	poeira(Vector3(-3, B + 1.6, -4), Vector3(24, 2.8, 6))

func _trem() -> void:
	## O vagão do último trem: dá para olhar para dentro. É melhor não.
	var o := obra(2)
	var p := Vector3(-6.4, B + 0.2, -4.1)
	var lata := o.foto("ferrugem", 1.6, Color(0.46, 0.50, 0.42))
	var esc := o.foto("ferrugem", 1.2, Color(0.34, 0.24, 0.20))
	o.colisor(Vector3(8.2, 3.0, 2.3), p + Vector3(0, 1.5, 0))
	o.caixa(Vector3(8.2, 0.3, 2.2), p + Vector3(0, 0.75, 0), esc, false)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(8.2, 0.85, 0.07), p + Vector3(0, 1.3, s * 1.1), lata, false)
		o.caixa(Vector3(8.2, 0.35, 0.07), p + Vector3(0, 2.7, s * 1.1), lata, false)
		o.caixa(Vector3(8.2, 0.12, 0.09), p + Vector3(0, 1.62, s * 1.1), o.cor(Color(0.44, 0.38, 0.22)), false)
		for k in 8:
			o.caixa(Vector3(0.18 if k in [0, 7] else 0.1, 0.9, 0.07), p + Vector3(-4.0 + k * 8.0 / 7, 2.12, s * 1.1), lata, false)
		for k in 7:
			if k != 4:
				o.face(p + Vector3(-3.43 + k * 8.0 / 7, 2.12, s * 1.1), Vector3(0, 0, s), 1.05, 0.84, o.cor(Color(0.03, 0.035, 0.035), 0.12))
		for q: float in [-2.6, 2.6]:
			for r: float in [-0.5, 0.5]:
				o.caixa(Vector3(0.7, 0.62, 0.1), p + Vector3(q + r, 0.31, s * 0.75), esc, false)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.07, 2.1, 2.2), p + Vector3(s * 4.1, 1.85, 0), lata, false)
		o.face(p + Vector3(s * 4.14, 2.0, 0), Vector3(s, 0, 0), 0.8, 1.6, o.cor(Color(0.02, 0.02, 0.02)))
	o.caixa(Vector3(8.4, 0.1, 2.4), p + Vector3(0, 2.92, 0), esc, false)
	# quem está sentado lá dentro é só um casaco. Provavelmente.
	o.torno([[0.0, 0.0], [0.22, 0.02], [0.24, 0.4], [0.1, 0.55], [0.13, 0.62], [0.13, 0.76], [0.0, 0.86]], p + Vector3(1.15, 1.45, -0.7), o.cor(Color(0.05, 0.045, 0.045)), 10)
	letra("067", p + Vector3(-2.9, 2.7, 1.15), 0.24, 0.0, Color(0.55, 0.50, 0.34), 2)
	o.terminar(self, 55.0)

func _casa_de_maquinas() -> void:
	var o := obra(3)
	var m := {"piso": o.foto("cimento", 1.6, Color(0.45, 0.45, 0.42)), "teto": o.foto("cimento", 2.0, Color(0.4, 0.4, 0.38)), "parede": o.foto("tijolo", 1.8, Color(0.56, 0.50, 0.46)), "barra": 0.0}
	comodo(o, -17.0, -11.8, -11.6, -8.2, B, B + 2.7, m, {"s": [[-14.6, 1.6, B, B + 2.2]]})
	batente(o, Vector3(-14.6, B, -8.1), 0.0, 1.6, 2.2, o.foto("ferrugem", 1.0, Color(0.5, 0.45, 0.4)), 0.26)
	o.camada = 16
	o.peca("barrel_03", Vector3(-12.4, B, -11.0), 0.3, 1.0, true)
	o.peca("barrel_03", Vector3(-13.1, B, -11.1), 1.3, 1.0, true)
	o.peca("metal_toolbox", Vector3(-16.4, B, -8.8), 0.8, 1.0)
	o.mesa(Vector3(-15.0, B, -11.0), Vector3(1.6, 0.8, 0.7), o.foto("tabua_velha", 1.2, Color(0.44, 0.36, 0.30)), o.foto("tabua_velha", 1.2, Color(0.36, 0.30, 0.26)))
	o.caixa(Vector3(1.0, 1.2, 0.2), Vector3(-12.9, B + 1.5, -11.5), o.foto("ferrugem", 0.9, Color(0.40, 0.44, 0.40)), false)
	for k in 4:
		vela(o, Vector3(-15.5 + k * 0.32, B + 0.8, -11.05), 0.06 + 0.04 * (k % 3))
	chama(o, Vector3(-15.18, B + 0.9, -11.05))
	pichar("67\nDEGRAUS\nEU CONTEI 68", Vector3(-16.98, B + 1.5, -10.0), PI / 2, 0.26, 3)
	o.terminar(self, 50.0)
	sombra_de_cima(-17.0, -11.8, -11.6, -8.2, B + 3.4)

func _escadas() -> void:
	## O alçapão no saguão e a escada de mão que chega na plataforma.
	var o := obra(0)
	var a: Vector3 = Vector3(8.6, 0, -3.1)
	o.caixa(Vector3(1.3, 0.05, 1.3), a + Vector3(0, 0.02, 0), o.foto("ferrugem", 0.9, Color(0.42, 0.38, 0.34)), false)
	o.quad(o.cor(Color(0.0, 0.0, 0.0)), a + Vector3(-0.5, 0.05, 0.5), a + Vector3(-0.5, 0.05, -0.5), a + Vector3(0.5, 0.05, -0.5), a + Vector3(0.5, 0.05, 0.5))
	o.caixa(Vector3(1.05, 1.05, 0.05), a + Vector3(0, 0.55, -0.62), o.foto("tabua_velha", 1.0, Color(0.44, 0.36, 0.28)), false)
	for s: float in [-0.22, 0.22]:
		o.tubo(a + Vector3(s, 0.03, 0.4), a + Vector3(s, 0.75, 0.42), 0.02, o.foto("ferrugem", 0.7, Color(0.5, 0.45, 0.4)), 6)
	o.terminar(self, 50.0)
	var b := obra(2)
	b.peca("wooden_ladder", Vector3(8.8, B + 0.32, -1.1), 0.0, 1.0)
	b.quad(b.cor(Color(0.10, 0.12, 0.13)), Vector3(8.3, B + 4.1, -2.4), Vector3(9.3, B + 4.1, -2.4), Vector3(9.3, B + 4.1, -1.4), Vector3(8.3, B + 4.1, -1.4))
	b.terminar(self, 50.0)
	ponto(a + Vector3(0, 0.4, 0.3), 1.7, "descer pelo alçapão", func(q): inter.levar(q, to_global(Vector3(8.0, B + 0.32, -2.0))))
	ponto(Vector3(8.8, B + 1.2, -1.3), 1.7, "subir", func(q): inter.levar(q, to_global(Vector3(8.6, 0.0, -2.0))))

func _luz() -> void:
	var o := obra(0)
	lampada(o, 0, Vector3(4.6, alto, 0.6), 0.7, 5.5, "bulbo", true, Color(1.0, 0.78, 0.46))
	o.terminar(self, 50.0)
	o = obra(2)
	lampada(o, 2, Vector3(3.0, B + 4.0, -3.4), 0.8, 6.5, "bulbo", true, Color(0.80, 1.0, 0.70))
	o.terminar(self, 50.0)
	o = obra(3)
	lampada(o, 3, Vector3(-15.2, B + 1.6, -10.7), 0.6, 4.0, "", true, Color(1.0, 0.58, 0.24))
	o.terminar(self, 50.0)
