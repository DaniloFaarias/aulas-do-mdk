class_name GenteLugares
extends Node3D
## Onde a gente para: ponto de ônibus, banco, roda de conversa, banca de rua e mesa de bar.
## Os lugares saem do desenho das ruas e dos pesos de dados/rotina.json, sempre os mesmos.
## Também moram aqui a mochila de quem vai para a aula e o cachorro de quem passeia.

const CHEGA := 85.0
const SAI := 105.0
const PELOS := [Color(0.62, 0.38, 0.17), Color(0.62, 0.38, 0.17), Color(0.13, 0.11, 0.10), Color(0.78, 0.74, 0.66)]  ## o caramelo é o mais comum
const FIO := Color(0.25, 0.08, 0.06)

var gente: Gente
var trama: Trama
var lista: Array = []         ## {tipo, q, s, em, fora, junto, aqui, pecas, quem}
var embarcaram := 0           ## para o robô
var _celas := {}              ## célula de 64 m -> índices
var _vivos := {}              ## índice -> true
var _estreito := {}           ## calçada -> onde há ponto coberto: quem passa vai pela beirada
static var _moldes := {}
static var _moveis := {}      ## o que o cenário já põe na calçada da região
static var _panos: Array[Material] = []

func _ready() -> void:
	trama = Trama.da(gente.cid)
	_aquecer()
	var nova := gente.cid is CidadeNova
	if nova:
		_do_cenario()
	if gente._transito:
		for l in gente._transito.linhas:
			for p in l.paradas:
				if not p.has("cenario") and lista.all(func(x): return x.tipo != "ponto" or x.em.distance_to(p.em) > 18.0):
					var s: int = p.s
					_por("ponto", s >> 1, 1 if s & 1 == 0 else -1, p.d if s & 1 == 0 else trama.comp[s] - p.d)
	var d: Dictionary = Rotina.dados().lugares
	var r := RandomNumberGenerator.new()
	for t in gente.cid.ruas.trechos.size():
		if not trama.tem_calcada(t) or not gente.cid.ruas.trechos[t].tipo in d.vias:
			continue
		r.seed = t * 7919 + 13
		var c := trama.comp[t * 2]
		for lado in [1, -1]:
			var s := 15.0 + r.randf() * 14.0
			while s < c - 15.0:
				var tipo := _sorteia(r, d.pesos) if nova else ("roda" if r.randf() < 0.35 else "nada")
				var em := trama.calcada(t, lado, s)
				var ladeira := absf(trama.calcada(t, lado, s + 2.0).y - trama.calcada(t, lado, s - 2.0).y) > 0.4
				if tipo != "nada" and not ladeira and _vago(em, 12.0) and gente.cid.pontos.values().all(func(x): return x.distance_to(em) > 7.0):
					_por(tipo, t, lado, s)
				s += d.vao * r.randf_range(0.8, 1.4)
	for i in lista.size():
		Transito._guarda(_celas, Transito._celula(lista[i].em, 64.0), i)

static func moveis(c: CidadeNova) -> Dictionary:
	## Tipo -> posições do que planta.py pôs na calçada; em "giro_", para onde cada um olha.
	if _moveis.is_empty():
		for tipo in ["ponto", "banco", "lixeira", "orelhao", "caixa_luz", "arvore_rua", "palmeira_rua", "cacamba", "blocos", "saco"]:
			_moveis[tipo] = []
			_moveis["giro_" + tipo] = []
		for q in c.planta.ladrilhos.values():
			if not q.has("coisas"):
				continue
			for i in range(int(q.coisas[0]), int(q.coisas[0] + q.coisas[1] * 6), 6):
				var tipo: String = c.planta.tipos[int(c.dados[i])]
				if _moveis.has(tipo):
					_moveis[tipo].append(Vector3(c.dados[i + 1], c.dados[i + 2], c.dados[i + 3]))
					_moveis["giro_" + tipo].append(c.dados[i + 4])
		_moveis.poste = c.planta.postes.map(func(p): return Vector3(p[0], p[1], p[2]))
	return _moveis

func _do_cenario() -> void:
	## Ponto e banco são os que já estão na rua; bar, só em frente a boteco e adega.
	var m := moveis(gente.cid)
	for tipo in ["ponto", "banco"]:
		for i in m[tipo].size():
			var p: Vector3 = m[tipo][i]
			var l := gente.na_calcada(p, 6.0)
			if l.is_empty():
				continue
			var g: float = m["giro_" + tipo][i] + (PI if tipo == "banco" else 0.0)
			var fora := -Vector3(sin(g), 0, cos(g))
			lista.append({"tipo": tipo, "q": l[0], "s": l[1], "em": p, "fora": fora, "junto": Vector3.UP.cross(fora), "pecas": null, "quem": [], "cenario": true})
			if tipo == "ponto":
				Transito._guarda(_estreito, l[0], l[1])
	for v in GenteLojas.vaos(gente.cid):
		if v.tipo != "bar" or v.repete:
			continue
		var l := gente.na_calcada(v.em, 9.0)
		if l.is_empty():
			continue
		for k in [0.0, 2.0, -2.0, 4.0, -4.0]:  # a mesa cabe onde não há poste nem lixeira
			var s := clampf(l[1] + k, 6.0, trama.comp[l[0].x * 2] - 6.0)
			if _vago(trama.calcada(l[0].x, l[0].y, s), 6.0):
				_por("bar", l[0].x, l[0].y, s)
				break

func _vago(em: Vector3, longe: float) -> bool:
	if lista.any(func(x): return x.em.distance_to(em) < longe):
		return false
	if gente.cid is CidadeNova:
		var m := moveis(gente.cid)
		for tipo in ["orelhao", "caixa_luz", "arvore_rua", "palmeira_rua", "cacamba", "blocos", "poste"]:
			if m[tipo].any(func(p): return p.distance_to(em) < 1.5):
				return false
	return true

func beira(q: Vector2i, s: float) -> float:
	## Quanto se chega para a rua ali; INF se a calçada está livre.
	for x in _estreito.get(q, []):
		if absf(x - s) < 3.4:
			return -1.05
	return INF

func _sorteia(r: RandomNumberGenerator, pesos: Dictionary) -> String:
	var soma := 0.0
	for k in pesos:
		soma += pesos[k]
	var x := r.randf() * soma
	for k in pesos:
		x -= pesos[k]
		if x <= 0.0:
			return k
	return "nada"

func _por(tipo: String, t: int, lado: int, s: float) -> void:
	var em := trama.calcada(t, lado, s)
	var fora := em - trama.ponto(t * 2, s)   # da rua para as casas
	fora.y = 0.0
	fora = fora.normalized()
	lista.append({"tipo": tipo, "q": Vector2i(t, lado), "s": s, "em": em, "fora": fora, "junto": Vector3.UP.cross(fora), "pecas": null, "quem": []})

func aberto(tipo: String) -> bool:
	var h := Rotina.hora
	if gente.ceu.madrugada():
		return false
	if tipo == "ponto":
		return h > 5.5
	return Rotina.dentro([Rotina.dados().lugares[tipo]], h)

func atualizar(js: Array, enche: bool) -> void:
	var perto := {}
	for j in js:
		var m := Transito._celula(j.global_position, 64.0)
		for x in range(-2, 3):
			for z in range(-2, 3):
				for i in _celas.get(m + Vector2i(x, z), []):
					perto[i] = minf(perto.get(i, INF), lista[i].em.distance_to(j.global_position))
	for i in _vivos.keys():
		var l: Dictionary = lista[i]
		var d: float = perto.get(i, INF)
		if d > SAI or (not aberto(l.tipo) and not l.tipo in ["ponto", "banco"] and (d > 60.0 or not gente._na_tela(l.em, 90.0))):
			if l.pecas:
				l.pecas.queue_free()
			l.pecas = null
			for p in l.quem:
				if is_instance_valid(p.no) and not p.fixo.is_empty():
					p.some = true
			l.quem = []
			_vivos.erase(i)
		elif not aberto(l.tipo):
			for p in l.quem:
				if is_instance_valid(p.no) and not p.fixo.is_empty():
					gente._largar_lugar(p)
			l.quem = []
		elif randf() < 0.03 and not gente._na_tela(l.em, 80.0) and not l.quem.any(func(p): return is_instance_valid(p.no) and not p.fixo.is_empty()):
			_povoar(l, js)  # todo mundo já foi: aparece outra turma
	var nasceu := 0
	var fila := perto.keys()
	fila.sort_custom(func(a, b): return perto[a] < perto[b])
	for i in fila:
		var l: Dictionary = lista[i]
		if perto[i] > CHEGA or _vivos.has(i) or (nasceu >= 1 and not enche):
			continue
		if not enche and gente._na_tela(l.em, 70.0):
			continue
		var abre := aberto(l.tipo)
		if l.tipo == "roda" and _cheio(js):
			continue
		if abre or l.tipo in ["ponto", "banco"]:
			_vivos[i] = true
			nasceu += 1
			_montar(l)
			if abre:
				_povoar(l, js)

func _montar(l: Dictionary) -> void:
	if l.tipo == "roda" or l.has("cenario"):
		return
	if not _moldes.has(l.tipo):
		_moldes[l.tipo] = _molde(l.tipo)
	var n: Node3D = _moldes[l.tipo].duplicate()
	n.position = l.em
	n.rotation.y = atan2(-l.fora.x, -l.fora.z)   # +z da peça olha para a rua
	add_child(n)
	l.pecas = n

func _cheio(js: Array) -> bool:
	## Parte da gente fica parada nos lugares; o resto é para andar.
	var cabe := roundi(Rotina.quantos("gente", Rotina.hora, "avenida", "") * 0.55 * js.size())
	return gente.lista.filter(func(p): return not p.fixo.is_empty()).size() >= cabe

func _povoar(l: Dictionary, js: Array) -> void:
	if gente.espelho or not l.tipo in ["ponto", "bar"] and _cheio(js):
		return
	l.quem = []
	match l.tipo:
		"ponto":
			var n := randi_range(1, 4)
			for i in n:
				if i == 0:
					_senta(l, 0.0 if l.has("cenario") else -0.4, 0.36 if l.has("cenario") else 0.92)
				else:
					_em_pe(l, -1.0 + i * 0.8, randf_range(-0.7, -0.4) - (0.0 if not l.has("cenario") else 0.15), -l.fora, ["telefone", "parado", "bracos"].pick_random())
		"banco":
			var z := -0.05 if l.has("cenario") else 0.95
			_senta(l, -0.4, z)
			if randf() < 0.6:
				_senta(l, 0.42, z)
		"roda":
			var n := randi_range(2, 4)
			var gira := randf() * TAU
			for i in n:
				var v := Vector3(cos(gira + TAU * i / n), 0, sin(gira + TAU * i / n)) * (0.42 + n * 0.06)
				_em_pe(l, v.dot(l.junto), 0.62 + v.dot(l.fora) * 0.8, -v, "conversa" if randf() < 0.75 else "bracos")
		"banca":
			_em_pe(l, 0.95, 0.75, -l.fora, "bracos")
			if randf() < 0.6:
				_em_pe(l, -0.1, -0.15, l.fora, "conversa")
		"bar":
			for m in [-1.45, 1.45]:
				for lado in [-1.0, 1.0]:
					if randf() < 0.85:
						_senta(l, m + lado * 0.62, 0.86, l.junto * -lado)
			if randf() < 0.7:
				_em_pe(l, 0.0, 0.5, -l.fora, "conversa")

func _alguem(l: Dictionary, ao_lado: float, para_fora: float, olha: Vector3, senta: bool, jeito: String) -> Dictionary:
	var p := gente._novo(l.q, l.s, "gente_%d" % randi_range(1, 12), 0.0, {"idade": ["jovem", "adulto", "adulto", "idoso"].pick_random()} if l.tipo == "bar" else {})
	var desce := trama.calcada(l.q.x, l.q.y, l.s + 1.0) - trama.calcada(l.q.x, l.q.y, l.s - 1.0)
	var y := desce.y / 2.0 * ao_lado * signf(desce.dot(l.junto))
	p.fixo = {"em": l.em + l.junto * ao_lado + l.fora * para_fora + Vector3(0, y, 0), "giro": atan2(olha.x, olha.z), "senta": senta}
	p.anim.parado = jeito
	p.lugar = l.tipo
	p.no.global_position = p.fixo.em
	p.no.rotation.y = p.fixo.giro
	p.no.reset_physics_interpolation()
	l.quem.append(p)
	return p

func _em_pe(l: Dictionary, ao_lado: float, para_fora: float, olha: Vector3, jeito: String) -> void:
	_alguem(l, ao_lado, para_fora, olha, false, jeito)

func _senta(l: Dictionary, ao_lado: float, para_fora: float, olha := Vector3.ZERO) -> void:
	_alguem(l, ao_lado, para_fora, -l.fora if olha == Vector3.ZERO else olha, true, "parado")

func embarcar(onibus: Carro, ponto: Vector3) -> void:
	## O ônibus encostou: quem esperava sobe pela porta, e às vezes alguém desce.
	for i in _vivos:
		var l: Dictionary = lista[i]
		if l.tipo != "ponto" or l.em.distance_to(ponto) > 14.0:
			continue
		var porta: Vector3 = onibus.global_position + onibus.global_basis.x * (onibus.dados.W / 2 + 0.2) - onibus.global_basis.z * (onibus.dados.L / 2 - 1.6)
		porta.y = l.em.y
		for p in l.quem:
			if is_instance_valid(p.no) and not p.fixo.is_empty() and p.medo <= 0.0:
				p.fixo = {}
				p.v = 1.7
				p.vai = [porta]
				p.some_no_fim = true
				embarcaram += 1
		l.quem = []
		if gente.lista.size() < 60:
			for k in randi_range(0, 2):
				var p := gente._novo(l.q, l.s + 2.0 * k, "gente_%d" % randi_range(1, 12), 0.0)
				p.no.global_position = porta
				p.no.reset_physics_interpolation()
				p.vai = [gente._calcada(p.q, p.s)]
		_vivos[i] = true
		get_tree().create_timer(25.0, true, true).timeout.connect(_volta_gente.bind(i))
		return

func _volta_gente(i: int) -> void:
	## O ponto esvaziou: dali a pouco chega mais gente, vindo pela calçada.
	if not _vivos.has(i) or not lista[i].quem.is_empty() or not aberto("ponto"):
		return
	var l: Dictionary = lista[i]
	for k in randi_range(1, 3):
		var p := gente._novo(l.q, l.s + randf_range(22.0, 34.0) * [1, -1].pick_random(), "gente_%d" % randi_range(1, 12), 0.0)
		if gente._na_tela(p.no.global_position, 60.0):
			p.some = true
			continue
		var em: Vector3 = l.em + l.junto * (-0.8 + k * 0.8) - l.fora * 0.5
		p.vai = [em]
		p.fixo_no_fim = {"em": em, "giro": atan2(-l.fora.x, -l.fora.z), "senta": false}
		p.lugar = "ponto"
		l.quem.append(p)

# ---------- as peças ----------

func _aquecer() -> void:
	## Faz já todo material e molde daqui. O estoque de Texturas é um só, e quem monta os pedaços do mundo
	## noutra linha lê dele: material novo no meio da montagem pode derrubar o jogo. Espera quem está montando.
	for p in gente.cid.pedacos._tudo.values():
		while p.tarefa >= 0 and not WorkerThreadPool.is_task_completed(p.tarefa):
			OS.delay_msec(1)
	for tipo in ["ponto", "banco", "banca", "bar"]:
		if not _moldes.has(tipo):
			_moldes[tipo] = _molde(tipo)
	for cor in PELOS + [FIO, TransitoEfeitos.BAU]:
		Texturas.liso(cor)
	var no := Node3D.new()
	mochila(no)
	no.free()

func _molde(tipo: String) -> Node3D:
	## x acompanha a rua, +z olha para ela. A calçada vai de -1,45 a 1,45.
	var n := Node3D.new()
	var c := Construtor.new()
	c.camada = 16
	var ferro := Texturas.material("metal", 1.0, Color(0.45, 0.48, 0.50))
	var tabua := Texturas.material("madeira", 1.0, Color(0.95, 0.80, 0.62))
	match tipo:
		"ponto":
			var azul := Texturas.liso(Color(0.10, 0.27, 0.52), 0.5)
			for x in [-1.35, 1.35]:
				c.caixa(Vector3(0.09, 2.3, 0.09), Vector3(x, 1.15, -1.32), ferro)
				c.caixa(Vector3(0.06, 0.06, 1.35), Vector3(x, 2.28, -0.72), ferro, false)
			c.caixa(Vector3(3.1, 0.09, 1.6), Vector3(0, 2.36, -0.68), Texturas.material("zinco", 0.6, Color(0.55, 0.66, 0.74)), false)
			c.caixa(Vector3(2.6, 0.95, 0.04), Vector3(0, 1.45, -1.33), Texturas.liso(Color(0.62, 0.70, 0.72), 0.25), false)
			for k in 3:
				c.caixa(Vector3(2.2, 0.05, 0.12), Vector3(-0.1, 0.44, -0.98 - k * 0.14), tabua, false)
			c.caixa(Vector3(0.07, 0.42, 0.34), Vector3(-1.0, 0.21, -1.12), ferro, false)
			c.caixa(Vector3(0.07, 0.42, 0.34), Vector3(0.8, 0.21, -1.12), ferro, false)
			c.colisor(Vector3(2.3, 0.45, 0.4), Vector3(-0.1, 0.22, -1.12))
			c.cilindro(0.045, 0.045, 2.7, Vector3(2.0, 0, 1.1), ferro)
			c.caixa(Vector3(0.62, 0.62, 0.12), Vector3(2.0, 2.5, 1.1), azul, false)
			for q in [0.0, PI]:
				var t := Label3D.new()
				t.text = "ÔNIBUS\nCIRCULAR"
				t.font_size = 40
				t.pixel_size = 0.0028
				t.outline_size = 0
				t.position = Vector3(2.0, 2.5, 1.1) + Vector3(0, 0, 0.065).rotated(Vector3.UP, q)
				t.rotation.y = q
				t.visibility_range_end = 45.0
				n.add_child(t)
		"banco":
			for x in [-0.72, 0.72]:
				c.caixa(Vector3(0.09, 0.42, 0.42), Vector3(x, 0.21, -1.08), Texturas.material("cimento", 0.8))
			for k in 3:
				c.caixa(Vector3(1.8, 0.05, 0.13), Vector3(0, 0.44, -0.93 - k * 0.15), tabua, false)
			for k in 2:
				c.caixa(Vector3(1.8, 0.13, 0.04), Vector3(0, 0.66 + k * 0.18, -1.34 - k * 0.03), tabua, false)
			c.colisor(Vector3(1.8, 0.45, 0.45), Vector3(0, 0.22, -1.08))
		"banca":
			var pano := Texturas.liso(Color(0.80, 0.22, 0.14))
			var claro := Texturas.liso(Color(0.93, 0.90, 0.82))
			c.caixa(Vector3(1.25, 0.6, 0.72), Vector3(0, 0.62, -0.82), Texturas.material("zinco", 1.0, Color(0.95, 0.93, 0.88)))
			c.caixa(Vector3(1.4, 0.05, 0.84), Vector3(0, 0.95, -0.82), tabua, false)
			c.caixa(Vector3(1.3, 0.16, 0.02), Vector3(0, 0.80, -0.44), pano, false)
			for x in [-0.45, 0.45]:
				c.caixa(Vector3(0.07, 0.34, 0.07), Vector3(x, 0.17, -0.58), ferro, false)
				c.caixa(Vector3(0.07, 0.34, 0.07), Vector3(x, 0.17, -1.06), ferro, false)
			c.cilindro(0.028, 0.028, 1.3, Vector3(0, 0.95, -0.95), ferro)
			for i in 8:  # guarda-sol em gomos
				var a := TAU * i / 8
				var b := TAU * (i + 1) / 8
				var p := Vector3(cos(a) * 1.15, 1.95, -0.95 + sin(a) * 1.15)
				var q := Vector3(cos(b) * 1.15, 1.95, -0.95 + sin(b) * 1.15)
				var topo := Vector3(0, 2.36, -0.95)
				c.quad(pano if i % 2 else claro, topo, p, q, topo)
				c.quad(pano if i % 2 else claro, topo, q, p, topo)
			for i in 5:  # o que ele vende: fruta e garrafa
				c.bola(0.085, Vector3(-0.45 + i * 0.13, 1.05, -0.72 - i % 2 * 0.13), Texturas.liso([Color(0.88, 0.45, 0.08), Color(0.80, 0.68, 0.12), Color(0.35, 0.55, 0.15)][i % 3], 0.6))
				c.cilindro(0.04, 0.03, 0.24, Vector3(0.2 + i * 0.09, 0.975, -0.75), Texturas.liso([Color(0.12, 0.36, 0.20), Color(0.45, 0.22, 0.08)][i % 2], 0.3))
		"bar":
			var amarelo := Texturas.liso(Color(0.86, 0.66, 0.12), 0.5)
			var vidro := Texturas.liso(Color(0.30, 0.17, 0.06), 0.2)
			for x in [-1.45, 1.45]:
				c.caixa(Vector3(0.66, 0.04, 0.66), Vector3(x, 0.66, -0.98), amarelo, false)
				for a in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					c.caixa(Vector3(0.035, 0.66, 0.035), Vector3(x + a.x * 0.27, 0.33, -0.98 + a.y * 0.27), ferro, false)
				c.colisor(Vector3(0.6, 0.68, 0.6), Vector3(x, 0.34, -0.98))
				c.cilindro(0.038, 0.034, 0.17, Vector3(x + 0.05, 0.68, -0.9), vidro)
				c.cilindro(0.034, 0.014, 0.09, Vector3(x + 0.05, 0.85, -0.9), vidro)
				c.cilindro(0.03, 0.034, 0.1, Vector3(x - 0.16, 0.68, -1.05), Texturas.liso(Color(0.86, 0.72, 0.36), 0.3))
				for lado in [-1.0, 1.0]:
					var cad := MeshInstance3D.new()
					cad.mesh = Texturas.objeto("plastic_monobloc_chair_01")
					cad.position = Vector3(x + lado * 0.66, 0, -0.9)
					cad.rotation.y = -lado * PI / 2
					cad.scale = Vector3.ONE * 0.92
					cad.visibility_range_end = 90.0
					n.add_child(cad)
	c.terminar(n, 110.0)
	return n

func mochila(no: Node3D) -> void:
	if _panos.is_empty():
		for cor in [Color(0.13, 0.25, 0.50), Color(0.62, 0.14, 0.13), Color(0.16, 0.38, 0.22), Color(0.35, 0.18, 0.42)]:
			_panos.append(Texturas.liso(cor))
	var pano: Material = _panos.pick_random()
	if not _moldes.has("mochila"):
		var c := Construtor.new()
		var base := Texturas.liso(Color.WHITE)
		c.caixa(Vector3(0.36, 0.42, 0.2), Vector3(0, 0.80, -0.27), base, false)
		c.caixa(Vector3(0.28, 0.2, 0.09), Vector3(0, 0.72, -0.39), base, false)
		var n := Node3D.new()
		c.terminar(n, 60.0)
		_moldes.mochila = n
	var m: Node3D = _moldes.mochila.duplicate()
	for x in m.get_children():
		if x is MeshInstance3D:
			x.material_override = pano
	no.add_child(m)

func cachorro(p: Dictionary) -> void:
	## Vai na coleira, preso no dono: anda e vira junto com ele. Modelo do Quaternius (CC0).
	var n: Node3D = (load("res://assets/objetos/cachorro.fbx") as PackedScene).instantiate()
	n.scale = Vector3.ONE * randf_range(0.075, 0.1)
	n.position = Vector3(0.5, 0, 0.55)
	var qual: int = p.get("pelo", randi() % PELOS.size())
	p.pelo = qual
	var pelo := Texturas.liso(PELOS[qual])
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = pelo
		m.visibility_range_end = 80.0
	p.no.add_child(n)
	var a: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	for nome in a.get_animation_list():
		a.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	a.play("DogArmature|Walking", -1, 2.0)
	p.cao = a
	var fio := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.015, 0.015, 0.62)
	fio.mesh = b
	fio.material_override = Texturas.liso(FIO)
	fio.transform = Transform3D(Basis.looking_at(Vector3(0.22, -0.2, 0.55)), Vector3(0.36, 0.5, 0.33))
	fio.visibility_range_end = 40.0
	p.no.add_child(fio)

func _exit_tree() -> void:
	for k in _moldes:
		_moldes[k].free()
	_moldes.clear()
