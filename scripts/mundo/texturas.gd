class_name Texturas
extends RefCounted
## Os materiais da cidade. Se houver assets/texturas/<nome>.jpg, vale a foto, com relevo (_n) e aspereza (_r);
## senão, a textura é feita por código. ferramentas/polyhaven.py baixa as fotos e acerta a cor média.

static var _cache := {}

static func material(nome: String, escala := 1.0, tinta := Color.WHITE) -> StandardMaterial3D:
	var chave := "%s|%s|%s" % [nome, escala, tinta]
	if not _cache.has(chave):
		var m := StandardMaterial3D.new()
		var arq := "res://assets/texturas/%s.jpg" % nome
		if not _cache.has(arq):
			_cache[arq] = load(arq) if ResourceLoader.exists(arq) else _fazer(nome)
		m.albedo_texture = _cache[arq]
		m.albedo_color = tinta
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.55 if nome == "asfalto" else 0.95
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * escala
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if ResourceLoader.exists(arq):
			m.normal_enabled = true
			m.normal_texture = load(arq.replace(".jpg", "_n.jpg"))
			m.roughness = 1.0
			m.metallic_specular = 0.5 if nome in ["asfalto", "zinco", "porta_enrolar"] else 0.15
			m.roughness_texture = load(arq.replace(".jpg", "_r.jpg"))
		_cache[chave] = m
		_juntar(m, "%s|%s" % [nome, escala])
	return _cache[chave]

static func liso(cor: Color, aspero := 0.9) -> StandardMaterial3D:
	## Cor pura, sem textura: vidro, ferro pintado, toldo.
	var chave := "liso|%s|%s" % [aspero, cor]
	if not _cache.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = aspero
		m.vertex_color_use_as_albedo = true
		_cache[chave] = m
		_juntar(m, "liso|%s" % aspero)
	return _cache[chave]

static func _juntar(m: StandardMaterial3D, familia: String) -> void:
	## Diz ao Construtor em que material comum esta cor cabe. A cor vai no vértice, que só guarda
	## de 0 a 1: as tintas claras usam um material comum três vezes mais forte.
	var l := m.albedo_color
	var maior := maxf(l.r, maxf(l.g, l.b))
	if maior > 3.0:
		return
	var forca := 1.0 if maior <= 1.0 else 3.0
	var chave := "junto|%s|%s" % [familia, forca]
	if not _cache.has(chave):
		var comum: StandardMaterial3D = m.duplicate()
		comum.albedo_color = Color(forca, forca, forca)
		_cache[chave] = comum
	m.set_meta("junto", [_cache[chave], Color(l.r / forca, l.g / forca, l.b / forca)])

static func objeto(nome: String) -> Mesh:
	## Junta as peças de assets/objetos/<nome>.glb numa malha só.
	var chave := "objeto|" + nome
	if _cache.has(chave):
		return _cache[chave]
	if nome.begins_with("arvore_"):
		_cache[chave] = Verde.arvore(int(nome.trim_prefix("arvore_")))
		return _cache[chave]
	if nome.begins_with("palmeira_"):
		var palma: ArrayMesh = (load("res://assets/pecas/palmeiras/%s.obj" % nome) as ArrayMesh).duplicate()
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/pecas/palmeiras/palmeira.png")
		m.albedo_color = Color(1.35, 1.35, 1.15)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.normal_enabled = true
		m.normal_texture = load("res://assets/pecas/palmeiras/palmeira_n.png")
		m.roughness = 0.8
		palma.surface_set_material(0, m)
		_cache[chave] = palma
		return palma
	var foto := "res://assets/pecas/%s/%s.gltf" % [nome, nome]  # peça do Poly Haven: já vem com material pronto
	var cena: Node3D = (load(foto if ResourceLoader.exists(foto) else "res://assets/objetos/%s.glb" % nome) as PackedScene).instantiate()
	var junta := ArrayMesh.new()
	for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var t := m.transform
		var pai := m.get_parent()
		while pai is Node3D and pai != cena:
			t = (pai as Node3D).transform * t
			pai = pai.get_parent()
		for i in m.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(m.mesh, i, t)
			st.commit(junta)
			var mat: Material = m.get_active_material(i).duplicate()
			if mat is StandardMaterial3D and not ResourceLoader.exists(foto):
				mat.metallic = 0.0
				mat.roughness = 0.95
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL  # o pacote vem sem sombra, e brilhava de noite
				if "metal" in mat.resource_name:
					mat.albedo_color = Color(0.34, 0.36, 0.38)
				if "planks" in mat.resource_name:
					mat.albedo_color = Color(0.95, 0.78, 0.60)
				if "wood" in mat.resource_name:
					mat.albedo_color = Color(0.42, 0.33, 0.24)
				if "leaf" in mat.resource_name or "grass" in mat.resource_name:
					mat.albedo_color = Color(0.25, 0.42, 0.14)  # o verde da nossa mata, não o azulado do pacote
			junta.surface_set_material(junta.get_surface_count() - 1, mat)
	cena.free()
	_cache[chave] = junta
	return junta

static func _fazer(nome: String) -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	var r := FastNoiseLite.new()
	r.seed = nome.hash()
	r.frequency = 0.03
	var f := FastNoiseLite.new()
	f.seed = nome.hash() + 1
	f.frequency = 0.35
	for y in n:
		for x in n:
			# ruído que emenda nas bordas
			var a := TAU * x / n
			var b := TAU * y / n
			var g := r.get_noise_3d(cos(a) * 40 + cos(b) * 23, sin(a) * 40, sin(b) * 40)
			var q := f.get_noise_2d(x, y)
			var c: Color
			match nome:
				"asfalto":
					c = Color(0.23, 0.235, 0.25) * (1.0 + g * 0.2 + q * 0.2)
				"calcada":
					var j := x % 64 < 2 or y % 64 < 2
					c = Color(0.56, 0.54, 0.49) * (0.7 if j else 1.0 + g * 0.35 + q * 0.18)
				"tijolo":
					var l := y / 16
					var xx := (x + (16 if l % 2 else 0)) % 32
					var j := y % 16 < 2 or xx < 2
					var t := fposmod(sin(l * 12.9 + (x + (16 if l % 2 else 0)) / 32 * 78.2) * 43758.5, 1.0)
					c = Color(0.44, 0.41, 0.37) if j else Color(0.50, 0.24, 0.16) * (0.75 + t * 0.4)
					c = c * (1.0 + g * 0.3 + q * 0.15)
				"reboco":
					c = Color(0.66, 0.64, 0.58) * (1.0 + g * 0.17 + q * 0.06)
				"parede_escola":
					# meia parede pintada, no jeito de escola pública
					c = Color(0.66, 0.65, 0.58) * (1.0 + g * 0.18 + q * 0.07)
				"piso":
					var p := (x / 32 + y / 32) % 2
					c = (Color(0.40, 0.39, 0.35) if p else Color(0.30, 0.31, 0.29)) * (0.7 if x % 32 < 1 or y % 32 < 1 else 1.0 + g * 0.4 + q * 0.1)
				"forro":
					c = Color(0.42, 0.42, 0.40) * (0.55 if x % 64 < 2 or y % 64 < 2 else 1.0 + g * 0.6)
				"mato":
					c = Color(0.23, 0.31, 0.14).lerp(Color(0.34, 0.33, 0.17), clampf(g * 1.6, 0.0, 0.7)) * (1.0 + g * 0.2 + q * 0.5)
				"porta_enrolar":
					c = Color(0.55, 0.56, 0.55) * (0.72 + 0.38 * absf(sin(y * PI / 8.0)) + g * 0.12)
				"madeira":
					c = Color(0.36, 0.23, 0.13) * (0.9 + 0.25 * sin(y * 0.6 + g * 9.0) + q * 0.15)
				"metal":
					c = Color(0.27, 0.32, 0.32) * (1.0 + g * 0.18 + (0.25 if x % 16 < 2 else 0.0))
				"janelas":
					# fachada de prédio: 4 m por repetição na escala 0.25
					var jx := x % 64
					var jy := y % 64
					var v := jx > 16 and jx < 50 and jy > 14 and jy < 44
					c = Color(0.16, 0.22, 0.26) * (1.3 if jx > 32 else 1.0) if v else Color(0.74, 0.72, 0.66) * (0.82 if jy < 4 else 1.0 + g * 0.3)
				"terra":
					c = Color(0.42, 0.30, 0.20) * (1.0 + g * 0.6 + q * 0.4)
				"agua":
					c = Color(0.10, 0.25, 0.30) * (1.0 + g * 0.5)
				"telha":
					c = Color(0.36, 0.19, 0.13) * (0.65 + 0.5 * absf(sin(x * PI / 16.0)) + g * 0.4 - (0.3 if y % 32 < 3 else 0.0))
				_:
					c = Color(0.5, 0.5, 0.5) * (1.0 + g * 0.3)
			c.a = 1.0
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
