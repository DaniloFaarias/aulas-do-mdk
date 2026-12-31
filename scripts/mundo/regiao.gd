class_name Regiao
extends RefCounted
## A região nova em dados: altura do chão, estradas curvas, lugares e âncoras com nome.
## Tudo sai de dados/regiao.json e já vem em metros do jogo (o desenho menos a "origem").
## Só responde perguntas; quem constrói o cenário é a cidade nova, na rodada C.

var origem := Vector2.ZERO
var tamanho := Vector2.ZERO
var estradas: Array = []     ## {nome, tipo, largura, curva: Curve3D}
var trem: Curve3D
var rio: Curve3D
var costa: Array[PackedVector2Array] = []
var agua: Array[PackedVector2Array] = []
var lugares: Array = []      ## {nome, tipo, em: Vector3, raio}
var nos: Array[Vector3] = []  ## cruzamentos
var trechos: Array = []      ## {a, b, nome, tipo, largura, ponte, pontos: PackedVector3Array}
var lotes: Array = []        ## {em, frente, fundo, giro, bairro}: +z do lote olha para a rua
var bairros: Array = []
var mar := -7.0              ## altura da água
var ancoras := {}            ## nome -> posição, já na altura do chão
var _alt := PackedFloat32Array()
var _passo := 20.0
var _col := 0
var _lin := 0

func _init(arquivo := "res://dados/regiao.json") -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
	origem = Vector2(d.origem[0], d.origem[1])
	tamanho = Vector2(d.tamanho[0], d.tamanho[1])
	_passo = d.altura.passo
	_col = int(d.altura.colunas)
	_lin = int(d.altura.linhas)
	var b := FileAccess.get_file_as_bytes(d.altura.arquivo)
	_alt.resize(b.size() / 2)
	for i in _alt.size():
		_alt[i] = b.decode_s16(i * 2) * d.altura.escala
	mar = -float(d.nivel)
	bairros = d.bairros
	for p in d.nos:
		nos.append(Vector3(p[0] - origem.x, p[1], p[2] - origem.y))
	for t in d.trechos:
		var l := PackedVector3Array()
		for p in t.pontos:
			l.append(Vector3(p[0] - origem.x, p[1], p[2] - origem.y))
		trechos.append({"a": int(t.a), "b": int(t.b), "nome": t.nome, "tipo": t.tipo, "largura": float(t.largura), "ponte": t.ponte, "pontos": l})
		estradas.append({"nome": t.nome, "tipo": t.tipo, "largura": float(t.largura), "curva": _pelos(l)})
	for q in d.lotes:
		lotes.append({"em": Vector3(q[0] - origem.x, q[6], q[1] - origem.y), "frente": float(q[2]), "fundo": float(q[3]), "giro": deg_to_rad(q[4]), "bairro": bairros[int(q[5])]})
	for l in d.costa:
		costa.append(_plano(l))
	for l in d.agua:
		agua.append(_plano(l))
	trem = _curva(d.trem.pontos)
	rio = _curva(d.rio.pontos)
	for l in d.lugares:
		lugares.append({"nome": l.nome, "tipo": l.tipo, "em": _chao(l.em), "raio": float(l.raio)})
	for nome in d.ancoras:
		ancoras[nome] = _chao(d.ancoras[nome])

func limites() -> Rect2:
	return Rect2(-origem, tamanho)

func altura(x: float, z: float) -> float:
	## Altura do terreno, suave entre os pontos da grade. Fora da região, a da beirada.
	var u := clampf((x + origem.x) / _passo, 0.0, _col - 1.001)
	var v := clampf((z + origem.y) / _passo, 0.0, _lin - 1.001)
	var i := int(u)
	var j := int(v)
	var a := lerpf(_alt[j * _col + i], _alt[j * _col + i + 1], u - i)
	var b := lerpf(_alt[(j + 1) * _col + i], _alt[(j + 1) * _col + i + 1], u - i)
	return lerpf(a, b, v - j)

func na_terra(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	return costa.any(func(c): return Geometry2D.is_point_in_polygon(q, c)) and not agua.any(func(a): return Geometry2D.is_point_in_polygon(q, a))

func lugar_em(p: Vector3) -> String:
	## O menor lugar que contém o ponto; vazio se for só mato ou mar.
	var melhor := ""
	var raio := INF
	for l in lugares:
		if l.raio < raio and Vector2(l.em.x - p.x, l.em.z - p.z).length() < l.raio:
			raio = l.raio
			melhor = l.nome
	return melhor

func estrada_perto(p: Vector3) -> Dictionary:
	## {estrada, em, longe}: a estrada mais perto, o ponto dela e a distância.
	var r := {"estrada": {}, "em": Vector3.ZERO, "longe": INF}
	for e in estradas:
		var q: Vector3 = e.curva.get_closest_point(p)
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < r.longe:
			r = {"estrada": e, "em": q, "longe": d}
	return r

func _chao(l: Array) -> Vector3:
	var p := Vector2(l[0], l[1]) - origem
	return Vector3(p.x, altura(p.x, p.y), p.y)

func _plano(l: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for p in l:
		r.append(Vector2(p[0], p[1]) - origem)
	return r

static func _pelos(l: PackedVector3Array) -> Curve3D:
	## Curva que passa pelos pontos, já na altura certa.
	var c := Curve3D.new()
	c.bake_interval = 2.0
	var n := l.size()
	for i in n:
		var t := (l[mini(i + 1, n - 1)] - l[maxi(i - 1, 0)]).normalized()
		c.add_point(l[i], -t * l[i].distance_to(l[maxi(i - 1, 0)]) / 3.0, t * l[i].distance_to(l[mini(i + 1, n - 1)]) / 3.0)
	return c

func _curva(l: Array) -> Curve3D:
	## Curva que passa por todos os pontos, sem quina.
	var c := Curve3D.new()
	c.bake_interval = 4.0
	var n := l.size()
	var p: Array[Vector3] = []
	for q in l:
		p.append(_chao(q))
	for i in n:
		var t := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized()
		var antes := p[i].distance_to(p[maxi(i - 1, 0)]) / 3.0
		var depois := p[i].distance_to(p[mini(i + 1, n - 1)]) / 3.0
		c.add_point(p[i], -t * antes, t * depois)
	return c
