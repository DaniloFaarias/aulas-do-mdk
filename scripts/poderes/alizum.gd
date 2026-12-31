extends Poder
## Alizum, exorcista.

func exorcizar(p: Personagem, d: Dictionary) -> String:
	for i in poderes.inimigos(p.global_position, d.raio):
		var luz := Enfeite.peca(jogo, _coluna(0.55), Enfeite.cor(Color(1.0, 0.95, 0.7, 0.55)), i.global_position + Vector3(0, 5, 0))
		var t := luz.create_tween()
		t.tween_property(luz, "scale", Vector3(0.02, 1, 0.02), 0.8)
		t.tween_callback(luz.queue_free)
		i.enfeiticar("banido", d.dura, p)
	onda(p, d.raio, Color(1.0, 0.95, 0.65))
	return ""

func forca_maior(p: Personagem, d: Dictionary) -> String:
	## Reaparece no ponto livre mais longe para onde a câmera olha.
	var onde := _livre(p, d.longe)
	if onde == Vector3.INF:
		return d.fala_falha
	onda(p, 1.6, Color(0.7, 0.5, 1.0))
	p.global_position = onde
	p.velocity = Vector3.ZERO
	p._largar_acao()
	p.rotation.y = p.comando.olhar
	p.reset_physics_interpolation()
	onda(p, 1.6, Color(0.7, 0.5, 1.0))
	return ""

func biblia(p: Personagem, d: Dictionary) -> String:
	## Círculo no chão onde inspetor não entra. Fica no lugar, mesmo se o Alizum sair.
	var c := Node3D.new()
	c.set_meta("raio", float(d.raio))
	c.position = p.global_position
	c.add_to_group("circulos")
	jogo.add_child(c)
	var ouro := Enfeite.cor(Color(1.0, 0.85, 0.35))
	Enfeite.peca(c, Enfeite.roda(d.raio - 0.09, d.raio), ouro, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	Enfeite.peca(c, Enfeite.roda(d.raio - 0.62, d.raio - 0.57), ouro, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	for k in 4:  # cruz por dentro
		Enfeite.peca(c, Enfeite.caixa(Vector3(0.07, 0.02, d.raio - 0.6)), ouro, Vector3(0, 0.04, 0).rotated(Vector3.UP, 0) + Vector3(sin(k * PI / 2), 0, cos(k * PI / 2)) * (d.raio - 0.6) / 2, Vector3(0, k * PI / 2, 0))
	var livro := Node3D.new()
	livro.position.y = 2.5  # acima da cabeça
	c.add_child(livro)
	for l in [-1.0, 1.0]:
		Enfeite.peca(livro, Enfeite.caixa(Vector3(0.3, 0.03, 0.42)), Enfeite.cor(Color(0.35, 0.16, 0.12), false), Vector3(l * 0.15, 0, 0), Vector3(0.5, 0, l * 0.25))
		Enfeite.peca(livro, Enfeite.caixa(Vector3(0.26, 0.04, 0.37)), Enfeite.cor(Color(0.96, 0.93, 0.82)), Vector3(l * 0.14, 0.03, 0), Vector3(0.5, 0, l * 0.25))
	Enfeite.peca(c, _coluna(d.raio), Enfeite.cor(Color(1.0, 0.9, 0.5, 0.07)), Vector3(0, 1.2, 0), Vector3.ZERO, Vector3(1, 0.24, 1))
	var t := c.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(livro, "rotation:y", TAU * 3.0, d.dura)
	t.tween_callback(c.queue_free)
	c.reset_physics_interpolation()
	return ""

func _coluna(raio: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = raio
	m.bottom_radius = raio
	m.height = 10.0
	m.cap_top = false
	m.cap_bottom = false
	return m

func _livre(p: Personagem, longe: float) -> Vector3:
	var espaco := p.get_world_3d().direct_space_state
	var f := Vector3.FORWARD.rotated(Vector3.UP, p.comando.olhar)
	var t := jogo.cidade.tamanho()
	var forma := CapsuleShape3D.new()
	forma.radius = 0.34
	forma.height = 1.6
	var cabe := PhysicsShapeQueryParameters3D.new()
	cabe.shape = forma
	cabe.collision_mask = 1 | 4 | 8 | 16
	while longe >= 2.0:
		var q := p.global_position + f * longe
		longe -= 0.5
		if q.x < -23.0 or q.z < -23.0 or q.x > t.x + 23.0 or q.z > t.y + 23.0:
			continue  # não sai da cidade
		var chao := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.4, 0), q + Vector3(0, -1.5, 0), 1))
		if not chao or chao.normal.y < 0.8:
			continue
		cabe.transform.origin = chao.position + Vector3(0, 0.95, 0)
		if espaco.intersect_shape(cabe, 1).is_empty():
			return chao.position + Vector3(0, 0.05, 0)
	return Vector3.INF
