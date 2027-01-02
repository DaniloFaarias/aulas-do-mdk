class_name RedeMundo
extends Node
## O mundo da partida em rede é um só, o de quem hospeda: carros, gente, inspetores, sinais, trem e
## procurado. Lá tudo é simulado em volta de todos os jogadores (Partida.convidados). Quem entra vira
## espelho: não cria ninguém, mostra o que chega e manda de volta o que fez (pegou um carro, bateu, socou).
## O que nasce, some ou muda de dono vai garantido; a posição vai dez vezes por segundo e pode se perder.
## Cada coisa tem um número, dado por quem hospeda. O inspetor do colégio é sempre o 1.

const ENVIO := 0.1
const REPETE := 10                 ## quem está parado só é reenviado de tantos em tantos envios
const VE_CARRO := 210.0
const VE_GENTE := 115.0
const SOBRA := 20.0                ## passou disto além do alcance, some
const MAXIMO := 1100               ## bytes por pacote, para caber inteiro na rede
const PARADOS := ["parado", "bracos", "telefone", "conversa", "nao", "zumbi"]
const FEITICOS := ["cego", "encantado", "congelado", "dancando", "fugindo", "preso", "banido", "controlado", "distraido", "lento"]
const DO_COLEGIO := 1

var rede: Rede
var jogo: Jogo
var espelho := false
# quem hospeda
var _sabe := {}            ## peer -> {"c": {número: [posição, marcas]}, "g": {...}, "i": {...}}
var _por_numero := {}      ## número -> nó
var _proximo := 10
var _levados := {}         ## número do carro -> peer que o pegou
var _deixados: Array = []  ## carros que alguém de fora largou: somem quando todos vão embora
var _ligou_sons := false
# quem entrou
var carros := {}           ## número -> {c, t, v, parou}
var gente := {}            ## número -> pessoa, como em Gente.lista
var inspetores := {}       ## número -> {i, em, vel, giro, t}
var _meu: Carro            ## o carro que dirijo, para notar quando largo
var _tomados := {}         ## número -> carro que peguei
var _procurado := 0.0      ## o último valor acertado com quem hospeda
var _cego := 0.0
var _trancos := {}         ## carro remoto -> [empurrão, onde]
var _susto := 0.0
# os dois
var _ignora := {}          ## "peer:chave" de carro que já voltou para o mundo
var _conta := 0.0
var _vez := 0

func _ready() -> void:
	name = "Mundo"

func _exit_tree() -> void:
	refletir(false)

func refletir(sim: bool) -> void:
	## Troca o mundo daqui pelo de quem hospeda, ou de volta.
	if sim == espelho or not is_instance_valid(jogo) or not is_instance_valid(jogo.transito):
		return
	espelho = sim
	jogo.transito.esvaziar()
	jogo.gente.esvaziar()
	for e in carros.values():
		if is_instance_valid(e.c) and not e.c.motorista:
			e.c.queue_free()
	carros.clear()
	gente.clear()
	inspetores.clear()
	_tomados.clear()
	jogo.transito.espelho = sim
	jogo.gente.espelho = sim
	jogo.inspetor.espelho = sim
	_procurado = Partida.procurado
	var ligar := {jogo.transito.tomou: _tomou, jogo.transito.pediu_desvirar: _pediu_desvirar, jogo.gente.pediu: _pediu_na_gente}
	for s: Signal in ligar:
		if sim:
			s.connect(ligar[s])
		elif s.is_connected(ligar[s]):
			s.disconnect(ligar[s])
	if sim:
		_por_inspetor(DO_COLEGIO, jogo.inspetor)
	else:
		jogo.inspetor.dormir()

func _physics_process(dt: float) -> void:
	if not rede.ligada():
		return
	_susto = maxf(0.0, _susto - dt)
	_conta += dt
	var agora := _conta >= ENVIO
	if agora:
		_conta = fmod(_conta, ENVIO)
		_vez += 1
	if multiplayer.is_server():
		if agora and not rede.bonecos.is_empty():
			_hospedar()
	elif espelho:
		_mostrar(dt)
		if agora:
			_contar_o_que_fiz()
	if agora:
		_mandar_trancos()

# ---------- quem hospeda ----------

func saiu(peer: int) -> void:
	_sabe.erase(peer)

func _numero(n: Node) -> int:
	if not n.has_meta("rede_n"):
		_proximo += 1
		n.set_meta("rede_n", _proximo)
		_por_numero[_proximo] = n
	return n.get_meta("rede_n")

func _no(numero: int) -> Node:
	var n = _por_numero.get(numero)
	return n if is_instance_valid(n) and not n.is_queued_for_deletion() else null

func _hospedar() -> void:
	if not _ligou_sons and jogo.transito.efeitos:
		_ligou_sons = true
		jogo.transito.efeitos.soou.connect(func(c, nome): _a_quem_ve("c", c, func(peer, n): _som.rpc_id(peer, n, nome)))
		jogo.gente.falou.connect(func(p, texto): _a_quem_ve("g", p.no, func(peer, n): _fala.rpc_id(peer, n, texto)))
		jogo.inspetor.set_meta("rede_n", DO_COLEGIO)
		_por_numero[DO_COLEGIO] = jogo.inspetor
	var autos := get_tree().get_nodes_in_group("carros").filter(func(c): return not c.remoto and not c.is_queued_for_deletion() and not c.motorista in Partida.jogadores)
	for peer in rede.bonecos:
		if not _sabe.has(peer):
			_sabe[peer] = {"c": {}, "g": {}, "i": {}}
		var o: Vector3 = rede.bonecos[peer].global_position
		_carros_para(peer, o, autos)
		_gente_para(peer, o)
		_inspetores_para(peer, o)
		if _vez % 3 == 0:
			_geral.rpc_id(peer, jogo.cidade._t, Partida.procurado, jogo.transito.cegas, _do_trem())
	if _vez % 20 == 0:
		_arrumar()

func _arrumar() -> void:
	## Esquece número de quem já se foi e recolhe carro largado que ficou longe de todo mundo.
	for n in _por_numero.keys():
		if not is_instance_valid(_por_numero[n]):
			_por_numero.erase(n)
	for c in _deixados.duplicate():
		if not is_instance_valid(c) or c.motorista:
			_deixados.erase(c)
		elif Transito.longe_de(c.global_position, Partida.todos()) > VE_CARRO + SOBRA:
			_deixados.erase(c)
			c.queue_free()

func _a_quem_ve(tipo: String, no: Node, faz: Callable) -> void:
	if not rede.ligada() or not no.has_meta("rede_n"):
		return
	for peer in _sabe:
		if _sabe[peer][tipo].has(no.get_meta("rede_n")):
			faz.call(peer, no.get_meta("rede_n"))

func _sumir_para(peer: int, tipo: String, vivos: Dictionary) -> void:
	var some := []
	for n in _sabe[peer][tipo].keys():
		if not vivos.has(n):
			some.append(n)
			_sabe[peer][tipo].erase(n)
	if not some.is_empty():
		_some.rpc_id(peer, tipo, some)

func _mudou(peer: int, tipo: String, n: int, em: Vector3, marcas: int) -> bool:
	## Vale mandar de novo? Quem não saiu do lugar vai só de vez em quando, caso o último tenha se perdido.
	var antes: Array = _sabe[peer][tipo][n]
	if antes[1] == marcas and antes[0].distance_squared_to(em) < 0.0001 and (_vez + n) % REPETE:
		return false
	antes[0] = em
	antes[1] = marcas
	return true

func _marcas_do_carro(c: Carro) -> int:
	var e: Dictionary = jogo.transito._ia.get(c, {})
	return int(c.ligado) | int(c.capotado) << 1 | int(e.get("susto", 0.0) > 0.0) << 2

func _carros_para(peer: int, o: Vector3, autos: Array) -> void:
	var sabe: Dictionary = _sabe[peer].c
	var vivos := {}
	var b := StreamPeerBuffer.new()
	for c: Carro in autos:
		var n := _numero(c)
		var d := c.global_position.distance_to(o)
		if d > VE_CARRO + (SOBRA if sabe.has(n) else 0.0):
			continue
		vivos[n] = true
		if not sabe.has(n):
			sabe[n] = [Vector3.INF, 0]
			if not c.amassou.is_connected(_amassou):
				c.amassou.connect(_amassou)
			_nasce_carro.rpc_id(peer, n, {"tipo": c.tipo, "cor": c.cor, "t": c.global_transform.orthonormalized(), "transito": c.do_transito, "viatura": c in jogo.transito.viaturas,
				"motoboy": c.get_meta("motoboy", 0), "estrago": c.estrago, "marcas": _marcas_do_carro(c)})
		var m := _marcas_do_carro(c)
		if not _mudou(peer, "c", n, c.global_position, m):
			continue
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		b.put_u32(n)
		for x in [p.x, p.y, p.z]:
			b.put_float(x)
		for x in [q.x, q.y, q.z, q.w]:
			b.put_16(roundi(x * 32767.0))
		b.put_16(clampi(roundi(c.velocidade * 100.0), -32000, 32000))
		b.put_u8(m)
		if b.get_size() > MAXIMO:
			_onde_carros.rpc_id(peer, b.data_array)
			b = StreamPeerBuffer.new()
	if b.get_size() > 0:
		_onde_carros.rpc_id(peer, b.data_array)
	_sumir_para(peer, "c", vivos)

func _marcas_da_pessoa(p: Dictionary) -> int:
	var f: String = p.get("feitico", "")
	return int(p.get("caido", 0.0) > 0.0) | int(not p.fixo.is_empty() and p.fixo.senta) << 1 | int(f == "dancando") << 2 | int(p.anim.celular > 0.5) << 3 \
		| int(p.anim.andar == "anda_formal") << 4 | int(f == "congelado") << 5 | int(f == "encantado") << 6 | int(p.medo > 0.0) << 7

func _gente_para(peer: int, o: Vector3) -> void:
	var sabe: Dictionary = _sabe[peer].g
	var vivos := {}
	var b := StreamPeerBuffer.new()
	for p in jogo.gente.lista:
		if not is_instance_valid(p.no) or p.get("some", false):
			continue
		var n := _numero(p.no)
		var em: Vector3 = p.no.global_position
		if em.distance_to(o) > VE_GENTE + (SOBRA if sabe.has(n) else 0.0):
			continue
		vivos[n] = true
		if not sabe.has(n):
			sabe[n] = [Vector3.INF, 0]
			_nasce_pessoa.rpc_id(peer, n, {"visual": p.visual, "modelo": p.no.scene_file_path.get_file().get_basename(), "em": em, "giro": p.no.rotation.y, "passada": p.anim.passada, "pelo": p.get("pelo", -1)})
		var m := _marcas_da_pessoa(p) | maxi(0, PARADOS.find(p.anim.parado)) << 8 | roundi(fposmod(p.no.rotation.y, TAU) / TAU * 255.0) << 16
		if not _mudou(peer, "g", n, em, m):
			continue
		b.put_u32(n)
		for x in [em.x, em.y, em.z]:
			b.put_float(x)
		b.put_u32(m)
		if b.get_size() > MAXIMO:
			_onde_gente.rpc_id(peer, b.data_array)
			b = StreamPeerBuffer.new()
	if b.get_size() > 0:
		_onde_gente.rpc_id(peer, b.data_array)
	_sumir_para(peer, "g", vivos)

func _inspetores_para(peer: int, o: Vector3) -> void:
	## Os da missão também: só quem hospeda os põe na rua.
	var sabe: Dictionary = _sabe[peer].i
	sabe[DO_COLEGIO] = true
	var vivos := {DO_COLEGIO: true}
	var l := []
	for i: Inspetor in [jogo.inspetor] + jogo.gente.inspetores:
		if not is_instance_valid(i) or i.is_queued_for_deletion():
			continue
		var n := _numero(i)
		if n != DO_COLEGIO and i.global_position.distance_to(o) > VE_GENTE + SOBRA:
			continue
		vivos[n] = true
		sabe[n] = true
		var f := 0
		for k in FEITICOS.size():
			f |= int(i.efeitos.tem(FEITICOS[k])) << k
		l.append([n, i.global_position, i.rotation.y, i.estado, i._caido, i._anim.acao, i._anim.acao_k, f])
	_onde_inspetores.rpc_id(peer, l)
	_sumir_para(peer, "i", vivos)

func _do_trem() -> Array:
	var t: Trem = Agua.mundo.trem if is_instance_valid(Agua.mundo) else null
	return [t.d, t.v, t.estado, t.parada, t.falta] if t else []

func _amassou(c: Carro, v: Vector3, onde: Vector3) -> void:
	_a_quem_ve("c", c, func(peer, n): _mossa.rpc_id(peer, n, v, onde))

func _quem() -> Personagem:
	return rede.bonecos.get(multiplayer.get_remote_sender_id())

@rpc("any_peer", "reliable")
func _tomei(n: int, chave: int) -> void:
	## Quem entrou pegou um carro daqui: agora é dele. Se outro chegou antes, ele fica a pé.
	var peer := multiplayer.get_remote_sender_id()
	_ignora.erase("%d:%d" % [peer, chave])
	var c := _no(n) as Carro
	if _levados.get(n, peer) != peer or c and (c.motorista or c.remoto):
		_perdeu.rpc_id(peer, n)
		return
	_levados[n] = peer
	if _sabe.has(peer):
		_sabe[peer].c.erase(n)
	if not c:
		return
	if c.do_transito:
		jogo.gente.expulsar(c)
	jogo.transito.largar(c)
	c.queue_free()

@rpc("any_peer", "reliable")
func _deixei(chave: int, tipo: String, cor: Color, t: Transform3D, capotado: bool, estrago: float) -> void:
	## Quem entrou largou o carro: ele volta para o mundo, e qualquer um pode pegar.
	var peer := multiplayer.get_remote_sender_id()
	if not Carro.tipos.has(tipo):
		return
	var k := "%d:%d" % [peer, chave]
	_ignora[k] = true
	var c: Carro = rede.carros.get(k)
	rede.carros.erase(k)
	var b := _quem()
	if b and b.carro:
		rede.turma.descer(b)  # e quem ia de carona desce junto
	if is_instance_valid(c):
		c.global_transform = t
		c.remoto = false
		c.reset_physics_interpolation()
	else:
		c = jogo.transito.criar(tipo, t.origin, 0.0)
		c.cor = cor
		c.pintar(cor)
		c.global_transform = t
	c.estrago = estrago
	c.ligado = false
	c.do_transito = false
	c.velocidade = 0.0
	c.lateral = 0.0
	if capotado:
		c.capotar(Vector3.ZERO)
		if c.tombo and c.tombo.rolando():
			c.tombo._corpo.linear_velocity = Vector3.ZERO
	_deixados.append(c)
	var n := _numero(c)
	if _sabe.has(peer):
		_sabe[peer].c[n] = [Vector3.INF, 0]
	_adotou.rpc_id(peer, chave, n)

@rpc("any_peer", "reliable")
func _empurrou(n: int, v: Vector3, onde: Vector3) -> void:
	var c := _no(n) as Carro
	if c and not c.remoto:
		c.empurrar(v, onde)
		c._batida_de_lado(v)

@rpc("any_peer", "reliable")
func _desvirou(n: int) -> void:
	var c := _no(n) as Carro
	if c and c.tombo and _quem():
		c.tombo.usar(_quem())

@rpc("any_peer", "reliable")
func _na_gente(n: int, o_que: String, d: Array) -> void:
	if o_que == "susto":
		jogo.gente.assustar(d[0], minf(d[1], 60.0), d[2])
		return
	var no := _no(n)
	if not no or not no.has_meta("gente"):
		return
	match o_que:
		"golpe": jogo.gente.levar_golpe(no, d[0], _quem())
		"feitico": jogo.gente.enfeiticar(no.get_meta("gente"), d[0], d[1], _quem())

@rpc("any_peer", "reliable")
func _no_inspetor(n: int, o_que: String, d: Array) -> void:
	var i := _no(n) as Inspetor
	if not i:
		return
	match o_que:
		"golpe": i.atingir(d[0], d[1], d[2], _quem())
		"feitico": i.enfeiticar(d[0], d[1], _quem())
		"derrubar": i.derrubar(d[0], d[1])
		"ouvir": i.ouvir(d[0])

@rpc("any_peer", "reliable")
func _aprontei(quanto: float) -> void:
	## O procurado é da turma: cada um manda só o que somou ou tirou.
	if quanto > 0.0:
		Partida.aprontou(quanto)
	else:
		Partida.procurado = clampf(Partida.procurado + quanto, 0.0, 5.0)

@rpc("any_peer", "reliable")
func _ceguei(t: float) -> void:
	jogo.transito.cegas = maxf(jogo.transito.cegas, minf(t, 120.0))

# ---------- quem entrou: o que chega ----------

@rpc("authority", "reliable")
func _nasce_carro(n: int, d: Dictionary) -> void:
	if not espelho or carros.has(n) or not Carro.tipos.has(d.tipo):
		return
	var c := Carro.new()
	c.tipo = d.tipo
	c.cor = d.cor
	c.remoto = true
	c.mundo_id = n
	c.transform = d.t
	c.do_transito = d.transito
	c.ligado = bool(d.marcas & 1)
	c.estrago = d.estrago
	jogo.transito.add_child(c)
	c.reset_physics_interpolation()
	if c.estrago > Carro.FUMACA and not c.dados.has("moto"):
		c._casco.add_child(c._fumaca())
	if d.viatura:
		jogo.transito.viaturas.append(c)
	elif d.transito:
		jogo.transito._ia[c] = {"susto": 0.0, "trilho": false}
	if d.motoboy > 0 and jogo.transito.efeitos:
		jogo.transito.efeitos.motoboy(c, d.tipo == "moto", d.motoboy)
	_seguir_carro(n, c, d.t)

func _seguir_carro(n: int, c: Carro, t: Transform3D) -> void:
	carros[n] = {"c": c, "t": t, "v": 0.0, "parou": false}
	ouvir_trancos(c)

func ouvir_trancos(c: Carro) -> void:
	if not c.empurrado.is_connected(_empurraram):
		c.empurrado.connect(_empurraram)
		c.travou.connect(rede.turma.travou)

@rpc("authority", "reliable")
func _nasce_pessoa(n: int, d: Dictionary) -> void:
	if not espelho or gente.has(n):
		return
	var no: Node3D
	if not d.visual.is_empty():
		no = GenteVisual.montar(d.visual)
	elif ResourceLoader.exists("res://assets/bonecos/%s.glb" % d.modelo):
		no = (load("res://assets/bonecos/%s.glb" % d.modelo) as PackedScene).instantiate()
	else:
		return
	no.add_to_group("pedestres")
	no.position = d.em
	no.rotation.y = d.giro
	jogo.gente.add_child(no)
	no.reset_physics_interpolation()
	var p := {"no": no, "anim": Animador.new(no), "visual": d.visual, "medo": 0.0, "perto": true, "em": d.em, "vel": Vector3.ZERO, "giro": d.giro, "marcas": 0, "t": 0.0, "junta": 0.0, "fixo": {}}
	p.anim.passada = d.passada
	no.set_meta("gente", p)
	if d.pelo >= 0 and jogo.gente.lugares:
		p.pelo = d.pelo
		jogo.gente.lugares.cachorro(p)
	gente[n] = p
	jogo.gente.lista.append(p)

func _por_inspetor(n: int, i: Inspetor) -> void:
	inspetores[n] = {"i": i, "em": i.global_position, "vel": Vector3.ZERO, "giro": i.rotation.y, "t": 0.0}
	if not i.sofreu.is_connected(_sofreu):
		i.sofreu.connect(_sofreu)

@rpc("authority", "reliable")
func _some(tipo: String, quais: Array) -> void:
	for n in quais:
		match tipo:
			"c":
				if carros.has(n):
					var c = carros[n].c
					carros.erase(n)
					if is_instance_valid(c) and c.mundo_id == n:
						jogo.transito.viaturas.erase(c)
						jogo.transito._ia.erase(c)
						c.queue_free()
			"g":
				if gente.has(n):
					jogo.gente.lista.erase(gente[n])
					if is_instance_valid(gente[n].no):
						gente[n].no.queue_free()
					gente.erase(n)
			"i":
				if n != DO_COLEGIO and inspetores.has(n):
					var i = inspetores[n].i
					inspetores.erase(n)
					jogo.gente.inspetores.erase(i)
					if is_instance_valid(i):
						i.queue_free()

@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _onde_carros(d: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new()
	b.data_array = d
	while b.get_available_bytes() >= 27:
		var n := b.get_u32()
		var p := Vector3(b.get_float(), b.get_float(), b.get_float())
		var q := Quaternion(b.get_16() / 32767.0, b.get_16() / 32767.0, b.get_16() / 32767.0, b.get_16() / 32767.0).normalized()
		var v := b.get_16() / 100.0
		var m := b.get_u8()
		if not carros.has(n) or not is_instance_valid(carros[n].c):
			continue
		var e: Dictionary = carros[n]
		e.t = Transform3D(Basis(q), p)
		e.v = v
		e.parou = false
		e.c.ligado = bool(m & 1)
		e.c.capotado = bool(m & 2)
		if jogo.transito._ia.has(e.c):
			jogo.transito._ia[e.c].susto = 1.0 if m & 4 else 0.0

@rpc("authority", "unreliable_ordered", "call_remote", 3)
func _onde_gente(d: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new()
	b.data_array = d
	while b.get_available_bytes() >= 20:
		var n := b.get_u32()
		var em := Vector3(b.get_float(), b.get_float(), b.get_float())
		var m := b.get_u32()
		if not gente.has(n):
			continue
		var p: Dictionary = gente[n]
		_chegou(p, em, (m >> 16 & 255) / 255.0 * TAU)
		p.medo = 1.0 if m & 128 else 0.0
		p.anim.parado = PARADOS[mini(m >> 8 & 255, PARADOS.size() - 1)]
		p.anim.andar = "anda_formal" if m & 16 else "anda"
		p.anim.dancando = bool(m & 4)
		if m & 32 and not p.marcas & 32:
			p.gelo = Enfeite.gelo(p.no)
		elif p.marcas & 32 and not m & 32:
			Enfeite.degelo(p.no, p.gelo)
		if m & 64 and not p.marcas & 64:
			Enfeite.letra(p.no, "♥", Color(1.0, 0.45, 0.65), 2.5)
		p.marcas = m

static func _chegou(e: Dictionary, em: Vector3, giro: float) -> void:
	## Anota o lugar novo e acha a velocidade pelo anterior: serve para o passo e para não andar aos trancos.
	var t: float = maxf(ENVIO, e.t)
	var v: Vector3 = (em - e.get("veio", em)) / t
	e.vel = v if v.length() < 15.0 else Vector3.ZERO
	e.veio = em
	e.em = em
	e.giro = giro
	e.t = 0.0

@rpc("authority", "unreliable_ordered", "call_remote", 4)
func _onde_inspetores(l: Array) -> void:
	if not espelho:
		return
	for d in l:
		var n: int = d[0]
		if not inspetores.has(n):
			var novo := Inspetor.new()
			novo.na_rua = true
			novo.espelho = true
			novo.position = d[1]
			jogo.gente.add_child(novo)
			jogo.gente.inspetores.append(novo)
			_por_inspetor(n, novo)
		var i: Inspetor = inspetores[n].i
		if not is_instance_valid(i):
			continue
		_chegou(inspetores[n], d[1], d[2])
		i.estado = d[3]
		i._caido = d[4]
		i._anim.acao = d[5]
		i._anim.acao_k = d[6]
		for k in FEITICOS.size():
			var tem := bool(d[7] >> k & 1)
			if tem and not i.efeitos.tem(FEITICOS[k]):
				i._enfeiticar(FEITICOS[k], 1e6)
				i.estado = d[3]
			elif not tem and i.efeitos.tem(FEITICOS[k]):
				i.efeitos.tirar(FEITICOS[k])
		i.visible = i.estado != Inspetor.Estado.DORMINDO and not i.efeitos.tem("banido")
		i.collision_layer = 4 if i.visible else 0

@rpc("authority", "unreliable_ordered", "call_remote", 5)
func _geral(sinal: float, procurado: float, cegas: float, trem: Array) -> void:
	if not espelho:
		return
	if absf(jogo.cidade._t - sinal) > 0.15:
		jogo.cidade._t = sinal
	_contar_procurado()  # o que fiz desde o último envio não se perde
	Partida.procurado = procurado
	_procurado = procurado
	if jogo.transito.cegas <= _cego + 0.5:  # senão fui eu agora, e quem hospeda ainda não sabe
		jogo.transito.cegas = cegas
		_cego = cegas
	var t: Trem = Agua.mundo.trem if is_instance_valid(Agua.mundo) else null
	if t and trem.size() == 5:
		var falta := wrapf(trem[0] - t.d, -t.total() / 2, t.total() / 2)
		t.d += falta if absf(falta) > 40.0 else falta * 0.2
		t.v = trem[1]
		t.estado = trem[2]
		t.parada = trem[3]
		t.falta = trem[4]

@rpc("authority", "unreliable")
func _som(n: int, nome: String) -> void:
	if not carros.has(n) or not is_instance_valid(carros[n].c) or not jogo.transito.efeitos:
		return
	var c: Carro = carros[n].c
	match nome:
		"buzina": jogo.transito.efeitos.tocar_buzina(c)
		"freada": jogo.transito.efeitos.freada(c)
		"batida": jogo.transito.efeitos.bateu(c)

@rpc("authority", "unreliable")
func _fala(n: int, texto: String) -> void:
	if gente.has(n) and is_instance_valid(gente[n].no):
		jogo.gente._fala(gente[n], texto)

@rpc("authority", "reliable")
func _mossa(n: int, v: Vector3, onde: Vector3) -> void:
	if carros.has(n) and is_instance_valid(carros[n].c):
		carros[n].c._estragar(v, onde)

@rpc("authority", "reliable")
func _perdeu(n: int) -> void:
	## Outro pegou o mesmo carro um instante antes.
	var c = _tomados.get(n)
	_tomados.erase(n)
	if not is_instance_valid(c):
		return
	_meu = null
	for p in c.quem_esta():
		p.sair()
	c.queue_free()
	rede.mudou.emit("Outro da turma pegou esse carro primeiro.")

@rpc("authority", "reliable")
func _adotou(chave: int, n: int) -> void:
	## O carro que larguei voltou para o mundo com este número. O corpo daqui continua servindo.
	var c := instance_from_id(chave) as Carro
	if not is_instance_valid(c) or not espelho:
		return
	if c.motorista:  # já entrei de novo
		_tomados[n] = c
		_tomei.rpc_id(1, n, chave)
		return
	c.remoto = true
	c.mundo_id = n
	_seguir_carro(n, c, c.global_transform.orthonormalized())

# ---------- quem entrou: o que aparece e o que volta ----------

func _mostrar(dt: float) -> void:
	var olho := jogo.jogador.global_position
	var k := 1.0 - exp(-dt * 11.0)
	for n in carros.keys():
		var e: Dictionary = carros[n]
		if not is_instance_valid(e.c) or not e.c.remoto:
			carros.erase(n)
			continue
		if e.parou:
			continue
		var c: Carro = e.c
		c.velocidade = e.v
		e.t.origin -= e.t.basis.z * e.v * dt  # entre um pacote e outro, segue reto
		if c.global_position.distance_squared_to(e.t.origin) > 144.0:
			c.global_transform = e.t
			c.reset_physics_interpolation()
		else:
			c.global_transform = c.global_transform.orthonormalized().interpolate_with(e.t, k)
			e.parou = e.v == 0.0 and c.global_transform.is_equal_approx(e.t)
	var i := 0
	for p in gente.values():
		i += 1
		if not is_instance_valid(p.no):
			continue
		p.perto = p.no.global_position.distance_to(olho) < 30.0
		p.anim.suave = p.perto
		p.junta += dt
		if p.perto or (i + Engine.get_physics_frames()) % 3 == 0:
			_mostrar_pessoa(p, p.junta)
			p.junta = 0.0
	for e in inspetores.values():
		if is_instance_valid(e.i) and e.i.estado != Inspetor.Estado.DORMINDO:
			_mostrar_inspetor(e, dt)

static func _levar(no: Node3D, e: Dictionary, dt: float) -> float:
	## Anda o boneco até onde ele deve estar agora. Devolve a velocidade, para o passo.
	e.t += dt
	if e.t < 0.3:
		e.em += e.vel * dt
	var k := 1.0 - exp(-dt * 10.0)
	if no.global_position.distance_to(e.em) > 6.0:
		no.global_position = e.em
		no.reset_physics_interpolation()
	else:
		no.global_position = no.global_position.lerp(e.em, k)
	no.rotation.y = lerp_angle(no.rotation.y, e.giro, k)
	return Vector2(e.vel.x, e.vel.z).length() if e.t < 0.3 else 0.0

func _mostrar_pessoa(p: Dictionary, dt: float) -> void:
	var v := _levar(p.no, p, dt)
	if p.marcas & 32:  # congelado não mexe nem a animação
		return
	p.anim.celular = move_toward(p.anim.celular, 1.0 if p.marcas & 8 else 0.0, dt * 3.0)
	if p.has("cao"):
		p.cao.speed_scale = clampf(v / 1.4, 0.0, 2.5)
	p.anim.atualizar(dt, v if not p.marcas & 7 else 0.0, Animador.CAIDO if p.marcas & 1 else Animador.SENTADO if p.marcas & 2 else Animador.DE_PE)

func _mostrar_inspetor(e: Dictionary, dt: float) -> void:
	var i: Inspetor = e.i
	var v := _levar(i, e, dt)
	i.velocity = e.vel
	if i.efeitos.tem("congelado"):
		return
	i._anim.dancando = i.efeitos.tem("dancando")
	i._anim.perseguindo = i.estado == Inspetor.Estado.PERSEGUE
	i._anim.atualizar(dt, v if not i._caido else 0.0, Animador.CAIDO if i._caido else Animador.DE_PE)

func _contar_o_que_fiz() -> void:
	_contar_procurado()
	if jogo.transito.cegas > _cego + 0.5:
		_ceguei.rpc_id(1, jogo.transito.cegas)
	_cego = jogo.transito.cegas
	# larguei o carro que dirigia: ele passa a ser do mundo
	var c := jogo.jogador.carro
	if is_instance_valid(_meu) and _meu != c and _meu.is_in_group("carros") and not _meu.remoto and not _meu.motorista and not _meu.is_queued_for_deletion():
		_deixei.rpc_id(1, _meu.get_instance_id(), _meu.tipo, _meu.cor, _meu.global_transform.orthonormalized(), _meu.capotado, _meu.estrago)
	_meu = c if c and c.motorista == jogo.jogador and not c is Aeronave and not c is Barco else null

func _contar_procurado() -> void:
	if absf(Partida.procurado - _procurado) > 0.001:
		_aprontei.rpc_id(1, Partida.procurado - _procurado)
		_procurado = Partida.procurado

func _tomou(c: Carro, n: int) -> void:
	carros.erase(n)
	_tomados[n] = c
	_tomei.rpc_id(1, n, c.get_instance_id())

func _pediu_desvirar(c: Carro) -> void:
	_desvirou.rpc_id(1, c.mundo_id)

func _numero_da_pessoa(no: Node3D) -> int:
	for n in gente:
		if gente[n].no == no:
			return n
	return 0

func _pediu_na_gente(no: Node3D, o_que: String, d: Array) -> void:
	if o_que == "susto":
		if _susto > 0.0:  # o fedor chama a cada quadro
			return
		_susto = 0.25
	_na_gente.rpc_id(1, _numero_da_pessoa(no) if no else 0, o_que, d)

func _sofreu(i: Inspetor, o_que: String, d: Array) -> void:
	for n in inspetores:
		if inspetores[n].i == i:
			_no_inspetor.rpc_id(1, n, o_que, d)

# ---------- batida em carro de outro computador ----------

func _empurraram(c: Carro, v: Vector3, onde: Vector3) -> void:
	## A mesma batida dura alguns quadros: vale a pancada maior entre um envio e outro.
	if not _trancos.has(c) or v.length() > _trancos[c][0].length():
		_trancos[c] = [v, onde if onde != Vector3.INF else c.global_position]

func _mandar_trancos() -> void:
	var meu := jogo.jogador.carro
	for c in _trancos:
		if not is_instance_valid(c):
			continue
		var t: Array = _trancos[c]
		if c.mundo_id > 0:
			_empurrou.rpc_id(1, c.mundo_id, t[0], t[1])
			continue
		if is_instance_valid(meu) and meu.global_position.distance_to(c.global_position) < 9.0 and meu.plano().length() < c.plano().length():
			continue  # foi ele que bateu em mim: a conta vem de lá
		for k: String in rede.carros:
			if rede.carros[k] == c:
				_empurrou_voce.rpc_id(int(k.get_slice(":", 0)), t[0], t[1])
	_trancos.clear()

@rpc("any_peer", "reliable")
func _empurrou_voce(v: Vector3, onde: Vector3) -> void:
	var c := jogo.jogador.carro
	if c and c.motorista == jogo.jogador:
		c.empurrar(v, onde)
		c._batida_de_lado(v)

func voltou(peer: int, chave: int) -> bool:
	## Este carro já é do mundo: pacote atrasado não o traz de volta.
	return _ignora.has("%d:%d" % [peer, chave])
