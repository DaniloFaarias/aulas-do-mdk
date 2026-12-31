class_name Terreno
extends RefCounted
## O chão da região: uma malha de 5 em 5 metros por ladrilho, com o mesmo desenho para pisar.

const PASSO := 5.0

var cid: CidadeNova
var reg: Regiao
var _mato: Material
var _campus: Rect2

func _init(cidade: CidadeNova) -> void:
	cid = cidade
	reg = cidade.regiao
	_mato = Texturas.material("mato", 0.12)
	_campus = cidade.colegio.terreno

func tem_terra(area: Rect2) -> bool:
	for i in 7:
		for j in 7:
			if reg.altura(area.position.x + area.size.x * i / 6.0, area.position.y + area.size.y * j / 6.0) > reg.mar - 3.0:
				return true
	return false

func agua() -> void:
	var n := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2(9000, 9000)
	n.mesh = m
	n.material_override = Texturas.material("agua", 0.05)
	n.position = Vector3(800, reg.mar, 0)
	cid.add_child(n)

func montar(pai: Node3D, area: Rect2, depois: Array) -> void:
	var n := int(area.size.x / PASSO) + 1
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var idx := PackedInt32Array()
	var alt := PackedFloat32Array()
	for j in n:
		for i in n:
			var x := area.position.x + i * PASSO
			var z := area.position.y + j * PASSO
			var y := reg.altura(x, z)
			if _campus.grow(-0.5).has_point(Vector2(x, z)):
				y -= 3.0  # ali o chão é do colégio
			v.append(Vector3(x, y, z))
			alt.append(y)
			nor.append(Vector3(reg.altura(x - 2, z) - reg.altura(x + 2, z), 4.0, reg.altura(x, z - 2) - reg.altura(x, z + 2)).normalized())
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	depois.append(Terreno._soltar.bind(pai, v, nor, idx, _mato))
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var h := HeightMapShape3D.new()
	h.map_width = n
	h.map_depth = n
	h.map_data = alt
	forma.shape = h
	forma.scale = Vector3(PASSO, 1, PASSO)
	forma.position = Vector3(area.get_center().x, 0, area.get_center().y)
	corpo.add_child(forma)
	pai.add_child(corpo)

static func _soltar(pai: Node3D, v: PackedVector3Array, nor: PackedVector3Array, idx: PackedInt32Array, mat: Material) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	pai.add_child(n)
