extends ParteRobo
## A cidade nova por fora: prédio, rua, marco, poste e semáforo. Só roda pedida com "-- nova quebrada".
## Com "-- fotos nova quebrada", tira as fotos; "1de6" depois disso tira só a primeira sexta parte.

var c: CidadeNova

func _init() -> void:
	ordem = 81

func jogar() -> void:
	if not jogo.cidade is CidadeNova:
		return
	c = jogo.cidade
	if fotos:
		await _fotos()
		return

# ---------- fotos ----------

func _fotos() -> void:
	## [nome, de onde, para onde, hora, campo de visão]
	var l := [
		["quebrada", Vector3(487, 2.6, 96.5), Vector3(430, 5.6, 63), 17.2, 62],
		["rua", Vector3(283, 2.6, 290), Vector3(330, 4.0, 302), 16.2, 62],
		["aerea", Vector3(-120, 210, 640), Vector3(330, 0, 120), 15.0, 50],
		["praia", Vector3(330, 3.0, 508), Vector3(400, 2.5, 524), 17.3, 62],
		["morro", Vector3(60, 14, 78), Vector3(-30, 24, -20), 16.0, 60],
		["praca", Vector3(311, 3.6, 197), Vector3(298, 2.4, 172), 16.0, 65],
		["centro", Vector3(376, 3, 233), Vector3(330, 6, 212), 15.0, 65],
		["noite", Vector3(212, 2.6, 98), Vector3(250, 3.5, 99), 20.5, 62],
		["ponte", Vector3(585, 9, 190), Vector3(800, 14, 190), 16.6, 60],
		["campo", Vector3(410, 7, 472), Vector3(448, 1, 440), 16.0, 65],
		["vila", Vector3(150, 2.6, 62), Vector3(165, 3.5, 25), 15.5, 65],
		["canal", Vector3(150, 3.2, 251), Vector3(149, -1.5, 290), 15.5, 65],
		["viela", Vector3(-7.5, 34, 22), Vector3(-7, 36, -8), 15.5, 70],
		["esquina", Vector3(219, 9, 111), Vector3(209, 0, 100), 14.0, 65],
		["posto", Vector3(470, 4, 98), Vector3(487, 3, 70), 16.5, 65],
		["nova", Vector3(1466, 3, 190), Vector3(1470, 9, 240), 15.0, 65],
		["interior", Vector3(607, 34, -440), Vector3(640, 32, -432), 16.0, 65],
		["serra", Vector3(700, 95, -300), Vector3(1000, 60, -560), 16.0, 60],
	]
	var f := _fatia()
	jogo.tela.visible = false
	jogo.local.set_process(false)
	jogo.jogador.visible = false
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	var cam := jogo.local.camera
	for i in l.size():
		if i % f[1] != f[0] - 1:
			continue
		var x: Array = l[i]
		jogo.ceu.hora = x[3]
		_por(x[2] if x[0] != "aerea" else Vector3(250, 0, 300))
		c.pedacos.garantir(x[1], 520.0)
		await _espera(0.3)
		cam.fov = x[4]
		cam.global_position = x[1]
		cam.look_at(x[2])
		RenderingServer.render_loop_enabled = true
		for k in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://testes/fotos/q_%s.png" % x[0])
		print("PESO ", x[0], " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " desenhos, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " mil triângulos")
		RenderingServer.render_loop_enabled = false
