class_name Colegio
extends NavigationRegion3D
## O colégio: terreno, prédio por dentro e âncoras. Medidas em metros a partir da origem dele.
## Onde fica e as âncoras estão em dados/colegio.json. O resto do jogo só usa "pontos", "terreno",
## dentro() e _energia().

signal fez_som(nome: String, forca: float, tom: float)   ## o Jogo toca

const ALT := 3.1
const ESP := 0.18
const PORTA := 1.35
const PORTA_ALT := 2.6

var pontos := {}         ## âncoras, já em metros do mundo
var terreno := Rect2()   ## só o colégio constrói aqui dentro
var luzes: Array[Light3D] = []
var _tubo := StandardMaterial3D.new()
var c := Construtor.new()
var _pisca := 0.0

func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/colegio.json"))
	terreno = Rect2(d.terreno[0], d.terreno[1], d.terreno[2], d.terreno[3])
	position = Vector3(d.em[0], d.em[1], d.em[2])
	for nome in d.ancoras:
		pontos[nome] = position + Vector3(d.ancoras[nome][0], d.ancoras[nome][1], d.ancoras[nome][2])

func _ready() -> void:
	_tubo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tubo.albedo_color = Color(0.12, 0.13, 0.13)
	_construir()
	c.terminar(self)
	var n := NavigationMesh.new()
	n.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	n.cell_size = 0.15
	n.cell_height = 0.1
	n.agent_radius = 0.3
	n.agent_height = 1.8
	n.agent_max_climb = 0.2
	navigation_mesh = n
	bake_navigation_mesh(false)
	Partida.energia_mudou.connect(_energia)

func dentro(p: Vector3) -> bool:
	## Debaixo do telhado: ali quem ronda é o inspetor do colégio, e não os da rua.
	var q := p - global_position
	return absf(q.x) < 22.0 and q.z < -13.0 and q.z > -43.0

func atualizar(_dt: float, _hora: float) -> void:
	## Chamado em todo passo de física, com a hora do jogo.
	pass

func ronda() -> Array[Vector3]:
	## Por onde o inspetor passa.
	var r: Array[Vector3] = []
	while pontos.has("ronda_%d" % (r.size() + 1)):
		r.append(pontos["ronda_%d" % (r.size() + 1)])
	return r

func _process(dt: float) -> void:
	_pisca -= dt
	if Partida.energia and _pisca <= 0.0:
		_pisca = randf_range(0.04, 0.6)
		luzes[1].light_energy = 0.1 if randf() < 0.4 else 1.5

func caixa(t: Vector3, p: Vector3, m: Material, solido := true, giro := 0.0) -> void:
	c.caixa(t, p, m, solido, giro)

func _vidro() -> StandardMaterial3D:
	return Texturas.material("agua", 0.5, Color(0.9, 0.9, 0.95))

func placa(t: String, p: Vector3, tam: float, cor := Color(0.9, 0.9, 0.82), giro := 0.0) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 72
	l.pixel_size = tam / 72.0
	l.modulate = cor
	l.outline_size = 0
	l.shaded = true
	l.position = p
	l.rotation.y = giro
	add_child(l)

func parede(a: Vector2, b: Vector2, mat: Material, portas := [], janelas := []) -> void:
	## Parede reta de a até b (x, z). portas e janelas: distâncias a partir de a.
	var dir := (b - a).normalized()
	var comp := a.distance_to(b)
	var ang := -dir.angle()
	var vaos := []
	for p in portas:
		vaos.append([p - PORTA / 2, p + PORTA / 2, 0.0, PORTA_ALT])
	for j in janelas:
		vaos.append([j - 0.9, j + 0.9, 1.15, 2.35])
	vaos.sort_custom(func(p, q): return p[0] < q[0])
	var pedaco := func(s0: float, s1: float, y0: float, y1: float) -> void:
		if s1 - s0 < 0.01 or y1 - y0 < 0.01:
			return
		var m := a + dir * (s0 + s1) / 2
		caixa(Vector3(s1 - s0, y1 - y0, ESP), Vector3(m.x, (y0 + y1) / 2, m.y), mat, true, ang)
	var ate := 0.0
	for v in vaos:
		pedaco.call(ate, v[0], 0.0, ALT)
		pedaco.call(v[0], v[1], v[3], ALT)
		pedaco.call(v[0], v[1], 0.0, v[2])
		if v[2] > 0.0:
			var m: Vector2 = a + dir * (v[0] + v[1]) / 2
			caixa(Vector3(v[1] - v[0], v[3] - v[2], 0.04), Vector3(m.x, (v[2] + v[3]) / 2, m.y), _vidro(), true, ang)
			for k in [-0.6, -0.3, 0.0, 0.3, 0.6]:
				var g: Vector2 = m + dir * k
				caixa(Vector3(0.03, v[3] - v[2], 0.10), Vector3(g.x, (v[2] + v[3]) / 2, g.y), Texturas.material("metal"), false, ang)
		ate = v[1]
	pedaco.call(ate, comp, 0.0, ALT)

func _chao() -> void:
	var t := Rect2(terreno.position - Vector2(position.x, position.z), terreno.size)
	var m := t.get_center()
	caixa(Vector3(t.size.x, 0.5, t.size.y), Vector3(m.x, -0.25 - position.y, m.y), Texturas.material("mato", 0.1))
	caixa(Vector3(5, 0.06, 22), Vector3(0, 0.0, -3), Texturas.material("calcada", 0.4), false)

func _construir() -> void:
	_chao()
	var fora := Texturas.material("reboco", 0.4, Color(1.15, 0.72, 0.55))
	var dentro := Texturas.material("parede_escola", 0.5)
	var x0 := -21.0
	var x1 := 21.0
	caixa(Vector3(42, 0.12, 28), Vector3(0, 0.0, -28), Texturas.material("piso", 0.5))
	caixa(Vector3(42, 0.14, 28), Vector3(0, ALT + 0.07, -28), Texturas.material("forro", 0.5))
	c.telhado(44, 30, 2.6, Vector3(0, ALT + 0.14, -28), Texturas.material("telha", 0.5))
	parede(Vector2(x0, -14), Vector2(x1, -14), fora, [21.0], [4.0, 9.0, 33.0, 38.0])
	parede(Vector2(x0, -42), Vector2(x1, -42), fora, [], [5.0, 10.0, 32.0, 37.0])
	parede(Vector2(x0, -42), Vector2(x0, -14), fora, [14.1])
	parede(Vector2(x1, -42), Vector2(x1, -14), fora, [14.1])
	parede(Vector2(x0, -26.2), Vector2(x1, -26.2), dentro, [6.0, 21.0, 36.0])
	parede(Vector2(x0, -29.6), Vector2(x1, -29.6), dentro, [6.0, 21.0, 36.0])
	for x in [-7.0, 7.0]:
		parede(Vector2(x, -26.2), Vector2(x, -14), dentro)
		parede(Vector2(x, -42), Vector2(x, -29.6), dentro)
	placa("COLÉGIO MDK", Vector3(0, 3.9, -12.9), 1.3, Color(0.98, 0.95, 0.85))
	for p in [["1º A", -15.0, -26.31, PI], ["1º B", 15.0, -26.31, PI], ["BIBLIOTECA", -15.0, -29.49, 0.0], ["REFEITÓRIO", 0.0, -29.49, 0.0], ["MANUTENÇÃO", 15.0, -29.49, 0.0]]:
		placa(p[0], Vector3(p[1], 2.82, p[2]), 0.24, Color(0.85, 0.86, 0.75), p[3])
	for lado in [-14.0, 14.0]:
		caixa(Vector3(4.2, 1.25, 0.06), Vector3(lado, 1.65, -14.16), Texturas.material("reboco", 1.0, Color(0.16, 0.34, 0.26)), false)
		for l in 3:
			for k in 4:
				if (l * 4 + k + int(lado)) % 5 != 0:
					_carteira(Vector3(lado - 4.2 + k * 2.7, 0, -17.6 - l * 2.4), 0.15 * sin(l * 3.0 + k * 5.0 + lado))
	var madeira := Texturas.material("madeira", 1.0)
	var metal := Texturas.material("metal", 1.5, Color(0.55, 0.9, 0.85))
	for x in [-5.5, 5.5]:
		caixa(Vector3(0.5, 0.45, 5.0), Vector3(x, 0.28, -20), madeira)
	for i in 7:
		if i != 3:
			caixa(Vector3(0.9, 1.85, 0.4), Vector3(-11.4 + i * 0.95, 0.98, -26.52), metal)
			caixa(Vector3(0.9, 1.85, 0.4), Vector3(5.6 + i * 0.95, 0.98, -29.28), metal)
	for i in 4:
		for k in 2:
			_estante(Vector3(-18.6 + i * 2.9, 0, -33.8 - k * 4.4))
	var mesa := Vector3(-9.0, 0, -39.6)
	caixa(Vector3(1.8, 0.8, 0.9), mesa + Vector3(0, 0.44, 0), madeira)
	caixa(Vector3(0.24, 0.04, 0.32), mesa + Vector3(0, 0.87, 0), Texturas.material("reboco", 2.0, Color(1.4, 0.25, 0.22)), false)
	for i in 3:
		var z := -32.4 - i * 3.1
		caixa(Vector3(7.5, 0.08, 0.85), Vector3(0, 0.76, z), Texturas.material("calcada", 0.8, Color(1.2, 1.2, 1.15)))
		for s in [-0.8, 0.8]:
			caixa(Vector3(7.5, 0.07, 0.32), Vector3(0, 0.45, z + s), madeira)
	caixa(Vector3(1.0, 1.4, 0.18), Vector3(19.0, 1.5, -41.8), Texturas.material("metal", 1.0, Color(1.4, 1.45, 1.4)))
	for q in [Vector3(9.5, 0.5, -40), Vector3(10.6, 0.5, -40.4), Vector3(9.9, 1.45, -40.2), Vector3(13.6, 0.5, -33), Vector3(17.6, 0.5, -36)]:
		caixa(Vector3(0.95, 0.95, 0.95), q, Texturas.material("madeira", 1.0, Color(1.1, 0.95, 0.75)), true, q.x)
	for p in [Vector3(-15, 0, -27.9), Vector3(0, 0, -27.9), Vector3(15, 0, -27.9), Vector3(0, 0, -20), Vector3(-14, 0, -20), Vector3(14, 0, -20), Vector3(-14, 0, -36), Vector3(0, 0, -36), Vector3(14, 0, -36)]:
		caixa(Vector3(1.5, 0.06, 0.22), Vector3(p.x, ALT - 0.05, p.z), _tubo, false)
		var l := OmniLight3D.new()
		l.position = Vector3(p.x, ALT - 0.4, p.z)
		l.light_color = Color(0.78, 0.95, 0.86)
		l.light_energy = 0.0
		l.omni_range = 10.5
		l.distance_fade_enabled = true
		l.distance_fade_begin = 45.0
		add_child(l)
		luzes.append(l)

func _carteira(p: Vector3, giro: float) -> void:
	var m := Texturas.material("madeira", 1.5)
	caixa(Vector3(0.62, 0.05, 0.45), p + Vector3(0, 0.74, 0), m, true, giro)
	caixa(Vector3(0.42, 0.05, 0.40), p + Vector3(0, 0.44, -0.62), m, true, giro)
	caixa(Vector3(0.42, 0.40, 0.04), p + Vector3(0, 0.72, -0.82), m, false, giro)
	for x in [-0.27, 0.27]:
		for z in [0.17, -0.17, -0.80]:
			caixa(Vector3(0.035, 0.72, 0.035), p + Vector3(x, 0.36, z), Texturas.material("metal"), false)

func _estante(p: Vector3) -> void:
	var s := RandomNumberGenerator.new()
	s.seed = int(p.x * 100 + p.z * 7)
	caixa(Vector3(1.9, 2.1, 0.42), p + Vector3(0, 1.05, 0), Texturas.material("madeira", 1.0, Color(0.75, 0.7, 0.65)))
	for a in 4:
		for lado in [-1.0, 1.0]:
			var x := -0.82
			while x < 0.72:
				var l := s.randf_range(0.12, 0.36)
				caixa(Vector3(l, s.randf_range(0.26, 0.38), 0.05), p + Vector3(x + l / 2, 0.36 + a * 0.5, lado * 0.215), Texturas.material("reboco", 2.0, [Color(0.9, 0.35, 0.3), Color(0.35, 0.6, 0.75), Color(0.8, 0.72, 0.4), Color(0.35, 0.65, 0.45)][s.randi() % 4]), false)
				x += l + 0.02

func _energia(ligada: bool) -> void:
	for l in luzes:
		l.light_energy = 1.5 if ligada else 0.0
	_tubo.albedo_color = Color(0.85, 1.0, 0.93) if ligada else Color(0.12, 0.13, 0.13)
