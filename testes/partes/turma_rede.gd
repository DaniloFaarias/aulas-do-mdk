extends "res://testes/partes/junto.gd"
## O que a turma divide em rede: carona nos dois sentidos, barco e aeronave iguais, inspetores, itens e vulto da
## missão, e o Jocar. Abre um segundo jogo, como a parte "junto", e usa a mesma porta: uma de cada vez.

func jogar() -> void:
	jogo.ceu.hora = 12.0
	Partida.procurado = 0.0
	Partida.codigos.clear()
	Rede.modo = "hospedar"
	jogo.abrir_rede()
	_r = jogo.rede
	_r.multiplayer.peer_connected.connect(func(id):
		(_r.multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).set_timeout(500, 1500, 3000))
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--log-file", ProjectSettings.globalize_path("user://convidado.log"), "res://cenas/jogo.tscn", "--", "entrar", "127.0.0.1", "rede_mundo"]
	var pid := OS.create_process(OS.get_executable_path(), args)
	var veio: bool = await _ate(func(): return not _r.bonecos.is_empty() and _r.relato.get("carros", {}).size() > 3, 200.0)
	_confere(veio, "o outro entrou")
	if not veio:
		OS.kill(pid)
		return
	var peer: int = _r.bonecos.keys()[0]
	await _carona(peer)
	await _barco_e_voo(peer)
	await _itens(peer)
	await _inspetores(peer)
	await _vulto(peer)
	await _o_jocar(peer)
	OS.kill(pid)
	_confere(await _ate(func(): return _r.bonecos.is_empty(), 20.0), "quem sai leva o boneco")
	var erros := Array(FileAccess.get_file_as_string("user://convidado.log").split("\n")).filter(func(l): return "ERROR" in l)
	_confere(erros.is_empty() and FileAccess.file_exists("user://convidado.log"), "o jogo de quem entrou não deu erro", erros.slice(0, 4))
	_r._limpar()
	_r.queue_free()
	jogo.rede = null
	await _espera(0.2)
	_confere(not GaragemJojo.visita, "fechada a partida, a garagem volta a ser de cada um")
	Partida.codigos.clear()

func _lugar(d := 0.0) -> Array:
	## Um ponto livre numa rua plana perto de onde se está: [posição, giro].
	var r := jogo.cidade.ruas
	var x := r.perto(jogo.cidade.pontos["portao_colegio"])
	var s := [x.trecho, 1]
	var v := r.direcao(s, x.d + d)
	return [r.ponto(s, x.d + d, 2.0) + Vector3(0, 0.3, 0), atan2(-v.x, -v.z)]

func _carona(peer: int) -> void:
	var p := jogo.jogador
	var l := _lugar(45.0)  # longe do portão, que também usa o E
	_limpar_rua(l[0], 40.0)
	var c := jogo.transito.criar("seda", l[0], l[1])
	_por(l[0] + Vector3(0, 0.5, 0))
	p.entrar(c)
	await _espera(1.0)
	_r._mandou_fazer.rpc_id(peer, "carona", 0)
	_confere(await _ate(func(): return _dele(peer).carro == c and c.motorista == p, 10.0), "ele entra de carona no carro de quem hospeda", c.passageiros.size())
	_confere(await _ate(func(): return _r.relato.carona, 5.0), "e lá também está no banco do passageiro")
	c.velocidade = 8.0
	p.comando.mover = Vector2(0, 0.6)
	await _espera(2.0)
	p.comando.mover = Vector2.ZERO
	_confere(_dele(peer).carro == c and _dele(peer).global_position.distance_to(c.global_position) < 2.5, "anda junto com o carro")
	c.velocidade = 0.0
	await _espera(0.5)
	_r._mandou_fazer.rpc_id(peer, "descer", 0)
	_confere(await _ate(func(): return _dele(peer).carro == null, 10.0) and c.motorista == p and is_instance_valid(c), "ele desce, e o carro continua de quem dirige")
	_r._mandou_fazer.rpc_id(peer, "carona", 0)
	await _ate(func(): return _dele(peer).carro == c, 10.0)
	p.sair()
	_confere(await _ate(func(): return not _r.relato.carona and not _r.relato.no_carro and _dele(peer).carro == null, 10.0), "quem dirigia desceu: a carona acaba para os dois")
	# agora ele dirige e quem hospeda vai junto
	var quem: bool = await _ate(func(): return _r.relato.carros.has(c.get_meta("rede_n", 0)), 10.0)
	var n: int = c.get_meta("rede_n", 0)
	_confere(quem, "ele vê o carro largado")
	_r._mandou_fazer.rpc_id(peer, "pegar", n)
	_confere(await _ate(func(): return _dele(peer).carro != null, 10.0), "ele pega o carro")
	var dele: Carro = _dele(peer).carro
	if not dele:
		return
	await _espera(0.5)
	_por(dele.global_position + dele.global_basis.x * (dele.dados.W / 2 + 0.7))
	await _espera(0.3)
	_confere(jogo.dica().contains("carona com"), "a tela oferece a carona", jogo.dica())
	await _usa()
	_confere(p.carro == dele and dele.motorista == _dele(peer), "quem hospeda vai no carro dele")
	_r._mandou_fazer.rpc_id(peer, "largar", 0)
	_confere(await _ate(func(): return p.carro == null, 10.0), "ele larga o carro e quem ia junto fica a pé")
	for x in _r.mundo._deixados:
		if is_instance_valid(x):
			x.queue_free()

func _barco_e_voo(peer: int) -> void:
	var t := _r.turma
	var l := t.todos_os_fixos()
	_confere(l.size() > 5 and await _ate(func(): return l.all(func(k): return _r.relato.fixos.has(k) and _r.relato.fixos[k][0].distance_to(t.fixo(k).global_position) < 2.0), 10.0), "barcos e aeronaves parados são os mesmos nos dois", l.size())
	# ele leva um barco
	var b := t.fixo("b0")
	var de := b.global_position
	jogo.cidade.pedacos.garantir(de, 60.0)
	_r._mandou_fazer.rpc_id(peer, "pilotar", l.find("b0"))
	_confere(await _ate(func(): return b.motorista == _dele(peer) and b.remoto, 10.0), "o barco que ele pilota é o daqui, e não outro")
	_confere(await _ate(func(): return b.global_position.distance_to(de) > 1.5, 10.0), "e anda aqui também", "%.1f m" % b.global_position.distance_to(de))
	_r._mandou_fazer.rpc_id(peer, "descer", 0)
	_confere(await _ate(func(): return b.motorista == null and not b.remoto, 20.0), "ele desce e o barco fica livre para qualquer um")
	_confere(await _ate(func(): return _r.relato.fixos.b0[0].distance_to(b.global_position) < 2.0, 10.0), "no mesmo lugar nos dois", "%.1f m" % _r.relato.fixos.b0[0].distance_to(b.global_position))
	# quem hospeda leva o helicóptero
	var a := t.fixo("a0") as Aeronave
	var p := jogo.jogador
	_por(a.global_position + Vector3(2, 0.5, 0))
	await _espera(0.5)
	a.usar(p)
	_confere(await _ate(func(): return _r.relato.fixos.a0[1], 10.0), "a aeronave que quem hospeda pilota é a mesma lá")
	p.sair()
	a.global_position += Vector3(5, 0.3, 0)
	_confere(await _ate(func(): return not _r.relato.fixos.a0[1] and _r.relato.fixos.a0[0].distance_to(a.global_position) < 1.5, 15.0), "e fica onde ele deixou", "%.1f m" % _r.relato.fixos.a0[0].distance_to(a.global_position))

func _itens(peer: int) -> void:
	var qual := ""
	for id in Partida.missoes:
		if Partida.missoes[id].passos[0].get("alvo", "") == "pernilongos" or Partida.missoes[id].passos[0].tipo == "coletar" and qual == "":
			qual = id
	_confere(qual != "", "há missão de recolher coisa")
	if qual == "":
		return
	Partida.comecar(qual, jogo.jogador)
	jogo.jogador.comando.pular = true
	_confere(await _ate(func():
		jogo.jogador.comando.pular = Partida.cena != ""
		return _r.relato.missao == qual and _r.relato.itens == Partida.itens.size() and Partida.cena == "", 15.0), "os dois têm os mesmos itens", "%s: %d e %d" % [qual, Partida.itens.size(), _r.relato.itens])
	var n := Partida.itens.size()
	await _espera(1.0)
	_r._mandou_fazer.rpc_id(peer, "item", 0)
	_confere(await _ate(func(): return Partida.itens.size() == n - 1 and jogo.passos._pecas.size() == n - 1, 10.0), "o item que ele pega some daqui, com a peça", "%d itens, %d peças" % [Partida.itens.size(), jogo.passos._pecas.size()])
	jogo.pegar(0)
	_confere(await _ate(func(): return _r.relato.itens == n - 2, 10.0), "e o que quem hospeda pega some lá", _r.relato.itens)
	Partida.terminar(false)
	await _ate(func(): return _r.relato.missao == "", 10.0)

func _inspetores(_peer: int) -> void:
	var id := "forca_maior"
	_por(_lugar(45.0)[0] + Vector3(6, 0.3, 0))
	await _espera(0.5)
	_r._mandou_fazer.rpc_id(_peer, "perto", 0)
	await _espera(1.0)
	jogo.ceu.hora = 23.0
	Partida.comecar(id, jogo.jogador)
	_confere(await _ate(func():
		jogo.jogador.vida = 100.0
		jogo.jogador.comando.pular = Partida.cena != ""
		return Partida.cena == "" and not jogo.passos._bichos.is_empty() and _r.relato.missao == id, 30.0), "a caçada começa para os dois")
	_confere(await _ate(func(): return jogo.passos._bichos.any(func(i): return is_instance_valid(i) and _r.relato.inspetores.has(i.get_meta("rede_n", 0))), 15.0) and _r.relato.bichos == 0, "os inspetores da missão são os de quem hospeda", "%d daqui, %d só dele" % [jogo.passos._bichos.size(), _r.relato.bichos])
	var i: Inspetor = jogo.passos._bichos.filter(func(x): return is_instance_valid(x))[0]
	_r._mandou_fazer.rpc_id(_peer, "inspetor", i.get_meta("rede_n", 0))
	_confere(await _ate(func(): return Partida.conta >= 1 and _r.relato.conta == Partida.conta, 15.0), "o que ele derruba conta para os dois", "%d e %d" % [Partida.conta, _r.relato.conta])
	Partida.terminar(false)
	await _ate(func(): return _r.relato.missao == "", 10.0)
	jogo.ceu.hora = 12.0

func _vulto(_peer: int) -> void:
	var antes: int = _r.relato.vultos
	if not _dele(_peer):
		_confere(false, "ele continua na partida")
		return
	var dele := _dele(_peer).global_position
	jogo.passos.mostrar_vulto(dele + Vector3(3, 0, 0), 0.0)
	jogo.passos.apareceu.emit(dele + Vector3(3, 0, 0), 0.0)
	_confere(await _ate(func(): return _r.relato.vultos == antes + 1, 10.0), "o vulto que aparece aqui aparece lá", _r.relato.vultos)

func _o_jocar(peer: int) -> void:
	var g := jogo.garagem_jojo
	_confere(not GaragemJojo.liberada() and not _r.relato.garagem, "ninguém tem o código ainda")
	_por(g.to_global(Vector3(0, 0.3, 30.0)))
	await _ate(func(): return _r.relato.cena == "", 40.0)  # no meio de uma cena, código não vale
	_r._mandou_fazer.rpc_id(peer, "codigo", 0)
	_confere(await _ate(func(): return GaragemJojo.liberada() and is_instance_valid(g.carro), 10.0) and not "jocar" in Partida.codigos, "o código dele abre a garagem daqui, só nesta partida", [GaragemJojo.visita, is_instance_valid(g.carro), Partida.codigos])
	if not is_instance_valid(g.carro):
		return
	_r._mandou_fazer.rpc_id(peer, "perto", 0)  # de longe ele nem recebe o carro
	_limpar_rua(g.global_position, 50.0)
	await _espera(1.5)
	if not is_instance_valid(g.carro):
		await _espera(1.5)
	await _ate(func(): return is_instance_valid(g.carro) and _r.relato.carros.has(g.carro.get_meta("rede_n", 0)), 15.0)
	var n: int = g.carro.get_meta("rede_n", 0) if is_instance_valid(g.carro) else 0
	_r._mandou_fazer.rpc_id(peer, "pegar", n)
	_confere(await _ate(func(): return _r.relato.no_jocar and _dele(peer).carro != null and _dele(peer).carro.jocar != null, 15.0), "quem entrou na partida também dirige o Jocar", "%s %s, carro %s, n %d %s" % [_r.relato.no_jocar, _r.relato.no_carro, _dele(peer).carro, n, _r.relato.carros.get(n)])
	if not _dele(peer).carro or not _dele(peer).carro.jocar:
		return
	# ele atira num carro do mundo daqui
	var frente := -_dele(peer).carro.global_basis.z
	var alvo := jogo.transito.criar("seda", _dele(peer).carro.global_position + frente * 9.0 + Vector3(0, 0.4, 0), 0.3)
	await _ate(func(): return _r.relato.carros.has(alvo.get_meta("rede_n", 0)), 10.0)
	await _espera(1.0)
	var tiros := _r.turma.tiros
	_r._mandou_fazer.rpc_id(peer, "atirar", 0)
	_confere(await _ate(func(): return _r.turma.tiros > tiros, 10.0), "o tiro dele se vê aqui")
	_confere(await _ate(func(): return alvo.preso_t > 1.0, 10.0), "e trava o carro daqui", "%.1f s" % alvo.preso_t)
	alvo.queue_free()
	_r._mandou_fazer.rpc_id(peer, "largar", 0)
	await _ate(func(): return _dele(peer).carro == null, 10.0)
