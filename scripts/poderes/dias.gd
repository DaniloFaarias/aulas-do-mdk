extends Poder
## Dias, homem-mosca, e a aranha dele.

func asas(p: Personagem, d: Dictionary) -> String:
	## Voa e leva o amigo mais perto.
	var amigo: Personagem = null
	for a in poderes.turma(p, d.raio):
		if a != p and not a.carro and a.vida > 0.0 and not is_instance_valid(a.levado_por) and not a.efeitos.tem("voando") and not a.controla:
			if not amigo or a.global_position.distance_to(p.global_position) < amigo.global_position.distance_to(p.global_position):
				amigo = a
	if amigo:
		amigo.levado_por = p
	poderes.durante(p, d, ["voando"], Callable(), func():
		p._anim.inclina = Vector2.ZERO
		if is_instance_valid(amigo):
			amigo.levado_por = null)
	onda(p, 2.0, Color(0.7, 0.9, 0.6))
	return ""

func liga(p: Personagem, d: Dictionary) -> String:
	## A aranha corre até o inspetor mais perto e enrola ele na teia.
	var r := poderes.inimigos(p.global_position, d.raio).filter(func(i): return not i.efeitos.tem("preso"))
	if r.is_empty():
		return d.fala_falha
	var i: Inspetor = r[0]
	i.enfeiticar("preso", d.dura, p)
	var a := _aranha()
	a.position = p.global_position
	jogo.add_child(a)
	a.look_at(Vector3(i.global_position.x, a.position.y, i.global_position.z) + Vector3(0.001, 0, 0))
	var perto := i.global_position - para_fora(p, i) * 0.9
	var t := a.create_tween()
	t.tween_property(a, "position", perto, clampf(perto.distance_to(a.position) / 22.0, 0.1, 0.8))
	t.tween_interval(d.dura - 1.0)  # fica de guarda
	t.tween_property(a, "scale", Vector3.ONE * 0.02, 0.2)
	t.tween_callback(a.queue_free)
	return ""

func _aranha() -> Node3D:
	var n := Node3D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := Enfeite.cor(Color(0.16, 0.12, 0.2), false)
	Enfeite.peca(n, Enfeite.bola(0.24), m, Vector3(0, 0.36, 0.2), Vector3.ZERO, Vector3(1, 0.85, 1.2))
	Enfeite.peca(n, Enfeite.bola(0.15), m, Vector3(0, 0.34, -0.14))
	for l in [-1.0, 1.0]:
		Enfeite.peca(n, Enfeite.bola(0.045), Enfeite.cor(Color(1.0, 0.25, 0.2)), Vector3(l * 0.06, 0.40, -0.26))
		for k in 4:
			var z := -0.12 + k * 0.1
			var a: float = l * (0.5 - k * 0.33)
			Enfeite.peca(n, Enfeite.caixa(Vector3(0.36, 0.035, 0.035)), m, Vector3(l * 0.26, 0.42, z - a * l * 0.1), Vector3(0, a, l * 0.5))
			Enfeite.peca(n, Enfeite.caixa(Vector3(0.035, 0.5, 0.035)), m, Vector3(l * 0.46, 0.25, z - a * l * 0.22), Vector3(0, a, l * 0.2))
	return n
