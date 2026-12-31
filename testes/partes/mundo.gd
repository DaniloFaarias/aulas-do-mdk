extends ParteRobo
## A base do mundo novo: região em dados, pedaços que chegam e somem, âncoras, rotas e fluidez.

func _init() -> void:
	ordem = 2
	na_grade = true

func jogar() -> void:
	_pecas()
	_regiao()
	_ancoras()
	_rotas()
	await _fluidez()
	await _usaveis()
	await _pedacos()

func _pecas() -> void:
	## Toda peça do Construtor mostra o lado de fora: a normal aponta para longe do meio dela.
	var m := Texturas.liso(Color(0.5, 0.5, 0.5))
	for nome in ["caixa", "cilindro", "bola"]:
		var c := Construtor.new()
		match nome:
			"caixa": c.caixa(Vector3(2, 2, 2), Vector3.ZERO, m, false)
			"cilindro": c.cilindro(1.0, 1.0, 2.0, Vector3(0, -1, 0), m, 12)
			"bola": c.bola(1.0, Vector3.ZERO, m)
		var g: Dictionary = c._malhas.values()[0]
		var avesso := 0
		for k in g.v.size():
			avesso += int(g.n[k].dot(g.v[k]) < -0.01)
		_confere(avesso == 0, nome + " não está do avesso", avesso)
		c._corpo.free()

func _regiao() -> void:
	var r := Regiao.new()
	_confere(r.tamanho == Vector2(2400, 1800) and r.estradas.size() > 40 and r.lugares.size() >= 15, "região tem tamanho, estradas e lugares", "%d estradas, %d lugares" % [r.estradas.size(), r.lugares.size()])
	var mais := -INF
	for x in range(-300, 2000, 25):
		for z in range(-900, 800, 25):
			mais = maxf(mais, r.altura(x, z))
	_confere(mais > 120.0 and r.altura(-370, -960) < 0.0, "serra é alta e o mar é fundo", "%.0f m e %.0f m" % [mais, r.altura(-370, -960)])
	var salto := 0.0
	for k in 400:
		salto = maxf(salto, absf(r.altura(k * 0.5, -300.0) - r.altura(k * 0.5 + 0.5, -300.0)))
	_confere(salto < 1.5, "terreno não tem degrau", "%.2f m a cada meio metro" % salto)
	var nomes := r.lugares.map(func(l): return l.nome)
	_confere(["Cidade Mandrake", "Vila da Cebola", "Cidade Nova", "Hospital Velho", "Represa"].all(func(n): return n in nomes), "os três lugares e o terror estão no mapa da região")
	var fora: Array = r.ancoras.keys().filter(func(n): return not r.na_terra(r.ancoras[n]) or absf(r.ancoras[n].y - r.altura(r.ancoras[n].x, r.ancoras[n].z)) > 0.01)
	_confere(fora.is_empty(), "âncoras da região ficam em terra firme e no chão", fora)
	_confere(not r.na_terra(Vector3(1330 - 374, 0, 1300 - 968)), "a baía é água")
	var a: Vector3 = r.ancoras["portao_colegio"]
	var b: Vector3 = jogo.cidade.pontos["portao_colegio"]
	_confere(Vector2(a.x - b.x, a.z - b.z).length() < 1.0, "o portão do colégio é o mesmo na região e no jogo", "%s e %s" % [a, b])
	var perto := r.estrada_perto(a)
	_confere(perto.longe < 60.0, "passa estrada na frente do colégio", "%s a %.0f m" % [perto.estrada.nome, perto.longe])
	_confere(r.lugar_em(r.ancoras["hospital_velho"]) == "Hospital Velho" and r.lugar_em(Vector3(5000, 0, 5000)) == "", "a região sabe o nome do lugar")
	var torto := 0.0
	for e in r.estradas:
		var c: Curve3D = e.curva
		for k in range(1, c.get_baked_points().size() - 1):
			var p := c.get_baked_points()
			torto = maxf(torto, rad_to_deg((p[k] - p[k - 1]).angle_to(p[k + 1] - p[k])) if e.tipo in ["rodovia", "avenida"] else 0.0)
	_confere(torto < 35.0, "avenidas são curvas, sem quina", "%.0f° no pior trecho" % torto)

func _ancoras() -> void:
	var pt := jogo.cidade.pontos
	var faltam := []
	var numeros := []
	for id in Partida.missoes:
		for p in Partida.missoes[id].passos:
			for n in p.get("onde", []):
				if not n is String:
					numeros.append(id)
				elif not pt.has(n):
					faltam.append(n)
			if p.has("onde") and p.onde.size() != int(p.quantos):
				faltam.append("%s pede %d e tem %d" % [id, p.quantos, p.onde.size()])
	for id in Partida.cenas:
		if not pt.has(Partida.cenas[id].ancora):
			faltam.append(id)
	_confere(faltam.is_empty() and numeros.is_empty(), "missões e cenas só usam âncoras com nome, e todas existem", faltam + numeros)
	_confere(Vector2(jogo.jogador.global_position.x - jogo.cidade.nasce.x, jogo.jogador.global_position.z - jogo.cidade.nasce.z).length() < 3.0, "a partida começa na âncora de nascimento")
	_confere(jogo.cidade.lugares.size() >= 8 and jogo.cidade.lugares.all(func(l): return jogo.cidade.limites().has_point(Vector2(l.em.x, l.em.z))), "lugares do mapa ficam dentro dos limites")

func _rotas() -> void:
	var c := jogo.cidade
	var de: Vector3 = c.pontos["praca"]
	var ate: Vector3 = c.pontos["atacadao"]
	var r := c.rotas.caminho(de, ate)
	var fora := 0
	for k in r.size() - 2:  # o último trecho sai da rua até o lugar
		for t in 10:
			var p := r[k].lerp(r[k + 1], t / 10.0)
			fora += int(minf(absf(p.x - roundf(p.x / Cidade.P) * Cidade.P), absf(p.z - roundf(p.z / Cidade.P) * Cidade.P)) > 0.1)
	var reta := de.distance_to(ate)
	var comp := Rotas.comprimento(r)
	_confere(r.size() >= 3 and fora == 0 and comp >= reta * 0.8 and comp < reta * 1.9, "rota segue pelas ruas", "%.0f m, em linha reta %.0f m" % [comp, reta])
	_confere(Vector2(r[-1].x - ate.x, r[-1].z - ate.z).length() < 0.1, "rota termina no destino")
	_confere(Rotas.new().caminho(de, ate).is_empty(), "sem rua não há rota")

func _tecla(k: Key) -> void:
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.1)

func _fluidez() -> void:
	var m: Medidor = jogo.find_children("*", "Medidor", true, false)[0]
	var antes := m.visible
	await _tecla(KEY_F3)
	await _espera(0.5)
	var n := m.numeros()
	_confere(not antes and m.visible and n.media > 1.0 and n.pior <= n.media * 1.01 and "quadros por segundo" in m._txt.text, "F3 mostra a fluidez", "média %.0f, pior %.0f" % [n.media, n.pior])
	await _tecla(KEY_F3)
	_confere(not m.visible, "F3 de novo esconde")

class Botao extends Node3D:
	var alcance := 1.6
	var vezes := 0
	func dica(_quem: Node) -> String:
		return "apertar" if vezes < 1 else ""
	func usar(_quem: Node) -> void:
		vezes += 1

func _usaveis() -> void:
	## E usa o que estiver no grupo "usaveis", só de perto e só quando ele deixa.
	var b := Botao.new()
	b.add_to_group("usaveis")
	jogo.add_child(b)
	var o: Vector3 = jogo.cidade.pontos["praca"] + Vector3(6, 0, 0)
	_limpar_rua(o, 12.0)
	b.global_position = o + Vector3(1.0, 0.9, 0)
	_por(o)
	await _espera(0.3)
	var dica := jogo.dica()
	await _usa()
	await _usa()
	_confere(dica == "E  apertar" and b.vezes == 1 and jogo.usavel() == null, "E usa o que está perto", "'%s', %d vez" % [dica, b.vezes])
	b.vezes = 0
	b.global_position = o + Vector3(4.0, 0.9, 0)
	_confere(jogo.usavel() == null, "de longe não usa")
	b.free()

func _tem_chao(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 1.0, 0), 1)
	return not jogo.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _pedacos() -> void:
	var c := jogo.cidade
	var pe := c.pedacos
	var canto_a := Vector3(-3, 0, -3)
	var canto_b := Vector3(c.tamanho().x + 3, 0, c.tamanho().y + 3)
	var ultimo := "quadra_%d_%d" % [c.colunas, c.fileiras]
	jogo.gente.lista.map(func(g): g.no.free())
	jogo.gente.lista.clear()
	_por(canto_a)
	await _espera(1.0)
	_confere(pe.tem("quadra_0_0") and not pe.tem(ultimo) and pe.quantos() < pe.total(), "longe não carrega", "%d de %d pedaços" % [pe.quantos(), pe.total()])
	# teleporte: o chão está lá no mesmo instante
	_por(canto_b)
	await _espera(0.1)
	_confere(pe.tem(ultimo) and _tem_chao(canto_b - Vector3(6, 0, 6)) and jogo.jogador.global_position.y > -0.5, "teleporte nunca cai no vazio", jogo.jogador.global_position)
	await _espera(1.0)
	_confere(not pe.tem("quadra_0_0"), "o que ficou longe é solto", "%d de %d pedaços" % [pe.quantos(), pe.total()])
	# cada jogador tem o seu mundo em volta
	var outro := Personagem.new()
	outro.id = "enzo"
	jogo.add_child(outro)
	outro.global_position = Vector3(20, 0.3, 0)
	Partida.jogadores.append(outro)
	await _espera(1.0)
	_confere(pe.tem("quadra_0_0") and pe.tem(ultimo) and outro.global_position.y > -0.5, "carrega em volta de cada jogador", outro.global_position)
	Partida.jogadores.erase(outro)
	outro.free()
	await _espera(0.3)
	_confere(not pe.tem("quadra_0_0"), "quem sai leva o pedaço junto")
	# cruza a cidade na velocidade do carro mais rápido: tudo chega antes de fazer falta
	var perto := [INF]
	var vieram := [0]
	var ouve := func(nome: String):
		vieram[0] += 1
		perto[0] = minf(perto[0], Pedacos.distancia(pe._tudo[nome].area, jogo.jogador.global_position))
	pe.chegou.connect(ouve)
	var cores := Texturas._cache.keys()
	var x := canto_b.x
	jogo.jogador.set_physics_process(false)
	while x > 0.0:
		x -= 46.0 / 60.0
		jogo.jogador.global_position = Vector3(x, 0.2, canto_b.z * (x / canto_b.x))
		await get_tree().physics_frame
		OS.delay_msec(4)  # o robô corre mais que o relógio; a montagem precisa de tempo de verdade
	jogo.jogador.set_physics_process(true)
	pe.chegou.disconnect(ouve)
	_confere(vieram[0] > 8 and perto[0] > pe.agora - 2.0, "a 166 km/h, os pedaços chegam antes", "%d chegaram, o mais tarde a %.0f m" % [vieram[0], perto[0]])
	await _espera(1.0)
	var pela_metade: Array = pe._tudo.keys().filter(func(n): return pe.tem(n) and not pe.inteiro(n))
	_confere(pela_metade.is_empty() and pe.get_child(0).find_children("*", "MeshInstance3D", true, false).size() > 5, "o que chegou termina de aparecer", pela_metade)
	var novas := Texturas._cache.keys().filter(func(x): return not x in cores)
	_confere(novas.is_empty(), "montar pedaço não cria material novo", novas)
	var fora: Node3D = c._pedaco(3, 1)  # o que a outra linha monta não pode ter malha nem letreiro prontos
	_confere(fora.find_children("*", "GeometryInstance3D", true, false).is_empty() and fora.get_meta("depois").size() > 10 and fora.find_children("*", "CollisionShape3D", true, false).size() > 10, "fora da linha principal só se montam as contas e o chão")
	fora.free()
	var buracos := []  # volta inteira pela calçada de fora, sem vão nos cruzamentos nem nos cantos
	var beira := Rect2(Vector2.ZERO, c.tamanho()).grow(Cidade.RUA + Cidade.CALCADA / 2)
	for k in 240:
		var q := Vector2(lerpf(beira.position.x, beira.end.x, k % 60 / 60.0), beira.position.y if k < 60 else beira.end.y) if k < 120 else Vector2(beira.position.x if k < 180 else beira.end.x, lerpf(beira.position.y, beira.end.y, k % 60 / 60.0))
		pe.garantir(Vector3(q.x, 0, q.y), 5.0)
		await get_tree().physics_frame
		if not _tem_chao(Vector3(q.x, 0.07, q.y)):
			buracos.append(q)
	_confere(buracos.is_empty(), "a calçada de fora não tem buraco", buracos.slice(0, 5))
	# toda âncora tem chão embaixo
	var vazias := []
	for n in c.pontos:
		pe.garantir(c.pontos[n])
	await _espera(0.1)
	for n in c.pontos:
		if not _tem_chao(c.pontos[n]):
			vazias.append(n)
	_confere(vazias.is_empty(), "toda âncora tem chão", vazias)
	_por(c.nasce + Vector3(0, 0, 1.5))
	await _espera(0.5)
