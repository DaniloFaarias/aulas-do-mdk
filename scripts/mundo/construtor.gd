class_name Construtor
extends RefCounted
## Junta milhares de peças em poucas malhas (uma por material), para a cidade ficar leve.

var _malhas := {}
var _corpo := StaticBody3D.new()
var _tapumes: Array[Transform3D] = []   ## paredes grandes: o que fica atrás delas nem é desenhado
var desloca := Vector3.ZERO
var mudo := false        ## só faz de conta: serve para saber a planta de uma quadra sem construir
var depois = null        ## lista: em vez de criar as malhas já, guarda aqui o que falta fazer na linha principal
var camada := 1          ## 1 = cenário; 16 = miudeza da calçada, que segura gente mas não carro

func _grupo(mat: Material) -> Dictionary:
	if not _malhas.has(mat):
		_malhas[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	return _malhas[mat]

func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	## Vértices em sentido horário vistos de fora.
	if mudo:
		return
	var cor := Color.WHITE
	if mat.has_meta("junto"):  # mesma textura em outra cor: vai na mesma malha, com a cor no vértice
		var j: Array = mat.get_meta("junto")
		mat = j[0]
		cor = j[1]
	var g := _grupo(mat)
	var k: int = g.v.size()
	var n := (c - a).cross(b - a).normalized()
	for p in [a, b, c, d]:
		g.v.append(p + desloca)
		g.n.append(n)
		g.c.append(cor * _sombra(p.y, n.y))
	g.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

func _sombra(y: float, vira: float) -> Color:
	## Sombra de contato barata, gravada no vértice: parede escurece perto do chão, e beiral por baixo.
	if vira > 0.5:
		return Color.WHITE
	var s := lerpf(0.66, 1.0, smoothstep(0.0, 5.0, y)) if vira > -0.5 else 0.6
	return Color(s, s, s * 1.02)

func face(centro: Vector3, n: Vector3, larg: float, alt: float, mat: Material) -> void:
	## Um retângulo só, virado para n. Bem mais leve que uma caixa.
	var w := n.cross(Vector3.UP) * larg / 2
	var u := Vector3.UP * alt / 2
	quad(mat, centro - u + w, centro + u + w, centro + u - w, centro - u - w)

func fio(a: Vector3, b: Vector3, folga: float, mat: Material) -> void:
	if mudo:
		return
	var n := 6
	var lado := (b - a).cross(Vector3.UP).normalized() * 0.018
	var alto := Vector3(0, 0.018, 0)
	for i in n:
		var p := a.lerp(b, float(i) / n) - Vector3(0, folga * 4.0 * (float(i) / n) * (1.0 - float(i) / n), 0)
		var q := a.lerp(b, float(i + 1) / n) - Vector3(0, folga * 4.0 * (float(i + 1) / n) * (1.0 - float(i + 1) / n), 0)
		for e in [alto, lado]:
			quad(mat, p - e, p + e, q + e, q - e)
			quad(mat, q - e, q + e, p + e, p - e)

func caixa(tam: Vector3, pos: Vector3, mat: Material, solido := true, giro := 0.0) -> void:
	if mudo:
		return
	var b := Basis(Vector3.UP, giro)
	var h := tam / 2
	var menor := minf(tam.x, minf(tam.y, tam.z))
	if menor >= 0.2 and not (tam.y < 0.6 and minf(tam.x, tam.z) > 2.0):  # chão e laje se emendam: ali quina viraria sulco
		_chanfrada(h, clampf(menor * 0.12, 0.02, 0.07), pos, b, mat)
	else:
		_seis_faces(h, pos, b, mat)
	if solido:
		colisor(tam, pos, giro)
		if tam.y > 2.4 and maxf(tam.x, tam.z) > 2.4 and not (mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			tapume(tam, pos, giro)

func _chanfrada(h: Vector3, q: float, pos: Vector3, b: Basis, mat: Material) -> void:
	## Caixa com a quina cortada: a luz pega na aresta, como em parede e móvel de verdade.
	var d := h - Vector3.ONE * q
	for e in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[e] = s
			var u := Vector3.ZERO
			u[(e + 1) % 3] = 1.0
			var w := n.cross(u)
			var c := n * h[e]
			_voltado(mat, pos, b, n, [c - u * d - w * d, c + u * d - w * d, c + u * d + w * d, c - u * d + w * d])
			for r in [-1.0, 1.0]:  # arestas: entre esta face e a seguinte
				var m := Vector3.ZERO
				m[(e + 1) % 3] = r
				var l := Vector3.ZERO
				l[(e + 2) % 3] = d[(e + 2) % 3]
				var p1 := n * h[e] + m * d
				var p2 := n * d[e] + m * h
				_voltado(mat, pos, b, n + m, [p1 - l, p1 + l, p2 + l, p2 - l])
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var g := Vector3(x, y, z)
				var i := Vector3(x * h.x, y * d.y, z * d.z)
				var j := Vector3(x * d.x, y * h.y, z * d.z)
				var k := Vector3(x * d.x, y * d.y, z * h.z)
				_voltado(mat, pos, b, g, [i, j, k, k])

func _voltado(mat: Material, pos: Vector3, b: Basis, n: Vector3, l: Array) -> void:
	## Põe os quatro pontos na ordem em que a face olha para n.
	if (l[2] - l[0]).cross(l[1] - l[0]).dot(n) >= 0.0:
		quad(mat, pos + b * l[0], pos + b * l[1], pos + b * l[2], pos + b * l[3])
	else:
		quad(mat, pos + b * l[2], pos + b * l[1], pos + b * l[0], pos + b * (l[0] if l[3] == l[2] else l[3]))

func _seis_faces(h: Vector3, pos: Vector3, b: Basis, mat: Material) -> void:
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = f[0] * h
		var u: Vector3 = f[1] * h
		var w: Vector3 = f[2] * h
		quad(mat, pos + b * (n - u + w), pos + b * (n + u + w), pos + b * (n + u - w), pos + b * (n - u - w))

func tapume(tam: Vector3, pos: Vector3, giro := 0.0) -> void:
	## Um pouco menor que a parede, para não esconder o que está encostado nela.
	if not mudo:
		var menor := (tam - Vector3.ONE * 0.3).max(tam * 0.2)
		_tapumes.append(Transform3D(Basis(Vector3.UP, giro) * Basis.from_scale(menor), pos + desloca))

static func _soltar_tapumes(pai: Node3D, l: Array[Transform3D]) -> void:
	var v := PackedVector3Array()
	var i := PackedInt32Array()
	for t in l:
		var k := v.size()
		for x in [-0.5, 0.5]:
			for y in [-0.5, 0.5]:
				for z in [-0.5, 0.5]:
					v.append(t * Vector3(x, y, z))
		for f in [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]:
			i.append(k + f)
	var o := ArrayOccluder3D.new()
	o.set_arrays(v, i)
	var n := OccluderInstance3D.new()
	n.occluder = o
	pai.add_child(n)

func colisor(tam: Vector3, pos: Vector3, giro := 0.0, inclina := 0.0) -> void:
	if mudo:
		return
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	c.shape = s
	c.position = pos + desloca
	c.rotation = Vector3(inclina, giro, 0)
	_corpo.add_child(c)

func telhado(larg: float, prof: float, alt: float, pos: Vector3, mat: Material) -> void:
	var a := pos + Vector3(-larg / 2, 0, -prof / 2)
	var b := pos + Vector3(larg / 2, 0, -prof / 2)
	var c := pos + Vector3(larg / 2, 0, prof / 2)
	var d := pos + Vector3(-larg / 2, 0, prof / 2)
	var k := minf(larg, prof) * 0.35
	var e := pos + Vector3(-larg / 2 + k, alt, 0)
	var f := pos + Vector3(larg / 2 - k, alt, 0)
	quad(mat, d, e, f, c)
	quad(mat, b, f, e, a)
	quad(mat, a, e, e, d)
	quad(mat, c, f, f, b)

func _curvo(mat: Material, p: Array, n: Array) -> void:
	## Quatro pontos com a normal de cada um: superfície redonda sem quina.
	var k: int = _grupo_de(mat).v.size()
	quad(mat, p[0], p[1], p[2], p[3])
	var g := _grupo_de(mat)
	if g.v.size() > k:
		for i in 4:
			g.n[k + i] = n[i]

func _grupo_de(mat: Material) -> Dictionary:
	return _grupo(mat.get_meta("junto")[0] if mat.has_meta("junto") else mat)

func cilindro(r0: float, r1: float, alt: float, pos: Vector3, mat: Material, lados := 8) -> void:
	if mudo:
		return
	lados = maxi(lados, 10 if maxf(r0, r1) < 0.12 else (18 if maxf(r0, r1) < 1.0 else 32))
	var cima := Vector3(0, alt, 0)
	var sobe := (r0 - r1) / maxf(alt, 0.001)
	for i in lados:
		var p := Vector3(cos(TAU * i / lados), 0, sin(TAU * i / lados))
		var q := Vector3(cos(TAU * (i + 1) / lados), 0, sin(TAU * (i + 1) / lados))
		var np := (p + Vector3(0, sobe, 0)).normalized()
		var nq := (q + Vector3(0, sobe, 0)).normalized()
		_curvo(mat, [pos + q * r0, pos + q * r1 + cima, pos + p * r1 + cima, pos + p * r0], [nq, nq, np, np])
		if r1 > 0.01:
			quad(mat, pos + cima, pos + p * r1 + cima, pos + q * r1 + cima, pos + cima)

func bola(r: float, pos: Vector3, mat: Material, achata := 0.85) -> void:
	if mudo:
		return
	var a := 8 if r < 5.0 else 14
	var l := 16 if r < 5.0 else 40
	var ponto := func(u: int, v: int) -> Vector3:
		return Vector3(sin(PI * u / a) * cos(TAU * v / l), cos(PI * u / a) * achata, sin(PI * u / a) * sin(TAU * v / l))
	for i in a:
		for j in l:
			var q := [ponto.call(i + 1, j + 1), ponto.call(i, j + 1), ponto.call(i, j), ponto.call(i + 1, j)]
			_curvo(mat, q.map(func(x): return pos + x * r), q.map(func(x): return (x / Vector3(1, achata, 1) / Vector3(1, achata, 1)).normalized()))

func _entregar_tapumes(pai: Node3D) -> void:
	if _tapumes.is_empty():
		return
	if depois == null:
		_soltar_tapumes(pai, _tapumes)
	else:
		depois.append(Construtor._soltar_tapumes.bind(pai, _tapumes))

func terminar(pai: Node3D, longe := 0.0) -> void:
	if mudo:
		_corpo.free()
		return
	if _corpo.get_child_count() > 0 or longe == 0.0:
		_corpo.collision_layer = camada
		pai.add_child(_corpo)
	else:
		_corpo.free()
	_entregar_tapumes(pai)
	for mat in _malhas:
		if depois == null:
			_soltar_malha(pai, mat, _malhas[mat], longe)
		else:
			depois.append(Construtor._soltar_malha.bind(pai, mat, _malhas[mat], longe))
	_malhas = {}

static func _soltar_malha(pai: Node3D, mat: Material, g: Dictionary, longe: float) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = g.v
	arr[Mesh.ARRAY_NORMAL] = g.n
	arr[Mesh.ARRAY_COLOR] = g.c
	arr[Mesh.ARRAY_INDEX] = g.i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var no := MeshInstance3D.new()
	no.mesh = m
	no.material_override = mat
	if longe > 0.0:
		no.visibility_range_end = longe
	pai.add_child(no)
