extends ParteRobo
## Atualização automática: um release de mentira, servido daqui mesmo, e um "pacote" pequeno numa pasta do robô.
## Confere quem é novo, baixa, recusa o que veio estragado, troca sem perder o antigo e a tela de abertura.

const PASTA := "user://robo_atualiza/"
var _servidor := TCPServer.new()
var _arquivos := {}             ## "/nome" -> bytes
var _pedidos: Array[String] = []
var _abertas := []

func _init() -> void:
	ordem = 0
	precisa_da_cidade = false

func _process(_dt: float) -> void:
	while _servidor.is_connection_available():
		_abertas.append([_servidor.take_connection(), ""])
	for c in _abertas.duplicate():
		var s: StreamPeerTCP = c[0]
		s.poll()
		if s.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_abertas.erase(c)
			continue
		if s.get_available_bytes() > 0:
			c[1] += s.get_utf8_string(s.get_available_bytes())
		if not c[1].contains("\r\n\r\n"):
			continue
		var qual: String = c[1].split(" ")[1]
		_pedidos.append(qual)
		var corpo: PackedByteArray = _arquivos.get(qual, PackedByteArray())
		s.put_data(("HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % ["200 OK" if _arquivos.has(qual) else "404 Not Found", corpo.size()]).to_utf8_buffer())
		s.put_data(corpo)
		s.disconnect_from_host()
		_abertas.erase(c)

static func _gravar(nome: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(nome, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()

static func _sha(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()

func _ficha(numero: int, b: PackedByteArray, godot := Atualizador.motor()) -> Dictionary:
	return {"numero": numero, "texto": "01/01 10:00 (robo)", "godot": godot, "pacote": "jogo.pck", "tamanho": b.size(), "sha256": _sha(b)}

func _publicar(f: Dictionary, b: PackedByteArray) -> void:
	_arquivos = {"/versao.json": JSON.stringify(f).to_utf8_buffer(), "/jogo.pck": b}
	_pedidos.clear()

func _procura(a: Atualizador) -> String:
	a.procurar.call_deferred()
	return await a.terminou

func _sobras(p: String) -> Array:
	return [".baixando", ".novo", ".novo.json", ".velho"].filter(func(f): return FileAccess.file_exists(p + f))

func jogar() -> void:
	_confere(not Atualizador.ligado(), "no editor e no robô não procura atualização")
	_confere(ProjectSettings.get_setting("application/run/main_scene") == "res://cenas/abertura.tscn", "o jogo começa pela abertura")
	var porta := 18777
	while _servidor.listen(porta, "127.0.0.1") != OK and porta < 18800:
		porta += 1
	DirAccess.make_dir_recursive_absolute(PASTA)
	var antigo := "pacote antigo".to_utf8_buffer()
	var novo := PackedByteArray()
	novo.resize(3000000)
	for i in 3000:
		novo[i * 1000] = i % 251
	var a := Atualizador.new()
	a.pacote = ProjectSettings.globalize_path(PASTA + "jogo.pck")
	a.aqui = {"numero": 100.0, "texto": "antes", "godot": Atualizador.motor()}
	a.origem = "http://127.0.0.1:%d/" % porta
	a.espera_ficha = 3000.0  # o robô corre mais rápido que o relógio
	a.espera_pedaco = 3000.0
	_gravar(a.pacote, antigo)
	for f in _sobras(a.pacote):
		DirAccess.remove_absolute(a.pacote + f)
	add_child(a)
	_publicar(_ficha(100, novo), novo)
	_confere(await _procura(a) == "igual" and _pedidos == ["/versao.json"], "versão igual não baixa nada", _pedidos)
	_publicar(_ficha(200, novo, "9.9.0"), novo)
	_confere(await _procura(a) == "motor" and _pedidos.size() == 1, "versão de outro Godot pede o zip, sem baixar o pacote")
	_publicar({}, novo)
	_confere(await _procura(a) == "sem_rede", "ficha torta não atrapalha")
	_arquivos = {}
	_confere(await _procura(a) == "sem_rede", "sem release o jogo abre do mesmo jeito")
	var ruim := novo.duplicate()
	ruim[1500000] = 7
	_publicar(_ficha(200, novo), ruim)
	_confere(await _procura(a) == "falhou" and _sobras(a.pacote).is_empty(), "pacote estragado é jogado fora", _sobras(a.pacote))
	_publicar(_ficha(200, novo), novo.slice(0, 900000))
	_confere(await _procura(a) == "falhou" and _sobras(a.pacote).is_empty(), "pacote pela metade é jogado fora", _sobras(a.pacote))
	_confere(FileAccess.get_file_as_bytes(a.pacote) == antigo, "até aqui o pacote em uso ficou intacto")
	_publicar(_ficha(200, novo), novo)
	_confere(await _procura(a) == "pronto" and FileAccess.get_file_as_bytes(a.pacote) == antigo, "versão nova baixa sem mexer no pacote em uso")
	_confere(a.guardado(), "o que baixou numa partida serve na próxima vez que abrir")
	_confere(a.trocar() and FileAccess.get_file_as_bytes(a.pacote) == novo and _sobras(a.pacote) == [".velho"], "a troca põe o novo no lugar e guarda o antigo", _sobras(a.pacote))
	a.limpar()
	_confere(_sobras(a.pacote).is_empty(), "depois que o novo abre, o antigo sai")
	_confere(not a.trocar() and FileAccess.get_file_as_bytes(a.pacote) == novo, "troca que falha no meio devolve o pacote de antes")
	_gravar(a.pacote + ".novo", ruim)
	_gravar(a.pacote + ".novo.json", JSON.stringify(_ficha(300, novo)).to_utf8_buffer())
	_confere(not a.guardado() and _sobras(a.pacote).is_empty(), "pacote guardado e estragado não entra")
	await _tela(a, novo)
	a.queue_free()
	_servidor.stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA + "jogo.pck"))

func _tela(a: Atualizador, novo: PackedByteArray) -> void:
	var t: Abertura = (load("res://cenas/abertura.tscn") as PackedScene).instantiate()
	t._foi = true  # senão abriria a cidade no lugar do robô
	add_child(t)
	t._foi = false
	t.atualizador = a
	a.nova = _ficha(300, novo)
	a.baixando = true
	a._chegou = 1500000
	t._process(0.0)
	_confere(t._barra.visible and t._pular.visible and absf(t._barra.value - 50.0) < 1.0 and t._texto.text.contains("de 3 MB"), "a abertura mostra quanto falta e o Jogar agora", t._texto.text)
	for i in 3:
		await get_tree().process_frame
	var tela := t.get_viewport_rect()
	var fora := [t._barra, t._pular, t._texto].filter(func(c): return not tela.encloses(c.get_global_rect()))
	_confere(fora.is_empty() and t._barra.get_global_rect().position.y > tela.size.y * 0.6, "a barra e os textos cabem embaixo, sem tapar o quadro", [t._barra.get_global_rect(), t._pular.get_global_rect(), tela.size])
	await _foto("abertura")
	a.baixando = false
	t.queue_free()
