class_name Rede
extends Node
## Jogar com a turma em computadores diferentes. Um hospeda, os outros entram pelo IP dele.
## Cada um manda o próprio boneco 20 vezes por segundo, e os outros mostram um boneco "remoto" que
## só segue o que chegou: anda, se anima e dirige. A hora do dia é a de quem hospeda, e o mundo também:
## trânsito, gente, inspetores, sinais, trem e procurado, em RedeMundo.
## Abre pela página "Jogar com a turma" ou com "-- hospedar" e "-- entrar 192.168.0.10" depois do projeto.

signal mudou(texto: String)

const PORTA := 7777
const ENVIO := 0.05   ## segundos entre um pacote e outro

static var modo := ""           ## "", "hospedar" ou "entrar"
static var ip := "127.0.0.1"
static var teste := ""          ## para o robô: "andar" ou "dirigir" faz este computador jogar sozinho

var jogo: Jogo
var mundo: RedeMundo
var turma: RedeTurma            ## carona, barcos e aeronaves, missão e Jocar
var relato := {}                ## para o robô: o que o outro computador diz que está vendo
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
	for t in ["andar", "dirigir", "missao", "parado", "mundo"]:
		if ("rede_" + t) in a:
			teste = t

func _ready() -> void:
	name = "Rede"
	if teste != "":  # o robô não grava no jogo de ninguém nem herda da rodada anterior
		Partida.salvar = false
		Partida.codigos.clear()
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
	mundo = RedeMundo.new()
	mundo.rede = self
	mundo.jogo = jogo
	add_child(mundo)
	turma = RedeTurma.new()
	turma.rede = self
	turma.jogo = jogo
	add_child(turma)
	if modo == "hospedar":  # responde a quem procura partida na mesma rede
		var casa := RedeCasa.new()
		casa.hospeda = true
		casa.quem = func(): return {"nome": Partida.personagens.get(jogo.jogador.id, {}).get("nome", "Alguém"), "em_campo": bonecos.size() + 1}
		add_child(casa)
	multiplayer.peer_connected.connect(_chegou)
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.connected_to_server.connect(func():
		mundo.refletir(true)
		mudou.emit("Entrou na partida."))
	# a missão é de todos: quem começa, avança, pega item ou termina conta para os outros
	Partida.missao_comecou.connect(_contar.bind("missao"))
	Partida.avancou.connect(func(tipo, alvo, de): _contar(Partida.missao, "avanco", [tipo, alvo, de]))
	Partida.pegou_item.connect(_contar.bind("item"))
	Partida.missao_acabou.connect(func(id, ok): _contar(id, "fim", [ok]))
	Partida.houve.connect(func(fato, dado): _contar(fato, "fato", [dado]))
	multiplayer.connection_failed.connect(func():
		mudou.emit("Não achou a partida em %s. Confira o IP e, no computador de quem hospeda, se o Firewall do Windows deixa o jogo usar a rede." % ip)
		_limpar())
	multiplayer.server_disconnected.connect(func(): mudou.emit("A partida acabou."); _limpar())
	mudou.emit("Partida aberta. A turma entra pelo seu IP." if modo == "hospedar" else "Procurando a partida em %s..." % ip)

func ligada() -> bool:
	return modo != "" and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func _chegou(peer: int) -> void:
	if multiplayer.is_server():
		_bem_vindo.rpc_id(peer, jogo.ceu.hora, _ocupados(), Partida.missao, Partida.passo, {"feitas": Partida.feitas, "mortes": Partida.mortes, "itens": jogo.passos._base, "conta": Partida.conta, "chuva": jogo.ceu.quer_chuva})
		turma.chegou(peer)

func _ocupados() -> Array:
	var o := [jogo.jogador.id]
	for b in bonecos.values():
		o.append(b.id)
	return o

@rpc("authority", "reliable")
func _bem_vindo(hora: float, ocupados: Array, missao: String, passo: int, historia: Dictionary) -> void:
	## Quem hospeda manda a hora, a missão em andamento e quem já está em campo; quem entra pega um da turma que ninguém usa.
	Partida.visitar(historia)  # a história é a de quem hospeda
	if missao != "" and Partida.missoes.has(missao) and Partida.missao == "":
		_de_fora = true
		Partida._sem_cena = true  # quem chega no meio não vê a abertura
		Partida.comecar(missao, _boneco_de(1))
		var n := 0
		while Partida.missao == missao and Partida.passo < passo and n < 50:
			n += 1
			var p := Partida.passo_atual()
			Partida.aconteceu(p.tipo, p.alvo)
		Partida._sem_cena = false
		Partida.conta = int(historia.get("conta", 0))
		if Partida.passo == passo:
			jogo.passos.so_estes(historia.get("itens", []))
		_de_fora = false
	jogo.ceu.quer_chuva = float(historia.get("chuva", 0.0))
	jogo.ceu.hora = hora  # depois da missão, que pode ter mudado a hora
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
		"fato": _fato.rpc(valor, mais[0])

@rpc("any_peer", "reliable")
func _fato(nome: String, dado: int) -> void:
	_de_fora = true
	Partida.fato(nome, dado)
	_de_fora = false

@rpc("authority", "unreliable_ordered", "call_remote", 6)
func _noite(d: Array) -> void:
	## A sede, a regra quebrada e a rajada andam no relógio de quem hospeda.
	if Partida.missao != "":
		jogo.historia.receber(d)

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
	_de_fora = true
	jogo.passos.pegaram(onde)
	_de_fora = false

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
	if is_instance_valid(mundo):
		mundo.saiu(peer)
	if bonecos.has(peer):
		var b: Personagem = bonecos[peer]
		Partida.convidados.erase(b)
		if b.carro:
			turma.descer(b)
		b.queue_free()
		bonecos.erase(peer)
		mudou.emit("%s saiu da partida." % Partida.personagens.get(b.id, {}).get("nome", b.id))
	for k in carros.keys():
		if k.begins_with("%d:" % peer):
			for p in carros[k].quem_esta():
				p.sair()
			carros[k].queue_free()
			carros.erase(k)
	_alvo.erase(peer)

func _limpar() -> void:
	for p in bonecos.keys():
		_saiu(p)
	if is_instance_valid(mundo):
		mundo.refletir(false)
	Partida.em_rede = false
	Partida.voltar_da_visita()
	multiplayer.multiplayer_peer = null
	modo = ""

func _physics_process(dt: float) -> void:
	if modo == "":
		return
	_t += dt
	_jogar_sozinho()
	if not ligada():
		return
	Partida.em_rede = not multiplayer.is_server() or not bonecos.is_empty()
	if Partida.em_rede and get_tree().paused:  # alguém entrou com o meu menu aberto: o mundo volta a andar
		Partida.pausar(true)
	_envio += dt
	if _envio >= ENVIO:
		_envio = 0.0
		_estado.rpc(_pacote())
		if multiplayer.is_server() and fmod(_t, 5.0) < dt:
			_hora.rpc(jogo.ceu.hora, jogo.ceu.quer_chuva)
		if multiplayer.is_server() and Partida.sede >= 0.0:
			_noite.rpc(jogo.historia.pacote())
	for peer in _alvo:
		_seguir(peer, dt)

func _pacote() -> Dictionary:
	var j := jogo.jogador
	var d := {"id": j.id, "p": j.global_position, "r": j.rotation.y, "v": Vector2(j.get_real_velocity().x, j.get_real_velocity().z).length(),
		"a": j.acao, "k": clampf(j._t / j._dura, 0.0, 1.0), "m": j.comando.mover, "h": j.vida,
		"o": j.comando.olhar, "b": j.barulho, "g": j.comando.agachar, "l": j.lanterna.visible, "i": j.efeitos.tem("invisivel") or j.em_cena, "n": j.efeitos.tem("passinho"),
		"j": (2 if j.mochila.ligada else 1) if j.mochila else 0}
	if j.carro and turma.quem_dirige(j.carro) > 0:
		d["carona"] = turma.quem_dirige(j.carro)
	elif j.carro:
		var c := j.carro
		d["c"] = {"fixo": turma.chave(c), "chave": c.get_instance_id(), "tipo": c.tipo, "cor": c.cor, "t": c.global_transform, "vel": c.velocidade,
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
		if multiplayer.is_server():
			Partida.convidados.append(b)
		mudou.emit("%s entrou na partida." % nome.text)
	var b: Personagem = bonecos[peer]
	if b.id != str(d.id):
		b.vestir(str(d.id))
		(b.get_node("Nome") as Label3D).text = Partida.personagens.get(b.id, {}).get("nome", b.id)
	_alvo[peer] = d

@rpc("authority", "unreliable")
func _hora(h: float, chuva: float) -> void:
	jogo.ceu.quer_chuva = chuva
	if absf(angle_difference(jogo.ceu.hora / 24.0 * TAU, h / 24.0 * TAU)) > 0.05:
		jogo.ceu.hora = h

func _seguir(peer: int, dt: float) -> void:
	var d: Dictionary = _alvo[peer]
	var b: Personagem = bonecos[peer]
	var k := 1.0 - exp(-dt * 14.0)
	b.comando.mover = d.get("m", Vector2.ZERO)
	b.vida = float(d.get("h", 100.0))
	b.comando.olhar = float(d.get("o", 0.0))  # os inspetores de quem hospeda ouvem e veem por aqui
	b.comando.agachar = bool(d.get("g", false))
	b.comando.correr = b.remoto_vel > 4.0
	b.barulho = float(d.get("b", 0.0))
	if d.get("i", false):
		b.efeitos.por("invisivel", 0.3)
	var jato := int(d.get("j", 0))  # o jetpack: 1 nas costas, 2 voando
	if jato > 0 and not b.mochila:
		b.pegar_mochila()
	elif jato == 0 and b.mochila:
		b.largar_mochila()
	if b.mochila:
		b.mochila.ligada = jato == 2
	b._fora = 0.2 if jato == 2 else 0.0
	if d.get("n", false):
		b.efeitos.por("passinho", 0.3)
	if not d.has("c"):
		b.efeitos.passar(dt)
		b.lanterna.visible = bool(d.get("l", false))
		b.apontar_lanterna(-0.1)
	if d.has("carona") and turma.por_de_carona(b, int(d.carona)):
		return
	var c: Carro = null
	if d.has("c") and str(d.c.fixo) != "":
		c = turma.pilotado(str(d.c.fixo), peer)
	elif d.has("c") and not mundo.voltou(peer, int(d.c.chave)):
		c = _carro(peer, d.c)
	if c:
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
				turma.descer(b)
			b.entrar(c)
		return
	if b.carro:
		turma.descer(b)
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
		var n := Carro.new()
		n.tipo = str(c.tipo)
		n.cor = c.cor
		n.remoto = true
		jogo.add_child(n)
		mundo.ouvir_trancos(n)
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
	if teste == "mundo":
		_testar_mundo()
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
		var c := _com_rua_livre(j.global_position)
		if c:
			jogo.transito.largar(c)
			j.entrar(c)
	jogo.local.set_physics_process(false)  # sem isto o teclado, parado, apagava o que se escreve aqui antes de o carro ler
	j.comando.mover = Vector2(0.3 if j.carro else 0.0, 0.7 if j.carro else 1.0)
	var travou := not j.carro and _t > 1.0 and Vector2(j.get_real_velocity().x, j.get_real_velocity().z).length() < 1.7
	j.comando.olhar = j.rotation.y + (0.5 if travou else 0.0)  # deu de cara com alguma coisa: vira até achar caminho

# ---------- para o robô ----------

func _com_rua_livre(p: Vector3) -> Carro:
	## O carro mais perto sem outro colado nele: quem sai do meio da fila só empurra o da frente.
	var todos := get_tree().get_nodes_in_group("carros").filter(func(c): return not c.motorista and not c is Barco and not c is Aeronave and c.global_position.distance_to(p) < 90.0)
	todos.sort_custom(func(a, b): return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	for c: Carro in todos:
		if c.mundo_id > 0 and not todos.any(func(o): return o != c and o.global_position.distance_to(c.global_position) < 14.0):
			return c
	return null

@rpc("any_peer", "reliable")
func _relatou(d: Dictionary) -> void:
	relato = d

@rpc("any_peer", "reliable")
func _mandou_fazer(o_que: String, n: int) -> void:
	## O robô de quem hospeda pede ao outro computador uma ação de jogador. Só vale com "rede_mundo".
	if teste != "mundo":
		return
	var j := jogo.jogador
	match o_que:
		"pegar":  # como quem aperta E do lado do carro
			if mundo.carros.has(n):
				var c: Carro = mundo.carros[n].c
				j.global_position = c.global_position - c.global_basis.x * (c.dados.W / 2 + 0.6) + Vector3(0, 0.2, 0)
				j.reset_physics_interpolation()
				jogo.usar()
		"largar":
			if j.carro:
				j.carro.velocidade = 0.0
				j.carro.lateral = 0.0
				jogo.usar()
		"socar":
			if mundo.gente.has(n):
				jogo.gente.levar_golpe(mundo.gente[n].no, Vector3.FORWARD, j)
		"empurrar":
			if mundo.carros.has(n):
				mundo.carros[n].c.empurrar(Vector3(0, 0, 6), mundo.carros[n].c.global_position)
		"inspetor":
			if mundo.inspetores.has(n):
				mundo.inspetores[n].i.derrubar(6.0, Vector3.FORWARD)
		"jato":  # 1 põe o jetpack e acende, 0 tira
			if n == 1:
				j.pegar_mochila()
				j.mochila.ligar()
			else:
				j.largar_mochila()
		"menu":
			jogo.tela.abrir_mapa(n == 1)
		"souza":
			jogo.trocar("souza")
		"ir":  # a âncora da história em que o outro tem de estar
			_ir_para(["fabrica_entrada", "fabrica_frente"][n])
		"beber":
			Partida.fato("beber")
		"carona":  # E do lado do carro de quem hospeda
			var c: Carro = bonecos[1].carro if bonecos.has(1) else null
			if c:
				j.global_position = c.global_position + c.global_basis.x * (c.dados.W / 2 + 0.7) + Vector3(0, 0.2, 0)
				j.reset_physics_interpolation()
				jogo.usar()
		"perto":  # do lado de quem hospeda
			if bonecos.has(1):
				j.global_position = bonecos[1].global_position + Vector3(2.5, 0.3, 0)
				j.reset_physics_interpolation()
		"descer":
			if j.carro:
				j.carro.velocidade = 0.0
				jogo.usar()
		"pilotar":  # o barco ou a aeronave de número n na lista
			var f: Carro = turma.fixo(turma.todos_os_fixos()[n])
			j.global_position = f.global_position + Vector3(0, 1.0, 0)
			j.reset_physics_interpolation()
			f.usar(j)
			if j.carro is Barco:
				j.carro.velocidade = 6.0
		"item":
			if not Partida.itens.is_empty():
				jogo.pegar(0)
		"codigo":
			jogo.codigos.tentar("ACELERAJOJO")
		"atirar":  # no Jocar, na altura de um carro a 9 m
			if j.carro and j.carro.jocar:
				j.carro.jocar._atirar((-j.carro.global_basis.z * 9.0 - Vector3(0, 0.9, 0)).normalized())
		"morrer":
			j.levar_dano(1000.0)

func _ir_para(ponto: String) -> void:
	jogo.interiores.garantir("fabrica")
	jogo.jogador.global_position = jogo.cidade.pontos[ponto] + Vector3(0, 0.2, 0)
	jogo.jogador.reset_physics_interpolation()

func _testar_mundo() -> void:
	if not ligada() or Engine.get_physics_frames() % 15:
		return
	var d := {"carros": {}, "gente": {}, "inspetores": {}, "procurado": Partida.procurado, "sinal": jogo.cidade._t, "viaturas": jogo.transito.viaturas.size(),
		"meus": jogo.transito._parados.size(), "no_carro": jogo.jogador.carro != null, "parado": Partida.parado, "pausa": get_tree().paused, "quadro": Engine.get_physics_frames(),
		"capitulo": Partida.capitulo, "missao": Partida.missao, "passo": Partida.passo, "sede": Partida.sede, "regra": Partida.regra, "regra_t": Partida.regra_t, "mortes": Partida.mortes, "risadas": jogo.historia.risadas,
		"quem": jogo.jogador.id, "carona": jogo.jogador.carro != null and turma.quem_dirige(jogo.jogador.carro) == 1, "fixos": {}, "itens": Partida.itens.size(), "conta": Partida.conta, "bichos": jogo.passos._bichos.size(), "vultos": jogo.passos.alucinou,
		"cena": Partida.cena, "garagem": GaragemJojo.liberada(), "tiros": turma.tiros, "no_jocar": jogo.jogador.carro != null and jogo.jogador.carro.jocar != null, "preso": jogo.jogador.carro.preso_t if jogo.jogador.carro else 0.0, "feitas": Partida.feitas.size(), "dele": Partida.visita.get("feitas", []).size()}
	for k in turma.todos_os_fixos():
		var f := turma.fixo(k)
		d.fixos[k] = [f.global_position, f.remoto]
	for n in mundo.carros:
		if is_instance_valid(mundo.carros[n].c):
			d.carros[n] = [mundo.carros[n].c.global_position, mundo.carros[n].c.tipo]
	for n in mundo.gente:
		d.gente[n] = [mundo.gente[n].no.global_position, mundo.gente[n].marcas]
	for n in mundo.inspetores:
		d.inspetores[n] = [mundo.inspetores[n].i.global_position, mundo.inspetores[n].i._caido, mundo.inspetores[n].i.estado]
	_relatou.rpc_id(1, d)
