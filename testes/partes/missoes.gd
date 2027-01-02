extends ParteRobo
## As nove missões da turma, do começo ao pagamento. "-- missoes 1de4" faz só a primeira quarta parte.

func _init() -> void:
	ordem = 5

func jogar() -> void:
	var fatia := _fatia()
	if fatia[0] == 1:
		_mapa_das_missoes()
	var provas := [_m_procedimento, _m_liga, _m_roda, _m_plantao, _m_forca, _m_conquista, _m_sistema, _m_bom_dia, _m_role]
	for k in provas.size():
		if k % fatia[1] == fatia[0] - 1:
			await provas[k].call()

func _mapa_das_missoes() -> void:
	## Contas que não precisam jogar: começos separados e tempo que dá para cumprir a pé.
	var pt := jogo.cidade.pontos
	var ids := Partida.missoes.keys()
	var juntas := []
	for a in ids.size():
		for b in a:
			if pt[Partida.missoes[ids[a]].inicio].distance_to(pt[Partida.missoes[ids[b]].inicio]) < 9.0:
				juntas.append([ids[a], ids[b]])
	_confere(juntas.is_empty(), "cada missão começa num lugar só dela", juntas)
	_confere(Passos.seta_de(Vector2(0, 1)) == 1 and Passos.seta_de(Vector2(-1, 0)) == 2 and Passos.seta_de(Vector2(0, -1)) == 3 and Passos.seta_de(Vector2(1, 0)) == 4 and Passos.seta_de(Vector2.ZERO) == 0, "as quatro setas da dança")

func _comeca(id: String, hora := 15.0) -> void:
	## Vai até o começo, aperta E e pula a cena.
	if Partida.missao != "":
		Partida.terminar(false)
	var p := jogo.jogador
	if p.carro:
		p.sair()
	p.vestir("danilo")
	p.comando = Comando.new()
	p.vida = 100.0
	Partida.procurado = 0.0
	jogo.ceu.hora = hora
	var o: Vector3 = jogo.cidade.pontos[Partida.missoes[id].inicio]
	_limpar_rua(o, 25.0)
	_por(o)
	await _espera(0.4)
	_confere(jogo.missao_aqui() == id, "o convite de %s aparece" % id, jogo.dica())
	await _usa()
	_confere(Partida.missao == id, "%s começa" % id)
	await _pula_cena(id + "_inicio")

func _acaba(id: String, antes: int) -> void:
	_confere(id in Partida.feitas and Partida.missao == "" and Partida.dinheiro == antes + int(Partida.missoes[id].recompensa), "cumpre %s e recebe" % id, Partida.dinheiro)
	await _pula_cena(id + "_fim")
	_confere(jogo.passos._pecas.is_empty() and jogo.passos._gente.is_empty() and jogo.passos._bichos.is_empty() and jogo.passos.passageiro == null, "%s não deixa nada na rua" % id)

func _recolhe(id: String) -> void:
	## Confere cada item e passa por todos, do mais perto para o mais longe.
	var total: int = Partida.passo_atual().quantos
	_confere(Partida.itens.size() == total and jogo.passos._pecas.size() == total, "%s põe os itens na rua" % id, total)
	for q in Partida.itens:  # de longe o lugar nem está montado, e um vazio passaria
		jogo.cidade.pedacos.garantir(q)
	await _espera(0.1)
	var ruins := Partida.itens.filter(func(q): return not _livre_em(q))
	_confere(ruins.is_empty(), "dá para chegar em cada item de %s" % id, ruins)
	var tempo := Partida.tempo
	var onde := jogo.jogador.global_position
	var anda := 0.0
	var k := 0
	while not Partida.itens.is_empty() and Partida.passo_atual().get("tipo", "") == "coletar" and k < 40:
		k += 1
		var i := 0
		for n in Partida.itens.size():
			if Partida.itens[n].distance_to(onde) < Partida.itens[i].distance_to(onde):
				i = n
		var q: Vector3 = Partida.itens[i]
		anda += absf(q.x - onde.x) + absf(q.z - onde.z)
		onde = q
		if fotos and k <= (8 if id == "conquista" else 2):
			_por(q + Vector3(0, 0, 3.0))
			jogo.jogador.rotation.y = 0.0
			await _espera(0.1)
			await _foto("m_%s_%d" % [id, k], 0.25, -0.2)
		_por(q)
		await _espera(0.15)
	if tempo > 0.0:
		var precisa := anda / 3.7  # a média de quem corre até cansar e anda até recuperar; de carro sobra
		_confere(precisa < tempo, "o tempo de %s dá a pé" % id, "%.0f m, %.0f s de %.0f" % [anda, precisa, tempo])

func _chega(ponto: String) -> void:
	_por(jogo.cidade.pontos[ponto])
	await _espera(0.2)

func _m_procedimento() -> void:
	var d := Partida.dinheiro
	await _comeca("procedimento")
	var p := jogo.jogador
	await _chega("beco")
	_confere(Partida.passo == 1 and Partida.tempo > 100.0, "o relógio não recomeça a cada passo", Partida.tempo)
	p.comando.olhar = 0.0
	await _chega("cruzamento")
	_confere(Partida.passo == 1 and "dois lados" in jogo.tela.objetivo(), "sem olhar, o passo 2 não vale")
	for g in [0.4, 0.8, 0.4, 0.0, -0.4, -0.8]:
		p.comando.olhar = g
		await _espera(0.05)
	_confere(Partida.passo == 2, "olhar para os dois lados vale")
	await _chega("calcada_campo")
	_confere(Partida.passo == 2, "de pé, o passo 3 não vale")
	p.comando.agachar = true
	await _espera(0.2)
	await _foto("m_procedimento", 0.6, -0.1)
	p.comando.agachar = false
	_confere(Partida.passo == 3, "agachado vale")
	await _chega("esquina")
	await _acaba("procedimento", d)
	# de novo, até o tempo acabar
	await _comeca("procedimento")
	Partida.tempo = 0.2
	await _espera(0.5)
	_confere(Partida.missao == "" and Partida.cena == "", "sem tempo, a missão falha")

func _m_liga() -> void:
	var d := Partida.dinheiro
	await _comeca("liga")
	var antes := Partida.itens[0]
	await _espera(1.0)
	_confere(antes.distance_to(Partida.itens[0]) > 0.3, "pernilongo voa em volta")
	await _recolhe("liga")
	await _chega("mata")
	await _acaba("liga", d)

func _danca(certas: int) -> int:
	## Aperta certo nas primeiras e deixa as outras passarem.
	var p := jogo.jogador
	var t := 0.0
	var fez := 0
	while Partida.passo_atual().get("tipo", "") == "dancar" and t < 60.0:
		fez = maxi(fez, Partida.danca.acertos)
		p.comando.mover = Vector2.ZERO
		if fotos and Partida.danca.n == 4 and Partida.danca.seta != 0 and Partida.danca.t < 1.5 and Partida.danca.t > 1.4:
			var d := Partida.danca.duplicate()
			d.t = 1.4
			Partida.danca.t = 60.0  # a foto leva tempo; a seta espera por ela
			Partida.danca.dura = 80.0
			await _foto("m_roda", 0.3, -0.2)
			Partida.danca.merge(d, true)
		if Partida.danca.seta != 0 and Partida.danca.n < certas and Partida.danca.t < Partida.danca.dura - 0.25:
			p.comando.mover = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][Partida.danca.seta - 1]
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return fez

func _m_roda() -> void:
	var d := Partida.dinheiro
	await _comeca("roda_de_break")
	var o := jogo.jogador.global_position
	_confere(jogo.passos._gente.size() == 9, "a roda se forma")
	var fez := await _danca(9)
	_confere(fez == 9, "cada direção certa conta uma vez", fez)
	_confere(Partida.missao == "" and not "roda_de_break" in Partida.feitas, "nove no ritmo não bastam")
	await _comeca("roda_de_break")
	fez = await _danca(14)
	_confere(fez >= 13, "dá para acertar todas", fez)  # a última já fecha o passo
	_confere(jogo.jogador.global_position.distance_to(o) < 1.0, "dançando ninguém sai do lugar")
	await _acaba("roda_de_break", d)

func _m_plantao() -> void:
	var d := Partida.dinheiro
	var pt := jogo.cidade.pontos
	await _comeca("plantao")
	var p := jogo.jogador
	var c := jogo.transito.criar("besouro", pt["pronto_socorro"] + Vector3(0, 0, 5.4), PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.2)
	await _usa()
	_confere(p.carro == c and Partida.passo == 1, "com carro, começa a busca", Partida.passo)
	for k in 3:
		var a: Vector3 = pt["paciente_%d" % (k + 1)]
		_limpar_rua(a, 25.0)
		var lado := Vector3(0, 0, 4.4) if k < 2 else Vector3(-4.4, 0, 0)
		var quem := jogo.passos.passageiro
		_confere(quem != null and _livre_em(a), "o paciente %d espera na calçada" % (k + 1))
		c.global_position = a + lado + Vector3(0, 0.2, 0)
		c.rotation.y = PI / 2 if k < 2 else 0.0
		c.velocity = Vector3.ZERO
		c.reset_physics_interpolation()
		if k == 0:
			await _foto("m_plantao", 0.5, -0.2)
		await _espera(0.6)
		_confere(quem.carro == c and Partida.passo_atual().tipo == "chegar", "o paciente %d entra no carro" % (k + 1))
		if k == 0:  # a pé, sem o paciente, não vale
			await _usa()
			await _espera(0.3)
			await _chega("pronto_socorro")
			_confere(Partida.passo == 2 and "ficou no carro" in jogo.tela.objetivo(), "sem o paciente, o hospital não conta")
			_por(c.global_position + Vector3(0, 0, -1.8))
			await _espera(0.2)
			await _usa()
			_confere(p.carro == c, "volta para o carro")
		_limpar_rua(pt["pronto_socorro"], 25.0)
		c.global_position = pt["pronto_socorro"] + Vector3(0, 0.2, 4.6)
		c.velocity = Vector3.ZERO
		c.reset_physics_interpolation()
		await _espera(0.4)
	await _acaba("plantao", d)
	if p.carro:
		p.sair()

func _m_forca() -> void:
	var d := Partida.dinheiro
	await _comeca("forca_maior", 23.0)
	var p := jogo.jogador
	_por(p.global_position + Vector3(8, 0, 0))  # longe do Alizum, senão a volta já conta
	var fundos := []
	for k in 40:  # nascem em cima do chão, seja qual for a altura dele
		jogo.passos._nascer()
		var novo: Inspetor = jogo.passos._bichos.back()
		var folga: float = novo.global_position.y - jogo.passos._chao(novo.global_position)
		if folga < 0.0 or folga > 0.5:
			fundos.append([novo.global_position, folga])
		jogo.passos._bichos.erase(novo)
		jogo.gente.inspetores.erase(novo)
		novo.free()
	_confere(fundos.is_empty(), "inspetor da missão nasce em cima do chão", fundos)
	var metodo := 0
	var t := 0.0
	while Partida.missao == "forca_maior" and Partida.passo == 0 and t < 60.0:
		p.vida = 100.0
		await _espera(0.1)
		t += 0.1
		var de_pe := jogo.passos.alvos().filter(func(i): return i.na_rua and not i.fora())
		if de_pe.is_empty() or Partida.conta != metodo:
			metodo = maxi(metodo, Partida.conta)
			continue
		var i: Inspetor = de_pe[0]
		if metodo == 0:
			_confere(jogo.tela.marcas().any(func(m): return m[0].distance_to(i.global_position) < 0.1), "radar mostra quem derrubar")
		if metodo == 0:
			await _foto("m_forca", atan2(p.global_position.x - i.global_position.x, p.global_position.z - i.global_position.z), -0.1)
			i.derrubar(4.0, Vector3(3, 0, 0))
		elif metodo == 1:  # atropela
			await _atropela(i)
			_confere(i.fora(), "carro derruba inspetor")
		else:
			i.efeitos.por("banido", 5.0)
		await _espera(0.2)
		metodo += 1
		_confere(Partida.conta == metodo or Partida.passo == 1, "inspetor %d conta uma vez só" % metodo, Partida.conta)
	_confere(Partida.passo == 1, "três derrubados bastam", "%.0f s" % t)
	await _chega("cemiterio")
	await _acaba("forca_maior", d)

func _m_conquista() -> void:
	var d := Partida.dinheiro
	await _comeca("conquista")
	_confere("O mais perto: " in jogo.tela.objetivo(), "o texto diz o bairro do cartucho", jogo.tela.objetivo())
	await _recolhe("conquista")
	await _chega("fliperama")
	await _acaba("conquista", d)

func _m_sistema() -> void:
	var d := Partida.dinheiro
	await _comeca("sistema")
	await _recolhe("sistema")
	await _chega("lan")
	await _acaba("sistema", d)

func _m_bom_dia() -> void:
	var d := Partida.dinheiro
	await _comeca("bom_dia", 9.0)
	_confere(jogo.passos._gente.size() == 5, "cinco pessoas esperam o buquê")
	await _recolhe("bom_dia")
	await _chega("adega")
	await _acaba("bom_dia", d)

func _m_role() -> void:
	var d := Partida.dinheiro
	var pt := jogo.cidade.pontos
	await _comeca("role")
	var p := jogo.jogador
	await _chega("fliperama_rua")
	_confere(Partida.passo == 0 and "quatro" in jogo.tela.objetivo(), "sozinho, o rolê não anda")
	_por(pt["dormitorio"])
	jogo.chamar_turma()
	_limpar_rua(pt["dormitorio"], 25.0)
	var c := jogo.transito.criar("besouro", pt["dormitorio"] + Vector3(0, 0, 5.4), PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.3)
	await _usa()
	await _espera(0.5)
	_confere(p.carro == c and c.passageiros.size() >= 3, "a turma enche o carro", c.passageiros.size())
	for ponto in ["fliperama_rua", "lago_rua", "portao_colegio"]:
		_limpar_rua(pt[ponto], 25.0)
		c.global_position = pt[ponto] + Vector3(0, 0.2, 4.2)
		c.velocity = Vector3.ZERO
		c.reset_physics_interpolation()
		await _espera(0.3)
		if ponto == "lago_rua":
			_confere(jogo.tela._clarao > 0.0 and Partida.passo == 2, "a foto no lago dá um clarão")
	await _acaba("role", d)
	if p.carro:
		p.sair()

func _atropela(i: Inspetor) -> void:
	## Vem de carro por um lado plano e sem túmulo no caminho. Se ele escapar, tenta por outro.
	var mundo := jogo.get_world_3d().direct_space_state
	for vez in 8:  # cercado de túmulo, nenhum lado serve: espera ele andar
		var correu := 0
		for g in 16:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * g * 5 / 16)
			var meio := i.global_position + Vector3(0, 0.8, 0)
			var de := i.global_position - dir * 5.0
			var chao := mundo.intersect_ray(PhysicsRayQueryParameters3D.create(de + Vector3(0, 3, 0), de - Vector3(0, 3, 0), 1))
			if not chao or absf(chao.position.y - i.global_position.y) > 0.5 or mundo.intersect_ray(PhysicsRayQueryParameters3D.create(meio, meio - dir * 7.5, 1)):
				continue
			_limpar_rua(i.global_position, 12.0)
			var c := jogo.transito.criar("besouro", chao.position + Vector3(0, 0.2, 0), atan2(-dir.x, -dir.z))
			jogo.transito.largar(c)
			correu += 1
			for n in 60:
				c.velocity = dir * 9.0
				c.velocidade = 9.0
				await _espera(1.0 / 60.0)
				if i.fora():
					break
			c.queue_free()
			if i.fora():
				return
		print("    atropelar, vez %d: %d lados livres, inspetor em %s, estado %d" % [vez + 1, correu, i.global_position, i.estado])
		jogo.jogador.vida = 100.0
		await _espera(1.5)
