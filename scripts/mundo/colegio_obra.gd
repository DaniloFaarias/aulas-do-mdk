class_name ColegioObra
extends Construtor
## O Construtor com o que o colégio pede a mais: peças giradas, figuras com começo e fim, superfícies
## lisas de torno e as camadas de luz. Cada cômodo é uma obra, para as luzes de um não pesarem no outro.

const RUA := 1               ## camada de luz de gente e cidade
const FORA := 1 << 10        ## camada de luz do campus

static var _cache := {}
static var penumbra: ImageTexture   ## quanto da luz do céu entra nos cômodos; vale para todos de uma vez
static var _penumbra := -1.0

var t := Transform3D.IDENTITY   ## onde a próxima peça vai, já contando o giro
var luz := FORA                 ## camada de luz das malhas
var pe := 0.0                   ## altura do chão, para a sombra de contato
var interior := false
var grupo := ""                 ## grupo do corpo, para a navegação achar
var sombra := true
var _figuras := {}

# ---------- materiais ----------

static func clarear(k: float) -> void:
	## Luz do céu dentro dos cômodos, de 0 a 1.
	if penumbra and absf(k - _penumbra) < 0.015:
		return
	_penumbra = k
	var im := Image.create(4, 4, false, Image.FORMAT_L8)
	im.fill(Color(k, k, k))
	if penumbra:
		penumbra.update(im)
	else:
		penumbra = ImageTexture.create_from_image(im)

static func _comum(chave: String, dentro: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if dentro:
		if not penumbra:
			clarear(1.0)
		m.ao_enabled = true
		m.ao_texture = penumbra
		m.ao_light_affect = 0.0
	_cache[chave] = m
	return m

static func _tinta(base: StandardMaterial3D, chave: String, cor: Color) -> StandardMaterial3D:
	## Mesma textura em outra cor vai na mesma malha, com a cor no vértice.
	if cor == Color.WHITE:
		return base
	var k := "%s|%s" % [chave, cor.to_html()]
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.set_meta("junto", [base, cor])
		_cache[k] = m
	return _cache[k]

static func tex(nome: String, metros := 1.0, cor := Color.WHITE, dentro := false, aspero := 0.9) -> StandardMaterial3D:
	## Textura que se repete a cada tantos metros. Segue a peça, e não o mundo: prédio torto não borra.
	var chave := "%s|%s|%s|%s" % [nome, metros, dentro, aspero]
	var m: StandardMaterial3D = _cache.get(chave)
	if not m:
		m = _comum(chave, dentro)
		m.albedo_texture = load("res://assets/colegio/%s.png" % nome)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE / metros
		m.uv1_triplanar_sharpness = 4.0
		m.roughness = aspero
	return _tinta(m, chave, cor)

static func liso(cor: Color, dentro := false, aspero := 0.8) -> StandardMaterial3D:
	var chave := "liso|%s|%s" % [dentro, aspero]
	var m: StandardMaterial3D = _cache.get(chave)
	if not m:
		m = _comum(chave, dentro)
		m.roughness = aspero
	return _tinta(m, chave, cor)

static func figura(nome: String, dentro := false, alfa := false) -> StandardMaterial3D:
	## Desenho inteiro numa face só: use com imagem().
	var chave := "figura|%s|%s" % [nome, dentro]
	var m: StandardMaterial3D = _cache.get(chave)
	if not m:
		m = _comum(chave, dentro)
		m.albedo_texture = load("res://assets/colegio/%s.png" % nome)
		if alfa:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.45
	return m

# ---------- peças ----------

func em(p: Vector3, giro := 0.0) -> void:
	## Daqui em diante as peças contam a partir de p.
	t = Transform3D(Basis(Vector3.UP, giro), p)

func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var cor := Color.WHITE
	if mat.has_meta("junto"):
		var j: Array = mat.get_meta("junto")
		mat = j[0]
		cor = j[1]
	if t != Transform3D.IDENTITY:
		a = t * a
		b = t * b
		c = t * c
		d = t * d
	var g := _grupo(mat)
	var k: int = g.v.size()
	var n := (c - a).cross(b - d).normalized()  # pelas diagonais: triângulo também vale
	g.v.append(a)
	g.v.append(b)
	g.v.append(c)
	g.v.append(d)
	for x in 4:
		g.n.append(n)
	if n.y > 0.5:
		for x in 4:
			g.c.append(cor)
	elif n.y < -0.5:
		var s := cor * (0.86 if interior else 0.6)
		for x in 4:
			g.c.append(s)
	else:
		g.c.append(cor * _pe(a.y))
		g.c.append(cor * _pe(b.y))
		g.c.append(cor * _pe(c.y))
		g.c.append(cor * _pe(d.y))
	g.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

func _pe(y: float) -> float:
	return lerpf(0.74, 1.0, smoothstep(0.0, 2.6 if interior else 4.0, y - pe))

func colisor(tam: Vector3, pos: Vector3, giro := 0.0, inclina := 0.0) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	c.shape = s
	c.transform = t * Transform3D(Basis.from_euler(Vector3(inclina, giro, 0)), pos)
	_corpo.add_child(c)

func tapume(tam: Vector3, pos: Vector3, giro := 0.0) -> void:
	super(tam, pos, giro)
	_tapumes[-1] = t * _tapumes[-1]

func entre(a: Vector3, b: Vector3, mat: Material, solido := false) -> void:
	## Caixa de um canto ao outro.
	caixa((b - a).abs(), (a + b) / 2.0, mat, solido)

func barreira(a: Vector3, b: Vector3) -> void:
	colisor((b - a).abs(), (a + b) / 2.0)

func imagem(mat: Material, centro: Vector3, n: Vector3, larg: float, alt: float, uv := Rect2(0, 0, 1, 1), cor := Color.WHITE, cima := Vector3.UP) -> void:
	## Figura inteira virada para n.
	if not _figuras.has(mat):
		_figuras[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "i": PackedInt32Array()}
	var g: Dictionary = _figuras[mat]
	var k: int = g.v.size()
	var r := cima.cross(n) * larg / 2
	var u := cima * alt / 2
	for q in [[-1, 1, uv.position], [1, 1, Vector2(uv.end.x, uv.position.y)], [1, -1, uv.end], [-1, -1, Vector2(uv.position.x, uv.end.y)]]:
		g.v.append(t * (centro + r * q[0] + u * q[1]))
		g.n.append(t.basis * n)
		g.c.append(cor)
		g.u.append(q[2])
	g.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

func torno(perfil: Array, pos: Vector3, mat: Material, lados := 12, gomo := 0.0) -> void:
	## Peça redonda e lisa: perfil é uma lista de [raio, altura], de baixo para cima. gomo faz os gomos da cebola.
	var cor := Color.WHITE
	if mat.has_meta("junto"):
		cor = mat.get_meta("junto")[1]
		mat = mat.get_meta("junto")[0]
	var g := _grupo(mat)
	var k: int = g.v.size()
	for i in perfil.size():
		var antes: Array = perfil[maxi(0, i - 1)]
		var depois: Array = perfil[mini(perfil.size() - 1, i + 1)]
		var inc := Vector2(depois[1] - antes[1], antes[0] - depois[0]).normalized()
		for j in lados + 1:
			var a := TAU * j / lados
			var r: float = perfil[i][0] * (1.0 - gomo * absf(cos(a * 4.0)))
			g.v.append(t * (pos + Vector3(cos(a) * r, perfil[i][1], sin(a) * r)))
			g.n.append((t.basis * Vector3(cos(a) * inc.x, inc.y, sin(a) * inc.x)).normalized())
			g.c.append(cor)
	for i in perfil.size() - 1:
		for j in lados:
			var a := k + i * (lados + 1) + j
			var b := a + lados + 1
			g.i.append_array([a + 1, b + 1, b, a + 1, b, a])

func tubo(a: Vector3, b: Vector3, r: float, mat: Material, lados := 5) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
	var z := x.cross(y)
	for i in lados:
		var p := (x * cos(TAU * i / lados) + z * sin(TAU * i / lados)) * r
		var q := (x * cos(TAU * (i + 1) / lados) + z * sin(TAU * (i + 1) / lados)) * r
		quad(mat, a + q, b + q, b + p, a + p)

func disco(raio: Vector2, pos: Vector3, mat: Material, lados := 36) -> void:
	for i in lados / 2:
		var p := func(k: int) -> Vector3: return pos + Vector3(cos(TAU * k / lados) * raio.x, 0, sin(TAU * k / lados) * raio.y)
		quad(mat, pos, p.call(i * 2), p.call(i * 2 + 1), p.call(i * 2 + 2))

func faixa(a: Vector2, b: Vector2, larg: float, y: float, mat: Material) -> void:
	## Caminho reto no chão.
	var n := (b - a).orthogonal().normalized() * larg / 2
	quad(mat, Vector3(a.x - n.x, y, a.y - n.y), Vector3(a.x + n.x, y, a.y + n.y), Vector3(b.x + n.x, y, b.y + n.y), Vector3(b.x - n.x, y, b.y - n.y))

# ---------- entrega ----------

func _malha() -> ArrayMesh:
	## Tudo o que foi feito, uma superfície por material.
	var m := ArrayMesh.new()
	for lote in [_malhas, _figuras]:
		for mat in lote:
			var g: Dictionary = lote[mat]
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = g.v
			arr[Mesh.ARRAY_NORMAL] = g.n
			arr[Mesh.ARRAY_COLOR] = g.c
			arr[Mesh.ARRAY_INDEX] = g.i
			if g.has("u"):
				arr[Mesh.ARRAY_TEX_UV] = g.u
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(m.get_surface_count() - 1, mat)
	_malhas.clear()
	_figuras.clear()
	return m

func terminar(pai: Node3D, longe := 0.0) -> void:
	if _corpo.get_child_count() > 0:
		_corpo.collision_layer = camada
		if grupo != "":
			_corpo.add_to_group(grupo)
		pai.add_child(_corpo)
	else:
		_corpo.free()
	_entregar_tapumes(pai)
	if _malhas.is_empty() and _figuras.is_empty():
		return
	var no := MeshInstance3D.new()
	no.mesh = _malha()
	no.layers = luz
	no.visibility_range_end = longe
	if interior or not sombra:  # em cômodo o sol não entra: a casca de fora já faz a sombra
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)

func repetir(pai: Node3D, lugares: Array[Transform3D], longe := 0.0, cores := []) -> void:
	## O que foi feito vira um molde, repetido em cada lugar. Os colisores ficam por conta de quem chama.
	_corpo.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cores.is_empty()
	mm.mesh = _malha()
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
		if mm.use_colors:
			mm.set_instance_color(i, cores[i % cores.size()])
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.layers = luz
	no.visibility_range_end = longe
	if interior or not sombra:  # em cômodo o sol não entra: a casca de fora já faz a sombra
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
