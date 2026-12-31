extends ParteRobo
## A região grande. Só roda pedida com "-- nova", porque troca a cidade inteira.

func _init() -> void:
	ordem = 80

func jogar() -> void:
	if not jogo.cidade is CidadeNova:
		return
	var c: CidadeNova = jogo.cidade
	_confere(c.ruas.trechos.size() > 200 and c.pedacos.total() > 150, "a região tem ruas e ladrilhos", "%d trechos, %d ladrilhos" % [c.ruas.trechos.size(), c.pedacos.total()])
	_malha(c.ruas)
	await _chao(c)
	var de: Vector3 = c.pontos["portao_colegio"]
	for l in c.regiao.ancoras:
		var r := c.rotas.caminho(de, c.regiao.ancoras[l])
		if r.is_empty():
			_confere(false, "há rua até " + l)
	_confere(Rotas.comprimento(c.rotas.caminho(de, c.regiao.ancoras["orla"])) > 1200.0, "a Orla fica longe e tem caminho", "%.0f m" % Rotas.comprimento(c.rotas.caminho(de, c.regiao.ancoras["orla"])))
	await _mapa(c)
	await _fotos(c)

func _malha(r: Ruas) -> void:
	var ruins := []
	for i in r.trechos.size():
		for s in [[i, 1], [i, -1]]:
			var fim := r.ponto(s, r.trechos[i].comp)
			if fim.distance_to(r.nos[r.destino(s)]) > 0.5 or r.proximos(s).is_empty():
				ruins.append(s)
	_confere(ruins.is_empty(), "toda rua chega num cruzamento e tem para onde seguir", ruins.slice(0, 4))
	var p := r.perto(r.ponto([3, 1], r.trechos[3].comp / 2, 2.0))
	_confere(p.trecho == 3 and absf(p.longe - 2.0) < 0.2, "acha a rua mais perto", p)

func _chao(c: CidadeNova) -> void:
	## Pisa em toda rua da cidade, e o corpo não afunda nem flutua.
	var ruins := []
	var mundo := jogo.get_world_3d().direct_space_state
	for i in range(0, c.ruas.trechos.size(), 3):
		var p := c.ruas.ponto([i, 1], c.ruas.trechos[i].comp / 2, 1.5)
		c.pedacos.garantir(p, 5.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var h := mundo.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 6, 0), p - Vector3(0, 6, 0), 1))
		if h.is_empty() or absf(h.position.y - p.y) > 0.25:
			ruins.append([i, c.ruas.trechos[i].nome, h.get("position", Vector3.ZERO).y - p.y])
	_confere(ruins.is_empty(), "o asfalto está na altura certa em todo lugar", ruins.slice(0, 5))
	var vazias := []
	for n in c.pontos:
		c.pedacos.garantir(c.pontos[n], 5.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var h := mundo.intersect_ray(PhysicsRayQueryParameters3D.create(c.pontos[n] + Vector3(0, 0.7, 0), c.pontos[n] - Vector3(0, 0.8, 0), 1))
		if h.is_empty():
			vazias.append(n)
	_confere(vazias.is_empty(), "toda âncora tem chão na região", vazias)

func _fotos(c: CidadeNova) -> void:
	if not fotos:
		return
	jogo.ceu.hora = 16.6
	jogo.tela.visible = false
	jogo.local.set_process(false)
	var cam := jogo.local.camera
	for l in [["alto", Vector3(300, 160, 620), Vector3(270, 0, 250)], ["rua", Vector3(300, 3, 210), Vector3(330, 2, 160)], ["ponte", Vector3(560, 30, 260), Vector3(900, 0, 200)], ["morro", Vector3(80, 60, 90), Vector3(-30, 40, -90)]]:
		_por(l[2])
		await _espera(0.2)
		c.pedacos.garantir(l[2], 500.0)
		jogo.jogador.visible = false
		cam.global_position = l[1]
		cam.look_at(l[2])
		RenderingServer.render_loop_enabled = true
		for k in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://testes/fotos/nova_%s.png" % l[0])
		print("PESO ", l[0], " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000)
		RenderingServer.render_loop_enabled = false
	jogo.local.set_process(true)
	jogo.tela.visible = true

func _mapa(c: CidadeNova) -> void:
	## A região inteira cabe na tela do mapa, com mar, ruas curvas e prédios.
	_confere(jogo.tela.fundo_mapa != null and jogo.tela.malha.instance_count > 5000, "o mapa desenha a região", jogo.tela.malha.instance_count)
	if not fotos:
		return
	jogo.tela.ponto = c.regiao.ancoras["orla"]
	jogo.tela.abrir_mapa(true)
	await _foto("nova_mapa")
	jogo.tela.abrir_mapa(false)
	jogo.tela.ponto = Vector3.INF
