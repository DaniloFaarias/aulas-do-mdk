extends Poder
## Mauro, gamer surfista.

func iogurte(p: Personagem, d: Dictionary) -> String:
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("congelado", d.dura, p)
	for g in jogo.gente.perto(p.global_position, d.raio):
		jogo.gente.enfeiticar(g, "congelado", d.dura, p)
	onda(p, d.raio, Color(0.6, 0.9, 1.0))
	return ""

func controle(p: Personagem, d: Dictionary) -> String:
	## O Comando dele passa a mover o inspetor. O corpo fica parado: se apanhar, a conexão cai.
	var r := poderes.inimigos(p.global_position, d.raio)
	if r.is_empty():
		return d.fala_falha
	var i := r[0]
	i.enfeiticar("controlado", d.dura, p)
	p.controla = i
	p._anim.parado = "telefone"
	var antes := p.vida
	poderes.durante(p, d, ["controlando"], func(_dt: float) -> bool:
		if not is_instance_valid(i) or not i.efeitos.tem("controlado") or p.vida < antes:
			return false
		for o in poderes.inimigos(i.global_position, 1.4):  # encostou, derrubou
			if o != i and not o._caido:
				o.derrubar(5.0, para_fora(i, o) * d.empurra)
				jogo.sons.tocar("batida", 0.5, 0.8)
		return true, func():
		p.controla = null
		p._anim.parado = "parado"
		if is_instance_valid(i):
			i.efeitos.tirar("controlado"))
	onda(p, 2.0, Color(0.3, 1.0, 0.5))
	return ""

func prancha(p: Personagem, d: Dictionary) -> String:
	var n := Node3D.new()
	Enfeite.peca(n, Enfeite.bola(0.5), Enfeite.cor(Color(0.98, 0.78, 0.25), false), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(0.62, 0.09, 2.0))
	Enfeite.peca(n, Enfeite.bola(0.5), Enfeite.cor(Color(0.15, 0.55, 0.75), false), Vector3(0, 0.035, 0), Vector3.ZERO, Vector3(0.14, 0.085, 1.85))
	p.add_child(n)
	poderes.durante(p, d, ["surfando", "folego"], func(_dt: float) -> bool:
		n.rotation.z = p._anim.inclina.y * 0.8
		return true, n.queue_free)
	onda(p, 2.0, Color(0.3, 0.75, 1.0))
	return ""
