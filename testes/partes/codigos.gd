extends ParteRobo
## Os códigos digitados, tecla por tecla, e cada um fazendo o que promete.

func _init() -> void:
	ordem = 44

func _digita(t: String) -> void:
	for l in t:
		for liga in [true, false]:
			var e := InputEventKey.new()
			e.keycode = OS.find_keycode_from_string(l)
			e.physical_keycode = e.keycode
			e.pressed = liga
			Input.parse_input_event(e)
		await _espera(0.05)

func jogar() -> void:
	var j := jogo.jogador
	var c := jogo.codigos
	var tabela := Codigos.carregar()
	var ruins := []
	for k: String in tabela:
		if k.length() < 6 or not c.has_method("_" + tabela[k].faz) or k.contains("M") or k.contains("G") or k.contains("T"):
			ruins.append(k)
	_confere(tabela.size() >= 15 and ruins.is_empty(), "todo código tem o que fazer e foge das teclas de menu", ruins)
	ruins.clear()
	for a: String in tabela:
		for b: String in tabela:
			if a != b and a.contains(b):
				ruins.append([a, b])
	_confere(ruins.is_empty(), "nenhum código está dentro de outro", ruins)
	jogo.ceu.hora = 12.0
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	await _espera(0.5)
	var tinha := Partida.dinheiro
	await _digita("XBOLSOCHEIO")
	_confere(Partida.dinheiro == tinha + 25000, "digitado no meio do jogo, o dinheiro entra", Partida.dinheiro - tinha)
	await _digita("BOLSOC")
	await _espera(Codigos.ESPERA + 0.5)
	await _digita("HEIO")
	_confere(Partida.dinheiro == tinha + 25000, "parou no meio, não vale")
	j.vida = 30.0
	c.tentar("jojo cura")
	_confere(j.vida == 100.0, "JOJOCURA cura, com espaço e minúscula também")
	c.tentar("SOUPROCURADO")
	_confere(Partida.procurado >= 2.0, "SOUPROCURADO chama a polícia")
	c.tentar("NADAAVER")
	_confere(Partida.procurado == 0.0, "NADAAVER limpa a ficha")
	c.tentar("CHURRASCO")
	_confere(Partida.bolsa(j).itens.size() == Armas.ordem.size(), "CHURRASCO dá todas as armas")
	c.tentar("CASCADURA")
	await _espera(0.1)
	j.levar_dano(500.0)
	_confere(j.vida == 100.0, "CASCADURA: nada machuca")
	c.tentar("CASCADURA")
	await _espera(0.5)
	j.levar_dano(10.0)
	_confere(j.vida < 100.0, "outra vez, desliga", j.vida)
	j.vida = 100.0
	j.efeitos.limpar()
	c.tentar("SAPOLOUCO")
	await _espera(0.1)
	j.comando.pular = true
	var alto := 0.0
	var y := j.global_position.y
	for i in 60:
		await get_tree().physics_frame
		alto = maxf(alto, j.global_position.y - y)
	_confere(alto > 3.0, "SAPOLOUCO pula alto", "%.1f m" % alto)
	c.tentar("SAPOLOUCO")
	await _espera(1.0)
	var cab: Node3D = j._visual.find_child("cabeca", true, false)
	var era := cab.scale.x
	c.tentar("CABECAO")
	await _espera(0.2)
	_confere(cab.scale.x > era * 1.7, "CABECAO: cabeça grande", cab.scale.x)
	await _foto("codigo_cabecao", 0.0)
	c.tentar("CABECAO")
	await _espera(0.1)
	_confere(absf(cab.scale.x - era) < 0.01, "e volta ao normal", cab.scale.x)
	c.tentar("VOACEBOLA")
	_confere(j.mochila != null, "VOACEBOLA dá o jetpack")
	j.largar_mochila()
	c.tentar("PISAFUNDO")
	_confere(Partida.nitro == 9, "PISAFUNDO enche o nitro")
	c.tentar("BAILENARUA")
	await _espera(0.2)
	_confere(jogo.gente.perto(j.global_position, 50.0).any(func(g): return g.get("feitico", "") == "dancando"), "BAILENARUA: a rua dança")
	c.tentar("CADEOSOL")
	_confere(jogo.ceu.madrugada(), "CADEOSOL: madrugada", jogo.ceu.relogio())
	Partida.em_rede = true
	_confere(not c.tentar("CLAREOU") and jogo.ceu.madrugada(), "com a turma na partida, a hora não muda")
	Partida.em_rede = false
	c.tentar("CLAREOU")
	_confere(absf(jogo.ceu.hora - 12.0) < 0.1, "CLAREOU: meio-dia")
	c.tentar("SOUZADELIRA")
	_confere(jogo.tela.delirio > 20.0, "SOUZADELIRA: a cidade alucina")
	jogo.tela.delirio = 0.0
	c.tentar("SONECA")
	_confere(Engine.time_scale < 0.5, "SONECA: câmera lenta")
	c.tentar("SONECA")
	_confere(Engine.time_scale == 1.0, "e acelera de volta")
	c.tentar("FIQUEIRICO")
	await _espera(0.5)
	var limo := get_tree().get_nodes_in_group("carros").filter(func(x): return x.tipo == "limusine" and not x.do_transito and x.global_position.distance_to(j.global_position) < 60.0)
	_confere(limo.size() > 0, "FIQUEIRICO: a limusine aparece na rua")
	for l in limo:
		jogo.transito.largar(l)
		l.queue_free()
	_confere(not c.tentar("NAOEXISTE"), "palavra errada não faz nada")
	# pelo menu
	jogo.tela.abrir_mapa(true)
	jogo.tela._mapa.trocar_aba(4)
	await _espera(0.1)
	var campo: LineEdit = jogo.tela._mapa._pagina.find_child("codigo", true, false)
	tinha = Partida.dinheiro
	campo.text_submitted.emit("bolsocheio")
	_confere(Partida.dinheiro == tinha + 25000 and not jogo.tela.mapa_aberto, "o mesmo código vale escrito no menu")
	Partida.dinheiro = 0
	Partida.nitro = 0
	Partida.bolsas.erase(j)
