class_name GenteLojas
extends Node3D
## As lojas da região abrem e fecham pelo horário (Rotina). Casas desenha a fachada uma vez só; aqui, por
## cima dela, desce a porta de enrolar de quem fechou e acende a de quem abriu. Para saber onde fica cada
## vão sem mexer em Casas, a obra é refeita em silêncio: os mesmos sorteios, sem desenhar nada.

const ALCANCE := 210.0
const ANIMA := 45.0           ## mais perto que isto, a porta corre na frente de quem olha

class Mudo extends Obra:
	func em(_p: Vector3, _g := 0.0) -> void: pass
	func face(_m: String, _o: Vector3, _u: Vector3, _v: Vector3, _c := Color.WHITE, _u0 := Vector2.ZERO) -> void: pass
	func quad(_m: String, _a: Vector3, _b: Vector3, _c: Vector3, _d: Vector3, _cor := Color.WHITE, _u := []) -> void: pass
	func caixa(_m: String, _t: Vector3, _p: Vector3, _c := Color.WHITE, _g := 0.0, _f := 63) -> void: pass
	func bloco(_m: String, _t: Vector3, _p: Vector3, _c := Color.WHITE, _x := false) -> void: pass
	func cilindro(_m: String, _r: float, _s: float, _a: float, _b: Vector3, _c := Color.WHITE, _l := 10, _t := true) -> void: pass
	func vara(_m: String, _a: Vector3, _b: Vector3, _e: float, _c := Color.WHITE) -> void: pass
	func placa(_n: String, _p: Vector3, _v: Vector3, _l: float, _c := Color.WHITE, _a := 0.0) -> void: pass
	func peca(_n: String, _p: Vector3, _g := 0.0, _e := Vector3.ONE, _c := Color.WHITE) -> void: pass
	func solta(_n: String, _x: Transform3D, _c := Color.WHITE) -> void: pass
	func colide(_t: Vector3, _p: Vector3, _g := 0.0, _i := 0.0, _c := 1) -> void: pass

class Fachada extends Casas:
	## Anota os vãos; o letreiro que vem depois diz de que loja eles são.
	var vaos := []
	var _soltos := []

	func _enrolar(x: float, z: float, larg: float, alto := 2.5, _cor := Color.WHITE) -> void:
		_soltos.append(["enrolar", x, z, larg, alto])

	func _vitrine(x: float, z: float, larg: float, cor: Color) -> void:
		super(x, z, larg, cor)
		_soltos.append(["vitrine", x, z, larg, 2.6])

	func _loja_da_vila(z: float, pinta: Color) -> void:
		var antes := vaos.size()
		super(z, pinta)
		if vaos.size() == antes:  # porta aberta com balcão
			_soltos.append(["balcao", -w * 0.12, z, w * 0.60 + 0.2, 2.5])
			_anota(LOJAS_VILA[(l.n * 5) % LOJAS_VILA.size()])

	func _letreiro(nome: String, _x: float, _y: float, _z: float, _larg: float, _topo := 0.0) -> void:
		if not _soltos.is_empty():
			_anota(nome)

	func _anota(nome: String) -> void:
		var g := Transform3D(Basis(Vector3.UP, l.giro), l.em)
		var primeiro := true
		for v in _soltos:
			vaos.append({"nome": nome, "tipo": GenteLojas.tipo_de(nome), "jeito": v[0], "onde": g * Transform3D(Basis(), Vector3(v[1], 0, v[2])), "larg": v[3], "alto": v[4], "em": g * Vector3(v[1], 0, v[2]), "repete": not primeiro, "corre": false})
			primeiro = false
		_soltos = []

	func lote(q: Dictionary) -> void:
		_soltos = []
		_lote(q)

var cid: CidadeNova
var gente: Gente
var _de := {}                 ## ladrilho -> vãos
var _malhas := {}             ## ladrilho -> malha
var _fila := []               ## ladrilhos para refazer
static var _vaos := []

static func tipo_de(nome: String) -> String:
	for x in [["BOTECO", "bar"], ["BAR DO", "bar"], ["ADEGA", "bar"], ["PADARIA", "padaria"], ["FARMÁCIA", "farmacia"], ["MERCA", "mercado"], ["MERCE", "mercado"], ["FRUTARIA", "mercado"], ["LAN HOUSE", "fliperama"], ["FLIPERAMA", "fliperama"], ["BORRACHARIA", "oficina"], ["BICICLETARIA", "oficina"], ["HOTEL", "hotel"], ["LANCHES", "lanche"], ["PASTEL", "lanche"], ["AÇAÍ", "lanche"]]:
		if nome.begins_with(x[0]):
			return x[1]
	return "loja"

static func vaos(c: CidadeNova) -> Array:
	## Todos os vãos de loja da região: {nome, tipo, jeito, onde, larg, alto, em}.
	if _vaos.is_empty():
		var f := Fachada.new(c)
		f.o = Mudo.new()
		f.f = Mudo.new()
		for q in c.regiao.lotes:
			if q.bairro in ["Vila", "Baixada", "Centro", "Interior", "Nova"]:
				f.lote(q)
		_vaos = f.vaos
	return _vaos

func _ready() -> void:
	_vaos = []
	for v in vaos(cid):
		Transito._guarda(_de, CidadeNova.ladrilho(v.em), v)
	Rotina.avisa.loja_mudou.connect(_mudou)

func aberta(v: Dictionary) -> bool:
	return Rotina.aberta(v.tipo, Rotina.hora)

func atualizar(js: Array) -> void:
	for k in _malhas.keys():
		if _longe(k, js) > ALCANCE + 40.0:
			_malhas[k].queue_free()
			_malhas.erase(k)
	for k in _de:
		if not _malhas.has(k) and not k in _fila and _longe(k, js) < ALCANCE:
			_fila.append(k)
	if not _fila.is_empty():  # um por vez, para não engasgar
		_fazer(_fila.pop_front())

func _longe(k: Vector2i, js: Array) -> float:
	var area := Rect2(Vector2(k) * CidadeNova.LADO, Vector2.ONE * CidadeNova.LADO)
	var d := INF
	for j in js:
		d = minf(d, Pedacos.distancia(area, j.global_position))
	return d

func _porta(o: Obra, v: Dictionary) -> void:
	## A folha de aço, na frente do vidro ou do balcão.
	var z := {"vitrine": 0.15, "balcao": 0.62}.get(v.jeito, 0.0) as float
	if z == 0.0:
		return  # a de enrolar já nasce fechada em Casas
	var cor := Color(0.60, 0.62, 0.62)
	o.t = v.onde
	o.pe = v.em.y
	o.caixa("enrolar", Vector3(v.larg + 0.1, v.alto, z), Vector3(0, v.alto / 2, z / 2), cor, 0.0, 13 | 16)

func _fazer(k: Vector2i) -> void:
	if _malhas.has(k):
		_malhas[k].queue_free()
	var o := Obra.new()
	for v in _de[k]:
		if aberta(v):
			if v.jeito == "enrolar":  # recolhida: aparece o fundo da loja e o rolo em cima
				o.t = v.onde
				o.pe = v.em.y
				o.face("acesa", Vector3(-v.larg / 2, 0.05, 0.075), Vector3(v.larg, 0, 0), Vector3(0, v.alto - 0.2, 0))
				o.caixa("madeira", Vector3(v.larg * 0.8, 0.95, 0.10), Vector3(0, 0.48, 0.11), Color(0.44, 0.30, 0.20))
			elif v.jeito == "vitrine":
				o.t = v.onde
				o.pe = v.em.y
				o.face("acesa", Vector3(-v.larg / 2, 0.55, 0.085), Vector3(v.larg, 0, 0), Vector3(0, 1.95, 0))
		elif not v.corre:
			_porta(o, v)
	var n := MeshInstance3D.new()
	n.mesh = o.malha()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = Casas.LONGE
	add_child(n)
	_malhas[k] = n

func _mudou(tipo: String, abriu: bool) -> void:
	for k in _malhas:
		var tem := false
		for v in _de[k]:
			if v.tipo != tipo:
				continue
			tem = true
			if v.jeito != "enrolar" and gente and Transito.longe_de(v.em, gente.olhos()) < ANIMA:
				_correr(k, v, abriu)
		if tem and not k in _fila:
			_fila.push_front(k)

func _correr(k: Vector2i, v: Dictionary, abriu: bool) -> void:
	## A porta sobe ou desce de verdade, com o barulho dela.
	v.corre = true
	var o := Obra.new()
	_porta(o, v.merged({"onde": Transform3D(Basis(), Vector3(0, -v.alto, 0))}, true))
	var n := MeshInstance3D.new()
	n.mesh = o.malha()
	add_child(n)
	n.global_transform = v.onde.translated_local(Vector3(0, v.alto, 0))
	n.scale.y = 1.0 if abriu else 0.02
	var t := create_tween()
	t.tween_property(n, "scale:y", 0.02 if abriu else 1.0, 2.6)
	t.tween_callback(func():
		v.corre = false
		n.queue_free()
		if not k in _fila:
			_fila.push_front(k))
