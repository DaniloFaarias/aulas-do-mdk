class_name SemRosto
extends RefCounted
## O que fica no lugar do rosto: um retângulo cinza, com ou sem letreiro, ou uma cara desenhada à mão.
## Serve em qualquer boneco: some a malha "rosto" e põe um painel preso na junta da cabeça.

const LETREIRO := "<figurinha omitida>"
const CINZA := Color(0.56, 0.57, 0.58)

static var _malhas := {}
static var _desenho: ImageTexture

static func por(modelo: Node3D, letreiro := LETREIRO) -> void:
	## Apaga o rosto. Chamar duas vezes não põe dois.
	var cabeca := modelo.find_child("cabeca", true, false) as Node3D
	if not cabeca or cabeca.has_node("sem_rosto"):
		return
	_tirar(modelo)
	var p := MeshInstance3D.new()
	p.name = "sem_rosto"
	var caixa := _caixa(cabeca)
	var larg := caixa.size.x * (0.98 if letreiro != "" else 0.86)
	p.mesh = _painel(Vector3(larg, larg * 0.78, 0.05))
	p.position = Vector3(0, caixa.position.y + caixa.size.y * 0.42, caixa.end.z + 0.02)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabeca.add_child(p)
	if letreiro == "":
		return
	var l := Label3D.new()
	l.text = letreiro.replace(" ", "\n")
	l.font = Estilo.letra
	l.font_size = 40
	l.pixel_size = larg / 270.0
	l.modulate = Color(0.16, 0.16, 0.17)
	l.outline_size = 0
	l.double_sided = false
	l.visibility_range_end = 30.0
	l.position.z = 0.03
	p.add_child(l)

static func desenhar(modelo: Node3D) -> void:
	## Um rosto feito de canetão e batom.
	var cabeca := modelo.find_child("cabeca", true, false) as Node3D
	if not cabeca or cabeca.has_node("sem_rosto"):
		return
	_tirar(modelo)
	var caixa := _caixa(cabeca)
	var p := MeshInstance3D.new()
	p.name = "sem_rosto"
	var q := QuadMesh.new()
	q.size = Vector2(caixa.size.x * 0.66, caixa.size.x * 0.50)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _cara()
	m.roughness = 1.0
	p.material_override = m
	p.position = Vector3(0, caixa.position.y + caixa.size.y * 0.52, caixa.end.z + 0.012)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabeca.add_child(p)

static func _tirar(modelo: Node3D) -> void:
	var r := modelo.find_child("rosto", true, false) as Node3D
	if r:
		r.visible = false

static func _caixa(cabeca: Node3D) -> AABB:
	## A cabeça sem chapéu nem cabelo somado: o rosto do próprio boneco diz onde a cara fica.
	var r := cabeca.find_child("rosto", true, false) as MeshInstance3D
	if r and r.mesh:
		var a := r.get_aabb()
		a.position += r.position
		return AABB(a.position - Vector3(a.size.x * 0.25, a.size.y * 0.2, 0), Vector3(a.size.x * 1.5, a.size.y * 1.5, a.size.z))
	return AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, 0.7, 0.6))

static func _painel(t: Vector3) -> Mesh:
	var chave := "%.3f" % t.x
	if not _malhas.has(chave):
		var b := BoxMesh.new()
		b.size = t
		var m := StandardMaterial3D.new()
		m.albedo_color = CINZA
		m.roughness = 1.0
		m.emission_enabled = true  # não depende da luz: parece colado na imagem, e não no mundo
		m.emission = CINZA
		m.emission_energy_multiplier = 0.28
		b.material = m
		_malhas[chave] = b
	return _malhas[chave]

static func _cara() -> ImageTexture:
	if _desenho:
		return _desenho
	var im := Image.create(192, 160, false, Image.FORMAT_RGBA8)
	var preto := Color(0.07, 0.07, 0.09)
	var batom := Color(0.78, 0.07, 0.16)
	for s: float in [-1.0, 1.0]:
		var c := Vector2(96 + s * 42, 62)
		for volta in 2:  # dois riscos tortos no lugar de um círculo certo
			_risco(im, func(k): return c + Vector2(cos(k * TAU * 1.06) * (20 + volta * 2.5), sin(k * TAU * 1.06) * (15 + volta * 2)), 3.2, preto)
		_risco(im, func(k): return c + Vector2(cos(k * TAU * 2) * 5 * k, sin(k * TAU * 2) * 5 * k), 4.0, preto)
		_risco(im, func(k): return c + Vector2(-22 + 44 * k, -27 - sin(k * PI) * 7 + s * k * 5), 4.4, preto)
		for n in 3:
			_risco(im, func(k): return c + Vector2(s * (14 + n * 4), -9 + n * 3) + Vector2(s * 9, -8 + n * 3) * k, 2.2, preto)
	_risco(im, func(k): return Vector2(96, 78) + Vector2(sin(k * 3.0) * 7, k * 20), 2.8, preto)
	for n in 5:
		_risco(im, func(k): return Vector2(66 + 60 * k, 122 + sin(k * PI) * (4 + n * 4) - absf(sin(k * TAU)) * 4 * (1 - n * 0.2)), 3.6, batom)
	_risco(im, func(k): return Vector2(126, 122) + Vector2(k * 11, -k * 7), 3.0, batom)  # borrou no canto
	im.generate_mipmaps()
	_desenho = ImageTexture.create_from_image(im)
	return _desenho

static func _risco(im: Image, onde: Callable, r: float, c: Color) -> void:
	for i in 90:
		var p: Vector2 = onde.call(i / 89.0)
		for y in range(maxi(0, int(p.y - r)), mini(im.get_height(), int(p.y + r) + 1)):
			for x in range(maxi(0, int(p.x - r)), mini(im.get_width(), int(p.x + r) + 1)):
				var a := clampf(r - p.distance_to(Vector2(x, y)), 0.0, 1.0)
				if a > im.get_pixel(x, y).a:
					im.set_pixel(x, y, Color(c, a))
