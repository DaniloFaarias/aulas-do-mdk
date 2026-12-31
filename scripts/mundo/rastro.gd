class_name Rastro
extends Node3D
## Marca de pneu no chão e fumaça de quem canta pneu. Vale para qualquer carro, do jogador ou não.
## As marcas são um número fixo de tiras: a mais nova toma o lugar da mais velha.

const TIRAS := 700
const PASSO := 0.45      ## metros de cada tira
const PERTO := 60.0      ## só risca o chão perto de algum jogador

var riscos := 0          ## quantas tiras já foram postas
var _mm := MultiMesh.new()
var _ponta := {}         ## por carro: onde cada roda de trás terminou a última tira
var _fumaca := {}

func _ready() -> void:
	var tira := PlaneMesh.new()
	tira.size = Vector2(0.2, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.03, 0.03, 0.035)
	tira.material = m
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = tira
	_mm.instance_count = TIRAS
	_mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-3000, -50, -3000), Vector3(6000, 200, 6000))
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)

func _physics_process(_dt: float) -> void:
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		var forte := c.canta()
		if forte > 0.3 and not _perto(c):
			forte = 0.0
		var id := c.get_instance_id()
		if forte > 0.3:
			_riscar(c, id, forte)
		else:
			_ponta.erase(id)
		_fumar(c, id, forte)
	for id in _fumaca.keys():
		if not is_instance_valid(_fumaca[id]):
			_fumaca.erase(id)
			_ponta.erase(id)

func _perto(c: Carro) -> bool:
	for p in Partida.jogadores:
		if p.global_position.distance_to(c.global_position) < PERTO:
			return true
	return false

func _riscar(c: Carro, id: int, forte: float) -> void:
	var agora := c.rodas_de_tras()
	if not _ponta.has(id):
		_ponta[id] = agora
		return
	for i in agora.size():
		var a: Vector3 = _ponta[id][i]
		var d := agora[i] - a
		if d.length() < PASSO:
			continue
		_ponta[id][i] = agora[i]
		if d.length() > 3.0:  # o carro foi levado para outro lugar
			continue
		var z := d.normalized()
		var x := c.global_basis.y.cross(z).normalized()
		# cada tira fica um fio mais alta que a outra, para não piscarem quando se cruzam
		var meio := (a + agora[i]) / 2 + c.global_basis.y * (0.012 + riscos % 8 * 0.0012)
		_mm.set_instance_transform(riscos % TIRAS, Transform3D(Basis(x, z.cross(x), z * d.length()), meio))
		_mm.set_instance_color(riscos % TIRAS, Color(1, 1, 1, clampf(forte * 0.75, 0.2, 0.62)))
		riscos += 1
		_mm.visible_instance_count = mini(riscos, TIRAS)

func _fumar(c: Carro, id: int, forte: float) -> void:
	if forte > 0.45 and not _fumaca.has(id):
		_fumaca[id] = _nova_fumaca(c)
	if _fumaca.has(id) and is_instance_valid(_fumaca[id]):
		_fumaca[id].emitting = forte > 0.45

func _nova_fumaca(c: Carro) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	var folha := QuadMesh.new()
	folha.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _bolota()
	folha.material = m
	f.mesh = folha
	f.amount = 26
	f.lifetime = 1.1
	f.local_coords = false
	f.emitting = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var pontos := PackedVector3Array()
	for p in c.rodas_de_tras():
		pontos.append(c.global_transform.affine_inverse() * p + Vector3(0, 0.15, 0))
	f.emission_points = pontos
	f.direction = Vector3.UP
	f.spread = 50.0
	f.gravity = Vector3(0, 0.9, 0)
	f.initial_velocity_min = 0.3
	f.initial_velocity_max = 1.1
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.3
	var cresce := Curve.new()
	cresce.max_value = 2.0
	cresce.add_point(Vector2(0, 0.35))
	cresce.add_point(Vector2(1, 1.9))
	f.scale_amount_curve = cresce
	var some := Gradient.new()
	some.set_color(0, Color(0.85, 0.85, 0.87, 0.55))
	some.set_color(1, Color(0.8, 0.8, 0.82, 0.0))
	f.color_ramp = some
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(f)
	return f

func _bolota() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t
