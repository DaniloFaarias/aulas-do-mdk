class_name Cidade
extends Node3D
## A cidade: ruas em grade, quadras por tipo, postes, semáforos e lugares com nome.
## x = leste, z = sul, em metros. O desenho vem de dados/cidade.json.
## A planta inteira é conhecida desde o começo (mapa, vagas, postes, âncoras); o que se vê e
## se toca é montado em pedaços, só em volta de quem joga. Veja pedacos.gd.

const P := 84.0        ## de uma rua até a outra
const RUA := 4.6       ## metade do asfalto
const CALCADA := 2.9
const FAIXA := 2.3     ## distância do meio até a faixa de rolamento
const CICLO := 18.0    ## tempo de um ciclo do semáforo

var linhas: Array = []
var colunas := 0
var fileiras := 0
var bairros: Array = []
var plantas: Array = []      ## [Rect2, Color] para radar e mapa
var pontos := {}             ## âncoras: nome do lugar -> posição
var lugares: Array = []      ## para o mapa: {nome, em, tipo}
var nasce := Vector3.ZERO    ## onde a partida começa
var acorda := Vector3.ZERO   ## para onde vai quem caiu
var pedacos := Pedacos.new()
var rotas := Rotas.new()
var ruas: Ruas               ## o grafo das ruas, para quem anda nelas
var postes: PackedVector3Array = []
var vagas: Array = []        ## carros estacionados: [posição, giro, tipo]
var colegio: Colegio
var _luzes: Array[SpotLight3D] = []
var _semaforos := {}         ## material -> quando acende
var _sinais := {}            ## "i,j,vertical,verde" -> material
var _bulbo := StandardMaterial3D.new()
var _janela_acesa := StandardMaterial3D.new()
var _t := 0.0
var apagao := 0.0      ## segundos que as luzes ainda ficam apagadas

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade.json"))
	linhas = d.quadras
	bairros = d.bairros
	colunas = linhas[0].length()
	fileiras = linhas.size()
	_bulbo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_janela_acesa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for nome in d.ancoras:
		var l: Array = d.ancoras[nome]
		pontos[nome] = Vector3(l[0], 0.07, l[1]) if l.size() == 2 else Vector3(l[0], l[1], l[2])
	colegio = Colegio.new()
	add_child(colegio)
	pontos.merge(colegio.pontos)
	nasce = pontos[d.nasce]
	acorda = pontos[d.acorda]
	for l in d.lugares:
		lugares.append({"nome": l.nome, "em": pontos[l.ancora], "tipo": l.tipo})
	_fora()
	_planta()
	_rotas()
	ruas = Ruas.da_grade(self)
	pedacos.carrega = d.pedacos.carrega
	pedacos.solta = d.pedacos.solta
	pedacos.agora = d.pedacos.agora
	add_child(pedacos)
	for j in fileiras + 1:
		for i in colunas + 1:
			var area := Rect2(i * P - RUA - CALCADA, j * P - RUA - CALCADA, P if i < colunas else 15.0, P if j < fileiras else 15.0)
			pedacos.registrar("quadra_%d_%d" % [i, j], area, _pedaco.bind(i, j))
	pedacos.atualizar([nasce])
	_luzes_da_rua()

func _luzes_da_rua() -> void:
	for i in 14:
		var l := SpotLight3D.new()
		l.rotation.x = -PI / 2
		l.light_color = Color(1.0, 0.76, 0.45)
		l.spot_range = 13.0
		l.spot_angle = 60.0
		l.light_energy = 0.0
		add_child(l)
		_luzes.append(l)

func tamanho() -> Vector2:
	return Vector2(colunas, fileiras) * P

func limites() -> Rect2:
	## Tudo por onde dá para andar: a grade e o terreno do colégio.
	return Rect2(Vector2.ZERO, tamanho()).grow(RUA + CALCADA).merge(colegio.terreno)

func dentro(p: Vector3, folga := 0.0) -> bool:
	var q := Vector2(p.x, p.z)
	return Rect2(Vector2.ZERO, tamanho()).grow(folga).has_point(q) or colegio.terreno.has_point(q)

func no(i: int, j: int) -> Vector3:
	return Vector3(i * P, 0, j * P)

func centro(i: int, j: int) -> Vector3:
	return Vector3((i + 0.5) * P, 0.07, (j + 0.5) * P)

func bairro(p: Vector3) -> String:
	for b in bairros:
		if p.x >= b[1] * P and p.x < b[3] * P and p.z >= b[2] * P and p.z < b[4] * P:
			return b[0]
	return ""

func vizinhos(n: Vector2i) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var q: Vector2i = n + d
		if q.x >= 0 and q.y >= 0 and q.x <= colunas and q.y <= fileiras:
			r.append(q)
	return r

func aberto(no_: Vector2i, vertical: bool) -> bool:
	## O semáforo deste cruzamento está verde para quem vem na vertical (norte-sul)?
	var t := fposmod(_t + (no_.x * 5 + no_.y * 3) % 2 * CICLO / 2, CICLO)
	return t < CICLO / 2 - 2.0 if vertical else t > CICLO / 2 and t < CICLO - 2.0

func atualizar(dt: float, olho: Vector3, noite: float, medo: float) -> void:
	_t += dt
	pedacos.atualizar(Partida.jogadores.map(func(j): return j.global_position))
	if apagao > 0.0:  # o Danilo hackeou: poste e janela apagam
		apagao -= dt
		noite = 0.0
	_bulbo.albedo_color = Color(0.45, 0.44, 0.40).lerp(Color(1.0, 0.86, 0.58), noite)
	_janela_acesa.albedo_color = Color(0.20, 0.26, 0.30).lerp(Color(0.95, 0.74, 0.38), noite)
	_sinais_da_rua()
	_postes_acesos(olho, noite, medo)

func _sinais_da_rua() -> void:
	for m in _semaforos:
		var s: Array = _semaforos[m]
		var verde := aberto(s[0], s[1])
		m.albedo_color = s[3] if verde == s[2] else s[3].darkened(0.82)

func _postes_acesos(olho: Vector3, noite: float, medo: float) -> void:
	if noite < 0.02:
		for l in _luzes:
			l.visible = false
		return
	var perto := []
	for p in postes:
		var d := Vector2(p.x - olho.x, p.z - olho.z).length_squared()
		if d < 8100.0:
			perto.append([d, p])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	for i in _luzes.size():
		_luzes[i].visible = i < perto.size()
		if i < perto.size():
			_luzes[i].position = perto[i][1]
			_luzes[i].reset_physics_interpolation()
			var falha := medo > 0.25 and randf() < medo * 0.35
			_luzes[i].light_energy = 0.1 if falha else 5.0 * noite

# ---------- a planta, sabida desde o começo ----------

func _planta() -> void:
	## Passa por tudo sem construir: ficam prontos o mapa, as vagas, os postes e todos os materiais.
	var t := tamanho()
	plantas.append([Rect2(-RUA, -RUA, t.x + RUA * 2, t.y + RUA * 2), Color(0.52, 0.54, 0.55)])
	var q := Quadras.new(self)
	for j in fileiras:
		for i in colunas:
			q.fazer(linhas[j][i], i, j)
	for j in fileiras + 1:
		for i in colunas + 1:
			for v in [true, false]:
				for verde in [true, false]:
					var m := StandardMaterial3D.new()
					m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					_semaforos[m] = [Vector2i(i, j), v, verde, Color(0.2, 0.95, 0.4) if verde else Color(1.0, 0.16, 0.12)]
					_sinais["%d,%d,%s,%s" % [i, j, v, verde]] = m
			for p in _lista_postes(i, j):
				postes.append(p[0] + Vector3(0, 5.95, 0) - p[2] * 1.8)
	# as cores da rua, para a construção só ler
	var nada := Construtor.new()
	nada.mudo = true
	_rua(nada, 0, 0)
	_poste(nada, 0, 0)
	_semaforo(nada, 0, 0)
	nada.terminar(null)

func _rotas() -> void:
	for j in fileiras + 1:
		for i in colunas + 1:
			rotas.cruzamento(no(i, j))
	for j in fileiras + 1:
		for i in colunas + 1:
			if i < colunas:
				rotas.ligar(j * (colunas + 1) + i, j * (colunas + 1) + i + 1)
			if j < fileiras:
				rotas.ligar(j * (colunas + 1) + i, (j + 1) * (colunas + 1) + i)

func _fora() -> void:
	## O que nunca se solta: mato em volta, morros no horizonte e o muro invisível.
	var t := tamanho()
	var w := RUA + CALCADA
	var fora := Construtor.new()
	var mato := Texturas.material("mato", 0.12)
	var morro := Texturas.material("mato", 0.06, Color(0.62, 0.68, 0.52))
	var c: Rect2 = colegio.terreno   # o chão dali é do colégio
	var x0 := -350.0 - w
	var x1 := t.x + 350.0 + w
	var z0 := minf(-350.0, c.position.y - 200.0)
	for r in [Rect2(x0, z0, x1 - x0, c.position.y - z0), Rect2(x0, c.position.y, c.position.x - x0, -w - c.position.y), Rect2(c.end.x, c.position.y, x1 - c.end.x, -w - c.position.y), Rect2(x0, t.y + w, x1 - x0, 350), Rect2(x0, -w, 350, t.y + w * 2), Rect2(t.x + w, -w, 350, t.y + w * 2)]:
		fora.caixa(Vector3(r.size.x, 0.5, r.size.y), Vector3(r.get_center().x, -0.25, r.get_center().y), mato)
	var r := RandomNumberGenerator.new()
	r.seed = 67
	var matas := [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	for k in 30:
		var a := TAU * k / 30
		var p := Vector3(t.x / 2 + cos(a) * (t.x / 2 + 170), -12, t.y / 2 + sin(a) * (t.y / 2 + 170))
		if c.grow(75.0).has_point(Vector2(p.x, p.z)):  # atrás do colégio, e não em cima
			p.z = c.position.y - 85.0
		var raio := 55.0 + k * 37 % 40
		fora.bola(raio, p, morro, 0.75)
		for q in 70:  # a mata que cobre o morro, só do lado que se vê
			var g := r.randf() * TAU
			var u := sqrt(r.randf_range(0.0, 0.93))
			var alto := sqrt(1.0 - u * u) * 0.75 * raio - 12.0
			if alto > 0.5:
				matas[q % 3].append(Transform3D(Basis(Vector3.UP, g * 7.0).scaled(Vector3(1.25, 1, 1.25) * r.randf_range(7.0, 12.0)), Vector3(p.x + cos(g) * u * raio, alto - 0.4, p.z + sin(g) * u * raio)))
	for k in 3:
		Verde.mata(self, matas[k], k)
	# muro invisível, por enquanto: contorna a cidade e o terreno do colégio
	var volta := [Vector2(-26, -26), Vector2(c.position.x, -26), c.position, Vector2(c.end.x, c.position.y), Vector2(c.end.x, -26), Vector2(t.x + 26, -26), Vector2(t.x + 26, t.y + 26), Vector2(-26, t.y + 26)]
	for k in volta.size():
		var a: Vector2 = volta[k]
		var b: Vector2 = volta[(k + 1) % volta.size()]
		var d := (b - a).abs()
		fora.colisor(Vector3(maxf(1.0, d.x + 1.0), 12, maxf(1.0, d.y + 1.0)), Vector3((a.x + b.x) / 2, 6, (a.y + b.y) / 2))
	fora.terminar(self)

# ---------- os pedaços ----------

func _pedaco(i: int, j: int) -> Node3D:
	## Um cruzamento, as duas ruas que saem dele para leste e sul e a quadra entre elas.
	var n := Node3D.new()
	n.name = "quadra_%d_%d" % [i, j]
	var depois := []
	for peca in [[_rua, 330.0], [_poste, 190.0], [_semaforo, 140.0]]:
		var c := Construtor.new()
		c.depois = depois
		peca[0].call(c, i, j)
		c.terminar(n, peca[1])
	if i < colunas and j < fileiras:
		Quadras.new(self, n, depois).fazer(linhas[j][i], i, j)
	n.set_meta("depois", depois)
	return n

func _eixos(i: int, j: int) -> Array:
	## As ruas que saem do cruzamento: [direção, lado].
	var r := []
	if i < colunas:
		r.append([Vector3(1, 0, 0), Vector3(0, 0, 1)])
	if j < fileiras:
		r.append([Vector3(0, 0, 1), Vector3(1, 0, 0)])
	return r

func _rua(c: Construtor, i: int, j: int) -> void:
	var asf := Texturas.material("asfalto", 0.2)
	var calc := Texturas.material("calcada", 0.5)
	var tinta := Texturas.liso(Color(0.86, 0.84, 0.72))
	var amarela := Texturas.liso(Color(0.85, 0.65, 0.18))
	var guia := Texturas.material("cimento", 0.5, Color(1.0, 0.99, 0.95))
	var tatil := Texturas.material("calcada", 1.6, Color(0.95, 0.46, 0.35))
	var remendo := Texturas.material("asfalto", 0.31, Color(0.84, 0.84, 0.86))
	var o := no(i, j)
	var r := RandomNumberGenerator.new()
	r.seed = i * 31 + j * 7
	c.caixa(Vector3(RUA * 2, 0.4, RUA * 2), o + Vector3(0, -0.2, 0), asf)
	var w := RUA + CALCADA
	for b in [[j == 0, Vector3(0, 0, -1)], [j == fileiras, Vector3(0, 0, 1)], [i == 0, Vector3(-1, 0, 0)], [i == colunas, Vector3(1, 0, 0)]]:
		if b[0]:  # na beira da cidade a rua não segue: a calçada fecha o vão, canto incluído
			var ao_lado: Vector3 = b[1].cross(Vector3.UP).abs()
			c.caixa(b[1].abs() * CALCADA + ao_lado * RUA * 2 + Vector3(0, 0.4, 0), o + b[1] * (RUA + CALCADA / 2) + Vector3(0, -0.13, 0), calc)
	if i in [0, colunas] and j in [0, fileiras]:
		c.caixa(Vector3(CALCADA, 0.4, CALCADA), o + Vector3((-1.0 if i == 0 else 1.0) * (w - CALCADA / 2), -0.13, (-1.0 if j == 0 else 1.0) * (w - CALCADA / 2)), calc)
	for e in _eixos(i, j):
		var d: Vector3 = e[0]
		var s: Vector3 = e[1]
		var m := o + d * P / 2
		var comp := P - RUA * 2
		c.caixa(d * comp + s * RUA * 2 + Vector3(0, 0.4, 0), m + Vector3(0, -0.2, 0), asf)
		for k in 9:
			c.caixa(d * 3.0 + s * 0.14 + Vector3(0, 0.02, 0), o + d * (12.0 + k * 7.5) + Vector3(0, 0.004, 0), amarela, false)
		for lado in [-1.0, 1.0]:
			c.caixa(d * comp + s * CALCADA + Vector3(0, 0.4, 0), m + s * lado * (RUA + CALCADA / 2) + Vector3(0, -0.13, 0), calc)
			c.caixa(d * comp + s * 0.24 + Vector3(0, 0.24, 0), m + s * lado * (RUA + 0.09) + Vector3(0, -0.035, 0), guia, false)
			c.caixa(d * comp + s * 0.42 + Vector3(0, 0.02, 0), m + s * lado * (RUA + 1.95) + Vector3(0, 0.068, 0), tatil, false)
		for k in 3:  # remendo do asfalto, como em toda rua daqui
			var larg := r.randf_range(0.9, 2.2)
			c.caixa(d * r.randf_range(1.2, 4.5) + s * larg + Vector3(0, 0.02, 0), o + d * r.randf_range(14.0, P - 14.0) + s * r.randf_range(-RUA + larg, RUA - larg) + Vector3(0, -0.006, 0), remendo, false)
		for ponta in [RUA + 2.0, P - RUA - 2.0]:
			for k in 8:
				c.caixa(d * 2.2 + s * 0.55 + Vector3(0, 0.02, 0), o + d * ponta + s * (-3.85 + k * 1.1) + Vector3(0, 0.005, 0), tinta, false)

func _lista_postes(i: int, j: int) -> Array:
	## [pé do poste, direção da rua, lado da calçada]
	var r := []
	for e in _eixos(i, j):
		var lado := -1.0 if (j if e[0].x > 0.0 else i) % 2 else 1.0  # um lado só: é por ali que vai a fiação
		for k in 3:
			r.append([no(i, j) + e[0] * (16.0 + k * 26.0) + e[1] * lado * (RUA + 0.55), e[0], e[1] * lado, k])
	return r

func _poste(c: Construtor, i: int, j: int) -> void:
	var ferro := Texturas.material("metal", 1.0, Color(0.8, 0.85, 0.85))
	var concreto := Texturas.material("reboco", 0.5, Color(0.8, 0.8, 0.78))
	var fiacao := Texturas.liso(Color(0.05, 0.05, 0.06))
	for l in _lista_postes(i, j):
		var p: Vector3 = l[0]
		var d: Vector3 = l[1]
		var s: Vector3 = l[2]
		var k: int = l[3]
		c.caixa(Vector3(0.22, 6.6, 0.22), p + Vector3(0, 3.3, 0), concreto)
		c.caixa(s.abs() * 1.9 + d * 0.08 + Vector3(0, 0.08, 0), p + Vector3(0, 6.2, 0) - s * 0.95, ferro, false)
		c.caixa(s.abs() * 0.6 + d * 0.26 + Vector3(0, 0.1, 0), p + Vector3(0, 6.12, 0) - s * 1.8, _bulbo, false)
		c.caixa(d * 0.1 + s.abs() * 1.5 + Vector3(0, 0.1, 0), p + Vector3(0, 6.55, 0), concreto, false)
		var vao := 26.0 if k < 2 else 32.0
		if k < 2 or (i < colunas - 1 if d.x > 0.0 else j < fileiras - 1):
			for f in 3:
				c.fio(p + s * (f - 1) * 0.6 + Vector3(0, 6.62, 0), p + d * vao + s * (f - 1) * 0.6 + Vector3(0, 6.62, 0), 0.45 + f * 0.12, fiacao)
			c.fio(p + Vector3(0, 5.5, 0), p + d * vao + Vector3(0, 5.5, 0), 0.7, fiacao)
		if (k + i * 2 + j) % 4 == 0:  # transformador
			c.cilindro(0.26, 0.26, 0.75, p + s * 0.4 + Vector3(0, 5.55, 0), ferro, 8)

func _semaforo(c: Construtor, i: int, j: int) -> void:
	var ferro := Texturas.material("metal", 1.0, Color(0.4, 0.42, 0.42))
	var preto := Texturas.liso(Color(0.04, 0.04, 0.04))
	for vertical in [true, false]:
		for verde in [true, false]:
			for lado in [-1.0, 1.0]:
				var d := Vector3(0, 0, 1) if vertical else Vector3(1, 0, 0)
				var s := Vector3(-1, 0, 0) if vertical else Vector3(0, 0, 1)
				# fica depois do cruzamento, à direita de quem vai
				var p: Vector3 = no(i, j) + d * lado * (RUA + 0.7) + s * lado * (RUA + 0.7)
				if verde:
					c.caixa(Vector3(0.13, 4.2, 0.13), p + Vector3(0, 2.1, 0), ferro)
					c.caixa(Vector3(0.36, 0.95, 0.36), p + Vector3(0, 4.2, 0), preto, false)
				c.caixa(Vector3(0.25, 0.25, 0.25), p + Vector3(0, 3.95 if verde else 4.42, 0) - d * lado * 0.10, _sinais["%d,%d,%s,%s" % [i, j, vertical, verde]], false)
