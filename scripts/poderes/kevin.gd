extends Poder
## Kevin, motorista. Tem um fusca e uma moto, que vêm até ele.

var _meus := {}   ## "quem/tipo" -> Carro

func fusca(p: Personagem, d: Dictionary) -> String:
	return _chamar(p, d)

func moto(p: Personagem, d: Dictionary) -> String:
	return _chamar(p, d)

func _chamar(p: Personagem, d: Dictionary) -> String:
	var chave := "%d/%s" % [p.get_instance_id(), d.carro]
	var c: Carro = _meus[chave] if is_instance_valid(_meus.get(chave)) else null
	if c and (c.motorista or not c.passageiros.is_empty()):
		return "Já tem gente usando."
	Carro.carregar()
	var onde := _vaga(p, Carro.tipos[d.carro], c)
	if onde == Vector3.INF:
		return "Não cabe um carro aqui."
	if not c:
		c = jogo.transito.criar(d.carro, onde, p.comando.olhar)
		_meus[chave] = c
	c.global_position = onde
	c.rotation = Vector3(0, p.comando.olhar, 0)
	c.velocidade = 0.0
	c.lateral = 0.0
	c.velocity = Vector3.ZERO
	c.reset_physics_interpolation()
	Enfeite.onda(jogo, onde, 3.0, Color(0.95, 0.95, 0.9))
	return ""

func _vaga(p: Personagem, dados: Dictionary, ele: Carro) -> Vector3:
	## Lugar plano e vazio perto, com o tamanho do carro.
	if jogo.gente.dentro_do_colegio(p.global_position):
		return Vector3.INF
	var espaco := p.get_world_3d().direct_space_state
	var forma := BoxShape3D.new()
	forma.size = Vector3(dados.W + 0.3, 1.2, dados.L + 0.3)
	var cabe := PhysicsShapeQueryParameters3D.new()
	cabe.shape = forma
	cabe.collision_mask = 1 | 2 | 4 | 8 | 16
	if ele:
		cabe.exclude = [ele.get_rid()]
	for longe in [2.4, 3.4, 4.6, 6.0, 8.0]:
		for k in [1, -1, 0, 2, -2, 3, -3, 4]:
			var q: Vector3 = p.global_position + Vector3.FORWARD.rotated(Vector3.UP, p.comando.olhar - k * PI / 4) * longe
			var chao := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.6, 0), q + Vector3(0, -1.5, 0), 1))
			if not chao or chao.normal.y < 0.95:
				continue
			cabe.transform = Transform3D(Basis(Vector3.UP, p.comando.olhar), chao.position + Vector3(0, 0.95, 0))
			if espaco.intersect_shape(cabe, 1).is_empty():
				return chao.position + Vector3(0, 0.15, 0)
	return Vector3.INF

func valhalla(p: Personagem, d: Dictionary) -> String:
	var ouro := Enfeite.cor(Color(1.0, 0.8, 0.25, 0.28))
	for a in poderes.turma(p, d.raio):
		a.folego = 100.0
		a._cansado = false
		Enfeite.cobrir(a._visual, ouro)
		poderes.durante(a, d, ["protegido", "rapido", "folego"], Callable(), func(): Enfeite.descobrir(a._visual, ouro))
	derrubar(p, d, d.raio)
	onda(p, d.raio, Color(1.0, 0.8, 0.25))
	return ""
