extends ParteRobo
## O HUD do canto de cima, à esquerda: arma, hora, vida, fôlego, procurado e dinheiro; e os poderes, que só aparecem quando se pede.
## Confere que as barras acompanham os valores, que o procurado some sem polícia e que nada tapa o radar,
## a legenda ou o painel do rádio.

func _init() -> void:
	ordem = 9

func jogar() -> void:
	var t := jogo.tela
	var p := jogo.jogador
	var h := t._barras
	if p.carro:
		p.sair()
	jogo.ceu.hora = 12.0
	jogo.inspetor.dormir()
	Partida.missao = ""
	await _espera(0.3)
	_confere(h is HudBarras and h.is_visible_in_tree(), "as barras do canto existem e aparecem")
	var rb := h.get_global_rect()
	var tr := get_viewport().get_visible_rect().size
	_confere(t._estado.is_ancestor_of(h) and rb.end.x < tr.x / 3.0 and rb.end.y < tr.y / 4.0, "as barras ficam em cima, na esquerda", rb)
	var partes := [t._txt.hora, h, t._txt.grana]
	_confere(partes.all(func(c): return t._estado.is_ancestor_of(c) and c.global_position.x > t._armas.caixa.get_global_rect().end.x) and t._armas.caixa.is_visible_in_tree(), "símbolo da arma e, do lado, hora, barras e dinheiro", t._estado.get_global_rect())
	Partida.dinheiro = 350
	await _quadros(2)
	_confere(t._txt.grana.text == "R$ 00000350", "o dinheiro aparece no canto", t._txt.grana.text)

	# a largura pintada segue a vida e o fôlego
	var larg := h.trilho(0).size.x * h.get_global_transform_with_canvas().get_scale().x
	var medidas := []
	var certo := larg > 110.0
	for v: float in [100.0, 50.0, 10.0]:
		p.vida = v
		p.folego = 100.0 - v * 0.5
		await get_tree().process_frame
		var cv := h.cheio("vida")
		var cf := h.cheio("folego")
		medidas.append("vida %d: %.0f px, fôlego %d: %.0f px" % [v, cv, p.folego, cf])
		certo = certo and absf(cv - larg * p.vida / 100.0) < 2.0 and absf(cf - larg * p.folego / 100.0) < 2.0
	_confere(certo, "a barra rosa segue a vida e a verde-água o fôlego", "trilho %.0f px; %s" % [larg, medidas])
	var pouca := h.cheio("vida")
	p.vida = 100.0
	await get_tree().process_frame
	_confere(h.cheio("vida") > pouca * 5.0, "vida cheia pinta a barra toda", "%.0f e %.0f" % [h.cheio("vida"), pouca])

	# procurado: sem estrela não aparece; com três enche três quintos
	Partida.procurado = 0.0
	await _quadros(2)
	var alto0 := h.size.y
	var sem := h.cheio("procurado")
	Partida.procurado = 3.0
	await _quadros(2)
	var com := h.cheio("procurado")
	var alto3 := h.size.y
	_confere(sem < 0.0 and absf(alto0 - HudBarras.LINHA * 2) < 1.0, "sem polícia a barra do procurado some", "%.0f, %.0f px de altura" % [sem, alto0])
	_confere(absf(com - larg * 0.6) < 2.0 and absf(alto3 - HudBarras.LINHA * 3) < 1.0, "três estrelas enchem três quintos da barra roxa", "%.0f de %.0f px" % [com, larg])
	Partida.procurado = 5.0
	await get_tree().process_frame
	_confere(absf(h.cheio("procurado") - larg) < 2.0, "cinco estrelas enchem a barra roxa", h.cheio("procurado"))
	_confere(not "estrelas" in t._txt, "as estrelas de texto saíram")

	# nada em cima do radar, da legenda, do rádio e da munição, em 1280x720 e 1920x1080
	var janela := get_window().size
	var base := get_window().content_scale_size
	var painel: Control = jogo.radio._painel
	var estava := painel.visible
	jogo.radio._nome.text = "Rádio Quebrada FM"
	jogo.radio._musica.text = "Uma música com nome bem comprido, ao vivo"
	jogo.radio._vinheta.text = "Roda do mouse troca. Segure B para escolher na roda."
	jogo.radio.set_process(false)  # sem isso ele se esconde fora do carro
	painel.visible = true
	t._txt.legenda.visible = true
	t._txt.legenda.text = "Uma fala de cena comprida, que ocupa a legenda toda de uma ponta à outra da tela."
	for tam in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(2560, 1080)]:
		get_window().size = tam
		get_window().content_scale_size = base
		t._ve_poderes = 9.0  # mede com os poderes à mostra
		await _quadros(4)
		var tela := get_viewport().get_visible_rect()
		for canto: Rect2 in [t._estado.get_global_rect(), t._poderes.get_global_rect()]:
			_canto(canto, tela, painel, tam)
	get_window().size = janela
	get_window().content_scale_size = base
	painel.visible = estava
	jogo.radio.set_process(true)
	t._txt.legenda.visible = false
	t._txt.legenda.text = ""

	# os poderes: escondidos, aparecem segurando Alt ou o gatilho esquerdo e ao usar um; no carro, não
	Partida.procurado = 0.0
	t._ve_poderes = 0.0
	await _quadros(120)
	_confere(not t._poderes.visible, "os poderes ficam escondidos")
	Input.action_press("ver_poderes")
	await _quadros(3)
	_confere(t._poderes.is_visible_in_tree() and t._poderes.size.y >= Poderes.lista(p.id).size() * Tela.PODER and not t._poderes.get_global_rect().intersects(t._estado.get_global_rect()), "segurando a tecla, os poderes aparecem na direita", t._poderes.get_global_rect())
	Input.action_release("ver_poderes")
	await _quadros(120)
	_confere(not t._poderes.visible, "soltou, somem de novo")
	jogo.poderes.usou.emit(p, {})
	await _quadros(3)
	_confere(t._poderes.visible, "usar um poder mostra a recarga")
	var teclas := InputMap.action_get_events("ver_poderes")
	_confere(teclas.any(func(e): return e is InputEventKey and e.physical_keycode == KEY_ALT) and teclas.any(func(e): return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_LEFT), "Alt no teclado e LT no controle")

	if fotos:
		p.vida = 100.0
		p.folego = 100.0
		await _foto("hud_vida_cheia", 0.6)
		p.vida = 50.0
		p.folego = 60.0
		await _foto("hud_vida_metade", 0.6)
		Partida.procurado = 3.0
		await _foto("hud_3_estrelas", 0.6)
		jogo.poderes._recarga[p] = {"%s/1" % p.id: 9.0}
		Input.action_press("ver_poderes")
		p.vida = 18.0
		await _foto("hud_poder_recarregando", 0.6)
		jogo.armas.dar(p, "pistola")
		jogo.armas.escolher(p, "pistola")
		p.vida = 80.0
		await _quadros(5)
		await _foto("hud_pistola", 0.6)
		Input.action_release("ver_poderes")
		jogo.poderes._recarga.erase(p)
	p.vida = 100.0
	Partida.procurado = 0.0

func _canto(canto: Rect2, tela: Rect2, painel: Control, tam: Vector2i) -> void:
	var t := jogo.tela
	var ruim := []
	if painel.get_global_rect().get_area() < 1000.0 or t._txt.legenda.get_global_rect().get_area() < 1000.0:
		ruim.append("rádio ou legenda sem tamanho para medir")
	if not tela.encloses(canto):
		ruim.append("sai da tela %s" % canto)
	for o in [["radar", t._radar], ["legenda", t._txt.legenda], ["rádio", painel], ["missão", t._missao]]:
		if canto.intersects(o[1].get_global_rect()):
			ruim.append("%s %s" % [o[0], o[1].get_global_rect()])
	_confere(ruim.is_empty(), "o canto das barras não tapa radar, legenda nem rádio em %dx%d" % [tam.x, tam.y], "%s, rádio %s, %s" % [canto, painel.get_global_rect(), ruim])

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
