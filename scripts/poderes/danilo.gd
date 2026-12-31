extends Poder
## Danilo, hacker.

func hackear(p: Personagem, d: Dictionary) -> String:
	## Apaga a cidade: inspetor e viatura perdem todo mundo de vista.
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("cego", d.dura, p)
	jogo.transito.cegas = d.dura
	poderes.apagar_luzes(d.dura)
	Interiores.destrancar_perto(p.get_tree(), p.global_position, 9.0, "hack")
	onda(p, 9.0, Color(0.3, 1.0, 0.5))
	return ""

func feromonios(p: Personagem, d: Dictionary) -> String:
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("encantado", d.dura, p)
	for g in jogo.gente.perto(p.global_position, d.raio):
		jogo.gente.enfeiticar(g, "encantado", d.dura, p)
	Enfeite.letra(p, "♥", Color(1.0, 0.45, 0.65), 2.0)
	onda(p, d.raio, Color(1.0, 0.45, 0.7))
	return ""

func abandono(p: Personagem, d: Dictionary) -> String:
	return sumir(p, d)
