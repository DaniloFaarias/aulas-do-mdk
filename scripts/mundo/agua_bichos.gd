class_name AguaBichos
extends Node3D
## Gaivotas em cima dos píeres e cardumes no raso. Uma malha múltipla para cada bando, sem corpo.
## A gaivota só aparece de dia: de madrugada o céu fica vazio.

var bandos: Array = []       ## [malha múltipla, centro, é peixe]
var _t := 0.0
var _n := 0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for x in Agua.mundo.pieres:
		var ponta: Vector3 = x[0] + x[1] * x[2]
		if absf(x[3] - Agua.mundo.reg.mar) < 2.0:  # gaivota é do mar
			_bando(false, 9, ponta + Vector3(0, 11.0, 0))
		_bando(true, 16, ponta + x[1] * 6.0 - Vector3(0, x[3] - Agua.mundo._nivel(ponta) + 1.4, 0))

func _bando(peixe: bool, quantos: int, em: Vector3) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = _peixe() if peixe else _gaivota()
	m.instance_count = quantos
	for i in quantos:
		m.set_instance_custom_data(i, Color(randf(), randf(), randf()))
	m.custom_aabb = AABB(Vector3(-40, -9, -40), Vector3(80, 18, 80))
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.position = em
	n.visibility_range_end = 45.0 if peixe else 260.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	bandos.append([m, n, peixe])

static func _material(peixe: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bicho.gdshader")
	m.set_shader_parameter("peixe", peixe)
	return m

static func _malha(faces: Array, mat: Material) -> ArrayMesh:
	## faces: [cor, [ponto, balanço], [ponto, balanço], [ponto, balanço]]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		var n: Vector3 = (f[3][0] - f[1][0]).cross(f[2][0] - f[1][0]).normalized()
		for k in range(1, 4):
			s.set_color(f[0])
			s.set_uv(Vector2(f[k][1], 0))
			s.set_normal(n if n.y >= 0.0 else -n)
			s.add_vertex(f[k][0])
	var m := s.commit()
	m.surface_set_material(0, mat)
	return m

static func _fuso(f: Array, cores: Array, larg: float, alto: float, z0: float, z1: float, aneis: int, solta: float) -> void:
	## Corpo afinado nas pontas; cores = [costas, barriga]; solta = quanto a ponta de trás balança.
	for i in aneis:
		var k := [float(i) / aneis, float(i + 1) / aneis]
		for j in 8:
			var p := []
			for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var a: float = TAU * (j + q[1]) / 8.0
				var r: float = pow(sin(PI * clampf(k[q[0]] * 0.94 + 0.03, 0.0, 1.0)), 0.75)
				p.append([Vector3(cos(a) * larg * r, sin(a) * alto * r, lerpf(z0, z1, k[q[0]])), maxf(0.0, k[q[0]] - 0.35) * solta])
			var cor: Color = cores[0] if j < 4 else cores[1]
			f.append([cor, p[0], p[1], p[2]])
			f.append([cor, p[0], p[2], p[3]])

static var _prontos := {}

static func _gaivota() -> Mesh:
	if not _prontos.has("gaivota"):
		var f := []
		var branco := Color(0.90, 0.90, 0.88)
		var cinza := Color(0.56, 0.60, 0.64)
		var preto := Color(0.10, 0.10, 0.11)
		_fuso(f, [branco, branco], 0.09, 0.09, -0.34, 0.30, 7, 0.0)
		f.append([Color(0.85, 0.62, 0.15), [Vector3(-0.03, 0, -0.33), 0], [Vector3(0.03, 0, -0.33), 0], [Vector3(0, -0.03, -0.46), 0]])
		f.append([branco, [Vector3(0, 0.02, 0.18), 0], [Vector3(-0.12, 0, 0.44), 0], [Vector3(0.12, 0, 0.44), 0]])
		for e: float in [-1.0, 1.0]:
			var a := [Vector3(e * 0.05, 0.04, -0.15), 0.0]
			var b := [Vector3(e * 0.05, 0.03, 0.12), 0.0]
			var c := [Vector3(e * 0.38, 0.04, -0.20), 0.8]
			var d := [Vector3(e * 0.36, 0.03, 0.06), 0.8]
			var g := [Vector3(e * 0.66, 0.02, -0.08), 1.0]
			var h := [Vector3(e * 0.64, 0.02, 0.06), 1.0]
			var i := [Vector3(e * 0.84, 0.01, 0.10), 1.15]
			f.append_array([[cinza, a, c, d], [cinza, a, d, b], [cinza, c, g, h], [cinza, c, h, d], [preto, g, i, h]])
		_prontos.gaivota = _malha(f, _material(false))
	return _prontos.gaivota

static func _peixe() -> Mesh:
	if not _prontos.has("peixe"):
		var f := []
		var costas := Color(0.20, 0.32, 0.36)
		_fuso(f, [costas, Color(0.70, 0.76, 0.76)], 0.035, 0.075, -0.18, 0.17, 7, 1.2)
		for e: float in [-1.0, 1.0]:
			f.append([costas, [Vector3(0, 0, 0.14), 0.8], [Vector3(0, e * 0.09, 0.27), 1.4], [Vector3(0, 0, 0.21), 1.0]])
		f.append([costas, [Vector3(0, 0.06, -0.05), 0.1], [Vector3(0, 0.12, 0.03), 0.2], [Vector3(0, 0.05, 0.08), 0.3]])
		_prontos.peixe = _malha(f, _material(true))
	return _prontos.peixe

func _process(dt: float) -> void:
	_t += dt
	_n += 1
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	for b in bandos:
		var n: MultiMeshInstance3D = b[1]
		n.visible = (b[2] or Agua.mundo.jogo.ceu.noite < 0.6) and n.global_position.distance_to(cam.global_position) < n.visibility_range_end + 45.0
		if not n.visible:
			continue
		for i in b[0].instance_count:
			var s: Color = b[0].get_instance_custom_data(i)
			var p: Vector3
			var q: Vector3
			if b[2]:  # o cardume passeia junto, cada um no seu lugar
				var em := func(t: float) -> Vector3: return Vector3(sin(t * 0.21) * 7.0 + sin(t * 0.47) * 2.0, sin(t * 0.3) * 0.3, cos(t * 0.17) * 5.0)
				var solto := Vector3(s.r - 0.5, (s.g - 0.5) * 0.5, s.b - 0.5) * 3.0
				p = em.call(_t + s.r * 0.6) + solto
				q = em.call(_t + s.r * 0.6 + 0.2) + solto
			else:  # cada gaivota no seu círculo, uns para cada lado
				var raio := 9.0 + s.r * 20.0
				var gira := (0.32 + s.g * 0.2) * (1.0 if s.b > 0.4 else -1.0)
				var em := func(t: float) -> Vector3: return Vector3(cos(t * gira + s.r * TAU) * raio, sin(t * 0.4 + s.g * 9.0) * 2.0 + s.b * 6.0, sin(t * gira + s.r * TAU) * raio * 0.7)
				p = em.call(_t)
				q = em.call(_t + 0.2)
			b[0].set_instance_transform(i, Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p))
