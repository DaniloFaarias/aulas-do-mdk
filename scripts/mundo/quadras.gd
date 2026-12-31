class_name Quadras
extends RefCounted
## O que existe em cada tipo de quadra. Para criar um tipo novo: escreva _x() e ponha a letra em fazer().
## Cada quadra passa por aqui duas vezes: no começo do jogo só a planta (o mapa e as vagas), e depois
## a construção, quando um jogador chega perto. A construção roda fora da linha principal: nada aqui
## pode mudar a cidade fora da planta, nem criar material que a planta já não tenha criado.

const M := 34.5  ## metade do miolo da quadra (sem a calçada)

const VIDRO := Color(0.16, 0.24, 0.30)
const VAO := Color(0.10, 0.11, 0.12)
const FERRO := Color(0.16, 0.17, 0.18)
const GELO := Color(0.80, 0.80, 0.77)

var cid: Cidade
var c: Construtor
var miudo: Construtor    ## grades, corrimãos e aparelhos, que somem de longe
var o: Vector3
var s := RandomNumberGenerator.new()
var _objetos := {}
var _pisos: Array[Rect2] = []   ## onde não nasce capim: prédio, quadra, caminho
var cor_planta := Color(0.55, 0.45, 0.36)

var pai: Node3D          ## o pedaço que está sendo montado
var so_planta := false
var depois: Array        ## placas e malhas, que só podem nascer na linha principal

func _init(cidade: Cidade, onde: Node3D = null, lista := []) -> void:
	cid = cidade
	pai = onde
	so_planta = onde == null
	depois = lista

func fazer(tipo: String, i: int, j: int) -> void:
	c = Construtor.new()
	o = cid.centro(i, j)
	c.desloca = o
	miudo = Construtor.new()
	miudo.desloca = o
	miudo.camada = 16
	_pisos.clear()
	c.mudo = so_planta
	miudo.mudo = so_planta
	if not so_planta:
		c.depois = depois
		miudo.depois = depois
	s.seed = i * 100 + j * 7 + 67
	var chao := "mato" if tipo in "TGPDRQ" else ("terra" if tipo == "N" else "calcada")
	c.caixa(Vector3(M * 2, 0.4, M * 2), Vector3(0, -0.2, 0), Texturas.material(chao, 0.22 if chao != "calcada" else 0.3, Color.WHITE if chao != "calcada" else Color(0.80, 0.80, 0.79)))
	if so_planta:
		cid.plantas.append([Rect2(o.x - 37.4, o.z - 37.4, 74.8, 74.8), {"mato": Color(0.33, 0.47, 0.28), "terra": Color(0.48, 0.38, 0.29), "calcada": Color(0.62, 0.60, 0.54)}[chao]])
	match tipo:
		"V": _vila()
		"N": _morro()
		"K": _conjunto()
		"M": _centro()
		"Q": _quadra()
		"R": _dormitorios()
		"P": _praca(j)
		"A": _atacadao()
		"I": _industrial()
		"O": _oficina()
		"F": _fliperama()
		"H": _hospital()
		"E": _estacao()
		"D": _campo()
		"G": _cemiterio()
		_: _mata()
	_calcada(tipo)
	if tipo in "TGPDRQ":
		_capim({"T": 9000, "G": 6000, "P": 11000, "D": 5000, "R": 7000, "Q": 6000}[tipo])
	_soltar_objetos()
	c.terminar(pai, 380.0)
	miudo.terminar(pai, 130.0)

# ---------- peças ----------

func _planta(p: Vector3, tam: Vector3, cor := cor_planta) -> void:
	_piso(p, tam)
	if so_planta:
		cid.plantas.append([Rect2(o.x + p.x - tam.x / 2, o.z + p.z - tam.z / 2, tam.x, tam.z), cor])

func _piso(p: Vector3, tam: Vector3) -> void:
	_pisos.append(Rect2(p.x - tam.x / 2, p.z - tam.z / 2, tam.x, tam.z).grow(0.25))

func _cor(sat := 0.35, val := 0.95) -> Color:
	return Color.from_hsv(s.randf(), sat * s.randf_range(0.5, 1.0), val)

func _placa(t: String, p: Vector3, tam: float, cor := Color(0.95, 0.94, 0.88), giro := 0.0) -> void:
	if not so_planta:
		depois.append(Quadras._letreiro.bind(pai, t, o + p, tam, cor, giro))

static func _letreiro(pai_: Node3D, t: String, p: Vector3, tam: float, cor: Color, giro: float) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 72
	l.pixel_size = tam / 72.0
	l.modulate = cor
	l.outline_modulate = Color(0.05, 0.06, 0.07)
	l.outline_size = 14
	l.position = p
	l.rotation.y = giro
	l.visibility_range_end = 120.0
	pai_.add_child(l)

func _objeto(nome: String, p: Vector3, giro := 0.0, e := 1.0, colide := Vector3.ZERO, cor := Color.WHITE) -> void:
	## Peça de assets/objetos. As repetidas viram uma malha múltipla por quadra.
	if not _objetos.has(nome):
		_objetos[nome] = []
	_objetos[nome].append([Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * e), o + p), cor])
	if colide != Vector3.ZERO:
		c.colisor(colide, p + Vector3(0, colide.y / 2, 0), giro)

func _soltar_objetos() -> void:
	for nome in _objetos:
		if so_planta:
			Texturas.objeto(nome)  # fica pronto para quando a quadra for construída
			continue
		depois.append(Quadras._repetidos.bind(pai, nome, _objetos[nome]))
	_objetos = {}

static func _repetidos(pai_: Node3D, nome: String, onde: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = nome.begins_with("arvore_")
	mm.mesh = Texturas.objeto(nome)
	mm.instance_count = onde.size()
	for k in mm.instance_count:
		mm.set_instance_transform(k, onde[k][0])
		if mm.use_colors:
			mm.set_instance_color(k, (onde[k][1] as Color).srgb_to_linear() * 1.7)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.visibility_range_end = 300.0 if nome.begins_with("arvore_") or nome.begins_with("palmeira_") else (240.0 if nome in ["conteiner_verde", "conteiner_cinza", "covered_car"] else 90.0)
	if nome in ["capim", "flor_amarela", "flor_vermelha"]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai_.add_child(n)

func _janelas(p: Vector3, tam: Vector3, andares: int, porta := true, sacada := 0) -> void:
	## Janelas nas quatro faces de um bloco; algumas ficam acesas à noite.
	## sacada = a partir de que andar há sacadas; 0 é nenhum.
	var vidro := Texturas.liso(VIDRO, 0.12)
	var fundo := Texturas.liso(VAO)
	var moldura := Texturas.material("reboco", 1.0, Color(1.25, 1.25, 1.2))
	var ferro := Texturas.liso(FERRO)
	var ar := Texturas.liso(GELO)
	for f in 4:
		var n: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][f]
		var u := Vector3.RIGHT if f < 2 else Vector3.BACK
		var larg := tam.x if f < 2 else tam.z
		var longe := (tam.z if f < 2 else tam.x) / 2
		var q := int(larg / 3.0)
		for a in andares:
			for k in q:
				var x := (k + 0.5) * larg / q - larg / 2
				if a == 0 and f == 0 and (not porta or k == q / 2):
					continue
				var pos := p + n * longe + u * x + Vector3(0, a * 3.0 + 1.75, 0)
				var acesa := s.randf() < 0.3
				var alta := sacada > 0 and a >= sacada and f < 2 and k % 2 == 0
				var h := 1.95 if alta else 1.1
				var meio := pos - Vector3(0, (h - 1.1) / 2, 0)
				for lado in [-1.0, 1.0]:
					c.caixa(u * 0.11 + n.abs() * 0.12 + Vector3(0, h + 0.22, 0), meio + u * lado * 0.675 + n * 0.05, moldura, false)
					c.caixa(u * 1.24 + n.abs() * 0.12 + Vector3(0, 0.11, 0), meio + Vector3(0, lado * (h / 2 + 0.055), 0) + n * 0.05, moldura, false)
				miudo.face(meio + n * 0.036, n, 1.26, h + 0.06, fundo)
				for m in [-0.31, 0.31]:  # duas folhas
					c.face(meio + u * m + n * 0.042, n, 0.56, h - 0.06, cid._janela_acesa if acesa else vidro)
				if alta:
					var piso := pos + n * 0.5 + Vector3(0, -1.55, 0)
					c.caixa(u * 2.2 + n.abs() * 1.0 + Vector3(0, 0.14, 0), piso, moldura, false)
					miudo.caixa(u * 2.2 + n.abs() * 0.05 + Vector3(0, 0.06, 0), piso + n * 0.46 + Vector3(0, 0.95, 0), ferro, false)
					for g in 7:
						miudo.face(piso + n * 0.47 + u * (-1.05 + g * 0.35) + Vector3(0, 0.5, 0), n, 0.04, 0.9, ferro)
				else:
					c.caixa(u * 1.6 + n.abs() * 0.16 + Vector3(0, 0.08, 0), pos + n * 0.06 + Vector3(0, -0.70, 0), moldura, false)
					if a == 0 and s.randf() < 0.6:  # grade no térreo, como em toda casa daqui
						for g in 5:
							miudo.face(pos + n * 0.12 + u * (-0.52 + g * 0.26), n, 0.035, 1.2, ferro)
						for y in [-0.45, 0.45]:
							miudo.face(pos + n * 0.125 + Vector3(0, y, 0), n, 1.2, 0.035, ferro)
					elif a > 0 and s.randf() < 0.16:
						miudo.caixa(u * 0.72 + n.abs() * 0.42 + Vector3(0, 0.46, 0), pos + n * 0.22 + Vector3(0, -1.02, 0), ar, false)
						miudo.face(pos + n * 0.435 + Vector3(0, -1.02, 0), n, 0.34, 0.34, ferro)

func _predio(p: Vector3, tam: Vector2, andares: int, mat: Material, topo := "laje", loja := false) -> void:
	var h := andares * 3.0 + 0.4
	var t := Vector3(tam.x, h, tam.y)
	c.caixa(t, p + Vector3(0, h / 2, 0), mat)
	_planta(p, t)
	_janelas(p, t, andares, not loja, 0 if andares < 4 else (2 if loja else 1))
	var claro := Texturas.material("reboco", 1.0, Color(1.2, 1.18, 1.1))
	var barra := Texturas.material("reboco", 0.6, [Color(0.42, 0.30, 0.26), Color(0.34, 0.40, 0.42), Color(0.45, 0.42, 0.34), Color(0.30, 0.38, 0.30)][s.randi() % 4])
	for k in 4:
		var n: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][k]
		var larg := tam.x if k < 2 else tam.y
		var longe := (tam.y if k < 2 else tam.x) / 2
		if not loja or k > 1:  # na loja, a frente é porta e vitrine até o chão
			c.caixa(n.cross(Vector3.UP).abs() * (larg + 0.14) + n.abs() * 0.14 + Vector3(0, 0.9, 0), p + n * longe + Vector3(0, 0.45, 0), barra, false)
		if andares > 2:
			for a in range(1, andares):
				c.caixa(n.cross(Vector3.UP).abs() * (larg + 0.12) + n.abs() * 0.12 + Vector3(0, 0.2, 0), p + n * longe + Vector3(0, a * 3.0 + 0.12, 0), claro, false)
	if not loja:  # porta com batente, almofadas e degrau
		var frente := p + Vector3(0, 0, tam.y / 2)
		c.face(frente + Vector3(0, 1.2, 0.03), Vector3.BACK, 1.5, 2.4, claro)
		c.caixa(Vector3(1.15, 2.2, 0.08), frente + Vector3(0, 1.1, 0.04), Texturas.liso([Color(0.36, 0.20, 0.13), Color(0.20, 0.33, 0.30), Color(0.55, 0.52, 0.46), Color(0.42, 0.16, 0.14)][s.randi() % 4], 0.6), false)
		for y in [0.6, 1.6]:
			c.face(frente + Vector3(0, y, 0.09), Vector3.BACK, 0.75, 0.7, Texturas.liso(Color(0.24, 0.20, 0.17)))
		c.caixa(Vector3(1.9, 0.12, 0.7), frente + Vector3(0, 0.06, 0.35), claro, false)
	if topo == "telhado":
		c.telhado(tam.x + 1.0, tam.y + 1.0, 2.2, p + Vector3(0, h, 0), Texturas.material("telha", 0.5))
		return
	for q in [Vector2(-1, -1), Vector2(1, 1)]:  # calha descendo na quina
		c.cilindro(0.055, 0.055, h - 0.3, p + Vector3(q.x * (tam.x / 2 - 0.25), 0.15, q.y * (tam.y / 2 + 0.08)), claro, 10)
	c.caixa(Vector3(tam.x + 0.36, 0.24, tam.y + 0.36), p + Vector3(0, h - 0.05, 0), claro, false)  # cornija
	for k in 4:
		var lado: Vector3 = [Vector3(tam.x / 2, 0, 0), Vector3(-tam.x / 2, 0, 0), Vector3(0, 0, tam.y / 2), Vector3(0, 0, -tam.y / 2)][k]
		c.caixa(Vector3(0.2, 0.7, tam.y) if k < 2 else Vector3(tam.x, 0.7, 0.2), p + lado + Vector3(0, h + 0.35, 0), mat, false)
	c.caixa(Vector3(tam.x - 0.3, 0.1, tam.y - 0.3), p + Vector3(0, h + 0.03, 0), Texturas.material("cimento", 0.25, Color(0.72, 0.70, 0.66)), false)  # laje
	c.cilindro(0.9, 1.0, 1.3, p + Vector3(tam.x * 0.22, h + 0.25, -tam.y * 0.2), Texturas.material("reboco", 1.0, Color(0.35, 0.6, 0.9)))
	if s.randf() < 0.5:  # parabólica
		var q := p + Vector3(-tam.x * 0.25, h, tam.y * 0.2)
		c.caixa(Vector3(0.07, 1.1, 0.07), q + Vector3(0, 0.55, 0), Texturas.liso(FERRO), false)
		c.cilindro(0.08, 0.75, 0.32, q + Vector3(0, 1.1, 0), Texturas.liso(GELO), 10)
	if andares >= 5:  # casa de máquinas do elevador
		c.caixa(Vector3(3.4, 2.4, 3.0), p + Vector3(-tam.x * 0.15, h + 1.2, -tam.y * 0.2), mat, false)

func _loja(p: Vector3, tam: Vector2, f: float, nome: String) -> void:
	## Térreo comercial: portas de enrolar, vitrine, toldo listrado e letreiro.
	var n := Vector3(0, 0, f)
	var frente := p + n * tam.y / 2
	var enrolar := Texturas.material("porta_enrolar", 0.5)
	var claro := Texturas.material("reboco", 1.0, Color(1.2, 1.18, 1.1))
	var ferro := Texturas.liso(FERRO)
	var cor: Color = [Color(0.72, 0.16, 0.13), Color(0.12, 0.38, 0.55), Color(0.10, 0.45, 0.28), Color(0.80, 0.48, 0.10), Color(0.40, 0.20, 0.45)][s.randi() % 5]
	var pano := Texturas.liso(cor)
	var branco := Texturas.liso(Color(0.92, 0.90, 0.84))
	var portas := 4
	for k in portas:
		var x := (k - (portas - 1) / 2.0) * tam.x / portas * 0.94
		var meio := frente + Vector3(x, 1.3, 0)
		c.face(meio + n * 0.03, n, 3.7, 2.75, claro)
		if s.randf() < 0.4:
			c.face(meio + n * 0.05, n, 3.3, 2.45, enrolar)
			c.caixa(Vector3(3.4, 0.35, 0.3), meio + n * 0.12 + Vector3(0, 1.2, 0), ferro, false)
		else:  # vitrine
			c.face(meio + n * 0.05, n, 3.3, 2.45, Texturas.liso(VAO))
			for m in [-0.82, 0.82]:
				c.face(meio + n * 0.06 + Vector3(m, 0.12, 0), n, 1.5, 2.0, cid._janela_acesa if s.randf() < 0.5 else Texturas.liso(VIDRO, 0.12))
			c.caixa(Vector3(3.3, 0.35, 0.12), meio + n * 0.08 + Vector3(0, -1.08, 0), pano, false)
	var listras := 16
	for k in listras:
		var l := tam.x / listras
		var x := -tam.x / 2 + (k + 0.5) * l
		var a := frente + n * 0.05 + Vector3(x, 3.35, 0)
		var b := frente + n * 1.75 + Vector3(x, 2.85, 0)
		var w := n.cross(Vector3.UP) * l / 2
		var m: Material = pano if k % 2 else branco
		c.quad(m, b + w, a + w, a - w, b - w)
		c.quad(m, b - w, a - w, a + w, b + w)
		c.face(b - Vector3(0, 0.15, 0), n, l, 0.3, m)
		c.face(b - Vector3(0, 0.15, 0), -n, l, 0.3, m)
	c.caixa(Vector3(tam.x * 0.62, 1.15, 0.16), frente + n * 0.08 + Vector3(0, 4.1, 0), pano, false)
	_placa(nome, frente + n * 0.2 + Vector3(0, 4.1, 0), 0.95, Color(0.98, 0.95, 0.85), 0.0 if f > 0 else PI)

func _orelhao(p: Vector3, giro: float) -> void:
	var b := Basis(Vector3.UP, giro)
	var casca := Texturas.liso(Color(0.10, 0.32, 0.62), 0.4)
	c.caixa(Vector3(0.12, 1.5, 0.12), p + Vector3(0, 0.75, 0), Texturas.liso(FERRO), false)
	c.caixa(Vector3(0.36, 0.5, 0.2), p + b * Vector3(0, 1.45, 0.05), Texturas.liso(GELO), false, giro)
	for k in 7:  # a concha
		var a := -PI * 0.62 + k * PI * 1.24 / 7.0
		var d := -PI * 0.62 + (k + 1) * PI * 1.24 / 7.0
		for camada in [[0.95, 0.40, 1.55, 0.46], [1.55, 0.46, 1.95, 0.34], [1.95, 0.34, 2.12, 0.0]]:
			var q := [Vector3(sin(a) * camada[1], camada[0], -cos(a) * camada[1]), Vector3(sin(a) * camada[3], camada[2], -cos(a) * camada[3]), Vector3(sin(d) * camada[3], camada[2], -cos(d) * camada[3]), Vector3(sin(d) * camada[1], camada[0], -cos(d) * camada[1])]
			c.quad(casca, p + b * q[0], p + b * q[1], p + b * q[2], p + b * q[3])
			c.quad(casca, p + b * q[3], p + b * q[2], p + b * q[1], p + b * q[0])
	miudo.colisor(Vector3(0.5, 2, 0.5), p + Vector3(0, 1, 0))

func _calcada(tipo: String) -> void:
	## O que fica na beira da calçada: lixeira, orelhão, árvore no canteiro, entulho.
	if tipo in "TG":
		return
	var lixo := Texturas.liso(Color(0.18, 0.42, 0.24), 0.6)
	var terra := Texturas.material("terra", 0.6)
	for lado in 4:
		var g := lado * PI / 2
		var t := -29.0
		while t < 29.0:
			t += s.randf_range(5.0, 11.0)
			var p := Vector3(t, 0, 36.6).rotated(Vector3.UP, g)
			var ruim := absf(t) > 28.5
			for x in [-26.0, 0.0, 26.0]:  # postes
				ruim = ruim or absf(t - x) < 2.2
			for nome in cid.pontos:
				ruim = ruim or cid.pontos[nome].distance_to(o + p) < 8.0
			if ruim:
				continue
			var x := s.randf()
			if x < 0.34 and not tipo in "MI":
				c.caixa(Vector3(1.1, 0.1, 1.1), p + Vector3(0, 0.03, 0), terra, false)
				if s.randf() < 0.3:
					_palmeira(p)
				else:
					_arvore(p, s.randf_range(0.62, 0.85))
			elif x < 0.60:
				c.caixa(Vector3(0.09, 0.9, 0.09), p + Vector3(0, 0.45, 0), Texturas.liso(FERRO), false)
				c.cilindro(0.17, 0.23, 0.55, p + Vector3(0, 0.55, 0), lixo, 8)
				miudo.colisor(Vector3(0.4, 1.1, 0.4), p + Vector3(0, 0.55, 0))
			elif x < 0.70:
				_orelhao(p, g)
			elif x < 0.80 and tipo in "MVNIK":
				_objeto(["cacamba", "cacamba_aberta"][s.randi() % 2], p - Vector3(0, 0, 0.3).rotated(Vector3.UP, g), g, 2.9, Vector3(1.7, 1.4, 1.2))
			elif x < 0.86 and tipo in "MVI":
				_objeto("blocos", p, s.randf() * TAU, 1.8)
			elif x < 0.93:
				var caixa := s.randi() % 2
				_objeto(["utility_box_01", "utility_box_02"][caixa], p, g + PI)
				miudo.colisor(Vector3(0.8, 1.2, 0.5), p + Vector3(0, 0.6, 0), g)
			elif tipo in "MVNIKOF":
				for k in 2 + s.randi() % 3:
					_objeto("trashbag" if s.randf() < 0.7 else "cardboard_box_01", p + Vector3(s.randf_range(-0.7, 0.7), 0, s.randf_range(-0.2, 0.3)).rotated(Vector3.UP, g), s.randf() * TAU, s.randf_range(0.85, 1.15))

func _arvore(p: Vector3, e := 1.0) -> void:
	var verdes := [Color(0.36, 0.50, 0.20), Color(0.28, 0.43, 0.16), Color(0.44, 0.52, 0.20), Color(0.24, 0.38, 0.17)]
	_objeto("arvore_%d" % (s.randi() % 4), p - Vector3(0, 0.05, 0), s.randf() * TAU, e * s.randf_range(6.2, 7.6), Vector3.ZERO, verdes[s.randi() % 4])
	c.colisor(Vector3(0.5, 3, 0.5), p + Vector3(0, 1.5, 0))

func _palmeira(p: Vector3) -> void:
	_objeto("palmeira_%d" % (1 + s.randi() % 2), p - Vector3(0, 0.05, 0), s.randf() * TAU, s.randf_range(7.5, 11.0))
	c.colisor(Vector3(0.45, 3, 0.45), p + Vector3(0, 1.5, 0))

func _capim(n: int, area := Rect2(-34, -34, 68, 68)) -> void:
	## Gramado de verdade em volta de quem joga. Desvia do que está na planta e dos caminhos.
	var r := RandomNumberGenerator.new()  # próprio, para não mudar o sorteio do resto da quadra
	r.seed = s.seed + 5
	var onde: Array[Transform3D] = []
	for k in n:
		var q := Vector2(r.randf_range(area.position.x, area.end.x), r.randf_range(area.position.y, area.end.y))
		if _pisos.any(func(x): return x.has_point(q)):
			continue
		onde.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1, r.randf_range(0.7, 1.35), 1) * r.randf_range(0.85, 1.3)), o + Vector3(q.x, 0, q.y)))
	if so_planta:
		Verde.tufo()
	else:
		depois.append(Verde.gramado.bind(pai, onde))

func _arvores(n: int, raio: float, evita := 0.0) -> void:
	for k in n:
		var p := Vector3(s.randf_range(-raio, raio), 0, s.randf_range(-raio, raio))
		if maxf(absf(p.x), absf(p.z)) > evita:
			_arvore(p, s.randf_range(0.8, 1.35))

func _vaga(p: Vector3, giro: float, tipo := "") -> void:
	if so_planta:
		cid.vagas.append([o + p, giro, tipo])

# ---------- tipos ----------

func _vila() -> void:
	for lado in 4:
		var g := lado * PI / 2
		var x := -30.0
		while x < 26.0:
			var l := s.randf_range(7.5, 11.0)
			var a := 1 + s.randi() % 3
			var prof := s.randf_range(9.0, 12.0)
			var p := Vector3(x + l / 2, 0, 34.0 - 3.0 - prof / 2).rotated(Vector3.UP, g)
			if maxf(absf(p.x), absf(p.z)) < 34.0 and (lado % 2 == 0 or absf(p.z) < 17.0):
				var mat := Texturas.material("tijolo", 0.5) if s.randf() < 0.35 else Texturas.material("reboco", 0.4, _cor())
				var t := Vector2(l - 0.4, prof) if lado % 2 == 0 else Vector2(prof, l - 0.4)
				_predio(p, t, a, mat, "telhado" if s.randf() < 0.4 else "laje")
				# muro com portão
				var m := Vector3(x + l / 2, 0.75, 34.2).rotated(Vector3.UP, g)
				c.caixa(Vector3(l * 0.55, 1.5, 0.18), m + Vector3(-l * 0.2, 0, 0).rotated(Vector3.UP, g), Texturas.material("reboco", 0.4, _cor(0.25, 0.8)), true, g)
			x += l
	_arvores(5, 12.0)
	if s.randf() < 0.6:
		_objeto("covered_car", Vector3(3, 0, -3), s.randf() * TAU, 1.0, Vector3(1.8, 1.4, 4.2))
	for k in 3:
		_objeto(["plastic_monobloc_chair_01", "old_tyre", "planter_box_01"][k], Vector3(-6 + k * 5 + s.randf(), 0, 6 + s.randf() * 3), s.randf() * TAU)
	_vaga(Vector3(-20, 0, 39.2), PI / 2)
	_vaga(Vector3(39.2, 0, 10), 0.0)

func _morro() -> void:
	## Casas empilhadas subindo, com escadaria no meio.
	for n in 5:
		var h := n * 2.6
		var r := 33.0 - n * 6.4
		if n > 0:
			c.caixa(Vector3(r * 2 + 0.2, 2.6, r * 2 + 0.2), Vector3(0, h - 1.3, 0), Texturas.material("terra", 0.25))
		for lado in 4:
			var g := lado * PI / 2
			var x := -r
			while x < r - 4.0:
				var l := s.randf_range(4.6, 6.6)
				if lado == 0 and x < 2.6 and x + l > -2.6:
					x = 2.6
					continue
				var p := Vector3(x + l / 2, h, r - 2.6).rotated(Vector3.UP, g)
				if lado % 2 == 0 or absf(p.z) < r - 6.0:
					var a := 1 + int(s.randf() < 0.45)
					var mat := Texturas.material("tijolo", 0.5) if s.randf() < 0.62 else Texturas.material("reboco", 0.4, _cor(0.5))
					_predio(p, Vector2(l - 0.3, 4.8) if lado % 2 == 0 else Vector2(4.8, l - 0.3), a, mat)
				x += l
	for k in 42:  # escadaria: rampa invisível por cima dos degraus
		c.caixa(Vector3(3.6, 0.26, 0.66), Vector3(0, 0.13 + k * 0.25, 33.6 - k * 0.62), Texturas.material("calcada", 0.6), false)
	var rampa := Vector3(3.6, 0.3, 30.2)
	c.colisor(rampa, Vector3(0, 4.93, 21.33), 0.0, atan2(10.4, 26.0))
	if so_planta:
		cid.plantas.append([Rect2(o.x - 1.8, o.z + 7, 3.6, 28), Color(0.7, 0.68, 0.6)])
	_vaga(Vector3(12, 0, 39.2), PI / 2, "sucata" if s.randf() < 0.5 else "")

func _conjunto() -> void:
	for x in [-20.0, 0.0, 20.0]:
		for z in [-17.0, 15.0]:
			var tam := Vector3(13, 16.5, 17)
			var mat := Texturas.material("reboco", 0.4, [Color(0.95, 0.75, 0.55), Color(0.65, 0.85, 0.9), Color(0.9, 0.88, 0.7)][int(x / 20 + 1)])
			_predio(Vector3(x, 0, z), Vector2(tam.x, tam.z), 5, mat)
			_placa("BLOCO %s" % "ABCDEF"[int(x / 20 + 1) + (3 if z > 0 else 0)], Vector3(x, 15.0, z + 8.7), 1.5)
	for x in [-10.0, 10.0]:
		_arvore(Vector3(x, 0, 28), 0.9)
		_arvore(Vector3(x, 0, -2), 1.1)
		_vaga(Vector3(x, 0, 3), 0.0)
		_vaga(Vector3(x, 0, -20), PI)
	_vaga(Vector3(-15, 0, -39.2), -PI / 2, "besouro")

func _centro() -> void:
	var nomes := ["PADARIA", "LOTÉRICA", "FARMÁCIA", "SALÃO", "PASTEL", "XEROX", "CHAVEIRO", "BAZAR", "AÇOUGUE", "ADEGA", "BARBEARIA", "MERCADO"]
	var q := 0
	for gx in 3:
		for gz in 3:
			if gx == 1 and gz == 1:
				continue
			var p := Vector3((gx - 1) * 23.0, 0, (gz - 1) * 23.0)
			var a := 3 + s.randi() % 8
			_predio(p, Vector2(19, 19), a, Texturas.material("reboco" if s.randf() < 0.6 else "tijolo", 0.35, _cor(0.25)), "laje", gz == 2)
			if gz != 1:
				var f := signf(gz - 1.0)
				var nome: String = nomes[(q + int(o.x + o.z) / 84) % nomes.size()]
				q += 1
				_loja(p, Vector2(19, 19), f, nome)
	for k in 2:
		_vaga(Vector3(-22 + k * 14, 0, 39.2), PI / 2)
		_vaga(Vector3(-39.2, 0, -12 + k * 22), PI)

func _quadra() -> void:
	## Quadra de esportes do bairro: piso pintado, traves, tabela, alambrado e arquibancada.
	var piso := Texturas.liso(Color(0.16, 0.36, 0.42))
	var borda := Texturas.liso(Color(0.55, 0.23, 0.15))
	var cal := Texturas.liso(Color(0.90, 0.89, 0.84))
	var ferro := Texturas.liso(FERRO)
	var claro := Texturas.liso(GELO)
	var rede := Texturas.liso(Color(0.42, 0.45, 0.45))
	c.caixa(Vector3(44, 0.06, 28), Vector3(0, 0.0, -6), borda, false)
	_piso(Vector3(0, 0, -23.5), Vector3(30, 0, 3.5))
	c.caixa(Vector3(38, 0.07, 22), Vector3(0, 0.0, -6), piso, false)
	_planta(Vector3(0, 0, -6), Vector3(44, 0, 28), Color(0.55, 0.30, 0.22))
	_planta(Vector3(0, 0, -6), Vector3(38, 0, 22), Color(0.26, 0.46, 0.52))
	for x in [-19.0, 0.0, 19.0]:
		c.caixa(Vector3(0.12, 0.02, 22), Vector3(x, 0.035, -6), cal, false)
	for z in [-17.0, 5.0]:
		c.caixa(Vector3(38, 0.02, 0.12), Vector3(0, 0.035, z), cal, false)
	for k in 20:  # círculo do meio
		var a := TAU * k / 20
		c.caixa(Vector3(0.12, 0.02, 0.98), Vector3(cos(a) * 3.0, 0.035, -6 + sin(a) * 3.0), cal, false, -a)
	for lado in [-1.0, 1.0]:
		var x: float = lado * 19.3
		for z in [-7.5, -4.5]:
			c.caixa(Vector3(0.12, 2.1, 0.12), Vector3(x, 1.05, z), cal)
		c.caixa(Vector3(0.12, 0.12, 3.1), Vector3(x, 2.1, -6), cal, false)
		c.caixa(Vector3(0.16, 3.6, 0.16), Vector3(lado * 20.6, 1.8, -6), ferro)
		c.caixa(Vector3(1.4, 0.12, 0.12), Vector3(lado * 20.0, 3.5, -6), ferro, false)
		c.caixa(Vector3(0.06, 1.1, 1.7), Vector3(lado * 19.3, 3.4, -6), claro, false)
		c.cilindro(0.26, 0.26, 0.05, Vector3(lado * 19.0, 3.02, -6), Texturas.liso(Color(0.80, 0.30, 0.10)), 10)
	for lado in [-1.0, 1.0]:  # alambrado atrás dos gols; as laterais ficam abertas
		for k in 8:
			c.caixa(Vector3(0.08, 3.4, 0.08), Vector3(lado * 23.0, 1.7, -20 + k * 4.0), ferro, false)
		for y in [0.1, 1.7, 3.4]:
			c.caixa(Vector3(0.05, 0.05, 28), Vector3(lado * 23.0, y, -6), ferro, false)
		for k in 56:
			for f in [-1.0, 1.0]:
				miudo.face(Vector3(lado * 23.0, 1.75, -19.75 + k * 0.5), Vector3(f, 0, 0), 0.03, 3.3, rede)
		c.colisor(Vector3(0.12, 3.4, 28), Vector3(lado * 23.0, 1.7, -6))
	for k in 3:
		c.caixa(Vector3(30, 0.4 + k * 0.4, 1.0), Vector3(0, 0.2 + k * 0.2, -22.5 - k), Texturas.material("calcada", 0.5))
	_placa("QUADRA DA VILA", Vector3(0, 2.0, -25.1), 0.9)
	_predio(Vector3(-24, 0, 24), Vector2(13, 9), 1, Texturas.material("reboco", 0.4, Color(0.62, 0.80, 0.66)))
	for p in [Vector3(-4, 0, 14), Vector3(6, 0, 14), Vector3(16, 0, 14)]:
		_objeto("banco", p, PI, 3.0, Vector3(1.8, 0.6, 0.8))
	for p in [Vector3(-28, 0, -28), Vector3(28, 0, -28), Vector3(-28, 0, 8), Vector3(28, 0, 8), Vector3(26, 0, 25), Vector3(8, 0, 24)]:
		_arvore(p, 1.1)
	for k in 40:
		var p := Vector3(s.randf_range(-33, 33), 0, s.randf_range(12, 33) * (1 if k % 3 else -1))
		_objeto(["capim", "capim", "arbusto"][k % 3], p, s.randf() * TAU, s.randf_range(1.6, 2.4))
	_vaga(Vector3(14, 0, 39.2), PI / 2, "hatch")
	_vaga(Vector3(-16, 0, 39.2), PI / 2, "besouro")

func _dormitorios() -> void:
	for x in [-17.0, 17.0]:
		_predio(Vector3(x, 0, -6), Vector2(24, 34), 2, Texturas.material("reboco", 0.4, Color(0.55, 0.78, 0.88)), "telhado")
		_placa("DORMITÓRIO", Vector3(x, 5.6, 11.4), 1.1)
	_arvores(7, 31.0, 26.0)
	for x in [-6.0, 6.0]:
		_arvore(Vector3(x, 0, 24), 1.2)
	_vaga(Vector3(10, 0, 39.2), PI / 2, "moto")

func _praca(j: int) -> void:
	var pedra := Texturas.material("calcada", 0.4, Color(0.92, 0.84, 0.72))
	c.caixa(Vector3(5, 0.08, 69), Vector3(0, 0.02, 0), pedra, false)
	c.caixa(Vector3(69, 0.08, 5), Vector3(0, 0.02, 0), pedra, false)
	c.caixa(Vector3(24, 0.09, 24), Vector3(0, 0.02, 0), pedra, false)
	_piso(Vector3.ZERO, Vector3(5, 0, 69))
	_piso(Vector3.ZERO, Vector3(69, 0, 5))
	_planta(Vector3.ZERO, Vector3(24, 0, 24), Color(0.78, 0.72, 0.60))
	if j == 1:
		c.caixa(Vector3(11, 1.1, 5), Vector3(0, 0.55, -8.5), Texturas.material("madeira", 0.5))
		for x in [-5.0, 5.0]:
			c.caixa(Vector3(0.25, 5, 0.25), Vector3(x, 2.5, -10.6), Texturas.material("madeira", 0.8))
		c.caixa(Vector3(11, 1.5, 0.15), Vector3(0, 4.6, -10.6), Texturas.material("telha", 0.6, Color(1.8, 0.7, 0.7)), false)
		_placa("PRESIDENTE DE TUDO", Vector3(0, 4.6, -10.45), 0.85)
		c.caixa(Vector3(0.9, 1.15, 0.6), Vector3(0, 1.65, -7), Texturas.material("madeira", 0.8))
		c.cilindro(0.02, 0.02, 0.36, Vector3(0, 2.22, -6.9), Texturas.material("metal", 1.0), 6)  # microfone
		c.cilindro(0.055, 0.045, 0.13, Vector3(0, 2.56, -6.9), Texturas.material("metal", 2.0, Color(0.35, 0.35, 0.38)), 8)
	else:
		for k in 24:  # lago
			var a := TAU * k / 24
			c.caixa(Vector3(3.2, 0.3, 0.7), Vector3(cos(a) * 11.5, 0.12, sin(a) * 11.5), pedra, true, -a + PI / 2)
		c.cilindro(11.4, 11.4, 0.12, Vector3(0, 0.02, 0), Texturas.material("agua", 0.3), 24)
		_planta(Vector3.ZERO, Vector3(20, 0, 20), Color(0.28, 0.52, 0.62))
	for k in 8:
		var a := TAU * (k + 0.5) / 8
		_objeto("banco", Vector3(cos(a) * 14, 0.06, sin(a) * 14), -a - PI / 2, 3.0, Vector3(1.8, 0.6, 0.8))
	for k in 60:  # capim e flor no gramado
		var p := Vector3(s.randf_range(-33, 33), 0, s.randf_range(-33, 33))
		if maxf(absf(p.x), absf(p.z)) > 14.0 and minf(absf(p.x), absf(p.z)) > 3.2:
			_objeto(["capim", "capim", "arbusto", "flor_amarela", "flor_vermelha"][s.randi() % 5], p, s.randf() * TAU, s.randf_range(1.6, 2.4))
	_arvores(16, 32.0, 17.0)

func _atacadao() -> void:
	c.caixa(Vector3(56, 9, 34), Vector3(0, 4.5, -15), Texturas.material("zinco", 0.35, Color(2.1, 1.5, 0.55)))
	c.caixa(Vector3(57, 1.6, 35), Vector3(0, 8.6, -15), Texturas.material("reboco", 0.4, Color(0.9, 0.35, 0.2)), false)
	_planta(Vector3(0, 0, -15), Vector3(56, 0, 34), Color(0.86, 0.52, 0.22))
	_placa("ATACADÃO CÓSMICO", Vector3(0, 6.9, 2.3), 3.2, Color(0.98, 0.93, 0.7))
	_placa("PROMOÇÃO FINAL: SOBREVIVA", Vector3(0, 4.7, 2.2), 1.1, Color(1.0, 0.75, 0.5))
	c.caixa(Vector3(8, 3.2, 0.3), Vector3(0, 1.6, 2.1), Texturas.material("agua", 0.4, Color(0.6, 0.6, 0.6)), false)
	var tinta := Texturas.material("reboco", 1.0, Color(1.5, 1.5, 1.4))
	for k in 12:
		c.caixa(Vector3(0.12, 0.02, 5), Vector3(-27.5 + k * 5, 0.012, 27), tinta, false)
		if k % 3 == 1:
			_vaga(Vector3(-25 + k * 5, 0, 27), 0.0)
	for k in 5:
		c.caixa(Vector3(0.7, 0.8, 1.0), Vector3(-20 + k * 9.0, 0.6, 13 + k % 2 * 3), Texturas.material("metal", 1.5), true, k)

func _industrial() -> void:
	for z in [-19.0, 14.0]:
		for x in [-17.0, 17.0]:
			var alt := s.randf_range(7, 10)
			c.caixa(Vector3(29, alt, 24), Vector3(x, alt / 2, z), Texturas.material("zinco", 0.35, _cor(0.4, 1.7)))
			c.telhado(30, 25, 3, Vector3(x, alt, z), Texturas.material("zinco", 0.4))
			c.caixa(Vector3(7, 4.6, 0.3), Vector3(x, 2.3, z + 12.1), Texturas.material("metal", 1.2, Color(0.9, 0.9, 0.9)), false)
			_planta(Vector3(x, 0, z), Vector3(29, 0, 24), Color(0.50, 0.54, 0.56))
	c.cilindro(1.5, 1.0, 24, Vector3(0, 0, -30), Texturas.material("tijolo", 0.4))
	c.colisor(Vector3(3, 24, 3), Vector3(0, 12, -30))
	for k in 8:
		_objeto("conteiner_verde" if k % 3 == 0 else "conteiner_cinza", Vector3(-30 + k * 8.4, 0, 31), 0.05 * k, 3.3, Vector3(2.7, 2.4, 3.8))
	for k in 6:
		var p := Vector3(s.randf_range(-3.0, 3.0) if k % 2 else -32.5 + s.randf_range(-0.5, 0.5), 0, -24.0 + k * 7.5)
		_objeto(["palete", "tabuas", "blocos"][k % 3], p, s.randf() * TAU, 1.5)
	_vaga(Vector3(0, 0, 0), 0.0, "picape")

func _oficina() -> void:
	c.caixa(Vector3(30, 6, 17), Vector3(-15, 3, -20), Texturas.material("reboco", 0.4, Color(0.75, 0.62, 0.9)))
	for x in [-24.0, -14.5, -5.0]:
		c.caixa(Vector3(6.5, 4, 0.3), Vector3(x, 2, -11.4), Texturas.material("metal", 1.0, Color(0.5, 0.5, 0.55)), false)
	_planta(Vector3(-15, 0, -20), Vector3(30, 0, 17), Color(0.55, 0.44, 0.66))
	_placa("OFICINA DO FUSCA", Vector3(-15, 5.1, -11.3), 1.3)
	# posto
	c.caixa(Vector3(22, 0.7, 13), Vector3(16, 5.2, 16), Texturas.material("reboco", 0.5, Color(1.3, 0.45, 0.4)), false)
	for x in [8.0, 24.0]:
		c.caixa(Vector3(0.5, 5, 0.5), Vector3(x, 2.5, 16), Texturas.material("reboco"))
		for z in [13.5, 18.5]:
			c.caixa(Vector3(0.9, 1.8, 0.6), Vector3(x + signf(16 - x) * 4, 0.9, z), Texturas.material("reboco", 1.0, Color(1.4, 1.35, 1.1)))
	_placa("POSTO MDK", Vector3(16, 5.2, 22.6), 0.9)
	_predio(Vector3(18, 0, -20), Vector2(20, 14), 2, Texturas.material("reboco", 0.4, Color(0.95, 0.9, 0.6)))
	for k in 3:
		_vaga(Vector3(-26 + k * 8, 0, 2), PI, ["besouro", "moto", "esportivo"][k])

func _fliperama() -> void:
	c.caixa(Vector3(34, 8, 22), Vector3(-10, 4, 14), Texturas.material("reboco", 0.4, Color(0.35, 0.4, 0.62)))
	_planta(Vector3(-10, 0, 14), Vector3(34, 0, 22), Color(0.36, 0.38, 0.62))
	_placa("FLIPERAMA", Vector3(-10, 6.2, 25.2), 2.4, Color(0.5, 1.0, 0.85))
	c.caixa(Vector3(10, 3, 0.2), Vector3(-10, 1.5, 25.05), cid._janela_acesa, false)
	_predio(Vector3(22, 0, 14), Vector2(20, 22), 4, Texturas.material("tijolo", 0.4))
	_predio(Vector3(-20, 0, -18), Vector2(24, 20), 3, Texturas.material("reboco", 0.4, _cor()))
	_predio(Vector3(16, 0, -18), Vector2(30, 20), 5, Texturas.material("reboco", 0.4, _cor()))
	_vaga(Vector3(4, 0, 39.2), PI / 2, "moto")

func _hospital() -> void:
	_predio(Vector3(0, 0, -8), Vector2(46, 20), 4, Texturas.material("reboco", 0.35, Color(0.72, 0.80, 0.70)))
	c.caixa(Vector3(12, 0.5, 6), Vector3(0, 3.6, 5), Texturas.material("reboco"), false)
	for x in [-5.0, 5.0]:
		c.caixa(Vector3(0.4, 3.5, 0.4), Vector3(x, 1.75, 7.5), Texturas.material("reboco"))
	_placa("HOSPITAL SANTA AURORA", Vector3(0, 11.6, 2.4), 1.9, Color(0.85, 0.35, 0.3))
	_arvores(9, 32.0, 24.0)
	for x in [-34.0, 34.0]:
		c.caixa(Vector3(0.25, 2.4, 60), Vector3(x, 1.2, 0), Texturas.material("tijolo", 0.5))

func _estacao() -> void:
	c.caixa(Vector3(62, 1.1, 9), Vector3(0, 0.55, 8), Texturas.material("calcada", 0.4))
	c.caixa(Vector3(62, 0.4, 11), Vector3(0, 5.6, 8), Texturas.material("metal", 0.4), false)
	for x in [-26.0, -13.0, 0.0, 13.0, 26.0]:
		c.caixa(Vector3(0.4, 4.5, 0.4), Vector3(x, 3.3, 8), Texturas.material("metal"))
	for z in [-3.0, 0.5]:
		c.caixa(Vector3(69, 0.14, 0.14), Vector3(0, 0.12, z), Texturas.material("metal"), false)
	for k in 46:
		c.caixa(Vector3(0.35, 0.1, 5.4), Vector3(-34 + k * 1.5, 0.03, -1.2), Texturas.material("madeira", 1.0), false)
	for v in 3:  # trem parado
		c.caixa(Vector3(18.4, 3.2, 3.0), Vector3(-20 + v * 19, 2.1, -1.2), Texturas.material("metal", 0.4, Color(2.0, 2.2, 2.4)))
		c.caixa(Vector3(16.5, 1.0, 3.06), Vector3(-20 + v * 19, 2.6, -1.2), cid._janela_acesa, false)
	_planta(Vector3(0, 0, 4), Vector3(62, 0, 17), Color(0.55, 0.58, 0.62))
	_placa("ESTAÇÃO MANDRAKE", Vector3(0, 6.4, 13.6), 1.7)
	_predio(Vector3(-20, 0, -24), Vector2(24, 14), 3, Texturas.material("tijolo", 0.4))
	_predio(Vector3(16, 0, -24), Vector2(28, 14), 2, Texturas.material("reboco", 0.4, _cor()))
	_vaga(Vector3(-10, 0, 39.2), PI / 2, "onibus")

func _campo() -> void:
	c.caixa(Vector3(58, 0.06, 40), Vector3(0, 0.02, 0), Texturas.material("terra", 0.25, Color(1.2, 1.1, 0.9)), false)
	_planta(Vector3.ZERO, Vector3(58, 0, 40), Color(0.60, 0.48, 0.34))
	var cal := Texturas.material("reboco", 1.0, Color(1.5, 1.5, 1.5))
	for x in [-29.0, 0.0, 29.0]:
		c.caixa(Vector3(0.14, 0.02, 40), Vector3(x, 0.06, 0), cal, false)
	for z in [-20.0, 20.0]:
		c.caixa(Vector3(58, 0.02, 0.14), Vector3(0, 0.06, z), cal, false)
	for x in [-28.5, 28.5]:
		for z in [-3.6, 3.6]:
			c.caixa(Vector3(0.14, 2.4, 0.14), Vector3(x, 1.2, z), cal)
		c.caixa(Vector3(0.14, 0.14, 7.3), Vector3(x, 2.4, 0), cal, false)
	for k in 3:
		c.caixa(Vector3(30, 0.4, 1.0), Vector3(0, 0.3 + k * 0.45, -25 - k * 1.0), Texturas.material("calcada", 0.5))
	for k in 40:
		_objeto("capim", Vector3(s.randf_range(-33, 33), 0, s.randf_range(22, 33) * (1 if k % 2 else -1)), s.randf() * TAU, s.randf_range(1.6, 2.6))
	_arvores(8, 33.0, 29.0)

func _cemiterio() -> void:
	for x in 9:
		for z in 7:
			if x == 4:
				continue
			var p := Vector3(-26 + x * 6.5 + s.randf_range(-0.5, 0.5), 0, -26 + z * 6.6)
			var pedra := Texturas.material("reboco", 0.8, Color(0.85, 0.87, 0.85) * s.randf_range(0.7, 1.1))
			c.caixa(Vector3(1.2, 0.35, 2.3), p + Vector3(0, 0.17, 0), pedra)
			if s.randf() < 0.5:
				c.caixa(Vector3(0.16, 1.5, 0.16), p + Vector3(0, 0.95, -1.0), pedra, false)
				c.caixa(Vector3(0.8, 0.16, 0.16), p + Vector3(0, 1.25, -1.0), pedra, false)
			else:
				c.caixa(Vector3(1.0, 1.2, 0.2), p + Vector3(0, 0.6, -1.0), pedra, false, s.randf_range(-0.15, 0.15))
	_predio(Vector3(0, 0, -25), Vector2(9, 11), 2, Texturas.material("reboco", 0.4, Color(0.95, 0.92, 0.82)), "telhado")
	c.caixa(Vector3(0.2, 2.4, 0.2), Vector3(0, 9.4, -25), Texturas.material("metal"), false)
	c.caixa(Vector3(1.3, 0.2, 0.2), Vector3(0, 9.7, -25), Texturas.material("metal"), false)
	for l in [[Vector3(30, 2, 0.3), Vector3(-19, 1, 34)], [Vector3(30, 2, 0.3), Vector3(19, 1, 34)], [Vector3(0.3, 2, 68), Vector3(-34, 1, 0)], [Vector3(0.3, 2, 68), Vector3(34, 1, 0)], [Vector3(68, 2, 0.3), Vector3(0, 1, -34)]]:
		c.caixa(l[0], l[1], Texturas.material("tijolo", 0.5))
	_arvores(10, 31.0, 24.0)

func _mata() -> void:
	_arvores(46, 33.0)
	for k in 90:
		_objeto("arbusto" if k % 3 == 0 else "capim", Vector3(s.randf_range(-33, 33), 0, s.randf_range(-33, 33)), s.randf() * TAU, s.randf_range(1.8, 3.4))
