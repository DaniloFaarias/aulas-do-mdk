class_name DesenhoMapa
extends Node2D
## A cidade vista de cima, em vetor. O mapa e o radar usam a mesma malha pronta: a cada quadro só
## muda a posição, o giro e a escala deste nó. Aqui dentro, 1 unidade é 1 metro (x leste, y sul).

class Pecas:
	## Junta caixas e linhas para virar uma malha só, na ordem em que entraram.
	var lista: Array = []      ## [Transform2D, cor, medidas]

	func caixa(centro: Vector2, metade: Vector2, cor: Color, canto := 0.0, giro := 0.0, minimo := 0.0) -> void:
		canto = minf(canto, minf(metade.x, metade.y))
		lista.append([Transform2D(giro, centro), cor, Color(metade.x, metade.y, canto, minimo)])

	func linha(pontos: PackedVector2Array, largura: float, cor: Color, minimo := 0.0) -> void:
		## Qualquer polilinha, com pontas e curvas redondas. minimo: largura em pontos que ela nunca perde.
		for k in pontos.size() - 1:
			caixa((pontos[k] + pontos[k + 1]) / 2, Vector2(pontos[k].distance_to(pontos[k + 1]) / 2 + largura / 2, largura / 2), cor, largura / 2, (pontos[k + 1] - pontos[k]).angle(), minimo / 2)

	func malha() -> MultiMesh:
		var m := DesenhoMapa.nova_malha(lista.size())
		for k in lista.size():
			m.set_instance_transform_2d(k, lista[k][0])
			m.set_instance_color(k, lista[k][1])
			m.set_instance_custom_data(k, lista[k][2])
		return m

const GRAMA := Color8(150, 172, 112)
const MATA := Color8(138, 160, 102)
const PISO := Color8(196, 190, 174)
const TERRA := Color8(188, 168, 132)
const AGUA := Color8(74, 124, 150)
const SOMBRA := Color8(116, 112, 100)
const BORDA_RUA := Color8(92, 90, 86)
const BORDA_AVENIDA := Color8(74, 62, 44)
const RUA := Color8(244, 241, 232)
const RASTEIROS := [Color(0.7, 0.68, 0.6), Color(0.55, 0.30, 0.22), Color(0.78, 0.72, 0.60), Color(0.60, 0.48, 0.34), Color(0.26, 0.46, 0.52)]  ## caminho, quadra, praça, campo e o piso azul da quadra: sem sombra

var _pele := ShaderMaterial.new()
var _pele_fundo := ShaderMaterial.new()

static func nova_malha(quantas: int) -> MultiMesh:
	var quadro := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	quadro.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_2D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = quadro
	m.instance_count = quantas
	return m

func _init(malhas: Array = [], fundo: Mesh = null) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pele.shader = load("res://assets/interface/mapa.gdshader")
	_pele_fundo.shader = load("res://assets/interface/mapa_fundo.gdshader")
	if fundo:
		var f := MeshInstance2D.new()
		f.mesh = fundo
		f.material = _pele_fundo
		add_child(f)
	for m in malhas:
		var n := MultiMeshInstance2D.new()
		n.multimesh = m
		n.material = _pele
		add_child(n)

func apontar(centro: Vector2, em: Vector2, escala: float, giro := 0.0) -> void:
	## O ponto do mundo "centro" aparece em "em", com "escala" pontos por metro.
	transform = Transform2D(giro, Vector2.ONE * escala, 0.0, em - (centro * escala).rotated(giro))
	_pele.set_shader_parameter("ponto", 1.0 / escala)
	_pele.set_shader_parameter("pixel", 1.0 / (escala * maxf(0.1, get_viewport().get_final_transform().x.length())))

func recortar(centro: Vector2, raio: float) -> void:
	_pele.set_shader_parameter("circulo", Vector3(centro.x, centro.y, raio))
	_pele_fundo.set_shader_parameter("circulo", Vector3(centro.x, centro.y, raio))

# ---------- a cidade ----------

static func estrada(bordas: Pecas, miolos: Pecas, pontos: PackedVector2Array, largura: float, avenida := false) -> void:
	## Uma estrada com contorno. Serve para rua reta e para curva: é só dar os pontos.
	bordas.linha(pontos, largura + (4.5 if avenida else 2.5), BORDA_AVENIDA if avenida else BORDA_RUA, 6.5 if avenida else 4.5)
	miolos.linha(pontos, largura, Estilo.AMARELO if avenida else RUA, 4.0 if avenida else 2.5)

static func base(cid: Cidade) -> MultiMesh:
	## Chão, ruas e prédios. Chamado uma vez.
	var p := Pecas.new()
	if cid is CidadeNova:
		return _regiao(p, cid)
	var t := cid.tamanho()
	p.caixa(t / 2, Vector2.ONE * 3000.0, GRAMA)
	for k in 30:  # os morros do horizonte, no lugar em que a cidade os põe
		var a := TAU * k / 30
		p.caixa(t / 2 + Vector2(cos(a) * (t.x / 2 + 225), sin(a) * (t.y / 2 + 225)), Vector2.ONE * (60.0 + k * 37 % 40), MATA, 200.0)
	p.caixa(t / 2, t / 2 + Vector2.ONE * (Cidade.RUA + Cidade.CALCADA), PISO, 10.0)
	_colegio(p, cid)
	var casas := []
	for q in cid.plantas:
		var b: Rect2 = q[0]
		if b.size.x > t.x * 0.9 and b.size.y > t.y * 0.9:
			continue  # o asfalto da cidade inteira: as ruas saem logo abaixo
		if b.size.x > 70.0 and b.size.y > 70.0:
			p.caixa(b.get_center(), b.size / 2, _chao(q[1]), 5.0)
		else:
			casas.append(q)
	var bordas := Pecas.new()
	var miolos := Pecas.new()
	var avenidas := Pecas.new()
	for av in [false, true]:
		for r in ruas(cid):
			if r[1] == av:
				estrada(bordas, avenidas if av else miolos, r[0], 11.5 if av else 8.0, av)
	p.lista.append_array(bordas.lista + miolos.lista + avenidas.lista)
	_predios(p, casas)
	return p.malha()

static func fundo(cid: Cidade) -> ArrayMesh:
	## Mar, terra, lago e praça da região, em polígonos. A cidade em grade não precisa.
	if not cid is CidadeNova:
		return null
	var v := PackedVector2Array([Vector2(-9000, -9000), Vector2(9000, -9000), Vector2(9000, 9000), Vector2(-9000, 9000)])
	var c := PackedColorArray([AGUA, AGUA, AGUA, AGUA])
	var i := PackedInt32Array([0, 1, 2, 0, 2, 3])
	for f in (cid as CidadeNova).formas:
		if f[2] == "predio":
			continue
		var cor: Color = {"terra": GRAMA, "agua": AGUA, "parque": Color8(132, 170, 98), "praca": PISO}.get(f[2], f[1])
		var k := v.size()
		for x in Geometry2D.triangulate_polygon(f[0]):
			i.append(k + x)
		for q in f[0]:
			v.append(q)
			c.append(cor)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func _regiao(p: Pecas, cid: CidadeNova) -> MultiMesh:
	## Ruas curvas e prédios tortos por cima do fundo.
	var bordas := Pecas.new()
	var ruas_ := Pecas.new()
	var avenidas := Pecas.new()
	p.linha(_plano(Array(cid.regiao.trem.tessellate_even_length(4, 20.0))), 3.0, BORDA_RUA, 2.0)
	for t in cid.ruas.trechos:
		var av: bool = t.tipo in ["avenida", "rodovia"]
		estrada(bordas, avenidas if av else ruas_, _plano(Array(t.curva.tessellate_even_length(4, 14.0))), t.largura + (2.0 if av else 0.0), av)
	p.lista.append_array(bordas.lista + ruas_.lista + avenidas.lista)
	for q in cid.plantas:  # os prédios do colégio
		if cid.colegio.terreno.grow(-2.0).encloses(q[0]):
			p.caixa(q[0].get_center(), q[0].size / 2, q[1])
	for f in cid.formas:
		if f[2] == "predio" and f[0].size() == 4:
			var u: Vector2 = f[0][1] - f[0][0]
			var w: Vector2 = f[0][2] - f[0][1]
			var meio: Vector2 = (f[0][0] + f[0][2]) / 2
			p.caixa(meio + Vector2(1.2, 1.4), Vector2(u.length(), w.length()) / 2, SOMBRA, 0.0, u.angle())
			p.caixa(meio, Vector2(u.length(), w.length()) / 2, (f[1] as Color).lerp(PISO, 0.25), 0.0, u.angle())
	return p.malha()

static func ruas(cid: Cidade) -> Array:
	## [polilinha, é avenida]. Na cidade em grade, avenida é a volta da cidade e a que desce do meio.
	var r := []
	for j in cid.fileiras + 1:
		r.append([_plano([cid.no(0, j), cid.no(cid.colunas, j)]), j in [0, cid.fileiras]])
	for i in cid.colunas + 1:
		r.append([_plano([cid.no(i, 0), cid.no(i, cid.fileiras)]), i in [0, cid.colunas / 2, cid.colunas]])
	return r

static func _plano(l: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in l:
		r.append(Vector2(q.x, q.z))
	return r

static func _colegio(p: Pecas, cid: Cidade) -> void:
	var t := cid.colegio.terreno
	p.caixa(t.get_center(), t.size / 2, Color8(140, 84, 60), 12.0)
	p.caixa(t.get_center(), t.size / 2 - Vector2.ONE * 2.0, Color8(132, 170, 98), 10.0)
	var l = []
	if cid.colegio.has_method("plantas"):
		l = cid.colegio.call("plantas")
	elif "plantas" in cid.colegio:
		l = cid.colegio.get("plantas")
	for q in l:
		p.caixa(q[0].get_center(), q[0].size / 2, q[1])

static func _predios(p: Pecas, casas: Array) -> void:
	for q in casas:
		var agua: bool = _molhado(q[1]) and not q[1] in RASTEIROS
		if agua or q[1] in RASTEIROS:
			p.caixa(q[0].get_center(), q[0].size / 2, AGUA if agua else q[1].lerp(PISO, 0.4), 4.0 if agua else 1.0)
		else:
			p.caixa(q[0].get_center() + Vector2(1.6, 1.8), q[0].size / 2, SOMBRA)
			p.caixa(q[0].get_center(), q[0].size / 2, _telhado(q))

static func _telhado(q: Array) -> Color:
	## Prédio com cor própria fica com ela, mais clara. O resto vai pelo tamanho: casa é telha, prédio é laje.
	if q[1] != Color(0.55, 0.45, 0.36):
		return q[1].lerp(PISO, 0.25)
	var area: float = q[0].get_area()
	return Color8(204, 128, 92) if area < 110.0 else (Color8(178, 146, 118) if area < 330.0 else Color8(158, 150, 150))

static func _molhado(c: Color) -> bool:
	return c.b > c.r * 1.6 and c.g > c.r * 1.4

static func _chao(c: Color) -> Color:
	if c.g > c.r * 1.2:
		return GRAMA
	return TERRA if c.r > c.b * 1.5 else PISO
