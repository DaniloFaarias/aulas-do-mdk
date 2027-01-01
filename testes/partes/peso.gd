extends ParteRobo
## Quanto custa desenhar o mundo. Com janela ("-- fotos peso"), conta os desenhos por quadro em lugares
## pesados; sem janela, confere só o que faz a conta cair.

const TETO := 1500    ## desenhos por quadro, com a rua cheia

func _init() -> void:
	ordem = 70

func jogar() -> void:
	# no navegador o jogo roda leve: metade do trânsito e da gente, sem sombra, resolução menor
	var era := Ajustes.leve
	Ajustes.leve = false
	var cheio := Rotina.quantos("transito", 18.0, "rua", "Centro")
	Ajustes.leve = true
	var leve := Rotina.quantos("transito", 18.0, "rua", "Centro")
	Ajustes.leve = era
	_confere(cheio > 0 and leve <= ceili(cheio * 0.5), "no navegador, metade do trânsito", "%d contra %d" % [leve, cheio])
	var c := jogo.cidade
	jogo.ceu.hora = 12.0
	_por(c.pontos["praca"])
	await _espera(8.0)
	_confere(c.pedacos.get_children().any(func(p): return p.find_children("*", "OccluderInstance3D", true, false).size() > 0) and c.colegio.find_children("*", "OccluderInstance3D", true, false).size() >= 8, "parede grande esconde o que está atrás")
	var ruins := 0
	var longe := 0
	for g in jogo.gente.lista:
		var perto: bool = g.no.global_position.distance_to(jogo.jogador.global_position) < 29.0
		var distante: bool = g.no.global_position.distance_to(jogo.jogador.global_position) > 31.0
		longe += int(distante)
		var faz: bool = g.anim._pecas.any(func(m): return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		ruins += int((perto and not faz) or (distante and faz))
	_confere(ruins == 0 and longe > 3, "só faz sombra quem está perto", "%d longe, %d errados" % [longe, ruins])
	var acesos := []
	for nome in ["banco", "cacamba", "palete", "blocos", "conteiner_verde", "palmeira"]:
		var m := Texturas.objeto(nome)
		for i in m.get_surface_count():
			if m.surface_get_material(i).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				acesos.append(nome)
	_confere(acesos.is_empty(), "objeto da rua escurece de noite", acesos)
	_acabamento()
	if DisplayServer.get_name() == "headless":
		return
	var pt := c.pontos
	for l in [["portão, para a cidade", pt["portao_colegio"], PI], ["portão, para o campus", pt["portao_colegio"], 0.0], ["praça da cebola", pt["portao_colegio"] + Vector3(0, 0, -60), PI], ["praça", pt["praca"], 0.0], ["centro", pt["mercado"], PI / 2], ["saguão", pt["entrada"], 0.0], ["corredor", pt["corredor_a"], -PI / 2]]:
		_por(l[1])
		jogo.local.virar_para(l[2], -0.1)
		await _espera(3.0)
		RenderingServer.render_loop_enabled = true
		for k in 4:
			await RenderingServer.frame_post_draw
		var n := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		RenderingServer.render_loop_enabled = not fotos
		_confere(n > 50 and n < TETO, "peso: " + l[0], "%d desenhos" % n)

func _acabamento() -> void:
	## Textura com relevo, quina chanfrada, copa com folha e gramado que desvia dos caminhos.
	var lisas := ["asfalto", "calcada", "tijolo", "reboco", "mato", "terra", "telha", "madeira", "porta_enrolar", "zinco", "cimento"].filter(func(n):
		var m := Texturas.material(n)
		return not (m.normal_enabled and m.normal_texture and m.roughness_texture and m.albedo_texture.get_width() >= 512))
	_confere(lisas.is_empty(), "textura da cidade tem relevo", lisas)
	var seca := Construtor.new()
	seca.caixa(Vector3(1, 1, 1), Vector3.ZERO, Texturas.liso(Color.WHITE), false)
	var chao := Construtor.new()
	chao.caixa(Vector3(10, 0.4, 10), Vector3.ZERO, Texturas.liso(Color.WHITE), false)
	var a: Dictionary = seca._malhas.values()[0]
	var fora := 0
	for k in a.v.size():
		fora += int(a.n[k].dot(a.v[k]) <= 0.0)
	_confere(a.v.size() == 104 and fora == 0 and chao._malhas.values()[0].v.size() == 24, "quina de móvel é chanfrada e a de chão não", "%d pontos, %d do avesso" % [a.v.size(), fora])
	seca._corpo.free()
	chao._corpo.free()
	_confere(Texturas.objeto("arvore_0").get_surface_count() == 2 and Texturas.objeto("palmeira_1").get_aabb().size.y > 0.9, "árvore tem tronco e folha")
	var tufos := 0
	var no_caminho := 0
	var o: Vector3 = jogo.cidade.centro(2, 1)
	var solto := Node3D.new()
	var lista := []
	Quadras.new(jogo.cidade, solto, lista).fazer("P", 2, 1)
	for f: Callable in lista:
		if f.get_method() == "gramado":
			for x: Transform3D in f.get_bound_arguments()[1]:
				var p := x.origin - o
				tufos += 1
				no_caminho += int(minf(absf(p.x), absf(p.z)) < 2.4 or maxf(absf(p.x), absf(p.z)) < 11.9)
	solto.free()
	_confere(tufos > 3000 and no_caminho == 0, "praça tem grama, e não em cima do caminho", "%d tufos, %d no caminho" % [tufos, no_caminho])
