extends ParteRobo
## As falas: todas moram em dados/falas.json, com quem fala; a legenda mostra o nome; a voz toca quando existe,
## estica o plano da cena se for comprida, para quando a cena é pulada, e o jogo segue igual sem ela.

const PROVA := "../sons/trovao.ogg"  ## uns 3 s de som, no lugar de uma voz

func _init() -> void:
	ordem = 9

static func _ids(d: Variant, dentro: Array, soltas: Array) -> void:
	## Separa o que está nos campos "fala" em ids e em texto escrito por dentro.
	if d is Array:
		for x in d:
			_ids(x, dentro, soltas)
	elif d is Dictionary:
		for k in d:
			if k in ["fala", "fala_falha"] and d[k] is String:
				(dentro if Falas.tabela.has(d[k]) else soltas).append(d[k])
			else:
				_ids(d[k], dentro, soltas)

func jogar() -> void:
	Falas.carregar()
	var usadas := []
	var soltas := []
	for arq in ["missoes", "cutscenes", "poderes", "capitulos"]:
		if FileAccess.file_exists("res://dados/%s.json" % arq):
			_ids(JSON.parse_string(FileAccess.get_file_as_string("res://dados/%s.json" % arq)), usadas, soltas)
	_confere(soltas.is_empty(), "toda fala está em dados/falas.json (rode ferramentas/falas.py)", soltas.slice(0, 3))
	_confere(Falas.tabela.keys().all(func(id): return id in usadas), "nenhuma fala sobrando", Falas.tabela.keys().filter(func(id): return not id in usadas).slice(0, 3))
	var ruins := []
	for id in Falas.tabela:
		var f: Dictionary = Falas.tabela[id]
		if f.texto.strip_edges() == "" or not (f.quem in Jogo.TURMA + ["jogador", ""] + Partida.historia.pessoas.keys() or _ator(id, f.quem)):
			ruins.append(id)
		var arqs: Array = Jogo.TURMA.map(func(q): return f.audio.replace("{quem}", q)) if "{quem}" in f.audio else [f.audio]
		if f.audio != "" and not arqs.all(func(a): return ResourceLoader.exists(Falas.PASTA + a)):
			ruins.append(id + " sem o arquivo")
	_confere(ruins.is_empty(), "%d falas com texto, dono conhecido e áudio que existe" % Falas.tabela.size(), ruins.slice(0, 5))
	var vozes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/vozes.json"))
	_confere(Jogo.TURMA.all(func(q): return vozes.vozes.has(q)), "cada um da turma tem a sua voz escolhida")
	_confere(Falas.tabela.values().all(func(f): return not "{" in f.texto or f.has("dita")), "fala com nome de botão tem o texto da voz à parte")
	_confere(Falas.legenda("capacete_inicio_01") == "Kevin: " + Falas.tabela.capacete_inicio_01.texto, "a legenda diz quem fala", Falas.legenda("capacete_inicio_01"))
	_confere(Falas.legenda("plantao_passo_01").begins_with("Paciente: "), "quem não é da turma também tem nome na legenda")
	_confere(Falas.legenda("capacete_passo_01") == Falas.tabela.capacete_passo_01.texto, "a narração vai sem nome")
	_confere(Falas.legenda("capacete_inicio_02", "enzo").begins_with("Enzo: "), "a fala de quem puxou a missão leva o nome dele")
	var mudas := Falas.tabela.keys().filter(func(id): return Falas.tabela[id].quem != "jogador" and not "_chat_" in id and (Falas.tabela[id].quem != "" or Falas.tabela[id].has("nome")) and Falas.tabela[id].audio == "" and Falas.tabela[id].texto.length() > 3)
	_confere(mudas.is_empty(), "toda fala com dono tem voz", mudas.slice(0, 5))
	var fortes := Falas.tabela.keys().filter(func(id): return Falas.tabela[id].audio != "" and (Falas.duracao(id) < 0.4 or Falas.duracao(id) > 14.0))
	_confere(fortes.is_empty(), "nenhuma voz curta ou comprida demais", fortes)
	await _no_passo()
	await _na_cena()
	await _no_chat()
	await _no_poder()

static func _ator(id: String, quem: String) -> bool:
	## Fala de alguém que só existe naquela cena e tem nome nela.
	return Partida.cenas.values().any(func(c): return c.atores.has(quem) and c.atores[quem].has("nome") and c.planos.any(func(p): return p.get("fala_id", "") == id))

func _no_passo() -> void:
	var sons := jogo.sons
	var ouviu := []
	var ouve := func(t): ouviu.append(t)
	Partida.falou.connect(ouve)
	sons.calar()
	var p: Dictionary = Partida.missoes.plantao.passos.filter(func(x): return x.get("fala_id", "") == "plantao_passo_01")[0]
	var voz_de_antes: String = Falas.tabela.plantao_passo_01.audio
	Falas.tabela.plantao_passo_01.audio = ""
	Partida.dizer(p)
	_confere(ouviu == ["Paciente: Eu só espirrei."] and not sons.falando(), "passo de missão: legenda com nome, e sem voz ninguém estranha", ouviu)
	Falas.tabela.plantao_passo_01.audio = PROVA
	Partida.dizer(p)
	await _espera(0.1)
	_confere(sons.falando() and jogo.tela._txt.fala.text == "Paciente: Eu só espirrei.", "com áudio, a voz toca junto da legenda")
	Falas.tabela.plantao_passo_01.audio = "nao_existe.ogg"
	_confere(Falas.voz("plantao_passo_01") == null and Falas.duracao("plantao_passo_01") == 0.0, "arquivo que falta não quebra nada")
	Falas.tabela.plantao_passo_01.audio = voz_de_antes
	sons.calar()
	Partida.falou.disconnect(ouve)

func _na_cena() -> void:
	var sons := jogo.sons
	var plano: Dictionary = Partida.cenas.capacete_inicio.planos[1]  # 3,2 s, fala do jogador
	_confere(plano.fala_de == "jogador" and plano.quem == "jogador", "o plano sabe quem fala pela fala")
	_por(jogo.cidade.pontos[Partida.cenas.capacete_inicio.ancora])
	Partida.puxou = jogo.jogador
	var era: float = plano.tempo
	plano.tempo = 1.0
	var voz_de_antes: String = Falas.tabela.capacete_inicio_01.audio
	Falas.tabela.capacete_inicio_01.audio = ""
	Falas.tabela.capacete_inicio_02.audio = PROVA
	Partida.abrir_cena("capacete_inicio")
	_confere(jogo.cena.dura(plano) > 3.0 and is_equal_approx(jogo.cena.dura(Partida.cenas.capacete_inicio.planos[0]), Partida.cenas.capacete_inicio.planos[0].tempo), "o plano espera a voz acabar, e sem voz dura o de sempre", "%.1f s" % jogo.cena.dura(plano))
	_confere(not sons.falando(), "plano sem áudio fica só na legenda")
	for i in 400:
		await _espera(1.0 / 60.0)
		if jogo.cena.plano == 1 and jogo.cena._t > 0.1:
			break
	var nome: String = Partida.personagens[jogo.cena._papel("jogador")].nome
	_confere(sons.falando() and jogo.tela._txt.legenda.text == "%s: %s" % [nome, plano.fala], "na cena, a voz toca com a legenda de quem fala", jogo.tela._txt.legenda.text)
	await _espera(0.5)
	jogo.jogador.comando.pular = true
	await _espera(Cena.PISCA + 0.3)
	_confere(Partida.cena == "" and not sons.falando(), "pulou a cena, a voz para")
	plano.tempo = era
	Falas.tabela.capacete_inicio_01.audio = voz_de_antes
	Falas.tabela.capacete_inicio_02.audio = ""

func _no_chat() -> void:
	## As mensagens do grupo no celular também são falas: cada uma com a voz de quem mandou, sem uma por cima da outra.
	var sons := jogo.sons
	var planos: Array = Partida.cenas.prologo_role_inicio.planos
	var l: Array = planos[0].chat
	_confere(l.all(func(m): return m.has("fala_id") and m.fala != m.fala_id and m.quem in Jogo.TURMA), "mensagem do grupo tem texto e dono em falas.json", l[0])
	var antes := l.map(func(m): return Falas.tabela[m.fala_id].audio)
	for m in l:
		Falas.tabela[m.fala_id].audio = ""
	var mudo := Cena.entradas(planos[0])
	_confere(is_equal_approx(jogo.cena.dura(planos[0]), planos[0].tempo) and mudo[0] == 0.0 and mudo[-1] < planos[0].tempo, "sem voz, as mensagens entram no tempo de sempre", mudo)
	for i in 2:
		Falas.tabela[l[i].fala_id].audio = PROVA
	var um := Falas.duracao(l[0].fala_id)
	var com := Cena.entradas(planos[0])
	_confere(com[1] >= um and com[2] >= com[1] + um, "com voz, a mensagem seguinte espera a de antes acabar", com)
	_por(jogo.cidade.pontos[Partida.cenas.prologo_role_inicio.ancora])
	sons.calar()
	Partida.abrir_cena("prologo_role_inicio")
	await _espera(0.5)
	_confere(jogo.cena.chat.size() == 1 and sons.falando(), "a mensagem entra e a voz toca junto", jogo.cena.chat.size())
	jogo.jogador.comando.pular = true
	await _espera(Cena.PISCA + 0.3)
	_confere(Partida.cena == "" and not sons.falando(), "pular a cena cala a mensagem")
	for i in l.size():
		Falas.tabela[l[i].fala_id].audio = antes[i]

func _no_poder() -> void:
	var d: Dictionary = Poderes.lista("jojo")[0]
	_confere(d.fala_id == "poder_jojo_curar" and d.fala == Falas.tabela.poder_jojo_curar.texto and d.fala_de == "jojo", "o poder também fala pela lista", d.fala)
	var voz_de_antes: String = Falas.tabela.poder_jojo_curar.audio
	Falas.tabela.poder_jojo_curar.audio = PROVA
	jogo.sons.dizer(d.fala_id, "jojo")
	_confere(jogo.sons.falando(), "e a voz dele toca")
	jogo.sons.calar()
	Falas.tabela.poder_jojo_curar.audio = voz_de_antes
	await _espera(1.0 / 60.0)
