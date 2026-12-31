extends ParteRobo
## Quanto custa desenhar o mundo. Com janela ("-- fotos peso"), conta os desenhos por quadro em lugares
## pesados; sem janela, confere só o que faz a conta cair.

const TETO := 1500    ## desenhos por quadro, com a rua cheia

func _init() -> void:
	ordem = 70

func jogar() -> void:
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
