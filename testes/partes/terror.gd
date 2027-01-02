extends ParteRobo
## A história de terror: quatro missões em ordem, do hospital velho ao palanque, e o Souza de volta no fim.

const HISTORIA := ["hospital_velho", "estacao_velha", "cripta", "palanque"]

func _init() -> void:
	ordem = 6

func jogar() -> void:
	Partida.feitas.clear()
	var p := jogo.jogador
	p.vestir("danilo")
	jogo.ceu.hora = 22.5
	await _em_ordem()
	_souza_preso()
	Partida.feitas.append("primeira_noite")
	for k in HISTORIA.size():
		var id: String = HISTORIA[k]
		_confere(Jogo.aberta(id), "%s abre depois de %s" % [id, Partida.missoes[id].depois])
		if k + 1 < HISTORIA.size():
			_confere(not Jogo.aberta(HISTORIA[k + 1]), "%s espera %s" % [HISTORIA[k + 1], id])
		await call("_" + id)
	_souza_solto()

func _em_ordem() -> void:
	## Sem nada feito, o convite, a marca e o radar da história não aparecem.
	var pt := jogo.cidade.pontos
	_por(pt["hospital_velho_frente"])
	await _espera(0.3)
	_confere(jogo.missao_aqui() == "", "o hospital velho não convida antes da primeira noite", jogo.missao_aqui())
	_confere(not jogo._marcas["hospital_velho"].visible, "sem marca da história fechada no chão")
	_confere(not jogo.tela.marcas().any(func(m): return m[0] == pt["hospital_velho_frente"]), "radar não mostra a história fechada")
	_confere(Paginas.estado("estacao_velha").begins_with("Depois de"), "a lista diz depois de qual", Paginas.estado("estacao_velha"))

func _souza_preso() -> void:
	_confere(Jogo.liberado("souza"), "o Souza joga desde o começo")
	jogo.trocar("souza")
	_confere(jogo.jogador.id == "souza", "e dá para trocar para ele")
	jogo.trocar("danilo")
	Partida.personagens.souza.sumido = true  # o sumiço continua guardado para quando o jogo estiver completo
	_confere(not Jogo.liberado("souza") and Jogo.liberado("kevin"), "ligado nos dados, o Souza começa sumido")
	var e := InputEventKey.new()
	e.keycode = KEY_0
	e.pressed = true
	jogo._unhandled_input(e)  # 0 é o Souza
	_confere(jogo.jogador.id != "souza", "a tecla do Souza não troca para ele")
	var veio := 0
	for k in 12:
		for a in jogo.turma:
			a.queue_free()
		jogo.turma.clear()
		jogo.chamar_turma()
		veio += int(jogo.turma.any(func(a): return a.id == "souza"))
	_confere(veio == 0, "o Souza não vem quando chama a turma", "%d de 12" % veio)

func _souza_solto() -> void:
	_confere(Jogo.liberado("souza"), "o Souza volta depois do palanque")
	var veio := 0
	for k in 12:  # a turma vem sorteada: em doze chamadas ele aparece
		for a in jogo.turma:
			a.queue_free()
		jogo.turma.clear()
		jogo.chamar_turma()
		veio += int(jogo.turma.any(func(a): return a.id == "souza"))
	_confere(veio > 0, "o Souza vem com a turma", "%d de 12" % veio)
	Partida.personagens.souza.sumido = false
	jogo.trocar("danilo")

func _comeca(id: String) -> int:
	var p := jogo.jogador
	if p.carro:
		p.sair()
	p.comando = Comando.new()
	p.vida = 100.0
	Partida.procurado = 0.0
	jogo.ceu.hora = 22.5
	var o: Vector3 = jogo.cidade.pontos[Partida.missoes[id].inicio]
	_limpar_rua(o, 25.0)
	_por(o)
	await _espera(0.5)
	_confere(jogo.missao_aqui() == id, "o convite de %s aparece" % id, jogo.dica())
	var d := Partida.dinheiro
	await _usa()
	_confere(Partida.missao == id, "%s começa" % id)
	await _pula_cena(id + "_inicio")
	return d

func _usa_em(ponto: String) -> void:
	var p := jogo.jogador
	p.vida = 100000.0  # o inspetor de dentro pode achar o robô; aqui a conta é da história
	_por(jogo.cidade.pontos[ponto])
	await _espera(0.4)
	var antes := Partida.passo
	_confere(jogo.dica().begins_with("E  "), "dica de usar em %s" % ponto, jogo.dica())
	await _usa()
	await _espera(0.2)
	_confere(Partida.passo == antes + 1 or Partida.missao == "", "usar %s conta" % ponto, "passo %d" % Partida.passo)

func _alucina(lugar: String) -> void:
	## Lá dentro, a cabeça prega peça: a tela entorta, o coração bate e um inspetor aparece e some.
	var ps := jogo.passos
	var n := ps.alucinou
	_confere(jogo.interiores.lugar_em(jogo.jogador.global_position) == lugar, "o robô está dentro de " + lugar, jogo.interiores.lugar_em(jogo.jogador.global_position))
	ps._delirio = 0.0
	await _espera(0.2)
	_confere(ps.alucinou == n + 1 and jogo.tela.delirio > 0.5, "alucina dentro de " + lugar, "%d, %.1f" % [ps.alucinou, jogo.tela.delirio])
	var v := ps.vulto
	if v:
		_confere(v.find_children("*", "CollisionObject3D", true, false).is_empty(), "o vulto de %s não tem corpo" % lugar)
	await _espera(1.6)
	_confere(ps.vulto == null, "o vulto de %s some" % lugar)
	_confere(jogo.jogador.vida > 0.0, "alucinação não machuca")

func _acaba(id: String, antes: int, fim: String) -> void:
	var p := jogo.jogador
	p.vida = 100.0
	_por(jogo.cidade.pontos[fim])
	await _espera(0.5)
	_confere(id in Partida.feitas and Partida.missao == "" and Partida.dinheiro == antes + int(Partida.missoes[id].recompensa), "cumpre %s e recebe" % id, "%d, passo %d" % [Partida.dinheiro, Partida.passo])
	await _pula_cena(id + "_fim")
	_confere(jogo.passos._pecas.is_empty() and jogo.passos.vulto == null, "%s não deixa nada para trás" % id)

func _hospital_velho() -> void:
	var d := await _comeca("hospital_velho")
	jogo.interiores.garantir("hospital_velho")
	await _usa_em("pista_hospital_2")
	await _alucina("hospital_velho")
	await _usa_em("pista_hospital")
	await _acaba("hospital_velho", d, "hospital_velho_frente")

func _estacao_velha() -> void:
	var d := await _comeca("estacao_velha")
	jogo.interiores.garantir("estacao_velha")
	await _usa_em("pista_estacao_2")
	await _alucina("estacao_velha")
	await _usa_em("pista_estacao")
	await _acaba("estacao_velha", d, "estacao_velha_frente")

func _cripta() -> void:
	var d := await _comeca("cripta")
	jogo.interiores.garantir("cripta")
	await _usa_em("pista_cemiterio")
	await _alucina("cripta")
	Partida.aconteceu("usar", "pista_cemiterio")  # já contou: isto não pode contar de novo
	_confere(Partida.passo == 1, "a mesma pista não conta duas vezes", Partida.passo)
	await _acaba("cripta", d, "cripta_frente")

func _palanque() -> void:
	var d := await _comeca("palanque")
	var p := jogo.jogador
	var t := 0.0
	var derrubou := 0
	while Partida.missao == "palanque" and Partida.passo == 0 and t < 40.0:
		p.vida = 100.0
		await _espera(0.2)
		t += 0.2
		var de_pe := jogo.passos.alvos().filter(func(i): return i.na_rua and not i.fora())
		if not de_pe.is_empty() and Partida.conta == derrubou:
			(de_pe[0] as Inspetor).derrubar(4.0, Vector3(3, 0, 0))
			derrubou += 1
	_confere(Partida.passo == 1, "três inspetores derrubados abrem o palanque", "%d em %.0f s" % [derrubou, t])
	jogo.ceu.hora = 22.5
	var n := jogo.passos.alucinou
	await _espera(0.3)
	_confere(jogo.passos.alucinou == n, "na rua não alucina")
	await _usa_em("microfone")
	await _acaba("palanque", d, "palanque_frente")
