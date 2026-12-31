class_name Verde
extends RefCounted
## Árvores e capim. Cada um é um molde só, repetido com MultiMesh. A folha é um cartão com recorte,
## com a luz de uma bola: de longe a copa parece cheia, e não um monte de placas.

static var _tufo: ArrayMesh

static func molde(semente: int) -> ColegioObra:
	## Árvore de um metro de altura: tronco, galhos e cachos de folha.
	var o := ColegioObra.new()
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var casca := ColegioObra.tex("casca", 0.12).duplicate()
	casca.vertex_color_use_as_albedo = false  # a cor de cada árvore é só para as folhas
	casca.set_meta("tronco", true)
	var folha: StandardMaterial3D = ColegioObra.figura("folhas", false, true)
	folha.metallic_specular = 0.05  # sol rasante deixava a copa branca
	folha.roughness = 1.0
	var torto := Vector3(r.randf_range(-0.04, 0.04), 0.42, r.randf_range(-0.04, 0.04))
	o.torno([[0.030, 0.0], [0.020, 0.05], [0.017, 0.22], [0.013, 0.42]], Vector3.ZERO, casca, 6)
	for k in 6:
		var a := TAU * k / 6.0 + r.randf() * 0.7
		var de := Vector3(0, r.randf_range(0.26, 0.42), 0)
		var ate := Vector3(cos(a) * r.randf_range(0.14, 0.24), r.randf_range(0.55, 0.80), sin(a) * r.randf_range(0.14, 0.24))
		o.tubo(de, ate, 0.006, casca, 4)
	o.tubo(Vector3(0, 0.40, 0), torto + Vector3(0, 0.45, 0), 0.008, casca, 4)
	var meio := Vector3(0, 0.66, 0)
	for k in 15:
		var a := TAU * k * 0.382
		var h := (k + 0.5) / 15.0 * 2.0 - 1.0
		var p := meio + Vector3(cos(a) * sqrt(1.0 - h * h) * 0.21, h * 0.24, sin(a) * sqrt(1.0 - h * h) * 0.21) * r.randf_range(0.65, 1.1)
		var n := Vector3(r.randf_range(-1, 1), r.randf_range(-0.35, 0.8), r.randf_range(-1, 1)).normalized()
		var cima := n.cross(Vector3(r.randf_range(-1, 1), 0.2, r.randf_range(-1, 1))).normalized()
		var tam := r.randf_range(0.26, 0.37)
		for s in [-1.0, 1.0]:
			o.imagem(folha, p, n * s, tam, tam, Rect2(0, 0, 1, 1), Color.WHITE, cima)
	for mat in o._figuras:
		var g: Dictionary = o._figuras[mat]
		for i in g.v.size():
			g.n[i] = ((g.v[i] - meio) * Vector3(1, 0.8, 1) + Vector3(0, 0.12, 0)).normalized()
	return o

static func arvore(k: int) -> ArrayMesh:
	var o := molde(k * 11 + 5)
	o._corpo.free()
	return o._malha()

static func tufo() -> ArrayMesh:
	## Um punhado de capim: lâminas finas, escuras no pé e claras na ponta.
	if _tufo:
		return _tufo
	var r := RandomNumberGenerator.new()
	r.seed = 67
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for k in 22:
		var a := r.randf() * TAU
		var pe := Vector3(r.randf_range(-0.34, 0.34), -0.02, r.randf_range(-0.34, 0.34))
		var lado := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.006, 0.011)
		var tomba := Vector3(-sin(a), 0, cos(a)) * r.randf_range(0.02, 0.10)
		var h := r.randf_range(0.08, 0.22)
		var meio := pe + Vector3(0, h * 0.6, 0) + tomba * 0.4
		var ponta := pe + Vector3(0, h, 0) + tomba
		var seco := r.randf_range(0.0, 0.35)
		for t in [[pe - lado, 0.0], [meio - lado * 0.7, 0.6], [pe + lado, 0.0], [pe + lado, 0.0], [meio - lado * 0.7, 0.6], [meio + lado * 0.7, 0.6], [meio - lado * 0.7, 0.6], [ponta, 1.0], [meio + lado * 0.7, 0.6]]:
			v.append(t[0])
			n.append(Vector3(0, 1, 0))
			var cor := Color(0.05, 0.075, 0.018).lerp(Color(0.22, 0.30, 0.065), t[1]).lerp(Color(0.36, 0.30, 0.10), seco * t[1])
			cor.a = t[1]  # quanto o vento leva
			c.append(cor)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	_tufo = ArrayMesh.new()
	_tufo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/capim.gdshader")
	_tufo.surface_set_material(0, m)
	return _tufo

static func gramado(pai: Node3D, onde: Array[Transform3D]) -> void:
	## Em canteiros de 14 m, para o que está longe nem ser contado.
	var grupos := {}
	for t in onde:
		var k := Vector2i(floori(t.origin.x / 14.0), floori(t.origin.z / 14.0))
		if not grupos.has(k):
			grupos[k] = []
		grupos[k].append(t)
	for k in grupos:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tufo()
		mm.instance_count = grupos[k].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, grupos[k][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 60.0
		n.add_to_group("gramado")
		pai.add_child(n)

static func mata(pai: Node3D, onde: Array[Transform3D], k: int) -> void:
	## Árvores de longe: sem sombra e em poucos tons, para a cor não chamar mais que a cidade.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Texturas.objeto("arvore_%d" % k)
	mm.instance_count = onde.size()
	for i in onde.size():
		mm.set_instance_transform(i, onde[i])
		mm.set_instance_color(i, ([Color(0.34, 0.45, 0.20), Color(0.40, 0.47, 0.20), Color(0.28, 0.40, 0.18)][i % 3] as Color).srgb_to_linear() * 1.4)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(n)
