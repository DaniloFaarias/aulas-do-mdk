class_name RedeCasa
extends Node
## Acha partidas na mesma rede (de casa ou do Radmin) sem ninguém digitar IP.
## Quem quer entrar pergunta para todos na rede; quem hospeda responde com quem está jogando.

signal mudou

const PORTA := 7778
const PERGUNTA := "MDK quem hospeda"
const SOME := 5.0             ## segundos sem resposta até a partida sair da lista

var hospeda := false
var quem := Callable()        ## de quem hospeda: devolve {nome, em_campo}
var porta := PORTA            ## o robô usa outra
var partidas := {}            ## ip -> {nome, em_campo, t}
var _udp := PacketPeerUDP.new()
var _t := 1.0

static func enderecos() -> Dictionary:
	## Os endereços deste computador que servem para a turma: {"casa": [...], "radmin": [...]}.
	return separar(IP.get_local_addresses())

static func separar(l: Array) -> Dictionary:
	var r := {"casa": [], "radmin": []}
	for a: String in l:
		if a.begins_with("26."):
			r.radmin.append(a)
		elif a.begins_with("192.168.56."):  # placa de mentira do VirtualBox: ninguém chega por ela
			continue
		elif a.begins_with("192.168.") or a.begins_with("10."):
			r.casa.append(a)
		elif a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32):
			r.casa.append(a)
	# 172 costuma ser máquina virtual; a rede de casa quase sempre é 192.168
	r.casa.sort_custom(func(a, b): return a.begins_with("192.168.") and not b.begins_with("192.168."))
	return r

static func para_todos(a: String) -> String:
	## O endereço que chega em todo mundo da rede de a. A do Radmin é uma só, de 26.0.0.0 a 26.255.255.255.
	return "26.255.255.255" if a.begins_with("26.") else a.substr(0, a.rfind(".")) + ".255"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # o menu pausa o jogo
	if hospeda:
		_udp.bind(porta)  # se outro jogo neste computador já responde, este fica quieto
	else:
		_udp.set_broadcast_enabled(true)
		_udp.bind(0)

func _exit_tree() -> void:
	_udp.close()

func _process(dt: float) -> void:
	if hospeda:
		_responder()
		return
	_t += dt
	if _t >= 1.0:
		_t = 0.0
		_perguntar()
	while _udp.get_available_packet_count() > 0:
		var p := _udp.get_packet().get_string_from_utf8()
		var d = JSON.parse_string(p) if p.begins_with("{") and p.length() < 300 else null
		if d is Dictionary and d.get("mdk") is String:
			var ip := _udp.get_packet_ip()
			var nova := {"nome": str(d.mdk).left(24), "em_campo": int(d.get("em_campo", 1)), "t": 0.0}
			var muda: bool = not partidas.has(ip) or partidas[ip].nome != nova.nome or partidas[ip].em_campo != nova.em_campo
			partidas[ip] = nova
			if muda:
				mudou.emit()
	for ip in partidas.keys():
		partidas[ip].t += dt
		if partidas[ip].t > SOME:
			partidas.erase(ip)
			mudou.emit()

func _perguntar() -> void:
	## Uma pergunta em cada placa: o Windows manda a geral (255.255.255.255) só por uma delas, que pode ser a do Radmin.
	var e := enderecos()
	var vai := ["255.255.255.255", "127.0.0.1"]
	for a in e.casa + e.radmin:
		vai.append(para_todos(a))
	for a in vai:
		_udp.set_dest_address(a, porta)
		_udp.put_packet(PERGUNTA.to_utf8_buffer())

func _responder() -> void:
	while _udp.is_bound() and _udp.get_available_packet_count() > 0:
		if _udp.get_packet().get_string_from_utf8() != PERGUNTA:
			continue
		var q: Dictionary = quem.call()
		_udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port())
		_udp.put_packet(JSON.stringify({"mdk": q.nome, "em_campo": q.em_campo}).to_utf8_buffer())
