extends ParteRobo
## Multiplayer: este robô hospeda e abre um segundo jogo, sem janela, que entra pelo 127.0.0.1.
## O segundo anda sozinho e depois dirige; aqui se confere o boneco dele chegando, com outro da turma,
## andando, dentro de um carro que anda, e sumindo quando ele fecha.

func _init() -> void:
	ordem = 96

func _cliente(teste: String) -> int:
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "res://cenas/jogo.tscn", "--", "entrar", "127.0.0.1", "rede_" + teste]
	return OS.create_process(OS.get_executable_path(), args)

func _boneco(limite: float) -> Personagem:
	var t := 0.0
	while t < limite:
		if not jogo.rede.bonecos.is_empty():
			return jogo.rede.bonecos.values()[0]
		await _espera(0.5)
		t += 0.5
	return null

func _sumiu(limite: float) -> bool:
	var t := 0.0
	while t < limite:
		if jogo.rede.bonecos.is_empty():
			return true
		await _espera(0.5)
		t += 0.5
	return false

func jogar() -> void:
	# pelo menu, como o Danilo faria: mapa, aba de ajustes, Hospedar
	var tela := jogo.tela
	tela.abrir_mapa(true)
	tela._mapa.trocar_aba(4)
	await _espera(0.2)
	var bot: Button = tela._mapa._pagina.find_child("rede_hospedar", true, false)
	_confere(bot != null and tela._mapa._pagina.find_child("rede_ip", true, false) != null, "os ajustes têm Hospedar e o campo do IP")
	_enderecos()
	bot.pressed.emit()
	await _espera(0.2)
	_confere(tela._mapa._pagina.find_child("rede_sair", true, false) != null, "depois de hospedar aparece Sair da partida")
	tela.abrir_mapa(false)
	await _procurar()
	jogo.rede.multiplayer.peer_connected.connect(func(id):  # quem fecha o jogo some logo, sem esperar 30 s
		(jogo.rede.multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).set_timeout(500, 1500, 3000))
	await _espera(1.0)
	_confere(jogo.rede.multiplayer.is_server(), "a partida abre na porta %d" % Rede.PORTA)
	var pid := _cliente("andar")
	var b: Personagem = await _boneco(150.0)
	_confere(b != null, "quem entra aparece como boneco")
	if b == null:
		OS.kill(pid)
		return
	await _espera(3.0)
	_confere(b.id != jogo.jogador.id, "quem entra pega outro da turma", "%s e %s" % [b.id, jogo.jogador.id])
	_confere(b.has_node("Nome") and (b.get_node("Nome") as Label3D).text != "", "o nome aparece em cima dele")
	var de := b.global_position
	await _espera(3.0)
	var andou := Vector2(b.global_position.x - de.x, b.global_position.z - de.z).length()
	_confere(andou > 3.0, "o boneco anda como o outro jogador", "%.1f m" % andou)
	_confere(b.remoto_vel > 1.0, "ele mexe as pernas", "%.1f m/s" % b.remoto_vel)
	OS.kill(pid)
	_confere(await _sumiu(20.0), "quem fecha o jogo sai da partida")
	pid = _cliente("dirigir")
	b = await _boneco(150.0)
	var no_carro := false
	var t := 0.0
	while b and t < 20.0 and not b.carro:
		await _espera(0.5)
		t += 0.5
	no_carro = b != null and b.carro != null
	_confere(no_carro, "o boneco aparece dentro do carro que o outro pegou")
	if no_carro:
		var c := b.carro
		var p := c.global_position
		await _espera(3.0)
		_confere(c.remoto and c.global_position.distance_to(p) > 5.0, "o carro dele anda aqui também", "%.1f m" % c.global_position.distance_to(p))
		_confere(jogo.transito.mais_perto(c.global_position, 5.0) != c, "ninguém daqui entra no carro dele")
	OS.kill(pid)
	_confere(await _sumiu(20.0), "o carro sai junto com quem saiu", "%d carros" % jogo.rede.carros.size())
	_confere(jogo.rede.carros.is_empty(), "nenhum carro dele fica para trás")
	# soco aqui acerta quem está no outro computador, e a vida dele volta no pacote
	pid = _cliente("parado")
	b = await _boneco(150.0)
	await _espera(2.0)
	var vida := b.vida if b else 0.0
	if b:
		b.levar_golpe(Vector3.FORWARD, true, jogo.jogador)
		b.levar_golpe(Vector3.FORWARD, true, jogo.jogador)
		await _espera(1.5)
	_confere(b != null and b.vida < vida - 20.0 and b.vida > 0.0, "o soco aqui tira vida dele lá", "%.0f para %.0f" % [vida, b.vida if b else 0.0])
	OS.kill(pid)
	await _sumiu(20.0)
	# a missão é de todos: o outro começa e avança, e aqui começa e avança junto
	pid = _cliente("missao")
	b = await _boneco(150.0)
	var t2 := 0.0
	while t2 < 90.0 and Partida.missao == "":  # na máquina do GitHub o segundo jogo demora a abrir
		await _espera(0.5)
		t2 += 0.5
	var qual := Partida.missao
	_confere(qual != "", "a missão que o outro começa começa aqui também")
	t2 = 0.0
	while t2 < 30.0 and Partida.passo == 0 and Partida.missao == qual:
		await _espera(0.5)
		t2 += 0.5
	_confere(Partida.passo == 1 or (Partida.missao == "" and qual in Partida.feitas), "o passo que ele cumpre avança aqui", "passo %d" % Partida.passo)
	OS.kill(pid)
	if Partida.cena != "":
		Partida.fechar_cena()
	Partida.terminar(false)
	jogo.rede._limpar()
	jogo.rede.queue_free()
	jogo.rede = null
	await _ninguem()

func _enderecos() -> void:
	var e := RedeCasa.separar(["127.0.0.1", "fe80::1", "169.254.3.4", "172.20.0.1", "26.10.20.30", "192.168.56.1", "192.168.0.15", "172.217.1.1"])
	_confere(e.casa == ["192.168.0.15", "172.20.0.1"] and e.radmin == ["26.10.20.30"], "o IP da casa aparece mesmo com o Radmin ligado", e)
	_confere(RedeCasa.para_todos("192.168.0.15") == "192.168.0.255" and RedeCasa.para_todos("26.1.2.3") == "26.255.255.255", "a pergunta vai para a rede toda")

func _procurar() -> void:
	## Quem abre o menu na mesma rede vê a partida sem digitar nada.
	var c := RedeCasa.new()
	add_child(c)
	var t := 0.0
	while c.partidas.is_empty() and t < 60.0:
		await _espera(0.5)
		OS.delay_msec(5)  # o robô corre mais que a rede
		t += 0.5
	_confere(not c.partidas.is_empty() and c.partidas.values()[0].nome == Partida.personagens[jogo.jogador.id].nome, "a partida aparece sozinha para quem está na mesma rede", c.partidas)
	c.queue_free()

func _ninguem() -> void:
	## IP errado: avisa e volta a dar para tentar de novo.
	Rede.ip = "127.0.0.1"
	Rede.modo = "entrar"
	jogo.abrir_rede()
	var t := 0.0
	while Rede.modo != "" and t < 4000.0:
		await _espera(0.5)
		OS.delay_msec(5)
		t += 0.5
	_confere(Rede.modo == "", "quem não acha a partida pode tentar outra vez")
	jogo.rede.queue_free()
	jogo.rede = null
