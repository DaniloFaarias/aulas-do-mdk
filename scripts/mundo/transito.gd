class_name Transito
extends Node3D
## Trânsito, carros estacionados, ônibus e viaturas, em cima do grafo das ruas (Ruas, pela Trama).
## Só existe em volta de quem joga, como nos jogos de 2004. O carro corre num trilho, que é barato, não
## precisa de chão e não erra a curva; o balanço e as rodas são os de verdade. Quando alguém chega
## perto, encosta ou fica na frente, ele solta do trilho e obedece a um Comando, como qualquer outro.

signal tomou(c: Carro, id: int)      ## em quem entrou na partida: pegou para si um carro do mundo de quem hospeda
signal pediu_desvirar(c: Carro)

const PERTO := 65.0
const LONGE := 190.0          ## na estrada se vê longe
const LONGE_NA_CIDADE := 150.0  ## entre as casas não, e o mesmo tanto de carro enche mais a rua
const SAIU := 3.2             ## metros fora da pista para se dar por perdido

var cid: Cidade
var foco: Personagem
var trilho := 16.0            ## daqui para fora, vai no trilho
var limite := 20              ## o Jogo baixa para 2 de madrugada, e aí é o teto
var _ia := {}                 ## Carro -> {s, d, prox, vira, v, lado, travado...}: veja _por_na_rua()
var _parados := {}            ## índice da vaga -> Carro
var viaturas: Array[Carro] = []
var espelho := false          ## em quem entra numa partida: o trânsito é o de quem hospeda, e RedeMundo põe aqui
var cegas := 0.0              ## enquanto dura, as viaturas não acham ninguém
var custo := 0.0              ## microssegundos por quadro, sem contar a física dos carros
var trama: Trama
var linhas: Array[LinhaDeOnibus] = []
var efeitos: TransitoEfeitos
var _conta := 0.0
var _pisca := 0.0
var _quadro := 0
var _sorteio: Array[String] = []
var _vaga_sorteio: Array[String] = []  ## os que cabem numa vaga da rua: caminhão de lixo e limusine, não
const VAGA_MAIOR := 5.8                ## comprimento máximo de quem estaciona sozinho na vaga
var _filas := {}              ## sentido -> [informações de quem está nele]
var _virando := {}            ## cruzamento -> [informações de quem tem a vez ou está virando]
var _soltos := {}             ## célula de 16 m -> o que não segue fila: gente, viatura, carro parado ou batido
var _vagas := {}              ## célula de 64 m -> índices de cid.vagas
var _enche := 0               ## logo depois de chegar num lugar, aparece trânsito até na frente da câmera
var _onde := {}               ## jogador -> onde estava, para notar teleporte

func _ready() -> void:
	Carro.carregar()
	for t in Carro.tipos:
		for k in int(Carro.tipos[t].frequencia):
			_sorteio.append(t)
			if Carro.tipos[t].L <= VAGA_MAIOR:
				_vaga_sorteio.append(t)

func _preparar() -> void:
	trama = Trama.da(cid)
	efeitos = TransitoEfeitos.new()
	efeitos.transito = self
	add_child(efeitos)
	for d in Rotina.dados().linhas if cid is CidadeNova else []:
		var l := LinhaDeOnibus.new(trama, d)
		if not l.rota.is_empty():
			linhas.append(l)
	if not linhas.is_empty():  # ônibus, só o da linha
		_sorteio = _sorteio.filter(func(t): return t != "onibus")
	for k in cid.vagas.size():
		_guarda(_vagas, _celula(cid.vagas[k][0], 64.0), k)

static func _celula(p: Vector3, lado: float) -> Vector2i:
	return Vector2i(floori(p.x / lado), floori(p.z / lado))

static func _guarda(d: Dictionary, k: Variant, x: Variant) -> void:
	if d.has(k):
		d[k].append(x)
	else:
		d[k] = [x]

func criar(tipo: String, p: Vector3, giro: float) -> Carro:
	var c := Carro.new()
	c.tipo = tipo
	var cores: Array = Carro.tipos[tipo].cores
	c.cor = Color(cores.pick_random())
	c.position = p  # antes de entrar na árvore, para não esbarrar em quem está na origem
	c.rotation.y = giro
	add_child(c)
	c.reset_physics_interpolation()
	return c

func quantos() -> int:
	return _ia.size()

func esvaziar() -> void:
	## Tira da rua todo carro daqui, menos os de quem joga: o mundo vai ser (ou era) o de outro computador.
	_limpar_sumidos()
	for c: Carro in _ia.keys() + viaturas + _parados.values().filter(func(x): return is_instance_valid(x)):
		if not c.motorista and not c.is_queued_for_deletion():
			efeitos.soltar(c)
			c.queue_free()
	_ia.clear()
	viaturas.clear()
	_parados.clear()
	_filas.clear()
	_virando.clear()
	_soltos.clear()
	_enche = 3

func largar(c: Carro) -> void:
	## O carro deixou de ser do trânsito (o jogador pegou).
	if c.mundo_id > 0:
		var id := c.mundo_id
		c.mundo_id = 0
		c.remoto = false
		tomou.emit(c, id)
	if _ia.has(c):
		_esquecer(c)
		c.set_physics_process(true)
	viaturas.erase(c)
	for k in _parados:
		if _parados[k] == c:
			_parados[k] = null

func mais_perto(p: Vector3, d: float) -> Carro:
	var melhor: Carro = null
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		var q: float = Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length() - c.dados.L * 0.25
		if q < d and not c.motorista and (not c.remoto or c.mundo_id > 0):  # o carro de quem joga noutro computador não é daqui
			d = q
			melhor = c
	return melhor

func a_vista(p: Personagem) -> bool:
	## Tem viatura perto e ela consegue ver?
	return cegas <= 0.0 and not p.efeitos.tem("invisivel") and viaturas.any(func(v): return v.global_position.distance_to(p.global_position) < 38.0)

func olhos() -> Array:
	## Quem joga. Tudo aqui existe em volta deles.
	var r := Partida.todos()
	return r if not r.is_empty() else [foco]

static func longe_de(p: Vector3, quem: Array) -> float:
	var d := INF
	for j: Node3D in quem:
		d = minf(d, j.global_position.distance_to(p))
	return d

func atualizar(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	if not trama:
		_preparar()
	cegas = maxf(0.0, cegas - dt)
	_quadro += 1
	if espelho:  # os carros chegam prontos pela rede
		_limpar_sumidos()
		_pisca += dt
		CarroMalha.piscar(_pisca)
		return
	_limpar_sumidos()
	_por_em_fila()
	if _quadro % 3 == 0:
		_ver_soltos()
	for c: Carro in _ia:
		_guiar(c, _ia[c], dt)
	for c in viaturas:
		_perseguir(c, dt)
	_pisca += dt
	CarroMalha.piscar(_pisca)
	_conta -= dt
	if _conta <= 0.0:
		_conta = 0.25
		_povoar()
	custo = lerpf(custo, Time.get_ticks_usec() - t0, 0.05)

func _limpar_sumidos() -> void:
	## Carro apagado por fora (poder, teste, cena) sai das listas.
	for c in _ia.keys():
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			_ia.erase(c)
	for c in viaturas.duplicate():
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			viaturas.erase(c)

func _esquecer(c: Carro) -> void:
	_ia.erase(c)
	efeitos.soltar(c)

# ---------- quem existe ----------

func _povoar() -> void:
	var js := olhos()
	for j in js:
		var agora: Vector3 = j.global_position
		if not _onde.has(j) or _onde[j].distance_to(agora) > 40.0:
			_enche = 3
		_onde[j] = agora
	var teto := {}
	var alcance := {}
	for j in js:
		var r := cid.ruas.perto(j.global_position, 90.0)
		var via: String = cid.ruas.trechos[r.trecho].tipo if not r.is_empty() else "longe"
		alcance[j] = LONGE_NA_CIDADE if via in ["rua", "avenida"] else LONGE
		teto[j] = _cabem(j.global_position, via)
	var conta := {}
	for c: Carro in _ia.keys():
		var p := c.global_position
		var e: Dictionary = _ia[c]
		var d := longe_de(p, js)
		var dono: Node3D = js[0]
		for j in js:
			if j.global_position.distance_to(p) < dono.global_position.distance_to(p):
				dono = j
		var sobra: bool = conta.get(dono, 0) >= teto[dono] and d > (60.0 if limite > 2 else 30.0) and (not e.has("linha") or limite <= 2) and not na_tela(p, 110.0)
		if d > alcance[dono] or p.y < e.y - 8.0 or (e.travado > 18.0 and (d > 40.0 or not na_tela(p, 60.0))) or sobra:
			_esquecer(c)
			c.queue_free()
			continue
		conta[dono] = conta.get(dono, 0) + 1
		e.longe = d
		_no_trilho(c, e, d)
	for j in js:
		for k in (12 if _enche > 0 else 2):
			if conta.get(j, 0) < teto[j] and _nascer(j.global_position, alcance[j] - 20.0):
				conta[j] = conta.get(j, 0) + 1
	_estacionados(js)
	_onibus(js)
	_inspetoria(js)
	_enche = maxi(0, _enche - 1)

func _cabem(p: Vector3, via: String) -> int:
	var n := Rotina.quantos("transito", Rotina.hora, via, cid.bairro(p))
	return n if limite > 2 else mini(n, limite)

func na_tela(p: Vector3, longe: float) -> bool:
	## Alguém vê nascer ou sumir ali? Só a câmera desta máquina; o resto fica por conta da distância.
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(p) < longe and cam.is_position_in_frustum(p + Vector3(0, 0.8, 0))

func _livre(p: Vector3, d: float) -> bool:
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		if c.global_position.distance_to(p) < d:
			return false
	return true

func _lugar(o: Vector3, perto: float, longe: float) -> Array:
	## Um ponto de pista a certa distância: [sentido, distância, posição]
	for tenta in 10:
		var a := randf() * TAU
		var r := randf_range(perto, longe)
		var q := o + Vector3(cos(a), 0, sin(a)) * r
		var ali: Array = cid.ruas._celas.get(Vector2i(floori(q.x / 40.0), floori(q.z / 40.0)), [])
		if ali.is_empty():
			continue
		var t: int = ali.pick_random()
		var outra: int = ali.pick_random()
		if Trama.PESO.get(trama.tipo(outra * 2), 1) > Trama.PESO.get(trama.tipo(t * 2), 1):
			t = outra  # rua maior, mais carro
		if trama.enterrada.has(t):
			continue
		var x := trama._curvas[t].get_closest_offset(Vector3(q.x, trama.ponto(t * 2, trama.comp[t * 2] / 2).y, q.z))
		var s := t * 2 + randi() % 2
		if trama.grau(trama.ate[s]) < 2:
			s ^= 1
		var d := x if s & 1 == 0 else trama.comp[s] - x
		if d < trama.entrada(s) + 3.0 or d > trama.comp[s] - trama.corte[s] - 9.0:
			continue
		var p := trama.ponto(s, d, trama.faixa[s])
		var e := p.distance_to(o)
		if e > perto and e < longe and _livre(p, 11.0):
			return [s, d, p]
	return []

func _nascer(o: Vector3, longe: float) -> bool:
	var l := _lugar(o, PERTO, longe)
	if l.is_empty() or longe_de(l[2], olhos()) < PERTO or (_enche == 0 and na_tela(l[2], 130.0)):
		return false
	por_na_rua(_sorteio.pick_random(), l[0], l[1])
	return true

func por_na_rua(tipo: String, s: int, d: float) -> Carro:
	## Um carro com motorista, já andando na pista.
	var r := trama.rumo(s, d)
	var c := criar(tipo, trama.ponto(s, d, trama.faixa[s]) + Vector3(0, 0.05, 0), atan2(-r.x, -r.z))
	c.position.y += _altura(c.position)
	c.do_transito = true
	c.ligado = true
	c.velocidade = 6.0
	_ia[c] = {
		"c": c, "s": s, "d": d, "prox": _escolhe(s),  # sentido, metros andados nele e o próximo
		"vira": {}, "u": 0.0, "veio": {},             # a virada que está fazendo, metros nela, e a última
		"v": 6.0, "a": 0.0, "lado": trama.faixa[s],   # velocidade, aceleração e distância do eixo
		"genio": randf_range(0.85, 1.12) if not Carro.tipos[tipo].has("moto") else randf_range(1.35, 1.6),
		"vez": false, "livre": INF, "barra": null,    # tem a vez no cruzamento; espaço livre e quem fecha
		"travado": 0.0, "espera": 0.0, "desvio": 0.0, "susto": 0.0, "trilho": false, "y": c.position.y, "fora": 0.0, "longe": 0.0, "andou": 6.0, "onde": c.position, "sobe_f": 0.0, "sobe_t": 0.0}
	if Carro.tipos[tipo].has("moto"):
		efeitos.motoboy(c, tipo == "moto")  # no Motoboy o baú já vem na moto
	_no_trilho(c, _ia[c], longe_de(c.position, olhos()))
	return c

func _escolhe(s: int) -> int:
	## Segue mais em frente e pela rua maior, sem ser sempre.
	var l := trama.segue[s]
	var pesos := []
	var soma := 0.0
	var r := trama.rumo(s, trama.comp[s])
	for p in l:
		var w: float = (2.5 if r.dot(trama.rumo(p, 0.0)) > 0.7 else 1.0) * Trama.PESO.get(trama.tipo(p), 1)
		soma += w
		pesos.append(w)
	var x := randf() * soma
	for i in l.size():
		x -= pesos[i]
		if x <= 0.0:
			return l[i]
	return l[-1]

func _no_trilho(c: Carro, e: Dictionary, d: float) -> void:
	if not e.trilho and not c.capotado and e.travado > (3.0 if e.fora < 1.0 else 7.0) and e.barra == null and e.fora < 9.0 and d > 5.0:
		if e.fora > 1.5 and not e.vira.is_empty():  # saiu no meio da esquina: recomeça na rua mais perto
			_achar_se(c, e)
		e.travado = 0.0
		e.firme = _quadro + 360
		c.set_meta("re", 0.0)
		_soltar_do_trilho(c, e, false)  # enroscou: o trilho leva de volta para a pista
		return
	if e.get("firme", 0) > _quadro and e.trilho and e.barra == null:
		return
	var solto_a := trilho + (0.0 if e.trilho else 8.0)
	if e.trilho and absf(c.rotation.x) > 0.21:  # ladeira de mais de 20%: ali o corpo só solta se encostarem nele
		solto_a = 5.0
	var quer: bool = d > solto_a and (e.barra == null or d > 70.0) and e.susto <= 0.0
	if quer == e.trilho or (quer and (c.capotado or e.fora > 0.8 or c.get_meta("re", 0.0) > 0.0)):
		return
	if quer or _tem_chao(c.global_position):
		_soltar_do_trilho(c, e, not quer)

func _soltar_do_trilho(c: Carro, e: Dictionary, solta: bool) -> void:
	e.trilho = not solta
	c.set_physics_process(solta)
	if solta:
		c.velocity = c.plano()
		e.andou = maxf(1.0, e.v)
		e.onde = c.global_position
	elif e.vira.is_empty():  # volta de onde está, sem pulo
		e.lado = (c.global_position - trama.ponto(e.s, e.d)).dot(trama.rumo(e.s, e.d).cross(Vector3.UP))

func _altura(p: Vector3, falta := 0.0) -> float:
	## Quanto o asfalto de verdade está acima do desenho da rua ali. Na esquina em ladeira passa de meio metro.
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p - Vector3(0, 1.2, 0), 1))
	return h.position.y - p.y if h else falta

func _tem_chao(p: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p - Vector3(0, 1.5, 0), 1)).is_empty()

func _estacionados(js: Array) -> void:
	for k in _parados.keys():
		var c = _parados[k]
		if longe_de(cid.vagas[k][0], js) > 220.0:
			if is_instance_valid(c) and not c.motorista:
				c.queue_free()
			_parados.erase(k)
	var novos := 0
	for j in js:
		var m := _celula(j.global_position, 64.0)
		for x in range(-3, 4):
			for z in range(-3, 4):
				for k in _vagas.get(m + Vector2i(x, z), []):
					var v: Array = cid.vagas[k]
					var d := Vector2(v[0].x - j.global_position.x, v[0].z - j.global_position.z).length()
					if d < 130.0 and not _parados.has(k) and (novos < 6 or _enche > 0):
						novos += 1
						_parados[k] = criar(v[2] if v[2] != "" else _vaga_sorteio.pick_random(), v[0] + Vector3(0, 0.1, 0), v[1])

func _onibus(js: Array) -> void:
	var roda := Rotina.dentro([Rotina.dados().onibus], Rotina.hora)
	for l in linhas:
		for o in l.frota:
			if o.carro != null and (not is_instance_valid(o.carro) or not _ia.has(o.carro)):
				o.carro = null  # saiu do mapa, ou alguém levou: o próximo vem do outro lado da volta
				if o.get("sumiu", false):
					o.q = fposmod(o.q + l.volta / 2, l.volta)
			if o.carro:
				var e: Dictionary = _ia[o.carro]
				o.q = fposmod(l.inicio[e.i] + e.d, l.volta)
				o.sumiu = longe_de(o.carro.global_position, js) < 150.0
				continue
			o.sumiu = false
			l.passar(o, 0.25)
			var p := l.em(o.q)
			var d := longe_de(p, js)
			if not roda or d > LONGE_NA_CIDADE - 10.0 or (_enche == 0 and (d < 60.0 or na_tela(p, 120.0))) or not _livre(p, 14.0):
				continue
			var x := l.onde(o.q)
			var s: int = l.rota[x[0]]
			if x[1] < trama.entrada(s) or x[1] > trama.comp[s] - trama.corte[s] - 8.0:
				continue
			o.carro = por_na_rua("onibus", s, x[1])
			_ia[o.carro].merge({"linha": l, "i": x[0], "ponto": {}, "prox": l.rota[(x[0] + 1) % l.rota.size()], "genio": 0.8}, true)

# ---------- dirigir ----------

func _por_em_fila() -> void:
	_filas.clear()
	_virando.clear()
	for c: Carro in _ia:
		var e: Dictionary = _ia[c]
		if e.vira.is_empty():
			_guarda(_filas, e.s, e)
		if e.vez or not e.vira.is_empty():
			_guarda(_virando, trama.ate[e.s] if e.vira.is_empty() else trama.ate[e.vira.de], e)

func _ver_soltos() -> void:
	_soltos.clear()
	for o: Node3D in get_tree().get_nodes_in_group("personagens"):
		if not (o is Personagem and o.carro):
			_guarda(_soltos, _celula(o.global_position, 16.0), o)
	for o: Node3D in get_tree().get_nodes_in_group("pedestres"):
		if o.get_meta("asfalto", false):
			_guarda(_soltos, _celula(o.global_position, 16.0), o)
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		var e = _ia.get(c)
		if e == null or e.fora > 1.4 or c.capotado or e.susto > 0.0 or e.desvio < 0.0:
			_guarda(_soltos, _celula(c.global_position, 16.0), c)

func caminho(e: Dictionary, m: float) -> Vector3:
	## Onde o carro estará depois de m metros. Negativo é por onde passou.
	var t: Dictionary = e.vira
	if t.is_empty():
		var x: float = e.d + m
		var fim: float = trama.comp[e.s] - trama.corte[e.s]
		var lado: float = e.lado
		if x > fim and e.prox >= 0:
			t = trama.virada(e.s, e.prox)
			if x - fim > t.comp:
				return trama.ponto(e.prox, trama.entrada(e.prox) + x - fim - t.comp, trama.faixa[e.prox])
			return t.curva.sample_baked(x - fim)
		var de := trama.entrada(e.s)
		if x < de and not e.veio.is_empty() and e.veio.para == e.s:
			return e.veio.curva.sample_baked(e.veio.comp + x - de)
		return trama.ponto(e.s, x, lado)
	var u: float = e.u + m
	if u < 0.0:
		return trama.ponto(t.de, trama.comp[t.de] - trama.corte[t.de] + u, trama.faixa[t.de])
	if u > t.comp:
		return trama.ponto(t.para, trama.entrada(t.para) + u - t.comp, trama.faixa[t.para])
	return t.curva.sample_baked(u)

func _guiar(c: Carro, e: Dictionary, dt: float) -> void:
	if not c.ligado and not c.capotado:
		c.ligado = true
	if e.trilho and (c.tranco > 0.0 or c.capotado or c.motorista):  # encostaram nele
		_soltar_do_trilho(c, e, true)
	if not e.trilho:
		_medir(c, e, dt)
	if c.capotado:
		e.v = 0.0
		e.travado += dt
		if e.travado > (6.0 if not na_tela(c.global_position, 90.0) else 18.0) and e.longe > 5.0:
			_desvirar(c, e)  # senão a esquina fica fechada para sempre
		return
	var quer := _quanto_acelera(c, e, dt)
	if e.trilho:
		_deslizar(c, e, quer, dt)
	else:
		_pedalar(c, e, quer)
	_andar_no_caminho(e)

func _medir(c: Carro, e: Dictionary, dt: float) -> void:
	## Onde o corpo de verdade está no caminho.
	var p := c.global_position
	var q := caminho(e, 0.0)
	var r := caminho(e, 0.8) - q
	r.y = 0.0
	r = r.normalized()
	var falta := p - q
	if falta.y < -0.7 and falta.y > -6.0 and Vector2(falta.x, falta.z).length() < 4.0:  # o chão sumiu e voltou: sobe de volta
		c.global_position.y = q.y + _altura(q) + 0.1
		c.velocity = Vector3.ZERO
	falta.y = 0.0
	var anda := clampf(falta.dot(r), -1.5, 3.0)
	if e.vira.is_empty():
		e.d += anda
	else:
		e.u += anda
	e.fora = (falta - r * falta.dot(r)).length()
	e.y = q.y
	e.v = c.velocidade
	e.andou = lerpf(e.andou, p.distance_to(e.onde) / dt, 0.05)  # preso num vinco do chão, o carro acha que anda
	e.onde = p
	if e.andou < 0.4 and absf(e.v) > 1.5:
		e.v = 0.0
	if c.tranco > 2.0 and not c.capotado and e.susto <= 0.0:  # bateu: para e liga o alerta
		e.susto = randf_range(3.5, 6.0)
		e.bateu = _quadro
		efeitos.bateu(c)
	c.tranco = 0.0
	if e.fora > SAIU + 2.0 or absf(falta.dot(r)) > 14.0:  # foi parar longe: acha a rua de novo
		_achar_se(c, e)

func _desvirar(c: Carro, e: Dictionary) -> void:
	c.de_pe()
	_achar_se(c, e)
	e.travado = 0.0
	e.firme = _quadro + 360
	_soltar_do_trilho(c, e, false)

func _achar_se(c: Carro, e: Dictionary) -> void:
	var a := trama.achar(c.global_position)
	if a.is_empty():
		return
	var s: int = a[0] if (-c.global_basis.z).dot(trama.rumo(a[0], a[1])) > 0.0 else a[0] ^ 1
	e.d = a[1] if s == a[0] else trama.comp[s] - a[1]
	if s != e.s or not e.vira.is_empty():
		e.s = s
		e.vira = {}
		e.veio = {}
		e.vez = false
		e.desvio = 0.0
		e.lado = trama.faixa[s]
		e.prox = _escolhe(s)
		if e.has("linha"):
			e.erase("linha")
	e.d = minf(e.d, trama.comp[s] - trama.corte[s] - 0.1)

func _andar_no_caminho(e: Dictionary) -> void:
	## Passa da rua para a virada e da virada para a próxima rua.
	if e.vira.is_empty():
		var fim: float = trama.comp[e.s] - trama.corte[e.s]
		if e.d < fim:
			return
		e.vira = trama.virada(e.s, e.prox)
		e.u = e.d - fim
	elif e.u >= e.vira.comp:
		e.s = e.vira.para
		e.d = trama.entrada(e.s) + e.u - e.vira.comp
		e.lado = trama.faixa[e.s]
		e.veio = e.vira
		e.vira = {}
		e.vez = false
		e.desvio = 0.0
		if e.has("linha"):
			e.i = (e.i + 1) % e.linha.rota.size()
			e.prox = e.linha.rota[(e.i + 1) % e.linha.rota.size()]
		else:
			e.prox = _escolhe(e.s)

func _seguir(v: float, alvo: float, folga: float, dele: float) -> float:
	## Aceleração de quem quer andar a "alvo" com alguém a "folga" metros, que vai à velocidade "dele".
	var livre := 1.0 - pow(v / maxf(0.5, alvo), 4.0)
	if v > alvo:
		livre = maxf(-1.6, (alvo - v) * 0.7)
	if folga == INF:
		return 2.4 * livre
	var pede := 1.8 + maxf(0.0, v * 0.95 + v * (v - dele) / 4.6)
	return 2.4 * (livre - pow(pede / maxf(0.2, folga), 2.0))

func _quanto_acelera(c: Carro, e: Dictionary, dt: float) -> float:
	var v: float = maxf(0.0, e.v)
	var L: float = c.dados.L
	var na_rua: bool = e.vira.is_empty()
	var fim: float = trama.comp[e.s] - trama.corte[e.s]
	var falta: float = fim - e.d if na_rua else 0.0
	var alvo: float
	if na_rua:
		alvo = trama.limite(e.s, e.d) * e.genio
		if falta < 45.0:
			var vk: float = trama.virada(e.s, e.prox).v * minf(1.25, maxf(0.9, e.genio))
			alvo = minf(alvo, sqrt(vk * vk + 4.4 * maxf(0.0, falta)))
	else:
		alvo = minf(e.vira.v * minf(1.25, maxf(0.9, e.genio)), trama.limite(e.vira.para, 0.0) * e.genio)
	alvo = minf(alvo, c.dados.vmax * 0.9)
	if e.susto > 0.0:
		e.susto -= dt
		e.travado = 0.0
		return -5.0
	var moto := c.dados.has("moto")
	var a := _seguir(v, alvo, INF, 0.0)
	var por_sinal := false
	# quem vai na frente
	var na_frente := _da_frente(e, moto)
	if na_frente:
		var o: Dictionary = na_frente[0]
		a = minf(a, _seguir(v, alvo, na_frente[1] - (L + o.c.dados.L) / 2, o.v))
		por_sinal = o.get("no_sinal", false)
	if na_rua:  # alguém vem na contramão, passando por um parado: espera ele voltar para a mão dele
		for o in _filas.get(e.s ^ 1, []):
			if o.desvio < 0.0:
				var volta: float = trama.comp[e.s] - o.volta_em - e.d - L / 2
				if volta > -1.0:
					a = minf(a, _seguir(v, alvo, maxf(0.2, volta), 0.0))
	# o cruzamento
	e.no_sinal = false
	if na_rua and not e.vez and falta < 60.0:
		var par: float = trama.pare(e.s, L) - e.d
		if trama.grau(trama.ate[e.s]) < 3:
			e.vez = falta < 3.0
		elif par < v * v / 5.0 + 7.0:
			if _tem_vez(e, par, v):
				e.vez = true
				_guarda(_virando, trama.ate[e.s], e)
			else:
				a = minf(a, _seguir(v, alvo, maxf(0.2, par + 1.6), 0.0))
				e.no_sinal = v < 1.0 and (par < 3.0 or por_sinal)
	elif na_rua and e.vez and falta > 0.0 and trama.grau(trama.ate[e.s]) > 2:
		var par: float = trama.pare(e.s, L) - e.d
		# fechou e ainda dá para parar; ou estava parado na linha, com a vez na mão, atrás de alguém
		if (par > v * v / 11.0 + 0.5 or v < 1.5 and par > -0.3) and not cid.ruas.aberto(trama.sent[e.s]):
			e.vez = false
	elif not na_rua and trama.grau(trama.ate[e.vira.para]) > 2:  # a próxima rua pode ser curta e já estar fechada
		var p2: int = e.vira.para
		var par: float = e.vira.comp - e.u + trama.pare(p2, L) - trama.entrada(p2)
		if par < v * v / 5.0 + 7.0 and not cid.ruas.aberto(trama.sent[p2]):
			a = minf(a, _seguir(v, alvo, maxf(0.2, par + 1.6), 0.0))
	if por_sinal and v < 1.0:
		e.no_sinal = true
	# ponto de ônibus
	if e.has("linha") and na_rua:
		a = minf(a, _no_ponto(c, e, v, alvo, dt))
	# o que não segue fila: gente, carro largado, viatura
	if (_quadro + e.c.get_instance_id() / 64) % (3 if not e.trilho else 9) == 0:
		_olhar(c, e, v)
	if e.livre < INF:
		a = minf(a, _seguir(v, alvo, e.livre, 0.0))
	_paciencia(c, e, v, dt)
	if v < 0.5 and not e.no_sinal and not e.get("parado_no_ponto", false):
		e.travado += dt
	else:
		e.travado = 0.0
	return clampf(a, -9.0, 4.0 if moto else 2.6)

func _da_frente(e: Dictionary, moto: bool) -> Array:
	## [quem, metros até o meio dele]
	var melhor := INF
	var quem = null
	if e.vira.is_empty():
		for o in _filas.get(e.s, []):
			var g: float = o.d - e.d
			if g > 0.0 and g < melhor and o.c != e.c and not _passa_ao_lado(e, o, moto):
				melhor = g
				quem = o
		if quem:
			return [quem, melhor]
		var falta: float = trama.comp[e.s] - trama.corte[e.s] - e.d
		if falta > 45.0:
			return []
		var t := trama.virada(e.s, e.prox)
		for o in _virando.get(trama.ate[e.s], []):
			if not o.vira.is_empty() and o.vira.de == e.s and (o.vira.para == e.prox or o.u < 6.0) and falta + o.u < melhor:
				melhor = falta + o.u
				quem = o
		if not quem:
			for o in _filas.get(e.prox, []):
				var g: float = falta + t.comp + o.d - trama.entrada(e.prox)
				if g < melhor and o.c != e.c:
					melhor = g
					quem = o
	else:
		for o in _virando.get(trama.ate[e.vira.de], []):
			if not o.vira.is_empty() and o.vira.de == e.vira.de and o.u > e.u and (o.vira.para == e.vira.para or o.u < 6.0) and o.u - e.u < melhor:
				melhor = o.u - e.u
				quem = o
		if not quem:
			for o in _filas.get(e.vira.para, []):
				var g: float = e.vira.comp - e.u + o.d - trama.entrada(e.vira.para)
				if g < melhor and o.c != e.c:
					melhor = g
					quem = o
	return [quem, melhor] if quem else []

func _passa_ao_lado(e: Dictionary, o: Dictionary, moto: bool) -> bool:
	## A moto vai pelo corredor; quem desvia de um parado também não conta com ele.
	return absf(o.lado - e.lado) > (o.c.dados.W + e.c.dados.W) / 2 + 0.25 or (moto and not o.c.dados.has("moto"))

func _tem_vez(e: Dictionary, par: float, v: float) -> bool:
	## Sinal verde, ninguém cruzando na frente e lugar para sair do outro lado.
	var n := trama.ate[e.s]
	if not cid.ruas.aberto(trama.sent[e.s]):
		# fechou em cima, e nem no freio todo parava; fechado há mais tempo, freia do mesmo jeito
		return v > 3.0 and par < v * v / (2.2 * minf(9.0, e.c.dados.freio)) and trama.fechou_agora(e.s, 1.6)
	for o in _virando.get(n, []):
		var s2: int = o.s if o.vira.is_empty() else o.vira.de
		var p2: int = o.prox if o.vira.is_empty() else o.vira.para
		if o.c != e.c and trama.cruzam(e.s, e.prox, s2, p2):
			return false
	var L: float = e.c.dados.L
	for o in _filas.get(e.prox, []):
		if o.v < 2.0 and o.d - o.c.dados.L / 2 - trama.entrada(e.prox) < L + 1.0:
			return false
	if not cid.ruas.tem_semaforo(n):  # sem sinal, a rua menor espera a maior
		for x in cid.ruas.saem[n]:
			var s2 := Trama.numero(x) ^ 1
			if s2 != e.s and Trama.PESO[trama.tipo(s2)] > Trama.PESO[trama.tipo(e.s)]:
				for o in _filas.get(s2, []):
					if trama.comp[s2] - o.d < 8.0 + o.v * 3.5 and trama.cruzam(e.s, e.prox, s2, o.prox):
						return false
	return true

func _no_ponto(c: Carro, e: Dictionary, v: float, alvo: float, dt: float) -> float:
	var p: Dictionary = e.ponto
	if p.is_empty() or p.i != e.i:
		e.ponto = e.linha.proxima(e.i, e.d)
		e.parado_no_ponto = false
		p = e.ponto
		if p.is_empty():
			return 9.0
	if e.get("feito", -1) == e.i:
		return 9.0
	var falta: float = p.d - e.d
	if falta > 40.0:
		return 9.0
	e.desvio = _encosta(e, p)
	if falta < 1.2 and v < 0.6:
		if not e.get("parado_no_ponto", false):
			e.parado_no_ponto = true
			e.espera = LinhaDeOnibus.PARA
			efeitos.chegou_no_ponto.emit(c, p.em)
		e.espera -= dt
		if e.espera <= 0.0:
			e.feito = e.i
			e.parado_no_ponto = false
			e.desvio = 0.0
	return _seguir(v, alvo, maxf(0.2, falta + 1.4), 0.0)

func _encosta(e: Dictionary, p: Dictionary) -> float:
	## Quanto o ônibus vai para a direita. Se há carro estacionado ali, para na pista mesmo.
	var cabe: float = cid.ruas.trechos[e.s >> 1].largura / 2 - 1.5 - trama.faixa[e.s]
	if cabe > 0.8:
		var onde := trama.ponto(e.s, p.d, trama.faixa[e.s])
		for k in _parados:
			if cid.vagas[k][0].distance_to(onde) < 17.0:
				return 0.4
	return maxf(0.0, cabe)

func _olhar(c: Carro, e: Dictionary, v: float) -> void:
	## O espaço livre no caminho, sem contar quem está em fila.
	var longe := 7.0 + v * 1.3
	e.livre = INF
	e.barra = null
	if _soltos.is_empty():
		return
	var tem := false
	var m := _celula(c.global_position, 16.0)
	for x in range(-2, 3):
		for z in range(-2, 3):
			tem = tem or _soltos.has(m + Vector2i(x, z))
	if not tem:
		return
	var l := PackedVector3Array([c.global_position])
	var a := c.dados.L / 2 as float
	while a < longe + c.dados.L / 2:
		l.append(caminho(e, a))
		a += 4.0
	var r := _frente(c, longe, l)
	if r < longe:
		e.livre = maxf(0.1, r - 0.4)
		e.barra = _barrou

var _barrou: Node3D    ## o último que _frente() achou

func _paciencia(c: Carro, e: Dictionary, v: float, dt: float) -> void:
	## Alguém na frente: buzina, espera um pouco e, se der, passa pelo outro lado.
	var b = e.barra
	if e.desvio < 0.0 and e.d > e.volta_em:
		e.desvio = 0.0
	if b == null or not is_instance_valid(b) or e.livre > 9.0:
		e.espera = maxf(0.0, e.espera - dt) if not e.has("linha") else e.espera
		if e.desvio < 0.0:
			e.larga = e.get("larga", 0.0) - dt
			if e.larga <= 0.0:
				e.desvio = 0.0
	elif not e.get("parado_no_ponto", false):
		if v > 7.0 and e.livre < v * v / 13.0:
			efeitos.freada(c)
		e.espera += dt
		if e.espera > 1.0 and (b is Personagem or b is Carro):
			efeitos.buzina(c, e)
		if e.espera > 3.0 and v < 1.5 and e.desvio == 0.0 and e.vira.is_empty() and _dah_para_passar(e):
			e.desvio = -1.0
			e.larga = 12.0
			e.volta_em = e.d + e.livre + c.dados.L / 2 + 9.0 + (b.dados.L if b is Carro else 0.0)
			if not e.trilho and e.livre < 4.0:  # sem lugar para virar: antes dá uma ré
				c.set_meta("re", 1.0)
				c.set_meta("lado", 0.0)
			e.livre = INF
	var padrao: float = trama.faixa[e.s] if e.vira.is_empty() else e.lado
	if e.c.dados.has("moto"):
		var cheio: bool = e.vira.is_empty() and _filas.get(e.s, []).any(func(o): return o.c != c and absf(o.d - e.d - 6.0) < 16.0)
		padrao = 0.5 if cheio else padrao * 0.7
		if trama.comp[e.s] - trama.corte[e.s] - e.d < 14.0:
			padrao = trama.faixa[e.s] if not cheio else 0.5
	if not viaturas.is_empty() and longe_de(c.global_position, viaturas) < 35.0:
		padrao += 0.6  # abre para a sirene
	var lado: float = padrao + e.desvio if e.desvio >= 0.0 else -padrao * 0.9
	e.lado = move_toward(e.lado, lado, dt * maxf(1.6 if e.desvio < 0.0 or absf(e.lado - lado) > 2.0 else 0.0, minf(v * 0.45, 2.4)))

func _dah_para_passar(e: Dictionary) -> bool:
	var fim: float = trama.comp[e.s] - trama.corte[e.s] - e.d
	if fim < 20.0:
		return false
	var volta: int = e.s ^ 1
	for o in _filas.get(volta, []):
		var g: float = trama.comp[e.s] - o.d - e.d
		if g > -4.0 and g < 20.0 + o.v * 4.0:
			return false
	return true

func _pedalar(c: Carro, e: Dictionary, a: float) -> void:
	## Transforma a aceleração em pedal e o caminho em volante.
	var cmd := c.comando
	var v := c.velocidade
	cmd.freio_mao = false
	if c.preso_t > 0.0:  # colado pelo band-aid do Jocar: espera, sem dar ré nem desviar
		e.travado = 0.0
		cmd.mover = Vector2.ZERO
		return
	if c.get_meta("re", 0.0) > 0.0:
		desencalhar(c, 1.0 / 60.0, a, cmd)
		if v < -2.5:
			cmd.mover.y = 0.0
		return
	if a < 0.0 and v < 0.25 and v > -0.5:
		c.velocidade = 0.0
		cmd.mover = Vector2.ZERO
		return
	if v < -0.5:
		cmd.mover.y = 1.0
	elif a >= 0.0:
		cmd.mover.y = clampf(a / (c.dados.acel * (1.0 - 0.75 * clampf(v / c.dados.vmax, 0.0, 1.0))), 0.01, 1.0)
	else:
		cmd.mover.y = clampf(a / c.dados.freio, -1.0, -0.01)
	var eixo: float = c.dados.eixo
	var tras := c.global_position + c.global_basis.z * eixo
	var l := c.global_basis.inverse() * (caminho(e, 2.2 + maxf(0.0, v) * 0.36 + (eixo - 1.2) * 0.5) - tras)
	var dist := maxf(1.0, Vector2(l.x, l.z).length())
	var roda := atan(2.0 * eixo * 2.0 * (l.x / dist) / dist)
	if l.z > 0.0:
		roda = signf(l.x) * 0.6
	cmd.mover.x = clampf(roda / lerpf(0.62, 0.11, sqrt(clampf(absf(v) / 26.0, 0.0, 1.0))), -1.0, 1.0)
	if v > 1.0 and l.z < 0.0 and absf(c.lateral) < 3.0:  # motorista daqui conhece a esquina: o volante sozinho abriria a curva
		var quer := clampf(-2.0 * v * (l.x / dist) / dist, -c.dados.aderencia / v, c.dados.aderencia / v)
		c._giro = lerpf(c._giro, quer, 0.35)
	if e.fora > 1.8 or (e.travado > 3.0 and e.livre == INF and a > 0.5):
		desencalhar(c, 1.0 / 60.0, a, cmd)

func _deslizar(c: Carro, e: Dictionary, a: float, dt: float) -> void:
	if c.preso_t > 0.0:
		c.preso_t = maxf(0.0, c.preso_t - dt)
		a = -c.dados.freio * 1.6
		e.travado = 0.0
	e.v = maxf(0.0, e.v + a * dt)
	if e.v < 0.05 and a < 0.0:
		e.v = 0.0
	c.velocidade = e.v
	c.comando.mover = Vector2(0, clampf(a / 6.0, -1.0, 1.0))
	if e.vira.is_empty():
		e.d += e.v * dt
	else:
		e.u += e.v * dt
	var vira := 0.0
	if e.v > 0.0 or c.position.y != e.y:
		var eixo: float = c.dados.eixo
		var f := caminho(e, eixo)
		var t := caminho(e, -eixo)
		if e.longe < 160.0 and cid is CidadeNova:  # as rodas no asfalto que se vê
			var esquina: bool = not e.vira.is_empty() or e.d < 24.0 or trama.comp[e.s] - e.d < 24.0
			if (_quadro + c.get_instance_id() / 64) % (2 if esquina else 8) == 0:
				e.sobe_f = _altura(f, e.sobe_f)
				e.sobe_t = _altura(t, e.sobe_t)
			f.y += e.sobe_f
			t.y += e.sobe_t
		if f.distance_squared_to(t) > 0.1:
			var antes := c.rotation.y
			c.global_transform = Transform3D(Basis.looking_at(f - t), (f + t) / 2)
			e.y = c.position.y
			vira = angle_difference(antes, c.rotation.y) / dt
	c.lateral = 0.0
	if e.longe < 80.0:  # de perto, mergulha na freada, deita na curva e esterça
		c._volante = lerpf(c._volante, atan(vira * c.dados.eixo * 2.0 / maxf(1.0, e.v)), 1.0 - exp(-dt * 9.0))
		c._balancar(Vector2(-vira * e.v, a if e.v > 0.0 else 0.0), dt)
		c._girar_rodas(c.comando, dt)
	if (_quadro + c.get_instance_id() / 64) % 4 == 0:
		c._aparencia()

func _da_para_parar(c: Carro, espaco: float) -> float:
	## Maior velocidade que ainda para nesse espaço, com folga: o ônibus freia antes do hatch.
	return minf(maxf(0.0, espaco) * 1.3, sqrt(2.0 * c.dados.freio * 0.6 * maxf(0.0, espaco)))

func _frente(c: Carro, longe: float, por := PackedVector3Array()) -> float:
	## Distância livre à frente do carro, em linha reta ou ao longo de "por".
	var livre := longe
	var meio: float = c.dados.L / 2
	var p := c.global_position
	if por.is_empty():
		por = PackedVector3Array([p, p - c.global_basis.z * (longe + 10.0)])
	var perto := []
	if trama:
		var m := _celula(p, 16.0)
		for x in range(-2, 3):
			for z in range(-2, 3):
				perto.append_array(_soltos.get(m + Vector2i(x, z), []))
	else:
		for g in ["carros", "personagens", "pedestres"]:
			perto.append_array(get_tree().get_nodes_in_group(g))
	_barrou = null
	for o in perto:
		if not is_instance_valid(o) or o == c or (o is Personagem and o.carro):
			continue
		var q: Vector3 = o.global_position
		if absf(q.y - p.y) > 3.5:
			continue  # passa por cima ou por baixo do viaduto
		var antes := 0.0
		for i in por.size() - 1:
			var f := por[i + 1] - por[i]
			f.y = 0.0
			var comp := f.length()
			if comp < 0.01:
				continue
			f /= comp
			var w := q - por[i]
			var ad := w.x * f.x + w.z * f.z
			if ad >= 0.0 and (ad <= comp or i == por.size() - 2 and ad <= comp + 6.0):
				var folga: float = c.dados.W / 2 + 0.4
				var tam := 0.4
				if o is Carro:
					var cruza := absf(o.global_basis.z.dot(f))
					tam = lerpf(o.dados.W / 2, o.dados.L / 2, cruza)
					folga = lerpf(o.dados.L / 2, o.dados.W / 2, cruza) + c.dados.W / 2 + 0.2
				if absf(w.z * f.x - w.x * f.z) < folga:
					var d := antes + ad - meio - tam
					if d < livre:
						livre = d
						_barrou = o
					break
			antes += comp
	return livre

func _mirar(c: Carro, alvo: Vector3, v: float, cmd: Comando) -> void:
	var l := c.global_basis.inverse() * (alvo - c.global_position)
	var torto := atan2(l.x, -l.z)
	cmd.mover.x = clampf(torto * 2.2, -1.0, 1.0)
	if absf(torto) > 0.3:  # freia antes da curva: a rua é estreita e o pneu tem limite
		var fecha := clampf((absf(torto) - 0.3) / 1.3, 0.0, 1.0)
		v = minf(v, lerpf(14.0, 4.5, fecha) * sqrt(c.dados.aderencia / 12.0))
	var falta := v - c.velocidade
	cmd.mover.y = clampf(falta * 0.6, -1.0, 1.0)
	if v < 0.1 and c.velocidade < 0.4:
		c.velocidade = move_toward(c.velocidade, 0.0, 0.2)
		cmd.mover.y = 0.0

# ---------- inspetoria ----------

func _procurado(p: Vector3) -> Node3D:
	## O jogador à vista mais perto de p.
	var melhor: Node3D = null
	for j in olhos():
		if not j.efeitos.tem("invisivel") and (not melhor or j.global_position.distance_to(p) < melhor.global_position.distance_to(p)):
			melhor = j
	return melhor

func _inspetoria(js: Array) -> void:
	var quer := clampi(int(ceil(Partida.procurado)) - 1, 0, 3)
	while viaturas.size() > quer:
		viaturas.pop_back().queue_free()
	for c in viaturas.duplicate():
		if longe_de(c.global_position, js) > 170.0 or c.capotado:
			viaturas.erase(c)
			c.queue_free()
	if viaturas.size() >= quer:
		return
	var o: Vector3 = js[viaturas.size() % js.size()].global_position
	for tenta in 4:  # vindo para cá: de costas, ela ia embora até sumir do mapa
		var l := _lugar(o, 55.0, 110.0)
		if l.is_empty() or longe_de(l[2], js) < 50.0:
			continue
		var s: int = l[0]
		var r := trama.rumo(s, l[1])
		if r.dot(o - l[2]) < 0.0:
			r = -r
			l[2] = trama.ponto(s, l[1], -trama.faixa[s])
		if not _tem_chao(l[2]):
			continue
		var c := criar("viatura", l[2] + Vector3(0, 0.05 + _altura(l[2]), 0), atan2(-r.x, -r.z))
		c.ligado = true
		c.velocidade = 8.0
		viaturas.append(c)
		return

func _nome_do_no(n: int) -> Variant:
	## Na grade, o cruzamento se chama Vector2i, e é assim que ele fica no carro.
	return n if cid is CidadeNova else Vector2i(n % (cid.colunas + 1), n / (cid.colunas + 1))

func _pela_rua(c: Carro, o: Vector3) -> Vector3:
	## Ponto a seguir no eixo da rua, de cruzamento em cruzamento, até perto de o.
	## No carro ficam "via" (o sentido em que vai) e "para" (o cruzamento da frente).
	if not trama:
		_preparar()
	var p := c.global_position
	var la := trama.achar(o, 400.0)
	if la.is_empty():
		return o
	var falta := trama.custos(la[0] >> 1, la[1])
	var t: int = la[0] >> 1
	if not c.has_meta("para") or not c.has_meta("via"):
		var eu := trama.achar(p, 400.0)
		if eu.is_empty():
			return o
		var bico := -c.global_basis.z
		var melhor := INF
		c.set_meta("via", eu[0])  # se nenhum sentido chega lá (custo infinito), vai por este mesmo
		for s in [eu[0], eu[0] ^ 1]:
			var x: float = eu[1] if s & 1 == 0 else trama.comp[s] - eu[1]
			var custo_ := trama.comp[s] - x + falta[trama.ate[s]] + (16.0 if bico.dot(trama.rumo(s, x)) < 0.0 else 0.0)
			if s >> 1 == t and (la[1] if s & 1 == 0 else trama.comp[s] - la[1]) >= x:
				custo_ -= trama.comp[s] - x  # é nesta mesma rua, para a frente
				custo_ = minf(custo_, 0.0)
			if custo_ < melhor:
				melhor = custo_
				c.set_meta("via", s)
	var s: int = c.get_meta("via")
	var q := trama._curvas[s >> 1].get_closest_offset(p)
	var d := q if s & 1 == 0 else trama.comp[s] - q
	var fora := trama.ponto(s, d).distance_to(p)
	var no: Vector3 = cid.ruas.nos[trama.ate[s]]
	c.set_meta("para", _nome_do_no(trama.ate[s]))
	if fora > 34.0:  # saiu do caminho: recomeça
		var a := trama.achar(p, 400.0)
		if a.is_empty():
			return o
		c.set_meta("para", _nome_do_no(trama.ate[a[0]]))
		c.set_meta("via", a[0])
		return trama.ponto(a[0], a[1])
	var chega: float = la[1] if s & 1 == 0 else trama.comp[s] - la[1]
	var aqui: bool = s >> 1 == t and chega >= d - 4.0
	if not aqui and p.distance_to(no) < 10.0 and no.distance_to(o) > 10.0:
		var melhor := INF
		var vai := s
		for x in cid.ruas.saem[trama.ate[s]]:  # voltar por onde veio custa caro: a rua é estreita
			var k := Trama.numero(x)
			var e := trama.comp[k] + falta[trama.ate[k]]
			if k >> 1 == t:
				e = minf(e, la[1] if k & 1 == 0 else trama.comp[k] - la[1])
			e += 210.0 if k == s ^ 1 else 0.0
			if e < melhor:
				melhor = e
				vai = k
		s = vai
		c.set_meta("via", s)
		c.set_meta("para", _nome_do_no(trama.ate[s]))
		d = 0.0
	return trama.ponto(s, minf(d + maxf(3.0, 13.0 - fora), chega if aqui else trama.comp[s]))  # longe do eixo, volta primeiro para a rua

func _perseguir(c: Carro, dt: float) -> void:
	c.comando.freio_mao = false
	var quem := _procurado(c.global_position)
	if cegas > 0.0 or quem == null:  # perdeu de vista: para e procura
		c.comando.mover = Vector2.ZERO
		c.comando.freio_mao = true
		return
	var o := quem.global_position
	var alvo := o
	var d := c.global_position.distance_to(o)
	var reta := d
	var teto := 21.0
	if d > 26.0:  # longe: vai pelas ruas
		alvo = _pela_rua(c, o)
		if alvo.distance_to(c.global_position) < 4.0:  # fim da rua: daqui, direto
			alvo = o
		if c.has_meta("via"):
			var s: int = c.get_meta("via")
			var q := trama._curvas[s >> 1].get_closest_offset(c.global_position)
			q = q if s & 1 == 0 else trama.comp[s] - q
			reta = trama.comp[s] - q
			teto = minf(21.0, trama.limite(s, q) * (1.25 if trama.limite(s, q) < 9.0 else 2.1))
		else:  # ele ou o jogador está longe de qualquer rua: vai reto, sem pressa
			teto = 12.0
	elif c.has_meta("para"):
		c.remove_meta("para")
	var v := teto if reta > 24.0 else 9.0  # corre na reta e freia para o cruzamento
	if not quem.carro and d < 9.0:
		v = 0.0
	if desencalhar(c, dt, v, c.comando):
		return
	_mirar(c, alvo, v, c.comando)
	c.comando.mover.y = clampf(c.comando.mover.y * 2.0, -1.0, 1.0)

func desencalhar(c: Carro, dt: float, v: float, cmd: Comando) -> bool:
	## Dá ré quando fica preso. Devolve verdadeiro enquanto manobra.
	var re: float = c.get_meta("re", 0.0)
	if re > 0.0:
		c.set_meta("re", re - dt)
		cmd.mover = Vector2(c.get_meta("lado", -0.8), -1.0)
		return true
	var preso: float = c.get_meta("preso", 0.0)
	preso = preso + dt if absf(c.velocidade) < 1.0 and v > 0.0 else 0.0
	if preso > 1.4:
		c.set_meta("re", randf_range(1.0, 2.2))
		c.set_meta("lado", [-0.8, 0.8].pick_random())
		preso = 0.0
	c.set_meta("preso", preso)
	return false
