extends ParteRobo
## O que voa: o helicóptero sai do heliponto, sobe, anda, desce e pousa inteiro; o teco-teco corre na pista,
## decola e volta ao chão; a mochila a jato liga, sobe, gasta combustível e enche de novo no chão.
## Também confere as teclas e os gatilhos de voar e a aeronave de quem está noutro computador.

func _init() -> void:
	ordem = 8

func jogar() -> void:
	var v: Voo = jogo.voo
	_confere(v != null, "a região tem o que voa")
	if v == null:
		return
	var helis := v.aeronaves.filter(func(a): return is_instance_valid(a) and a.heli())
	var avioes := v.aeronaves.filter(func(a): return is_instance_valid(a) and not a.heli())
	_confere(not helis.is_empty() and not avioes.is_empty(), "tem helicóptero e avião", "%d e %d" % [helis.size(), avioes.size()])
	var m := jogo.tela.marcas().filter(func(x): return x[5] == "q" and x[1] == Tela.LEGENDA[13][2])
	_confere(m.size() == 3 and m.any(func(x): return x[4] == "J" and x[0] == jogo.voo.mochila.global_position) and m.any(func(x): return x[4] == "H") and m.any(func(x): return x[4] == "P"), "o mapa mostra o heliponto, a pista e a mochila a jato", m.size())
	_confere(not get_tree().get_nodes_in_group("carros").any(func(c): return c is Aeronave), "o trânsito não conhece as aeronaves")
	if not helis.is_empty():
		await _heli(helis[0])
	if not avioes.is_empty():
		await _aviao(avioes[0])
	await _mochila(v)
	await _remoto()
	await _volta(v)

func _sair_do_carro() -> void:
	var p := jogo.jogador
	if p.carro:
		p.sair()
		await _espera(0.2)
	p.vida = 100.0
	p.comando.mover = Vector2.ZERO
	p.comando.subir = 0.0

func _perto_de(a: Aeronave) -> void:
	jogo.cidade.pedacos.garantir(a.global_position, 80.0)
	var lado: Vector3 = a.global_basis.x * (float(a.dados.W) / 2 + 1.6 if a.heli() else 2.0)
	var q: Vector3 = a.global_position + lado + (Vector3(0, 0, 0) if a.heli() else -a.global_basis.z * 1.5)
	q.y = maxf(jogo.cidade.chao(q.x, q.z), a.global_position.y) + 0.3
	_por(q)
	await _espera(0.8)

# ---------- helicóptero ----------

func _heli(a: Aeronave) -> void:
	var p := jogo.jogador
	await _sair_do_carro()
	await _perto_de(a)
	var caixa := PhysicsShapeQueryParameters3D.new()
	caixa.shape = BoxShape3D.new()
	caixa.shape.size = Vector3(12, 3.5, 12)
	caixa.collision_mask = 1
	caixa.transform.origin = jogo.voo.heliponto + Vector3(0, 2.2, 0)
	var em_cima := jogo.get_world_3d().direct_space_state.intersect_shape(caixa, 4)
	_confere(em_cima.is_empty(), "nada de cenário em cima do heliponto", em_cima.map(func(h): return h.collider.name))
	_confere(absf(a.global_position.y - jogo.voo.heliponto.y) < 0.5, "o helicóptero fica no heliponto", "%.2f m" % (a.global_position.y - jogo.voo.heliponto.y))
	if fotos:
		await _foto("voo_heliponto", a.rotation.y + PI * 0.8, -0.2)
	await _usa()
	await _espera(0.3)
	_confere(p.carro == a, "E entra no helicóptero", jogo.dica())
	if p.carro != a:
		return
	await _teclas(a)
	var c := p.comando
	var y0 := a.global_position.y
	c.subir = 1.0
	var t := 0.0
	while a.altura < 45.0 and t < 14.0:
		await _espera(0.1)
		t += 0.1
	_confere(a.altura > 20.0, "o helicóptero sobe acima de 20 m", "%.1f m do chão em %.1f s" % [a.altura, t])
	_confere(a.rotor > 0.95 and a._som.playing, "o rotor gira e faz barulho", "rotor %.2f" % a.rotor)
	c.subir = 0.0
	await _espera(1.0)
	_confere(absf(a.vel.y) < 1.0, "solto, ele fica parado no ar", "%.2f m/s" % a.vel.y)
	var de := a.global_position
	c.mover = Vector2(0, 1)
	await _espera(4.0)
	if fotos:
		await _foto("voo_heli_andando", a.rotation.y + PI, -0.25)
	var andou := Vector2(a.global_position.x - de.x, a.global_position.z - de.z).length()
	_confere(andou > 40.0 and a.plano().length() > 15.0, "inclinando para a frente ele anda", "%.0f m, %.1f m/s" % [andou, a.plano().length()])
	_confere(a._casco.rotation.x < -0.1, "o bico abaixa quando ele acelera", "%.2f" % a._casco.rotation.x)
	var giro := a.rotation.y
	c.mover = Vector2(1, 0)
	await _espera(1.5)
	_confere(angle_difference(giro, a.rotation.y) < -0.5, "D gira o helicóptero para a direita", "%.2f" % angle_difference(giro, a.rotation.y))
	c.mover = Vector2.ZERO
	await _espera(3.0)
	c.subir = -1.0
	t = 0.0
	while not a.no_chao and t < 25.0:
		jogo.cidade.pedacos.garantir(a.global_position, 40.0)
		await _espera(0.1)
		t += 0.1
	c.subir = 0.0
	await _espera(0.5)
	_confere(a.no_chao and not a.destruido and a.pousos >= 1, "desce e pousa inteiro", "no chão %s, quebrado %s, %.1f s, vida %.0f" % [a.no_chao, a.destruido, t, p.vida])
	_confere(p.vida > 90.0, "quem pilota pousa sem se machucar", p.vida)
	await _espera(1.0)
	await _usa()
	await _espera(0.3)
	_confere(p.carro == null, "E sai do helicóptero")
	_confere(p.global_position.distance_to(a.global_position) < 6.0 and p.global_position.y > a.global_position.y - 1.0, "e desce do lado dele", p.global_position - a.global_position)

func _teclas(a: Aeronave) -> void:
	## As teclas de voar de verdade, pela fila de entrada: Espaço sobe, Ctrl desce, gatilhos também.
	var l := jogo.local
	var c := jogo.jogador.comando
	l.set_physics_process(true)
	var lista := [[KEY_SPACE, 1.0, "Espaço sobe"], [KEY_CTRL, -1.0, "Ctrl desce"]]
	for k in lista:
		var e := InputEventKey.new()
		e.physical_keycode = k[0]
		e.pressed = true
		Input.parse_input_event(e)
		await _espera(0.1)
		_confere(absf(c.subir - k[1]) < 0.01, "no helicóptero, " + k[2], c.subir)
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		await _espera(0.1)
	for k in [[JOY_AXIS_TRIGGER_RIGHT, 1.0, "gatilho direito sobe"], [JOY_AXIS_TRIGGER_LEFT, -1.0, "gatilho esquerdo desce"]]:
		var e := InputEventJoypadMotion.new()
		e.axis = k[0]
		e.axis_value = 1.0
		Input.parse_input_event(e)
		await _espera(0.1)
		_confere(absf(c.subir - k[1]) < 0.05 and absf(c.mover.y) < 0.05, "no helicóptero, " + k[2] + " (sem mexer na inclinação)", "%.2f %.2f" % [c.subir, c.mover.y])
		e = e.duplicate()
		e.axis_value = 0.0
		Input.parse_input_event(e)
		await _espera(0.1)
	l.set_physics_process(false)
	l._alt = INF  # parada, a câmera não acompanharia a subida
	c.mover = Vector2.ZERO
	c.subir = 0.0
	_confere(a.altura < 2.0, "as teclas não tiraram o helicóptero do chão à toa", a.altura)

# ---------- avião ----------

func _aviao(a: Aeronave) -> void:
	var p := jogo.jogador
	await _sair_do_carro()
	await _perto_de(a)
	var tufos := 0
	for g: MultiMeshInstance3D in get_tree().get_nodes_in_group("gramado"):
		var mm := g.multimesh
		for i in mm.instance_count:
			var o := g.global_transform * mm.get_instance_transform(i).origin
			if jogo.cidade.sem_mato(o.x, o.z):
				tufos += 1
	_confere(jogo.cidade.sem_mato(a.global_position.x, a.global_position.z) and tufos == 0, "a pista não tem capim", "%d tufos" % tufos)
	if fotos:
		await _foto("voo_pista", a.rotation.y + PI * 0.75, -0.15)
	await _usa()
	await _espera(0.3)
	_confere(p.carro == a, "E entra no avião", jogo.dica())
	if p.carro != a:
		return
	var c := p.comando
	var decola: float = a.dados.decola
	var de := a.global_position
	c.subir = 1.0
	var t := 0.0
	while a.speed_ar() < decola * 0.95 and t < 14.0:
		jogo.cidade.pedacos.garantir(a.global_position, 60.0)
		await _espera(0.1)
		t += 0.1
	var correu := Vector2(a.global_position.x - de.x, a.global_position.z - de.z).length()
	_confere(a.speed_ar() >= decola * 0.95 and a.no_chao, "acelera na pista", "%.1f m/s em %.1f s e %.0f m" % [a.speed_ar(), t, correu])
	var pista: float = (jogo.voo.pista_ate - jogo.voo.pista_de).length()
	var alto := 0.0
	c.mover.y = -1.0  # puxa o manche
	t = 0.0
	while t < 12.0 and alto < 18.0:
		jogo.cidade.pedacos.garantir(a.global_position, 60.0)
		await _espera(0.1)
		t += 0.1
		alto = maxf(alto, a.altura)
		if a.arfa > 0.3:
			c.mover.y = 0.0
		elif a.arfa < 0.18:
			c.mover.y = -1.0
	var saiu := Vector2(a.global_position.x - de.x, a.global_position.z - de.z).length()
	_confere(alto > 15.0 and not a.destruido, "decola e passa de 15 m", "%.1f m, %.0f m da largada (a pista tem %.0f)" % [alto, saiu, pista])
	if fotos:
		await _foto("voo_aviao_no_ar", a.rotation.y + PI * 0.85, -0.1)
	c.mover = Vector2(1, 0)
	var giro := a.rotation.y
	await _espera(0.8)
	_confere(a.rola < -0.3, "D deita a asa", "%.2f" % a.rola)
	_confere(angle_difference(giro, a.rotation.y) < -0.05, "com a asa deitada, ele faz a curva", "%.2f" % angle_difference(giro, a.rotation.y))
	c.mover = Vector2(-1, 0)
	await _espera(0.5)
	c.mover = Vector2.ZERO
	await _pousar_aviao(a)
	_confere(a.no_chao and not a.destruido, "volta ao chão inteiro", "no chão %s, quebrado %s, vida %.0f" % [a.no_chao, a.destruido, p.vida])
	c.subir = -1.0
	t = 0.0
	while a.plano().length() > 2.0 and t < 20.0:
		jogo.cidade.pedacos.garantir(a.global_position, 60.0)
		await _espera(0.1)
		t += 0.1
	c.subir = 0.0
	_confere(a.plano().length() < 3.0, "freia no chão", "%.1f m/s" % a.plano().length())
	await _usa()
	await _espera(0.3)
	_confere(p.carro == null, "E sai do avião")

func _pousar_aviao(a: Aeronave) -> void:
	## Piloto automático do robô: asa nivelada, motor baixo e nariz que desce a uns 3 m/s; perto do chão, arredonda.
	var c := jogo.jogador.comando
	var decola: float = a.dados.decola
	var t := 0.0
	while not a.no_chao and t < 40.0 and not a.destruido:
		jogo.cidade.pedacos.garantir(a.global_position, 60.0)
		var v := a.speed_ar()
		var quer_vy := -3.0 if a.altura > 4.0 else -1.2
		var quer := asin(clampf(quer_vy / maxf(v, 1.0), -0.5, 0.5))
		c.mover.y = clampf((a.arfa - quer) * 5.0, -1.0, 1.0)
		c.mover.x = clampf(-a.rola * 3.0, -1.0, 1.0)
		c.subir = 1.0 if v < decola * 1.12 else (-1.0 if v > decola * 1.35 else 0.0)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	c.mover = Vector2.ZERO
	c.subir = 0.0
	await _espera(0.5)

# ---------- mochila ----------

func _mochila(v: Voo) -> void:
	var p := jogo.jogador
	await _sair_do_carro()
	var cab: Node3D = v.mochila
	jogo.cidade.pedacos.garantir(cab.global_position, 60.0)
	await _espera(0.5)
	_confere(_livre_em(cab.global_position), "a mochila fica num lugar onde se pisa", cab.global_position)
	_por(cab.global_position + Vector3(0.8, 0.2, 0.9))
	await _espera(0.8)
	if fotos:
		await _foto("voo_mochila_cabide", atan2(-(cab.global_position.x - p.global_position.x), -(cab.global_position.z - p.global_position.z)), -0.2)
	_confere(jogo.dica().contains("jetpack"), "perto dele, a dica é pegar o jetpack", jogo.dica())
	await _usa()
	await _espera(0.2)
	_confere(p.mochila != null and p.mochila.ligada, "E pega o jetpack e ele já acende")
	if not p.mochila:
		return
	var mo := p.mochila
	var chiado: AudioStreamWAV = AeronaveSom.laco("jato")
	var amostras := PackedFloat32Array()
	for k in chiado.data.size() / 2:
		amostras.append(chiado.data.decode_s16(k * 2) / 32768.0)
	var forca := SonsFeitos.rms(amostras) * Mochila.volume(1.0)
	_confere(forca <= Sons.MOTOR_RMS * 0.26 * 1.15, "o jetpack não é mais alto que o motor do carro", "%.3f contra %.3f" % [forca, Sons.MOTOR_RMS * 0.26])
	var c := p.comando
	jogo.local.set_physics_process(false)
	var y0 := p.global_position.y
	c.subir = 1.0
	await _espera(2.0)
	_confere(p.global_position.y > y0 + 8.0, "sobe", "%.1f m" % (p.global_position.y - y0))
	if fotos:
		await _foto("voo_mochila", p.rotation.y + PI * 0.9, -0.1)
	c.subir = 0.0
	await _espera(18.0)
	_confere(absf(p.velocity.y) < 0.3 and mo.ligada, "solta o Espaço e ele paira, sem gastar combustível", "%.2f m/s depois de 18 s" % p.velocity.y)
	# a câmera manda no corpo: de lado e de costas ele continua virado para a frente
	c.olhar = 0.0
	c.mover = Vector2(1, 0)
	await _espera(1.5)
	_confere(p.velocity.x > 10.0 and absf(angle_difference(p.rotation.y, 0.0)) < 0.1 and p._anim.inclina.y > 0.15, "anda de lado sem virar o corpo, e se inclina", "%.1f m/s, pende %.2f" % [p.velocity.x, p._anim.inclina.y])
	c.mover = Vector2.ZERO
	await _espera(0.5)
	_confere(p.velocity.x > 3.0, "solta e ainda escorrega no ar", "%.1f m/s" % p.velocity.x)
	await _espera(2.5)
	_confere(p.velocity.length() < 0.5, "até parar", "%.1f m/s" % p.velocity.length())
	# arma de uma mão vale no ar; a de duas fica guardada
	var bolsa := Partida.bolsa(p)
	var curta := ""
	var longa := ""
	for id in Armas.tabela:
		if Armas.tabela[id] is Dictionary and Armas.tabela[id].get("tipo", "") == "fogo":
			if Armas.tabela[id].pose == "curta":
				curta = id
			elif Armas.tabela[id].pose == "longa":
				longa = id
	jogo.armas.dar(p, curta)
	jogo.armas.dar(p, longa)
	jogo.armas.escolher(p, curta)
	await _espera(0.6)
	var balas: int = bolsa.itens[curta].pente
	c.mirar = true
	c.atirar = true
	await _espera(0.3)
	c.atirar = false
	c.mirar = false
	_confere(mo.ligada and bolsa.itens[curta].pente < balas, "atira voando com a arma de uma mão", curta)
	jogo.armas.escolher(p, longa)
	await _espera(0.5)
	_confere(jogo.armas._estado(p).na_mao == "", "a de duas mãos fica guardada no ar", longa)
	jogo.armas.escolher(p, "")
	Partida.procurado = 0.0
	c.subir = -1.0
	var t := 0.0
	while mo.ligada and t < 12.0:
		await _espera(0.1)
		t += 0.1
	c.subir = 0.0
	_confere(not mo.ligada and p.is_on_floor(), "desce e apaga no chão", "%.1f s, %.1f m" % [t, p.global_position.y])
	await _espera(0.5)
	c.subir = 1.0
	await _espera(1.2)
	c.subir = 0.0
	_confere(mo.ligada and not p.is_on_floor(), "segurar Espaço no chão sobe de novo")
	jogo.usar()
	await _espera(0.2)
	_confere(p.mochila == null, "E no ar tira o jetpack")
	await _espera(3.0)
	_confere(p.is_on_floor(), "e quem voava cai no chão")
	var largadas := v.get_children().filter(func(n): return n is Voo.Cabide and n.solta > 0.0)
	_confere(largadas.size() == 1, "o jetpack tirado fica no chão para pegar de novo", largadas.size())
	if not largadas.is_empty():
		p.vida = 100.0
		_por(largadas[0].global_position + Vector3(0.6, 0.2, 0))
		await _espera(0.4)
		largadas[0].usar(p)
		await _espera(0.2)
		_confere(p.mochila != null and not is_instance_valid(largadas[0]), "e quem pega de novo leva")
		p.largar_mochila()
	jogo.local.set_physics_process(true)
	await _espera(1.0)

# ---------- rede ----------

func _remoto() -> void:
	## A aeronave de quem pilota noutro computador: só gira e anda onde a Rede põe.
	var a := Aeronave.new()
	a.tipo = "helicoptero"
	a.remoto = true
	a.ligado = true
	jogo.add_child(a)
	a.global_position = jogo.jogador.global_position + Vector3(0, 40, 0)
	await _espera(2.5)
	_confere(a.rotor > 0.9 and not a.is_in_group("usaveis") and a.global_position.y > jogo.jogador.global_position.y + 39.0, "o helicóptero remoto gira no ar sem cair e ninguém daqui entra", "rotor %.2f" % a.rotor)
	var b := Personagem.new()
	b.remoto = true
	jogo.add_child(b)
	b.entrar(a)
	await _espera(0.3)
	_confere(b.global_position.distance_to(a.global_position) < 3.0, "o boneco remoto senta no helicóptero")
	b.sair()
	b.queue_free()
	a.queue_free()
	await _espera(0.2)

func _volta(v: Voo) -> void:
	## Aeronave largada longe volta para o lugar quando ninguém está perto.
	await _sair_do_carro()
	var a: Aeronave = v.aeronaves[0]
	a.global_position += Vector3(60, 0, 60)
	_por(jogo.cidade.nasce)
	await _espera(4.5)
	var nova: Aeronave = v.aeronaves[0]
	_confere(is_instance_valid(nova) and nova.global_position.distance_to(v.casas[0].origin) < 1.0, "a aeronave largada volta para o lugar dela")
