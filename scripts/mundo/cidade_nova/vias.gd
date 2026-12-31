class_name Vias
extends RefCounted
## O asfalto e a calçada, em fita, seguindo a curva de cada rua. O desenho sai do grafo (Ruas).

const CALCADA := 2.9
const MEIO_FIO := 0.15     ## quanto a calçada sobe da rua
const PASSO := 3.0

var cid: CidadeNova
var ruas: Ruas
var _fatias := {}          ## ladrilho -> [[trecho, começo, fim], ...]
var _nos := {}             ## ladrilho -> cruzamentos
var _raio: Array = []      ## por cruzamento, até onde vai o asfalto

func _init(cidade: CidadeNova) -> void:
	cid = cidade
	ruas = cidade.ruas

func tem(k: Vector2i) -> bool:
	return _fatias.has(k)

func planejar() -> void:
	for n in ruas.nos.size():
		var r := 4.0
		for s in ruas.saem[n]:
			r = maxf(r, ruas.trechos[s[0]].largura / 2)
		_raio.append(r + 1.6)
		_guarda(_nos, CidadeNova.ladrilho(ruas.nos[n]), n)
	for i in ruas.trechos.size():
		var c: float = ruas.trechos[i].comp
		var n := maxi(1, roundi(c / PASSO))
		for k in n:
			_guarda(_fatias, CidadeNova.ladrilho(ruas.ponto([i, 1], c * (k + 0.5) / n)), [i, c * k / n, c * (k + 1) / n])

func _guarda(d: Dictionary, k: Vector2i, x: Variant) -> void:
	if not d.has(k):
		d[k] = []
	d[k].append(x)

func altura(x: float, z: float) -> float:
	var p := Vector3(x, 0, z)
	var r := ruas.perto(p, 30.0)
	if not r.is_empty():
		var meio: float = ruas.trechos[r.trecho].largura / 2
		if r.longe < meio:
			return r.em.y
		if r.longe < meio + CALCADA:
			return r.em.y + MEIO_FIO
	return cid.regiao.altura(x, z)

func _em_outra(p: Vector3, i: int, folga: float) -> bool:
	## p cai no asfalto de outra rua do mesmo cruzamento?
	for n in [ruas.trechos[i].a, ruas.trechos[i].b]:
		if Vector2(p.x - ruas.nos[n].x, p.z - ruas.nos[n].z).length() > 34.0:
			continue
		for s in ruas.saem[n]:
			if s[0] == i:
				continue
			var q: Vector3 = ruas.trechos[s[0]].curva.get_closest_point(p)
			if Vector2(q.x - p.x, q.z - p.z).length() < ruas.trechos[s[0]].largura / 2 + folga:
				return true
	return false

func montar(pai: Node3D, k: Vector2i, depois: Array) -> void:
	if not _fatias.has(k):
		return
	var c := Construtor.new()
	c.depois = depois
	var piso := PackedVector3Array()   ## triângulos para pisar
	var asf := Texturas.material("asfalto", 0.2)
	var calc := Texturas.material("calcada", 0.5)
	var guia := Texturas.material("cimento", 0.5)
	for f in _fatias[k]:
		var s := [f[0], 1]
		var e: Dictionary = ruas.trechos[f[0]]
		var meio: float = e.largura / 2
		var a := ruas.ponto(s, f[1])
		var b := ruas.ponto(s, f[2])
		var la := ruas.direcao(s, f[1]).cross(Vector3.UP)
		var lb := ruas.direcao(s, f[2]).cross(Vector3.UP)
		_face(c, piso, asf, a - la * meio, b - lb * meio, b + lb * meio, a + la * meio)
		if e.tipo == "estrada" or e.ponte:
			continue
		var sobe := Vector3(0, MEIO_FIO, 0)
		for lado in [-1.0, 1.0]:
			if _em_outra((a + b) / 2 + la * lado * (meio + 0.6), f[0], 0.0):
				continue
			var a0: Vector3 = a + la * lado * meio
			var b0: Vector3 = b + lb * lado * meio
			var a1: Vector3 = a + la * lado * (meio + CALCADA) + sobe
			var b1: Vector3 = b + lb * lado * (meio + CALCADA) + sobe
			var g := 0.18
			if lado > 0.0:
				_face(c, piso, guia, a0, b0, b0 + sobe, a0 + sobe)
				_face(c, piso, guia, a0 + sobe, b0 + sobe, b0 + sobe + lb * g, a0 + sobe + la * g)
				_face(c, piso, calc, a0 + sobe + la * g, b0 + sobe + lb * g, b1, a1)
				c.quad(guia, a1, b1, b1 - Vector3(0, 1.2, 0), a1 - Vector3(0, 1.2, 0))
			else:
				_face(c, piso, guia, b0, a0, a0 + sobe, b0 + sobe)
				_face(c, piso, guia, b0 + sobe, a0 + sobe, a0 + sobe - la * g, b0 + sobe - lb * g)
				_face(c, piso, calc, b0 + sobe - lb * g, a0 + sobe - la * g, a1, b1)
				c.quad(guia, b1, a1, a1 - Vector3(0, 1.2, 0), b1 - Vector3(0, 1.2, 0))
	for n in _nos.get(k, []):  # o miolo do cruzamento
		var o: Vector3 = ruas.nos[n] + Vector3(0, 0.012, 0)
		var r: float = _raio[n]
		for i in 14:
			_face(c, piso, asf, o, o + Vector3(cos(TAU * i / 14), 0, sin(TAU * i / 14)) * r, o + Vector3(cos(TAU * (i + 1) / 14), 0, sin(TAU * (i + 1) / 14)) * r, o)
	c.terminar(pai, 0.0)
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var tri := ConcavePolygonShape3D.new()
	tri.backface_collision = true
	tri.set_faces(piso)
	forma.shape = tri
	corpo.add_child(forma)
	pai.add_child(corpo)

func _face(c: Construtor, piso: PackedVector3Array, m: Material, a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	c.quad(m, a, b, d, e)
	piso.append_array([a, b, d])
	if e != a:
		piso.append_array([a, d, e])

func sinais() -> void:
	## Troca a cor dos semáforos. Os postes entram com o acabamento das ruas.
	pass
