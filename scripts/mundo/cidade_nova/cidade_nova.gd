class_name CidadeNova
extends Cidade
## A região grande: terreno, ruas curvas e lotes, em ladrilhos de 120 m que carregam em volta de quem joga.
## Responde às mesmas perguntas que a Cidade em grade. O chão está em terreno.gd, as ruas em vias.gd, os
## prédios em casas.gd e os lugares com nome em marcos.gd. Todos usam obra.gd para construir.
## dados/regiao.json traz o desenho; assets/predios/planta.* traz o acabamento dele, já calculado.

const LADO := 120.0

var regiao: Regiao
var terreno: Terreno
var vias: Vias
var casas: Casas
var marcos: Marcos
var planta: Dictionary           ## assets/predios/planta.json
var dados: PackedFloat32Array    ## planta.bin: pontos, triângulos e o lugar de cada coisa
var dados_json: Dictionary       ## dados/cidade_nova.json
var reservas := {}               ## nome -> [x, z, giro em graus, frente, fundo]
var portas: Array[Vector3] = []  ## a calçada em frente às portas dos lugares em que se entra
var interiores := {}             ## lugares em que se entra: nome -> dados/interiores.json, mais w, d, piso e onde
var formas: Array = []           ## para o mapa: [PackedVector2Array, Color, tipo]
var _lotes := {}                 ## ladrilho -> lotes
var _celas := {}                 ## Vector2i de 20 m -> [lote, ...], para saber o que está ocupado
var _sem_mato: Array[PackedVector2Array] = []  ## pista de pouso e heliponto: capim não nasce ali
var _sem_mato_caixa: Array[Rect2] = []

func _um_ponto_so() -> void:
	## A planta às vezes põe dois pontos de ônibus colados (no atacadão, a 8 m). O segundo vai para
	## debaixo da terra, como a planta que fica no lugar da rampa da represa.
	var vistos: Array[Vector3] = []
	var qual := (planta.tipos as Array).find("ponto")
	for k in planta.ladrilhos.values():
		if not k.has("coisas"):
			continue
		for i in range(int(k.coisas[0]), int(k.coisas[0] + k.coisas[1] * 6), 6):
			if int(dados[i]) != qual:
				continue
			var p := Vector3(dados[i + 1], dados[i + 2], dados[i + 3])
			if vistos.any(func(x): return x.distance_to(p) < 15.0):
				dados[i + 2] -= 60.0
			else:
				vistos.append(p)

func _ready() -> void:
	_bulbo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_janela_acesa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_janela_acesa.albedo_texture = load("res://assets/predios/cortina.png")
	Obra.preparar(self)
	dados_json = JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade_nova.json"))
	planta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/predios/planta.json"))
	dados = FileAccess.get_file_as_bytes("res://assets/predios/planta.bin").to_float32_array()
	_um_ponto_so()
	reservas = dados_json.reservas
	_regiao()
	ruas = Ruas.da_regiao(regiao)
	rotas = ruas.rotas()
	colegio = Colegio.new()
	add_child(colegio)
	terreno = Terreno.new(self)
	vias = Vias.new(self)
	casas = Casas.new(self)
	marcos = Marcos.new(self)
	_interiores()
	_ancoras()
	for l in regiao.lotes:
		var k := ladrilho(l.em)
		if not _lotes.has(k):
			_lotes[k] = []
		_lotes[k].append(l)
		var c := Vector2i(floori(l.em.x / 20.0), floori(l.em.z / 20.0))
		if not _celas.has(c):
			_celas[c] = []
		_celas[c].append(l)
	_mapa()
	for a in Voo.areas():
		_sem_mato.append(a)
		var caixa := Rect2(a[0], Vector2.ZERO)
		for q in a:
			caixa = caixa.expand(q)
		_sem_mato_caixa.append(caixa)
	if not planta.ladrilhos.is_empty():  # a fábrica entrou depois na planta: as árvores de antes saem do terreno dela
		var q := reserva("fabrica", 1.5)
		_sem_mato.append(q)
		var caixa := Rect2(q[0], Vector2.ZERO)
		for v in q:
			caixa = caixa.expand(v)
		_sem_mato_caixa.append(caixa)
	terreno.planejar()
	vias.planejar()
	casas.planejar()
	marcos.planejar()
	terreno.agua()
	terreno.fundo()
	pedacos.carrega = dados_json.pedacos.carrega * (0.6 if Ajustes.leve else 1.0)  # no navegador, monta menos em volta
	pedacos.solta = dados_json.pedacos.solta * (0.65 if Ajustes.leve else 1.0)
	pedacos.agora = dados_json.pedacos.agora
	add_child(pedacos)
	var r := regiao.limites()
	for j in range(floori(r.position.y / LADO), ceili(r.end.y / LADO)):
		for i in range(floori(r.position.x / LADO), ceili(r.end.x / LADO)):
			var area := Rect2(i * LADO, j * LADO, LADO, LADO)
			if terreno.tem_terra(area) or vias.tem(Vector2i(i, j)):
				pedacos.registrar("ladrilho_%d_%d" % [i, j], area, _ladrilho.bind(Vector2i(i, j), area))
	pedacos.atualizar([nasce])
	_luzes_da_rua()

func _regiao() -> void:
	## A região com o acabamento: ladeira que carro sobe, chão que acompanha a rua, e mais lotes.
	regiao = Regiao.new()
	var b := FileAccess.get_file_as_bytes("res://assets/predios/altura.bin")
	for i in regiao._alt.size():
		regiao._alt[i] = b.decode_s16(i * 2) * 0.01
	for i in regiao.nos.size():
		regiao.nos[i].y = planta.altura_nos[i]
	for i in regiao.trechos.size():
		var t: Dictionary = regiao.trechos[i]
		var l: PackedVector3Array = t.pontos
		for k in l.size():
			l[k].y = planta.altura_ruas[i][k]
		t.pontos = l
		regiao.estradas[i].curva = Regiao._pelos(l)
	for l in regiao.lugares:
		l.em.y = regiao.altura(l.em.x, l.em.z)
	for n in regiao.ancoras:
		regiao.ancoras[n].y = regiao.altura(regiao.ancoras[n].x, regiao.ancoras[n].z)
	regiao.lotes = []
	for q in planta.lotes:
		var l := {"n": regiao.lotes.size(), "em": Vector3(q[0], q[6], q[1]), "frente": float(q[2]), "fundo": float(q[3]), "giro": deg_to_rad(q[4]), "bairro": q[5], "recuo": float(q[7]), "vao_e": float(q[8]), "vao_d": float(q[9]), "tras": float(q[10]), "rua_e": int(q[11]), "rua_d": int(q[12]), "baixo": float(q[13]), "alto_tras": float(q[14])}
		if not _reservado(l):
			regiao.lotes.append(l)

func _interiores() -> void:
	## Onde fica cada lugar de dados/interiores.json: numa reserva, ou no lugar da casa mais perto do ponto.
	interiores = Interiores.ler()
	for nome in interiores:
		var x: Dictionary = interiores[nome]
		if x.has("lote"):
			var de: Dictionary = {}
			for l in regiao.lotes:
				if l.bairro in ["Vila", "Centro", "Baixada"] and l.frente >= 9.0 and l.fundo >= 11.0 and not l.has("lugar") and (de.is_empty() or Vector2(l.em.x - x.lote[0], l.em.z - x.lote[1]).length() < Vector2(de.em.x - x.lote[0], de.em.z - x.lote[1]).length()):
					de = l
			de.lugar = nome
			x.w = de.frente - 0.06
			x.d = de.fundo
			x.base = de.em.y
			x.piso = 0.14
			x.onde = Transform3D(Basis(Vector3.UP, de.giro), de.em + Vector3(0, x.piso, 0))
		else:
			var r: Array = reservas[x.reserva]
			var b := Basis(Vector3.UP, deg_to_rad(r[2]))
			x.w = float(x.tam[0])
			x.d = float(x.tam[1])
			x.base = float(planta.planos[x.reserva])
			x.piso = 0.04 if planta.pisos.has(x.reserva) else 0.14
			x.onde = Transform3D(b, Vector3(r[0], x.base + x.piso, r[1]) + b * Vector3(0, 0, r[4] / 2.0 - x.recuo - x.d / 2))
		for n in x.get("ancoras", {}):
			var a: Array = x.ancoras[n]
			pontos[n] = x.onde * Vector3(a[0], a[1], a[2])
		for v in x.get("vaos", []):  # a calçada na frente de cada porta fica livre de banco e caçamba
			if v[4] in ["porta", "enrolar"]:
				portas.append(x.onde * Vector3(v[0], 0, x.d / 2 + 1.5))

func _reservado(l: Dictionary) -> bool:
	## Reserva nova vale na hora, mesmo antes de rodar planta.py de novo.
	var eu := Casas.canto(l, -0.2)
	for n in reservas:
		var r: Array = reservas[n]
		if Vector2(r[0] - l.em.x, r[1] - l.em.z).length() < (r[3] + r[4]) / 2.0 + 30.0 and not Geometry2D.intersect_polygons(eu, reserva(n)).is_empty():
			return true
	return false

func reserva(nome: String, folga := 0.0) -> PackedVector2Array:
	var r: Array = reservas[nome]
	return Casas.canto({"em": Vector3(r[0], 0, r[1]), "giro": deg_to_rad(r[2]), "frente": float(r[3]), "fundo": float(r[4])}, folga)

static func ladrilho(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / LADO), floori(p.z / LADO))

func _ladrilho(k: Vector2i, area: Rect2) -> Node3D:
	## Roda fora da linha principal: veja pedacos.gd.
	var n := Node3D.new()
	n.name = "ladrilho_%d_%d" % [k.x, k.y]
	var depois := []
	var y := regiao.altura(area.get_center().x, area.get_center().y)
	var caixote := AABB(Vector3(area.position.x - 12, y - 45, area.position.y - 12), Vector3(LADO + 24, 110, LADO + 24))
	var chao := Obra.new()     # sempre à vista
	var perto := Obra.new()    # casa inteira, com janela, grade e placa
	var longe := Obra.new()    # a mesma casa em caixa e cor
	var mato := Obra.new()
	var mato_longe := Obra.new()
	chao.sombra = false
	perto.sombra = false
	longe.sombra = false
	longe.so_sombra = true
	mato_longe.sombra = false
	perto.longe = Casas.LONGE
	longe.perto = Casas.LONGE
	mato.longe = Terreno.TROCA
	mato_longe.perto = Terreno.TROCA
	terreno.montar(chao, n, area)
	vias.montar(chao, perto, k)
	casas.montar(perto, longe, _lotes.get(k, []))
	marcos.montar_ladrilho(perto, longe, chao, k)
	terreno.plantas(mato, mato_longe, k)
	for o: Obra in [chao, perto, longe, mato, mato_longe]:
		o.caixote = caixote
		o.entrega(n, depois)
	terreno.capim(n, area, depois)
	n.set_meta("depois", depois)
	return n

func ocupado(x: float, z: float) -> bool:
	## Tem prédio ou piso de marco neste ponto?
	var c := Vector2i(floori(x / 20.0), floori(z / 20.0))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for l in _celas.get(c + Vector2i(i, j), []):
				var p: Vector3 = Basis(Vector3.UP, -l.giro) * (Vector3(x, l.em.y, z) - l.em)
				if absf(p.x) < l.frente / 2 + 0.2 and absf(p.z) < l.fundo / 2 + 0.6:
					return true
	for n in interiores:  # o que se entra e não está em lote: o capim furaria o piso
		var d: Dictionary = interiores[n]
		if absf(d.onde.origin.x - x) + absf(d.onde.origin.z - z) < d.w + d.d:
			var q: Vector3 = d.onde.affine_inverse() * Vector3(x, 0, z)
			if absf(q.x) < d.w / 2 + 0.2 and absf(q.z) < d.d / 2 + 0.6:
				return true
	return sem_mato(x, z) or piso_em(x, z) != INF

func sem_mato(x: float, z: float) -> bool:
	## Pista de pouso e heliponto (dados/aeronaves.json): nem capim, nem árvore, nem moita.
	for i in _sem_mato.size():
		if _sem_mato_caixa[i].has_point(Vector2(x, z)) and Geometry2D.is_point_in_polygon(Vector2(x, z), _sem_mato[i]):
			return true
	return false

func piso_em(x: float, z: float) -> float:
	## Altura do largo de um marco, ou INF.
	for n in planta.pisos:
		var r: Array = reservas[n]
		if absf(r[0] - x) + absf(r[1] - z) > r[3] + r[4]:
			continue
		var p: Vector3 = Basis(Vector3.UP, -deg_to_rad(r[2])) * Vector3(x - r[0], 0, z - r[1])
		if absf(p.x) < r[3] / 2.0 and absf(p.z) < r[4] / 2.0:
			return planta.pisos[n].y
	return INF

# ---------- lugares ----------

func _ancoras() -> void:
	## Os nomes são os da cidade em grade; o lugar vem de dados/cidade_nova.json. O que faltar lá cai na
	## calçada mais perto de onde ficava, porque as duas cidades ocupam o mesmo pedaço do mundo.
	var velha: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade.json"))
	for nome in velha.ancoras:
		if not dados_json.ancoras.has(nome):
			var l: Array = velha.ancoras[nome]
			pontos[nome] = calcada(Vector3(l[0], 0, l[-1]))
	for nome in dados_json.ancoras:
		var l: Array = dados_json.ancoras[nome]
		pontos[nome] = Vector3(l[0], chao(l[0], l[1]), l[1]) if l.size() == 2 else Vector3(l[0], l[1], l[2])
	pontos.merge(colegio.pontos, true)
	nasce = pontos[velha.nasce]
	acorda = pontos[velha.acorda]
	for l in dados_json.lugares:
		lugares.append({"nome": l.nome, "em": pontos[l.ancora], "tipo": l.tipo})
	for n in interiores:
		var x: Dictionary = interiores[n]
		if x.get("mapa", "") != "":
			lugares.append({"nome": x.nome, "em": x.onde * Vector3(0, 0, x.d / 2 + 1.5), "tipo": x.mapa})

func calcada(p: Vector3) -> Vector3:
	## O ponto de calçada mais perto.
	var r := ruas.perto(p, 400.0)
	if r.is_empty():
		return Vector3(p.x, regiao.altura(p.x, p.z), p.z)
	var s := [r.trecho, 1]
	var d := clampf(r.d, 9.0, maxf(9.0, ruas.trechos[r.trecho].comp - 9.0))
	var e: Dictionary = ruas.trechos[r.trecho]
	var sem: bool = e.tipo == "estrada" or e.ponte  # estrada não tem calçada: fica na beira do asfalto
	var meio: float = e.largura / 2 + (-0.8 if sem else Vias.CALCADA / 2)
	var dir := ruas.direcao(s, d).cross(Vector3.UP)
	return ruas.ponto(s, d, meio * (1.0 if (p - r.em).dot(dir) >= 0.0 else -1.0)) + Vector3(0, 0.0 if sem else Vias.MEIO_FIO, 0)

func chao(x: float, z: float) -> float:
	## Altura de quem pisa ali: calçada e rua ficam um pouco acima do terreno.
	return vias.altura(x, z)

func limites() -> Rect2:
	return regiao.limites()

func tamanho() -> Vector2:
	return regiao.tamanho

func dentro(p: Vector3, _folga := 0.0) -> bool:
	return regiao.na_terra(p)

func bairro(p: Vector3) -> String:
	if colegio.terreno.has_point(Vector2(p.x, p.z)):
		return "Colégio MDK"
	for l in dados_json.get("bairros", []):  # [nome, x, z, raio]: do menor para o maior
		if Vector2(p.x - l[1], p.z - l[2]).length() < l[3]:
			return l[0]
	return regiao.lugar_em(p)

func _mapa() -> void:
	## Formas para a tela do mapa, de baixo para cima, e o retângulo de cada nome.
	for c in regiao.costa:
		formas.append([c, Color(0.47, 0.60, 0.36), "terra"])
	for a in regiao.agua:
		formas.append([a, Color(0.28, 0.52, 0.62), "agua"])
	formas.append([PackedVector2Array([Vector2(110, -165), Vector2(310, -165), Vector2(310, -7.5), Vector2(110, -7.5)]), Color(0.52, 0.66, 0.40), "parque"])
	for n in reservas:
		var cor: Array = {"praca": [Color(0.78, 0.72, 0.60), "praca"], "lago": [Color(0.42, 0.60, 0.36), "parque"], "campo": [Color(0.66, 0.52, 0.36), "parque"], "quadra": [Color(0.55, 0.36, 0.30), "parque"], "cemiterio": [Color(0.50, 0.56, 0.44), "parque"]}.get(n, [Color(0.66, 0.60, 0.52), "praca"])
		formas.append([reserva(n), cor[0], cor[1]])
	var lado := PackedVector2Array()
	var volta := PackedVector2Array()
	for k in dados_json.canal.size():
		lado.append(Vector2(dados_json.canal[k][0] - 4.0, dados_json.canal[k][1]))
		volta.insert(0, Vector2(dados_json.canal[k][0] + 4.0, dados_json.canal[k][1]))
	formas.append([lado + volta, Color(0.28, 0.52, 0.62), "agua"])
	for l in dados_json.get("bairros", []):
		var r: float = l[3] * 0.8
		bairros.append([l[0], (l[1] - r) / P, (l[2] - r) / P, (l[1] + r) / P, (l[2] + r) / P])
	bairros.append(["Colégio MDK", 1.31, -1.97, 3.69, -0.09])

func _sinais_da_rua() -> void:
	ruas.t = _t
	vias.sinais()

func atualizar(dt: float, olho: Vector3, noite: float, medo: float) -> void:
	super(dt, olho, noite, medo)
	var k := 0.0 if apagao > 0.0 else noite  # no apagão do Danilo o letreiro apaga junto
	Obra.noite(k)
	Janelas.noite(k)
