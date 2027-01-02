class_name RedeTurma
extends Node
## O que a turma divide na partida em rede, além do mundo de RedeMundo: carona no carro do outro, barcos e
## aeronaves (os mesmos em todos os computadores, com dono só enquanto alguém pilota), a conta e os itens da
## missão, o vulto das alucinações e o Jocar. Barco e aeronave têm uma chave fixa: "b3" é o quarto barco dos píeres,
## "a0" a primeira aeronave. Parados, valem onde estão em quem hospeda.

const ACERTA := 1.0          ## de quanto em quanto tempo quem hospeda diz onde estão os parados
const CARONA := 2.8          ## metros da lataria

var rede: Rede
var jogo: Jogo
var tiros := 0               ## para o robô: band-aids que vieram de outro computador
var _t := 0.0
var _jocar: Jocar            ## o que dirijo agora, com o tiro já ligado à rede
var _avisei := false         ## já disse a quem hospeda que tenho o código da garagem

func _ready() -> void:
	name = "Turma"
	jogo.passos.contou.connect(_contou)
	jogo.passos.apareceu.connect(_apareceu)

func _exit_tree() -> void:
	GaragemJojo.visita = false
	if is_instance_valid(jogo) and is_instance_valid(jogo.passos):
		jogo.passos.contou.disconnect(_contou)
		jogo.passos.apareceu.disconnect(_apareceu)

# ---------- carona ----------

func quem_dirige(c: Carro) -> int:
	## O número de quem está ao volante, se for de outro computador; 0 se não for.
	for peer in rede.bonecos:
		if c.motorista and rede.bonecos[peer] == c.motorista:
			return peer
	return 0

func carro_de(peer: int) -> Carro:
	var p: Personagem = jogo.jogador if peer == multiplayer.get_unique_id() else rede.bonecos.get(peer)
	return p.carro if p and p.carro and p.carro.motorista == p else null

func carona_perto(p: Vector3) -> Carro:
	## Um carro da turma, devagar ou parado, com lugar. Barco e aeronave já oferecem o lugar sozinhos.
	for b: Personagem in rede.bonecos.values():
		var c := b.carro
		if not c or c.motorista != b or chave(c) != "" or c.capotado or absf(c.velocidade) > 4.0 or c.passageiros.size() + 1 >= int(c.dados.vagas):
			continue
		if Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length() - c.dados.L * 0.25 < CARONA:
			return c
	return null

func por_de_carona(b: Personagem, peer: int) -> bool:
	## O outro diz que está no carro de alguém: aqui ele senta no mesmo lugar.
	var c := carro_de(peer)
	if not c:
		return false
	if b.carro != c:
		if b.carro:
			descer(b)
		if c.passageiros.size() + 1 < int(c.dados.vagas):
			b.entrar(c)
	return b.carro == c

func descer(b: Personagem) -> void:
	## Saiu do carro no outro computador. Se dirigia, quem ia junto desce também, e barco ou aeronave fica livre.
	var c := b.carro
	var guiava := c.motorista == b
	if guiava:
		for p in c.passageiros.duplicate():
			p.sair()
	b.sair()
	if not guiava:
		return
	c.ligado = false
	c.velocidade = 0.0
	if chave(c) != "":
		_soltar(c)
	elif not multiplayer.is_server():  # o largado volta pelo mundo de quem hospeda
		for x in rede.carros.keys():
			if rede.carros[x] == c:
				rede.carros.erase(x)
		c.queue_free()

# ---------- barcos e aeronaves ----------

func chave(c: Carro) -> String:
	if c is Barco and is_instance_valid(Agua.mundo) and c in Agua.mundo.barcos:
		return "b%d" % Agua.mundo.barcos.find(c)
	if c is Aeronave and jogo.voo and c in jogo.voo.aeronaves:
		return "a%d" % jogo.voo.aeronaves.find(c)
	return ""

func fixo(k: String) -> Carro:
	var i := int(k.substr(1))
	if k.begins_with("b") and is_instance_valid(Agua.mundo) and i < Agua.mundo.barcos.size():
		return Agua.mundo.barcos[i]
	if k.begins_with("a") and jogo.voo and i < jogo.voo.aeronaves.size():
		if not is_instance_valid(jogo.voo.aeronaves[i]) or jogo.voo.aeronaves[i].is_queued_for_deletion():
			jogo.voo._criar(i)
		return jogo.voo.aeronaves[i]
	return null

func todos_os_fixos() -> Array:
	var r := []
	if is_instance_valid(Agua.mundo):
		for i in Agua.mundo.barcos.size():
			r.append("b%d" % i)
	if jogo.voo:
		for i in jogo.voo.aeronaves.size():
			r.append("a%d" % i)
	return r

func pilotado(k: String, peer: int) -> Carro:
	## Outro pilota este barco ou aeronave: o daqui passa a seguir o dele. Os dois subiram juntos? Fica o de número menor.
	var c := fixo(k)
	if not c:
		return null
	if c.motorista == jogo.jogador:
		if peer > multiplayer.get_unique_id():
			return null
		for p in c.quem_esta():
			p.sair()
		rede.mudou.emit("Outro da turma subiu primeiro.")
	c.remoto = true
	return c

func _soltar(c: Carro) -> void:
	c.remoto = false
	c.velocidade = 0.0
	c.lateral = 0.0
	if c is Aeronave:
		c.vel = Vector3.ZERO

func _physics_process(dt: float) -> void:
	if not rede.ligada():
		return
	_t += dt
	if multiplayer.is_server() and _t >= ACERTA and not rede.bonecos.is_empty():
		_t = 0.0
		var l := []
		for k: String in todos_os_fixos():
			var c := fixo(k)
			if c and not c.remoto and not c.motorista:
				l.append([k, c.global_transform.orthonormalized(), c is Aeronave and c.destruido])
				if l.size() >= 12:
					_parados.rpc(l)
					l = []
		if not l.is_empty():
			_parados.rpc(l)
	_cuidar_do_jocar()

@rpc("authority", "unreliable_ordered", "call_remote", 7)
func _parados(l: Array) -> void:
	for d in l:
		var c := fixo(d[0])
		if not c or c.motorista or c.remoto:
			continue
		if c is Aeronave and c.destruido and not d[2]:
			c.consertar()
		var t: Transform3D = d[1]
		if c.global_position.distance_to(t.origin) > (1.2 if c is Barco else 0.6) or absf(angle_difference(c.rotation.y, t.basis.get_euler().y)) > 0.15:
			c.global_transform = t
			_soltar(c)
			c.reset_physics_interpolation()

# ---------- missão ----------

func _contou(i: Inspetor, n: int) -> void:
	if rede.ligada() and multiplayer.is_server():
		_conta.rpc(i.get_meta("rede_n", 0), n)

@rpc("authority", "reliable")
func _conta(numero: int, n: int) -> void:
	## Mais um derrubado: quem conta é quem hospeda.
	Partida.conta = n
	jogo.sons.tocar("ponto", 0.4)
	var i = rede.mundo.inspetores.get(numero, {}).get("i")
	if is_instance_valid(i):
		i.set_meta("contado", true)
		Enfeite.letra(i, str(n), Color(0.96, 0.84, 0.36), 1.6, 2.4)

func _apareceu(em: Vector3, giro: float) -> void:
	if rede.ligada() and multiplayer.is_server():
		_vulto.rpc(em, giro)

@rpc("authority", "reliable")
func _vulto(em: Vector3, giro: float) -> void:
	jogo.passos.mostrar_vulto(em, giro)

# ---------- Jocar ----------

func _cuidar_do_jocar() -> void:
	if "jocar" in Partida.codigos and not _avisei:
		_avisei = true
		if multiplayer.is_server():
			_liberar()
		else:
			_tenho_o_codigo.rpc_id(1)
	var c := jogo.jogador.carro
	var j: Jocar = c.jocar if c and c.motorista == jogo.jogador else null
	if j != _jocar:
		if is_instance_valid(_jocar) and _jocar.atirou.is_connected(_atirei):
			_jocar.atirou.disconnect(_atirei)
		_jocar = j
		if j:
			j.atirou.connect(_atirei)

func _liberar() -> void:
	GaragemJojo.visita = true
	_garagem.rpc()

@rpc("any_peer", "reliable")
func _tenho_o_codigo() -> void:
	if multiplayer.is_server():
		_liberar()

@rpc("authority", "reliable")
func _garagem() -> void:
	## Alguém da partida tem o código: a garagem abre para todos, só nesta partida.
	GaragemJojo.visita = true

func chegou(peer: int) -> void:
	if GaragemJojo.visita:
		_garagem.rpc_id(peer)

func _atirei(de: Vector3, v: Vector3) -> void:
	if rede.ligada():
		_atirou.rpc(de, v)

@rpc("any_peer", "reliable")
func _atirou(de: Vector3, v: Vector3) -> void:
	var b: Personagem = rede.bonecos.get(multiplayer.get_remote_sender_id())
	if b and b.carro and b.carro.jocar:
		tiros += 1
		Jocar.soltar(b.carro, de, v, true)  # só para ver: quem trava o carro é quem atirou

func travou(c: Carro, t: float) -> void:
	## O meu band-aid pegou num carro que outro computador manda.
	if c.mundo_id > 0:
		_prende.rpc_id(1, c.mundo_id, t)
		return
	for k: String in rede.carros:
		if rede.carros[k] == c:
			_prende_voce.rpc_id(int(k.get_slice(":", 0)), t)

@rpc("any_peer", "reliable")
func _prende(n: int, t: float) -> void:
	var c := rede.mundo._no(n) as Carro
	if c:
		c.prender(minf(t, CurativoGigante.TRAVA))

@rpc("any_peer", "reliable")
func _prende_voce(t: float) -> void:
	var c := jogo.jogador.carro
	if c and c.motorista == jogo.jogador:
		c.prender(minf(t, CurativoGigante.TRAVA))
