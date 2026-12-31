class_name BarcoMalha
extends RefCounted
## Desenha os barcos: casco costurado de perfis, convés, bancos, motor. A linha da água é y = 0.

static func _borda(d: Dictionary, k: float) -> Vector3:
	## Meia largura, altura da borda e altura da quilha; k vai de 0 (popa) a 1 (proa).
	var fecha := pow(maxf(0.0, (k - 0.42) / 0.58), 2.3)
	var larg: float = d.W / 2 * (lerpf(0.90, 1.0, smoothstep(0.0, 0.35, k)) * (1.0 - fecha))
	var alto: float = d.borda + d.get("sobe", 0.25) * d.borda * k * k
	var quilha: float = lerpf(-0.42, -0.50, smoothstep(0.0, 0.4, k)) * minf(1.0, d.W / 2.2)
	quilha = lerpf(quilha, alto - 0.30, pow(maxf(0.0, (k - 0.55) / 0.45), 2.0))
	return Vector3(larg, alto, quilha)

static func _z(d: Dictionary, k: float, y: float) -> float:
	## A proa se inclina para a frente: quanto mais alto, mais adiante.
	return d.L * (0.5 - k * 0.93) - d.L * 0.07 * pow(k, 5.0) * clampf((y + 0.4) / (d.borda * 1.2 + 0.4), 0.0, 1.0)

static func _casco(m: Molde, d: Dictionary, fundo: Material, lado: Material, faixa: Material, dentro: Material, redondo: float) -> void:
	var n := 22
	var baixo := [[], []]
	var meio := [[], []]
	var cima := [[], []]
	var tapa := [[], []]
	var parede := [[], []]
	for i in n + 1:
		var k := float(i) / n
		var b := _borda(d, k)
		var z: float = _z(d, k, b.y)
		var quina := lerpf(b.z, b.y, lerpf(0.30, 0.42, k))  # onde o fundo vira costado
		for e in 2:
			var s := 1.0 - e * 2.0
			var xq := b.x * lerpf(0.86, 0.60, k)
			var l := PackedVector3Array()
			for j in 5:
				var t := j / 4.0
				var yy := lerpf(b.z, quina, pow(t, lerpf(1.0, 2.0, redondo)))
				l.append(Vector3(s * xq * t, yy, _z(d, k, yy)))
			baixo[e].append(l)
			var y1: float = lerpf(quina, b.y, 0.66)
			l = PackedVector3Array()
			var l2 := PackedVector3Array()
			for j in 5:
				var t := j / 4.0
				var x := lerpf(xq, b.x, sin(t * PI / 2))
				l.append(Vector3(s * lerpf(xq, b.x, sin(t * 0.66 * PI / 2)), lerpf(quina, y1, t), _z(d, k, lerpf(quina, y1, t))))
				l2.append(Vector3(s * lerpf(xq, b.x, sin((0.66 + 0.34 * t) * PI / 2)), lerpf(y1, b.y, t), _z(d, k, lerpf(y1, b.y, t))))
			meio[e].append(l)
			cima[e].append(l2)
			var xi := maxf(0.0, b.x - 0.13)
			tapa[e].append(PackedVector3Array([Vector3(s * b.x, b.y, z), Vector3(s * (b.x + 0.02), b.y + 0.05, z), Vector3(s * xi, b.y + 0.05, z), Vector3(s * xi, b.y - 0.02, z)]))
			parede[e].append(PackedVector3Array([Vector3(s * xi, b.y - 0.02, z), Vector3(s * xi * 0.96, minf(maxf(d.piso, b.z + 0.10), b.y - 0.03), z + 0.10 * k)]))
	for e in 2:
		m.costura(fundo, baixo[e], e == 1)
		m.costura(lado, meio[e], e == 1)
		m.costura(faixa, cima[e], e == 1)
		m.costura(faixa, tapa[e], e == 1)
		m.costura(dentro, parede[e], e == 1)
	# espelho da popa, dos dois lados
	var z0: float = d.L / 2
	for q in [baixo, meio, cima]:
		for j in 4:
			var a: Vector3 = q[0][0][j]
			var c: Vector3 = q[0][0][j + 1]
			var a2: Vector3 = q[1][0][j]
			var c2: Vector3 = q[1][0][j + 1]
			m.quad(lado, a2, c2, c, a)
			m.quad(dentro, a - Vector3(0, 0, 0.12), c - Vector3(0, 0, 0.12), c2 - Vector3(0, 0, 0.12), a2 - Vector3(0, 0, 0.12))
	var b0 := _borda(d, 0.0)
	m.quad(faixa, Vector3(-b0.x, b0.y + 0.05, z0), Vector3(-b0.x, b0.y + 0.05, z0 - 0.13), Vector3(b0.x, b0.y + 0.05, z0 - 0.13), Vector3(b0.x, b0.y + 0.05, z0))
	# piso
	for i in n:
		var k := float(i) / n
		var k2 := float(i + 1) / n
		var a := _borda(d, k)
		var c := _borda(d, k2)
		if c.z > d.piso:
			break
		m.quad(dentro, Vector3(-a.x + 0.1, d.piso, _z(d, k, b0.y)), Vector3(-c.x + 0.1, d.piso, _z(d, k2, b0.y)), Vector3(c.x - 0.1, d.piso, _z(d, k2, b0.y)), Vector3(a.x - 0.1, d.piso, _z(d, k, b0.y)))

static func _formas(b: Barco, d: Dictionary) -> void:
	## Piso para ficar em pé e borda baixa em volta.
	for x in [[Vector3(d.W * 0.9, d.piso + 0.45, d.L * 0.78), Vector3(0, (d.piso - 0.45) / 2, d.L * 0.10)], [Vector3(d.W * 0.5, d.piso + 0.4, d.L * 0.2), Vector3(0, (d.piso - 0.4) / 2 + 0.1, -d.L * 0.37)],
			[Vector3(0.14, d.borda + 0.4, d.L * 0.72), Vector3(d.W / 2 - 0.08, (d.borda - 0.4) / 2, d.L * 0.13)], [Vector3(0.14, d.borda + 0.4, d.L * 0.72), Vector3(-d.W / 2 + 0.08, (d.borda - 0.4) / 2, d.L * 0.13)], [Vector3(d.W * 0.88, d.borda + 0.4, 0.14), Vector3(0, (d.borda - 0.4) / 2, d.L / 2 - 0.08)]]:
		var c := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = x[0]
		c.shape = f
		c.position = x[1]
		b.add_child(c)

static func montar(b: Barco, pai: Node3D, tipo: String, d: Dictionary, cor: Color) -> void:
	var m := Molde.new()
	match tipo:
		"lancha": _lancha(m, d, cor)
		"bote": _bote(m, d, cor)
		_: _pesqueiro(m, d, cor)
	m.malhas(pai, 320.0)
	if tipo == "pesqueiro":
		Molde.por(pai, "lifebuoy", Vector3(0.93, 1.75, -0.55), Vector3(0, PI / 2, 0))
		for i in 4:
			Molde.por(pai, "plastic_crate_02", Vector3(-0.75 + (i % 2) * 0.62, d.piso + (i / 2) * 0.0 + 0.01, 2.35 + (i / 2) * 0.55), Vector3(0, i * 0.2, 0), 0.9)
		for e: float in [-1.0, 1.0]:
			for z: float in [-0.6, 1.6]:
				var n := MeshInstance3D.new()
				n.mesh = Texturas.objeto("old_tyre")
				n.visibility_range_end = 60.0
				n.position = Vector3(e * 1.56, 0.62, z)
				n.rotation = Vector3(0, 0, PI / 2)
				n.scale = Vector3.ONE * 0.8
				pai.add_child(n)
	_formas(b, d)

static func _estofado(m: Molde, p: Vector3, larg: float, cor: Color) -> void:
	## Banco com assento, encosto inclinado e debrum.
	var couro := Molde.tinta("", cor, 1.0, 0.6)
	var debrum := Molde.tinta("", cor.darkened(0.45), 1.0, 0.7)
	m.caixa(Vector3(larg, 0.16, 0.52), p + Vector3(0, 0.40, 0), couro, false)
	m.caixa(Vector3(larg * 0.86, 0.32, 0.42), p + Vector3(0, 0.16, 0), debrum, false)
	var perfis := []
	for k in 7:
		var t := k / 6.0
		var x := (t - 0.5) * larg
		var g := 0.05 + 0.05 * sin(PI * t)
		perfis.append(PackedVector3Array([p + Vector3(x, 0.44, 0.20 - g), p + Vector3(x, 0.70, 0.25 - g), p + Vector3(x, 0.93, 0.31 - g * 0.6), p + Vector3(x, 0.97, 0.37), p + Vector3(x, 0.92, 0.42), p + Vector3(x, 0.44, 0.33)]))
	m.costura(couro, perfis)

static func _motor(m: Molde, p: Vector3, e: float, cor: Color) -> void:
	## Motor de popa: capô arredondado, coluna e hélice.
	var preto := Molde.tinta("", Color(0.07, 0.075, 0.08), 1.0, 0.35)
	var capo := Molde.tinta("", cor, 1.0, 0.3)
	var perfis := []
	for k in 9:
		var t := k / 8.0
		var r := sin(PI * clampf(t * 0.92 + 0.08, 0.0, 1.0)) * 0.20 + 0.03
		var l := PackedVector3Array()
		for j in 13:
			var a := TAU * j / 12.0
			l.append(p + Vector3(cos(a) * r * 0.85, 0.12 + t * 0.52, 0.10 + sin(a) * r * 1.35) * e)
		perfis.append(l)
	m.costura(capo, perfis, true)
	m.caixa(Vector3(0.20, 0.14, 0.36) * e, p + Vector3(0, 0.06, 0.08) * e, preto, false)
	m.caixa(Vector3(0.11, 0.95, 0.22) * e, p + Vector3(0, -0.42, 0.14) * e, preto, false)
	m.caixa(Vector3(0.36, 0.03, 0.34) * e, p + Vector3(0, -0.62, 0.2) * e, preto, false)
	m.cano(p + Vector3(0, -0.82, -0.05) * e, p + Vector3(0, -0.82, 0.38) * e, 0.07 * e, preto)

static func _volante(m: Molde, p: Vector3, r: float) -> void:
	var preto := Molde.tinta("", Color(0.06, 0.06, 0.065), 1.0, 0.5)
	var eixo := Vector3(0, 0.42, 1).normalized()
	var x := Vector3.RIGHT
	var y := eixo.cross(x)
	for k in 14:
		var a := TAU * k / 14
		var c := TAU * (k + 1) / 14
		m.cano(p + (x * cos(a) + y * sin(a)) * r, p + (x * cos(c) + y * sin(c)) * r, 0.016, preto, 6)
	for k in 3:
		var a := TAU * k / 3 + PI / 2
		m.cano(p, p + (x * cos(a) + y * sin(a)) * r, 0.013, preto, 6)
	m.cano(p, p - eixo * 0.2, 0.03, preto, 6)

static func _lancha(m: Molde, d: Dictionary, cor: Color) -> void:
	var branco := Molde.tinta("", Color(0.86, 0.86, 0.83), 1.0, 0.18)
	var pinta := Molde.tinta("", cor, 1.0, 0.18)
	var piso := Molde.tinta("madeira", Color(0.95, 0.80, 0.62), 1.4, 0.7)
	var cromo := Molde.tinta("", Color(0.75, 0.77, 0.78), 1.0, 0.22, 0.85)
	var preto := Molde.tinta("", Color(0.07, 0.07, 0.08), 1.0, 0.5)
	_casco(m, d, Molde.tinta("", Color(0.16, 0.20, 0.24), 1.0, 0.4), branco, pinta, Molde.tinta("", Color(0.72, 0.71, 0.67), 1.0, 0.6), 0.2)
	m.quad(piso, Vector3(-0.9, d.piso + 0.012, 2.9), Vector3(-0.9, d.piso + 0.012, -0.5), Vector3(0.9, d.piso + 0.012, -0.5), Vector3(0.9, d.piso + 0.012, 2.9))
	var tampa := []  # convés da proa, abaulado
	for i in 12:
		var k := lerpf(0.55, 0.995, i / 11.0)
		var b := _borda(d, k)
		var z: float = _z(d, k, b.y)
		var l := PackedVector3Array()
		for j in 9:
			var x := (j / 8.0 * 2.0 - 1.0)
			l.append(Vector3(x * (b.x - 0.06), b.y + 0.05 + (1.0 - x * x) * 0.14 * minf(1.0, b.x), z))
		tampa.append(l)
	m.costura(branco, tampa)
	var frente := _borda(d, 0.55)
	var zf: float = _z(d, 0.55, frente.y)
	m.quad(branco, Vector3(-frente.x + 0.1, d.piso, zf), Vector3(-frente.x + 0.1, frente.y + 0.06, zf), Vector3(frente.x - 0.1, frente.y + 0.06, zf), Vector3(frente.x - 0.1, d.piso, zf))
	m.caixa(Vector3(1.9, 0.16, 0.42), Vector3(0, frente.y + 0.10, zf + 0.16), preto, false)  # painel
	for x: float in [0.36, 0.52, 0.68]:
		m.caixa(Vector3(0.10, 0.10, 0.02), Vector3(x, frente.y + 0.13, zf + 0.375), Molde.tinta("", Color(0.7, 0.72, 0.7), 1.0, 0.3), false)
	_volante(m, Vector3(0.52, frente.y + 0.12, zf + 0.52), 0.17)
	var vid := []  # para-brisa em curva
	for i in 13:
		var a := lerpf(-1.15, 1.15, i / 12.0)
		var x := sin(a) * 1.0
		var z := zf + 0.15 - cos(a) * 0.62 + 0.25
		vid.append(PackedVector3Array([Vector3(x, frente.y + 0.12, z), Vector3(x * 0.92, frente.y + 0.56, z + 0.30)]))
	m.costura(Molde.vidro(Color(0.12, 0.17, 0.20, 0.45)), vid)
	for i in 12:
		m.cano(vid[i][1], vid[i + 1][1], 0.016, cromo, 6)
	for s: float in [-1.0, 1.0]:
		m.cano(vid[0 if s < 0 else 12][0], vid[0 if s < 0 else 12][1], 0.016, cromo, 6)
		var corre := []
		for i in 6:  # corrimão da proa
			var k := lerpf(0.60, 0.95, i / 5.0)
			var b := _borda(d, k)
			corre.append(Vector3(s * (b.x - 0.08), b.y + 0.30, _z(d, k, b.y)))
			m.cano(corre[-1] - Vector3(0, 0.26, 0), corre[-1], 0.012, cromo, 6)
		m.canos(corre, 0.016, cromo, 6)
	var creme := Color(0.80, 0.76, 0.66)
	_estofado(m, Vector3(0.52, d.piso, 0.42), 0.62, creme)
	_estofado(m, Vector3(-0.52, d.piso, 0.42), 0.62, creme)
	_estofado(m, Vector3(0, d.piso, 1.84), 1.74, creme)
	m.caixa(Vector3(1.75, 0.55, 0.55), Vector3(0, 0.55, 2.62), branco, false)
	_motor(m, Vector3(0, 0.75, d.L / 2 + 0.02), 1.15, Color(0.10, 0.11, 0.12))
	m.cano(Vector3(-0.8, 0.95, 2.95), Vector3(-0.8, 1.75, 3.0), 0.014, cromo, 6)
	m.bola(0.05, Vector3(-0.8, 1.79, 3.0), Molde.tinta("", Color(0.95, 0.93, 0.85), 1.0, 0.3))

static func _bote(m: Molde, d: Dictionary, cor: Color) -> void:
	var lata := Molde.tinta("", Color(0.62, 0.65, 0.66), 1.0, 0.42, 0.35)
	var pinta := Molde.tinta("", cor, 1.0, 0.45)
	_casco(m, d, lata, pinta, lata, lata, 0.6)
	for k in 4:  # friso do costado
		for s: float in [-1.0, 1.0]:
			var l := []
			for i in 9:
				var t := i / 10.0
				var b := _borda(d, t)
				l.append(Vector3(s * (b.x * 0.985 + 0.006), b.y - 0.10 - k * 0.09, _z(d, t, b.y - 0.1)))
			if k < 2:
				m.canos(l, 0.010, lata, 5)
	var tabua := Molde.tinta("madeira", Color(0.85, 0.85, 0.82), 1.2, 0.8)
	for z: float in [1.50, 0.22, -0.88]:
		var b := _borda(d, 0.5 - z / d.L)
		m.caixa(Vector3(b.x * 2 - 0.2, 0.05, 0.34), Vector3(0, 0.50, z), tabua, false)
		m.caixa(Vector3(b.x * 1.2, 0.30, 0.05), Vector3(0, 0.33, z), lata, false)
	_motor(m, Vector3(0, 0.55, d.L / 2), 0.85, Color(0.62, 0.16, 0.12))
	m.cano(Vector3(0, 0.80, d.L / 2 - 0.05), Vector3(0.05, 0.84, d.L / 2 - 0.62), 0.022, Molde.tinta("", Color(0.07, 0.07, 0.07)), 7)
	m.cano(Vector3(-0.55, 0.52, 1.2), Vector3(-0.42, 0.56, -1.3), 0.022, tabua, 7)  # remo
	m.caixa(Vector3(0.15, 0.03, 0.5), Vector3(-0.41, 0.56, -1.5), tabua, false)

static func _pesqueiro(m: Molde, d: Dictionary, cor: Color) -> void:
	var pinta := Molde.tinta("madeira*", cor, 0.55, 0.6)
	var claro := Molde.tinta("madeira*", Color(0.80, 0.78, 0.70), 0.55, 0.6)
	var fundo := Molde.tinta("madeira*", Color(0.42, 0.14, 0.10), 0.55, 0.7)
	var tabua := Molde.tinta("madeira", Color(0.78, 0.80, 0.80), 0.8, 0.85)
	var ferro := Molde.tinta("", Color(0.32, 0.33, 0.33), 1.0, 0.5, 0.4)
	_casco(m, d, fundo, pinta, claro, tabua, 0.8)
	# cabine
	var z0 := -1.75
	var z1 := 0.15
	var x := 0.88
	var p: float = d.piso
	var alto := 2.15
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.08, 0.98, z1 - z0), Vector3(e * x, p + 0.49, (z0 + z1) / 2), claro, false)
		m.caixa(Vector3(0.08, 0.24, z1 - z0), Vector3(e * x, p + alto - 0.12, (z0 + z1) / 2), claro, false)
		for z: float in [z0 + 0.06, (z0 + z1) / 2, z1 - 0.06]:
			m.caixa(Vector3(0.09, alto, 0.10), Vector3(e * x, p + alto / 2, z), pinta, false)
		m.quad(Molde.vidro(), Vector3(e * x, p + 0.98, z0), Vector3(e * x, p + alto - 0.24, z0), Vector3(e * x, p + alto - 0.24, z1), Vector3(e * x, p + 0.98, z1))
		m.caixa(Vector3(0.45, alto, 0.08), Vector3(e * 0.68, p + alto / 2, z1), claro, false)
	m.caixa(Vector3(x * 2, 0.98, 0.08), Vector3(0, p + 0.49, z0), claro, false)
	m.caixa(Vector3(x * 2, 0.24, 0.08), Vector3(0, p + alto - 0.12, z0), claro, false)
	m.caixa(Vector3(0.09, alto, 0.10), Vector3(0, p + alto / 2, z0), pinta, false)
	m.quad(Molde.vidro(), Vector3(-x, p + 0.98, z0), Vector3(-x, p + alto - 0.24, z0), Vector3(x, p + alto - 0.24, z0), Vector3(x, p + 0.98, z0))
	var teto := []
	for i in 9:
		var t := i / 8.0 * 2.0 - 1.0
		var y := p + alto + 0.05 + (1.0 - t * t) * 0.13
		teto.append(PackedVector3Array([Vector3(t * 1.08, y, z0 - 0.35), Vector3(t * 1.08, y, z1 + 0.55)]))
	m.costura(pinta, teto, true)
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.06, 0.10, 2.8), Vector3(e * 1.08, p + alto + 0.02, (z0 + z1) / 2 + 0.1), claro, false)
	m.caixa(Vector3(2.2, 0.08, 0.06), Vector3(0, p + alto + 0.03, z0 - 0.35), claro, false)
	m.caixa(Vector3(2.2, 0.08, 0.06), Vector3(0, p + alto + 0.03, z1 + 0.55), claro, false)
	m.quad(claro, Vector3(-1.08, p + alto + 0.01, z1 + 0.55), Vector3(1.08, p + alto + 0.01, z1 + 0.55), Vector3(1.08, p + alto + 0.01, z0 - 0.35), Vector3(-1.08, p + alto + 0.01, z0 - 0.35))
	m.caixa(Vector3(1.5, 0.10, 0.4), Vector3(0, p + 1.0, z0 + 0.25), tabua, false)
	_volante(m, Vector3(0, p + 1.12, z0 + 0.62), 0.26)
	# mastro, cabo, pau de carga e guincho
	m.cano(Vector3(0, p + alto, -1.2), Vector3(0, 5.0, -1.2), 0.055, tabua)
	m.cano(Vector3(0, 2.9, -1.1), Vector3(0, 4.2, 2.7), 0.04, tabua)
	m.fio(Vector3(0, 4.9, -1.2), Vector3(0, 1.6, -4.4), 0.1, ferro)
	m.fio(Vector3(0, 4.9, -1.2), Vector3(0, 4.2, 2.7), 0.05, ferro)
	m.fio(Vector3(0, 4.9, -1.2), Vector3(1.4, 1.2, 1.5), 0.05, ferro)
	m.fio(Vector3(0, 4.9, -1.2), Vector3(-1.4, 1.2, 1.5), 0.05, ferro)
	m.caixa(Vector3(0.7, 0.35, 0.4), Vector3(0.0, p + 0.18, 1.15), ferro, false)
	m.cano(Vector3(-0.42, p + 0.45, 1.15), Vector3(0.42, p + 0.45, 1.15), 0.14, ferro, 12)
	# rede amontoada na popa, com boias
	var rede := Molde.tinta("", Color(0.16, 0.30, 0.27), 1.0, 1.0)
	for q in [[Vector3(0.75, p + 0.05, 3.3), 0.55], [Vector3(0.45, p + 0.05, 3.75), 0.42], [Vector3(0.95, p + 0.02, 2.75), 0.4]]:
		m.bola(q[1], q[0], rede, 0.55)
	for k in 7:
		m.bola(0.07, Vector3(0.45 + 0.13 * k, p + 0.32 - 0.03 * absf(k - 3), 3.35 + sin(k * 2.1) * 0.3), Molde.tinta("", Color(0.85, 0.42, 0.12), 1.0, 0.5), 1.0)
	m.caixa(Vector3(0.9, 0.35, 0.9), Vector3(0, 1.05, -3.0), claro, false)  # escotilha da proa
	for e: float in [-1.0, 1.0]:  # cabeço de amarra
		m.cilindro(0.05, 0.05, 0.28, Vector3(e * 1.0, d.borda, 3.9), ferro)
