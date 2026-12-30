class_name Texturas
extends RefCounted
## Texturas pequenas feitas por código, no tamanho das de 2004.
## Para trocar por fotos, ponha o arquivo em assets/texturas/<nome>.png com o mesmo nome.

static var _cache := {}

static func material(nome: String, escala := 1.0, tinta := Color.WHITE) -> StandardMaterial3D:
	var chave := "%s|%s|%s" % [nome, escala, tinta]
	if _cache.has(chave):
		return _cache[chave]
	var m := StandardMaterial3D.new()
	var arq := "res://assets/texturas/%s.png" % nome
	m.albedo_texture = load(arq) if ResourceLoader.exists(arq) else _fazer(nome)
	m.albedo_color = tinta
	m.roughness = 0.55 if nome == "asfalto" else 0.95
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * escala
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cache[chave] = m
	return m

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
					c = Color(0.66, 0.64, 0.58) * (1.0 + g * 0.13 + q * 0.07)
				"parede_escola":
					# meia parede pintada, no jeito de escola pública
					c = Color(0.66, 0.65, 0.58) * (1.0 + g * 0.18 + q * 0.07)
				"piso":
					var p := (x / 32 + y / 32) % 2
					c = (Color(0.40, 0.39, 0.35) if p else Color(0.30, 0.31, 0.29)) * (0.7 if x % 32 < 1 or y % 32 < 1 else 1.0 + g * 0.4 + q * 0.1)
				"forro":
					c = Color(0.42, 0.42, 0.40) * (0.55 if x % 64 < 2 or y % 64 < 2 else 1.0 + g * 0.6)
				"mato":
					c = Color(0.24, 0.36, 0.15) * (1.0 + g * 0.28 + q * 0.5)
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
