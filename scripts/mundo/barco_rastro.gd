class_name BarcoRastro
extends MeshInstance3D
## A esteira de espuma: uma fita que nasce na popa, abre em V e some.

const DURA := 5.0
const ENTRE := 0.10

var largura := 2.0
var _p: Array = []           ## [posição, lado, força, idade]
var _conta := 0.0
var _m := ImmediateMesh.new()

func _ready() -> void:
	top_level = true
	mesh = _m
	material_override = Agua._espuma(false)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY

func pontos() -> int:
	return _p.size()

func passar(em: Vector3, lado: Vector3, v: float, dt: float) -> void:
	_conta += dt
	if _p.is_empty() and absf(v) < 1.0:
		return
	for x in _p:
		x[3] += dt / DURA
	while not _p.is_empty() and _p[0][3] >= 1.0:
		_p.pop_front()
	if _conta >= ENTRE:
		_conta = 0.0
		_p.append([em, lado, clampf((absf(v) - 0.8) / 6.0, 0.0, 1.0), 0.0])
	_m.clear_surfaces()
	if _p.size() < 2:
		return
	_m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for x in _p:
		var abre: float = largura * 0.42 + x[3] * DURA * (0.5 + x[2] * 1.1)
		for e: float in [-1.0, 1.0]:
			_m.surface_set_color(Color(1, 1, 1, x[2]))
			_m.surface_set_uv(Vector2(0.5 + e * 0.5, x[3]))
			_m.surface_add_vertex(x[0] + x[1] * e * abre + Vector3(0, 0.05, 0))
	_m.surface_end()
