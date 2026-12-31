extends LugarDoTerror
## Hospital Velho: dois andares e um corredor que vai de ponta a ponta. Embaixo, saguão, capela, arquivo,
## enfermaria e necrotério; em cima, cirurgia, isolamento, a sala da janela quebrada e a do diretor.

const C := 1.3             ## meia largura do corredor
const A2 := 3.5            ## piso de cima
const PE := 3.2            ## pé-direito
const T := DIVISA

func montar() -> void:
	caixa_nav = AABB(Vector3(-17.2, -0.4, -7.7), Vector3(34.4, 6.6, 15.4))
	passos.append_array([_corredor, _saguao, _capela, _arquivo, _enfermaria, _escada, _necroterio, _corredor_de_cima, _isolamento, _cirurgia, _janela, _diretor, _luz, assar])

func _corredor() -> void:
	var o := obra(0)
	comodo(o, -w, w, -C, C, 0.0, PE, parede_velha(o), {"s": [[-9.0, 1.5, 0.0, 2.3], [0.0, 3.0, 0.0, 2.6], [8.0, 1.5, 0.0, 2.3]], "n": [[-9.0, 1.6, 0.0, 2.3], [-2.0, 2.0, 0.0, 2.5], [10.0, 1.6, 0.0, 2.3]]})
	_canos(o, PE)
	entulho(o, -w + 0.5, w - 0.5, -1.1, 1.1, 0.0, 70)
	o.peca("wheelchair_01", Vector3(-12.4, 0, 0.55), 1.9, 1.0)
	_maca(o, Vector3(5.2, 0, -0.75), PI / 2 + 0.06)
	sessenta_e_sete(o, Vector3(-w, 1.75, 0), Vector3.RIGHT, 1.3)
	for k in 9:  # 67 pequeno, repetido, cada vez mais apertado
		pichar("67", Vector3(3.0 + k * 0.42, 1.7 + 0.2 * sin(k * 2.0), -C + 0.015), 0.0, 0.16 + 0.05 * (k % 3), 0)
	folha_caida(o, Vector3(-8.25, 0, C + 0.1), -1.9, 1.4)
	folha_caida(o, Vector3(10.8, 0, -C - 0.1), PI + 1.7, 1.5)
	mancha(o, Vector3(11.6, 0, 0.3), 0.5)
	o.terminar(self, 60.0)
	poeira(Vector3(0, 1.6, 0), Vector3(30, 2.4, 2.4))

func _canos(o: ObraLugar, y: float) -> void:
	for k in 2:
		o.tubo(Vector3(-w, y - 0.2 - k * 0.14, -C + 0.14 + k * 0.05), Vector3(w, y - 0.2 - k * 0.14, -C + 0.14 + k * 0.05), 0.045, o.foto("ferrugem", 0.8, Color(0.60, 0.54, 0.48)), 7)
	for k in 9:
		o.caixa(Vector3(0.05, 0.36, 0.2), Vector3(-w + 1.6 + k * 4.0, y - 0.18, -C + 0.1), o.cor(Color(0.16, 0.15, 0.14)), false)

func _maca(o: ObraLugar, p: Vector3, giro: float) -> void:
	var f := o.foto("ferrugem", 0.7, Color(0.62, 0.60, 0.58))
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro), p)
	o.caixa(Vector3(0.62, 0.07, 1.9), Vector3(0, 0.82, 0), f, false)
	o.caixa(Vector3(0.58, 0.08, 1.8), Vector3(0, 0.89, 0), o.cor(Color(0.40, 0.38, 0.32)), false)
	o.caixa(Vector3(0.66, 0.02, 0.9), Vector3(0.02, 0.94, 0.3), o.cor(Color(0.58, 0.55, 0.47)), false)
	o.caixa(Vector3(0.02, 0.4, 0.8), Vector3(0.34, 0.74, 0.34), o.cor(Color(0.58, 0.55, 0.47)), false)
	for x: float in [-0.26, 0.26]:
		for z: float in [-0.75, 0.75]:
			o.tubo(Vector3(x, 0.1, z), Vector3(x, 0.8, z * 0.85), 0.017, f, 5)
			o.torno([[0.0, 0.0], [0.05, 0.02], [0.05, 0.08], [0.0, 0.1]], Vector3(x, 0, z), o.cor(Color(0.08, 0.08, 0.08)), 8)
	o.colisor(Vector3(0.64, 0.95, 1.9), Vector3(0, 0.47, 0))
	o.t = antes

func _saguao() -> void:
	var o := obra(2)
	comodo(o, -3.2, 3.2, C + T, d, 0.0, PE, parede_velha(o, Color(0.70, 0.70, 0.60)), {"n": [[0.0, 3.0, 0.0, 2.6]], "s": da_frente(-3.0, 3.0).filter(func(v): return v[2] < 3.0)})
	var z := float(dados.d) / 2 - PAREDE / 2
	var v: Array = dados.vaos[0]
	batente(o, Vector3(0, 0, z), 0.0, v[1], v[3], o.foto("tabua_velha", 1.3, Color(0.46, 0.40, 0.34)), PAREDE + 0.04)
	var x := PortaLugar.new()
	x.position = Vector3(0, 0, z + 0.02)
	x.montar(self, "trancada", v[1], v[3], 1 << 14, Color(0.44, 0.40, 0.34))
	x.name = "entrada"
	portas.append(x)
	add_child(x)
	_soleira(o, v, z)
	batente(o, Vector3(0, 0, C + T / 2), 0.0, 3.0, 2.6, o.foto("tabua_velha", 1.3, Color(0.46, 0.40, 0.34)), T + 0.04)
	o.camada = 16
	o.balcao(Vector3(-2.0, 0, 3.2), 1.9, o.foto("tabua_velha", 1.3, Color(0.52, 0.46, 0.38)), o.foto("tabua_velha", 1.3, Color(0.40, 0.34, 0.28)), PI / 2 + 0.05)
	o.peca("vintage_grandfather_clock_01", Vector3(2.75, 0, 4.6), -PI / 2, 0.95, true)
	o.peca("WetFloorSign_01", Vector3(1.2, 0.05, 2.6), 0.8, 1.0, false, Vector3(PI / 2, 0, 0))
	entulho(o, -2.9, 2.9, 1.8, 6.8, 0.0, 30)
	letra("SANTA AURORA", Vector3(0, 2.86, C + T + 0.02), 0.3, 0.0, Color(0.42, 0.40, 0.32), 2)
	pichar("ELES DÃO ALTA\nÀS 3h67", Vector3(-3.18, 1.75, 5.4), PI / 2, 0.24, 2)
	o.terminar(self, 60.0)

func _soleira(o: ObraLugar, v: Array, z: float) -> void:
	var sobe: float = dados.piso
	o.colisor(Vector3(v[1] + 0.3, 0.1, 1.1), Vector3(v[0], -sobe / 2 - 0.05, z + PAREDE / 2 + 0.45), 0.0, atan2(sobe + 0.02, 1.0))
	o.quad(o.foto("cimento", 1.6, Color(0.7, 0.7, 0.68)), Vector3(v[0] - v[1] / 2, -sobe, z + PAREDE / 2 + 0.9), Vector3(v[0] - v[1] / 2, 0.004, z - 0.12), Vector3(v[0] + v[1] / 2, 0.004, z - 0.12), Vector3(v[0] + v[1] / 2, -sobe, z + PAREDE / 2 + 0.9))

func _capela() -> void:
	## Banco virado, altar com vela que alguém ainda acende.
	var o := obra(1)
	var m := parede_velha(o, Color(0.70, 0.62, 0.52))
	m.piso = o.foto("tabua_velha", 1.7, Color(0.48, 0.42, 0.36), 0.7)
	m.mat_barra = o.foto("lambri", 1.6, Color(0.42, 0.36, 0.32))
	comodo(o, -w, -3.4, C + T, d, 0.0, PE, m, {"n": [[-9.0, 1.5, 0.0, 2.3]]})
	batente(o, Vector3(-9.0, 0, C + T / 2), 0.0, 1.5, 2.3, o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.30)), T + 0.04)
	o.camada = 16
	for q in [[-7.2, -1.0], [-11.7, -1.0], [-7.2, 1.0], [-10.2, 1.0], [-11.7, 1.0]]:
		o.peca("painted_wooden_bench", Vector3(q[0], 0, 4.4 + q[1] * 1.55), PI / 2 + acaso.randf_range(-0.1, 0.1), 1.3, true)
	o.peca("painted_wooden_bench", Vector3(-8.6, 0.33, 6.2), PI / 2 + 0.5, 1.3, true, Vector3(PI / 2, 0, 0))
	var ax := -15.4
	o.caixa(Vector3(1.0, 0.95, 2.4), Vector3(ax, 0.475, 4.4), o.foto("pedra_velha", 1.4, Color(1.0, 0.96, 0.9)))
	o.caixa(Vector3(1.12, 0.03, 2.0), Vector3(ax, 0.965, 4.4), o.cor(Color(0.42, 0.36, 0.30)), false)
	o.caixa(Vector3(0.09, 1.5, 0.12), Vector3(-w + 0.09, 2.05, 4.4), o.foto("tabua_velha", 1.0, Color(0.36, 0.26, 0.2)), false)
	o.caixa(Vector3(0.09, 0.12, 0.85), Vector3(-w + 0.09, 2.35, 4.4), o.foto("tabua_velha", 1.0, Color(0.36, 0.26, 0.2)), false)
	for k in 7:
		var p := Vector3(ax + 0.2 * (k % 2), 0.98, 3.55 + k * 0.28)
		vela(o, p, 0.1 + 0.05 * (k % 3))
		if k in [1, 3, 4]:
			chama(o, p + Vector3(0, 0.11 + 0.05 * (k % 3), 0))
	o.peca("marble_bust_01", Vector3(-w + 0.6, 0, 6.6), PI / 2 + 0.4, 1.4, true)
	sessenta_e_sete(o, Vector3(-3.4, 1.7, 4.4), Vector3.LEFT, 1.5, 1)
	pichar("REZA BAIXO", Vector3(-11.6, 1.9, d - 0.02), PI, 0.34, 1)
	entulho(o, -w + 0.4, -3.8, 1.9, 6.8, 0.0, 34)
	o.terminar(self, 55.0)

func _arquivo() -> void:
	## Prontuário até o teto. Um deles é de 2067.
	var o := obra(3)
	comodo(o, 3.4, w, C + T, d, 0.0, PE, parede_velha(o, Color(0.62, 0.62, 0.52)), {"n": [[8.0, 1.5, 0.0, 2.3]]})
	batente(o, Vector3(8.0, 0, C + T / 2), 0.0, 1.5, 2.3, o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.30)), T + 0.04)
	for k in 4:
		var x := 5.0 + k * 3.1
		if k == 1:
			x += 0.9
		var p := Vector3(x, 0, 5.0)
		o.caixa(Vector3(0.5, 2.3, 3.4), p + Vector3(0, 1.15, 0), o.cor(Color(0.20, 0.21, 0.19), 0.6))
		for f: float in [-1.0, 1.0]:
			for a in 5:
				o.caixa(Vector3(0.05, 0.03, 3.3), p + Vector3(f * 0.27, 0.12 + a * 0.44, 0), o.cor(Color(0.34, 0.34, 0.30), 0.5), false)
				var z := -1.6
				while z < 1.5:
					var l := acaso.randf_range(0.04, 0.11)
					var h := acaso.randf_range(0.24, 0.36)
					if acaso.randf() < 0.82:
						o.face(p + Vector3(f * (0.262 + acaso.randf() * 0.03), 0.135 + a * 0.44 + h / 2, z + l / 2), Vector3(f, 0, 0), l * 0.9, h, o.cor([Color(0.50, 0.44, 0.32), Color(0.40, 0.33, 0.24), Color(0.56, 0.52, 0.42), Color(0.30, 0.22, 0.18)][acaso.randi() % 4]))
					z += l
	o.camada = 16
	o.peca("metal_office_desk", Vector3(5.2, 0, 2.4), 0.2, 1.0, true)
	o.peca("vintage_suitcase", Vector3(15.6, 0, 2.3), 0.7, 1.0)
	entulho(o, 3.8, w - 0.4, 1.9, 6.8, 0.0, 80)
	sessenta_e_sete(o, Vector3(w, 1.8, 4.2), Vector3.LEFT, 1.4, 2)
	pichar("PACIENTE 67 NUNCA SAIU", Vector3(9.4, 2.55, d - 0.02), PI, 0.3, 3)
	o.terminar(self, 55.0)

func _enfermaria() -> void:
	var o := obra(4)
	comodo(o, -w, -3.4, -d, -C - T, 0.0, PE, parede_velha(o, Color(0.56, 0.68, 0.64)), {"s": [[-9.0, 1.6, 0.0, 2.3]]})
	batente(o, Vector3(-9.0, 0, -C - T / 2), 0.0, 1.6, 2.3, o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.30)), T + 0.04)
	o.camada = 16
	var f := o.foto("ferrugem", 0.7, Color(0.56, 0.52, 0.48))
	for k in 6:
		var p := Vector3(-15.6 + k * 2.2, 0, -5.9)
		if k == 3:
			o.cama_de_ferro(p + Vector3(0.2, 0.35, 0.7), 0.5, f, null, null, 1.2)
		else:
			o.cama_de_ferro(p, acaso.randf_range(-0.08, 0.08), f, o.cor(Color(0.42, 0.38, 0.30)) if k != 1 else null, o.cor(Color(0.50, 0.48, 0.42)) if k == 4 else null)
		if k in [0, 2, 4]:  # cortina rasgada
			for i in 7:
				if i != 3:
					o.caixa(Vector3(0.05, 1.3 + 0.25 * sin(i * 2.3), 0.16), p + Vector3(1.08, 1.45, -0.9 + i * 0.22), o.cor(Color(0.42, 0.46, 0.40)), false)
			o.tubo(p + Vector3(1.08, 2.2, -1.2), p + Vector3(1.08, 2.2, 0.9), 0.012, f, 5)
	o.peca("vintage_crutches_01", Vector3(-3.55, 0, -4.0), -PI / 2, 1.0)
	mancha(o, Vector3(-11.0, 0, -3.2), 0.45)
	entulho(o, -w + 0.4, -3.8, -6.9, -1.9, 0.0, 44)
	pichar("67", Vector3(-7.9, 1.9, -d + 0.02), 0.0, 1.1, 4)
	o.terminar(self, 55.0)

func _escada() -> void:
	## Um vão só, do chão ao forro de cima, com a escada encostada no fundo.
	var o := obra(5)
	var m := parede_velha(o)
	var x0 := -3.2
	var x1 := 6.6
	comodo(o, x0, x1, -d, -C - T, 0.0, A2 + PE, m, {"s": [[-2.0, 2.0, 0.0, 2.5], [5.4, 1.8, A2, A2 + 2.4]]})
	for q in [[-2.0, 0.0, 2.0, 2.5], [5.4, A2, 1.8, 2.4]]:
		batente(o, Vector3(q[0], q[1], -C - T / 2), 0.0, q[2], q[3], o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.30)), T + 0.04)
	var n := 20
	var de := -1.4
	var ate := 4.2
	for k in n:
		var x := lerpf(de, ate, (k + 0.5) / n)
		var y := A2 * (k + 1) / n
		o.caixa(Vector3((ate - de) / n + 0.01, y, 2.0), Vector3(x, y / 2, -d + 1.0), o.foto("cimento", 1.4, Color(0.62, 0.62, 0.58)), false)
		o.caixa(Vector3(0.05, 0.02, 2.0), Vector3(x - (ate - de) / n / 2 + 0.03, y + 0.005, -d + 1.0), o.foto("ferrugem", 0.8, Color(0.5, 0.45, 0.4)), false)
	var comp := Vector2(ate - de, A2).length()
	var inc := atan2(A2, ate - de)
	o.colisor(Vector3(2.0, 0.3, comp), Vector3((de + ate) / 2, A2 / 2, -d + 1.0) + Vector3(sin(inc), -cos(inc), 0) * 0.15, -PI / 2, inc)
	for k in 3:  # cheio por baixo
		o.colisor(Vector3((ate - de) * (3 - k) / 4.0, A2 / 4 * 0.9, 1.9), Vector3(ate - (ate - de) * (3 - k) / 8.0, A2 / 4 * (k + 0.45), -d + 1.0))
	# patamar de cima
	o.caixa(Vector3(x1 - ate, 0.25, -C - T + d), Vector3((ate + x1) / 2, A2 - 0.125, (-C - T - d) / 2), o.foto("cimento", 1.4, Color(0.62, 0.62, 0.58)))
	var f := o.foto("ferrugem", 0.8, Color(0.55, 0.5, 0.45))
	o.tubo(Vector3(de, 0.95, -d + 2.0), Vector3(ate, A2 + 0.95, -d + 2.0), 0.03, f, 7)
	for k in 11:
		var q := k / 10.0
		o.tubo(Vector3(lerpf(de, ate, q), A2 * q, -d + 2.0), Vector3(lerpf(de, ate, q), A2 * q + 0.95, -d + 2.0), 0.014, f, 5)
	var g := obra(5)  # corrimão segura a turma, mas não o inspetor, que corta a quina rente a ele
	g.camada = 16
	g.colisor(Vector3(0.08, 1.0, comp * 0.8), Vector3((de + ate) / 2, A2 / 2 + 0.5, -d + 2.02) + Vector3(cos(inc), sin(inc), 0) * comp * 0.1, -PI / 2, inc)
	o.tubo(Vector3(ate, A2 + 0.95, -d + 2.0), Vector3(ate, A2 + 0.95, -C - T), 0.03, f, 7)
	for k in 8:
		o.tubo(Vector3(ate, A2, -d + 2.0 + k * 0.5), Vector3(ate, A2 + 0.95, -d + 2.0 + k * 0.5), 0.014, f, 5)
	g.colisor(Vector3(0.08, 1.0, d - C - T - 2.0), Vector3(ate, A2 + 0.5, (-d + 2.0 - C - T) / 2))
	g.terminar(self, 55.0)
	sessenta_e_sete(o, Vector3(0.6, 4.2, -d), Vector3.BACK, 2.0)
	entulho(o, x0 + 0.3, x1 - 0.3, -4.8, -1.9, 0.0, 22)
	o.terminar(self, 55.0)

func _necroterio() -> void:
	## Gavetas de inox, uma entreaberta, e a mesa de pedra com ralo.
	var o := obra(6)
	var m := parede_velha(o, Color(0.52, 0.60, 0.62), Color(0.50, 0.58, 0.58))
	m.barra = 2.2
	comodo(o, 6.8, w, -d, -C - T, 0.0, PE, m, {"s": [[10.0, 1.6, 0.0, 2.3]]})
	batente(o, Vector3(10.0, 0, -C - T / 2), 0.0, 1.6, 2.3, o.foto("ferrugem", 1.0, Color(0.5, 0.48, 0.45)), T + 0.04)
	var inox := o.cor(Color(0.48, 0.50, 0.50), 0.32)
	o.colisor(Vector3(1.0, 2.2, 5.0), Vector3(w - 0.45, 1.1, -4.4))
	for a in 3:
		for k in 5:
			var p := Vector3(w - 0.92, 0.4 + a * 0.72, -6.55 + k * 1.0)
			if a == 0 and k == 2:  # a de número 67 está aberta, e vazia
				o.caixa(Vector3(1.9, 0.05, 0.8), p + Vector3(-0.9, -0.2, 0), inox, false)
				o.caixa(Vector3(0.05, 0.62, 0.92), p + Vector3(-1.86, 0, 0), inox, false)
				o.face(p + Vector3(0.0, 0, 0), Vector3.LEFT, 0.9, 0.62, o.cor(Color(0.01, 0.01, 0.01)))
				o.colisor(Vector3(1.9, 0.6, 0.9), p + Vector3(-0.95, 0, 0))
				letra("67", p + Vector3(-1.9, 0.12, 0), 0.2, -PI / 2, Color(0.10, 0.08, 0.08), 6)
				continue
			o.caixa(Vector3(0.06, 0.64, 0.92), p, inox, false)
			o.caixa(Vector3(0.05, 0.05, 0.26), p + Vector3(-0.05, 0.0, 0), o.cor(Color(0.24, 0.25, 0.25), 0.3), false)
			o.caixa(Vector3(0.01, 0.1, 0.16), p + Vector3(-0.036, 0.2, 0), o.cor(Color(0.55, 0.52, 0.44)), false)
	o.caixa(Vector3(0.95, 2.3, 5.2), Vector3(w - 0.4, 1.12, -4.4), o.cor(Color(0.20, 0.22, 0.22), 0.5), false)
	for k in 2:
		var p := Vector3(8.9 + k * 3.0, 0, -4.9)
		o.torno([[0.3, 0.0], [0.24, 0.1], [0.2, 0.7], [0.3, 0.8]], p, o.foto("azulejo_branco", 0.8, Color(0.55, 0.60, 0.58)), 12)
		o.caixa(Vector3(0.9, 0.09, 2.1), p + Vector3(0, 0.85, 0), o.foto("granilite", 1.2, Color(0.62, 0.64, 0.62), 0.35))
		for s: float in [-1.0, 1.0]:
			o.caixa(Vector3(0.05, 0.06, 2.1), p + Vector3(s * 0.43, 0.92, 0), o.foto("granilite", 1.2, Color(0.62, 0.64, 0.62), 0.35), false)
		o.colisor(Vector3(0.5, 0.8, 0.5), p + Vector3(0, 0.4, 0))
		if k == 0:
			o.caixa(Vector3(0.56, 0.24, 1.7), p + Vector3(0, 1.0, 0), o.cor(Color(0.50, 0.48, 0.42)), false)  # lençol com alguma coisa embaixo
			o.torno([[0.0, 0.0], [0.15, 0.04], [0.14, 0.18], [0.0, 0.26]], p + Vector3(0, 0.96, -0.78), o.cor(Color(0.50, 0.48, 0.42)), 10)
		mancha(o, p + Vector3(0.7, 0, 0.6), 0.32)
	o.camada = 16
	o.peca("steel_frame_shelves_01", Vector3(7.6, 0, -6.8), 0.0, 1.0, true)
	entulho(o, 7.2, 14.6, -6.9, -1.9, 0.0, 24)
	pichar("CONTA DE NOVO", Vector3(9.6, 2.5, -d + 0.02), 0.0, 0.34, 6)
	o.terminar(self, 55.0)

func _corredor_de_cima() -> void:
	var o := obra(7)
	comodo(o, -w, w, -C, C, A2, A2 + PE, parede_velha(o, Color(0.66, 0.60, 0.56)), {"s": [[-9.0, 1.5, A2, A2 + 2.3], [8.0, 1.6, A2, A2 + 2.3]], "n": [[-9.0, 1.7, A2, A2 + 2.3], [5.4, 1.8, A2, A2 + 2.4], [10.0, 1.5, A2, A2 + 2.3]]})
	_canos(o, A2 + PE)
	entulho(o, -w + 0.5, w - 0.5, -1.1, 1.1, A2, 60)
	_maca(o, Vector3(-5.0, A2, 0.8), PI / 2 - 0.1)
	folha_caida(o, Vector3(-9.8, A2 + 0.03, -0.9), 0.3, 1.5, 2.2, PI / 2 - 0.02)
	o.peca("vintage_suitcase", Vector3(13.0, A2, 0.8), 2.0, 1.0)
	sessenta_e_sete(o, Vector3(w, A2 + 1.8, 0), Vector3.LEFT, 1.4, 1)
	pichar("ANDA. NÃO CORRE.", Vector3(-1.4, A2 + 1.9, C - 0.015), PI, 0.36, 7)
	for k in 14:
		o.caixa(Vector3(0.018, 0.16 + 0.03 * (k % 3), 0.01), Vector3(12.0 + (k % 7) * 0.07 + (k / 7) * 0.7, A2 + 1.6, -C + 0.008), o.cor(Color(0.10, 0.08, 0.07)), false)  # dias contados na parede
	o.terminar(self, 60.0)
	poeira(Vector3(0, A2 + 1.6, 0), Vector3(30, 2.4, 2.4))

func _isolamento() -> void:
	## Três celas de parede acolchoada, sem porta.
	var o := obra(6)
	comodo(o, -w, -3.4, C + T, d, A2, A2 + PE, parede_velha(o, Color(0.60, 0.58, 0.48)), {"n": [[-9.0, 1.5, A2, A2 + 2.3]]})
	batente(o, Vector3(-9.0, A2, C + T / 2), 0.0, 1.5, 2.3, o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.30)), T + 0.04)
	var couro := o.cor(Color(0.44, 0.40, 0.30), 0.7)
	for k in 4:
		var x := -w + 0.1 + k * 4.4
		if k > 0:
			o.caixa(Vector3(0.24, PE, 3.4), Vector3(x, A2 + PE / 2, d - 1.7), o.foto("descascada", 2.4, Color(0.60, 0.58, 0.48)))
	for k in 3:
		for i in 6:
			for a in 4:
				o.caixa(Vector3(0.6, 0.6, 0.12), Vector3(-w + 0.85 + k * 4.4 + i * 0.63, A2 + 0.36 + a * 0.63, d - 0.07), couro, false)
		if k != 1:
			for i in 9:  # grade
				o.tubo(Vector3(-w + 0.5 + k * 4.4 + i * 0.25, A2, d - 3.4), Vector3(-w + 0.5 + k * 4.4 + i * 0.25, A2 + PE, d - 3.4), 0.018, o.foto("ferrugem", 0.7, Color(0.5, 0.45, 0.4)), 5)
			o.colisor(Vector3(2.2, PE, 0.08), Vector3(-w + 1.5 + k * 4.4, A2 + PE / 2, d - 3.4))
	o.camada = 16
	o.cama_de_ferro(Vector3(-10.8, A2, 5.6), 0.2, o.foto("ferrugem", 0.7, Color(0.56, 0.52, 0.48)), o.cor(Color(0.40, 0.36, 0.28)))
	o.peca("painted_wooden_chair_01", Vector3(-14.4, A2, 5.3), PI + 0.4, 1.0, true)
	pichar("67 67 67 67\n67 67 67 67\n67 67 67 6", Vector3(-14.5, A2 + 1.7, d - 0.15), PI, 0.32, 6, Color(0.10, 0.03, 0.03))
	entulho(o, -w + 0.4, -3.8, 1.9, 3.4, A2, 26)
	o.terminar(self, 55.0)

func _cirurgia() -> void:
	## Mesa no meio, foco de luz de seis lâmpadas (duas funcionam) e bandeja.
	var o := obra(3)
	var m := parede_velha(o, Color(0.50, 0.62, 0.58), Color(0.46, 0.58, 0.52))
	m.barra = 2.0
	comodo(o, -w, -3.4, -d, -C - T, A2, A2 + PE, m, {"s": [[-9.0, 1.7, A2, A2 + 2.3]]})
	batente(o, Vector3(-9.0, A2, -C - T / 2), 0.0, 1.7, 2.3, o.foto("ferrugem", 1.0, Color(0.5, 0.48, 0.45)), T + 0.04)
	var p := Vector3(-10.4, A2, -4.5)
	var f := o.foto("ferrugem", 0.7, Color(0.62, 0.60, 0.58))
	o.torno([[0.34, 0.0], [0.3, 0.1], [0.12, 0.16], [0.12, 0.72], [0.24, 0.8]], p, f, 12)
	for q in [[0.0, 0.88, 0.75], [-0.86, 0.94, 0.62], [0.82, 0.86, 0.62]]:
		o.caixa(Vector3(0.8 if q[0] != 0.0 else 0.84, 0.09, q[2]), p + Vector3(q[0], q[1], 0), o.cor(Color(0.24, 0.22, 0.20), 0.5), false)
	o.colisor(Vector3(2.4, 0.95, 0.7), p + Vector3(0, 0.47, 0))
	for s: float in [-1.0, 1.0]:  # correias
		o.caixa(Vector3(0.09, 0.015, 0.8), p + Vector3(s * 0.4, 0.935, 0), o.cor(Color(0.28, 0.16, 0.10)), false)
	mancha(o, p + Vector3(0.3, 0, 0.9), 0.6)
	var q := p + Vector3(0, 2.05, 0)
	o.tubo(q + Vector3(0, 0.1, 0), q + Vector3(0, PE - 2.05, 0), 0.04, f, 8)
	o.torno([[0.72, 0.0], [0.7, 0.12], [0.2, 0.22], [0.0, 0.22]], q, f, 22)
	for k in 6:
		var a := TAU * k / 6
		o.torno([[0.0, -0.01], [0.15, -0.01], [0.16, 0.01]], q + Vector3(cos(a) * 0.45, 0.0, sin(a) * 0.45), ObraLugar.brilho(Color(0.95, 1.0, 0.86)) if k < 2 else o.cor(Color(0.16, 0.17, 0.16), 0.2), 12)
	o.camada = 16
	o.mesa(p + Vector3(1.9, 0, 0.3), Vector3(0.5, 0.85, 0.7), o.cor(Color(0.42, 0.43, 0.43), 0.3), f)
	for k in 6:
		o.caixa(Vector3(0.02, 0.008, 0.2 + 0.02 * k), p + Vector3(1.75 + k * 0.06, 0.862, 0.3), o.cor(Color(0.60, 0.61, 0.60), 0.25), false, 0.1 * k)
	o.peca("medical_box", p + Vector3(-2.6, 0, -2.2), 0.3, 1.2)
	o.peca("steel_frame_shelves_01", Vector3(-15.9, A2, -4.6), PI / 2, 1.0, true)
	for k in 9:
		o.torno([[0.05, 0.0], [0.055, 0.12], [0.03, 0.16], [0.03, 0.19]], Vector3(-15.9, A2 + 0.93, -5.2 + k * 0.14), o.cor(Color(0.25, 0.32, 0.22), 0.15), 8)
	pichar("ELE AINDA OPERA", Vector3(-10.4, A2 + 2.55, -d + 0.02), 0.0, 0.42, 3)
	entulho(o, -w + 0.4, -3.8, -6.9, -1.9, A2, 28)
	o.terminar(self, 55.0)

func _janela() -> void:
	## A sala por onde se entra voando: vidro no chão e o vento.
	var o := obra(1)
	var v: Array = dados.vaos[1]
	comodo(o, 3.4, w, C + T, d, A2, A2 + PE, parede_velha(o, Color(0.60, 0.68, 0.70)), {"n": [[8.0, 1.6, A2, A2 + 2.3]], "s": [v]})
	batente(o, Vector3(8.0, A2, C + T / 2), 0.0, 1.6, 2.3, o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.30)), T + 0.04)
	var z := float(dados.d) / 2 - PAREDE / 2
	batente(o, Vector3(v[0], 0, z), 0.0, v[1], v[3], o.foto("tabua_velha", 1.3, Color(0.46, 0.42, 0.36)), PAREDE + 0.04, v[2])
	var vi := ObraLugar.vidro()
	for k in 9:  # dentes de vidro no caixilho
		var x: float = v[0] - v[1] / 2 + 0.05 + k * v[1] / 9.0
		for y: Array in [[v[3] - 0.02, -0.25], [v[2] + 0.02, 0.14]]:
			var h: float = y[1] * (0.4 + 0.6 * absf(sin(k * 2.7)))
			o.quad(vi, Vector3(x, y[0], z), Vector3(x + 0.12, y[0] + h, z), Vector3(x + 0.25, y[0], z), Vector3(x + 0.25, y[0], z))
			o.quad(vi, Vector3(x + 0.25, y[0], z), Vector3(x + 0.12, y[0] + h, z), Vector3(x, y[0], z), Vector3(x, y[0], z))
	for k in 26:  # cacos
		var p := Vector3(v[0] + acaso.randf_range(-1.3, 1.3), A2 + 0.01, d - acaso.randf_range(0.2, 1.6))
		var r := acaso.randf_range(0.03, 0.1)
		o.quad(o.cor(Color(0.42, 0.50, 0.52), 0.1), p, p + Vector3(r, 0.005, -r), p + Vector3(r * 1.6, 0, r * 0.4), p + Vector3(r * 1.6, 0, r * 0.4))
	o.camada = 16
	o.cama_de_ferro(Vector3(13.6, A2, 5.9), PI, o.foto("ferrugem", 0.7, Color(0.56, 0.52, 0.48)), o.cor(Color(0.42, 0.38, 0.30)))
	o.cama_de_ferro(Vector3(15.6, A2, 5.9), PI, o.foto("ferrugem", 0.7, Color(0.56, 0.52, 0.48)), null)
	o.peca("wheelchair_01", Vector3(9.6, A2, 5.2), PI - 0.5, 1.0)
	sessenta_e_sete(o, Vector3(3.4, A2 + 1.7, 4.4), Vector3.RIGHT, 1.6, 2)
	entulho(o, 3.8, w - 0.4, 1.9, 6.4, A2, 40)
	o.terminar(self, 55.0)

func _diretor() -> void:
	var o := obra(4)
	var m := parede_velha(o, Color(0.60, 0.48, 0.42))
	m.mat_barra = o.foto("lambri", 1.6, Color(0.44, 0.36, 0.32))
	m.piso = o.foto("tabua_velha", 1.7, Color(0.50, 0.42, 0.36), 0.7)
	comodo(o, 6.8, w, -d, -C - T, A2, A2 + PE, m, {"s": [[10.0, 1.5, A2, A2 + 2.3]]})
	batente(o, Vector3(10.0, A2, -C - T / 2), 0.0, 1.5, 2.3, o.foto("tabua_velha", 1.3, Color(0.42, 0.36, 0.30)), T + 0.04)
	o.camada = 16
	var p := Vector3(12.6, A2, -5.2)
	o.peca("metal_office_desk", p, 0.0, 1.0, true)
	o.peca("ArmChair_01", p + Vector3(0.1, 0, -1.2), 0.3, 0.9, true)
	o.peca("wooden_bookshelf_worn", Vector3(7.8, A2, -d + 0.3), 0.0, 1.0, true)
	o.peca("wooden_bookshelf_worn", Vector3(9.3, A2, -d + 0.3), 0.0, 1.0, true)
	o.peca("vintage_grandfather_clock_01", Vector3(w - 0.35, A2, -3.0), -PI / 2, 1.0, true)
	o.caixa(Vector3(0.05, 1.3, 1.0), Vector3(6.84, A2 + 1.8, -4.6), o.foto("tabua_velha", 1.0, Color(0.36, 0.26, 0.2)), false)
	o.face(Vector3(6.87, A2 + 1.8, -4.6), Vector3.RIGHT, 0.8, 1.1, o.cor(Color(0.14, 0.13, 0.12)))
	letra("DIRETOR", Vector3(6.9, A2 + 1.1, -4.6), 0.1, PI / 2, Color(0.55, 0.46, 0.25), 4)
	pichar("ALTA NEGADA", Vector3(12.6, A2 + 2.0, -d + 0.02), 0.0, 0.5, 4)
	entulho(o, 7.2, w - 0.4, -6.9, -1.9, A2, 34)
	o.terminar(self, 55.0)

func _luz() -> void:
	## Quase nada: uma lâmpada com mau contato, a vela da capela e o foco da cirurgia.
	var o := obra(0)
	lampada(o, 0, Vector3(9.6, PE, 0.0), 0.9, 6.0, "tubo", true, Color(0.72, 1.0, 0.80), PI / 2)
	o.terminar(self, 50.0)
	o = obra(1)
	lampada(o, 1, Vector3(-15.1, 1.75, 4.4), 0.75, 5.0, "", true, Color(1.0, 0.58, 0.24))
	o.terminar(self, 50.0)
	o = obra(3)
	lampada(o, 3, Vector3(-10.4, A2 + 2.4, -4.5), 0.8, 4.2, "", false, Color(0.85, 1.0, 0.80))
	o.terminar(self, 50.0)
