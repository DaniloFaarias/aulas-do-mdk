extends ParteRobo
## O acabamento da cidade: letreiros com jeito de placa de bairro (e os que acendem à noite), cartazes
## colados, janelas com vidro de verdade e o mercado cheio. Só roda na região: "-- nova acabamento".
## Com "-- fotos acabamento", tira de perto as fachadas, as janelas e o mercado, de dia e de noite.

func _init() -> void:
	ordem = 84

func jogar() -> void:
	if not _nova():
		return
	var c: CidadeNova = jogo.cidade
	# a folha tem todos os nomes que o jogo procura
	var faltam := []
	for n in Casas.LOJAS_VILA + Casas.LOJAS_CENTRO + Casas.PICHO + Casas.CARTAZ + ["ACADEMIA", "BONÉ E CIA", "AUTOPEÇAS", "saida", "extintor", "fumar", "etiquetas", "etiquetas2", "mancha0", "o_arroz", "c_leve3", "c_menor"]:
		if not Obra.letreiros.has(n):
			faltam.append(n)
	for x in c.interiores.values():
		if x.has("letreiro") and not Obra.letreiros.has(x.letreiro):
			faltam.append(x.letreiro)
	_confere(faltam.is_empty(), "a folha de letreiros tem todo nome que o jogo procura", faltam)
	var jeitos := {}
	for n in Casas.LOJAS_VILA + Casas.LOJAS_CENTRO:
		jeitos[Obra.jeito(n)] = true
	_confere(jeitos.size() >= 6, "as lojas têm seis jeitos de placa", jeitos.keys())
	_confere(Obra.acende("MERCADO") and Obra.acende("LAN HOUSE") and not Obra.acende("BOTECO DO JOJO"), "caixa de luz e neon acendem; letra pintada não")
	_confere(Obra.mats.placa is ShaderMaterial and Janelas.vidro != null and Janelas.acesa != null, "letreiro e janela usam os materiais do acabamento")
	# a noite chega nos dois materiais
	jogo.ceu.hora = 14.0
	await _espera(0.3)
	var dia: float = Obra.mats.placa.get_shader_parameter("noite")
	jogo.ceu.hora = 22.0
	await _espera(0.3)
	var noite_: float = Obra.mats.placa.get_shader_parameter("noite")
	var jn: float = Janelas.acesa.get_shader_parameter("noite")
	_confere(dia < 0.2 and noite_ > 0.6 and jn > 0.6, "de noite o letreiro e a janela acendem", "dia %.2f, noite %.2f, janela %.2f" % [dia, noite_, jn])
	# a janela é uma peça só, com o vidro no molde: não pesa mais que antes
	var m := Pecas3D.malha("janela")
	var mats := []
	for i in m.get_surface_count():
		mats.append(m.surface_get_material(i))
	_confere(Janelas.vidro in mats and m.get_surface_count() <= 4, "a janela tem vidro de verdade em poucas partes", m.get_surface_count())
	# o mercado por dentro
	var it: Interiores = jogo.interiores
	var mer: Dictionary = c.interiores["mercado"]
	_por(mer.onde * Vector3(0, 0, 2.0))
	c.pedacos.garantir(mer.onde.origin, 60.0)
	var l: Lugar = it.garantir("mercado")
	await _espera(1.5)
	_confere(l != null and l.get_meta("detalhes", 0) >= 40, "o mercado tem carrinho, cartaz, fio, extintor e sujeira", l.get_meta("detalhes", 0) if l else "sem mercado")
	jogo.ceu.hora = 15.0
	if fotos:
		await _fotos()

func _fotos() -> void:
	var c: CidadeNova = jogo.cidade
	## [nome, lugar ou "", de onde, para onde, hora]; com lugar, conta do meio dele
	var l := [
		["mercado_fora", "mercado", Vector3(5, 1.8, 16), Vector3(-1, 3.2, 7), 15.0],
		["mercado_noite", "mercado", Vector3(5, 1.8, 16), Vector3(-1, 3.2, 7), 21.0],
		["padaria_fora", "padaria", Vector3(4, 1.7, 11), Vector3(-0.5, 2.6, 4), 15.0],
		["boteco_noite", "boteco", Vector3(4, 1.7, 11), Vector3(-0.5, 2.6, 4), 20.5],
		["academia_fora", "academia", Vector3(4, 1.8, 14), Vector3(-0.5, 3.0, 6), 16.0],
		["mercado_dentro", "mercado", Vector3(1.4, 2.2, 6.6), Vector3(-4.4, 1.0, -2.0), 15.0],
		["mercado_frios", "mercado", Vector3(4.8, 1.8, -5.6), Vector3(-6.0, 1.1, -7.0), 15.0],
		["mercado_caixa", "mercado", Vector3(-3.0, 1.7, 5.6), Vector3(5.0, 1.0, 3.0), 15.0],
		["mercado_corredor", "mercado", Vector3(-2.2, 1.6, 6.2), Vector3(-2.2, 1.0, -6.0), 15.0],
		["padaria_dentro", "padaria", Vector3(3.6, 2.1, 4.4), Vector3(-1.2, 1.1, -2.6), 15.0],
		["boteco_dentro", "boteco", Vector3(3.9, 2.2, 4.8), Vector3(-1.2, 1.0, -2.4), 17.0],
		["vila_rua", "", Vector3(150, 1.7, 102), Vector3(118, 3.5, 95), 15.5],
		["vila_janelas", "", Vector3(150, 1.7, 102), Vector3(118, 3.5, 95), 20.5],
		["centro_lojas", "", Vector3(376, 1.8, 233), Vector3(340, 3.5, 222), 15.0],
		["centro_noite", "", Vector3(376, 1.8, 233), Vector3(340, 3.5, 222), 20.5],
		["centro_vitrines", "", Vector3(352, 1.7, 222), Vector3(335, 3.0, 213), 15.0],
		["quebrada_perto", "", Vector3(487, 1.7, 96.5), Vector3(455, 3.0, 78), 17.2],
	]
	var f := _fatia()
	jogo.tela.visible = false
	jogo.local.set_process(false)
	var p := jogo.jogador
	p.set_physics_process(false)
	p.visible = false
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	var cam := jogo.local.camera
	for i in l.size():
		if i % f[1] != f[0] - 1:
			continue
		var x: Array = l[i]
		jogo.ceu.hora = x[4]
		Rotina.passar(x[4])
		var de: Vector3 = x[2]
		var ate: Vector3 = x[3]
		if x[1] != "":
			de = c.interiores[x[1]].onde * de
			ate = c.interiores[x[1]].onde * ate
		else:
			ate.y += c.chao(de.x, de.z)
			de.y += c.chao(de.x, de.z)
		p.global_position = de - Vector3(0, 1.4, 0)
		c.pedacos.garantir(de, 160.0)
		if x[1] != "":
			jogo.interiores.garantir(x[1])
		await _espera(1.0)
		cam.fov = 70.0
		cam.global_position = de
		cam.look_at(ate)
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://testes/fotos/ac_%s.png" % x[0])
		RenderingServer.render_loop_enabled = false
	p.set_physics_process(true)
	p.visible = true
	jogo.local.set_process(true)
	jogo.tela.visible = true
