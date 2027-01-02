extends ParteRobo
## A turma ajuda quando um inspetor vem para cima, cada um do seu jeito.

func _init() -> void:
	ordem = 46

func _inspetor(onde: Vector3) -> Inspetor:
	var i := Inspetor.new()
	i.na_rua = true
	jogo.add_child(i)
	i.global_position = onde
	i.reset_physics_interpolation()
	i.rotation.y = PI  # de frente para quem joga
	i.estado = Inspetor.Estado.PERSEGUE
	i.presa = jogo.jogador
	i.visible = true
	i.collision_layer = 4
	return i

func _so(id: String, onde: Vector3) -> Personagem:
	## Deixa um só da turma, com esta pessoa, ao lado de quem joga.
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	jogo.chamar_turma()
	for a in jogo.turma.slice(1):
		a.free()  # já, e não no fim do quadro: senão ainda ajudam uma vez
	jogo.turma.resize(1)
	var a: Personagem = jogo.turma[0]
	if a.id != id:
		a.vestir(id)
	a.global_position = onde + Vector3(1.5, 0.2, 0)
	a.reset_physics_interpolation()
	return a

func jogar() -> void:
	var j := jogo.jogador
	var casa := jogo.cidade.nasce + Vector3(0, 0.1, 1.5)
	jogo.ceu.hora = 12.0
	if j.id != "enzo":
		jogo.trocar("enzo")
	var sem := Jogo.TURMA.filter(func(i): return not Partida.personagens[i].has("briga"))
	_confere(sem.is_empty(), "cada um da turma tem o seu jeito de brigar", sem)
	_por(casa)
	await _espera(0.5)
	for id: String in ["danilo", "davi", "dias", "negueba", "mauro", "souza", "alizum"]:
		var b: Dictionary = Partida.personagens[id].briga
		j.vida = 100.0
		_por(casa)
		var a := _so(id, j.global_position)
		var i := _inspetor(j.global_position + Vector3(0, 0, -4.5))
		var fez := [false]
		a.ajudou.connect(func(_q, _o): fez[0] = true)
		var levou := false
		for k in 480:
			j.vida = 100.0
			a.vida = 100.0
			await _espera(1.0 / 60.0)
			levou = levou or i._aguenta < 5 or i.fora()
			if b.has("feitico") and fez[0] and i.efeitos.tem(b.feitico) or not b.has("feitico") and levou:
				break
		if b.has("feitico"):
			_confere(fez[0] and i.efeitos.tem(b.feitico), "%s ajuda do seu jeito" % id, b.feitico)
			if not b.get("soco", true):
				_confere(not levou, "%s não bate em ninguém" % id)
		else:
			_confere(levou, "%s parte para o soco" % id, [i._aguenta, i.estado, i.global_position - j.global_position, a.global_position - j.global_position, a.acao])
		i.queue_free()
		await _espera(0.1)
	_por(casa)
	var passa := Node3D.new()  # alguém que passava, bem na frente do amigo
	passa.add_to_group("pedestres")
	jogo.add_child(passa)
	var soca := _so("danilo", j.global_position)
	passa.global_position = soca.global_position - soca.global_basis.z * 0.8
	_confere(soca._alvo_do_soco(2.4, 0.0) == null, "quem ajuda não acerta quem passa na rua")
	j.global_position = soca.global_position
	j.rotation = soca.rotation
	_confere(j._alvo_do_soco(2.4, 0.0) == passa, "quem joga acerta quem quiser")
	passa.free()
	_por(casa)
	var a := _so("jojo", j.global_position)
	var i := _inspetor(j.global_position + Vector3(0, 0, -5.5))
	j.vida = 30.0
	await _espera(0.1)
	_confere(j.vida >= 60.0, "o Jojo cura quem está mal no meio da briga", j.vida)
	i.queue_free()
	a = _so("danilo", j.global_position)
	j.vida = 100.0
	j.comando.agachar = true
	i = _inspetor(j.global_position + Vector3(0, 0, -5.0))
	await _espera(0.05)
	_confere(a._quem_ameaca() == null, "com você agachado, a turma não puxa briga")
	j.comando.agachar = false
	i.estado = Inspetor.Estado.PATRULHA
	_confere(a._quem_ameaca() == null, "inspetor que não viu ninguém fica em paz")
	i.queue_free()
	a.vida = 0.0
	await _espera(3.0)
	_confere(a.vida == 0.0, "o amigo caído fica um tempo no chão")
	await _espera(Personagem.LEVANTA)
	_confere(a.vida >= 50.0, "depois se remonta sozinho", a.vida)
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
