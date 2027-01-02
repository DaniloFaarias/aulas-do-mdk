extends Poder
## Enzo, o fôlego da turma.

func cebola(p: Personagem, d: Dictionary) -> String:
	for a in poderes.turma(p, d.raio):
		a.folego = 100.0
		a._cansado = false
		poderes.durante(a, d, ["folego"])
		Enfeite.letra(a, "+", Color(0.5, 0.9, 1.0))
	var n := Enfeite.peca(p, Enfeite.bola(0.17), Enfeite.cor(Color(0.72, 0.42, 0.62), false), Vector3(0, 2.05, 0))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.03, 0.16, 0.03)), Enfeite.cor(Color(0.45, 0.65, 0.3), false), Vector3(0, 0.2, 0))
	var t := n.create_tween()
	t.tween_interval(0.5)
	t.tween_property(n, "scale", Vector3.ONE * 0.05, 0.35)  # comeu
	t.tween_callback(n.queue_free)
	onda(p, d.raio, Color(0.7, 0.5, 0.9))
	return ""

func giro(p: Personagem, d: Dictionary) -> String:
	derrubar(p, d, d.raio)
	if p.fadinha:
		p.fadinha.rodopiar(0.9)
	for g in jogo.gente.perto(p.global_position, 2.0):
		jogo.gente.assustar(g.no.global_position, 1.0)
	var t := [0.0]
	var lamina := Enfeite.peca(p, Enfeite.roda(1.0, 1.25), Enfeite.cor(Color(0.6, 0.95, 1.0, 0.5)), Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1, 0.25, 1))
	poderes.durante(p, {"dura": 0.6}, [], func(dt: float) -> bool:
		t[0] += dt
		p._visual.rotation.y = PI + smoothstep(0.0, 1.0, t[0] / 0.6) * TAU * 3.0
		lamina.scale = Vector3(1.0 + t[0] * 2.0, 0.25, 1.0 + t[0] * 2.0)
		return true, func():
		p._visual.transform = EM_PE
		lamina.queue_free())
	onda(p, d.raio, Color(0.5, 0.95, 1.0))
	return ""

func ficar_seco(p: Personagem, d: Dictionary) -> String:
	## Corre muito e nada pega; no fim, sobra zero de fôlego.
	p.folego = 100.0
	p._cansado = false
	p._visual.scale = Vector3(0.55, 1.06, 0.55)
	poderes.durante(p, d, ["protegido", "rapido", "folego"], Callable(), func():
		p._visual.scale = Vector3.ONE
		p.gastar_folego())
	onda(p, 2.5, Color(0.95, 0.8, 0.4))
	return ""
