class_name Vias
extends RefCounted
## Ruas da região: asfalto, calçada, pintura, postes com fio, semáforos, pontes e o que fica na calçada.
## A esquina arredondada, a rampa e o lugar de cada coisa já vêm prontos de assets/predios/planta.*
## (feitos por fonte/planta.py); aqui eles viram malha e chão de pisar.

const CALCADA := 2.9
const MEIO_FIO := 0.15     ## quanto a calçada sobe da rua
const PASSO := 3.0
const AMARELO := Color(0.82, 0.62, 0.16)
const BRANCO := Color(0.70, 0.69, 0.65)
const CONCRETO := Color(0.62, 0.60, 0.56)
const LARANJA := Color(0.84, 0.38, 0.22)
const TORRES := [300.0, 545.0]   ## metros da ponte da baía em que ficam as torres

var cid: CidadeNova
var ruas: Ruas
var _fatias := {}          ## ladrilho -> [[trecho, começo, fim], ...]
var _faixas := {}          ## ladrilho -> [trecho, distância, lado de onde se vem]
var _postes := {}          ## ladrilho -> índices
var _placas := {}          ## ladrilho -> [nome, posição, giro, largura]
var _semaforos := {}       ## ladrilho -> [cruzamento, posição, giro, grupo]
var luzes: Array = []      ## [cruzamento, grupo, sentido, aberto, quando fechou]
var cores: Image           ## a cor de cada lâmpada: coluna = luz, linha = vermelho, amarelo, verde
var _tinta: ImageTexture
var _vez := 0

func _init(cidade: CidadeNova) -> void:
	cid = cidade
	ruas = cidade.ruas

func tem(k: Vector2i) -> bool:
	return _fatias.has(k) or cid.planta.ladrilhos.has("%d,%d" % [k.x, k.y])

func _guarda(d: Dictionary, k: Vector2i, x: Variant) -> void:
	if not d.has(k):
		d[k] = []
	d[k].append(x)

# ---------- a planta, uma vez só ----------

func planejar() -> void:
	for i in ruas.trechos.size():
		var c: float = ruas.trechos[i].comp
		var n := maxi(1, roundi(c / PASSO))
		var ant := Vector2i(99999, 0)
		for k in n:  # fatia que segue no mesmo ladrilho vira uma só
			var l := CidadeNova.ladrilho(ruas.ponto([i, 1], c * (k + 0.5) / n))
			if l == ant:
				_fatias[l][-1][2] = c * (k + 1) / n
			else:
				_guarda(_fatias, l, [i, c * k / n, c * (k + 1) / n])
			ant = l
	for f in cid.planta.faixas:
		_guarda(_faixas, CidadeNova.ladrilho(ruas.ponto([int(f[0]), 1], f[1])), [int(f[0]), float(f[1]), float(f[2])])
	for i in cid.planta.postes.size():
		var p: Array = cid.planta.postes[i]
		_guarda(_postes, CidadeNova.ladrilho(Vector3(p[0], 0, p[2])), i)
		var frente := Vector3(sin(p[3]), 0, cos(p[3]))
		cid.postes.append(Vector3(p[0], p[1] + (9.1 if p[6] > 0.5 else 6.4), p[2]) + frente * (2.6 if p[6] > 0.5 else 2.15))
	for v in cid.planta.vagas:
		cid.vagas.append([Vector3(v[0], v[1], v[2]), float(v[3]), v[4]])
	_planejar_sinais()
	_planejar_placas()

func _boca(s: Array) -> float:
	## Até onde vai a esquina, para quem sai do cruzamento por este sentido.
	return cid.planta.bocas[s[0]][0 if s[1] > 0 else 1]

func _planejar_sinais() -> void:
	for n in ruas.nos.size():
		if not ruas.tem_semaforo(n):
			continue
		var tem_grupo := {}
		for s in ruas.saem[n]:
			var e: Dictionary = ruas.trechos[s[0]]
			if e.comp < _boca(s) + 9.0 or e.tipo == "estrada":
				continue
			var vem := [s[0], -s[1]]
			var g := ruas._grupo(vem, n)
			var d: float = e.comp - _boca(s) - 3.6
			var p := ruas.ponto(vem, d, e.largura / 2 + 0.55) + Vector3(0, MEIO_FIO, 0)
			var frente := -ruas.direcao(vem, d).cross(Vector3.UP)
			_guarda(_semaforos, CidadeNova.ladrilho(p), [n, p, atan2(frente.x, frente.z), g])
			if not tem_grupo.has(g):
				tem_grupo[g] = luzes.size()
				luzes.append([n, g, vem, null, -99.0])
			_semaforos[CidadeNova.ladrilho(p)][-1].append(tem_grupo[g])
	cores = Image.create(luzes.size(), 3, false, Image.FORMAT_RGB8)
	cores.fill(Color(0.1, 0.1, 0.1))
	_tinta = ImageTexture.create_from_image(cores)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _tinta
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	Obra.mats.luz = m

func _planejar_placas() -> void:
	## Nome da rua na esquina e as placas verdes da estrada.
	for n in ruas.nos.size():
		if ruas.saem[n].size() < 3:
			continue
		var s: Array = ruas.saem[n][0]
		var e: Dictionary = ruas.trechos[s[0]]
		if e.tipo == "estrada" or e.comp < _boca(s) + 8.0:
			continue
		var p := ruas.ponto(s, _boca(s) + 0.4, -(e.largura / 2 + 0.5)) + Vector3(0, MEIO_FIO, 0)
		var v := ruas.direcao(s, _boca(s) + 0.4)
		_guarda(_placas, CidadeNova.ladrilho(p), ["rua", p, atan2(v.x, v.z), n])
	for x in [[2, 60.0, 1.0, "e_ponte"], [0, 20.0, 1.0, "e_nova"], [14, 60.0, -1.0, "e_colegio"], [13, 40.0, 1.0, "e_cebola"], [3, 90.0, -1.0, "e_centro"], [2, 700.0, 1.0, "e_nova"], [2, 130.0, -1.0, "e_bemvindo"]]:
		var e: Dictionary = ruas.trechos[x[0]]
		var s := [x[0], 1 if x[2] > 0.0 else -1]
		var d := clampf(x[1] if x[2] > 0.0 else e.comp - x[1], 5.0, e.comp - 5.0)
		var p := ruas.ponto(s, d, e.largura / 2 + 1.6)
		var v := -ruas.direcao(s, d)
		_guarda(_placas, CidadeNova.ladrilho(p), [x[3], p, atan2(v.x, v.z), 0])

func nome_da_rua(trecho: int) -> String:
	## O nome que vai na placa azul.
	var e: Dictionary = ruas.trechos[trecho]
	return {"Avenida Beira-Mar": "r_10", "Avenida do Colégio": "r_11", "Rodovia do Cebolão": "r_12", "Orla Nova": "r_13"}.get(e.nome, "r_%d" % (trecho % 10))

# ---------- altura ----------

func altura(x: float, z: float) -> float:
	var h := cid.piso_em(x, z)
	if h != INF:
		return h
	var p := Vector3(x, 0, z)
	var r := ruas.perto(p, 30.0)
	if not r.is_empty():
		var e: Dictionary = ruas.trechos[r.trecho]
		var meio: float = e.largura / 2
		if r.longe < meio:
			return r.em.y
		if r.longe < meio + CALCADA and e.tipo != "estrada" and not e.ponte:
			return r.em.y + MEIO_FIO
	return cid.regiao.altura(x, z)

# ---------- montagem ----------

func montar(sempre: Obra, perto: Obra, k: Vector2i) -> void:
	var pisar := PackedVector3Array()
	var q: Dictionary = cid.planta.ladrilhos.get("%d,%d" % [k.x, k.y], {})
	for c in q.get("chao", []):
		_chao(sempre, c, pisar)
	if q.has("piso"):  # o asfalto de pisar: menos triângulos que o de ver
		var d: PackedFloat32Array = cid.dados.slice(q.piso[0], q.piso[0] + q.piso[1] * 3)
		pisar.append_array(d.to_byte_array().to_vector3_array())
	for c in q.get("calcada", []):
		_calcada(sempre, c, pisar)
	for f in _fatias.get(k, []):
		_pintura(perto, f)
		_remendos(perto, f)
		_beira(sempre, perto, f)
	for f in _faixas.get(k, []):
		_pedestre(perto, f)
	for i in _postes.get(k, []):
		_poste(perto, i)
	for s in _semaforos.get(k, []):
		_semaforo(perto, s)
	for p in _placas.get(k, []):
		_placa(perto, p)
	sempre.pisa(pisar)

func _chao(o: Obra, c: Array, pisar: PackedVector3Array) -> void:
	## [material, começo dos pontos, quantos, começo dos triângulos, quantos]
	var g := o._grupo("terreno" if c[0] == "margem" else c[0])
	var base := g.v.size()
	var reg := cid.regiao
	var p: PackedFloat32Array = cid.dados.slice(c[1], c[1] + c[2] * 3)
	for i in range(0, p.size(), 3):
		var x := p[i]
		var z := p[i + 2]
		g.v.append(Vector3(x, p[i + 1], z))
		g.n.append(Vector3(reg.altura(x - 2, z) - reg.altura(x + 2, z), 4.0, reg.altura(x, z - 2) - reg.altura(x, z + 2)).normalized() if c[0] == "asfalto" else Vector3.UP)
		g.u.append(Vector2(x, z))
		g.c.append(Color.WHITE)
	var t: PackedFloat32Array = cid.dados.slice(c[3], c[3] + c[4])
	for i in t.size():
		var j := base + int(t[i])
		g.i.append(j)
		if c[0] != "asfalto":
			pisar.append(g.v[j])

func _calcada(o: Obra, c: Array, pisar: PackedVector3Array) -> void:
	## Cada ponto: x, altura, z, para fora (x, z), metro da volta, altura do meio-fio, tem calçada.
	var g := o._grupo("calcada")
	var m := o._grupo("cimento")
	var d: PackedFloat32Array = cid.dados.slice(c[0], c[0] + c[1] * 8)
	var ant := []
	var voltas := []
	var cinza := Color(0.55, 0.54, 0.51)
	var piso := Color(0.53, 0.51, 0.47)
	var tatil := Color(0.44, 0.25, 0.20)
	for i in range(0, d.size(), 8):
		var p := Vector3(d[i], d[i + 1], d[i + 2])
		var n := Vector3(d[i + 3], 0, d[i + 4])
		var f := d[i + 6]
		var sobe := func(k: float) -> Vector3: return p + n * k + Vector3(0, lerpf(f, MEIO_FIO, smoothstep(0.15, 1.5, k)), 0)
		var l := [p - Vector3(0, 0.02, 0), sobe.call(0.0), sobe.call(0.17), sobe.call(1.75), sobe.call(2.05), sobe.call(CALCADA), p + n * CALCADA - Vector3(0, 1.3, 0)]
		if not ant.is_empty():
			var rampa: bool = f < 0.1 and ant[3] < 0.1
			var vira: bool = (l[1] - ant[0][1]).cross(n).y > 0.0
			_tira(m, ant[0][0], l[0], ant[0][1], l[1], -n, ant[1], d[i + 5], 0.0, 0.15, cinza, vira)
			_tira(m, ant[0][1], l[1], ant[0][2], l[2], Vector3.UP, ant[1], d[i + 5], 0.15, 0.32, cinza, vira)
			_tira(g, ant[0][2], l[2], ant[0][3], l[3], Vector3.UP, ant[1], d[i + 5], 0.17, 1.75, piso.lightened(0.12) if rampa else piso, vira)
			_tira(g, ant[0][3], l[3], ant[0][4], l[4], Vector3.UP, ant[1] * 1.6, d[i + 5] * 1.6, 0.0, 0.48, tatil, vira)
			_tira(g, ant[0][4], l[4], ant[0][5], l[5], Vector3.UP, ant[1], d[i + 5], 2.05, 2.9, piso, vira)
			_tira(m, ant[0][5], l[5], ant[0][6], l[6], n, ant[1], d[i + 5], 0.0, 1.45, cinza, vira)
		ant = [l, d[i + 5], n, f]
		voltas.append([l[0], l[1], l[3], l[5], l[6], f])
	_pisar_calcada(voltas, pisar)

func _pisar_calcada(l: Array, pisar: PackedVector3Array) -> void:
	## Para pisar, um trecho reto de calçada é uma peça só: a física paga por triângulo perto do carro.
	var a := 0
	while a < l.size() - 1:
		var b := a + 1
		while b + 1 < l.size() and l[b + 1][5] == l[a][5] and l[a][1].distance_squared_to(l[b + 1][1]) < 196.0 and _reto(l, a, b + 1):
			b += 1
		for q in [[0, 1], [1, 3], [3, 4]] if l[a][5] == MEIO_FIO and l[b][5] == MEIO_FIO else [[0, 1], [1, 2], [2, 3], [3, 4]]:
			pisar.append_array([l[a][q[0]], l[b][q[0]], l[b][q[1]], l[a][q[0]], l[b][q[1]], l[a][q[1]]])
		a = b

func _reto(l: Array, a: int, b: int) -> bool:
	for k in range(a + 1, b):
		for q in [1, 3]:
			var p: Vector3 = Geometry3D.get_closest_point_to_segment(l[k][q], l[a][q], l[b][q])
			if p.distance_squared_to(l[k][q]) > 0.0009:
				return false
	return true

func _tira(g: Obra.Grupo, a: Vector3, b: Vector3, a2: Vector3, b2: Vector3, n: Vector3, u0: float, u1: float, v0: float, v1: float, cor: Color, vira: bool) -> void:
	var k := g.v.size()
	g.v.append(a)
	g.v.append(b)
	g.v.append(b2)
	g.v.append(a2)
	for q in 4:
		g.n.append(n)
		g.c.append(cor)
	g.u.append(Vector2(u0, v0))
	g.u.append(Vector2(u1, v0))
	g.u.append(Vector2(u1, v1))
	g.u.append(Vector2(u0, v1))
	if vira:
		g.i.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	else:
		g.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

func _risco(o: Obra, i: int, a: float, b: float, lado: float, larg: float, cor: Color, sobe := 0.02) -> void:
	## Tinta no asfalto, acompanhando a curva.
	var n := maxi(1, ceili((b - a) / 3.0))
	var ant := []
	for k in n + 1:
		var d := lerpf(a, b, float(k) / n)
		var p := ruas.ponto([i, 1], d) + Vector3(0, sobe, 0)
		var w := ruas.direcao([i, 1], d).cross(Vector3.UP)
		var x := [p + w * (lado - larg / 2), p + w * (lado + larg / 2)]
		if not ant.is_empty():
			o.quad("tinta", ant[0], x[0], x[1], ant[1], cor)
		ant = x

func _pintura(o: Obra, f: Array) -> void:
	var i: int = f[0]
	var e: Dictionary = ruas.trechos[i]
	var a := maxf(f[1], _boca([i, 1]) + 3.4)
	var b := minf(f[2], e.comp - _boca([i, -1]) - 3.4)
	if b - a < 1.0:
		return
	if e.largura > 9.0:
		for l: float in [-0.16, 0.16]:
			_risco(o, i, a, b, l, 0.12, AMARELO)
	if e.tipo == "estrada":
		for l: float in [-1.0, 1.0]:
			_risco(o, i, a, b, l * (e.largura / 2 - 0.3), 0.12, BRANCO)
	var d := ceilf(a / 7.0) * 7.0
	while d + 2.8 < b:
		if e.largura <= 9.0:
			_risco(o, i, d, d + 2.8, 0.0, 0.13, AMARELO)
		elif e.largura >= 12.0:
			for l: float in [-3.95, 3.95]:
				_risco(o, i, d, d + 2.8, l, 0.13, BRANCO)
		d += 7.0

func _pedestre(o: Obra, f: Array) -> void:
	var e: Dictionary = ruas.trechos[f[0]]
	var p := ruas.ponto([f[0], 1], f[1]) + Vector3(0, 0.022, 0)
	var v := ruas.direcao([f[0], 1], f[1])
	var w := v.cross(Vector3.UP)
	var q := int((e.largura - 0.6) / 1.05)
	for k in q:
		var m: Vector3 = p + w * ((k + 0.5) * (e.largura - 0.5) / q - (e.largura - 0.5) / 2)
		o.quad("tinta", m - w * 0.27 - v * 1.2, m - w * 0.27 + v * 1.2, m + w * 0.27 + v * 1.2, m + w * 0.27 - v * 1.2, BRANCO)
	# faixa de parar, só na mão de quem chega
	var chega := -v * float(f[2])
	var r := chega.cross(Vector3.UP)
	var c := p - chega * 2.3
	o.quad("tinta", c + r * 0.3 - chega * 0.18, c + r * 0.3 + chega * 0.18, c + r * (e.largura / 2 - 0.3) + chega * 0.18, c + r * (e.largura / 2 - 0.3) - chega * 0.18, BRANCO)

func _remendos(o: Obra, f: Array) -> void:
	var i: int = f[0]
	var e: Dictionary = ruas.trechos[i]
	var r := RandomNumberGenerator.new()
	r.seed = i * 977 + int(f[1])
	var d: float = f[1] + r.randf_range(2.0, 14.0)
	while d < f[2] - 5.0:
		var l := r.randf_range(-e.largura / 2 + 1.0, e.largura / 2 - 1.0)
		if r.randf() < 0.22:
			o.peca("bueiro", ruas.ponto([i, 1], d, l) + Vector3(0, 0.005, 0), r.randf() * TAU)
		else:
			var c := r.randf_range(1.2, 4.5)
			var k := r.randf_range(0.62, 0.86)
			var larg := r.randf_range(0.8, 2.0)
			var a := ruas.ponto([i, 1], d, l) + Vector3(0, 0.012, 0)
			var b := ruas.ponto([i, 1], d + c, l) + Vector3(0, 0.012, 0)
			var w := ruas.direcao([i, 1], d).cross(Vector3.UP) * larg / 2
			o.quad("asfalto", a - w, b - w, b + w, a + w, Color(k, k, k * 1.02))
		d += r.randf_range(7.0, 24.0)

func _poste(o: Obra, i: int) -> void:
	var p: Array = cid.planta.postes[i]
	var em := Vector3(p[0], p[1], p[2])
	if p[6] > 0.5:
		o.solta("poste_ponte", Transform3D(Basis(Vector3.UP, p[3]), em))
		return
	var b := Basis(Vector3.UP, p[3])
	o.solta("poste", Transform3D(b, em))
	if i % 5 == 1:
		o.solta("trafo", Transform3D(b, em))
	o.em(em, p[3])
	o.colide(Vector3(0.28, 5, 0.28), Vector3(0, 2.5, 0))
	o.em(Vector3.ZERO)
	var q := int(p[4])
	if q < 0:
		return
	var s: Array = cid.planta.postes[q]
	if s[6] > 0.5:
		return
	var ate := Vector3(s[0], s[1], s[2])
	var c := Basis(Vector3.UP, s[3])
	var folga := em.distance_to(ate) * 0.022
	for l in [[8.25, -0.85, 1.0], [8.25, -0.3, 1.15], [8.25, 0.3, 0.95], [8.25, 0.85, 1.1], [7.32, -0.5, 1.4], [7.32, 0.5, 1.3], [6.35, -0.12, 1.9], [6.15, -0.12, 2.3]]:
		var x := Vector3(0.1, l[0], l[1])
		o.fio(em + b * x, ate + c * x, folga * l[2])
	if i % 3 == 0:  # ligação clandestina até a casa
		var casa := em - b.z * 4.6 + b.x * (2.0 - i % 5) + Vector3(0, 4.6, 0)
		o.fio(em + b * Vector3(0, 6.3, 0), casa, 0.25)
		o.fio(em + b * Vector3(0, 6.2, 0), casa + b.x * 0.4, 0.4)

func _semaforo(o: Obra, s: Array) -> void:
	o.em(s[1], s[2])
	o.peca("semaforo", Vector3.ZERO)
	o.colide(Vector3(0.24, 4, 0.24), Vector3(0, 2, 0))
	for q: Vector3 in [Vector3(0.245, 4.75, 2.5), Vector3(0.305, 2.75, 0)]:
		for c in 3:
			var p: Vector3 = q + Vector3(0, 0.29 - c * 0.29, 0)
			var uv := Vector2((s[4] + 0.5) / luzes.size(), (c + 0.5) / 3.0)
			for k in 4:  # disco de oito lados
				var a := TAU * k / 8
				var x := Vector3(0, cos(a), sin(a)) * 0.11
				var y := Vector3(0, cos(a + TAU / 8), sin(a + TAU / 8)) * 0.11
				o.quad("luz", p + x, p - y, p - x, p + y, Color.WHITE, [uv, uv, uv, uv])
	o.em(Vector3.ZERO)

func _placa(o: Obra, p: Array) -> void:
	o.em(p[1], p[2])
	if p[0] == "rua":
		o.peca("placa_rua", Vector3.ZERO)
		var s: Array = ruas.saem[p[3]]
		for k in 2:
			var nome := nome_da_rua(s[k][0])
			var v := ruas.direcao(s[k], _boca(s[k]) + 1.0).rotated(Vector3.UP, -p[2])
			var n := Vector3(-v.z, 0, v.x)
			for f: float in [1.0, -1.0]:
				o.placa(nome, Vector3(0, 2.72 - k * 0.26, 0) + n * f * 0.035, n * f, 1.05)
	else:
		o.placa(p[0], Vector3(0, 3.7, 0.08), Vector3.BACK, 3.4)
		o.caixa("ferro", Vector3(3.4, 1.0, 0.05), Vector3(0, 3.7, 0.03), Color(0.45, 0.46, 0.46))
		for x: float in [-1.2, 1.2]:
			o.vara("ferro", Vector3(x, -0.5, 0), Vector3(x, 4.1, 0), 0.10, Color(0.45, 0.46, 0.46))
			o.colide(Vector3(0.2, 3.5, 0.2), Vector3(x, 1.7, 0))
	o.em(Vector3.ZERO)

# ---------- ponte, viaduto natural e defensa ----------

func _beira(o: Obra, perto: Obra, f: Array) -> void:
	## Onde a rua fica bem acima do chão: tabuleiro, defensa e, sobre a água, guarda-corpo de concreto.
	var i: int = f[0]
	var e: Dictionary = ruas.trechos[i]
	var baia: bool = e.ponte and e.tipo == "rodovia"
	var meio: float = e.largura / 2
	var n := maxi(1, roundi((f[2] - f[1]) / 6.0))
	for k in n:
		var a := lerpf(f[1], f[2], float(k) / n)
		var b := lerpf(f[1], f[2], float(k + 1) / n)
		var m := (a + b) / 2
		for l: float in [-1.0, 1.0]:
			var fora := ruas.ponto([i, 1], m, l * (meio + (4.2 if e.tipo != "estrada" and not e.ponte else 2.2)))
			if fora.y - cid.regiao.altura(fora.x, fora.z) < 1.5:
				if e.tipo == "avenida":
					_mureta(o, i, a, b, l)
				continue
			if cid.marcos.no_canal(fora):
				continue
			var p := ruas.ponto([i, 1], a, l * (meio - 0.05))
			var q := ruas.ponto([i, 1], b, l * (meio - 0.05))
			if e.tipo != "estrada" and not e.ponte:
				p = ruas.ponto([i, 1], a, l * (meio + CALCADA - 0.1)) + Vector3(0, MEIO_FIO, 0)
				q = ruas.ponto([i, 1], b, l * (meio + CALCADA - 0.1)) + Vector3(0, MEIO_FIO, 0)
				if ruas.perto(p.lerp(q, 0.5), 20.0).trecho != i:
					continue
			if [p, p.lerp(q, 0.5), q].any(func(x): return _na_outra(x, i)):
				continue  # na esquina a mureta fecharia a rua que cruza
			var v := q - p
			var t := Transform3D(Basis.looking_at(v.normalized()), (p + q) / 2)
			o.t = t
			o.pe = p.y - 3.0
			var comp := v.length() + 0.05
			if e.ponte:
				o.caixa("cimento", Vector3(0.36, 1.7, comp), Vector3(0, -0.05, 0), CONCRETO)
				o.caixa("cimento", Vector3(0.46, 0.12, comp), Vector3(0, 0.84, 0), CONCRETO.lightened(0.08))
				o.vara("ferro", Vector3(0, 1.25, -comp / 2), Vector3(0, 1.25, comp / 2), 0.08, Color(0.70, 0.71, 0.70))
				o.vara("ferro", Vector3(0, 0.85, 0), Vector3(0, 1.25, 0), 0.07, Color(0.70, 0.71, 0.70))
				o.colide(Vector3(0.4, 3.0, comp), Vector3(0, 0.6, 0))
			else:
				o.caixa("ferro", Vector3(0.07, 0.32, comp), Vector3(0, 0.62, 0), Color(0.62, 0.63, 0.62))
				o.caixa("ferro", Vector3(0.10, 0.06, comp), Vector3(0, 0.62, 0), Color(0.48, 0.49, 0.49))
				o.caixa("ferro", Vector3(0.12, 1.4, 0.14), Vector3(0, 0.1, 0), Color(0.44, 0.45, 0.45))
				o.colide(Vector3(0.2, 1.6, comp), Vector3(0, 0.5, 0))
			o.em(Vector3.ZERO)
		if e.ponte:
			var c := ruas.ponto([i, 1], m)
			var chao := cid.regiao.altura(c.x, c.z)
			if c.y - chao < 1.5:
				continue
			var d := ruas.direcao([i, 1], m)
			o.em(c, atan2(d.x, d.z))
			o.caixa("cimento", Vector3(e.largura, 0.9, b - a + 0.1), Vector3(0, -0.6, 0), CONCRETO, 0.0, 44)
			o.caixa("cimento", Vector3(e.largura * 0.5, 0.8, b - a + 0.1), Vector3(0, -1.4, 0), CONCRETO.darkened(0.1), 0.0, 44)
			if int(a / 30.0) != int(b / 30.0) and (not baia or TORRES.all(func(x): return absf(x - m) > 20.0)):
				o.caixa("cimento", Vector3(e.largura * 0.72, 1.1, 1.9), Vector3(0, -2.2, 0), CONCRETO)
				for l: float in [-0.24, 0.24]:
					o.cilindro("cimento", 0.95, 0.85, c.y - chao - 1.5, Vector3(e.largura * l, chao - c.y - 1.0, 0), CONCRETO, 14, false)
			o.em(Vector3.ZERO)
	if baia:
		for d in TORRES:
			if d >= f[1] and d < f[2]:
				torre(o, d, "ferro")

func _na_outra(p: Vector3, i: int) -> bool:
	## p cai no asfalto, esquina redonda incluída, de outra rua que encontra esta?
	for n in [ruas.trechos[i].a, ruas.trechos[i].b]:
		if ruas.saem[n].size() < 3 or Vector2(p.x - ruas.nos[n].x, p.z - ruas.nos[n].z).length() > 40.0:
			continue
		for s in ruas.saem[n]:
			if s[0] != i:
				var q: Vector3 = ruas.trechos[s[0]].curva.get_closest_point(p)
				if Vector2(q.x - p.x, q.z - p.z).length() < ruas.trechos[s[0]].largura / 2 + 1.8:
					return true
	return false

func _mureta(o: Obra, i: int, a: float, b: float, l: float) -> void:
	## Na orla, o banco de concreto que separa a calçada da areia.
	var meio: float = ruas.trechos[i].largura / 2 + CALCADA - 0.2
	var longe := ruas.ponto([i, 1], (a + b) / 2, l * (meio + 9.0))
	if cid.terreno.cobre(longe.x, longe.z).b < 0.45 or cid.regiao.altura(longe.x, longe.z) < cid.regiao.mar or cid.ocupado(longe.x, longe.z):
		return
	var p := ruas.ponto([i, 1], a, l * meio) + Vector3(0, MEIO_FIO, 0)
	var q := ruas.ponto([i, 1], b, l * meio) + Vector3(0, MEIO_FIO, 0)
	var r := ruas.perto(p.lerp(q, 0.5), 20.0)
	if r.trecho != i or int(a / 6.0) % 7 == 3:  # de vez em quando, passagem para a praia
		return
	o.t = Transform3D(Basis.looking_at((q - p).normalized()), (p + q) / 2)
	o.pe = p.y
	var comp := p.distance_to(q) + 0.05
	o.caixa("cimento", Vector3(0.34, 0.62, comp), Vector3(0, 0.2, 0), Color(0.62, 0.60, 0.55))
	o.caixa("cimento", Vector3(0.48, 0.10, comp), Vector3(0, 0.54, 0), Color(0.68, 0.66, 0.61))
	o.colide(Vector3(0.36, 0.62, comp), Vector3(0, 0.24, 0))
	o.em(Vector3.ZERO)

func torre(o: Obra, d: float, mat: String) -> void:
	## Torre em A da ponte da baía, com os cabos até o guarda-corpo.
	var p := ruas.ponto([2, 1], d)
	var v := ruas.direcao([2, 1], d)
	o.em(p, atan2(v.x, v.z))
	var h := 46.0
	var meio: float = ruas.trechos[2].largura / 2 + 1.1
	for l: float in [-1.0, 1.0]:
		var pe_ := Vector3(l * (meio + 0.6), -13.0, 0)
		var joelho := Vector3(l * (meio + 0.6), 2.0, 0)
		var alto := Vector3(l * 1.7, h, 0)
		o.vara(mat, pe_, joelho, 2.4, LARANJA)
		o.vara(mat, joelho, alto, 1.9, LARANJA)
		if mat == "ferro":
			o.colide(Vector3(2.4, 16, 2.6), Vector3(l * (meio + 0.6), -5.0, 0))
	for y: float in [-1.6, 17.0, 34.0]:
		var l := lerpf(meio + 0.6, 1.7, clampf((y - 2.0) / (h - 2.0), 0.0, 1.0))
		o.caixa(mat, Vector3(l * 2.0, 1.5, 1.5), Vector3(0, y, 0), LARANJA)
	o.caixa(mat, Vector3(5.2, 2.2, 2.2), Vector3(0, h, 0), LARANJA)
	for l: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			for k in 10:
				var q := ruas.ponto([2, 1], d + s * (12.0 + k * 10.5), l * (meio - 1.0)) + Vector3(0, 0.9, 0)
				o.vara(mat, Vector3(l * 1.6, h - 1.0 - (9 - k) * 1.9, 0), o.t.affine_inverse() * q, 0.16 if mat == "ferro" else 0.4, LARANJA.lightened(0.15))
	o.em(Vector3.ZERO)

# ---------- semáforos ----------

func sinais() -> void:
	## Troca a cor das luzes. O verde é de quem manda no trânsito: ruas.aberto(). Um pouco por vez.
	var mudou := false
	for x in ceili(luzes.size() / 5.0):
		_vez = (_vez + 1) % luzes.size()
		var l: Array = luzes[_vez]
		var verde: bool = ruas.aberto(l[2])
		if l[3] == true and not verde:
			l[4] = ruas.t
		var amarelo: bool = not verde and ruas.t - l[4] < 1.8
		l[3] = verde
		for c in 3:
			var acesa: bool = [not verde and not amarelo, amarelo, verde][c]
			var cor: Color = [Color(1.0, 0.16, 0.12), Color(1.0, 0.72, 0.15), Color(0.2, 0.95, 0.4)][c]
			if not acesa:
				cor = cor.darkened(0.84)
			if absf(cores.get_pixel(_vez, c).get_luminance() - cor.get_luminance()) > 0.01:
				cores.set_pixel(_vez, c, cor)
				mudou = true
	if mudou:
		_tinta.update(cores)
