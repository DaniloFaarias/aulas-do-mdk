class_name Obra
extends RefCounted
## O construtor da cidade nova. As peças contam a partir de um lugar e um giro (em()), a textura segue a
## parede, e o que se repete (janela, poste, árvore) vira malha múltipla. Pode rodar fora da linha
## principal: malha só nasce no que vai para "depois".

class Grupo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var i := PackedInt32Array()

static var mats := {}          ## nome -> material; preparar() enche na linha principal
static var ruido: ImageTexture ## mancha que se emenda, para sujar tudo
static var letreiros := {}     ## nome -> [x, y, largura, altura, proporção] na folha de letreiros

var t := Transform3D.IDENTITY
var pe := 0.0                  ## altura do chão ali: a parede suja a partir dele
var perto := 0.0               ## de que distância até qual distância aparece; 0 = sempre
var longe := 0.0
var sombra := true
var so_sombra := false        ## a malha também entra de perto, mas só para fazer sombra
var caixote := AABB()          ## o ladrilho inteiro: perto e longe trocam na mesma hora
var _g := {}
var _pecas := {}
var _corpos := {}              ## camada -> StaticBody3D
var _tapumes: Array[Transform3D] = []

# ---------- materiais ----------

static func preparar(cid: Cidade) -> void:
	if not mats.is_empty():
		mats.acesa = cid._janela_acesa
		mats.bulbo = cid._bulbo
		return
	var f := FastNoiseLite.new()
	f.seed = 67
	f.frequency = 0.018
	f.fractal_octaves = 4
	ruido = ImageTexture.create_from_image(_mancha(f, 256))
	for l in [["pintura", "predios", 0.33, Color(0.66, 0.66, 0.65), 0.7], ["gasto", "predios", 0.30, Color(0.66, 0.64, 0.61), 1.0], ["pastilha", "predios", 0.42, Color(0.66, 0.66, 0.66), 0.8], ["mosaico", "predios", 0.32, Color(1.2, 1.2, 1.2), 1.0], ["brita", "predios", 0.55, Color(1, 1, 1), 1.3],
			["tijolo", "texturas", 0.52, Color(1, 1, 1), 1.0], ["cimento", "texturas", 0.35, Color(0.62, 0.61, 0.58), 0.8], ["telha", "texturas", 0.5, Color(1, 1, 1), 1.2], ["zinco", "texturas", 0.4, Color(0.42, 0.45, 0.45), 1.0], ["enrolar", "texturas", 0.5, Color(0.56, 0.57, 0.56), 1.0], ["madeira", "texturas", 0.6, Color(0.42, 0.28, 0.17), 1.0],
			["calcada", "texturas", 0.5, Color(0.54, 0.52, 0.47), 1.0], ["asfalto", "texturas", 0.2, Color(1, 1, 1), 1.0]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/parede.gdshader")
		var arq := "res://assets/%s/%s" % [l[1], "porta_enrolar" if l[0] == "enrolar" else l[0]]
		m.set_shader_parameter("tex", load(arq + ".jpg"))
		m.set_shader_parameter("relevo", load(arq + "_n.jpg"))
		m.set_shader_parameter("ruido", ruido)
		m.set_shader_parameter("escala", l[2])
		m.set_shader_parameter("media", Vector3(l[3].r, l[3].g, l[3].b))
		m.set_shader_parameter("fundo", l[4])
		m.set_shader_parameter("suja", 0.45 if l[0] in ["asfalto", "calcada", "mosaico", "brita", "pastilha"] else 1.0)
		m.set_shader_parameter("aspero", {"asfalto": 0.82, "zinco": 0.6, "enrolar": 0.6, "pastilha": 0.55}.get(l[0], 0.94))
		m.set_shader_parameter("viva", 0.78 if l[0] in ["tijolo", "telha"] else 0.95)
		mats[l[0]] = m
	mats.tinta = _liso(0.85)
	mats.ferro = _liso(0.5)
	mats.vidro = _liso(0.08)
	mats.vidro.metallic_specular = 0.8
	mats.longe = _liso(1.0)
	mats.longe.metallic_specular = 0.0
	var placa := ShaderMaterial.new()  # a folha de letreiros; acende à noite o que tem luz (shaders/letreiro.gdshader)
	placa.shader = load("res://shaders/letreiro.gdshader")
	placa.set_shader_parameter("tex", load("res://assets/predios/letreiros.png"))
	mats.placa = placa
	Janelas.preparar()
	mats.jvidro = Janelas.vidro
	mats.jluz = Janelas.acesa
	mats.acesa = cid._janela_acesa
	mats.bulbo = cid._bulbo
	letreiros = JSON.parse_string(FileAccess.get_file_as_string("res://assets/predios/letreiros.json"))

static var _molhado := -1.0

static func molhar(k: float) -> void:
	## Chão de rua, calçada e praça: escurece e brilha quando chove. Telha e parede ficam como estão.
	if absf(k - _molhado) < 0.01 and (k > 0.0) == (_molhado > 0.0):
		return
	_molhado = k
	for nome in ["asfalto", "calcada", "mosaico", "brita"]:
		(mats[nome] as ShaderMaterial).set_shader_parameter("molhado", k)

static func noite(k: float) -> void:
	## A cidade chama a cada quadro: caixa de luz e neon acendem.
	if mats.has("placa"):
		mats.placa.set_shader_parameter("noite", k)

static func acende(nome: String) -> bool:
	## O letreiro tem luz dentro? (o sexto campo da folha diz o jeito dele)
	var r: Array = letreiros.get(nome, [])
	return r.size() > 5 and r[5] in ["caixa", "neon"]

static func jeito(nome: String) -> String:
	var r: Array = letreiros.get(nome, [])
	return r[5] if r.size() > 5 else ""

static func _liso(aspero: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = aspero
	m.metallic_specular = 0.3
	return m

static func _mancha(f: FastNoiseLite, n: int) -> Image:
	var im := f.get_seamless_image(n, n)
	im.generate_mipmaps()
	return im

# ---------- peças ----------

func em(p: Vector3, giro := 0.0) -> void:
	t = Transform3D(Basis(Vector3.UP, giro), p)
	pe = p.y

func _grupo(mat: String) -> Grupo:
	var g: Grupo = _g.get(mat)
	if not g:
		g = Grupo.new()
		_g[mat] = g
	return g

func face(mat: String, o: Vector3, du: Vector3, dv: Vector3, cor := Color.WHITE, u0 := Vector2.ZERO) -> void:
	## Retângulo visto de fora: o = canto de baixo à esquerda, du = para a direita, dv = para cima.
	var g := _grupo(mat)
	var k := g.v.size()
	var a := t * o
	var x := t.basis * du
	var y := t.basis * dv
	var n := x.cross(y).normalized()
	var lu := du.length()
	var lv := dv.length()
	g.v.append(a)
	g.v.append(a + y)
	g.v.append(a + y + x)
	g.v.append(a + x)
	cor.a = clampf((a.y - pe) * 0.25, 0.0, 1.0) if n.y < 0.5 else 1.0
	var alto := cor
	alto.a = clampf((a.y + y.y - pe) * 0.25, 0.0, 1.0) if n.y < 0.5 else 1.0
	g.c.append(cor)
	g.c.append(alto)
	g.c.append(alto)
	g.c.append(cor)
	g.u.append(Vector2(u0.x, -u0.y))
	g.u.append(Vector2(u0.x, -u0.y - lv))
	g.u.append(Vector2(u0.x + lu, -u0.y - lv))
	g.u.append(Vector2(u0.x + lu, -u0.y))
	for q in 4:
		g.n.append(n)
	g.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor := Color.WHITE, u := []) -> void:
	## Quatro pontos em sentido horário vistos de fora; c = d faz triângulo.
	var g := _grupo(mat)
	var k := g.v.size()
	var n := (t.basis * (c - a).cross(b - d if d != c else b - a)).normalized()
	var eixo := ((d - a) if d != a else (c - a)).normalized()
	var cima := (c - a).cross(b - a).normalized().cross(eixo)
	for q: Vector3 in [a, b, c, d]:
		var p := t * q
		g.v.append(p)
		g.n.append(n)
		if mat != "placa":  # na placa o alfa é quanto ela acende
			cor.a = clampf((p.y - pe) * 0.25, 0.0, 1.0) if absf(n.y) < 0.5 else 1.0
		g.c.append(cor)
		if u.is_empty():
			g.u.append(Vector2(q.x, q.z) if n.y > 0.7 else Vector2((q - a).dot(eixo), -(q - a).dot(cima)))
	if not u.is_empty():
		for q in 4:
			g.u.append(u[q])
	g.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

func caixa(mat: String, tam: Vector3, meio: Vector3, cor := Color.WHITE, giro := 0.0, faces := 63) -> void:
	## faces: 1 = frente (+z), 2 = trás, 4 = direita (+x), 8 = esquerda, 16 = cima, 32 = baixo.
	var antes := t
	if giro != 0.0:
		t = t * Transform3D(Basis(Vector3.UP, giro), meio)
		meio = Vector3.ZERO
	var h := tam / 2
	var x := Vector3(tam.x, 0, 0)
	var y := Vector3(0, tam.y, 0)
	var z := Vector3(0, 0, tam.z)
	if faces & 1:
		face(mat, meio + Vector3(-h.x, -h.y, h.z), x, y, cor)
	if faces & 2:
		face(mat, meio + Vector3(h.x, -h.y, -h.z), -x, y, cor)
	if faces & 4:
		face(mat, meio + Vector3(h.x, -h.y, h.z), -z, y, cor)
	if faces & 8:
		face(mat, meio + Vector3(-h.x, -h.y, -h.z), z, y, cor)
	if faces & 16:
		face(mat, meio + Vector3(-h.x, h.y, h.z), x, -z, cor)
	if faces & 32:
		face(mat, meio + Vector3(-h.x, -h.y, -h.z), x, z, cor.darkened(0.25))
	t = antes

func bloco(mat: String, tam: Vector3, base: Vector3, cor := Color.WHITE, topo := false) -> void:
	## Corpo de casa: quatro paredes com a quina cortada. base = meio do chão dele.
	var q := 0.07
	var h := Vector2(tam.x / 2, tam.z / 2)
	var y := Vector3(0, tam.y, 0)
	var p := [Vector2(-h.x + q, h.y), Vector2(h.x - q, h.y), Vector2(h.x, h.y - q), Vector2(h.x, -h.y + q), Vector2(h.x - q, -h.y), Vector2(-h.x + q, -h.y), Vector2(-h.x, -h.y + q), Vector2(-h.x, h.y - q)]
	var u := 0.0
	for k in 8:
		var a: Vector2 = p[k]
		var b: Vector2 = p[(k + 1) % 8]
		face(mat, base + Vector3(a.x, 0, a.y), Vector3(b.x - a.x, 0, b.y - a.y), y, cor, Vector2(u, base.y))
		u += a.distance_to(b)
	if topo:
		face(mat, base + Vector3(-h.x, tam.y, h.y), Vector3(tam.x, 0, 0), Vector3(0, 0, -tam.z), cor)

func cilindro(mat: String, r0: float, r1: float, alto: float, base: Vector3, cor := Color.WHITE, lados := 10, tampa := true) -> void:
	## Em pé, liso em volta.
	var g := _grupo(mat)
	var k := g.v.size()
	cor.a = 1.0
	for j in lados + 1:
		var a := TAU * j / lados
		var d := Vector3(cos(a), 0, sin(a))
		var n := (t.basis * (d + Vector3(0, (r0 - r1) / maxf(alto, 0.01), 0))).normalized()
		for q in 2:
			g.v.append(t * (base + d * (r1 if q else r0) + Vector3(0, alto * q, 0)))
			g.n.append(n)
			g.c.append(cor)
			g.u.append(Vector2(a * r0, -alto * q))
	for j in lados:
		var a := k + j * 2
		g.i.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	if tampa and r1 > 0.01:
		var m := g.v.size()
		g.v.append(t * (base + Vector3(0, alto, 0)))
		g.n.append(Vector3.UP)
		g.c.append(cor)
		g.u.append(Vector2.ZERO)
		for j in lados + 1:
			var a := TAU * j / lados
			g.v.append(t * (base + Vector3(cos(a) * r1, alto, sin(a) * r1)))
			g.n.append(Vector3.UP)
			g.c.append(cor)
			g.u.append(Vector2(cos(a), sin(a)) * r1)
		for j in lados:
			g.i.append_array([m, m + 1 + j, m + 2 + j])

func vara(mat: String, a: Vector3, b: Vector3, e: float, cor := Color.WHITE) -> void:
	## Barra fina entre dois pontos, com quatro lados.
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized() * e / 2
	var z := x.cross(y).normalized() * e / 2
	for q in [[x + z, z - x], [z - x, -x - z], [-x - z, x - z], [x - z, x + z]]:
		quad(mat, a + q[0], b + q[0], b + q[1], a + q[1], cor)

func fio(a: Vector3, b: Vector3, folga: float) -> void:
	## Fio de poste, com barriga. Uma fita cruzada: de longe parece redondo.
	var cor := Color(0.05, 0.05, 0.06)
	var lado := (b - a).cross(Vector3.UP).normalized() * 0.016
	var ant := a
	for i in range(1, 7):
		var k := i / 6.0
		var p := a.lerp(b, k) - Vector3(0, folga * 4.0 * k * (1.0 - k), 0)
		quad("fio", ant - lado, p - lado, p + lado, ant + lado, cor)
		quad("fio", ant - Vector3(0, 0.016, 0), p - Vector3(0, 0.016, 0), p + Vector3(0, 0.016, 0), ant + Vector3(0, 0.016, 0), cor)
		ant = p

func placa(nome: String, meio: Vector3, n: Vector3, larg: float, cor := Color.WHITE, alto := 0.0) -> void:
	## Letreiro da folha, virado para n.
	var r: Array = letreiros[nome]
	if alto == 0.0:
		alto = larg / r[4]
	cor.a = 0.0 if acende(nome) else 1.0
	var x := Vector3.UP.cross(n).normalized() * larg / 2
	var y := Vector3(0, alto / 2, 0)
	quad("placa", meio - x - y, meio - x + y, meio + x + y, meio + x - y, cor, [Vector2(r[0], r[1] + r[3]), Vector2(r[0], r[1]), Vector2(r[0] + r[2], r[1]), Vector2(r[0] + r[2], r[1] + r[3])])

func peca(nome: String, p: Vector3, giro := 0.0, e := Vector3.ONE, cor := Color.WHITE) -> void:
	## Uma peça de Pecas ou de Texturas.objeto, contada a partir do lugar de agora.
	solta(nome, t * Transform3D(Basis(Vector3.UP, giro) * Basis.from_scale(e), p), cor)

func solta(nome: String, x: Transform3D, cor := Color.WHITE) -> void:
	if not _pecas.has(nome):
		_pecas[nome] = PackedFloat32Array()
	var b := x.basis
	var o := x.origin
	_pecas[nome].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, cor.r, cor.g, cor.b, cor.a]))

func colide(tam: Vector3, meio: Vector3, giro := 0.0, inclina := 0.0, camada := 1) -> void:
	if not _corpos.has(camada):
		var s := StaticBody3D.new()
		s.collision_layer = camada
		s.collision_mask = 0
		_corpos[camada] = s
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = tam
	c.shape = f
	c.transform = t * Transform3D(Basis.from_euler(Vector3(inclina, giro, 0)), meio)
	_corpos[camada].add_child(c)
	if camada == 1 and tam.y > 4.5 and minf(tam.x, tam.z) > 3.0:
		_tapumes.append(t * Transform3D(Basis(Vector3.UP, giro) * Basis.from_scale(tam * 0.92), meio))

func pisa(faces: PackedVector3Array) -> void:
	## Triângulos para pisar, já no lugar.
	if faces.is_empty():
		return
	if not _corpos.has(1):
		colide(Vector3(0.1, 0.1, 0.1), Vector3(0, -60, 0))
	var c := CollisionShape3D.new()
	var f := ConcavePolygonShape3D.new()
	f.backface_collision = true
	f.set_faces(faces)
	c.shape = f
	_corpos[1].add_child(c)

# ---------- entrega ----------

func malha() -> ArrayMesh:
	## Só na linha principal.
	var m := ArrayMesh.new()
	for mat in _g:
		var g: Grupo = _g[mat]
		if g.v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g.v
		arr[Mesh.ARRAY_NORMAL] = g.n
		arr[Mesh.ARRAY_COLOR] = g.c
		arr[Mesh.ARRAY_TEX_UV] = g.u
		arr[Mesh.ARRAY_INDEX] = g.i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, mats["ferro" if mat == "fio" else mat])
	return m

func entrega(pai: Node3D, depois: Array) -> void:
	for camada in _corpos:
		pai.add_child(_corpos[camada])
	if not _g.is_empty():
		depois.append(Obra._por_malha.bind(self, pai))  # leva a obra junto: ninguém mais segura ela
	for nome in _pecas:
		depois.append(Obra._por_peca.bind(self, pai, nome))
	if not _tapumes.is_empty():
		depois.append(Construtor._soltar_tapumes.bind(pai, _tapumes))

static func _por_malha(o: Obra, pai: Node3D) -> void:
	var n := MeshInstance3D.new()
	n.mesh = o.malha()
	o._g.clear()
	o._faixa(n, o.longe, o.sombra)
	pai.add_child(n)
	if o.so_sombra:  # a casa de caixa faz a sombra da casa de verdade: um desenho em vez de quinze
		var s := MeshInstance3D.new()
		s.mesh = n.mesh
		s.custom_aabb = o.caixote
		s.visibility_range_end = o.perto
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		pai.add_child(s)

func _faixa(n: GeometryInstance3D, ate: float, faz_sombra: bool) -> void:
	if caixote.size != Vector3.ZERO:
		n.custom_aabb = caixote
	n.visibility_range_begin = perto
	n.visibility_range_end = ate
	if not faz_sombra:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _por_peca(o: Obra, pai: Node3D, nome: String) -> void:
	var b: PackedFloat32Array = o._pecas[nome]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Pecas3D.malha(nome)
	mm.instance_count = b.size() / 16
	mm.buffer = b
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var ate := Pecas3D.alcance(nome)
	o._faixa(n, minf(o.longe, ate) if o.longe > 0.0 else ate, Pecas3D.faz_sombra(nome))
	pai.add_child(n)
