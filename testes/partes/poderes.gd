extends ParteRobo
## Os 29 poderes, com o efeito de cada um.

func _init() -> void:
	ordem = 6

var _arena := Vector3.ZERO
var _quadra := Vector2i.ZERO
var _lado := 0.5


func jogar() -> void:
	var p := jogo.jogador
	var po := jogo.poderes
	var feitos := {}
	po.usou.connect(func(q: Personagem, d: Dictionary): feitos["%s %s" % [q.id, d.id]] = true)
	jogo.local.set_physics_process(false)
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	if p.carro:
		p.sair()
	jogo.ceu.hora = 10.0
	jogo.inspetor.dormir()
	# meio da rua, no meio da quadra da praça
	_quadra = Vector2i(int(jogo.cidade.pontos["praca"].x / Cidade.P), int(jogo.cidade.pontos["praca"].z / Cidade.P))
	_arena = jogo.cidade.centro(_quadra.x, _quadra.y) + Vector3(0, 0, Cidade.P / 2)
	if _nova():
		_arena = jogo.cidade.pontos["campo"]
	_por(_arena)
	await _espera(1.0)

	var total := 0
	var certos := true
	for id in Jogo.TURMA:
		var quem: Object = po._gente[id]
		for d in Poderes.lista(id):
			total += 1
			certos = certos and quem.has_method(d.id) and d.recarga >= 5 and d.fala != "" and jogo.sons._tocadores.has(d.som)
	_confere(total == 29 and certos, "29 poderes com função, recarga, fala e som", total)

	# Danilo
	var i: Inspetor
	await _palco("danilo")
	i = _bicho(Vector3(0, 0, -5))
	await _espera(0.3)
	var via := i.estado == Inspetor.Estado.PERSEGUE
	await _poder(0)
	_confere(via and not i.ve(p) and i.estado != Inspetor.Estado.PERSEGUE and jogo.cidade.apagao > 5.0 and jogo.transito.cegas > 5.0, "Hackear cega o inspetor e apaga a cidade")
	await _espera(7.2)
	_confere(not i.perdido() and jogo.cidade.apagao <= 0.0, "Hackear acaba")
	await _palco("danilo")
	i = _bicho(Vector3(0, 0, -5))
	var g := _pedestre(Vector3(3, 0, 0))
	await _poder(1)
	await _espera(4.0)
	_confere(p.vida == 100.0 and i.efeitos.tem("encantado") and i.global_position.distance_to(p.global_position) > 1.8 and g.feitico == "encantado", "Feromônios param inspetor e pedestre")
	await _foto("60_feromonios", 0.5, -0.15)
	var sumiu := 0
	for n in 60:
		po._recarga.clear()
		po.parar(p, "invisivel")
		p.comando.poder = 2
		await _espera(0.02)
		sumiu += int(p.efeitos.tem("invisivel"))
	_confere(sumiu > 35 and sumiu < 58, "Abandono do Danilo falha às vezes", "sumiu %d de 60" % sumiu)

	# Enzo
	await _palco("enzo")
	jogo.chamar_turma()
	await _espera(0.3)
	var a: Personagem = jogo.turma[0]
	a.folego = 5.0
	p.folego = 5.0
	await _poder(0)
	p.comando.mover = Vector2(0, 1)
	p.comando.correr = true
	await _espera(1.0)
	_confere(p.folego == 100.0 and a.folego == 100.0 and a.efeitos.tem("folego"), "Cebola enche o fôlego da turma")
	jogo.chamar_turma()
	await _palco("enzo")
	i = _bicho(Vector3(0, 0, -2.5))
	await _poder(1)
	await _espera(0.5)
	_confere(i._caido and i.global_position.distance_to(_arena) > 4.0, "Giro joga o inspetor longe", "%.1f m" % i.global_position.distance_to(_arena))
	await _espera(0.4)
	_confere(p._visual.transform.is_equal_approx(Poder.EM_PE), "Giro devolve o boneco reto")
	await _palco("enzo")
	await _poder(2)
	p.levar_dano(50.0)
	p.comando.mover = Vector2(1, 0)
	p.comando.correr = true
	await _espera(1.0)
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	_confere(p.vida == 100.0 and v > Personagem.CORRER * 1.2, "Ficar seco corre muito e não leva dano", "%.1f m/s" % v)
	p.comando.mover = Vector2.ZERO
	po.parar(p, "rapido")
	p.levar_dano(10.0)
	_confere(p.folego < 5.0 and p.vida == 90.0 and p._visual.scale.is_equal_approx(Vector3.ONE), "Ficar seco cobra o fôlego no fim")

	await _palco("enzo")
	i = _bicho(Vector3(0, 0, -2))
	await _poder(2)
	await _espera(1.5)
	_confere(p.vida == 100.0 and i._caido, "quem bate em protegido cai")

	# Jojo
	await _palco("jojo")
	jogo.chamar_turma()
	await _espera(0.2)
	jogo.turma[0].vida = 20.0
	jogo.turma[1].vida = 0.0
	p.vida = 30.0
	await _poder(0)
	_confere(p.vida == 100.0 and jogo.turma.all(func(x): return x.vida == 100.0), "Curar cura a turma e levanta quem caiu")
	jogo.chamar_turma()
	await _palco("jojo")
	i = _bicho(Vector3(0, 0, -5))
	await _espera(0.3)
	via = i.estado == Inspetor.Estado.PERSEGUE
	Partida.procurado = 3.0
	await _poder(1)
	await _espera(0.1)
	_confere(via and not i.ve(p) and i.estado != Inspetor.Estado.PERSEGUE and not jogo.transito.a_vista(p), "Abandono do Jojo some da vista")
	await _foto("61_abandono", 0.4, -0.15)
	Partida.procurado = 0.0
	await _espera(8.2)
	_confere(not p.efeitos.tem("invisivel") and p._visual.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.material_override == null), "Abandono devolve a cor")
	await _palco("jojo")
	i = _bicho(Vector3(0, 0, -4))
	await _poder(2)
	await _espera(2.5)
	_confere(p.vida == 100.0 and i._caido, "Músculos: quem encosta voa")

	# Davi
	await _palco("davi")
	i = _bicho(Vector3(0, 0, -5))
	await _poder(0)
	await _espera(2.0)
	_confere(po.minis.size() == 4 and i.efeitos.tem("distraido") and p.vida == 100.0, "Minis distraem o inspetor", "ele está a %.1f m" % i.global_position.distance_to(p.global_position))
	await _foto("62_minis", 0.4, -0.2)
	await _espera(9.5)
	_confere(get_tree().get_nodes_in_group("minis").is_empty() and not i.perdido(), "Minis vão embora")
	await _palco("davi")
	i = _bicho(Vector3(0, 0, -3))
	await _poder(1)
	await _espera(0.9)
	_confere(i._caido and p._visual.basis.y.y < -0.9, "Break gira de cabeça e derruba")
	await _foto("63_break", 0.4, -0.1)
	await _espera(2.0)
	_confere(p._visual.transform.is_equal_approx(Poder.EM_PE), "Break termina de pé")
	await _palco("davi")
	Partida.procurado = 4.0
	i = _bicho(Vector3(0, 0, -5))
	await _poder(2)
	await _espera(2.0)
	_confere(Partida.procurado == 0.0 and i.global_position.distance_to(p.global_position) > 9.0, "Calma aí zera o procurado e manda embora", "%.1f m" % i.global_position.distance_to(p.global_position))

	# Alizum
	await _palco("alizum")
	i = _bicho(Vector3(0, 0, -5))
	await _poder(0)
	await _espera(0.5)
	_confere(not i.visible and not i.ameaca() and po.inimigos(_arena, 20.0).is_empty(), "Exorcizar bane o inspetor")
	i.efeitos.passar(60.0)
	_confere(i.visible and i.collision_layer == 4 and i.global_position.distance_to(p.global_position) > 10.0, "Banido volta longe", "%.1f m" % i.global_position.distance_to(p.global_position))
	await _palco("alizum")
	p.comando.olhar = PI / 2
	var de := p.global_position
	await _poder(1)
	_confere(p.global_position.distance_to(de) > 8.0 and absf(p.global_position.y - de.y) < 0.5, "Força maior reaparece lá na frente", "%.1f m" % p.global_position.distance_to(de))
	await _palco("alizum")
	if _nova():  # na areia, de frente para o mar
		var beira: Vector3 = jogo.cidade.regiao.ancoras["praia"]
		while jogo.cidade.regiao.na_terra(beira + Vector3(0, 0, 4)):
			beira.z += 1.0
		jogo.cidade.pedacos.garantir(beira, 60.0)
		_por(Vector3(beira.x, jogo.cidade.chao(beira.x, beira.z) + 0.3, beira.z))
		await _espera(0.3)
		p.comando.olhar = PI
		await _poder(1)
		_confere(jogo.cidade.regiao.na_terra(p.global_position), "Força maior não sai da cidade", p.global_position)
	else:
		_por(Vector3(-20, 0.2, _arena.z))
		await _espera(0.2)
		p.comando.olhar = PI / 2
		await _poder(1)
		_confere(p.global_position.x > -24.5, "Força maior não sai da cidade", p.global_position)
	await _palco("alizum")
	await _poder(2)
	i = _bicho(Vector3(0, 0, -7))
	var perto := INF
	for k in 240:
		await _espera(1.0 / 60.0)
		perto = minf(perto, i.global_position.distance_to(_arena))
	_confere(perto > 4.6 and p.vida == 100.0 and i.estado == Inspetor.Estado.PERSEGUE, "Bíblia: inspetor persegue mas não entra", "chega a %.1f m" % perto)
	await _foto("64_biblia", 0.0, -0.25)
	i.global_position = _arena + Vector3(1.5, 0.2, 0)
	await _espera(1.2)
	_confere(i.global_position.distance_to(_arena) > 4.5, "Bíblia empurra quem está dentro")

	# Kevin
	await _palco("kevin")
	await _poder(0)
	await _espera(0.6)
	var c := jogo.transito.mais_perto(p.global_position, 8.0)
	_confere(c != null and c.tipo == "besouro" and c.global_position.y < 0.6, "Fusca chega do lado", c.global_position.distance_to(p.global_position) if c else "não veio")
	await _foto("65_fusca", 0.3, -0.2)
	_por(_arena + Vector3(12, 0, 0))
	po._recarga.clear()
	await _poder(0)
	await _espera(0.3)
	var fuscas := get_tree().get_nodes_in_group("carros").filter(func(x): return x.tipo == "besouro" and x.global_position.distance_to(_arena) < 40.0)
	_confere(fuscas.size() == 1 and c.global_position.distance_to(p.global_position) < 9.0, "é sempre o mesmo Fusca", fuscas.size())
	po._recarga.clear()
	var outro := Personagem.new()
	outro.id = "enzo"
	jogo.add_child(outro)
	outro.entrar(c)
	_confere(not await _poder(0), "Fusca ocupado não sai do lugar")
	outro.sair()
	outro.queue_free()
	po._recarga.clear()
	_confere(await _poder(1) and get_tree().get_nodes_in_group("carros").any(func(x): return x.tipo == "moto" and x.global_position.distance_to(p.global_position) < 9.0), "Moto chega do lado")
	await _palco("kevin")
	jogo.chamar_turma()
	i = _bicho(Vector3(0, 0, -4))
	await _espera(0.3)
	await _poder(2)
	jogo.turma[0].levar_dano(40.0)
	_confere(i._caido and jogo.turma[0].vida == 100.0 and jogo.turma.all(func(x): return x.efeitos.tem("rapido")), "Valhalla protege a turma e derruba")
	await _foto("66_valhalla", 0.4, -0.2)
	jogo.chamar_turma()

	# Dias
	await _palco("dias")
	jogo.chamar_turma()
	await _espera(0.3)
	await _poder(0)
	p.comando.mover = Vector2(1, 0)
	await _espera(2.5)
	var voando := jogo.turma.filter(func(x): return is_instance_valid(x.levado_por))
	_confere(p.global_position.y > 3.5 and voando.size() == 1 and voando[0].global_position.y > 2.8 and p.global_position.distance_to(_arena) > 10.0, "Asas voam e levam um amigo", "%.1f m de altura" % p.global_position.y)
	i = _bicho(Vector3(0, 0, -5))
	i.global_position = Vector3(p.global_position.x, 0.2, p.global_position.z - 3.0)
	i.look_at(Vector3(p.global_position.x, 0.2, p.global_position.z))
	_confere(not i.ve(p), "inspetor não persegue quem voa")
	i.free()
	await _foto("67_asas", 0.4, 0.1)
	p.comando.mover = Vector2.ZERO
	await _espera(6.0)
	_confere(p.is_on_floor() and jogo.turma.all(func(x): return x.levado_por == null and x.global_position.y < 1.5), "Asas acabam e todos pousam", p.global_position)
	jogo.chamar_turma()
	await _palco("dias")
	_confere(not await _poder(1) and po.falta(p, 1) <= 1.0, "Liga da Justiça sem inspetor não gasta a recarga")
	await _espera(1.1)
	i = _bicho(Vector3(0, 0, -5))
	var outro_i := _bicho(Vector3(0, 0, -9))
	await _poder(1)
	de = i.global_position
	await _espera(1.5)
	_confere(i.efeitos.tem("preso") and i.global_position.distance_to(de) < 0.3 and not outro_i.efeitos.tem("preso"), "Liga da Justiça prende só o mais perto")
	outro_i.free()
	await _foto("68_liga", 0.2, -0.15)

	# Negueba
	await _palco("negueba")
	i = _bicho(Vector3(0, 0, -5))
	g = _pedestre(Vector3(3, 0, 0))
	var relogio := Time.get_ticks_msec()
	await _poder(0)
	await _espera(2.0)
	relogio = Time.get_ticks_msec() - relogio
	OS.delay_msec(maxi(0, 2000 - relogio))  # a música toca no relógio de verdade, e o robô corre mais que ele
	_confere(i._anim.dancando and g.anim.dancando and p._anim.dancando and p.vida == 100.0, "Rebolar faz todo mundo dançar")
	_confere(p._anim.passinho and p._musica.playing and absf(p._anim.danca_t - p._musica.get_playback_position()) < 1.5 and not g.anim.passinho, "o passinho é só dele e a música dele toca junto", "dança %.1f s, música %.1f s, os 2 s levaram %.1f s" % [p._anim.danca_t, p._musica.get_playback_position(), relogio / 1000.0])
	var trocas := 0
	for k in 16:
		trocas += int(Animador.lado_do_passinho(k) != Animador.lado_do_passinho(k - 1.0))
	_confere(trocas == 10 and Animador.lado_do_passinho(0.0) != Animador.lado_do_passinho(8.0), "o pé troca cinco vezes a cada oito batidas e a volta seguinte começa do outro lado", trocas)
	await _foto("69_rebolar", 0.5, -0.15)
	await _espera(1.5)
	await _foto("69_passinho", 2.9, -0.1)
	p.comando.mover = Vector2(1, 0)
	await _espera(0.5)
	_confere(not p._anim.dancando and i._anim.dancando, "Negueba para de dançar quando anda")
	_confere(not p._anim.passinho and not p._musica.playing, "e a música para com ele")
	await _palco("negueba")
	c = jogo.transito.criar("hatch", _arena + Vector3(0, 0.2, -8.5), 0.0)
	i = _bicho(Vector3(1.5, 0, -6.5))
	i.efeitos.por("cego", 9.0)
	await _espera(0.3)
	var carro_de := c.global_position
	await _poder(1)
	await _espera(1.0)
	_confere(p.global_position.distance_to(_arena) > 3.0 and i._caido and c.global_position.distance_to(carro_de) > 0.5, "Bundada avança, derruba e empurra o carro", "andou %.1f m, carro %.1f m" % [p.global_position.distance_to(_arena), c.global_position.distance_to(carro_de)])
	await _palco("negueba")
	i = _bicho(Vector3(0, 0, -6))
	for k in 3:
		_pedestre(Vector3(3, 0, k - 1.0))
	var grana := Partida.dinheiro
	await _poder(2)
	await _espera(2.0)
	_confere(Partida.dinheiro == grana + 45 and i.global_position.distance_to(p.global_position) > 9.0, "Inveja: a rua paga e o inspetor foge", "R$ %d" % (Partida.dinheiro - grana))

	# Mauro
	await _palco("mauro")
	i = _bicho(Vector3(0, 0, -4))
	g = _pedestre(Vector3(3, 0, 0))
	await _espera(0.3)  # pisa no chão antes de medir
	await _poder(0)
	de = i.global_position
	var de_g: Vector3 = g.no.global_position
	await _espera(2.0)
	_confere(i.global_position.distance_to(de) < 0.1 and g.no.global_position.distance_to(de_g) < 0.1 and p.vida == 100.0, "Iogurte congela inspetor e pedestre", "andaram %.2f e %.2f m, vida %.0f" % [i.global_position.distance_to(de), g.no.global_position.distance_to(de_g), p.vida])
	await _foto("70_iogurte", 0.5, -0.15)
	await _espera(10.3)
	_confere(not i.perdido() and g.feitico == "" and i._visual.get_children().all(func(x): return x.is_queued_for_deletion() or not x.has_meta("enfeite")), "gelo derrete")
	await _palco("mauro")
	i = _bicho(Vector3(0, 0, -4))
	outro_i = _bicho(Vector3(8, 0, -4))
	outro_i.efeitos.por("cego", 30.0)
	outro_i.rota.clear()
	await _poder(1)
	de = p.global_position
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(1, 0)
	p.comando.correr = true
	await _espera(1.6)
	_confere(p.controla == i and p.global_position.distance_to(de) < 0.2 and i.global_position.distance_to(_arena + Vector3(0, 0, -4)) > 4.0 and outro_i._caido, "Controle dirige o inspetor e derruba outro", "andou %.1f m" % i.global_position.distance_to(_arena + Vector3(0, 0, -4)))
	await _foto("71_controle", 0.3, -0.15)
	p.comando.mover = Vector2.ZERO
	await _usa()
	_confere(p.controla == null and not i.efeitos.tem("controlado"), "E larga o controle")
	await _palco("mauro")
	await _poder(2)
	p.comando.mover = Vector2(1, 0)
	await _espera(1.8)
	v = Vector2(p.velocity.x, p.velocity.z).length()
	_confere(v > 9.0 and p.folego == 100.0, "Prancha surfa no asfalto", "%.1f m/s" % v)
	await _foto("72_prancha", 0.5, -0.15)

	# Souza
	await _palco("souza")
	i = _bicho(Vector3(0, 0, -5))
	await _poder(0)
	await _espera(2.0)
	_confere(po.loucura > 0.9 and i.global_position.distance_to(p.global_position) > 9.0, "Loucura alucina a cidade e perde o inspetor")
	await _foto("73_loucura", 0.5, -0.1)
	await _espera(6.6)
	_confere(po.loucura < 0.05, "Loucura passa", po.loucura)
	await _palco("souza")
	i = _bicho(Vector3(0, 0, -5))
	g = _pedestre(Vector3(3, 0, 0))
	await _poder(1)
	await _espera(2.5)
	_confere(g.medo > 4.0 and i.global_position.distance_to(p.global_position) > 9.0, "Espantar põe todo mundo para correr")
	await _palco("souza")
	i = _bicho(Vector3(0, 0, -9))
	p.vida = 40.0
	await _poder(2)
	_confere(p.vida == 75.0, "Aura de fome suga energia", p.vida)
	de = i.global_position
	await _espera(1.0)
	_confere(i.global_position.distance_to(de) < 2.4 and i.global_position.distance_to(de) > 0.8, "inspetor com fome anda devagar", "%.1f m em 1 s" % i.global_position.distance_to(de))
	_confere(feitos.size() == 29, "o robô usou os 29 poderes", feitos.size())

	# regras gerais
	await _palco("enzo")
	await _poder(0)
	var resta := po.falta(p, 0)
	p.comando.poder = 0
	await _espera(1.0)
	_confere(resta > 13.0 and absf(resta - 1.0 - po.falta(p, 0)) < 0.1, "recarga conta e segura o poder", "%.1f s" % po.falta(p, 0))
	jogo.trocar("jojo")
	jogo.trocar("enzo")
	_confere(po.falta(p, 0) > 10.0 and not p.efeitos.tem("folego"), "trocar de personagem não zera a recarga")
	await _palco("jojo")
	jogo.local.set_physics_process(true)
	var teclas := 0
	for t in [KEY_Q, KEY_R, KEY_V]:
		for liga in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = t
			e.pressed = liga
			Input.parse_input_event(e)
			await _espera(0.1)
		teclas += int(po.falta(p, teclas) > 5.0)
	jogo.local.set_physics_process(false)
	_confere(teclas == 3, "Q, R e V chegam pelo Comando", teclas)
	await _espera(0.1)
	await _foto("74_poderes_na_tela", 0.4, -0.15)
	await _palco("kevin")
	c = jogo.transito.criar("hatch", _arena + Vector3(2.5, 0.2, 0), 0.0)
	p.entrar(c)
	_confere(not await _poder(2), "no carro não usa poder")
	p.sair()
	await _palco("dias")
	await _poder(0)
	await _espera(0.5)
	Partida.abrir_cena("capacete_inicio" if Partida.cenas.has("capacete_inicio") else Partida.cenas.keys()[0])
	await _espera(0.2)
	_confere(not p.efeitos.tem("voando") and po._agora.is_empty() and not jogo.tela._poderes.visible, "cutscene encerra os poderes")
	while Partida.cena != "":
		p.comando.pular = true
		await _espera(0.1)
	await _palco("danilo")
	# dois ao mesmo tempo: nada disso pode ser só do primeiro jogador
	outro = Personagem.new()
	outro.id = "souza"
	jogo.add_child(outro)
	outro.global_position = _arena + Vector3(4, 0.2, 0)
	i = _bicho(Vector3(0, 0, -6))
	outro.comando.poder = 1
	await _espera(0.1)
	_confere(po.falta(outro, 1) > 5.0 and po.falta(p, 1) == 0.0 and i.efeitos.tem("fugindo"), "outro personagem também usa poder", "recargas %.1f e %.1f" % [po.falta(outro, 1), po.falta(p, 1)])
	outro.queue_free()
	await _palco("danilo")

func _bicho(longe: Vector3) -> Inspetor:
	## Inspetor de teste, acordado, virado para o jogador.
	var i := Inspetor.new()
	i.na_rua = true
	i.rota = [_arena + Vector3(-14, 0.2, 0), _arena + Vector3(14, 0.2, 0)]
	jogo.add_child(i)
	i.global_position = _arena + longe + Vector3(0, 0.2, 0)
	i.rotation.y = atan2(longe.x, longe.z)
	i.reset_physics_interpolation()
	i.acordar()
	return i

func _pedestre(longe: Vector3) -> Dictionary:
	jogo.gente.criar(_quadra, _lado, "gente_%d" % randi_range(1, 12), 0.0)
	var g: Dictionary = jogo.gente.lista[-1]
	g.fora = _arena + longe - jogo.gente._lugar(_quadra, _lado)[0]
	g.no.global_position = _arena + longe
	return g

func _palco(id: String) -> void:
	## Rua vazia, jogador inteiro no meio, sem recarga nem efeito do teste anterior.
	jogo.poderes.encerrar_tudo()
	jogo.poderes._recarga.clear()
	for i in get_tree().get_nodes_in_group("inimigos"):
		if i != jogo.inspetor:
			i.free()
	for g in jogo.gente.lista:
		g.no.free()
	jogo.gente.lista.clear()
	for m in get_tree().get_nodes_in_group("minis") + get_tree().get_nodes_in_group("circulos"):
		m.free()
	_limpar_rua(_arena, 60.0)
	var p := jogo.jogador
	p.vestir(id)
	p.comando = Comando.new()
	p.vida = 100.0
	p.folego = 100.0
	p._cansado = false
	Partida.procurado = 0.0
	_por(_arena)
	await _espera(0.4)

func _poder(qual: int, id := "") -> bool:
	if id != "":
		await _palco(id)
	jogo.jogador.comando.poder = qual
	await _espera(0.07)
	return jogo.poderes.falta(jogo.jogador, qual) > 2.0
