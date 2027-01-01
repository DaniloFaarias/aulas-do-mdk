class_name Rede
extends Node
## Jogar com a turma em computadores diferentes. Um hospeda, os outros entram pelo IP dele.
## Cada um manda o próprio boneco 20 vezes por segundo, e os outros mostram um boneco "remoto" que
## só segue o que chegou: anda, se anima e dirige. A hora do dia é a de quem hospeda.
## Trânsito e gente da rua continuam de cada computador; a partida dividida vem depois.
## Abre pela página "Jogar com a turma" ou com "-- hospedar" e "-- entrar 192.168.0.10" depois do projeto.

signal mudou(texto: String)

const PORTA := 7777
const ENVIO := 0.05   ## segundos entre um pacote e outro

static var modo := ""           ## "", "hospedar" ou "entrar"
static var ip := "127.0.0.1"
static var teste := ""          ## para o robô: "andar" ou "dirigir" faz este computador jogar sozinho

var jogo: Jogo
var bonecos := {}               ## peer -> Personagem remoto
var carros := {}                ## "peer:chave" -> Carro remoto
var _alvo := {}                 ## peer -> último pacote
var _envio := 0.0
var _t := 0.0
var _sozinho := 0               ## o que o robô já fez no teste "missao"
var _de_fora := false           ## aplicando o que veio de outro computador: não manda de volta

static func ler_linha() -> void:
	var a := OS.get_cmdline_user_args()
	if "hospedar" in a:
		modo = "hospedar"
	var i := a.find("entrar")
	if i >= 0:
		modo = "entrar"
		if i + 1 < a.size() and a[i + 1].count(".") == 3:
			ip = a[i + 1]
	for t in ["andar", "dirigir", "missao", "parado"]:
		if ("rede_" + t) in a:
			teste = t

func _ready() -> void:
	name = "Rede"
	process_mode = Node.PROCESS_MODE_ALWAYS  # o mapa aberto pausa o jogo, mas a turma continua jogando
	# a rede tem a raiz aqui: o caminho até o jogo muda (no robô ele fica dentro de outro nó), este não
	get_tree().set_multiplayer(SceneMultiplayer.new(), get_path())
	var peer := ENetMultiplayerPeer.new()
	var erro := peer.create_server(PORTA, 8) if modo == "hospedar" else peer.create_client(ip, PORTA)
	if erro != OK:
		mudou.emit("Já há uma partida aberta neste computador." if erro == ERR_CANT_CREATE and modo == "hospedar" else "Não deu para %s (erro %d)." % ["abrir a partida" if modo == "hospedar" else "entrar", erro])
		modo = ""
		return
	multiplayer.multiplayer_peer = peer
	if modo == "hospedar":  # responde a quem procura partida na mesma rede
		var casa := RedeCasa.new()
		casa.hospeda = true
		casa.quem = func(): return {"nome": Partida.personagens.get(jogo.jogador.id, {}).get("nome", "Alguém"), "em_campo": bonecos.size() + 1}
		add_child(casa)
	multiplayer.peer_connected.connect(_chegou)
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.connected_to_server.connect(func(): mudou.emit("Entrou na partida."))
	# a missão é de todos: quem começa, avança, pega item ou termina conta para os outros
	Partida.missao_comecou.connect(_contar.bind("missao"))
	Partida.avancou.connect(func(tipo, alvo, de): _contar(Partida.missao, "avanco", [tipo, alvo, de]))
	Partida.pegou_item.connect(_contar.bind("item"))
	Partida.missao_acabou.connect(func(id, ok): _contar(id, "fim", [ok]))
	multiplayer.connection_failed.connect(func():
		mudou.emit("Não achou a partida em %s. Confira o IP e, no computador de quem hospeda, se o Firewall do Windows deixa o jogo usar a rede." % ip)
		_limpar())
	multiplayer.server_disconnected.connect(func(): mudou.emit("A partida acabou."); _limpar())
	mudou.emit("Partida aberta. A turma entra pelo seu IP." if modo == "hospedar" else "Procurando a partida em %s..." % ip)

func ligada() -> bool:
	return modo != "" and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func _chegou(peer: int) -> void:
	if multiplayer.is_server():
		_bem_vindo.rpc_id(peer, jogo.ceu.hora, _ocupados(), Partida.missao, Partida.passo)

func _ocupados() -> Array:
	var o := [jogo.jogador.id]
	for b in bonecos.values():
		o.append(b.id)
	return o

@rpc("authority", "reliable")
func _bem_vindo(hora: float, ocupados: Array, missao: String, passo: int) -> void:
	## Quem hospeda manda a hora, a missão em andamento e quem já está em campo; quem entra pega um da turma que ninguém usa.
	jogo.ceu.hora = hora
	if missao != "" and Partida.missoes.has(missao) and Partida.missao == "":
		_de_fora = true
		Partida.comecar(missao, _boneco_de(1))
		Partida.fechar_cena()  # quem chega no meio não vê a abertura
		var n := 0
		while Partida.missao == missao and Partida.passo < passo and n < 50:
			n += 1
			var p := Partida.passo_atual()
			Partida.aconteceu(p.tipo, p.alvo)
		_de_fora = false
	if jogo.jogador.id in ocupados:
		for i in Jogo.TURMA:
			if not i in ocupados and Jogo.liberado(i):
				jogo.trocar(i)
				break

func _contar(valor, tipo: String, mais := []) -> void:
	## O que aconteceu na missão aqui vai para a turma. O que veio de fora não volta.
	if _de_fora or not ligada():
		return
	match tipo:
		"missao": _missao.rpc(valor)
		"item": _item.rpc(valor)
		"avanco": _avanco.rpc(valor, mais[0], mais[1], mais[2])
		"fim": _fim.rpc(valor, mais[0])

func _boneco_de(peer: int) -> Node:
	return bonecos.get(peer)

@rpc("any_peer", "reliable")
func _missao(id: String) -> void:
	if Partida.missao != "" or not Partida.missoes.has(id):
		return
	_de_fora = true
	Partida.comecar(id, _boneco_de(multiplayer.get_remote_sender_id()))
	_de_fora = false
	mudou.emit("%s começou: %s." % [_nome(multiplayer.get_remote_sender_id()), Partida.missoes[id].titulo])

@rpc("any_peer", "reliable")
func _avanco(id: String, tipo: String, alvo: String, de: int) -> void:
	if Partida.missao != id or Partida.passo != de:
		return
	_de_fora = true
	Partida.aconteceu(tipo, alvo)
	_de_fora = false

@rpc("any_peer", "reliable")
func _item(onde: Vector3) -> void:
	for i in Partida.itens.size():
		if Partida.itens[i].distance_to(onde) < 0.6:
			_de_fora = true
			Partida.pegou(i)
			_de_fora = false
			return

@rpc("any_peer", "reliable")
func _fim(id: String, ok: bool) -> void:
	if Partida.missao != id:
		return
	_de_fora = true
	Partida.terminar(ok)
	_de_fora = false

@rpc("any_peer", "reliable")
func _apanhou(q: float, v: Vector3, forte: bool) -> void:
	## Alguém noutro computador acertou o meu personagem: soco, tiro ou poder.
	var j := jogo.jogador
	if v != Vector3.ZERO:
		j.levar_golpe(v / (5.0 if forte else 2.5), forte, null)
	else:
		j.levar_dano(q)

func _nome(peer: int) -> String:
	var b = bonecos.get(peer)
	return Partida.personagens.get(b.id, {}).get("nome", b.id) if b else "Alguém"

func _saiu(peer: int) -> void:
	if bonecos.has(peer):
		var b: Personagem = bonecos[peer]
		if b.carro:
			b.sair()
		b.queue_free()
		bonecos.erase(peer)
		mudou.emit("%s saiu da partida." % Partida.personagens.get(b.id, {}).get("nome", b.id))
	for k in carros.keys():
		if k.begins_with("%d:" % peer):
			carros[k].queue_free()
			carros.erase(k)
	_alvo.erase(peer)

func _limpar() -> void:
	for p in bonecos.keys():
		_saiu(p)
	multiplayer.multiplayer_peer = null
	modo = ""

func _physics_process(dt: float) -> void:
	if modo == "":
		return
	_t += dt
	_jogar_sozinho()
	if not ligada():
		return
	_envio += dt
	if _envio >= ENVIO:
		_envio = 0.0
		_estado.rpc(_pacote())
		if multiplayer.is_server() and fmod(_t, 5.0) < dt:
			_hora.rpc(jogo.ceu.hora)
	for peer in _alvo:
		_seguir(peer, dt)

func _pacote() -> Dictionary:
	var j := jogo.jogador
	var d := {"id": j.id, "p": j.global_position, "r": j.rotation.y, "v": Vector2(j.get_real_velocity().x, j.get_real_velocity().z).length(),
		"a": j.acao, "k": clampf(j._t / j._dura, 0.0, 1.0), "m": j.comando.mover, "h": j.vida}
	if j.carro:
		var c := j.carro
		d["c"] = {"chave": c.get_instance_id(), "tipo": c.tipo, "cor": c.cor, "t": c.global_transform, "vel": c.velocidade,
			"luz": not c._farois.is_empty() and c._farois[0].visible, "guia": c.motorista == j, "b": j.comando.buzina}
	return d

@rpc("any_peer", "unreliable_ordered")
func _estado(d: Dictionary) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if not bonecos.has(peer):
		var b := Personagem.new()
		b.id = str(d.get("id", "enzo"))
		b.remoto = true
		jogo.add_child(b)
		b.lanterna.visible = false
		b.global_position = d.p
		b.reset_physics_interpolation()
		var nome := Label3D.new()
		nome.text = Partida.personagens.get(b.id, {}).get("nome", b.id)
		nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nome.position.y = 2.25
		nome.pixel_size = 0.006
		nome.outline_size = 10
		nome.no_depth_test = true
		nome.name = "Nome"
		b.add_child(nome)
		b.apanhou_remoto.connect(func(q, v, forte): _apanhou.rpc_id(peer, q, v, forte))
		bonecos[peer] = b
		mudou.emit("%s entrou na partida." % nome.text)
	var b: Personagem = bonecos[peer]
	if b.id != str(d.id):
		b.vestir(str(d.id))
		(b.get_node("Nome") as Label3D).text = Partida.personagens.get(b.id, {}).get("nome", b.id)
	_alvo[peer] = d

@rpc("authority", "unreliable")
func _hora(h: float) -> void:
	if absf(angle_difference(jogo.ceu.hora / 24.0 * TAU, h / 24.0 * TAU)) > 0.05:
		jogo.ceu.hora = h

func _seguir(peer: int, dt: float) -> void:
	var d: Dictionary = _alvo[peer]
	var b: Personagem = bonecos[peer]
	var k := 1.0 - exp(-dt * 14.0)
	b.comando.mover = d.get("m", Vector2.ZERO)
	b.vida = float(d.get("h", 100.0))
	if d.has("c"):
		var c := _carro(peer, d.c)
		var t: Transform3D = d.c.t
		if c.global_position.distance_to(t.origin) > 12.0:
			c.global_transform = t
			c.reset_physics_interpolation()
		else:
			c.global_transform = c.global_transform.interpolate_with(t, k)
		c.velocidade = d.c.vel
		if c.ligado != true:
			c.ligado = true
		if d.c.get("b", false):  # o outro está buzinando: toca daqui também, do carro dele
			jogo.sons.buzinar(c, true)
		if bool(d.c.luz) != (not c._farois.is_empty() and c._farois[0].visible):
			c.acender(bool(d.c.luz))
		if b.carro != c:
			if b.carro:
				b.sair()
			b.entrar(c)
		return
	if b.carro:
		var c := b.carro
		b.sair()
		c.ligado = false
		c.velocidade = 0.0
	var p: Vector3 = d.p
	if b.global_position.distance_to(p) > 8.0:
		b.global_position = p
		b.reset_physics_interpolation()
	else:
		b.global_position = b.global_position.lerp(p, k)
	b.rotation.y = lerp_angle(b.rotation.y, float(d.r), k)
	b.remoto_vel = float(d.v)
	b.acao = str(d.a)
	b._t = float(d.k)
	b._dura = 1.0

func _carro(peer: int, c: Dictionary) -> Carro:
	var k := "%d:%d" % [peer, int(c.chave)]
	if not carros.has(k):
		var n: Carro = Aeronave.new() if Aeronave.de_voo(str(c.tipo)) else Carro.new()  # helicóptero e avião têm física e malha próprias
		n.tipo = str(c.tipo)
		n.cor = c.cor
		n.remoto = true
		jogo.add_child(n)
		n.global_transform = c.t
		n.reset_physics_interpolation()
		carros[k] = n
	return carros[k]

func _jogar_sozinho() -> void:
	## Só no robô: este computador anda ou dirige sem teclado, para o outro ver o boneco mexer.
	if teste == "":
		return
	var j := jogo.jogador
	if teste == "parado":
		return
	if teste == "missao":
		if ligada() and _sozinho == 0 and _t > 5.0:
			_sozinho = 1
			for id in Partida.missoes:
				if Jogo.aberta(id):
					Partida.comecar(id, j)
					break
		elif _sozinho == 1 and _t > 9.0 and Partida.missao != "":
			_sozinho = 2
			var p := Partida.passo_atual()
			Partida.aconteceu(p.tipo, p.alvo)
		return
	if teste == "dirigir" and not j.carro and _t > 2.0:
		var c := jogo.transito.mais_perto(j.global_position, 60.0)
		if c:
			jogo.transito.largar(c)
			j.entrar(c)
	j.comando.mover = Vector2(0.3 if j.carro else 0.0, 0.7 if j.carro else 1.0)
	j.comando.olhar = j.rotation.y
