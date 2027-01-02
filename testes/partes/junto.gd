extends ParteRobo
## O mundo igual no multiplayer: este robô hospeda, abre um segundo jogo sem janela e compara o que os dois veem.
## O outro conta o que está na rua dele (Rede.relato) e faz o que se pede: pega carro, larga, soca, empurra.
## Usa a porta do jogo: não rode junto com a parte "rede".

const FEITAS := ["prologo_role", "primeira_noite", "cebola", "enzo_camarote", "enzo_sede"]  ## quem hospeda está na noite da fábrica

var _r: Rede

func _init() -> void:
	ordem = 97

func _ate(quer: Callable, limite: float) -> bool:
	## Espera até valer, contando também o relógio de verdade: o outro jogo corre no tempo dele.
	var t := 0.0
	while t < limite:
		if quer.call():
			return true
		await _espera(0.25)
		OS.delay_msec(4)
		t += 0.25
	return quer.call()

func _dele(peer: int) -> Personagem:
	return _r.bonecos.get(peer)

func jogar() -> void:
	jogo.ceu.hora = 12.0
	Partida.procurado = 0.0
	Partida.feitas = FEITAS.duplicate()
	Partida.mortes = {"prologo": 2}
	Rede.modo = "hospedar"
	jogo.abrir_rede()
	_r = jogo.rede
	_r.multiplayer.peer_connected.connect(func(id):
		(_r.multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).set_timeout(500, 1500, 3000))
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--log-file", ProjectSettings.globalize_path("user://convidado.log"), "res://cenas/jogo.tscn", "--", "entrar", "127.0.0.1", "rede_mundo"]
	var pid := OS.create_process(OS.get_executable_path(), args)
	var veio: bool = await _ate(func(): return not _r.bonecos.is_empty() and _r.relato.get("carros", {}).size() > 5, 200.0)
	_confere(veio, "quem entra recebe os carros de quem hospeda", _r.relato.get("carros", {}).size())
	if not veio:
		OS.kill(pid)
		return
	var peer: int = _r.bonecos.keys()[0]
	_confere(_dele(peer) in Partida.convidados and _dele(peer) in jogo.transito.olhos(), "o trânsito conta com quem está no outro computador")
	await _espera(4.0)
	_mesma_rua()
	await _pegar_e_largar(peer)
	await _gente_e_batida(peer)
	await _policia(peer)
	await _noite(peer)
	await _jetpack(peer)
	await _menu(peer)
	await _historia(peer)
	await _longe(peer)
	OS.kill(pid)
	_confere(await _ate(func(): return _r.bonecos.is_empty(), 20.0) and Partida.convidados.is_empty(), "quem sai deixa de contar para o mundo")
	var erros := Array(FileAccess.get_file_as_string("user://convidado.log").split("\n")).filter(func(l): return "ERROR" in l)
	_confere(erros.is_empty() and FileAccess.file_exists("user://convidado.log"), "o jogo de quem entrou não deu erro", erros.slice(0, 4))
	_r._limpar()
	_r.queue_free()
	jogo.rede = null
	_espelho()

func _compara(tipo: String) -> Array:
	## [quantos os dois têm, quantos só ele tem, o erro do meio e o maior, em metros]
	var juntos := 0
	var so_dele := 0
	var erros := []
	for n in _r.relato[tipo]:
		var no := _r.mundo._no(n) as Node3D
		if no:
			juntos += 1
			erros.append(no.global_position.distance_to(_r.relato[tipo][n][0]))
		else:
			so_dele += 1
	erros.sort()
	return [juntos, so_dele, erros[erros.size() / 2] if not erros.is_empty() else INF, erros.back() if not erros.is_empty() else INF]

func _mesma_rua() -> void:
	var c := _compara("carros")
	_confere(c[0] > 5 and c[1] <= 2 and c[2] < 1.5, "os carros são os mesmos nos dois, no mesmo lugar", c)
	var g := _compara("gente")
	_confere(g[0] > 3 and g[1] <= 3 and g[2] < 1.5, "a gente da rua é a mesma nos dois", g)
	_confere(_r.relato.meus == 0, "quem entra não põe carro próprio na rua", _r.relato.meus)
	_confere(absf(_r.relato.sinal - jogo.cidade._t) < 3.0, "os semáforos estão no mesmo tempo", "%.1f s" % absf(_r.relato.sinal - jogo.cidade._t))

func _um_do_transito() -> Carro:
	for c: Carro in jogo.transito._ia:
		if not c.capotado and not c.dados.has("moto") and c.tipo != "onibus" and _r.relato.carros.has(c.get_meta("rede_n", 0)) and jogo.cidade.pedacos and jogo.transito._tem_chao(c.global_position):
			return c
	return null

func _pegar_e_largar(peer: int) -> void:
	var c := _um_do_transito()
	_confere(c != null, "há um carro do trânsito para ele pegar")
	if not c:
		return
	var n: int = c.get_meta("rede_n")
	_r._mandou_fazer.rpc_id(peer, "pegar", n)
	_confere(await _ate(func(): return _dele(peer).carro != null, 20.0), "ele entra num carro do trânsito daqui")
	_confere(not is_instance_valid(c) or c.is_queued_for_deletion(), "o carro sai do trânsito daqui: não fica um em dobro")
	_confere(await _ate(func(): return Partida.procurado > 0.0, 5.0), "tomar o carro lá conta no procurado daqui", "%.1f" % Partida.procurado)
	await _espera(1.5)
	_r._mandou_fazer.rpc_id(peer, "largar", 0)
	_confere(await _ate(func(): return not _r.mundo._deixados.is_empty(), 20.0), "o carro que ele larga volta para o mundo")
	if _r.mundo._deixados.is_empty():
		return
	var d: Carro = _r.mundo._deixados[0]
	_confere(not d.remoto and _r.carros.is_empty() and _dele(peer).carro == null, "e deixa de ser dele", _r.carros.size())
	for lado: float in [-2.0, 2.0]:  # de um lado pode haver outro carro encostado
		jogo.jogador.global_position = d.global_position + d.global_basis.x * lado + Vector3(0, 0.3, 0)
		await _espera(0.3)
		if jogo.transito.mais_perto(jogo.jogador.global_position, 3.0) == d:
			break
	_confere(jogo.transito.mais_perto(jogo.jogador.global_position, 3.0) == d, "quem hospeda pode entrar nele")
	var m: int = d.get_meta("rede_n", 0)
	_confere(await _ate(func(): return _r.relato.carros.has(m), 10.0), "e ele continua vendo o carro lá")
	# os dois querem o mesmo: fica com quem chegou antes
	jogo.transito.largar(d)
	jogo.jogador.entrar(d)
	_r._mandou_fazer.rpc_id(peer, "pegar", m)
	await _espera(3.0)
	_confere(_dele(peer).carro == null and d.motorista == jogo.jogador, "dois não dirigem o mesmo carro")
	jogo.jogador.sair()
	Partida.procurado = 0.0

func _estacionado() -> Carro:
	## Um carro parado na vaga daqui que o outro também vê.
	for c in jogo.transito._parados.values():
		if is_instance_valid(c) and not c.dados.has("moto") and _r.relato.carros.has(c.get_meta("rede_n", 0)):
			return c
	return null

func _gente_e_batida(peer: int) -> void:
	var p := {}
	for q in jogo.gente.lista:
		if is_instance_valid(q.no) and _r.relato.gente.has(q.no.get_meta("rede_n", 0)) and q.get("caido", 0.0) <= 0.0:
			p = q
			break
	_confere(not p.is_empty(), "há alguém na rua que os dois veem")
	if not p.is_empty():
		var n: int = p.no.get_meta("rede_n")
		_r._mandou_fazer.rpc_id(peer, "socar", n)
		_confere(await _ate(func(): return p.get("caido", 0.0) > 0.0, 10.0), "o soco dele derruba a pessoa daqui")
		_confere(await _ate(func(): return _r.relato.gente.get(n, [0, 0])[1] & 1, 3.0), "e ele vê a pessoa no chão")
	if not _estacionado():  # esta rua não tem vaga por perto: vai até a mais próxima e compara lá
		var o := _dele(peer).global_position
		var vagas: Array = jogo.cidade.vagas.duplicate()
		vagas.sort_custom(func(x, y): return x[0].distance_squared_to(o) < y[0].distance_squared_to(o))
		print("    nenhuma vaga por aqui; a mais perto fica a %d m" % vagas[0][0].distance_to(o))
		_por(vagas[0][0] + Vector3(0, 0, 4))
		await _ate(func(): return _estacionado() != null, 15.0)
	var parado := _estacionado()
	_confere(parado != null, "os carros estacionados também são os mesmos")
	if parado:
		var de := parado.global_position
		_r._mandou_fazer.rpc_id(peer, "empurrar", parado.get_meta("rede_n"))
		_confere(await _ate(func(): return parado.global_position.distance_to(de) > 0.3, 10.0), "a batida dele empurra o carro daqui", "%.1f m" % parado.global_position.distance_to(de))

func _policia(peer: int) -> void:
	Partida.procurado = 3.0
	Partida._calmo = 0.0
	_confere(await _ate(func():
		Partida.procurado = 3.0
		return _r.relato.viaturas > 0 and absf(_r.relato.procurado - 3.0) < 0.1, 30.0), "o procurado e as viaturas são os mesmos nos dois", "%d viaturas, %.1f" % [_r.relato.viaturas, _r.relato.procurado])
	Partida.procurado = 0.0
	_confere(await _ate(func(): return _r.relato.viaturas == 0 and _r.relato.procurado < 0.1, 10.0), "a polícia vai embora nos dois")

func _noite(peer: int) -> void:
	jogo.inspetor.acordar()
	_confere(await _ate(func(): return _r.relato.inspetores.get(1, [0, false, 0])[2] != Inspetor.Estado.DORMINDO, 10.0), "o inspetor do colégio acorda nos dois")
	_r._mandou_fazer.rpc_id(peer, "inspetor", 1)
	_confere(await _ate(func(): return jogo.inspetor._caido, 10.0), "ele derruba o inspetor daqui")
	_confere(await _ate(func(): return _r.relato.inspetores[1][1], 5.0), "e o vê no chão")
	jogo.inspetor.dormir()

func _jetpack(peer: int) -> void:
	_r._mandou_fazer.rpc_id(peer, "jato", 1)
	_confere(await _ate(func(): return _dele(peer).mochila != null and _dele(peer).mochila.ligada, 10.0), "o jetpack dele aparece aceso aqui")
	_r._mandou_fazer.rpc_id(peer, "jato", 0)
	_confere(await _ate(func(): return _dele(peer).mochila == null, 10.0), "e some quando ele tira")

func _menu(peer: int) -> void:
	_r._mandou_fazer.rpc_id(peer, "menu", 1)
	var parou: bool = await _ate(func(): return _r.relato.parado, 10.0)
	var quadro: int = _r.relato.quadro
	_confere(parou and not _r.relato.pausa and await _ate(func(): return _r.relato.quadro > quadro + 60, 10.0), "o mapa aberto lá não para o mundo dele")
	_r._mandou_fazer.rpc_id(peer, "menu", 0)
	_confere(await _ate(func(): return not _r.relato.parado, 10.0), "fechou o mapa, ele volta a andar")
	jogo.tela.abrir_mapa(true)
	var t := jogo.cidade._t
	await _espera(0.5)
	_confere(not get_tree().paused and jogo.cidade._t > t and jogo.local.process_mode == Node.PROCESS_MODE_DISABLED, "o mapa de quem hospeda não para o jogo da turma")
	jogo.tela.abrir_mapa(false)
	_confere(jogo.local.process_mode == Node.PROCESS_MODE_INHERIT and jogo.jogador.process_mode == Node.PROCESS_MODE_INHERIT and not Partida.parado, "e quem hospeda volta a andar")

func _historia(peer: int) -> void:
	## O capítulo é um só: o de quem hospeda. Sede, regra da noite, mortes e fim da missão valem para os dois.
	_confere(_r.relato.capitulo == "cap_1" and _r.relato.feitas == FEITAS.size() and int(_r.relato.mortes.get("prologo", 0)) == 2, "quem entra passa para o capítulo de quem hospeda", _r.relato.capitulo)
	_r._mandou_fazer.rpc_id(peer, "souza", 0)
	_confere(await _ate(func(): return _r.relato.quem == "souza", 10.0), "ele escolhe o Souza na cidade livre")
	jogo.ceu.hora = 22.5
	var p := jogo.jogador
	p.vida = 100000.0
	_por(jogo.cidade.pontos["fabrica_frente"])
	await _espera(0.5)
	Partida.comecar("noite_fabrica", p)
	_confere(p.id == "enzo" or _dele(peer).id == "enzo", "alguém da partida é o Enzo", p.id)
	_confere(await _ate(func(): return _r.relato.missao == "noite_fabrica" and _r.relato.quem != "souza", 10.0), "a noite começa para os dois, e o Souza some nela", _r.relato.quem)
	jogo.jogador.comando.pular = true
	await _espera(0.6)
	_r._mandou_fazer.rpc_id(peer, "ir", 0)
	_confere(await _ate(func(): return Partida.passo == 1 and _r.relato.passo == 1, 20.0), "ele entra na fábrica e o passo anda para os dois", "%d e %d" % [Partida.passo, _r.relato.passo])
	_confere(await _ate(func(): return _r.relato.sede > 0.2 and absf(_r.relato.sede - Partida.sede) < 0.08, 10.0), "a sede é uma só", "%.2f e %.2f" % [_r.relato.sede, Partida.sede])
	_r._mandou_fazer.rpc_id(peer, "beber", 0)
	_confere(await _ate(func(): return Partida.regra_t > 0.0 and jogo.historia.da_regra.size() == 3, 10.0), "ele bebe, e os inspetores nascem no mundo de quem hospeda", jogo.historia.da_regra.size())
	_confere(await _ate(func(): return _r.relato.regra_t > 0.0 and _r.relato.inspetores.size() >= 4, 10.0), "ele vê os mesmos inspetores", _r.relato.inspetores.size())
	var nums := jogo.historia.da_regra.map(func(i): return i.get_meta("rede_n", 0))
	_confere(await _ate(func(): return nums.all(func(n): return _r.relato.inspetores.has(n)), 10.0), "um por um", nums)
	Partida.fato("cebola", 0)
	_confere(await _ate(func(): return _r.relato.regra_t == 0.0 and _r.relato.sede < 0.3 and not nums.any(func(n): return _r.relato.inspetores.has(n)), 10.0), "a cebola que um come livra os dois", "%.2f, %d" % [_r.relato.sede, _r.relato.inspetores.size()])
	var risos := jogo.historia.risadas
	_r._mandou_fazer.rpc_id(peer, "morrer", 0)
	_confere(await _ate(func(): return Partida.missao == "" and int(Partida.mortes.get("cap_1", 0)) == 1, 10.0), "ele morre: a missão falha e a morte conta na história de quem hospeda", Partida.mortes)
	_confere(jogo.historia.risadas == risos + 1, "a risada se ouve aqui também")
	_confere(await _ate(func(): return _r.relato.missao == "" and _r.relato.quem == "souza" and int(_r.relato.mortes.get("cap_1", 0)) == 1, 10.0), "e fora da missão ele volta a ser o Souza", _r.relato.quem)
	jogo.ceu.hora = 12.0
	p.vida = 100.0

func _longe(_peer: int) -> void:
	## Cada um num canto da cidade: o trânsito existe em volta dos dois.
	var nos: Array = jogo.cidade.ruas.nos
	var o: Vector3 = jogo.jogador.global_position
	var longe := o
	for p: Vector3 in nos:
		var d := p.distance_to(o)
		if d > 420.0 and d < 700.0 and jogo.cidade.bairro(p) != "":
			longe = p
			break
	if longe == o:
		return
	jogo.cidade.pedacos.garantir(longe, 60.0)
	jogo.jogador.global_position = longe + Vector3(0, 1.0, 0)
	jogo.jogador.reset_physics_interpolation()
	await _espera(6.0)
	var dele: Vector3 = _r.bonecos.values()[0].global_position
	_confere(jogo.transito._tem_chao(dele), "o mapa de quem hospeda continua montado em volta do outro")
	var la := jogo.transito._ia.keys().filter(func(c): return is_instance_valid(c) and c.global_position.distance_to(dele) < 200.0).size()
	var aqui := jogo.transito._ia.keys().filter(func(c): return is_instance_valid(c) and c.global_position.distance_to(longe) < 200.0).size()
	_confere(la > 2 and aqui > 0 and _r.relato.carros.size() > 2, "com os dois longe, há trânsito em volta de cada um", "%d lá, %d aqui" % [la, aqui])

func _espelho() -> void:
	_confere(not Partida.em_rede and not jogo.transito.espelho, "fechada a partida, o mundo é só daqui outra vez")
