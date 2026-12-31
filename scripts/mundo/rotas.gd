class_name Rotas
extends RefCounted
## Caminho mais curto pelas ruas, para o mapa e o radar. Serve para qualquer desenho de rua:
## hoje os cruzamentos são os da cidade em grade; depois entram as estradas curvas.

var _a := AStar3D.new()
var _ligas: Array = []        ## [id, id]

func cruzamento(p: Vector3) -> int:
	var id := _a.get_available_point_id()
	_a.add_point(id, p)
	return id

func ligar(a: int, b: int) -> void:
	_a.connect_points(a, b)
	_ligas.append([a, b])

func _na_rua(p: Vector3) -> Array:
	## [ponto da rua, id, id]: onde p encosta na rua mais perto.
	var melhor := []
	var d := INF
	for l in _ligas:
		var q := Geometry3D.get_closest_point_to_segment(p, _a.get_point_position(l[0]), _a.get_point_position(l[1]))
		var e := q.distance_squared_to(p)
		if e < d:
			d = e
			melhor = [q, l[0], l[1]]
	return melhor

func caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	## Da rua mais perto de "de" até "ate". Vazio se não houver rua ou caminho.
	de.y = 0.0
	ate.y = 0.0
	var a := _na_rua(de)
	var b := _na_rua(ate)
	if a.is_empty():
		return PackedVector3Array()
	if (a[1] == b[1] and a[2] == b[2]):
		return PackedVector3Array([a[0], b[0], ate])
	var melhor := PackedVector3Array()
	var curto := INF
	for i in [a[1], a[2]]:
		for j in [b[1], b[2]]:
			var meio := _a.get_point_path(i, j)
			if meio.is_empty():
				continue
			var r := PackedVector3Array([a[0]])
			r.append_array(meio)
			r.append_array([b[0], ate])
			var c := comprimento(r)
			if c < curto:
				curto = c
				melhor = r
	return melhor

static func comprimento(r: PackedVector3Array) -> float:
	var c := 0.0
	for k in r.size() - 1:
		c += r[k].distance_to(r[k + 1])
	return c
