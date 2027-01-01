class_name ObraLugar
extends ColegioObra
## O construtor dos interiores da cidade: o do colégio, com as fotos de assets/interiores, peça pronta
## repetida e dois tantos de claridade. No lugar de terror (breu) quase nada da luz do céu entra.

const PASTAS := ["interiores/texturas", "texturas", "predios"]

static var _mat := {}
static var _ceu := {}       ## breu -> textura do quanto do céu entra
static var _pecas_prontas := {}

var breu := false
var _repete := {}              ## peça -> lugares

static func _claridade(escuro: bool) -> ImageTexture:
	if not _ceu.has(escuro):
		var im := Image.create(4, 4, false, Image.FORMAT_L8)
		var k := 0.07 if escuro else 0.72
		im.fill(Color(k, k, k))
		_ceu[escuro] = ImageTexture.create_from_image(im)
	return _ceu[escuro]

static func _penumbra_em(m: StandardMaterial3D, escuro: bool) -> void:
	m.ao_enabled = true
	m.ao_texture = _claridade(escuro)
	m.ao_light_affect = 0.0

func foto(nome: String, metros := 1.0, cor := Color.WHITE, aspero := 0.9) -> StandardMaterial3D:
	## Textura com relevo que segue a peça. metros = o tamanho de uma repetição.
	var chave := "%s|%s|%s|%s" % [nome, metros, aspero, breu]
	if not _mat.has(chave):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = aspero
		m.metallic_specular = 0.3
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var arq := ""
		for p in PASTAS:
			arq = "res://assets/%s/%s.jpg" % [p, nome]
			if ResourceLoader.exists(arq):
				break
		if not ResourceLoader.exists(arq):
			arq = "res://assets/colegio/%s.png" % nome
		m.albedo_texture = load(arq)
		if nome == "reboco":  # a foto da rua é cinza; por dentro a parede é caiada
			m.albedo_color = Color(1.32, 1.32, 1.32)
		if ResourceLoader.exists(arq.replace(".jpg", "_n.jpg")) and arq.ends_with(".jpg"):
			m.normal_enabled = true
			m.normal_texture = load(arq.replace(".jpg", "_n.jpg"))
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE / metros
		m.uv1_triplanar_sharpness = 4.0
		_penumbra_em(m, breu)
		_mat[chave] = m
	return _tinta(_mat[chave], "lugar|" + chave, cor)

func cor(c: Color, aspero := 0.8) -> StandardMaterial3D:
	var chave := "liso|%s|%s" % [aspero, breu]
	if not _mat.has(chave):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = aspero
		m.metallic_specular = 0.5 if aspero < 0.5 else 0.3
		_penumbra_em(m, breu)
		_mat[chave] = m
	return _tinta(_mat[chave], "lugar|" + chave, c)

static func brilho(c: Color) -> StandardMaterial3D:
	## Tela, lâmpada e letreiro: não depende da luz.
	var chave := "brilho|" + c.to_html()
	if not _mat.has(chave):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		_mat[chave] = m
	return _mat[chave]

static func vidro() -> StandardMaterial3D:
	if not _mat.has("vidro"):
		_mat["vidro"] = LojaArmas.vidraca()
	return _mat["vidro"]

func folha(luz := false) -> ShaderMaterial:
	## A folha de letreiros da cidade, com a claridade de dentro. luz: a cópia que brilha sempre (placa de
	## saída, freezer); nela, o que vai com alfa 0 na cor acende.
	var chave := "placa|%s|%s" % [breu, luz]
	if not _mat.has(chave):
		var m: ShaderMaterial = Obra.mats.placa.duplicate()
		m.set_shader_parameter("claro", 0.07 if breu else 0.72)
		m.set_shader_parameter("noite", 1.0 if luz else 0.0)
		_mat[chave] = m
	return _mat[chave]

func placa(nome: String, centro: Vector3, n: Vector3, larg: float, c := Color.WHITE) -> void:
	## Letreiro, cartaz ou pichação da folha da cidade.
	var r: Array = Obra.letreiros[nome]
	imagem(folha(), centro, n, larg, larg / r[4], Rect2(r[0], r[1], r[2], r[3]), c)

func recorte(nome: String, centro: Vector3, n: Vector3, larg: float, alt := 0.0, cima := Vector3.UP, c := Color.WHITE, parte := Rect2(0, 0, 1, 1), luz := false) -> void:
	## Um pedaço (parte, de 0 a 1) de uma peça da folha, esticado no tamanho pedido: fita de preço,
	## mancha no chão (cima de lado), placa que brilha.
	var r: Array = Obra.letreiros[nome]
	if alt == 0.0:
		alt = larg / (r[4] * parte.size.x / parte.size.y)
	var uv := Rect2(r[0] + r[2] * parte.position.x, r[1] + r[3] * parte.position.y, r[2] * parte.size.x, r[3] * parte.size.y)
	if luz:
		c.a = 0.0
	imagem(folha(luz), centro, n, larg, alt, uv, c, cima)

func extintor(p: Vector3, n: Vector3) -> void:
	## Extintor vermelho no suporte, com a mangueira, a placa em cima e o quadrado pintado no chão.
	## p = pé da parede, n = para dentro do cômodo.
	var e := p + n * 0.16
	var g := atan2(n.x, n.z)
	caixa(Vector3(0.24, 0.14, 0.05), p + n * 0.06 + Vector3(0, 1.1, 0), cor(Color(0.2, 0.2, 0.2), 0.5), false, g)
	torno([[0.0, 0.62], [0.085, 0.64], [0.09, 0.7], [0.09, 1.12], [0.07, 1.17], [0.025, 1.2], [0.0, 1.2]], e, cor(Color(0.72, 0.08, 0.06), 0.35), 12)
	caixa(Vector3(0.06, 0.08, 0.05), e + Vector3(0, 1.24, 0), cor(Color(0.1, 0.1, 0.1), 0.4), false, g)
	tubo(e + Vector3(0, 1.22, 0) + n.cross(Vector3.UP) * 0.03, e + Vector3(0, 0.8, 0) + n.cross(Vector3.UP) * 0.1 + n * 0.04, 0.012, cor(Color(0.08, 0.08, 0.08), 0.5), 5)
	placa("extintor", p + n * 0.02 + Vector3(0, 1.75, 0), n, 0.5)
	face(p + n * 0.45 + Vector3(0, 0.004, 0), Vector3.UP, 0.7, 0.7, cor(Color(0.78, 0.12, 0.08), 0.7))

func manchas(lugares: Array, acaso: RandomNumberGenerator, de := 0.7, ate := 1.6) -> void:
	## Sujeira no piso: cada ponto ganha uma mancha da folha, virada de um jeito.
	for i in lugares.size():
		var q: Vector3 = lugares[i] + Vector3(acaso.randf_range(-0.3, 0.3), 0.004 + i * 0.0004, acaso.randf_range(-0.3, 0.3))
		var g := acaso.randf() * TAU
		recorte("mancha%d" % (i % 4), q, Vector3.UP, acaso.randf_range(de, ate), 0.0, Vector3(cos(g), 0, sin(g)))

# ---------- peça pronta ----------

func _molde(nome: String) -> Mesh:
	var chave := "%s|%s" % [nome, breu]
	if _pecas_prontas.has(chave):
		return _pecas_prontas[chave]
	var arq := "res://assets/interiores/pecas/%s/%s.gltf" % [nome, nome]
	if not ResourceLoader.exists(arq):
		arq = "res://assets/armas/pecas/%s/%s.gltf" % [nome, nome]
	if not ResourceLoader.exists(arq):
		arq = "res://assets/pecas/%s/%s.gltf" % [nome, nome]
	var cena: Node3D = (load(arq) as PackedScene).instantiate()
	var junta := ArrayMesh.new()
	var certo := Transform3D(Basis.from_scale(Vector3.ONE * (0.1 if nome.begins_with("steel_frame") else 1.0)), Vector3.ZERO)  # veio dez vezes maior
	for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var q := m.transform
		var pai := m.get_parent()
		while pai is Node3D and pai != cena:
			q = (pai as Node3D).transform * q
			pai = pai.get_parent()
		for i in m.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(m.mesh, i, certo * q)
			st.commit(junta)
			var mat: Material = m.get_active_material(i)
			if breu and mat is StandardMaterial3D:
				mat = mat.duplicate()
				_penumbra_em(mat, true)
			junta.surface_set_material(junta.get_surface_count() - 1, mat)
	cena.free()
	_pecas_prontas[chave] = junta
	return junta

func medida(nome: String) -> AABB:
	return _molde(nome).get_aabb()

func peca(nome: String, p: Vector3, giro := 0.0, e := 1.0, segura := false, deita := Vector3.ZERO) -> void:
	## Peça do Poly Haven, em metros de verdade. segura = quem anda esbarra nela.
	if not _repete.has(nome):
		_repete[nome] = []
	var x := t * Transform3D((Basis(Vector3.UP, giro) * Basis.from_euler(deita)).scaled(Vector3.ONE * e), p)
	_repete[nome].append(x)
	if segura:
		var a := medida(nome)
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = a.size * e
		c.shape = s
		c.transform = Transform3D(x.basis.orthonormalized(), x * a.get_center())
		_corpo.add_child(c)

func terminar(pai: Node3D, longe := 0.0) -> void:
	for nome in _repete:
		var l: Array = _repete[nome]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _molde(nome)
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, l[i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.layers = luz
		n.visibility_range_end = minf(longe, 45.0) if longe > 0.0 else 45.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(n)
	_repete.clear()
	super(pai, longe)

# ---------- móveis que servem em todo lugar ----------

func mesa(p: Vector3, tam: Vector3, tampo: Material, pe_: Material, giro := 0.0) -> void:
	var antes := t
	t = t * Transform3D(Basis(Vector3.UP, giro), p)
	caixa(Vector3(tam.x, 0.05, tam.z), Vector3(0, tam.y - 0.025, 0), tampo, false)
	caixa(Vector3(tam.x - 0.12, 0.09, tam.z - 0.12), Vector3(0, tam.y - 0.09, 0), pe_, false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			caixa(Vector3(0.06, tam.y - 0.05, 0.06), Vector3(x * (tam.x / 2 - 0.07), (tam.y - 0.05) / 2, z * (tam.z / 2 - 0.07)), pe_, false)
	colisor(tam, Vector3(0, tam.y / 2, 0))
	t = antes

func balcao(p: Vector3, comp: float, corpo_: Material, tampo: Material, giro := 0.0, alto := 1.05, fundo := 0.65, friso: Material = null) -> void:
	## Balcão com almofada na frente (+z dele), rodapé e tampo saliente.
	var antes := t
	t = t * Transform3D(Basis(Vector3.UP, giro), p)
	caixa(Vector3(comp, alto - 0.05, fundo), Vector3(0, (alto - 0.05) / 2, 0), corpo_, false)
	colisor(Vector3(comp, alto, fundo), Vector3(0, alto / 2, 0))
	caixa(Vector3(comp + 0.1, 0.06, fundo + 0.14), Vector3(0, alto - 0.02, 0.02), tampo, false)
	caixa(Vector3(comp, 0.1, 0.03), Vector3(0, 0.05, fundo / 2 + 0.012), cor(Color(0.10, 0.09, 0.09)), false)
	var n := maxi(1, roundi(comp / 1.1))
	for k in n:
		var w := comp / n
		var x := (k + 0.5) * w - comp / 2
		for q in [[Vector3(w - 0.12, 0.05, 0.03), Vector3(x, alto - 0.16, 0)], [Vector3(w - 0.12, 0.05, 0.03), Vector3(x, 0.2, 0)], [Vector3(0.05, alto - 0.3, 0.03), Vector3(x - w / 2 + 0.07, alto / 2 + 0.02, 0)], [Vector3(0.05, alto - 0.3, 0.03), Vector3(x + w / 2 - 0.07, alto / 2 + 0.02, 0)]]:
			caixa(q[0], q[1] + Vector3(0, 0, fundo / 2 + 0.015), friso if friso else tampo, false)
	t = antes

func gondola(p: Vector3, comp: float, giro: float, acaso: RandomNumberGenerator, cores: Array, dupla := true, alto := 1.75) -> void:
	## Prateleira de mercado cheia, com etiqueta de preço. dupla: dos dois lados.
	var antes := t
	t = t * Transform3D(Basis(Vector3.UP, giro), p)
	var aco := cor(Color(0.80, 0.80, 0.77), 0.45)
	var lados := [1.0, -1.0] if dupla else [1.0]
	var meio := 0.0 if dupla else -0.22
	caixa(Vector3(comp, alto, 0.05), Vector3(0, alto / 2, meio), aco, false)
	caixa(Vector3(comp, 0.16, 0.92 if dupla else 0.48), Vector3(0, 0.08, 0), cor(Color(0.20, 0.21, 0.23)), false)
	colisor(Vector3(comp, alto, 0.92 if dupla else 0.48), Vector3(0, alto / 2, 0))
	for x: float in [-comp / 2, comp / 2]:
		caixa(Vector3(0.05, alto + 0.04, 0.92 if dupla else 0.48), Vector3(x, alto / 2, 0), aco, false)
	var andares := int((alto - 0.2) / 0.42)
	for lado: float in lados:
		for a in andares:
			var y := 0.17 + a * 0.42
			var z := meio + lado * (0.235 if dupla else 0.24)
			if a > 0:
				caixa(Vector3(comp - 0.04, 0.025, 0.40), Vector3(0, y, z), aco, false)
			var k0 := acaso.randf() * 0.5  # fita de preço: cada prateleira um trecho da folha
			recorte("etiquetas" if acaso.randf() < 0.5 else "etiquetas2", Vector3(0, y + 0.012, z + lado * 0.207), Vector3(0, 0, lado), comp - 0.06, 0.05, Vector3.UP, Color.WHITE, Rect2(k0, 0, 0.5, 1))
			var x := -comp / 2 + 0.06
			while x < comp / 2 - 0.2:  # cada produto ocupa um trecho
				var c: Color = cores[acaso.randi() % cores.size()]
				var w := acaso.randf_range(0.09, 0.2)
				var h := acaso.randf_range(0.14, 0.33)
				var redondo := acaso.randf() < 0.35
				var quantos := acaso.randi_range(3, 6)
				for i in quantos:
					if x + w > comp / 2 - 0.05:
						break
					if acaso.randf() < 0.93:
						var q := Vector3(x + w / 2, y + 0.014, z + lado * 0.05)
						if redondo:
							torno([[w * 0.44, 0.0], [w * 0.44, h * 0.62], [w * 0.17, h * 0.84], [w * 0.17, h]], q, cor(c, 0.4), 7)
							torno([[w * 0.45, h * 0.2], [w * 0.45, h * 0.5]], q, cor(c.lerp(Color(1, 0.96, 0.85), 0.75)), 7)
						else:
							_embalagem(q + Vector3(0, h / 2, 0), Vector3(w - 0.012, h, 0.24), lado, c)
					x += w
				x += 0.03
	t = antes

func _embalagem(m: Vector3, s: Vector3, lado: float, c: Color) -> void:
	## Caixa de produto: só a frente, o topo e os lados, com rótulo claro.
	var n := Vector3(0, 0, lado)
	face(m + n * s.z / 2, n, s.x, s.y, cor(c, 0.55))
	face(m + n * (s.z / 2 + 0.003) + Vector3(0, s.y * 0.08, 0), n, s.x * 0.78, s.y * 0.42, cor(c.lerp(Color(1, 0.96, 0.85), 0.78), 0.55))
	for x: float in [-1.0, 1.0]:
		face(m + Vector3(x * s.x / 2, 0, 0), Vector3(x, 0, 0), s.z, s.y, cor(c.darkened(0.2), 0.55))
	quad(cor(c.lightened(0.1), 0.55), m + Vector3(-s.x / 2, s.y / 2, s.z / 2), m + Vector3(-s.x / 2, s.y / 2, -s.z / 2), m + Vector3(s.x / 2, s.y / 2, -s.z / 2), m + Vector3(s.x / 2, s.y / 2, s.z / 2))

func cadeira_giratoria(p: Vector3, giro: float, c: Color) -> void:
	## Cadeira de escritório; o encosto fica em -z dela.
	var antes := t
	t = t * Transform3D(Basis(Vector3.UP, giro + PI), p)
	var preto := cor(Color(0.10, 0.10, 0.11), 0.5)
	for k in 5:
		var a := TAU * k / 5
		var q := Vector3(cos(a) * 0.27, 0.05, sin(a) * 0.27)
		tubo(Vector3(0, 0.09, 0), q + Vector3(0, 0.02, 0), 0.018, preto, 5)
		torno([[0.0, -0.05], [0.028, -0.03], [0.028, 0.0], [0.0, 0.015]], q, preto, 7)
	tubo(Vector3(0, 0.08, 0), Vector3(0, 0.42, 0), 0.028, cor(Color(0.55, 0.56, 0.58), 0.3), 7)
	caixa(Vector3(0.46, 0.08, 0.44), Vector3(0, 0.46, 0), cor(c), false)
	caixa(Vector3(0.40, 0.03, 0.38), Vector3(0, 0.505, 0), cor(c.lightened(0.08)), false)
	tubo(Vector3(0, 0.44, -0.18), Vector3(0, 0.72, -0.25), 0.02, preto, 5)
	caixa(Vector3(0.42, 0.42, 0.06), Vector3(0, 0.84, -0.25), cor(c), false)
	for s: float in [-1.0, 1.0]:
		tubo(Vector3(s * 0.24, 0.46, 0.0), Vector3(s * 0.27, 0.64, 0.02), 0.014, preto, 5)
		caixa(Vector3(0.05, 0.03, 0.26), Vector3(s * 0.27, 0.655, 0.0), preto, false)
	colisor(Vector3(0.5, 0.95, 0.5), Vector3(0, 0.47, 0))
	t = antes

func cama_de_ferro(p: Vector3, giro: float, ferro: Material, colchao: Material, lencol: Material = null, torta := 0.0) -> void:
	## Leito de hospital: cabeceira de tubo em -z.
	var antes := t
	t = t * Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.BACK, torta), p)
	for z: float in [-0.98, 0.98]:
		var h := 1.05 if z < 0.0 else 0.82
		for x: float in [-0.44, 0.44]:
			tubo(Vector3(x, 0, z), Vector3(x, h, z), 0.022, ferro, 6)
		tubo(Vector3(-0.44, h, z), Vector3(0.44, h, z), 0.022, ferro, 6)
		tubo(Vector3(-0.44, 0.5, z), Vector3(0.44, 0.5, z), 0.016, ferro, 5)
		for k in 4:
			tubo(Vector3(-0.27 + k * 0.18, 0.5, z), Vector3(-0.27 + k * 0.18, h, z), 0.01, ferro, 4)
	caixa(Vector3(0.88, 0.06, 1.94), Vector3(0, 0.42, 0), ferro, false)
	if colchao:
		caixa(Vector3(0.86, 0.2, 1.9), Vector3(0, 0.55, 0), colchao, false)
	if lencol:
		caixa(Vector3(0.92, 0.05, 1.25), Vector3(0, 0.655, 0.3), lencol, false)
		for x: float in [-1.0, 1.0]:
			caixa(Vector3(0.02, 0.24, 1.25), Vector3(x * 0.46, 0.55, 0.3), lencol, false)
		caixa(Vector3(0.6, 0.13, 0.34), Vector3(0, 0.70, -0.72), cor(Color(0.93, 0.93, 0.90)), false)
	colisor(Vector3(0.95, 0.68, 2.0), Vector3(0, 0.34, 0))
	t = antes
