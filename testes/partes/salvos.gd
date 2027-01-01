extends ParteRobo
## Jogos salvos, como no GTA: salvar num espaço, carregar outro, começar num vazio e recomeçar a história.
## Usa arquivos próprios do robô, sem mexer nos de quem joga.

func _init() -> void:
	ordem = 4

func jogar() -> void:
	var antes := [Partida.salvar, Partida.arquivo, Partida.prefixo, Partida.vaga, Partida.dinheiro, Partida.feitas.duplicate(), Partida.jogadores.duplicate()]
	Partida.prefixo = "user://robo_jogo_"
	for n in range(1, Partida.VAGAS + 1):
		Partida.apagar(n)
	Partida.salvar = true
	Partida.dinheiro = 1234
	Partida.feitas = ["rap"]
	jogo.trocar("jojo")
	Partida.salvar_em(2)
	var r := Partida.resumo(2)
	_confere(not r.is_empty() and r.dinheiro == 1234 and r.feitas == 1 and r.quem == "jojo" and r.data != "", "salvar grava dinheiro, missões, quem e quando", r)
	_confere(Partida.vaga == 2 and Partida.arquivo == Partida.caminho(2), "o jogo salvo passa a ser o que está em uso")
	Partida.dinheiro = 50
	Partida._guardar()
	_confere(Partida.resumo(2).dinheiro == 50, "o que está em uso se salva sozinho")
	Partida.carregar(3)
	_confere(Partida.vaga == 3 and Partida.dinheiro == 0 and Partida.feitas.is_empty(), "espaço vazio começa a história do zero")
	Partida.carregar(2)
	_confere(Partida.dinheiro == 50 and "rap" in Partida.feitas and Partida.quem == "jojo", "carregar volta para a história daquele jogo")
	Partida.recomecar()
	_confere(Partida.resumo(2).is_empty() and Partida.feitas.is_empty() and Partida.dinheiro == 0, "recomeçar apaga a história do jogo em uso")
	# a tela: mapa, aba de ajustes
	Partida.dinheiro = 77
	Partida.salvar_em(1)
	var t := jogo.tela
	t.abrir_mapa(true)
	t._mapa.trocar_aba(4)
	await _espera(0.2)
	var pag: Control = t._mapa._pagina
	_confere(pag.find_child("salvo_1", true, false) != null and pag.find_child("salvo_%d" % Partida.VAGAS, true, false) != null, "a aba de ajustes mostra os %d jogos salvos" % Partida.VAGAS)
	var b: Button = pag.find_child("salvar_3", true, false)
	b.pressed.emit()
	await _espera(0.2)
	_confere(not Partida.resumo(3).is_empty() and Partida.vaga == 3, "Salvar aqui num espaço vazio grava na hora")
	b = pag.find_child("salvar_1", true, false)
	b.pressed.emit()
	await _espera(0.2)
	b = pag.find_child("salvar_1", true, false)
	_confere(b.text == "Por cima?" and Partida.vaga == 3, "salvar por cima de outra história pede o segundo clique")
	b.pressed.emit()
	await _espera(0.2)
	_confere(Partida.vaga == 1, "o segundo clique salva por cima")
	var rc: Button = pag.find_child("recomecar", true, false)
	rc.pressed.emit()
	await _espera(0.2)
	_confere(not Partida.resumo(1).is_empty(), "recomeçar pede o segundo clique também")
	t.abrir_mapa(false)
	for n in range(1, Partida.VAGAS + 1):
		Partida.apagar(n)
	Partida.salvar = antes[0]
	Partida.arquivo = antes[1]
	Partida.prefixo = antes[2]
	Partida.vaga = antes[3]
	Partida.dinheiro = antes[4]
	Partida.feitas = antes[5]
	Partida.jogadores.assign(antes[6])
	jogo.trocar("danilo")
