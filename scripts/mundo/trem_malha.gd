class_name TremMalha
extends RefCounted
## Desenha a locomotiva, o carro de passageiros e a gôndola. y = 0 é o topo do trilho e -z é a frente.

const LARG := 2.9
const PISO := 0.72
const TETO := 3.50           ## por cima do teto, no meio
const PORTAS := [-3.15, 3.15]
const VAO := 1.35            ## largura da porta

static func _truque(m: Molde, z: float) -> void:
	## As rodas e a armação delas.
	var ferro := Molde.tinta("", Color(0.12, 0.115, 0.11), 1.0, 0.7, 0.2)
	var aco := Molde.tinta("", Color(0.42, 0.41, 0.40), 1.0, 0.35, 0.7)
	for dz: float in [-0.95, 0.95]:
		for x: float in [-0.75, 0.75]:
			m.cano(Vector3(x - 0.07, 0.42, z + dz), Vector3(x + 0.07, 0.42, z + dz), 0.42, aco, 18)
		m.cano(Vector3(-0.75, 0.42, z + dz), Vector3(0.75, 0.42, z + dz), 0.07, ferro)
	for x: float in [-1.02, 1.02]:
		m.caixa(Vector3(0.16, 0.24, 2.7), Vector3(x, 0.46, z), ferro, false)
		m.caixa(Vector3(0.2, 0.3, 0.5), Vector3(x, 0.46, z), ferro, false)
	m.caixa(Vector3(1.9, 0.2, 0.5), Vector3(0, 0.55, z), ferro, false)

static func _engate(m: Molde, comp: float) -> void:
	var ferro := Molde.tinta("", Color(0.10, 0.10, 0.10), 1.0, 0.7, 0.2)
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.26, 0.22, 0.6), Vector3(0, 0.62, e * (comp / 2 + 0.22)), ferro, false)
		m.cano(Vector3(0.5, 0.6, e * comp / 2), Vector3(0.42, 0.32, e * (comp / 2 + 0.36)), 0.03, ferro, 6)

static func _teto(m: Molde, mat: Material, z0: float, z1: float, larg: float, beira: float, sobe: float, dentro := false) -> void:
	var l := []
	for z: float in [z0, z1]:
		var p := PackedVector3Array()
		for i in 15:
			var a := PI * i / 14.0
			p.append(Vector3(cos(a) * larg / 2, beira + pow(sin(a), 0.7) * sobe, z))
		l.append(p)
	m.costura(mat, l, not dentro)
	for q in 2:
		var p: PackedVector3Array = l[q]
		for i in 14:
			var meio := Vector3(0, beira, p[0].z)
			if q == 0:
				m.quad(mat, meio, p[i], p[i + 1], p[i + 1])
			else:
				m.quad(mat, meio, p[i + 1], p[i], p[i])

# ---------- carro de passageiros ----------

static func passageiros(pai: Node3D, comp: float, cores: Dictionary, luz: Material) -> Array:
	## Devolve as portas: [nó, lado, z fechada, para onde corre].
	var m := Molde.new()
	var lata := Molde.tinta("zinco", Color(cores.passageiros).srgb_to_linear().linear_to_srgb() * 2.1, 1.5, 0.55)
	var liso := Molde.tinta("pintura", Color(cores.passageiros) * 1.35, 0.35, 0.6)
	var faixa := Molde.tinta("pintura", Color(cores.faixa) * 1.5, 0.35, 0.55)
	var cinza := Molde.tinta("zinco", Color(1.0, 1.02, 1.0), 0.9, 0.75)
	var forro := Molde.tinta("", Color(0.72, 0.71, 0.65), 1.0, 0.8)
	var chao := Molde.tinta("cimento", Color(0.55, 0.52, 0.48), 0.8, 0.9)
	var escuro := Molde.tinta("", Color(0.09, 0.09, 0.09), 1.0, 0.8)
	var banco := Molde.tinta("", Color(0.16, 0.33, 0.40), 1.0, 0.55)
	var cano := Molde.tinta("", Color(0.78, 0.62, 0.16), 1.0, 0.4)
	var h := comp / 2
	var x := LARG / 2
	m.caixa(Vector3(LARG - 0.04, 0.16, comp), Vector3(0, PISO - 0.085, 0), escuro, false)
	m.quad(chao, Vector3(-x, PISO + 0.002, h), Vector3(-x, PISO + 0.002, -h), Vector3(x, PISO + 0.002, -h), Vector3(x, PISO + 0.002, h))
	# trechos de parede entre as portas
	var cortes := [-h]
	for z: float in PORTAS:
		cortes.append_array([z - VAO / 2, z + VAO / 2])
	cortes.append(h)
	for e: float in [-1.0, 1.0]:
		for k in range(0, cortes.size(), 2):
			var a: float = cortes[k]
			var b: float = cortes[k + 1]
			var z := (a + b) / 2
			var c := b - a
			m.caixa(Vector3(0.10, 0.42, c), Vector3(e * (x - 0.05), PISO - 0.05 - 0.16, z), escuro, false)
			m.caixa(Vector3(0.10, 0.62, c), Vector3(e * (x - 0.05), PISO + 0.31, z), lata, false)
			m.caixa(Vector3(0.12, 0.24, c), Vector3(e * (x - 0.05), PISO + 0.74, z), faixa, false)
			m.caixa(Vector3(0.10, 0.42, c), Vector3(e * (x - 0.05), 2.76, z), liso, false)
			m.caixa(Vector3(0.13, 0.07, c), Vector3(e * (x - 0.05), 2.52, z), liso, false)
			var n := maxi(1, roundi(c / 1.35))
			for i in n + 1:  # montante entre janelas
				var zz := clampf(a + c * i / n, a + 0.06, b - 0.06)
				m.caixa(Vector3(0.11, 1.0, 0.12), Vector3(e * (x - 0.05), 2.06, zz), liso, false)
			m.quad(Molde.vidro(Color(0.11, 0.15, 0.15, 0.36)), Vector3(e * (x - 0.05), 1.58, a), Vector3(e * (x - 0.05), 2.5, a), Vector3(e * (x - 0.05), 2.5, b), Vector3(e * (x - 0.05), 1.58, b))
			m.cano(Vector3(e * (x - 0.05), 2.18, a), Vector3(e * (x - 0.05), 2.18, b), 0.018, escuro, 6)
			if c > 1.6:  # banco corrido e cano para segurar
				m.caixa(Vector3(0.46, 0.07, c - 0.5), Vector3(e * (x - 0.36), PISO + 0.45, z), banco, false)
				m.caixa(Vector3(0.06, 0.42, c - 0.5), Vector3(e * (x - 0.14), PISO + 0.70, z), banco, false)
				m.caixa(Vector3(0.36, 0.36, 0.06), Vector3(e * (x - 0.34), PISO + 0.22, z - c / 2 + 0.35), escuro, false)
				m.caixa(Vector3(0.36, 0.36, 0.06), Vector3(e * (x - 0.34), PISO + 0.22, z + c / 2 - 0.35), escuro, false)
			for q: float in ([a + 0.12, b - 0.12] if absf(a) < h and absf(b) < h else [b - 0.12] if absf(b) < h else [a + 0.12]):
				m.cano(Vector3(e * (x - 0.62), PISO, q), Vector3(e * (x - 0.62), 2.9, q), 0.02, cano, 7)
		for z: float in PORTAS:
			m.caixa(Vector3(0.12, 0.42, VAO + 0.02), Vector3(e * (x - 0.05), 2.76, z), liso, false)
			m.caixa(Vector3(0.22, 0.05, VAO), Vector3(e * (x + 0.06), PISO - 0.02, z), escuro, false)  # soleira
		m.cano(Vector3(e * 0.62, 2.62, -h + 0.3), Vector3(e * 0.62, 2.62, h - 0.3), 0.018, cano, 7)
		for k in 11:
			var z := -h + 0.8 + k * (comp - 1.6) / 10.0
			m.cano(Vector3(e * 0.62, 2.62, z), Vector3(e * 0.62, 2.95, z), 0.012, cano, 5)
			m.caixa(Vector3(0.03, 0.2, 0.12), Vector3(e * 0.62, 2.50, z + 0.3), escuro, false)
	# pontas, com passagem para o carro seguinte
	for e: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			m.caixa(Vector3(0.98, 0.86, 0.10), Vector3(s * 0.92, PISO + 0.43, e * (h - 0.05)), liso, false)
			m.caixa(Vector3(0.30, 0.95, 0.10), Vector3(s * 1.27, 2.05, e * (h - 0.05)), liso, false)
			m.caixa(Vector3(0.10, 0.95, 0.10), Vector3(s * 0.48, 2.05, e * (h - 0.05)), liso, false)
			m.quad(Molde.vidro(Color(0.11, 0.15, 0.15, 0.36)), Vector3(s * 1.2, 1.58, e * (h - 0.05)), Vector3(s * 1.2, 2.5, e * (h - 0.05)), Vector3(s * 0.45, 2.5, e * (h - 0.05)), Vector3(s * 0.45, 1.58, e * (h - 0.05)))
			m.caixa(Vector3(0.12, 0.09, 0.05), Vector3(s * 1.2, PISO + 0.75, e * (h + 0.02)), Molde.tinta("", Color(0.55, 0.05, 0.04), 1.0, 0.3), false)
		m.caixa(Vector3(LARG, 0.46, 0.10), Vector3(0, 2.76, e * (h - 0.05)), liso, false)
	_teto(m, cinza, -h - 0.06, h + 0.06, LARG + 0.08, 2.95, TETO - 2.95)
	_teto(m, forro, h - 0.1, -h + 0.1, LARG - 0.2, 2.94, 0.40)
	m.quad(forro, Vector3(-x + 0.1, 2.94, -h + 0.1), Vector3(-x + 0.1, 2.94, h - 0.1), Vector3(-0.0, 2.95, h - 0.1), Vector3(0.0, 2.95, -h + 0.1))
	m.quad(forro, Vector3(0, 2.95, -h + 0.1), Vector3(0, 2.95, h - 0.1), Vector3(x - 0.1, 2.94, h - 0.1), Vector3(x - 0.1, 2.94, -h + 0.1))
	for z: float in [-3.6, 0.0, 3.6]:  # ventilador no teto
		m.caixa(Vector3(0.9, 0.22, 1.1), Vector3(0, TETO + 0.02, z), cinza, false)
		m.caixa(Vector3(0.24, 0.04, 1.5), Vector3(0, 2.92, z), luz, false)
	_truque(m, -h + 2.4)
	_truque(m, h - 2.4)
	_engate(m, comp)
	m.caixa(Vector3(2.0, 0.42, 2.6), Vector3(0, 0.44, 0), escuro, false)
	m.malhas(pai, 520.0)
	_pichar(pai, comp)
	var portas := []
	for e: float in [-1.0, 1.0]:
		for z: float in PORTAS:
			for s: float in [-1.0, 1.0]:  # duas folhas
				var n := Node3D.new()
				var f := Molde.new()
				var l := VAO / 2
				f.caixa(Vector3(0.05, 0.86, l), Vector3(0, PISO + 0.43, 0), faixa, false)
				f.caixa(Vector3(0.05, 0.12, l), Vector3(0, 2.49, 0), faixa, false)
				for q: float in [-1.0, 1.0]:
					f.caixa(Vector3(0.05, 0.92, 0.09), Vector3(0, 2.0, q * (l / 2 - 0.045)), faixa, false)
				f.quad(Molde.vidro(Color(0.11, 0.15, 0.15, 0.36)), Vector3(0, 1.58, -l / 2), Vector3(0, 2.45, -l / 2), Vector3(0, 2.45, l / 2), Vector3(0, 1.58, l / 2))
				f.malhas(n, 160.0, false)
				n.position = Vector3(e * (x + 0.035), 0, z + s * l / 2)
				pai.add_child(n)
				portas.append([n, e, n.position.z, s * l * 0.94])
	return portas

static func _pichar(pai: Node3D, comp: float) -> void:
	var o := Obra.new()
	o.placa("p_mdk", Vector3(LARG / 2 + 0.012, 1.12, -0.2), Vector3.RIGHT, 2.6)
	o.placa("p_cebola", Vector3(-LARG / 2 - 0.012, 1.12, 0.3), Vector3.LEFT, 3.4)
	o.placa("p_67", Vector3(LARG / 2 + 0.012, 1.1, comp / 2 - 1.0), Vector3.RIGHT, 1.1)
	var n := MeshInstance3D.new()
	n.mesh = o.malha()
	n.visibility_range_end = 140.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(n)

static func formas_passageiros(comp: float) -> Array:
	## [tamanho, meio] de cada caixa em que se esbarra.
	var h := comp / 2
	var x := LARG / 2
	var r := [[Vector3(LARG, 0.5, comp + 0.9), Vector3(0, PISO - 0.25, 0)], [Vector3(LARG, 0.16, comp + 0.1), Vector3(0, 3.36, 0)], [Vector3(LARG, 0.5, comp), Vector3(0, 2.95, 0)]]
	r[2] = [Vector3(LARG, 0.42, 0.1), Vector3(0, 2.76, h - 0.05)]
	for e: float in [-1.0, 1.0]:
		for q in [[-h, PORTAS[0] - VAO / 2], [PORTAS[0] + VAO / 2, PORTAS[1] - VAO / 2], [PORTAS[1] + VAO / 2, h]]:
			r.append([Vector3(0.12, 2.9, q[1] - q[0]), Vector3(e * (x - 0.05), PISO - 0.3 + 1.45, (q[0] + q[1]) / 2)])
			if q[1] - q[0] > 1.6:
				r.append([Vector3(0.5, 0.5, q[1] - q[0] - 0.4), Vector3(e * (x - 0.36), PISO + 0.25, (q[0] + q[1]) / 2)])
		for s: float in [-1.0, 1.0]:
			r.append([Vector3(1.02, 2.4, 0.12), Vector3(s * 0.94, PISO + 1.2, e * (h - 0.05))])
		# do lado do engate há guarda, para ninguém cair entre os carros
		for s: float in [-1.0, 1.0]:
			r.append([Vector3(0.06, 1.1, 0.5), Vector3(s * 0.50, PISO + 0.5, e * (h + 0.2))])
	return r

# ---------- locomotiva ----------

static func locomotiva(pai: Node3D, comp: float, cores: Dictionary, luz: Material) -> void:
	var m := Molde.new()
	var pinta := Molde.tinta("pintura", Color(cores.locomotiva) * 1.25, 0.35, 0.5)
	var creme := Molde.tinta("pintura", Color(cores.passageiros) * 1.45, 0.35, 0.5)
	var escuro := Molde.tinta("", Color(0.085, 0.085, 0.085), 1.0, 0.75)
	var grade := Molde.tinta("porta_enrolar", Color(0.45, 0.42, 0.40), 2.2, 0.8)
	var ferro := Molde.tinta("", Color(0.75, 0.66, 0.30), 1.0, 0.45)
	var h := comp / 2
	m.caixa(Vector3(LARG, 0.26, comp), Vector3(0, 0.98, 0), escuro, false)
	m.caixa(Vector3(1.9, 0.6, 3.0), Vector3(0, 0.55, 0), escuro, false)
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.06, 0.14, comp - 0.1), Vector3(e * LARG / 2, 1.0, 0), ferro, false)
	# capô comprido atrás, cabine, nariz curto na frente: tudo de canto redondo
	for q in [[-0.6, h - 0.55, 2.0, 2.05, pinta], [-h + 0.35, -3.1, 2.1, 1.55, pinta]]:
		var l := []
		for z in [q[0], q[1]]:
			var p := PackedVector3Array()
			var w: float = q[2] / 2
			var t: float = q[3]
			p.append(Vector3(-w, 1.10, z))
			for i in 6:
				var a := PI / 2 * i / 5.0
				p.append(Vector3(-w + 0.28 - cos(a) * 0.28, 1.10 + t - 0.28 + sin(a) * 0.28, z))
			for i in 6:
				var a := PI / 2 * (1.0 - i / 5.0)
				p.append(Vector3(w - 0.28 + cos(a) * 0.28, 1.10 + t - 0.28 + sin(a) * 0.28, z))
			p.append(Vector3(w, 1.10, z))
			l.append(p)
		m.costura(q[4], l)
		for k in 2:
			var p: PackedVector3Array = l[k]
			for i in p.size() - 1:
				var c := Vector3(0, 1.10, p[0].z)
				if k == 0:
					m.quad(q[4], c, p[i + 1], p[i], p[i])
				else:
					m.quad(q[4], c, p[i], p[i + 1], p[i + 1])
	for e: float in [-1.0, 1.0]:  # portas de grade do motor e a faixa clara
		for k in 4:
			m.caixa(Vector3(0.05, 1.15, 0.95), Vector3(e * 1.01, 2.0, 0.35 + k * 1.12), grade, false)
		m.caixa(Vector3(0.03, 0.22, h - 0.1), Vector3(e * 1.005, 1.28, h / 2 - 0.55), creme, false)
		m.caixa(Vector3(0.03, 0.22, h - 3.6), Vector3(e * 1.055, 1.28, -h / 2 - 1.42), creme, false)
	# cabine
	var z0 := -3.1
	var z1 := -0.6
	var t0 := 1.10
	var t1 := 3.35
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.08, 1.05, z1 - z0), Vector3(e * 1.38, t0 + 0.52, (z0 + z1) / 2), pinta, false)
		m.caixa(Vector3(0.09, 0.22, z1 - z0), Vector3(e * 1.38, t0 + 0.72, (z0 + z1) / 2), creme, false)
		m.caixa(Vector3(0.08, 0.35, z1 - z0), Vector3(e * 1.38, t1 - 0.17, (z0 + z1) / 2), pinta, false)
		for z: float in [z0 + 0.09, (z0 + z1) / 2, z1 - 0.09]:
			m.caixa(Vector3(0.09, t1 - t0, 0.18), Vector3(e * 1.38, (t0 + t1) / 2, z), pinta, false)
		m.quad(Molde.vidro(), Vector3(e * 1.38, t0 + 1.0, z0), Vector3(e * 1.38, t1 - 0.3, z0), Vector3(e * 1.38, t1 - 0.3, z1), Vector3(e * 1.38, t0 + 1.0, z1))
		for z: float in [z0 + 0.04, z1 - 0.04]:
			m.caixa(Vector3(0.18, t1 - t0, 0.08), Vector3(e * 1.31, (t0 + t1) / 2, z), pinta, false)
	for z: float in [z0 + 0.04, z1 - 0.04]:
		m.caixa(Vector3(2.76, 1.55 if z < -2.0 else 2.0, 0.08), Vector3(0, t0 + (0.78 if z < -2.0 else 1.0), z), pinta, false)
		m.caixa(Vector3(2.76, 0.22, 0.08), Vector3(0, t1 - 0.11, z), pinta, false)
		m.caixa(Vector3(0.14, t1 - t0, 0.09), Vector3(0, (t0 + t1) / 2, z), pinta, false)
		m.quad(Molde.vidro(), Vector3(-1.3, t0 + 1.4, z), Vector3(-1.3, t1 - 0.2, z), Vector3(1.3, t1 - 0.2, z), Vector3(1.3, t0 + 1.4, z))
	_teto(m, creme, z0 - 0.3, z1 + 0.25, 3.0, t1, 0.30)
	m.quad(escuro, Vector3(-1.5, t1, z1 + 0.25), Vector3(1.5, t1, z1 + 0.25), Vector3(1.5, t1, z0 - 0.3), Vector3(-1.5, t1, z0 - 0.3))
	# buzina, escapamento, farol, zebra e limpa-trilho
	m.cano(Vector3(0.35, t1 + 0.38, z0 - 0.2), Vector3(0.35, t1 + 0.38, z0 + 0.5), 0.05, ferro)
	m.cano(Vector3(0.52, t1 + 0.38, z0 - 0.1), Vector3(0.52, t1 + 0.38, z0 + 0.5), 0.04, ferro)
	m.cilindro(0.16, 0.16, 0.5, Vector3(0, 3.1, 1.6), escuro, 14)
	for z: float in [2.6, 3.7]:
		m.cilindro(0.5, 0.5, 0.12, Vector3(0, 3.13, z), escuro, 18)
	for e: float in [-1.0, 1.0]:
		m.cano(Vector3(e * 0.42, 2.25, -h + 0.42), Vector3(e * 0.42, 2.25, -h + 0.22), 0.17, escuro, 16)
		m.cano(Vector3(e * 0.42, 2.25, -h + 0.23), Vector3(e * 0.42, 2.25, -h + 0.205), 0.14, luz, 16)
		m.cano(Vector3(e * 1.15, 1.22, -h + 0.1), Vector3(e * 1.15, 1.22, -h - 0.04), 0.08, Molde.tinta("", Color(0.6, 0.06, 0.05), 1.0, 0.3), 12)
	for k in 12:
		var a := -LARG / 2 + k * LARG / 12.0
		m.caixa(Vector3(LARG / 12.0, 0.34, 0.05), Vector3(a + LARG / 24.0, 0.96, -h - 0.02), Molde.tinta("", Color(0.80, 0.62, 0.12), 1.0, 0.6) if k % 2 == 0 else escuro, false)
	for s in 9:  # limpa-trilho
		var x := -1.2 + s * 0.3
		m.caixa(Vector3(0.07, 0.62, 0.07), Vector3(x, 0.50, -h - 0.10 - (1.2 - absf(x)) * 0.32), escuro, false)
	m.quad(escuro, Vector3(-1.35, 0.20, -h - 0.02), Vector3(-1.35, 0.80, -h + 0.02), Vector3(0, 0.80, -h - 0.1), Vector3(0, 0.20, -h - 0.5))
	m.quad(escuro, Vector3(0, 0.20, -h - 0.5), Vector3(0, 0.80, -h - 0.1), Vector3(1.35, 0.80, -h + 0.02), Vector3(1.35, 0.20, -h - 0.02))
	for e: float in [-1.0, 1.0]:  # corrimão
		var l := []
		for z: float in [-0.3, 1.6, 3.4, h - 0.12]:
			l.append(Vector3(e * 1.38, 2.05, z))
			m.cano(Vector3(e * 1.38, 1.1, z), l[-1], 0.02, ferro, 6)
		m.canos(l, 0.02, ferro, 6)
		l = []
		for z: float in [-3.2, -h + 0.12]:
			l.append(Vector3(e * 1.38, 2.05, z))
			m.cano(Vector3(e * 1.38, 1.1, z), l[-1], 0.02, ferro, 6)
		m.canos(l, 0.02, ferro, 6)
		for k in 3:  # estribo
			m.caixa(Vector3(0.34, 0.04, 0.5), Vector3(e * 1.32, 0.28 + k * 0.24, -h + 0.45), escuro, false)
	_truque(m, -h + 2.1)
	_truque(m, h - 2.1)
	_engate(m, comp)
	m.malhas(pai, 700.0)
	var o := Obra.new()
	o.placa("p_67", Vector3(1.43, 1.66, -1.85), Vector3.RIGHT, 0.75)
	o.placa("p_67", Vector3(-1.43, 1.66, -1.85), Vector3.LEFT, 0.75)
	var n := MeshInstance3D.new()
	n.mesh = o.malha()
	n.visibility_range_end = 140.0
	pai.add_child(n)

static func formas_locomotiva(comp: float) -> Array:
	var h := comp / 2
	return [[Vector3(LARG, 0.9, comp), Vector3(0, 0.66, 0)], [Vector3(2.0, 2.05, h + 0.05), Vector3(0, 2.12, h / 2 - 0.55)], [Vector3(2.84, 2.5, 2.5), Vector3(0, 2.35, -1.85)], [Vector3(2.1, 1.55, h - 3.4), Vector3(0, 1.87, -h / 2 - 1.4)]]

# ---------- gôndola ----------

static func gondola(pai: Node3D, comp: float, cores: Dictionary) -> void:
	var m := Molde.new()
	var tabua := Molde.tinta("madeira", Color(1.05, 0.95, 0.85), 0.9, 0.9)
	var lado := Molde.tinta("zinco", Color(cores.gondola) * 2.6, 0.8, 0.8)
	var escuro := Molde.tinta("", Color(0.10, 0.095, 0.09), 1.0, 0.8)
	var h := comp / 2
	m.caixa(Vector3(LARG, 0.22, comp), Vector3(0, PISO - 0.12, 0), escuro, false)
	m.quad(tabua, Vector3(-1.4, PISO + 0.002, h), Vector3(-1.4, PISO + 0.002, -h), Vector3(1.4, PISO + 0.002, -h), Vector3(1.4, PISO + 0.002, h))
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.09, 0.85, comp), Vector3(e * 1.40, PISO + 0.42, 0), lado, false)
		m.caixa(Vector3(0.16, 0.09, comp), Vector3(e * 1.40, PISO + 0.88, 0), escuro, false)
		for k in 8:
			m.caixa(Vector3(0.07, 0.85, 0.12), Vector3(e * 1.47, PISO + 0.42, -h + 0.15 + k * (comp - 0.3) / 7.0), escuro, false)
		m.caixa(Vector3(LARG - 0.1, 0.85, 0.09), Vector3(0, PISO + 0.42, e * (h - 0.05)), lado, false)
		m.caixa(Vector3(LARG, 0.09, 0.16), Vector3(0, PISO + 0.88, e * (h - 0.05)), escuro, false)
	for q in caixotes(comp):
		m.caixa(q[0], q[1], tabua, false)
		for y: float in [-0.36, 0.36]:
			m.caixa(Vector3(q[0].x + 0.05, 0.10, q[0].z + 0.05), q[1] + Vector3(0, y * q[0].y, 0), escuro, false)
	_truque(m, -h + 2.0)
	_truque(m, h - 2.0)
	_engate(m, comp)
	m.malhas(pai, 520.0)

static func caixotes(comp: float) -> Array:
	## Escada de caixote: do chão da gôndola até o teto do carro da frente.
	var z := -comp / 2 + 0.95
	return [[Vector3(2.0, 1.95, 1.3), Vector3(0.25, PISO + 0.975, z)], [Vector3(1.5, 0.98, 1.2), Vector3(0.3, PISO + 0.49, z + 1.32)], [Vector3(1.1, 0.9, 1.1), Vector3(-0.7, PISO + 0.45, comp / 2 - 1.2)]]

static func formas_gondola(comp: float) -> Array:
	var h := comp / 2
	var r := [[Vector3(LARG, 0.5, comp), Vector3(0, PISO - 0.25, 0)]]
	for e: float in [-1.0, 1.0]:
		r.append([Vector3(0.14, 1.2, comp), Vector3(e * 1.40, PISO + 0.32, 0)])
		r.append([Vector3(LARG, 1.2, 0.14), Vector3(0, PISO + 0.32, e * (h - 0.05))])
	r.append_array(caixotes(comp))
	return r
