class_name AeronaveMalha
extends RefCounted
## O helicóptero e o teco-teco, feitos por código com o Molde dos barcos. Desenho próprio, sem marca:
## cabine redonda de vidro, cauda fina e esquis no helicóptero; asa alta, trem fixo e hélice no avião.
## O pé fica em y = 0 e o bico aponta para -z. Rotor e hélice ficam em nós à parte, para girar.

const LADOS := 16

static func montar(a: Aeronave, pai: Node3D, d: Dictionary, cor: Color) -> void:
	var m := Molde.new()
	if d.tipo == "heli":
		_helicoptero(a, m, pai, cor)
	else:
		_aviao(a, m, pai, cor)
	m.malhas(pai, 600.0)

static func _fuso(m: Molde, mat: Material, secoes: Array, de := 0.0, ate := 1.0) -> void:
	## Corpo redondo costurando elipses: secoes = [[z, y do meio, largura, altura], ...].
	## de e ate cortam a volta (0 = embaixo, 0,5 = em cima): serve para fazer só a bolha de vidro.
	var perfis := []
	for s in secoes:
		var l := PackedVector3Array()
		for j in LADOS + 1:
			var a := PI * 2.0 * lerpf(de, ate, float(j) / LADOS) - PI / 2
			l.append(Vector3(cos(a) * s[2] / 2, s[1] + sin(a) * s[3] / 2, s[0]))
		perfis.append(l)
	m.costura(mat, perfis)

static func _no(pai: Node3D, nome: String, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = p
	pai.add_child(n)
	return n

# ---------- helicóptero ----------

static func _helicoptero(a: Aeronave, m: Molde, pai: Node3D, cor: Color) -> void:
	var pinta := Molde.tinta("", cor, 1.0, 0.28, 0.15)
	var branco := Molde.tinta("", Color(0.92, 0.92, 0.9), 1.0, 0.3)
	var escuro := Molde.tinta("", Color(0.13, 0.14, 0.15), 1.0, 0.55)
	var metal := Molde.tinta("", Color(0.62, 0.64, 0.66), 1.0, 0.3, 0.8)
	var vidro := Molde.vidro(Color(0.10, 0.16, 0.20, 0.5))
	# cabine: do bico redondo até onde começa a cauda
	var corpo := [[-2.55, 1.35, 0.05, 0.05], [-2.4, 1.3, 0.9, 1.0], [-2.0, 1.32, 1.6, 1.75], [-1.3, 1.36, 2.05, 2.15],
		[-0.3, 1.4, 2.15, 2.25], [0.7, 1.45, 2.0, 2.1], [1.5, 1.6, 1.3, 1.4], [2.2, 1.72, 0.62, 0.72]]
	# na frente, só a parte de baixo é lataria: o resto é a bolha de vidro da cabine
	_fuso(m, pinta, corpo.slice(0, 5), -0.2, 0.2)
	_fuso(m, vidro, corpo.slice(0, 5), 0.2, 0.8)
	_fuso(m, pinta, corpo.slice(4))
	# moldura entre o vidro e a lataria
	for s in corpo.slice(1, 5):
		for e: float in [-1.0, 1.0]:
			var g := PI * 2.0 * (0.2 if e > 0.0 else 0.8) - PI / 2
			m.bola(0.045, Vector3(cos(g) * s[2] / 2, s[1] + sin(g) * s[3] / 2, s[0]), escuro, 1.0)
	# cauda fina, afinando, com a faixa e a deriva
	_fuso(m, pinta, [[2.1, 1.74, 0.62, 0.72], [4.0, 1.86, 0.42, 0.5], [6.3, 2.0, 0.26, 0.32], [6.55, 2.02, 0.05, 0.05]])
	m.caixa(Vector3(0.08, 1.35, 0.75), Vector3(0, 2.55, 6.25), pinta, false)
	m.caixa(Vector3(0.08, 0.55, 0.55), Vector3(0, 1.62, 6.3), pinta, false)
	m.caixa(Vector3(1.6, 0.06, 0.45), Vector3(0, 1.96, 5.2), branco, false)
	# motor em cima da cabine, tampa e mastro do rotor
	m.caixa(Vector3(1.05, 0.5, 2.2), Vector3(0, 2.62, 0.35), pinta, false)
	m.caixa(Vector3(0.7, 0.12, 0.3), Vector3(0, 2.62, 1.55), escuro, false)
	m.cilindro(0.11, 0.09, 0.45, Vector3(0, 2.85, -0.05), metal)
	# esquis: dois tubos compridos com a ponta virada e quatro pernas
	for e: float in [-1.0, 1.0]:
		var x := e * 1.05
		m.canos([Vector3(x, 0.32, -2.35), Vector3(x, 0.09, -2.0), Vector3(x, 0.07, 1.3), Vector3(x, 0.1, 1.55)], 0.055, escuro)
		for z: float in [-1.35, 0.65]:
			m.cano(Vector3(x, 0.08, z), Vector3(e * 0.78, 0.82, z), 0.045, escuro)
	# porta: só o risco dela e a maçaneta
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.02, 0.05, 1.1), Vector3(e * 1.07, 1.25, -0.35), escuro, false)
		m.caixa(Vector3(0.04, 0.05, 0.16), Vector3(e * 1.08, 1.1, 0.0), metal, false)
	# bancos e painel vistos pelo vidro
	m.caixa(Vector3(1.6, 0.25, 0.5), Vector3(0, 1.25, -1.95), escuro, false)
	for x: float in [-0.42, 0.42]:
		m.caixa(Vector3(0.5, 0.14, 0.5), Vector3(x, 0.66, -1.2), escuro, false)
		m.caixa(Vector3(0.5, 0.75, 0.12), Vector3(x, 1.0, -0.93), escuro, false)
	# rotor de cima: cubo e três pás compridas, num nó que gira
	var rotor := _no(pai, "rotor", Vector3(0, 3.3, -0.05))
	var r := Molde.new()
	r.cilindro(0.2, 0.16, 0.18, Vector3(0, -0.06, 0), metal)
	for i in 3:
		var g := TAU * i / 3.0
		var dir := Vector3(sin(g), 0, cos(g))
		var lado := dir.cross(Vector3.UP)
		var p0 := dir * 0.2
		var p1 := dir * 5.3
		r.quad(escuro, p0 + lado * 0.15, p1 + lado * 0.13, p1 - lado * 0.13, p0 - lado * 0.15)
		r.quad(escuro, p0 - lado * 0.15 - Vector3(0, 0.04, 0), p1 - lado * 0.13 - Vector3(0, 0.04, 0), p1 + lado * 0.13 - Vector3(0, 0.04, 0), p0 + lado * 0.15 - Vector3(0, 0.04, 0))
		r.caixa(Vector3(0.06, 0.05, 0.26), p1 - dir * 0.15 + Vector3(0, -0.01, 0), branco, false)  # ponta pintada
	r.malhas(rotor, 600.0)
	# disco borrado, que aparece quando o rotor gira rápido
	var disco := MeshInstance3D.new()
	disco.name = "disco"
	var dm := CylinderMesh.new()
	dm.top_radius = 5.3
	dm.bottom_radius = 5.3
	dm.height = 0.02
	dm.radial_segments = 40
	dm.rings = 1
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.1, 0.1, 0.1, 0.0)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dm.material = dmat
	disco.mesh = dm
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disco.position = Vector3(0, 3.28, -0.05)
	pai.add_child(disco)
	# rotor de cauda, do lado esquerdo da deriva
	var cauda := _no(pai, "cauda", Vector3(-0.12, 2.5, 6.3))
	var t := Molde.new()
	t.cano(Vector3(-0.08, 0, 0), Vector3(0.02, 0, 0), 0.07, metal)
	for i in 2:
		var g := PI * i
		var dir := Vector3(0, sin(g), cos(g))
		t.quad(escuro, Vector3(0, 0, 0) + Vector3(0, 0, 0.06), dir * 0.78 + Vector3(0, 0, 0.05), dir * 0.78 - Vector3(0, 0, 0.05), Vector3(0, 0, -0.06))
		t.quad(escuro, Vector3(0, 0, -0.06), dir * 0.78 - Vector3(0, 0, 0.05), dir * 0.78 + Vector3(0, 0, 0.05), Vector3(0, 0, 0.06))
	t.malhas(cauda, 300.0)
	a.helice = rotor
	a.cauda = cauda
	a.disco = disco
	_luzes(a, pai, Vector3(-1.08, 1.3, -0.6), Vector3(1.08, 1.3, -0.6), Vector3(0, 2.08, 6.55), Vector3(0, 0.45, 0.2))

# ---------- avião ----------

static func _aviao(a: Aeronave, m: Molde, pai: Node3D, cor: Color) -> void:
	var pinta := Molde.tinta("", cor, 1.0, 0.3, 0.1)
	var faixa := Molde.tinta("", Color(0.78, 0.2, 0.14), 1.0, 0.35)
	var escuro := Molde.tinta("", Color(0.12, 0.12, 0.13), 1.0, 0.55)
	var metal := Molde.tinta("", Color(0.66, 0.68, 0.7), 1.0, 0.28, 0.8)
	var borracha := Molde.tinta("", Color(0.07, 0.07, 0.07), 1.0, 0.85)
	var vidro := Molde.vidro(Color(0.10, 0.16, 0.20, 0.5))
	# fuselagem: capô do motor na frente, cabine, e afina até a cauda
	var corpo := [[-3.55, 1.25, 0.35, 0.35], [-3.4, 1.25, 0.95, 0.95], [-2.8, 1.28, 1.15, 1.2], [-1.6, 1.4, 1.2, 1.5],
		[-0.4, 1.45, 1.18, 1.55], [0.8, 1.45, 0.95, 1.2], [2.4, 1.5, 0.55, 0.7], [3.9, 1.6, 0.22, 0.3], [4.1, 1.62, 0.05, 0.05]]
	# capô e cauda de lata; na cabine, lata só embaixo e vidro dos lados e em cima (a asa cobre o teto)
	_fuso(m, pinta, corpo.slice(0, 4))
	_fuso(m, pinta, corpo.slice(3, 5), -0.18, 0.18)
	_fuso(m, vidro, corpo.slice(3, 5), 0.18, 0.82)
	_fuso(m, pinta, corpo.slice(4))
	_fuso(m, faixa, [[0.9, 1.45, 0.97, 1.22], [1.3, 1.46, 0.88, 1.1]])  # a faixa em volta da cauda
	# asa alta, em cima da cabine, com ponta pintada e as escoras
	m.caixa(Vector3(10.6, 0.16, 1.55), Vector3(0, 2.2, -0.7), pinta, false)
	for e: float in [-1.0, 1.0]:
		m.caixa(Vector3(0.9, 0.17, 1.56), Vector3(e * 4.85, 2.2, -0.7), faixa, false)
		m.cano(Vector3(e * 0.58, 0.95, -0.7), Vector3(e * 2.6, 2.12, -0.75), 0.04, metal)
		m.cano(Vector3(e * 0.58, 0.95, -0.55), Vector3(e * 2.6, 2.12, -0.2), 0.04, metal)
	# cauda: profundor e leme
	m.caixa(Vector3(3.4, 0.08, 0.85), Vector3(0, 1.62, 3.6), pinta, false)
	m.caixa(Vector3(0.08, 1.2, 0.95), Vector3(0, 2.2, 3.7), pinta, false)
	m.caixa(Vector3(0.09, 0.35, 0.96), Vector3(0, 2.62, 3.72), faixa, false)
	# trem fixo: duas rodas com carenagem e a do nariz
	for e: float in [-1.0, 1.0]:
		m.cano(Vector3(e * 0.5, 0.75, -0.9), Vector3(e * 1.05, 0.3, -0.85), 0.05, metal)
		_roda(m, Vector3(e * 1.08, 0.3, -0.85), 0.3, borracha, metal)
		m.caixa(Vector3(0.22, 0.24, 0.7), Vector3(e * 1.08, 0.5, -0.85), pinta, false)
	m.cano(Vector3(0, 0.85, -2.7), Vector3(0, 0.22, -2.85), 0.045, metal)
	_roda(m, Vector3(0, 0.22, -2.85), 0.22, borracha, metal)
	# bancos e painel pelo vidro
	m.caixa(Vector3(1.0, 0.3, 0.3), Vector3(0, 1.4, -1.6), escuro, false)
	for z: float in [-0.95, 0.05]:
		m.caixa(Vector3(0.5, 0.14, 0.5), Vector3(0, 0.76, z), escuro, false)
		m.caixa(Vector3(0.5, 0.7, 0.12), Vector3(0, 1.08, z + 0.27), escuro, false)
	# hélice: cone na ponta e duas pás, num nó que gira
	var helice := _no(pai, "helice", Vector3(0, 1.25, -3.6))
	var h := Molde.new()
	var ponta := []
	for i in 5:
		var k := i / 4.0
		ponta.append([-0.35 * k, 0.0, 0.36 * sqrt(1.0 - k * k) + 0.01, 0.36 * sqrt(1.0 - k * k) + 0.01])
	_fuso(h, metal, ponta)
	for i in 2:
		var g := PI * i
		var dir := Vector3(cos(g), sin(g), 0)
		var lado := Vector3(-dir.y, dir.x, 0)
		h.quad(escuro, lado * 0.09 + Vector3(0, 0, -0.05), dir * 1.0 + lado * 0.06, dir * 1.0 - lado * 0.06, -lado * 0.09 + Vector3(0, 0, -0.05))
		h.quad(escuro, -lado * 0.09 + Vector3(0, 0, -0.05), dir * 1.0 - lado * 0.06, dir * 1.0 + lado * 0.06, lado * 0.09 + Vector3(0, 0, -0.05))
	h.malhas(helice, 400.0)
	var disco := MeshInstance3D.new()
	disco.name = "disco"
	var dm := CylinderMesh.new()
	dm.top_radius = 1.0
	dm.bottom_radius = 1.0
	dm.height = 0.01
	dm.radial_segments = 24
	dm.rings = 1
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.1, 0.1, 0.1, 0.0)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dm.material = dmat
	disco.mesh = dm
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disco.position = Vector3(0, 1.25, -3.66)
	disco.rotation.x = PI / 2
	pai.add_child(disco)
	a.helice = helice
	a.disco = disco
	_luzes(a, pai, Vector3(-5.3, 2.2, -0.7), Vector3(5.3, 2.2, -0.7), Vector3(0, 2.82, 4.15), Vector3(0, 0.82, 0.6))

static func _roda(m: Molde, p: Vector3, r: float, borracha: Material, metal: Material) -> void:
	m.cano(p - Vector3(0.09, 0, 0), p + Vector3(0.09, 0, 0), r, borracha, 14)
	m.cano(p - Vector3(0.1, 0, 0), p + Vector3(0.1, 0, 0), r * 0.45, metal, 10)

# ---------- luzes ----------

static func _luzes(a: Aeronave, pai: Node3D, esq: Vector3, dir: Vector3, cauda: Vector3, barriga: Vector3) -> void:
	## Vermelha na esquerda, verde na direita, branca na cauda e a que pisca embaixo.
	for x in [[esq, Color(1.0, 0.15, 0.1)], [dir, Color(0.2, 1.0, 0.35)], [cauda, Color(1.0, 1.0, 0.95)], [barriga, Color(1.0, 0.25, 0.15)]]:
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.07
		s.height = 0.14
		s.radial_segments = 8
		s.rings = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = x[1]
		s.material = mat
		b.mesh = s
		b.position = x[0]
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(b)
		a.luzinhas.append(b)
