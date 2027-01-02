extends Poder
## Negueba, dançarino.

func rebolar(p: Personagem, d: Dictionary) -> String:
	## Todo mundo dança. Se ele sair andando, para de dançar, mas os outros continuam.
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("dancando", d.inspetores, p)
	for g in jogo.gente.perto(p.global_position, d.raio):
		jogo.gente.enfeiticar(g, "dancando", d.pedestres, p)
	var t := [0.0]
	poderes.durante(p, d, ["dancando", "passinho"], func(dt: float) -> bool:
		t[0] += dt
		if t[0] > Animador.BATIDA * 4.0:  # a cada compasso da música dele
			t[0] -= Animador.BATIDA * 4.0
			onda(p, 3.0, Color.from_hsv(randf(), 0.6, 1.0))
		return p.comando.mover.length() < 0.3)
	onda(p, d.raio, Color(1.0, 0.4, 0.85))
	return ""

func bundada(p: Personagem, d: Dictionary) -> String:
	## Avança de costas; onde parar, derruba inspetor, assusta gente e empurra carro vazio.
	p.bundada()
	poderes.durante(p, {"dura": 0.38}, ["protegido"], Callable(), func():
		derrubar(p, d, d.raio)
		Interiores.destrancar_perto(p.get_tree(), p.global_position, 2.6, "bundada")
		for g in jogo.gente.perto(p.global_position, 1.8):
			jogo.gente.levar_golpe(g.no, para_fora(p, g.no), p)
		for c: Carro in p.get_tree().get_nodes_in_group("carros"):
			if not c.motorista and not c.do_transito and not c in jogo.transito.viaturas and not jogo.transito._ia.has(c) and c.global_position.distance_to(p.global_position) < 4.0:
				c.empurrar(para_fora(p, c) * d.carro, p.global_position)
		onda(p, d.raio, Color(1.0, 0.6, 0.35))
		jogo.sons.tocar("batida", 0.6, 0.7))
	return ""

func inveja(p: Personagem, d: Dictionary) -> String:
	## A rua paga por uma foto e os inspetores vão embora com raiva.
	var pagou := 0
	for g in jogo.gente.perto(p.global_position, d.raio):
		pagou += int(d.paga)
		Enfeite.letra(g.no, "R$ %d" % int(d.paga), Color(0.6, 0.95, 0.5), 1.6)
	Partida.dinheiro += pagou
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("fugindo", d.dura, p)
	onda(p, d.raio, Color(0.5, 1.0, 0.4))
	return ""
