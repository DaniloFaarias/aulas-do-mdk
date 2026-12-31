class_name ArmaEfeitos
extends Node3D
## O que se vê dos tiros e das bagunças: risco, clarão, cápsula, marca na parede, poeira, faísca e nuvens.
## Tudo sai de reservas com tamanho fixo: por mais que se atire, não nasce nada novo.

const MARCAS := 70
const MANCHAS := 24
const RISCOS := 12
const CAPSULAS := 18
const SOPROS := 8

class Decalque extends MultiMeshInstance3D:
	## Quadradinhos colados na parede; passou do limite, o mais velho dá o lugar.
	var limite := 0
	var feitos := 0
	func montar(quantos: int, tam: float, foto: Texture2D) -> void:
		limite = quantos
		var q := QuadMesh.new()
		q.size = Vector2.ONE * tam
		var m := StandardMaterial3D.new()
		m.albedo_texture = foto
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = q
		multimesh.instance_count = quantos
		multimesh.visible_instance_count = 0
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		custom_aabb = AABB(Vector3(-4000, -200, -4000), Vector3(8000, 600, 8000))
	func colar(p: Vector3, n: Vector3, c: Color, tam := 1.0) -> void:
		var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized().rotated(n.normalized(), randf() * TAU)
		var i := feitos % limite
		multimesh.set_instance_transform(i, Transform3D(Basis(x, n.cross(x), n).scaled_local(Vector3.ONE * tam), p + n * (0.012 + 0.0004 * (i % 20))))
		multimesh.set_instance_color(i, c)
		feitos += 1
		multimesh.visible_instance_count = mini(feitos, limite)

static var _fotos := {}

var marcas := Decalque.new()
var manchas := Decalque.new()
var _riscos: Array[MeshInstance3D] = []
var _caps: Array[Dictionary] = []
var _poeiras: Array[CPUParticles3D] = []
var _faiscas: Array[CPUParticles3D] = []
var _fogo := MeshInstance3D.new()
var _luz := OmniLight3D.new()
var _jatos := {}         ## quem -> partículas
var _nr := 0
var _nc := 0
var _np := 0
var _nf := 0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	marcas.montar(MARCAS, 0.13, foto("furo"))
	manchas.montar(MANCHAS, 1.0, foto("mancha"))
	add_child(marcas)
	add_child(manchas)
	var fio := BoxMesh.new()
	fio.size = Vector3(0.022, 0.022, 1.0)
	fio.material = _brilho(Color(1.0, 0.86, 0.5, 0.75))
	for k in RISCOS:
		var r := MeshInstance3D.new()
		r.mesh = fio
		_some(r)
		_riscos.append(r)
	var estojo := CylinderMesh.new()
	estojo.top_radius = 0.011
	estojo.bottom_radius = 0.012
	estojo.height = 0.05
	estojo.radial_segments = 8
	estojo.rings = 1
	for k in CAPSULAS:
		var c := MeshInstance3D.new()
		c.mesh = estojo
		var m := StandardMaterial3D.new()
		m.metallic = 0.3
		m.roughness = 0.35
		c.material_override = m
		_some(c)
		_caps.append({"no": c, "v": Vector3.ZERO, "t": 0.0, "chao": 0.0})
	for k in SOPROS:
		_poeiras.append(_sopro(14, 0.7, 0.16, 0.5, 1.6))
		var f := _sopro(12, 0.35, 0.03, 0.05, 5.0)
		f.gravity = Vector3(0, -9, 0)
		(f.mesh as QuadMesh).material = _brilho(Color(1.0, 0.8, 0.35))
		_faiscas.append(f)
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.42)
	var m := _brilho(Color(1.0, 0.85, 0.5))
	m.albedo_texture = foto("clarao")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	q.material = m
	_fogo.mesh = q
	_some(_fogo)
	_luz.light_color = Color(1.0, 0.78, 0.42)
	_luz.omni_range = 7.0
	_luz.light_energy = 1.5
	_luz.visible = false
	add_child(_luz)

func _some(n: GeometryInstance3D) -> void:
	n.visible = false
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

static func _brilho(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func foto(nome: String) -> Texture2D:
	## Manchas pequenas, desenhadas uma vez só.
	if not _fotos.has(nome):
		var n := 64
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var f := FastNoiseLite.new()
		f.seed = 9
		f.frequency = 0.9
		for y in n:
			for x in n:
				var p := Vector2(x - n / 2 + 0.5, y - n / 2 + 0.5) / (n / 2.0)
				var r := p.length()
				var a := p.angle()
				var c := Color(1, 1, 1, 0)
				match nome:
					"nuvem": c.a = pow(clampf(1.0 - r, 0.0, 1.0), 1.4)
					"furo":
						var g := r * (1.0 + 0.35 * f.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0))
						var luz := 0.05 if g < 0.32 else 0.75
						c = Color(luz, luz, luz, 0.95 if g < 0.36 else clampf(0.75 - (g - 0.36) * 1.6, 0.0, 0.7))
					"mancha":
						var borda := 0.52 + 0.42 * absf(f.get_noise_2d(cos(a) * 3.2, sin(a) * 3.2)) + 0.14 * sin(a * 5.0 + 1.0)
						c.a = 1.0 - smoothstep(borda - 0.05, borda, r)
						c = Color(1.0, 0.72, 0.10, c.a) if r < 0.24 else Color(0.97, 0.96, 0.88, c.a * 0.85)
					"clarao":
						var pontas := 0.30 + 0.70 * pow(absf(cos(a * 2.5)), 6.0)
						c.a = pow(clampf(1.0 - r / pontas, 0.0, 1.0), 0.8)
				im.set_pixel(x, y, c)
		im.generate_mipmaps()
		_fotos[nome] = ImageTexture.create_from_image(im)
	return _fotos[nome]

func _sopro(quantos: int, vida: float, de: float, ate: float, rapido: float) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.emitting = false
	f.one_shot = true
	f.explosiveness = 0.95
	f.amount = quantos
	f.lifetime = vida
	f.local_coords = false
	f.spread = 38.0
	f.gravity = Vector3(0, -1.2, 0)
	f.damping_min = 2.0
	f.damping_max = 3.0
	f.initial_velocity_min = rapido * 0.4
	f.initial_velocity_max = rapido
	f.scale_amount_min = de
	f.scale_amount_max = ate
	f.mesh = _folha()
	f.color_ramp = _apaga(0.7)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	return f

static func _folha() -> QuadMesh:
	var q := QuadMesh.new()
	var m := _brilho(Color.WHITE)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true  # sem isto o tamanho se perde, e quem ainda não saiu vira uma bola preta
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = foto("nuvem")
	q.material = m
	return q

static func _apaga(a: float) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, a))
	g.set_color(1, Color(1, 1, 1, 0))
	return g

# ---------- cada coisa ----------

func risco(de: Vector3, ate: Vector3) -> void:
	var l := de.distance_to(ate)
	if l < 0.6:
		return
	var r := _riscos[_nr % RISCOS]
	_nr += 1
	r.global_transform = Transform3D(Basis.looking_at(ate - de, Vector3.UP if absf((ate - de).normalized().y) < 0.99 else Vector3.RIGHT).scaled_local(Vector3(1, 1, l)), (de + ate) / 2)
	r.set_meta("t", 0.06)
	r.visible = true

func clarao(p: Vector3, _dir: Vector3, tam := 1.0) -> void:
	_fogo.global_position = p
	_fogo.scale = Vector3.ONE * tam * randf_range(0.8, 1.2)
	_fogo.rotation.z = randf() * TAU
	_fogo.set_meta("t", 0.05)
	_fogo.visible = true
	_luz.global_position = p
	_luz.visible = true

func capsula(p: Vector3, lado: Vector3, c: Color, chao: float) -> void:
	var k := _caps[_nc % CAPSULAS]
	_nc += 1
	k.no.global_position = p
	k.no.material_override.albedo_color = c
	k.no.visible = true
	k.v = lado.normalized() * randf_range(1.2, 2.0) + Vector3(0, randf_range(1.6, 2.4), 0)
	k.t = 3.0
	k.chao = chao + 0.02

func marca(p: Vector3, n: Vector3) -> void:
	marcas.colar(p, n, Color.WHITE, randf_range(0.8, 1.2))

func mancha(p: Vector3, n: Vector3, tam := 0.55, c := Color.WHITE) -> void:
	manchas.colar(p, n, c, tam)

func poeira(p: Vector3, n: Vector3, c: Color, tam := 1.0) -> void:
	_soltar(_poeiras[_np % SOPROS], p, n, c, tam)
	_np += 1

func faisca(p: Vector3, n: Vector3) -> void:
	_soltar(_faiscas[_nf % SOPROS], p, n, Color.WHITE, 1.0)
	_nf += 1

func _soltar(f: CPUParticles3D, p: Vector3, n: Vector3, c: Color, tam: float) -> void:
	f.global_position = p
	f.direction = n
	f.color = c
	f.scale = Vector3.ONE * tam
	f.restart()

func estouro(p: Vector3, raio: float) -> void:
	## Clarão, anel no chão, fumaça e papel picado.
	clarao(p + Vector3(0, 0.3, 0), Vector3.UP, 7.0)
	Enfeite.onda(self, p, raio, Color(1.0, 0.7, 0.25), 0.3)
	for c in [Color(0.45, 0.43, 0.42), Color(0.7, 0.68, 0.64)]:
		poeira(p + Vector3(0, 0.3, 0), Vector3.UP, c, 2.2)
	for k in 3:
		faisca(p + Vector3(0, 0.2, 0), Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)).normalized())
	poeira(p + Vector3(0, 0.3, 0), Vector3.UP, Color(0.85, 0.12, 0.08), 0.6)
	marcas.colar(p, Vector3.UP, Color(0.25, 0.23, 0.22), 9.0)

func nuvem(pai: Node3D, raio: float) -> CPUParticles3D:
	## O fedor: uma névoa verde baixa e grossa.
	var f := CPUParticles3D.new()
	f.amount = 60
	f.lifetime = 3.2
	f.preprocess = 1.2
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = raio * 0.62
	f.direction = Vector3.UP
	f.spread = 60.0
	f.gravity = Vector3(0, 0.12, 0)
	f.initial_velocity_min = 0.1
	f.initial_velocity_max = 0.45
	f.scale_amount_min = 1.6
	f.scale_amount_max = 3.0
	f.mesh = _folha()
	var g := Gradient.new()
	g.set_color(0, Color(0.45, 0.62, 0.10, 0.0))
	g.set_color(1, Color(0.36, 0.50, 0.12, 0.0))
	g.add_point(0.25, Color(0.46, 0.66, 0.12, 0.30))
	g.add_point(0.7, Color(0.40, 0.58, 0.12, 0.20))
	f.color_ramp = g
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(f)
	f.position.y = 0.7
	return f

func jato(quem: Node3D, ligado: bool, de: Vector3, dir: Vector3) -> void:
	if not _jatos.has(quem):
		if not ligado:
			return
		var n := _sopro(70, 0.75, 0.25, 0.85, 9.0)
		n.one_shot = false
		n.explosiveness = 0.0
		n.spread = 9.0
		n.gravity = Vector3(0, -0.6, 0)
		n.initial_velocity_min = 6.5
		n.damping_min = 4.0
		n.damping_max = 7.0
		n.color = Color(0.95, 0.97, 1.0)
		_jatos[quem] = n
	var f: CPUParticles3D = _jatos[quem]
	f.emitting = ligado
	if ligado:
		f.global_position = de
		f.direction = dir

func atualizar(dt: float) -> void:
	for n: Node3D in _riscos + [_fogo]:
		if n.visible:
			n.set_meta("t", n.get_meta("t") - dt)
			n.visible = n.get_meta("t") > 0.0
	_luz.visible = _fogo.visible
	for k in _caps:
		if k.t <= 0.0:
			continue
		k.t -= dt
		k.no.visible = k.t > 0.0
		if k.v == Vector3.ZERO:
			continue
		k.v.y -= 12.0 * dt
		k.no.global_position += k.v * dt
		k.no.rotation += Vector3(11, 5, 7) * dt
		if k.no.global_position.y < k.chao:
			k.no.global_position.y = k.chao
			k.v = Vector3(k.v.x * 0.4, -k.v.y * 0.35, k.v.z * 0.4) if k.v.y < -0.6 else Vector3.ZERO
	for q in _jatos.keys():
		if not is_instance_valid(q):
			_jatos[q].queue_free()
			_jatos.erase(q)
