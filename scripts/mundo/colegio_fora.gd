class_name ColegioFora
extends Node3D
## O campus por fora: chão, muro, caminhos, praça da cebola, prédios, quadra, árvores e colina.
## Medidas em metros a partir da origem do colégio: x leste, z sul. As proporções vêm das imagens
## de conceito em docs/conceito/.

const MURO := 7.9            ## z do muro da frente, onde fica o portão
const PRACA := Vector3(0, 0, -33.1)
const PRINCIPAL := -64.1     ## z da fachada do prédio principal
const PISO := 0.6            ## altura do piso do prédio principal
const ALTO := 12.3           ## altura das paredes da frente
const DORM := Vector3(-55, 0, -56.1)
const DORM_GIRO := 0.35
const SOLEIRA := AABB(Vector3(-56.45, -0.4, -58.0), Vector3(5.9, 0.4, 7.45))   ## chão na porta do dormitório, para a navegação
const LAB := Vector3(60, 0, -54.1)
const GINASIO := Vector3(-66, 0, -14)
const GINASIO_GIRO := 0.95
const QUADRA := Vector3(68, 0, -8)
const BRECHA := -27.0        ## x do pedaço caído do muro, por onde se pula
const RELOGIO := 23.6        ## altura do centro do mostrador

var colegio: Node3D
var area := Rect2()          ## o terreno, a partir da origem
var vidros: Array[StandardMaterial3D] = []   ## janelas, em quatro turmas que acendem em horas diferentes
var globos := StandardMaterial3D.new()
var luzes: Array = []        ## [luz, força à noite]
var ponteiros: Array = []    ## [das horas, dos minutos], um par por lado da torre
var cheio: Array = []        ## [Transform3D, Vector2]: o que ocupa o chão, para a navegação de fora desviar
var _mostrador: StandardMaterial3D
var _acaso := RandomNumberGenerator.new()
var _tj: StandardMaterial3D
var _pe: StandardMaterial3D
var _telha: StandardMaterial3D
var _ferro: StandardMaterial3D
var _verde: StandardMaterial3D

func montar() -> void:
	_acaso.seed = 67
	_tj = ColegioObra.tex("tijolo", 1.7)
	_pe = ColegioObra.tex("pedra", 3.0)
	_telha = ColegioObra.tex("ardosia", 2.6)
	_ferro = ColegioObra.liso(Color(0.10, 0.10, 0.115), false, 0.55)
	_verde = ColegioObra.liso(Color(0.10, 0.27, 0.19))
	globos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 4:
		var v: StandardMaterial3D = ColegioObra.figura("vidro").duplicate()
		v.albedo_color = Color(0.30, 0.37, 0.43)
		v.roughness = 0.25
		v.emission_enabled = true
		v.emission = Color(1.0, 0.74, 0.38)
		v.emission_texture = v.albedo_texture
		v.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		vidros.append(v)
	_chao()
	_muro()
	_praca()
	_principal()
	_dormitorio()
	_laboratorio()
	_ginasio()
	_quadra()
	_verdura()

func ocupa(p: Vector3, larg: float, prof: float, giro := 0.0) -> void:
	cheio.append([Transform3D(Basis(Vector3.UP, giro), Vector3(p.x, 0, p.z)).affine_inverse(), Vector2(larg, prof) / 2.0])

func vazio(x: float, z: float, folga: float) -> bool:
	for c in cheio:
		var q: Vector3 = c[0] * Vector3(x, 0, z)
		if absf(q.x) < c[1].x + folga and absf(q.z) < c[1].y + folga:
			return false
	return true

func _no(p: Vector3, giro := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = giro
	add_child(n)
	return n

func _luz(pai: Node3D, p: Vector3, forca: float, alcance: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = Color(1.0, 0.80, 0.52)
	l.omni_range = alcance
	l.light_energy = 0.0
	l.light_cull_mask = ColegioObra.RUA | ColegioObra.FORA
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 15.0
	pai.add_child(l)
	luzes.append([l, forca])

func letreiro(pai: Node3D, texto: String, p: Vector3, tam: float, giro := 0.0, cor := Color(0.93, 0.74, 0.34)) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 96
	l.pixel_size = tam / 96.0
	l.modulate = cor
	l.outline_modulate = Color(0.08, 0.06, 0.03)
	l.outline_size = 10
	l.position = p
	l.rotation.y = giro
	pai.add_child(l)

# ---------- chão ----------

func altura(x: float, z: float) -> float:
	## A colina do fundo. Volta ao chão antes das bordas do terreno.
	var s := smoothstep(-108.0, -134.0, z) * smoothstep(area.position.y + 0.5, area.position.y + 13.0, z)
	s *= smoothstep(area.position.x + 1.0, area.position.x + 24.0, x) * smoothstep(area.end.x - 1.0, area.end.x - 24.0, x)
	return s * (10.5 + 2.6 * sin(x * 0.055 + 1.0) + 1.6 * sin(x * 0.13 + z * 0.09))

func _chao() -> void:
	var gr := ColegioObra.tex("grama", 9.0)
	var y0 := -colegio.position.y
	var colunas := 8
	var frente := 4
	var fundo := -106.0
	for i in colunas:  # em pedaços, para cada um ter as suas luzes
		for j in frente:
			var o := ColegioObra.new()
			o.sombra = false
			var x0 := area.position.x + area.size.x * i / colunas
			var x1 := area.position.x + area.size.x * (i + 1) / colunas
			var z0 := lerpf(fundo, area.end.y, float(j) / frente)
			var z1 := lerpf(fundo, area.end.y, float(j + 1) / frente)
			o.quad(gr, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1))
			o.terminar(self)
	var chao := ColegioObra.new()
	var m := area.get_center()
	chao.colisor(Vector3(area.size.x, 1.0, area.size.y), Vector3(m.x, y0 - 0.5, m.y))
	chao.terminar(self)
	# a colina, lisa
	var passo := 4.0
	var nx := int(area.size.x / passo)
	var nz := int((fundo - area.position.y) / passo) + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in nz + 1:
		for i in nx + 1:
			var x := area.position.x + i * passo
			var z := maxf(area.position.y, fundo - j * passo)
			v.append(Vector3(x, altura(x, z) + y0, z))
			n.append(Vector3(altura(x - 1.0, z) - altura(x + 1.0, z), 2.0, altura(x, z - 1.0) - altura(x, z + 1.0)).normalized())
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			idx.append_array([a, a + nx + 1, a + nx + 2, a, a + nx + 2, a + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malha.surface_set_material(0, gr)
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.layers = ColegioObra.FORA
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = malha.create_trimesh_shape()
	corpo.add_child(forma)
	add_child(corpo)
	# caminhos
	var o := ColegioObra.new()
	o.sombra = false
	var ca := ColegioObra.tex("laje", 3.6)
	var y := 0.035
	o.faixa(Vector2(0, MURO + 0.5), Vector2(0, -21), 6.5, y, ca)
	o.faixa(Vector2(0, -44), Vector2(0, PRINCIPAL + 6.4), 6.5, y, ca)
	o.faixa(Vector2(-13, PRACA.z), Vector2(-45.6, PRACA.z), 3.2, y - 0.004, ca)
	o.faixa(Vector2(-44, PRACA.z), Vector2(-54.2, -53.6), 3.2, y - 0.008, ca)
	o.faixa(Vector2(-44, PRACA.z + 0.6), Vector2(-61.5, -16.5), 3.2, y - 0.012, ca)
	o.faixa(Vector2(13, PRACA.z), Vector2(47.6, PRACA.z), 3.2, y - 0.004, ca)
	o.faixa(Vector2(46, PRACA.z), Vector2(58.8, -52.2), 3.2, y - 0.008, ca)
	o.faixa(Vector2(46, PRACA.z + 0.6), Vector2(60, -17.5), 3.2, y - 0.012, ca)
	for s in [-1.0, 1.0]:
		o.faixa(Vector2(s * 31.5, PRACA.z), Vector2(s * 31.5, -104), 2.8, y - 0.014, ca)
	o.faixa(Vector2(-32.9, -103), Vector2(32.9, -103), 2.8, y - 0.018, ca)
	o.disco(Vector2(15, 13), PRACA + Vector3(0, y + 0.004, 0), ca)
	o.disco(Vector2(9, 7.5), PRACA + Vector3(0, y + 0.03, 0), gr)
	o.terminar(self)

# ---------- muro e portão ----------

func _muro() -> void:
	var o := ColegioObra.new()
	var barra := ColegioObra.new()
	var barras: Array[Transform3D] = []
	var lado := func(a: Vector2, b: Vector2) -> void:
		## Um trecho reto, com pilar a cada três metros.
		var d := b - a
		var comp := d.length()
		var k := maxi(1, roundi(comp / 3.2))
		o.em(Vector3(a.x, 0, a.y), -d.angle())
		o.caixa(Vector3(comp, 1.5, 0.45), Vector3(comp / 2, 0.75, 0), _tj, false)
		o.caixa(Vector3(comp, 0.16, 0.6), Vector3(comp / 2, 1.56, 0), _pe, false)
		o.caixa(Vector3(comp, 0.05, 0.05), Vector3(comp / 2, 2.28, 0), _ferro, false)
		o.colisor(Vector3(comp, 3.4, 0.5), Vector3(comp / 2, 1.7, 0))
		for i in k + 1:
			o.caixa(Vector3(0.6, 2.6, 0.7), Vector3(comp * i / k, 1.3, 0), _tj, false)
			o.caixa(Vector3(0.82, 0.2, 0.92), Vector3(comp * i / k, 2.68, 0), _pe, false)
		var n := int(comp / 0.42)
		for i in n:
			barras.append(o.t * Transform3D(Basis.IDENTITY, Vector3((i + 0.5) * comp / n, 1.64, 0)))
	var x0 := area.position.x + 0.5
	var x1 := area.end.x - 0.5
	lado.call(Vector2(x0, MURO), Vector2(BRECHA - 1.9, MURO))
	lado.call(Vector2(BRECHA + 1.9, MURO), Vector2(-6.2, MURO))
	lado.call(Vector2(6.2, MURO), Vector2(x1, MURO))
	lado.call(Vector2(x0, area.position.y + 0.5), Vector2(x0, MURO))
	lado.call(Vector2(x1, area.position.y + 0.5), Vector2(x1, MURO))
	lado.call(Vector2(x0, area.position.y + 0.5), Vector2(x1, area.position.y + 0.5))
	o.em(Vector3.ZERO)
	# o pedaço que caiu: baixo o bastante para subir com um pulo
	o.caixa(Vector3(3.9, 1.12, 0.45), Vector3(BRECHA, 0.56, MURO), _tj)
	for q in [[-1.45, 0.34, 0.62], [-0.9, 0.14, 0.5], [1.3, 0.42, 0.7], [0.75, 0.12, 0.45]]:
		o.caixa(Vector3(q[2], q[1], 0.43), Vector3(BRECHA + q[0], 1.12 + q[1] / 2, MURO), _tj, false)
	for i in 16:
		o.em(Vector3(BRECHA + _acaso.randf_range(-1.9, 1.9), 0.05, MURO + _acaso.randf_range(-1.5, -0.4)), _acaso.randf() * TAU)
		o.caixa(Vector3(0.4, 0.13, 0.2), Vector3.ZERO, _tj, false)
	o.em(Vector3.ZERO)
	# pilares do portão e arco
	for s in [-1.0, 1.0]:
		o.caixa(Vector3(1.7, 5.4, 1.7), Vector3(s * 5.2, 2.7, MURO), _tj)
		o.caixa(Vector3(1.86, 0.7, 1.86), Vector3(s * 5.2, 0.35, MURO), _pe, false)
		o.caixa(Vector3(2.1, 0.4, 2.1), Vector3(s * 5.2, 5.5, MURO), _pe, false)
		o.torno([[0.12, 0.0], [0.34, 0.16], [0.42, 0.42], [0.30, 0.70], [0.0, 0.84]], Vector3(s * 5.2, 5.7, MURO), globos, 10)
		_luz(self, Vector3(s * 5.2, 6.0, MURO + 0.2), 2.2, 13.0)
	var n := 16
	for i in n:
		for f in [0, 1]:  # duas barras curvas
			var a := PI * i / n
			var b := PI * (i + 1) / n
			var h: float = 5.35 + f * 1.05
			o.tubo(Vector3(-4.4 * cos(a), h + 1.5 * sin(a), MURO), Vector3(-4.4 * cos(b), h + 1.5 * sin(b), MURO), 0.07, _ferro)
		if i % 2 == 0:
			var a := PI * i / n
			o.tubo(Vector3(-4.4 * cos(a), 5.35 + 1.5 * sin(a), MURO), Vector3(-4.4 * cos(a), 6.4 + 1.5 * sin(a), MURO), 0.035, _ferro)
	o.caixa(Vector3(7.0, 0.95, 0.1), Vector3(0, 5.75, MURO), _verde, false)
	o.caixa(Vector3(7.16, 1.1, 0.06), Vector3(0, 5.75, MURO), ColegioObra.liso(Color(0.62, 0.46, 0.20)), false)
	letreiro(self, "COLÉGIO MDK", Vector3(0, 5.76, MURO + 0.09), 0.92)
	letreiro(self, "COLÉGIO MDK", Vector3(0, 5.76, MURO - 0.09), 0.92, PI)
	o.terminar(self)
	barra.caixa(Vector3(0.035, 0.85, 0.035), Vector3(0, 0.42, 0), _ferro, false)
	barra.torno([[0.0, 0.82], [0.045, 0.87], [0.0, 1.02]], Vector3.ZERO, _ferro, 4)
	barra.sombra = false
	barra.repetir(self, barras, 130.0)

# ---------- praça ----------

func _praca() -> void:
	var o := ColegioObra.new()
	var bz := ColegioObra.liso(Color(0.66, 0.46, 0.22), false, 0.32)
	o.torno([[2.7, 0.0], [2.7, 0.55], [2.5, 0.65], [1.25, 0.65], [1.1, 0.8], [0.95, 2.15], [1.2, 2.3], [1.2, 2.45], [0.0, 2.45]], PRACA, _pe, 20)
	o.torno([[0.30, 0.0], [0.75, 0.14], [1.18, 0.55], [1.28, 1.0], [1.08, 1.5], [0.66, 1.95], [0.32, 2.35], [0.17, 2.9], [0.10, 3.5], [0.0, 3.75]], PRACA + Vector3(0, 2.42, 0), bz, 32, 0.07)
	for a in 5:  # as pontas do talo
		var g := TAU * a / 5.0
		o.tubo(PRACA + Vector3(0, 5.7, 0), PRACA + Vector3(cos(g) * 0.38, 6.75, sin(g) * 0.38), 0.05, bz)
	o.colisor(Vector3(4.6, 1.3, 4.6), PRACA)
	o.colisor(Vector3(2.4, 6.0, 2.4), PRACA + Vector3(0, 3, 0))
	ocupa(PRACA, 6, 6)
	letreiro(self, "A CEBOLA\nTEM CAMADAS", PRACA + Vector3(0, 1.45, 1.13), 0.2)
	# bancos em volta
	var ripa := ColegioObra.tex("madeira", 1.2)
	for a in [35, 64, 116, 145, 215, 244, 296, 325]:  # nenhum em cima dos caminhos
		var g := deg_to_rad(a)
		var p := PRACA + Vector3(12.2 * cos(g), 0, 10.4 * sin(g))
		o.em(p, atan2(PRACA.x - p.x, PRACA.z - p.z))
		for k in 3:
			o.caixa(Vector3(2.2, 0.06, 0.15), Vector3(0, 0.48, -0.18 + k * 0.18), ripa, false)
			o.caixa(Vector3(2.2, 0.13, 0.05), Vector3(0, 0.62 + k * 0.17, -0.31), ripa, false)
		for s in [-0.9, 0.9]:
			o.caixa(Vector3(0.09, 0.48, 0.55), Vector3(s, 0.24, 0), _ferro, false)
			o.caixa(Vector3(0.09, 0.62, 0.07), Vector3(s, 0.75, -0.35), _ferro, false)
		o.colisor(Vector3(2.2, 0.5, 0.55), Vector3(0, 0.25, 0))
		o.colisor(Vector3(2.2, 0.6, 0.1), Vector3(0, 0.75, -0.34))
		ocupa(p, 2.4, 1.2, atan2(PRACA.x - p.x, PRACA.z - p.z))
	o.em(Vector3.ZERO)
	# postes de lampião
	for p in [Vector3(-4.6, 0, -4), Vector3(4.6, 0, -16), Vector3(-15.8, 0, -36.6), Vector3(15.8, 0, -29.6), Vector3(-4.8, 0, -49), Vector3(4.8, 0, -49), Vector3(-42, 0, -30.6), Vector3(44, 0, -35.6)]:
		o.torno([[0.2, 0.0], [0.2, 0.16], [0.09, 0.4], [0.06, 1.2], [0.05, 3.2], [0.13, 3.3]], p, _ferro, 8)
		o.torno([[0.1, 0.0], [0.2, 0.12], [0.24, 0.32], [0.17, 0.52], [0.0, 0.62]], p + Vector3(0, 3.3, 0), globos, 8)
		o.colisor(Vector3(0.25, 3.4, 0.25), p + Vector3(0, 1.7, 0))
		ocupa(p, 0.4, 0.4)
		_luz(self, p + Vector3(0, 3.75, 0), 2.0, 11.0)
	o.terminar(self)

# ---------- prédios ----------

func janela(o: ColegioObra, p: Vector3, n: Vector3, w := 1.5, h := 2.2) -> void:
	## Moldura de pedra, vidro e peitoril na parede virada para n.
	o.face(p + n * 0.05, n, w + 0.3, h + 0.3, _pe)
	o.imagem(vidros[_acaso.randi() % 4], p + n * 0.07, n, w, h)
	o.caixa(Vector3(w + 0.5, 0.12, 0.34) if absf(n.z) > 0.5 else Vector3(0.34, 0.12, w + 0.5), p + n * 0.12 - Vector3(0, h / 2 + 0.18, 0), _pe, false)

func _cinta(o: ColegioObra, x0: float, x1: float, z0: float, z1: float, y: float, alto: float, sai: float, corta := 0.0, corta_atras := 0.0) -> void:
	## Faixa de pedra em volta do prédio. corta abre um vão no meio da frente, e corta_atras, no fundo.
	var e := sai + 0.25
	if corta >= x1:
		pass  # encostado noutro prédio: sem frente
	elif corta > 0.0:
		o.entre(Vector3(x0 - sai, y, z1 - 0.25), Vector3(-corta, y + alto, z1 + sai), _pe)
		o.entre(Vector3(corta, y, z1 - 0.25), Vector3(x1 + sai, y + alto, z1 + sai), _pe)
	else:
		o.entre(Vector3(x0 - sai, y, z1 - 0.25), Vector3(x1 + sai, y + alto, z1 + sai), _pe)
	if corta_atras > 0.0:
		o.entre(Vector3(x0 - sai, y, z0 - sai), Vector3(-corta_atras, y + alto, z0 - sai + e), _pe)
		o.entre(Vector3(corta_atras, y, z0 - sai), Vector3(x1 + sai, y + alto, z0 - sai + e), _pe)
	else:
		o.entre(Vector3(x0 - sai, y, z0 - sai), Vector3(x1 + sai, y + alto, z0 - sai + e), _pe)
	o.entre(Vector3(x0 - sai, y, z0), Vector3(x0 - sai + e, y + alto, z1), _pe)
	o.entre(Vector3(x1 + sai - e, y, z0), Vector3(x1 + sai, y + alto, z1), _pe)

func _paredes(o: ColegioObra, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat: Material, lados := "nslo") -> void:
	## Só as faces de fora.
	var m := Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	if "s" in lados:
		o.face(Vector3(m.x, m.y, z1), Vector3.BACK, x1 - x0, y1 - y0, mat)
	if "n" in lados:
		o.face(Vector3(m.x, m.y, z0), Vector3.FORWARD, x1 - x0, y1 - y0, mat)
	if "l" in lados:
		o.face(Vector3(x1, m.y, m.z), Vector3.RIGHT, z1 - z0, y1 - y0, mat)
	if "o" in lados:
		o.face(Vector3(x0, m.y, m.z), Vector3.LEFT, z1 - z0, y1 - y0, mat)

func _telhado(o: ColegioObra, x0: float, x1: float, z0: float, z1: float, y: float, h: float, ao_norte := false) -> void:
	## Duas águas, com beiral. A cumeeira corre de leste a oeste, ou de norte a sul.
	var b := 0.6
	var e := 0.16
	if ao_norte:
		var m := (x0 + x1) / 2
		for s in [-1.0, 1.0]:
			var x := x0 - b if s < 0.0 else x1 + b
			var p := [Vector3(x, y, z0 - b), Vector3(m, y + h, z0 - b), Vector3(m, y + h, z1 + b), Vector3(x, y, z1 + b)]
			if s > 0.0:
				p.reverse()
			o.quad(_telha, p[0], p[1], p[2], p[3])
			o.quad(_pe, p[3] - Vector3(0, e, 0), p[2] - Vector3(0, e, 0), p[1] - Vector3(0, e, 0), p[0] - Vector3(0, e, 0))
		o.quad(_tj, Vector3(x1, y, z0), Vector3(m, y + h, z0), Vector3(m, y + h, z0), Vector3(x0, y, z0))
		o.colisor(Vector3((x1 - x0) * 0.7, h * 0.5, z1 - z0), Vector3(m, y + h * 0.25, (z0 + z1) / 2))
		return
	var m := (z0 + z1) / 2
	o.quad(_telha, Vector3(x0 - b, y, z1 + b), Vector3(x0 - b, y + h, m), Vector3(x1 + b, y + h, m), Vector3(x1 + b, y, z1 + b))
	o.quad(_telha, Vector3(x1 + b, y, z0 - b), Vector3(x1 + b, y + h, m), Vector3(x0 - b, y + h, m), Vector3(x0 - b, y, z0 - b))
	o.quad(_pe, Vector3(x1 + b, y - e, z1 + b), Vector3(x1 + b, y + h - e, m), Vector3(x0 - b, y + h - e, m), Vector3(x0 - b, y - e, z1 + b))
	o.quad(_pe, Vector3(x0 - b, y - e, z0 - b), Vector3(x0 - b, y + h - e, m), Vector3(x1 + b, y + h - e, m), Vector3(x1 + b, y - e, z0 - b))
	o.face(Vector3((x0 + x1) / 2, y - e / 2, z1 + b), Vector3.BACK, x1 - x0 + b * 2, e, _pe)
	o.quad(_tj, Vector3(x0, y, z0), Vector3(x0, y + h, m), Vector3(x0, y + h, m), Vector3(x0, y, z1))
	o.quad(_tj, Vector3(x1, y, z1), Vector3(x1, y + h, m), Vector3(x1, y + h, m), Vector3(x1, y, z0))
	for x in [x0 - b, x1 + b]:  # a beirada do beiral
		var n := -1.0 if x < 0.0 else 1.0
		for s in [-1.0, 1.0]:
			var a := Vector3(x, y, m + s * ((z1 - z0) / 2 + b))
			var c := Vector3(x, y + h, m)
			var p := [a - Vector3(0, e, 0), a, c, c - Vector3(0, e, 0)]
			if s * n < 0.0:
				p.reverse()
			o.quad(_pe, p[0], p[1], p[2], p[3])
	o.colisor(Vector3(x1 - x0, h * 0.5, (z1 - z0) * 0.7), Vector3((x0 + x1) / 2, y + h * 0.25, m))

func _principal() -> void:
	var p := _no(Vector3(0, 0, PRINCIPAL))
	var o := ColegioObra.new()
	# a barra da frente, três andares; a porta fica na parte que avança
	_paredes(o, -27, 27, -13, 0, 0, ALTO, _tj, "lo")
	_paredes(o, -27, -14, -13, 0, 0, ALTO, _tj, "n")
	_paredes(o, 14, 27, -13, 0, 0, ALTO, _tj, "n")
	_paredes(o, -14, 14, -13, 0, 9.4, ALTO, _tj, "n")
	_paredes(o, -27, -5, -13, 0, 0, ALTO, _tj, "s")
	_paredes(o, 5, 27, -13, 0, 0, ALTO, _tj, "s")
	_cinta(o, -27, 27, -13, 0, 0, 0.8, 0.15, 5.0, 14.0)
	for a in [1, 2]:
		_cinta(o, -27, 27, -13, 0, a * 3.9 + 0.65, 0.22, 0.09, 5.0, 14.0)
	_cinta(o, -27, 27, -13, 0, ALTO - 0.35, 0.4, 0.28, 5.0)
	for a in 3:
		var y := 2.7 + a * 3.9
		for i in 7:
			for s in [-1.0, 1.0]:
				janela(o, Vector3(s * (6.7 + i * 3.1), y, 0), Vector3.BACK)
				if i > 2 or a == 2:
					janela(o, Vector3(s * (6.7 + i * 3.1), y, -13), Vector3.FORWARD)
		for z in [-3.3, -6.5, -9.7]:
			for s in [-1.0, 1.0]:
				janela(o, Vector3(s * 27, y, z), Vector3(s, 0, 0))
	_telhado(o, -27, 27, -13, 0, ALTO, 5.2)
	# o bloco de trás, dois andares
	_paredes(o, -14, 14, -36, -13, 0, 9.6, _tj, "nlo")
	_cinta(o, -14, 14, -36, -13.0, 0, 0.8, 0.15, 14.0)
	_cinta(o, -14, 14, -36, -13.0, 4.55, 0.22, 0.09, 14.0)
	_cinta(o, -14, 14, -36, -13.0, 9.3, 0.35, 0.25, 14.0)
	for a in 2:
		var y := 2.7 + a * 3.9
		for x in [-11.0, -7.0, -2.4, 2.4, 7.0, 11.0]:
			janela(o, Vector3(x, y, -36), Vector3.FORWARD)
		for z in [-16.0, -20.0, -24.2, -28.0, -32.4]:
			for s in [-1.0, 1.0]:
				janela(o, Vector3(s * 14, y, z), Vector3(s, 0, 0))
	_telhado(o, -14, 14, -36, -7, 9.6, 5.0, true)
	# a parte que avança, com frontão
	_paredes(o, -5, 5, 0, 2, 4.7, 14.6, _tj, "slo")
	_paredes(o, -5, 5, -4, 0, ALTO, 14.6, _tj, "lo")
	for s in [-1.0, 1.0]:
		o.entre(Vector3(s * 5, 0, 2), Vector3(s * 1.75, 4.7, 1.74), _tj, false)
		o.entre(Vector3(s * 5, 0, 1.74), Vector3(s * 4.74, 4.7, 0), _tj, false)
		o.entre(Vector3(s * 5.12, 0, 2.12), Vector3(s * 1.9, 0.9, 1.75), _pe, false)
	o.entre(Vector3(-1.75, 4.0, 2), Vector3(1.75, 4.7, 1.74), _tj, false)
	for a in [1, 2]:
		o.entre(Vector3(-5.1, a * 3.9 + 0.65, 1.75), Vector3(5.1, a * 3.9 + 0.87, 2.09), _pe, false)
		for s in [-1.0, 1.0]:
			o.entre(Vector3(s * 4.75, a * 3.9 + 0.65, 0.0), Vector3(s * 5.1, a * 3.9 + 0.87, 1.75), _pe, false)
		for x in [-3.0, 0.0, 3.0]:
			janela(o, Vector3(x, 2.75 + a * 3.9, 2), Vector3.BACK, 1.45, 2.2)
	o.entre(Vector3(-5.3, 14.35, -4), Vector3(5.3, 14.8, 2.3), _pe, false)
	o.quad(_pe, Vector3(-5.4, 14.8, 2.2), Vector3(0, 17.9, 2.2), Vector3(0, 17.9, 2.2), Vector3(5.4, 14.8, 2.2))
	for s in [-1.0, 1.0]:
		var q := [Vector3(s * 5.7, 14.7, 2.5), Vector3(s * 5.7, 14.7, -4), Vector3(0, 18.05, -4), Vector3(0, 18.05, 2.5)]
		if s > 0.0:
			q.reverse()
		o.quad(_telha, q[0], q[1], q[2], q[3])
	o.torno([[0.0, -0.06], [0.75, -0.06], [0.75, 0.0], [0.6, 0.05], [0.0, 0.05]], Vector3(0, 15.9, 2.2), _pe, 16)
	# moldura da porta, escadinha e pórtico
	for s in [-1.0, 1.0]:
		o.entre(Vector3(s * 1.95, PISO, 2.14), Vector3(s * 1.4, 3.95, 1.66), _pe, false)
	o.entre(Vector3(-2.1, 3.8, 2.2), Vector3(2.1, 4.25, 1.66), _pe, false)
	o.entre(Vector3(-5.6, 0, 6.3), Vector3(5.6, PISO, 2.0), ColegioObra.tex("laje", 3.6), false)
	for i in 4:
		o.entre(Vector3(-5.6 - i * 0.28, 0, 6.3 + i * 0.42), Vector3(5.6 + i * 0.28, PISO - i * 0.15 - 0.15, 6.3 + (i + 1) * 0.42), _pe, false)
	for x in [-4.4, -2.6, 2.6, 4.4]:
		o.torno([[0.44, 0.0], [0.44, 0.18], [0.35, 0.26], [0.33, 2.4], [0.29, 4.1], [0.42, 4.25], [0.42, 4.4]], Vector3(x, PISO, 5.0), _pe, 14)
		o.colisor(Vector3(0.6, 4.4, 0.6), Vector3(x, PISO + 2.2, 5.0))
	o.entre(Vector3(-5.6, 5.0, 6.0), Vector3(5.6, 5.65, 1.9), _pe)
	o.entre(Vector3(-5.35, 5.08, 6.1), Vector3(5.35, 5.57, 6.0), _verde, false)
	letreiro(p, "COLÉGIO MDK", Vector3(0, 5.33, 6.13), 0.5)
	_luz(p, Vector3(0, 4.6, 3.6), 1.8, 9.0)
	o.torno([[0.22, -0.3], [0.26, -0.12], [0.12, 0.0]], Vector3(0, 5.0, 3.6), globos, 10)
	_torre(o, p)
	# chaminés e janelinhas do telhado
	for x in [-20.0, -11.0, 11.0, 20.0]:
		o.caixa(Vector3(1.3, 4.0, 1.3), Vector3(x, ALTO + 4.2, -8.6), _tj, false)
		o.caixa(Vector3(1.6, 0.3, 1.6), Vector3(x, ALTO + 6.2, -8.6), _pe, false)
	for x in [-20.5, -13.5, 13.5, 20.5]:
		var y := ALTO + 0.55
		_paredes(o, x - 1.0, x + 1.0, -4.2, -1.2, y, y + 1.9, _tj, "slo")
		janela(o, Vector3(x, y + 1.0, -1.2), Vector3.BACK, 1.1, 1.2)
		for s in [-1.0, 1.0]:
			var q := [Vector3(x + s * 1.3, y + 1.8, -0.9), Vector3(x + s * 1.3, y + 1.8, -5.6), Vector3(x, y + 3.2, -5.6), Vector3(x, y + 3.2, -0.9)]
			if s > 0.0:
				q.reverse()
			o.quad(_telha, q[0], q[1], q[2], q[3])
		o.quad(_tj, Vector3(x - 1.1, y + 1.9, -1.15), Vector3(x, y + 3.1, -1.15), Vector3(x, y + 3.1, -1.15), Vector3(x + 1.1, y + 1.9, -1.15))
	# o que é parede cheia; os cômodos trazem as próprias paredes
	for s in [-1.0, 1.0]:
		o.barreira(Vector3(s * 27, 4.75, 0), Vector3(s * 9.35, ALTO, -13))
		o.barreira(Vector3(s * 14, 0, -13), Vector3(s * 9.35, 9.6, -22.3))
	o.barreira(Vector3(-9.35, 9.1, 0), Vector3(9.35, ALTO, -22.3))
	o.barreira(Vector3(-5, 4.75, 2), Vector3(5, 14.6, 0))
	o.barreira(Vector3(-14, 9.1, -22.3), Vector3(14, 9.6, -36))
	o.barreira(Vector3(-14, 4.75, -32.2), Vector3(14, 9.1, -36))
	o.terminar(p)
	ocupa(Vector3(0, 0, PRINCIPAL - 6.5), 54, 13)
	ocupa(Vector3(0, 0, PRINCIPAL - 24), 28, 24)
	ocupa(Vector3(0, 0, PRINCIPAL + 5.85), 16.6, 11.7)

func _torre(o: ColegioObra, p: Node3D) -> void:
	var z := -5.0
	_paredes(o, -2.6, 2.6, z - 2.6, z + 2.6, ALTO, 26.2, _tj)
	o.caixa(Vector3(5.6, 0.35, 5.6), Vector3(0, 20.4, z), _pe, false)
	o.caixa(Vector3(5.9, 0.5, 5.9), Vector3(0, 26.3, z), _pe, false)
	_paredes(o, -2.3, 2.3, z - 2.3, z + 2.3, 26.5, 29.6, _pe)
	o.caixa(Vector3(5.2, 0.3, 5.2), Vector3(0, 29.6, z), _pe, false)
	o.colisor(Vector3(5.2, 18.0, 5.2), Vector3(0, ALTO + 9.0, z))
	var cobre := ColegioObra.tex("metal", 2.0, Color(0.62, 0.98, 0.84))
	var ponta := Vector3(0, 36.0, z)
	for a in 4:
		var g := a * PI / 2
		var q := Basis(Vector3.UP, g)
		o.quad(cobre, Vector3(0, 0, z) + q * Vector3(-2.9, 29.7, 2.9), ponta, ponta, Vector3(0, 0, z) + q * Vector3(2.9, 29.7, 2.9))
	o.torno([[0.0, -0.2], [0.22, 0.05], [0.0, 0.9]], ponta, ColegioObra.liso(Color(0.62, 0.46, 0.20)), 8)
	var escuro := ColegioObra.liso(Color(0.03, 0.03, 0.035))
	_mostrador = ColegioObra.figura("relogio", false, true).duplicate()
	_mostrador.emission_enabled = true
	_mostrador.emission = Color(1.0, 0.86, 0.60)
	_mostrador.emission_texture = _mostrador.albedo_texture
	_mostrador.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	for a in 4:
		var face := Node3D.new()
		face.position = Vector3(0, RELOGIO, z)
		face.rotation.y = a * PI / 2
		p.add_child(face)
		var f := ColegioObra.new()
		f.sombra = false
		f.imagem(_mostrador, Vector3(0, 0, 2.66), Vector3.BACK, 3.6, 3.6)
		for x in [-0.95, 0.95]:  # o vão do sino
			f.face(Vector3(x, 4.5, 2.33), Vector3.BACK, 1.3, 2.2, escuro)
		f.terminar(face)
		var par := []
		for q in [[0.95, 0.16, 2.74], [1.42, 0.10, 2.78]]:
			var h := ColegioObra.new()
			h.sombra = false
			h.caixa(Vector3(q[1], q[0] + 0.25, 0.03), Vector3(0, q[0] / 2 - 0.12, 0), escuro, false)
			var pino := Node3D.new()
			pino.position.z = q[2]
			h.terminar(pino)
			face.add_child(pino)
			par.append(pino)
		ponteiros.append(par)

func _bloco(p: Vector3, giro: float, larg: float, prof: float, nome: String, porta: bool) -> Array:
	## Prédio menor de dois andares. Devolve o nó e a obra ainda aberta.
	var n := _no(p, giro)
	var o := ColegioObra.new()
	var x := larg / 2
	_paredes(o, -x, x, -prof, 0, 0, 8.0, _tj, "nlo")
	for s in [-1.0, 1.0]:
		_paredes(o, minf(s * x, s * 1.3), maxf(s * x, s * 1.3), -prof, 0, 0, 3.4, _tj, "s")
	_paredes(o, -x, x, -prof, 0, 3.4, 8.0, _tj, "s")
	_cinta(o, -x, x, -prof, 0, 0, 0.62, 0.15, 1.3)
	_cinta(o, -x, x, -prof, 0, 4.0, 0.2, 0.09)
	_cinta(o, -x, x, -prof, 0, 7.7, 0.35, 0.25)
	var k := int((larg - 1.0) / 3.2)
	for a in 2:
		for i in k:
			var xx := (i - (k - 1) / 2.0) * 3.2
			if a == 1 or absf(xx) > 2.2:
				janela(o, Vector3(xx, 2.15 + a * 3.8, 0), Vector3.BACK)
			janela(o, Vector3(xx, 2.15 + a * 3.8, -prof), Vector3.FORWARD)
		for z in [-prof * 0.28, -prof * 0.72]:
			for s in [-1.0, 1.0]:
				janela(o, Vector3(s * x, 2.15 + a * 3.8, z), Vector3(s, 0, 0))
	_telhado(o, -x, x, -prof, 0, 8.0, 4.0)
	for s in [-1.0, 1.0]:  # portada
		o.entre(Vector3(s * 1.5, 0, 0.16), Vector3(s * 1.05, 3.2, -0.3), _pe, false)
	o.entre(Vector3(-1.7, 3.1, 0.22), Vector3(1.7, 3.45, -0.3), _pe, false)
	o.entre(Vector3(-2.2, 3.46, 1.5), Vector3(2.2, 3.62, 0), _telha, false)
	o.caixa(Vector3(nome.length() * 0.46 + 0.9, 0.8, 0.12), Vector3(0, 4.35, 0.12), _verde, false)
	letreiro(n, nome, Vector3(0, 4.35, 0.2), 0.52)
	o.torno([[0.0, -0.16], [0.16, -0.05], [0.12, 0.06]], Vector3(0, 3.36, 0.9), globos, 8)
	_luz(n, Vector3(0, 3.0, 1.1), 1.4, 7.0)
	if not porta:
		o.barreira(Vector3(-x, 0, 0), Vector3(x, 8, -prof))
	else:
		o.barreira(Vector3(-x, 3.95, 0), Vector3(x, 8, -prof))
	ocupa(n.transform * Vector3(0, 0, -prof / 2), larg + 0.8, prof + 0.8, giro)
	return [n, o]

func _dormitorio() -> void:
	var b := _bloco(DORM, DORM_GIRO, 25.0, 11.0, "DORMITÓRIO", true)
	b[1].terminar(b[0])
	ocupa(SOLEIRA.get_center(), SOLEIRA.size.x, SOLEIRA.size.z - 3.0)

func _laboratorio() -> void:
	## Este fica fechado: tábuas na porta e aviso.
	var b := _bloco(LAB, -DORM_GIRO, 24.0, 11.0, "LABORATÓRIO", false)
	var o: ColegioObra = b[1]
	var tabua := ColegioObra.tex("madeira", 1.4)
	o.entre(Vector3(-1.05, 0, 0.02), Vector3(1.05, 3.1, -0.1), ColegioObra.tex("lambri", 1.6), false)
	for k in 3:
		o.em(Vector3(0, 0.8 + k * 0.75, 0.1))
		o.t.basis = Basis(Vector3.BACK, [0.12, -0.16, 0.08][k])
		o.caixa(Vector3(2.7, 0.24, 0.05), Vector3.ZERO, tabua, false)
	o.em(Vector3.ZERO)
	letreiro(b[0], "INTERDITADO\npela última vez", Vector3(0, 2.05, 0.16), 0.22, 0.0, Color(0.92, 0.90, 0.80))
	o.terminar(b[0])

func _ginasio() -> void:
	var p := _no(GINASIO, GINASIO_GIRO)
	var o := ColegioObra.new()
	_paredes(o, -15, 15, -20, 0, 0, 6.2, _tj)
	_cinta(o, -15, 15, -20, 0, 0, 0.7, 0.15)
	_cinta(o, -15, 15, -20, 0, 5.9, 0.35, 0.22)
	var zinco := ColegioObra.tex("metal", 3.0, Color.WHITE, false, 0.5)
	var arco := func(k: int, x: float) -> Vector3: return Vector3(x, 6.2 + 4.6 * sin(PI * k / 12.0), -10 + 10.6 * cos(PI * k / 12.0))
	for k in 12:
		o.quad(zinco, arco.call(k, -15.4), arco.call(k + 1, -15.4), arco.call(k + 1, 15.4), arco.call(k, 15.4))
		for s in [-1.0, 1.0]:
			var a: Vector3 = arco.call(k, s * 15.05)
			var b: Vector3 = arco.call(k + 1, s * 15.05)
			var m := Vector3(s * 15.05, 6.2, -10)
			if s > 0.0:
				o.quad(_tj, m, a, b, b)
			else:
				o.quad(_tj, m, b, a, a)
	for i in 8:
		if i != 3 and i != 4:
			o.imagem(vidros[i % 4], Vector3(-12.4 + i * 3.55, 4.5, 0.06), Vector3.BACK, 2.4, 1.3, Rect2(0, 0, 1, 0.3))
			o.imagem(vidros[(i + 1) % 4], Vector3(-12.4 + i * 3.55, 4.5, -20.06), Vector3.FORWARD, 2.4, 1.3, Rect2(0, 0, 1, 0.3))
	var pt := ColegioObra.tex("lambri", 1.6)
	o.entre(Vector3(-2.2, 0, 0.1), Vector3(2.2, 3.4, -0.1), _pe, false)
	for s in [-1.0, 1.0]:
		o.entre(Vector3(s * 0.03, 0, 0.16), Vector3(s * 1.95, 3.15, -0.1), pt, false)
	o.caixa(Vector3(8.0, 1.05, 0.14), Vector3(0, 4.45, 0.12), _verde, false)
	letreiro(p, "GINÁSIO", Vector3(0, 4.45, 0.21), 0.75)
	o.barreira(Vector3(-15, 0, 0), Vector3(15, 6.2, -20))
	o.barreira(Vector3(-15, 6.2, -3), Vector3(15, 10.5, -17))
	o.terminar(p)
	ocupa(p.transform * Vector3(0, 0, -10), 31, 21, GINASIO_GIRO)

func _quadra() -> void:
	var o := ColegioObra.new()
	o.sombra = false
	var chao := func(w: float, d: float, y: float, m: Material) -> void:
		o.quad(m, QUADRA + Vector3(-w, y, -d), QUADRA + Vector3(w, y, -d), QUADRA + Vector3(w, y, d), QUADRA + Vector3(-w, y, d))
	chao.call(15.0, 9.0, 0.03, ColegioObra.tex("teto", 5.0, Color(0.78, 0.40, 0.29)))
	chao.call(12.5, 7.0, 0.045, ColegioObra.tex("teto", 5.0, Color(0.30, 0.55, 0.62)))
	var l := ColegioObra.liso(Color(0.92, 0.91, 0.86))
	for x in [-12.5, 0.0, 12.5]:
		o.entre(QUADRA + Vector3(x - 0.06, 0.04, -7), QUADRA + Vector3(x + 0.06, 0.06, 7), l)
	for z in [-7.0, 7.0]:
		o.entre(QUADRA + Vector3(-12.5, 0.04, z - 0.06), QUADRA + Vector3(12.5, 0.06, z + 0.06), l)
	for k in 24:
		var a := TAU * k / 24
		var b := TAU * (k + 1) / 24
		o.faixa(Vector2(QUADRA.x + 2.0 * cos(a), QUADRA.z + 2.0 * sin(a)), Vector2(QUADRA.x + 2.0 * cos(b), QUADRA.z + 2.0 * sin(b)), 0.11, 0.055, l)
	o.terminar(self)
	o = ColegioObra.new()
	for s in [-1.0, 1.0]:
		var q := QUADRA + Vector3(s * 13.7, 0, 0)
		o.tubo(q, q + Vector3(0, 3.9, 0), 0.1, _ferro, 8)
		o.tubo(q + Vector3(0, 3.5, 0), q + Vector3(-s * 0.75, 3.6, 0), 0.06, _ferro)
		o.caixa(Vector3(0.06, 1.15, 1.9), q + Vector3(-s * 0.8, 3.65, 0), l, false)
		for k in 12:
			var a := TAU * k / 12
			var b := TAU * (k + 1) / 12
			var c := q + Vector3(-s * 1.15, 3.15, 0)
			o.tubo(c + Vector3(cos(a), 0, sin(a)) * 0.3, c + Vector3(cos(b), 0, sin(b)) * 0.3, 0.02, ColegioObra.liso(Color(0.85, 0.33, 0.12)), 4)
		o.colisor(Vector3(0.25, 3.9, 0.25), q + Vector3(0, 1.95, 0))
		ocupa(q, 0.5, 0.5)
	var arame := ColegioObra.liso(Color(0.42, 0.44, 0.44), false, 0.5)
	for s in [-1.0, 1.0]:
		var z: float = QUADRA.z + s * 10.2
		for k in 11:
			o.tubo(Vector3(QUADRA.x - 16 + k * 3.2, 0, z), Vector3(QUADRA.x - 16 + k * 3.2, 4, z), 0.05, arame)
		for y in [0.1, 1.4, 2.7, 4.0]:
			o.caixa(Vector3(32, 0.04, 0.04), Vector3(QUADRA.x, y, z), arame, false)
		for k in 64:  # malha do alambrado, só o desenho
			for d in [-1.0, 1.0]:
				var x := QUADRA.x - 16 + k * 0.5
				var x2 := clampf(x + d * 1.3, QUADRA.x - 16, QUADRA.x + 16)
				o.tubo(Vector3(x, 0.1, z), Vector3(x2, 0.1 + absf(x2 - x) * 3.0, z), 0.008, arame, 3)
		o.colisor(Vector3(32, 4, 0.1), Vector3(QUADRA.x, 2, z))
		ocupa(Vector3(QUADRA.x, 0, z), 32.4, 0.3)
	o.terminar(self, 170.0)

# ---------- árvores e folhas ----------

func _molde(semente: int) -> ColegioObra:
	## Árvore de um metro de altura: tronco, galhos e cachos de folha.
	var o := ColegioObra.new()
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var casca := ColegioObra.tex("casca", 0.12).duplicate()
	casca.vertex_color_use_as_albedo = false  # a cor de cada árvore é só para as folhas
	casca.set_meta("tronco", true)
	var folha: StandardMaterial3D = ColegioObra.figura("folhas", false, true)
	var torto := Vector3(r.randf_range(-0.04, 0.04), 0.42, r.randf_range(-0.04, 0.04))
	o.torno([[0.030, 0.0], [0.020, 0.05], [0.017, 0.22], [0.013, 0.42]], Vector3.ZERO, casca, 6)
	for k in 6:
		var a := TAU * k / 6.0 + r.randf() * 0.7
		var de := Vector3(0, r.randf_range(0.26, 0.42), 0)
		var ate := Vector3(cos(a) * r.randf_range(0.14, 0.24), r.randf_range(0.55, 0.80), sin(a) * r.randf_range(0.14, 0.24))
		o.tubo(de, ate, 0.006, casca, 4)
	o.tubo(Vector3(0, 0.40, 0), torto + Vector3(0, 0.45, 0), 0.008, casca, 4)
	var meio := Vector3(0, 0.66, 0)
	for k in 15:
		var a := TAU * k * 0.382
		var h := (k + 0.5) / 15.0 * 2.0 - 1.0
		var p := meio + Vector3(cos(a) * sqrt(1.0 - h * h) * 0.21, h * 0.24, sin(a) * sqrt(1.0 - h * h) * 0.21) * r.randf_range(0.65, 1.1)
		var n := Vector3(r.randf_range(-1, 1), r.randf_range(-0.35, 0.8), r.randf_range(-1, 1)).normalized()
		var cima := n.cross(Vector3(r.randf_range(-1, 1), 0.2, r.randf_range(-1, 1))).normalized()
		var tam := r.randf_range(0.26, 0.37)
		for s in [-1.0, 1.0]:
			o.imagem(folha, p, n * s, tam, tam, Rect2(0, 0, 1, 1), Color.WHITE, cima)
	# luz macia: a folha responde como se a copa fosse uma bola
	for mat in o._figuras:
		var g: Dictionary = o._figuras[mat]
		for i in g.v.size():
			g.n[i] = ((g.v[i] - meio) * Vector3(1, 0.8, 1) + Vector3(0, 0.12, 0)).normalized()
	return o

func _verdura() -> void:
	var cores := [Color(0.62, 0.28, 0.09), Color(0.66, 0.40, 0.11), Color(0.52, 0.18, 0.08), Color(0.56, 0.44, 0.16), Color(0.36, 0.35, 0.14)]
	var perto: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var mata: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var tronco := ColegioObra.new()
	var planta := func(x: float, z: float, h: float, lista: Array) -> void:
		lista[_acaso.randi() % 3].append(Transform3D(Basis(Vector3.UP, _acaso.randf() * TAU).scaled(Vector3(h * _acaso.randf_range(0.9, 1.15), h, h)), Vector3(x, altura(x, z) - 0.05, z)))
		tronco.colisor(Vector3(0.36, 3.0, 0.36), Vector3(x, altura(x, z) + 1.4, z))
		ocupa(Vector3(x, 0, z), 0.5, 0.5)
	for k in 4:
		for s in [-1.0, 1.0]:
			planta.call(s * 7.0, 3.6 - k * 7.0, _acaso.randf_range(7.0, 8.5), perto)
	for q in [[-20, -14], [-24, -48], [24, -50], [21, -13], [-34, -13], [33, -22], [-36, -46], [38, -44], [-17, 0.5], [20, 0.5], [-90, -40], [88, -36], [-34, 1.5], [36, 1.5], [-88, -70], [88, -72], [-34, -80], [36, -86], [-50, 1.0], [48, -20], [-22, -86], [24, -78], [-82, -92], [80, -96], [-52, -92], [56, -88]]:
		planta.call(q[0] + _acaso.randf_range(-1, 1), q[1] + _acaso.randf_range(-1, 1), _acaso.randf_range(8.0, 11.0), perto)
	var tenta := 0
	var n := 0
	while n < 330 and tenta < 2000:
		tenta += 1
		var x := _acaso.randf_range(area.position.x + 3.0, area.end.x - 3.0)
		var z := _acaso.randf_range(area.position.y + 3.0, -108.0)
		if vazio(x, z, 1.5):
			planta.call(x, z, _acaso.randf_range(8.0, 14.0), mata)
			n += 1
	tronco.terminar(self)
	for k in 3:
		_molde(k * 11 + 5).repetir(self, perto[k], 0.0, cores.slice(k) + cores.slice(0, k))
		var m := _molde(k * 7 + 40)
		m.sombra = false
		var palidas := []
		for c: Color in cores:
			palidas.append(c.lerp(Color(0.44, 0.38, 0.30), 0.5))
		m.repetir(self, mata[k], 0.0, palidas.slice(k) + palidas.slice(0, k))
	_folhas(cores)

func _folhas(cores: Array) -> void:
	## Folha caída, em pedaços que somem de longe.
	var mat := ColegioObra.liso(Color.WHITE)
	for i in 6:
		for j in 3:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			var idx := PackedInt32Array()
			for k in 170:
				var x := lerpf(-84, 84, (i + _acaso.randf()) / 6.0)
				var z := lerpf(-60, MURO - 1.0, (j + _acaso.randf()) / 3.0)
				if not vazio(x, z, 0.1) and absf(x) > 8.0:
					continue
				var a := _acaso.randf() * TAU
				var r := _acaso.randf_range(0.09, 0.17)
				var cor: Color = cores[_acaso.randi() % 5] * _acaso.randf_range(0.75, 1.1)
				var q := v.size()
				for b in 4:
					var g := a + b * PI / 2
					v.append(Vector3(x + cos(g) * r * (1.0 if b % 2 else 0.55), 0.075, z + sin(g) * r * (1.0 if b % 2 else 0.55)))
					n.append(Vector3.UP)
					c.append(cor)
				idx.append_array([q, q + 1, q + 2, q, q + 2, q + 3])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_COLOR] = c
			arr[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, mat)
			var no := MeshInstance3D.new()
			no.mesh = m
			no.layers = ColegioObra.FORA
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.visibility_range_end = 75.0
			add_child(no)

# ---------- o tempo passa ----------

func atualizar(hora: float, noite: float, apagao: bool) -> void:
	## Ponteiros, janelas e lampiões.
	for par in ponteiros:
		par[0].rotation.z = -fposmod(hora, 12.0) / 12.0 * TAU
		par[1].rotation.z = -fposmod(hora, 1.0) * TAU
	var k := 0.0 if apagao else noite
	globos.albedo_color = Color(0.72, 0.70, 0.62).lerp(Color(1.0, 0.86, 0.58), k)
	for l in luzes:
		l[0].light_energy = l[1] * k
		l[0].visible = k > 0.02
	_mostrador.emission_energy_multiplier = 0.15 + 0.75 * noite
	# cada turma de janelas dorme numa hora; de madrugada sobra uma, que falha
	var dorme := [20.5, 21.4, 22.0, 23.2]
	for i in 4:
		var acesa: float = k if hora > 12.0 and hora < dorme[i] else 0.0
		if i == 0 and hora > 5.2 and hora < 12.0:
			acesa = k
		vidros[i].emission_energy_multiplier = acesa * 1.1
