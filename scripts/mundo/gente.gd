class_name Gente
extends Node3D
## Pedestres de dia e inspetores na madrugada, sempre em volta de quem joga.
## Cada um anda numa calçada: q = (trecho da rua, lado) e s = metros desde o começo do trecho.
## Na quina passa para a calçada vizinha; para o outro lado, só pela faixa, com o sinal fechado.

const ANEL := 35.95   ## distância do meio da quadra até onde se anda na calçada, na cidade em grade
const LONGE := 105.0
const PERTO := 35.0

var cid: Cidade
var foco: Personagem
var ceu: Ceu
var lista: Array = []       ## [{no, anim, q, s, sent, v, medo, fora, para, vai, fixo...}]
var inspetores: Array[Inspetor] = []
var trama: Trama
var lugares: GenteLugares
var lojas: GenteLojas       ## só na região
var custo := 0.0            ## microssegundos por quadro
var _transito: Transito
var _conta := 0.0
var _quadro := 0
var _correndo: Array = []   ## carros que podem pegar alguém: [posição, frente, lado, velocidade, motorista]
var _enche := 2
var _onde := {}
var _casas := {}            ## célula de 40 m -> lotes, para sair pela porta

func _ready() -> void:
	var p := get_parent()
	_transito = p.transito if p is Jogo else null

func _preparar() -> void:
	trama = Trama.da(cid)
	if cid is CidadeNova:
		lojas = GenteLojas.new()
		lojas.cid = cid
		lojas.gente = self
		add_child(lojas)
	lugares = GenteLugares.new()
	lugares.gente = self
	add_child(lugares)
	if cid is CidadeNova:
		for l in cid.regiao.lotes:
			Transito._guarda(_casas, Transito._celula(l.em, 40.0), l)
	if _transito and _transito.efeitos:
		_transito.efeitos.chegou_no_ponto.connect(lugares.embarcar)

func olhos() -> Array:
	return _transito.olhos() if _transito else [foco]

func atualizar(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	Rotina.passar(ceu.hora)
	if not trama:
		_preparar()
	_quadro += 1
	var js := olhos()
	_ver_carros(js)
	for i in range(lista.size() - 1, -1, -1):
		var p: Dictionary = lista[i]
		if not is_instance_valid(p.no) or p.get("some", false):
			if is_instance_valid(p.no):
				p.no.queue_free()
			lista.remove_at(i)
			continue
		# de longe, um em cada três quadros: ninguém percebe
		p.junta = p.get("junta", 0.0) + dt
		if p.perto or (i + _quadro) % 3 == 0:
			_andar(p, p.junta)
			p.junta = 0.0
	_conta -= dt
	if _conta <= 0.0:
		_conta = 0.2
		_povoar(js)
		_madrugada(js)
	custo = lerpf(custo, Time.get_ticks_usec() - t0, 0.05)

func _ver_carros(js: Array) -> void:
	_correndo.clear()
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		if absf(c.velocidade) > 4.0 and not (_transito and _transito._ia.has(c) and _transito._ia[c].trilho):
			_correndo.append([c.global_position, -c.global_basis.z, c.global_basis.x, c.velocidade, c.motorista])

# ---------- quem existe ----------

func _povoar(js: Array) -> void:
	for j in js:
		var agora: Vector3 = j.global_position
		if not _onde.has(j) or _onde[j].distance_to(agora) > 40.0:
			_enche = 3
		_onde[j] = agora
	var teto := {}
	var conta := {}
	for j in js:
		var r := cid.ruas.perto(j.global_position, 90.0)
		teto[j] = 0 if ceu.madrugada() else Rotina.quantos("gente", Rotina.hora, cid.ruas.trechos[r.trecho].tipo if not r.is_empty() else "longe", cid.bairro(j.global_position))
	for p in lista:
		var onde: Vector3 = p.no.global_position
		var d := INF
		var dono = js[0]
		for j in js:
			var e: float = j.global_position.distance_to(onde)
			if e < d:
				d = e
				dono = j
		p.perto = d < 30.0
		p.anim.suave = p.perto
		conta[dono] = conta.get(dono, 0) + 1
		var sobra: bool = conta[dono] > teto[dono] and (not p.has("escola") or ceu.madrugada()) and (d > 30.0 or ceu.madrugada() and d > 12.0) and not _na_tela(onde, 70.0)
		if d > LONGE or sobra or (ceu.madrugada() and d > 30.0):
			p.some = true
	lugares.atualizar(js, _enche > 0)
	if lojas:
		lojas.atualizar(js)
	for j in js:
		for k in (10 if _enche > 0 else 1):
			if conta.get(j, 0) < teto[j] and _nascer(j.global_position):
				conta[j] = conta.get(j, 0) + 1
	_saida(js)
	_enche = maxi(0, _enche - 1)

func _na_tela(p: Vector3, longe: float) -> bool:
	return _transito != null and _transito.na_tela(p, longe)

func _lugar(q: Vector2i, s: float) -> Array:
	## Ponto da calçada e a direção de caminhada. Na grade, q é a quadra e s vai de 0 a 4 em volta dela.
	if cid is CidadeNova:
		return [_calcada(q, s), Trama.da(cid).rumo(q.x * 2, s)]
	var c := cid.centro(q.x, q.y)
	var l := int(s) % 4
	var k := (fposmod(s, 1.0) * 2.0 - 1.0) * ANEL
	match l:
		0: return [c + Vector3(k, 0, ANEL), Vector3.RIGHT]
		1: return [c + Vector3(ANEL, 0, -k), Vector3.FORWARD]
		2: return [c + Vector3(-k, 0, -ANEL), Vector3.LEFT]
	return [c + Vector3(-ANEL, 0, k), Vector3.BACK]

func _calcada(q: Vector2i, s: float) -> Vector3:
	return trama.calcada(q.x, q.y, s)

func na_calcada(p: Vector3, longe := 90.0) -> Array:
	## [q, s] da calçada mais perto de p. Vazio se por ali não há calçada.
	if not trama:
		_preparar()
	var melhor := []
	var d := longe
	var c := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
	var vistos := {}
	for x in range(-2, 3):
		for z in range(-2, 3):
			for t in cid.ruas._celas.get(c + Vector2i(x, z), []):
				if vistos.has(t) or not trama.tem_calcada(t):
					continue
				vistos[t] = true
				var s := trama._curvas[t].get_closest_offset(p)
				s = clampf(s, minf(trama.quina(t * 2, 1).a, trama.quina(t * 2, -1).a), trama.comp[t * 2] - minf(trama.quina(t * 2 + 1, 1).a, trama.quina(t * 2 + 1, -1).a))
				for lado in [1, -1]:
					var e := trama.calcada(t, lado, s).distance_to(p)
					if e < d:
						d = e
						melhor = [Vector2i(t, lado), s]
	return melhor

func _nascer(o: Vector3) -> bool:
	for tenta in 6:
		var a := randf() * TAU
		var r := randf_range(PERTO, 88.0)
		var m := o + Vector3(cos(a), 0, sin(a)) * r
		var ali: Array = cid.ruas._celas.get(Vector2i(floori(m.x / 40.0), floori(m.z / 40.0)), [])
		if ali.is_empty():
			continue
		var t: int = ali.pick_random()
		if not trama.tem_calcada(t) or trama.comp[t * 2] < 24.0:
			continue
		m.y = trama.ponto(t * 2, trama.comp[t * 2] / 2).y
		var s := clampf(trama._curvas[t].get_closest_offset(m) + randf_range(-8.0, 8.0), 9.0, trama.comp[t * 2] - 9.0)
		var q := Vector2i(t, [1, -1].pick_random())
		var p := _calcada(q, s)
		var d := Transito.longe_de(p, olhos())
		if d < PERTO or d > 95.0:
			continue
		var porta := _porta(p) if randf() < Rotina.dados().de_casa else Vector3.INF
		if _enche == 0 and porta == Vector3.INF and _na_tela(p, 75.0):
			continue
		var x := _novo(q, s, "gente_%d" % randi_range(1, 12), 0.0)
		if porta != Vector3.INF and _enche == 0:  # saiu de casa
			x.no.global_position = porta
			x.vai = [p]
			x.no.reset_physics_interpolation()
		x.beira = _passo_de_lado()  # nem todos na mesma linha
		_escola(x, o)
		if randf() < Rotina.dados().cachorro and not x.has("escola"):
			lugares.cachorro(x)
		return true
	return false

func _passo_de_lado() -> float:
	return randf_range(-0.15, 0.85) if cid is CidadeNova else randf_range(-0.65, 0.15)  # na região, poste e lixeira ficam junto ao meio-fio

func _porta(p: Vector3) -> Vector3:
	## A porta de um lote ali perto que dá para esta calçada.
	var c := Transito._celula(p, 40.0)
	for x in range(-1, 2):
		for z in range(-1, 2):
			for l in _casas.get(c + Vector2i(x, z), []):
				var f := Vector3(sin(l.giro), 0, cos(l.giro))
				var e: Vector3 = l.em + f * (l.fundo / 2 + 0.1)
				if Vector2(e.x - p.x, e.z - p.z).length() < 6.0 and f.dot(p - e) > 0.3:
					return Vector3(e.x, p.y, e.z)
	return Vector3.INF

func _escola(x: Dictionary, o: Vector3) -> void:
	## De manhã, parte de quem aparece perto do colégio é aluno indo para a aula; na saída, vai embora.
	var d: Dictionary = Rotina.dados().colegio
	var portao: Vector3 = cid.pontos["portao_colegio"]
	if portao.distance_to(o) > d.longe or randf() > d.parte:
		return
	if Rotina.dentro([d.entra], Rotina.hora):
		x.escola = "vai"
		x.v = randf_range(1.5, 2.0)
		var r := trama.achar(portao, 200.0)
		if not r.is_empty():  # já sai para o lado certo
			var c := trama.custos(r[0] >> 1, r[1])
			var t: int = x.q.x
			x.sent = signf(r[1] - x.s) if t == r[0] >> 1 else (1.0 if trama.comp[t * 2] - x.s + c[trama.ate[t * 2]] < x.s + c[trama.de[t * 2]] else -1.0)
		_crianca(x)

func _para_dentro(q: Vector2i, s: float) -> Vector3:
	## Da rua para o terreno do outro lado da calçada.
	return trama.rumo(q.x * 2, s).cross(Vector3.UP) * q.y

func _crianca(x: Dictionary) -> void:
	x.no.scale = Vector3.ONE * randf_range(0.76, 0.84)
	lugares.mochila(x.no)

func _saida(js: Array) -> void:
	## Bateu o sinal: saem pelo portão, um atrás do outro, além de quem já está na rua.
	var portao: Vector3 = cid.pontos["portao_colegio"]
	if not Rotina.dentro(Rotina.dados().colegio.sai, Rotina.hora) or Transito.longe_de(portao, js) > 100.0 or randf() > 0.3:
		return
	var l := na_calcada(portao)
	if l.is_empty() or lista.filter(func(p): return p.get("escola", "") == "volta").size() >= 14:
		return
	var x := _novo(l[0], l[1], "gente_%d" % randi_range(1, 12), 0.0)
	x.escola = "volta"
	x.beira = _passo_de_lado()
	x.vai = [_calcada(l[0], l[1])]
	x.no.global_position = portao + _para_dentro(l[0], l[1]) * 3.0
	x.no.reset_physics_interpolation()
	_crianca(x)

func criar(q: Vector2i, s: float, modelo: String, medo: float) -> Node3D:
	## q e s como em _lugar(): na grade, a quadra e o ponto em volta dela.
	if not trama:
		_preparar()
	if not cid is CidadeNova:
		var l := na_calcada(_lugar(q, s)[0])
		q = l[0]
		s = l[1]
	return _novo(q, s, modelo, medo).no

func _novo(q: Vector2i, s: float, modelo: String, medo: float) -> Dictionary:
	var n: Node3D = (load("res://assets/bonecos/%s.glb" % modelo) as PackedScene).instantiate()
	n.add_to_group("pedestres")
	add_child(n)
	var p := {"no": n, "anim": Animador.new(n), "q": q, "s": s, "sent": 1.0 if randf() < 0.5 else -1.0, "v": randf_range(1.1, 1.7), "medo": medo, "fora": Vector3.ZERO, "para": 0.0,
		"beira": 0.0, "vai": [], "fixo": {}, "cruza": {}, "quer": -1, "no_fez": -1, "voltas": 0, "perto": true}
	lista.append(p)
	p.anim.parado = ["parado", "parado", "telefone", "telefone", "bracos", "conversa"].pick_random()
	n.global_position = _calcada(q, s)
	n.reset_physics_interpolation()
	return p

func expulsar(c: Carro) -> void:
	## O motorista sai correndo quando o carro é tomado.
	var p := c.global_position - c.global_basis.x * 1.8
	var l := na_calcada(p, 400.0)
	var n: Dictionary
	if l.is_empty():  # estrada sem calçada: corre pelo mato
		n = _novo(Vector2i(cid.ruas.perto(p, 400.0).get("trecho", 0), 1), 0.0, "gente_%d" % randi_range(1, 12), 9.0)
		n.vai = [p - c.global_basis.x * 40.0 + c.global_basis.z * 30.0]
		n.some_no_fim = true
	else:
		n = _novo(l[0], l[1], "gente_%d" % randi_range(1, 12), 9.0)
		n.fora = p - _calcada(l[0], l[1])
		n.fora.y = 0.0
	n.no.global_position = p
	n.no.reset_physics_interpolation()

func assustar(p: Vector3, raio: float, dura := 6.0) -> void:
	for g in lista:
		if is_instance_valid(g.no) and g.no.global_position.distance_to(p) < raio:
			g.medo = dura

func perto(p: Vector3, raio: float) -> Array:
	return lista.filter(func(g): return is_instance_valid(g.no) and g.no.global_position.distance_to(p) < raio)

func enfeiticar(p: Dictionary, nome: String, dura: float, quem: Node3D = null) -> void:
	## Poder em pedestre: dancando, encantado ou congelado. Um de cada vez.
	_desencantar(p)
	p.feitico = nome
	p.feitico_t = dura
	p.de_quem = quem
	p.medo = 0.0
	if nome == "congelado":
		p.gelo = Enfeite.gelo(p.no)
	elif nome == "encantado":
		Enfeite.letra(p.no, "♥", Color(1.0, 0.45, 0.65), 2.5)

func _desencantar(p: Dictionary) -> void:
	if p.get("feitico", "") == "congelado":
		Enfeite.degelo(p.no, p.gelo)
	p.feitico = ""
	p.anim.dancando = false

func levar_golpe(no: Node3D, d: Vector3, quem: Node3D) -> void:
	## Pedestre cai, levanta e sai correndo. A inspetoria não gosta.
	for p in lista:
		if p.no == no and p.get("caido", 0.0) <= 0.0:
			p.caido = 3.5
			p.fora += d * 0.8
			no.global_position += d * 0.8
			no.rotation.y = atan2(-d.x, -d.z)
			assustar(no.global_position, 9.0)
			if quem in Partida.jogadores:
				Partida.aprontou(0.5)

# ---------- andar ----------

func _andar(p: Dictionary, dt: float) -> void:
	var no: Node3D = p.no
	if p.get("caido", 0.0) > 0.0:
		p.caido -= dt
		p.medo = 8.0
		p.anim.atualizar(dt, 0.0, Animador.CAIDO)
		return
	if p.get("feitico", "") != "":
		p.feitico_t -= dt
		if p.feitico_t <= 0.0:
			_desencantar(p)
		elif p.feitico != "congelado":
			p.anim.dancando = p.feitico == "dancando"
			if p.feitico == "encantado" and is_instance_valid(p.de_quem):
				var olha: Vector3 = p.de_quem.global_position - no.global_position
				no.rotation.y = lerp_angle(no.rotation.y, atan2(olha.x, olha.z), 1.0 - exp(-dt * 6.0))
			p.anim.atualizar(dt, 0.0)
			return
		else:
			return
	p.medo = maxf(0.0, p.medo - dt)
	if not p.fixo.is_empty():
		if p.medo <= 0.0 and not _pular(p, dt):
			_ficar(p, dt)
			return
		_largar_lugar(p)
	p.para -= dt
	if p.para < -14.0 and p.vai.is_empty() and p.cruza.is_empty() and not p.has("escola") and randf() < dt * 0.15:
		p.para = randf_range(2.0, 5.0)
	var v: float = 5.2 if p.medo > 0.0 else (0.0 if p.para > 0.0 else p.v)
	var antes := no.global_position - Vector3(0, p.get("sobe", 0.0), 0)
	var alvo: Vector3
	var olha := Vector3.ZERO
	_pular(p, dt)
	p.fora = p.fora.move_toward(Vector3.ZERO, dt * 3.0)
	if not p.cruza.is_empty():
		olha = _esperar_sinal(p, dt)
		v = 0.0
	if not p.vai.is_empty():
		v = maxf(v, 1.3)
		var falta: Vector3 = p.vai[0] + p.fora - antes
		alvo = antes + falta.limit_length(v * dt)
		if falta.length() <= v * dt + 0.02:
			p.vai.pop_front()
			if p.vai.is_empty() and p.has("fixo_no_fim"):  # chegou no ponto: agora espera
				p.fixo = p.fixo_no_fim
				p.erase("fixo_no_fim")
			if p.vai.is_empty() and p.get("some_no_fim", false):
				p.some = true
	else:
		if v > 0.0:
			_seguir_calcada(p, v * dt)
		var b := lugares.beira(p.q, p.s) if v > 0.0 else INF
		p.agora = move_toward(p.get("agora", p.beira), p.beira if b == INF else b, dt * 0.9) if v > 0.0 else p.get("agora", p.beira)
		alvo = trama.ponto(p.q.x * 2, p.s, (trama.meio_da_calcada(p.q.x) + p.agora) * p.q.y) + Vector3(0, trama.meio_fio, 0) + p.fora
		if not p.vai.is_empty():
			alvo = antes
	if cid is CidadeNova:
		alvo.y += _pisar(p, alvo, dt)
	no.global_position = alvo
	no.set_meta("asfalto", p.get("na_faixa", false) and not p.vai.is_empty() or p.fora.length_squared() > 2.0)
	if p.vai.is_empty():
		p.na_faixa = false
	var dir := alvo - antes
	dir.y = 0.0
	if dir.length() < 0.004:
		dir = olha
	if dir != Vector3.ZERO:
		no.rotation.y = lerp_angle(no.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 9.0))
	if p.has("cao"):
		p.cao.speed_scale = clampf(v / 1.4, 0.0, 2.5)
	p.anim.atualizar(dt, v)

func _pisar(p: Dictionary, alvo: Vector3, dt: float) -> float:
	## Na região tem barranco e esquina em ladeira: de vez em quando, um raio diz onde está o chão mesmo.
	p.olha_chao = p.get("olha_chao", 0) - 1
	if p.olha_chao <= 0:
		p.olha_chao = 8 if p.perto else 3
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(alvo + Vector3(0, 1.1, 0), alvo - Vector3(0, 1.3, 0), 1))
		p.degrau = h.position.y - alvo.y if h and h.position.y - alvo.y < 0.68 else 0.0  # mais alto que isso já é banco ou mesa
	p.sobe = lerpf(p.get("sobe", p.degrau), p.degrau, 1.0 - exp(-dt * 10.0))
	return p.sobe

func _pular(p: Dictionary, dt: float) -> bool:
	## Pula para o lado quando vem carro. Verdadeiro se pulou.
	var pulou := false
	var onde: Vector3 = p.no.global_position
	for c in _correndo:
		var q: Vector3 = onde - c[0]
		q.y = 0.0
		if q.length_squared() < pow(2.6 + absf(c[3]) * 0.13, 2.0) and q.dot(c[1] * signf(c[3])) > -1.0 and absf(q.dot(c[2])) < 1.9:
			p.fora += c[2] * (signf(q.dot(c[2])) if absf(q.dot(c[2])) > 0.05 else 1.0) * dt * 13.0
			p.medo = 5.0
			pulou = true
			if c[4] and not p.get("contou", false):
				p.contou = true
				Partida.aprontou(0.34)
	return pulou

func _ficar(p: Dictionary, dt: float) -> void:
	## Quem está num lugar: espera ônibus, conversa, senta, vende.
	var f: Dictionary = p.fixo
	p.no.global_position = f.em
	p.no.rotation.y = lerp_angle(p.no.rotation.y, f.giro, 1.0 - exp(-dt * 6.0))
	p.anim.atualizar(dt, 0.0, Animador.SENTADO if f.senta else Animador.DE_PE)
	if f.has("ate") and Rotina.hora > f.ate:
		_largar_lugar(p)

func _largar_lugar(p: Dictionary) -> void:
	## Levanta e vai andar.
	var em: Vector3 = p.no.global_position
	p.fixo = {}
	p.erase("lugar")
	var base := _calcada(p.q, p.s)
	em.y = base.y
	p.no.global_position = em
	p.vai = [base]

func _seguir_calcada(p: Dictionary, anda: float) -> void:
	p.s += p.sent * anda
	var t: int = p.q.x
	# olhando do cruzamento da frente: o sentido que sai dele por esta rua, o que falta e o lado
	var sai := t * 2 + (1 if p.sent > 0.0 else 0)
	var resta: float = trama.comp[sai] - p.s if p.sent > 0.0 else p.s
	var lado: int = -p.q.y if p.sent > 0.0 else p.q.y
	var n := trama.de[sai]
	if p.get("escola", "") == "vai" and _chegou_na_escola(p):
		return
	if p.get("atravessa", -1) == t and p.sent * (p.s - p.passa) >= 0.0:  # a faixa da rua em que acabou de entrar
		p.atravessa = -1
		_cruzar(p, sai ^ 1, -lado)
		if _lado_errado(p):
			p.cruza.volta = true
		return
	var tr := trama.travessia(sai)
	if p.get("outro_lado", false):
		if resta <= tr:
			p.outro_lado = false
			_cruzar(p, sai, lado)
			p.cruza.volta = true
		return
	if resta < tr + 1.0 and p.no_fez != n:
		p.no_fez = n
		p.quer = _para_onde(p, sai, lado)
		p.voltas = 0
	if resta <= tr and p.quer >= 0 and p.quer != sai and p.no_fez == n and p.voltas == 0 and trama.quina(sai, lado).viz != p.quer and trama.quina(sai, -lado).viz == p.quer:
		p.voltas = 1
		p.s += p.sent * (resta - tr)
		_cruzar(p, sai, lado)  # é logo do outro lado desta rua
		return
	var k := trama.quina(sai, lado)
	if resta > k.a:
		return
	var viz: int = k.viz
	if viz == sai and trama.grau(n) > 1 or k.get("fim", false) or not trama.tem_calcada(viz >> 1) or p.quer == sai:  # acaba a calçada: volta
		p.sent = -p.sent
		p.s = trama.comp[sai] - k.a if p.sent < 0.0 else k.a
		p.no_fez = -1
		return
	# dobra a quina: a mesma calçada continua na outra rua
	var antes := _calcada(p.q, p.s)
	p.q = Vector2i(viz >> 1, k.lado if viz & 1 == 0 else -k.lado)
	p.sent = 1.0 if viz & 1 == 0 else -1.0
	p.s = k.b if viz & 1 == 0 else trama.comp[viz] - k.b
	var base := _calcada(p.q, p.s)
	if base.distance_to(antes) > 0.35:
		p.vai = [k.meio, base] if k.has("meio") else [base]
	p.voltas += 1
	if trama.grau(n) > 2 and (_lado_errado(p) or viz != p.quer and p.quer >= 0 and p.voltas < trama.grau(n)):
		p.atravessa = viz >> 1
		p.passa = trama.travessia(viz) if viz & 1 == 0 else trama.comp[viz] - trama.travessia(viz)

func _para_onde(p: Dictionary, sai: int, lado: int) -> int:
	## A rua que quer pegar no cruzamento. Quem não atravessa segue pela mesma calçada.
	var n := trama.de[sai]
	var l := []
	for x in cid.ruas.saem[n]:
		if trama.tem_calcada(x[0]) and x[0] != sai >> 1:
			l.append(Trama.numero(x))
	if l.is_empty():
		return sai
	if p.has("escola"):
		var portao: Vector3 = cid.pontos["portao_colegio"]
		var r := trama.achar(portao, 200.0)
		if not r.is_empty():
			var falta := trama.custos(r[0] >> 1, r[1])
			var melhor: int = l[0]
			var menos := INF
			for s in l:
				var c: float = falta[trama.ate[s]] + trama.comp[s]
				if s >> 1 == r[0] >> 1:
					c = r[1] if s & 1 == 0 else trama.comp[s] - r[1]
				if p.escola == "volta":
					c = -c
				if c < menos:
					menos = c
					melhor = s
			return melhor
	var perto_: int = trama.quina(sai, lado).viz
	return perto_ if perto_ in l and randf() < 0.45 else l.pick_random()

func _lado_errado(p: Dictionary) -> bool:
	## Está na rua do portão, mas na calçada do outro lado?
	if p.get("escola", "") != "vai":
		return false
	var r := trama.achar(cid.pontos["portao_colegio"], 60.0)
	return not r.is_empty() and r[0] >> 1 == p.q.x and (r[2] > 0.0) != (p.q.y > 0)

func _chegou_na_escola(p: Dictionary) -> bool:
	var portao: Vector3 = cid.pontos["portao_colegio"]
	var onde: Vector3 = p.no.global_position
	if onde.distance_to(portao) > 9.0:
		return false
	if _lado_errado(p):
		p.outro_lado = true  # vai até a faixa
		return false
	var r := trama.achar(portao, 60.0)
	if r.is_empty() or r[0] >> 1 != p.q.x:
		return false
	p.vai = [portao, portao + _para_dentro(p.q, p.s) * 3.0]
	p.some_no_fim = true
	return true

func _cruzar(p: Dictionary, sai: int, lado: int) -> void:
	## Chegou na faixa da rua que sai do cruzamento por "sai": espera a vez dela. Com medo, desiste logo.
	p.cruza = {"sai": sai, "lado": lado, "t": 0.0}

func _esperar_sinal(p: Dictionary, dt: float) -> Vector3:
	var sai: int = p.cruza.sai
	var lado: int = p.cruza.lado
	var t := sai >> 1
	var larg: float = cid.ruas.trechos[t].largura
	var d := trama.travessia(sai)
	var r := trama.ponto(sai, d, 4.0 * -lado) - trama.ponto(sai, d, 4.0 * lado)
	r.y = 0.0
	p.cruza.t += dt
	if p.medo > 0.0:
		p.cruza = {}
		return r
	if _pode_passar(sai, larg / p.v + 1.2):
		var h := larg / 2 + 0.15
		p.vai = [trama.ponto(sai, d, h * lado), trama.ponto(sai, d, -h * lado), trama.ponto(sai, d, -trama.meio_da_calcada(t) * lado) + Vector3(0, trama.meio_fio, 0)]
		p.na_faixa = true
		p.q.y = -p.q.y
		p.s = d if sai & 1 == 0 else trama.comp[sai] - d
		p.sent = -1.0 if sai & 1 == 0 else 1.0  # do outro lado, volta para a esquina
		if p.cruza.has("volta"):
			p.sent = -p.sent
		p.cruza = {}
	elif p.cruza.t > 26.0:  # cansou de esperar
		p.cruza = {}
		p.quer = sai
		p.sent = 1.0 if sai & 1 == 0 else -1.0
		p.no_fez = -1
	return r

func _pode_passar(sai: int, seg: float) -> bool:
	## Os carros desta rua estão no vermelho e ficam lá até a pessoa chegar do outro lado?
	var n := trama.de[sai]
	if cid.ruas.sinal.is_valid() or cid.ruas.tem_semaforo(n):
		if not trama.fechado_por(sai ^ 1, seg):
			return false
	if _transito:  # e ninguém virando para cá
		var d := trama.travessia(sai)
		for o in _transito._filas.get(sai ^ 1, []):
			var falta: float = trama.comp[sai] - o.d - d
			if falta > -4.0 and falta < o.v * seg * 0.6 + 2.0 and o.v > 0.5:
				return false
		for o in _transito._virando.get(n, []):
			if (o.prox if o.vira.is_empty() else o.vira.para) == sai:
				return false
	return true

# ---------- inspetores ----------

func _madrugada(js: Array) -> void:
	for i in inspetores.duplicate():
		if not is_instance_valid(i):
			inspetores.erase(i)
			continue
		if i.has_meta("missao"):
			continue  # quem cuida deste é a missão
		if (Transito.longe_de(i.global_position, js) > 95.0 and not i.efeitos.tem("banido") and not i.efeitos.tem("controlado")) or not ceu.madrugada():
			inspetores.erase(i)
			i.queue_free()
	if not ceu.madrugada() or ceu.terror <= 0.6:
		return
	for j in js:
		var o: Vector3 = j.global_position
		if j.carro or dentro_do_colegio(o) or inspetores.filter(func(i): return i.global_position.distance_to(o) < 95.0).size() >= 3:
			continue
		var a := randf() * TAU
		var l := na_calcada(o + Vector3(cos(a), 0, sin(a)) * randf_range(42.0, 60.0), 60.0)
		if l.is_empty():
			continue
		var p := _calcada(l[0], l[1]) + Vector3(0, 0.13, 0)
		if p.distance_to(o) > 25.0 and p.distance_to(o) < 85.0:
			var i := Inspetor.new()
			i.na_rua = true
			i.rota = [p, o + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))]
			add_child(i)
			i.global_position = p
			i.reset_physics_interpolation()
			i.acordar()
			inspetores.append(i)

func dentro_do_colegio(p: Vector3) -> bool:
	return cid.colegio.dentro(p)
