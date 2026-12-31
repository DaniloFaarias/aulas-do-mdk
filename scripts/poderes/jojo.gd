extends Poder
## Jojo, médico.

func curar(p: Personagem, d: Dictionary) -> String:
	for a in poderes.turma(p, d.raio):
		a.vida = 100.0
		Enfeite.letra(a, "+", Color(0.45, 1.0, 0.5), 1.5)
	onda(p, d.raio, Color(0.35, 1.0, 0.45))
	return ""

func abandono(p: Personagem, d: Dictionary) -> String:
	return sumir(p, d)

func musculos(p: Personagem, d: Dictionary) -> String:
	## Quem encosta voa.
	var brilho := Enfeite.cor(Color(1.0, 0.55, 0.2, 0.25))
	Enfeite.cobrir(p._visual, brilho)
	p._visual.scale = Vector3(1.38, 1.12, 1.3)
	poderes.durante(p, d, ["protegido"], func(_dt: float) -> bool:
		for i in poderes.inimigos(p.global_position, d.raio):
			if not i._caido:
				i.derrubar(3.0, para_fora(p, i) * d.empurra)
				jogo.sons.tocar("batida", 0.5, 0.8)
		return true, func():
		Enfeite.descobrir(p._visual, brilho)
		p._visual.scale = Vector3.ONE)
	onda(p, 3.0, Color(1.0, 0.55, 0.2))
	return ""
