extends Poder
## Souza, o sumido.

func loucura(p: Personagem, d: Dictionary) -> String:
	## A cidade ondula e troca de cor; nenhum inspetor sabe para onde ir.
	poderes.alucinar(d.dura)
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("fugindo", d.dura, p)
	jogo.transito.cegas = maxf(jogo.transito.cegas, d.dura)
	onda(p, 12.0, Color(0.8, 0.3, 1.0))
	return ""

func espantar(p: Personagem, d: Dictionary) -> String:
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("fugindo", d.dura, p)
		i._tonto = maxf(i._tonto, d.tonto)
		i._empurrao = para_fora(p, i) * d.empurra
	jogo.gente.assustar(p.global_position, d.raio, d.dura)
	Enfeite.letra(p, "6 7", Color(1.0, 0.8, 0.3), 1.5)
	onda(p, d.raio, Color(1.0, 0.45, 0.25))
	return ""

func fome(p: Personagem, d: Dictionary) -> String:
	## Suga a energia de quem persegue.
	var r := poderes.inimigos(p.global_position, d.raio)
	for i in r:
		i.enfeiticar("lento", d.dura, p)
	p.vida = minf(100.0, p.vida + d.cura + d.cura_cada * r.size())
	p.folego = 100.0
	p._cansado = false
	Enfeite.letra(p, "+", Color(0.8, 0.4, 1.0))
	onda(p, d.raio, Color(0.6, 0.25, 0.85))
	return ""
