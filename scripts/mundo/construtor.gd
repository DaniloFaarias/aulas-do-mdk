class_name Construtor
extends RefCounted
## Junta milhares de peças em poucas malhas (uma por material), para a cidade ficar leve.

var _malhas := {}
var _corpo := StaticBody3D.new()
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
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = f[0] * h
		var u: Vector3 = f[1] * h
		var w: Vector3 = f[2] * h
		quad(mat, pos + b * (n - u + w), pos + b * (n + u + w), pos + b * (n + u - w), pos + b * (n - u - w))
	if solido:
		colisor(tam, pos, giro)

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

func cilindro(r0: float, r1: float, alt: float, pos: Vector3, mat: Material, lados := 8) -> void:
	for i in lados:
		var p := Vector3(cos(TAU * i / lados), 0, sin(TAU * i / lados))
		var q := Vector3(cos(TAU * (i + 1) / lados), 0, sin(TAU * (i + 1) / lados))
		quad(mat, pos + q * r0, pos + q * r1 + Vector3(0, alt, 0), pos + p * r1 + Vector3(0, alt, 0), pos + p * r0)
		if r1 > 0.01:
			quad(mat, pos + Vector3(0, alt, 0), pos + p * r1 + Vector3(0, alt, 0), pos + q * r1 + Vector3(0, alt, 0), pos + Vector3(0, alt, 0))

func bola(r: float, pos: Vector3, mat: Material, achata := 0.85) -> void:
	if mudo:
		return
	var a := 5
	var l := 8
	for i in a:
		for j in l:
			var p := func(u: int, v: int) -> Vector3:
				var t := PI * u / a
				var f := TAU * v / l + u * 0.3
				return pos + Vector3(sin(t) * cos(f), cos(t) * achata, sin(t) * sin(f)) * r
			quad(mat, p.call(i + 1, j + 1), p.call(i, j + 1), p.call(i, j), p.call(i + 1, j))

func terminar(pai: Node3D, longe := 0.0) -> void:
	if mudo:
		_corpo.free()
		return
	if _corpo.get_child_count() > 0 or longe == 0.0:
		_corpo.collision_layer = camada
		pai.add_child(_corpo)
	else:
		_corpo.free()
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
