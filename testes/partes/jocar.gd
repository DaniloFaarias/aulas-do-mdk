extends ParteRobo
## O Jocar: a garagem trancada que o código abre, o canhão de band-aid, os espinhos, o turbo e a chapa.

func _init() -> void:
	ordem = 45

func _carro(tipo: String, p: Vector3, giro := 0.0) -> Carro:
	var c := jogo.transito.criar(tipo, p, giro)
	return c

func jogar() -> void:
	if not _nova():
		return
	var j := jogo.jogador
	var g := jogo.garagem_jojo
	Partida.codigos.clear()
	jogo.ceu.hora = 14.0
	Partida.procurado = 0.0
	_por(g.to_global(Vector3(0, 0.3, 9.0)))
	jogo.local.virar_para(g.rotation.y)
	await _espera(1.5)
	_confere(g.k == 0.0 and not is_instance_valid(g.carro), "sem o código, a garagem fica trancada e vazia")
	var t: Node3D = get_tree().get_nodes_in_group("usaveis").filter(func(u): return u is GaragemJojo.Teclado)[0]
	_confere(t.dica(j) != "", "o teclado do lado conta que existe um código")
	await _foto("jocar_garagem_fechada", g.rotation.y, -0.1)
	_confere(not "jocar" in get_tree().get_nodes_in_group("carros").map(func(c): return c.tipo), "não existe Jocar no trânsito")
	_por(g.to_global(Vector3(0, 0.3, 30.0)))
	jogo.codigos.tentar("ACELERAJOJO")
	await _espera(1.0)
	_confere("jocar" in Partida.codigos and is_instance_valid(g.carro) and g.carro.jocar != null, "o código libera, e o Jocar está lá dentro")
	_por(g.to_global(Vector3(0, 0.3, 9.0)))
	await _espera(2.0)
	_confere(g.k == 1.0, "a porta sobe para quem chega", g.k)
	await _foto("jocar_garagem_aberta", g.rotation.y, -0.1)
	var c: Carro = g.carro
	if not c:
		return
	# entrar e sair dirigindo
	_por(c.global_position - c.global_basis.x * 1.9)
	await _espera(0.3)
	await _usa()
	await _espera(0.3)
	_confere(j.carro == c, "dá para entrar nele na garagem")
	if j.carro != c:
		j.entrar(c)
	j.comando.mover = Vector2(0, 1)
	await _espera(1.6)
	j.comando.mover = Vector2.ZERO
	_confere(c.global_position.distance_to(g.global_position) > 8.0 and not c.capotado, "e sair pela porta", "%.1f m" % c.global_position.distance_to(g.global_position))
	await _aberto(c, j)

func _aberto(c: Carro, j: Personagem) -> void:
	## As provas do equipamento na pista do aeroclube, que é reta e vazia.
	var p: Vector3 = jogo.cidade.pontos["portao_colegio"]
	var r := jogo.cidade.ruas
	var melhor := 0
	for i in r.trechos.size():  # o trecho mais comprido de avenida, para ter espaço
		if r.trechos[i].comp > r.trechos[melhor].comp and not r.trechos[i].ponte:
			melhor = i
	var s := [melhor, 1]
	var d: float = r.trechos[melhor].comp * 0.4
	p = r.ponto(s, d, 2.0)
	var v := r.direcao(s, d)
	jogo.cidade.pedacos.garantir(p, 80.0)
	c.global_position = p + Vector3(0, 0.5, 0)
	c.rotation = Vector3(0, atan2(-v.x, -v.z), 0)
	c.velocidade = 0.0
	c.reset_physics_interpolation()
	await _espera(1.0)
	_limpar_rua(c.global_position, 120.0)  # poupa o carro de quem joga
	jogo.local.virar_para(c.rotation.y + 2.5, -0.2)
	await _foto("jocar_frente", c.rotation.y + 2.5, -0.16)
	await _foto("jocar_tras", c.rotation.y - 0.6, -0.2)
	jogo.ceu.hora = 22.5
	await _espera(0.5)
	await _foto("jocar_noite", c.rotation.y + 2.3, -0.16)
	jogo.ceu.hora = 14.0
	# ladeira forte: parado, qualquer carro tem de conseguir sair subindo
	var sobe := _carro("hatch", r.ponto(s, d + 30.0, 2.0) + Vector3(0, 0.4, 0), c.rotation.y)
	sobe.ligado = true
	await _espera(1.0)
	sobe.comando.mover = Vector2(0, 1)
	await _espera(1.5)
	_confere(sobe.velocidade > 4.0 and absf(sobe.rotation.x) > 0.2, "parado na ladeira, o carro sai subindo", "%.1f m/s, rampa de %.0f°" % [sobe.velocidade, rad_to_deg(sobe.rotation.x)])
	sobe.free()
	# canhão
	var alvo := _carro("seda", r.ponto(s, d + 15.0, 2.0) + Vector3(0, 0.4, 0), c.rotation.y)
	alvo.ligado = true
	await _espera(0.6)
	j.comando.alvo = alvo.global_position + Vector3(0, 0.9, 0)
	await _espera(0.3)
	alvo.velocidade = 8.0
	j.comando.alvo = r.ponto(s, d + 17.0, 2.0) + Vector3(0, 0.9, 0)  # um pouco à frente, na altura da ladeira
	j.comando.atirar = true
	await _espera(0.1)
	j.comando.atirar = false
	_confere(c.jocar.tiros == 1 and c.jocar.espera > 1.0, "o canhão atira e recarrega", c.jocar.tiros)
	await _foto("jocar_tiro", c.rotation.y, -0.12)
	await _espera(1.2)
	_confere(alvo.preso_t > 3.0 and absf(alvo.velocidade) < 0.5, "o band-aid gigante trava o carro", "%.1f s, %.1f m/s" % [alvo.preso_t, alvo.velocidade])
	_confere(alvo.find_children("*", "CurativoGigante", true, false).size() == 1 or alvo._casco.get_children().any(func(n): return n is CurativoGigante), "e fica colado nele")
	_por_camera(alvo)
	await _foto("jocar_bandaid")
	jogo.local.set_process(true)
	await _espera(CurativoGigante.TRAVA + 0.5)
	alvo.comando.mover = Vector2(0, 1)
	await _espera(1.0)
	_confere(alvo.preso_t <= 0.0 and alvo.velocidade > 1.0 and not alvo._casco.get_children().any(func(n): return n is CurativoGigante), "depois solta e o carro anda de novo", "%.1f m/s, %s, ligado %s, pedal %s, %s" % [alvo.velocidade, alvo.preso_t, alvo.ligado, alvo.ultimo_comando().mover, _esbarra(alvo)])
	alvo.queue_free()
	# turbo: sem nitro comprado, do tanque
	Partida.nitro = 0
	c.velocidade = 5.0
	c.jocar.oxigenio = 1.0
	j.comando.mover = Vector2(0, 1)
	j.comando.nitro = true
	await _espera(0.2)
	_confere(c.nitro_t > 1.0 and c.jocar.oxigenio < 0.1, "o turbo usa o tanque de oxigênio, não o nitro da turma", "%.1f s" % c.nitro_t)
	await _foto("jocar_turbo", c.rotation.y, -0.15)
	await _espera(1.3)
	_confere(c.velocidade > 20.0, "e empurra de verdade", "%.1f m/s" % c.velocidade)
	j.comando.nitro = true
	await _espera(0.3)
	_confere(c.nitro_t <= 0.0, "tanque vazio não dá turbo")
	j.comando.nitro = false
	# espinhos: outro carro encosta do lado
	c.velocidade = 10.0
	j.comando.mover = Vector2(0, 0.2)
	var lado := _carro("hatch", c.global_position + c.global_basis.x * (1.0 + 0.83 + 0.35), c.rotation.y)
	lado.ligado = true
	lado.velocidade = 10.0
	var saltou := 0.0
	for i in 60:
		await get_tree().physics_frame
		saltou = maxf(saltou, c.jocar.espinhos)
	_confere(saltou > 0.9, "outro carro do lado: os espinhos saltam", saltou)
	_confere(not lado.get_meta("furados", []).is_empty(), "e furam o pneu dele", lado.get_meta("furados", []))
	lado.queue_free()
	_limpar_rua(c.global_position, 60.0)
	await _espera(0.8)
	_confere(c.jocar.espinhos < 0.1, "sozinho, recolhem")
	# chapa
	j.vida = 100.0
	var antes := c.estrago
	c._estragar(Vector3(12, 0, 0), c.global_position + Vector3(1, 0.5, 0))
	_confere(c.estrago - antes < 4.0, "a blindagem segura a batida", "%.1f de 12" % (c.estrago - antes))
	j.comando.mover = Vector2.ZERO
	j.comando.alvo = Vector3.INF
	c.velocidade = 0.0
	await _espera(0.2)
	j.sair()
	# largado longe, volta para a garagem
	var g := jogo.garagem_jojo
	_por(g.to_global(Vector3(0, 0.3, 30.0)))
	c.global_position = Vector3(c.global_position.x, c.global_position.y, c.global_position.z)
	await _espera(2.0)
	_confere(is_instance_valid(g.carro) and g.carro.global_position.distance_to(g.global_position) < 5.0, "largado longe, o Jojo manda buscar")
	if is_instance_valid(g.carro):
		g.carro.queue_free()
	Partida.codigos.clear()

func _por_camera(a: Node3D) -> void:
	jogo.local.set_process(false)
	var cam := jogo.local.camera
	cam.global_position = a.global_position + a.global_basis.x * 4.0 + Vector3(0, 2.6, 0) - a.global_basis.z * 3.5
	cam.look_at(a.global_position + Vector3(0, 0.8, 0))
