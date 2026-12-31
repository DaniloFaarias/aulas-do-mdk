class_name Molde
extends Construtor
## O Construtor para o que anda: a textura fica presa na peça, e não no mundo. Faz também casco e teto
## curvos, costurando uma fila de perfis, e cano entre dois pontos. Usado pelos barcos e pelo trem.

static var _mats := {}

static func tinta(nome: String, cor := Color.WHITE, escala := 1.0, aspero := 0.5, metal := 0.0) -> StandardMaterial3D:
	## nome vazio é tinta lisa; senão, a textura de assets/texturas ou assets/predios. Com * no fim, só o
	## relevo dela: tábua pintada.
	var chave := "%s|%s|%s|%s|%s" % [nome, cor, escala, aspero, metal]
	if not _mats.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = aspero
		m.metallic = metal
		m.metallic_specular = 0.45
		m.vertex_color_use_as_albedo = true
		if nome != "":
			var arq := "res://assets/texturas/%s.jpg" % nome.trim_suffix("*")
			if not ResourceLoader.exists(arq):
				arq = "res://assets/predios/%s.jpg" % nome.trim_suffix("*")
			if not nome.ends_with("*"):
				m.albedo_texture = load(arq)
			m.normal_enabled = true
			m.normal_texture = load(arq.replace(".jpg", "_n.jpg"))
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * escala
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mats[chave] = m
	return _mats[chave]

static func vidro(cor := Color(0.10, 0.15, 0.17, 0.42)) -> StandardMaterial3D:
	var chave := "vidro|%s" % cor
	if not _mats.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.06
		m.metallic_specular = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[chave] = m
	return _mats[chave]

func _sombra(_y: float, vira: float) -> Color:
	var s := 1.0 if vira > -0.5 else 0.72
	return Color(s, s, s)

func costura(mat: Material, perfis: Array, avesso := false) -> void:
	## Superfície lisa que passa por uma fila de perfis com o mesmo número de pontos.
	var n: int = perfis[0].size()
	var normal := func(i: int, j: int) -> Vector3:
		var u: Vector3 = perfis[mini(i + 1, perfis.size() - 1)][j] - perfis[maxi(i - 1, 0)][j]
		var v: Vector3 = perfis[i][mini(j + 1, n - 1)] - perfis[i][maxi(j - 1, 0)]
		if u.length() < 0.0001 or v.length() < 0.0001:  # perfil que fecha em ponta
			var o := i - 1 if i > 0 else i + 1
			v = perfis[o][mini(j + 1, n - 1)] - perfis[o][maxi(j - 1, 0)]
		return u.cross(v).normalized() * (-1.0 if avesso else 1.0)
	for i in perfis.size() - 1:
		for j in n - 1:
			var p := [perfis[i][j], perfis[i + 1][j], perfis[i + 1][j + 1], perfis[i][j + 1]]
			var q := [normal.call(i, j), normal.call(i + 1, j), normal.call(i + 1, j + 1), normal.call(i, j + 1)]
			var fora: Vector3 = q[0] + q[1] + q[2] + q[3]
			if (p[2] - p[0]).cross(p[1] - p[0]).dot(fora) + (p[3] - p[0]).cross(p[2] - p[0]).dot(fora) < 0.0:
				p.reverse()
				q.reverse()
			_curvo(mat, p, q)

func cano(a: Vector3, b: Vector3, r: float, mat: Material, lados := 8) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
	var z := x.cross(y)
	for i in lados:
		var p := x * cos(TAU * i / lados) + z * sin(TAU * i / lados)
		var q := x * cos(TAU * (i + 1) / lados) + z * sin(TAU * (i + 1) / lados)
		var l := [a + q * r, b + q * r, b + p * r, a + p * r]
		var n := [q, q, p, p]
		if (l[2] - l[0]).cross(l[1] - l[0]).dot(p + q) < 0.0:
			l.reverse()
			n.reverse()
		_curvo(mat, l, n)
		var ordem := (q - p).cross(y).dot(p) > 0.0
		quad(mat, b, b + (q if ordem else p) * r, b + (p if ordem else q) * r, b)

func canos(pontos: Array, r: float, mat: Material, lados := 8) -> void:
	for i in pontos.size() - 1:
		cano(pontos[i], pontos[i + 1], r, mat, lados)

func colisores(corpo: Node3D) -> void:
	## Passa as formas para um corpo que já existe.
	for c in _corpo.get_children():
		_corpo.remove_child(c)
		corpo.add_child(c)

func malhas(pai: Node3D, longe := 0.0, sombra := true) -> void:
	for mat in _malhas:
		Construtor._soltar_malha(pai, mat, _malhas[mat], longe)
		if not sombra:
			(pai.get_child(-1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malhas = {}
	_corpo.free()

static var _pecas := {}

static func peca(nome: String) -> PackedScene:
	if not _pecas.has(nome):
		_pecas[nome] = load("res://assets/barcos/%s/%s.gltf" % [nome, nome])
	return _pecas[nome]

static func por(pai: Node3D, nome: String, p: Vector3, giro := Vector3.ZERO, e := 1.0, longe := 60.0) -> Node3D:
	## Uma peça pronta do Poly Haven.
	var n: Node3D = peca(nome).instantiate()
	n.position = p
	n.rotation = giro
	n.scale = Vector3.ONE * e
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = longe
	pai.add_child(n)
	return n
