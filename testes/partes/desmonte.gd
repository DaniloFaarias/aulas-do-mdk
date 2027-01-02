extends ParteRobo
## Quem cai sem vida se desmonta em peças que quicam, e se remonta ao voltar: no hospital ou ali mesmo.

func _init() -> void:
	ordem = 43

func _inteiro(p: Personagem) -> bool:
	return p._visual.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.layers != 0)

func _sumido(p: Personagem) -> bool:
	return p._visual.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.layers == 0)

func jogar() -> void:
	var j := jogo.jogador
	jogo.ceu.hora = 11.0
	Partida.procurado = 0.0
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	await _espera(1.0)
	for nome in ["quica", "encaixa", "desmonta"]:
		var s := Desmonte.amostras(nome)
		_confere(SonsFeitos.rms(s) > 0.03 and absf(s[s.size() - 1]) < 0.02, "som de peça: " + nome, "%.3f" % SonsFeitos.rms(s))
	var onde := j.global_position
	await _foto("desmonte_0", 0.0, -0.25)
	j.levar_dano(500.0)
	await _espera(0.2)
	var d := j.desmonte
	_confere(d != null and d.pecas.size() == 10 and _sumido(j), "caiu sem vida: o boneco vira dez peças", d.pecas.size() if d else 0)
	if not d:
		return
	await _foto("desmonte_1", 0.0, -0.25)
	await _espera(0.5)
	await _foto("desmonte_2", 0.0, -0.35)
	await _espera(2.0)
	await _foto("desmonte_3", 0.0, -0.45)
	var espalhou := 0.0
	var fundo := INF
	for p in d.pecas:
		espalhou = maxf(espalhou, _reto(p.no.global_position, onde))
		fundo = minf(fundo, p.no.global_position.y - onde.y)
	_confere(espalhou > 0.6 and espalhou < 7.0 and fundo > -0.3, "as peças se espalham e ficam no chão", "%.1f m, a mais baixa em %.2f" % [espalhou, fundo])
	# o jogo o leva para o hospital e as peças vão junto
	var t := 0.0
	while j.vida <= 0.0 and t < 8.0:
		await _espera(0.1)
		t += 0.1
	await _espera(0.2)
	_confere(d.voltando and d.pecas.all(func(p): return p.no.global_position.distance_to(j.global_position) < 2.5), "acordou no hospital com as peças em volta")
	await _espera(0.45)
	await _foto("desmonte_4", j.rotation.y + PI, -0.35)
	await _espera(0.4)
	await _foto("desmonte_5", j.rotation.y + PI, -0.35)
	await _espera(1.2)
	_confere(not is_instance_valid(j.desmonte) and _inteiro(j), "remontou inteiro")
	await _foto("desmonte_6", j.rotation.y + PI, -0.25)
	# curado onde caiu, caindo de novo no meio da volta, e trocando de boneco no meio
	jogo.chamar_turma()
	var a: Personagem = jogo.turma[0]
	a.global_position = j.global_position + Vector3(1.2, 0.1, 0)
	a.reset_physics_interpolation()
	a.levar_dano(500.0)
	await _espera(0.8)
	_confere(is_instance_valid(a.desmonte), "amigo também desmonta")
	a.vida = 100.0
	await _espera(0.6)
	a.vida = 0.0
	await _espera(0.3)
	_confere(is_instance_valid(a.desmonte) and not a.desmonte.voltando and _sumido(a) and a.find_children("*", "Desmonte", false, false).size() <= 1, "caiu no meio da volta: desmonta outra vez")
	a.vida = 100.0
	await _espera(2.5)
	_confere(not is_instance_valid(a.desmonte) and _inteiro(a), "curado, remonta ali mesmo")
	a.remoto = true  # o boneco de quem joga noutro computador: a Rede só escreve a vida
	a.vida = 0.0
	await _espera(0.3)
	_confere(is_instance_valid(a.desmonte) and _sumido(a), "o boneco remoto também desmonta")
	a.remoto = false
	a.vestir("mauro")
	a.vida = 100.0
	await _espera(0.1)
	_confere(_inteiro(a) and not is_instance_valid(a.desmonte), "trocou de boneco desmontado: o novo vem inteiro")
	jogo.chamar_turma()
