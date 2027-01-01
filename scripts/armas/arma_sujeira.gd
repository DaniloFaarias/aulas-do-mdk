class_name ArmaSujeira
extends Node3D
## O que fica no chão depois: a nuvem de fedor e as bolinhas de gude. E o que o ovo e a bombinha fazem na hora.

const GUDES := 3           ## punhados no chão ao mesmo tempo
const NUVENS := 3

var armas: Armas
var tipo := ""
var raio := 1.0
var falta := 0.0
var _nevoa: CPUParticles3D
var _bolas: MultiMeshInstance3D
var _ja := {}              ## quem já escorregou -> quando pode de novo
var _t := 0.0

static func _nova(a: Armas, nome: String, p: Vector3, d: Dictionary, limite: int) -> ArmaSujeira:
	var velhas := a.get_tree().get_nodes_in_group("sujeira").filter(func(s): return s.tipo == nome and s.falta > 0.5)
	while velhas.size() >= limite:
		velhas.pop_front().falta = 0.5
	var s := ArmaSujeira.new()
	s.armas = a
	s.tipo = nome
	s.raio = d.raio
	s.falta = d.dura
	s.add_to_group("sujeira")
	a.add_child(s)
	s.global_position = s._no_chao(p)
	s.reset_physics_interpolation()
	return s

func _no_chao(p: Vector3) -> Vector3:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 6, 0), 1 | 16))
	return h.position if h else p

static func fedor(a: Armas, p: Vector3, d: Dictionary) -> void:
	var s := _nova(a, "fedor", p, d, NUVENS)
	s._nevoa = a.efeitos.nuvem(s, s.raio)
	a.efeitos.mancha(s.global_position, Vector3.UP, 1.3, Color(0.45, 0.75, 0.15))
	a._som_em(p, "vidro", 0.5)

static func gude(a: Armas, p: Vector3, v: Vector3, d: Dictionary) -> void:
	var s := _nova(a, "gude", p + Vector3(v.x, 0, v.z).limit_length(1.0) * 0.4, d, GUDES)
	s._ja = {}
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ArmaModelo.malha("gude_chao")
	mm.instance_count = 34
	var cores := [Color(0.1, 0.3, 0.8), Color(0.8, 0.12, 0.1), Color(0.95, 0.65, 0.1), Color(0.1, 0.55, 0.25), Color(0.85, 0.85, 0.9), Color(0.5, 0.15, 0.6)]
	for k in mm.instance_count:
		var onde := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * s.raio
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.8, 1.15)), Vector3(onde.x, 0.045, onde.y)))
		mm.set_instance_color(k, (cores[k % cores.size()] as Color).srgb_to_linear())
	s._bolas = MultiMeshInstance3D.new()
	s._bolas.multimesh = mm
	s.add_child(s._bolas)
	s._bolas.scale = Vector3(0.15, 1, 0.15)  # e se espalham
	s._bolas.create_tween().tween_property(s._bolas, "scale", Vector3.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	a._som_em(p, "gude", 0.5)
	a.barulho(p, d.barulho)

static func ovo(a: Armas, h: Dictionary, d: Dictionary, dono: Personagem) -> void:
	a._som_em(h.em, "ploft", 0.55, randf_range(0.9, 1.15))
	a.efeitos.poeira(h.em, h.normal, Color(1.0, 0.85, 0.35), 0.6)
	var o: Node3D = h.quem
	if o is Inspetor:
		sujar(o, "cabeca")
		o.enfeiticar("cego", 4.5, dono)
	elif o is Personagem:
		sujar(o, "cabeca")
	elif o.is_in_group("pedestres"):
		sujar(o, "cabeca")
		a.assustar(o.global_position, 0.6, 5.0)
	elif not o is Carro:
		a.efeitos.mancha(h.em, h.normal)
	if dono and (o is Inspetor or o is Personagem or o.is_in_group("pedestres")):
		a._estado(dono).acerto = 0.25
		a.acertou.emit(dono, o)
	a.barulho(h.em, d.barulho)  # o inspetor que não levou vem ver o que foi

static func sujar(quem: Node, junta: String) -> void:
	## Gema escorrendo na cara, por uns segundos.
	var j := quem.find_child(junta, true, false) as Node3D
	if not j or j.has_node("gema"):
		return
	var n := Node3D.new()
	n.name = "gema"
	j.add_child(n)
	for k in [[Vector3(0.02, 0.42, 0.36), 0.15, Color(0.97, 0.95, 0.86)], [Vector3(0.05, 0.45, 0.42), 0.085, Color(1.0, 0.68, 0.08)], [Vector3(-0.12, 0.28, 0.38), 0.07, Color(0.97, 0.95, 0.86)], [Vector3(0.10, 0.22, 0.38), 0.055, Color(1.0, 0.72, 0.12)]]:
		Enfeite.peca(n, Enfeite.bola(k[1]), Texturas.liso(k[2], 0.3), k[0], Vector3.ZERO, Vector3(1, 1.25, 0.45))
	var t := n.create_tween()
	t.tween_interval(6.0)
	t.tween_property(n, "scale", Vector3.ONE * 0.05, 0.6)
	t.tween_callback(n.queue_free)

static func estourar(a: Armas, p: Vector3, d: Dictionary, dono: Personagem) -> void:
	## Quem está colado cai sentado; quem está longe corre, e o inspetor vem ver.
	a.efeitos.estouro(p, d.raio)
	a._som_em(p, "estouro", 0.85)
	a.barulho(p, d.barulho, dono)
	for i in a.jogo.poderes.inimigos(p, d.raio):
		var v := i.global_position - p
		v.y = 0.0
		i.derrubar(3.0, v.normalized() * 6.0)
	for g in a.get_tree().get_nodes_in_group("pedestres"):
		var v: Vector3 = g.global_position - p
		v.y = 0.0
		if v.length() < 1.4:
			if g.has_method("levar_golpe"):
				g.levar_golpe(v.normalized(), false, dono)
			elif g.get_parent() is Gente:
				g.get_parent().levar_golpe(g, v.normalized(), dono)
	for q: Personagem in a.get_tree().get_nodes_in_group("personagens"):
		var v := q.global_position - p
		v.y = 0.0
		if v.length() < float(d.raio) * 0.6 and not q.intocavel() and not q.carro:
			q.levar_dano(d.vida)
			q._balancar(v.normalized() * 5.0)
	for c: Carro in a.get_tree().get_nodes_in_group("carros"):
		var v := c.global_position - p
		v.y = 0.0
		if v.length() < float(d.raio):
			c.empurrar(v.normalized() * 3000.0 / (float(c.dados.peso) * Carro.QUILOS), p)

func _physics_process(dt: float) -> void:
	_t += dt
	falta -= dt
	if falta <= 0.0:
		if _nevoa and _nevoa.emitting:  # a névoa que já saiu ainda se desfaz
			_nevoa.emitting = false
			remove_from_group("sujeira")
			get_tree().create_timer(3.4, false).timeout.connect(queue_free)
		elif not _nevoa:
			queue_free()
		return
	if Partida.cena != "":
		return
	if tipo == "fedor":
		_feder(dt)
	else:
		_derrubar_quem_pisa()

func _feder(dt: float) -> void:
	for i in armas.jogo.poderes.inimigos(global_position, raio):
		if not i.fora():
			i.enfeiticar("fugindo", 3.0, self)
	armas.assustar(global_position, raio + 1.5, 5.0)
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		if not p.carro and p.global_position.distance_to(global_position) < raio * 0.85:
			p.folego = maxf(0.0, p.folego - 42.0 * dt)  # ninguém corre prendendo a respiração

func _pisou(o: Vector3) -> bool:
	return Vector2(o.x - global_position.x, o.z - global_position.z).length() < raio and absf(o.y - global_position.y) < 0.6

func _escorregou(q: Node3D) -> bool:
	if _ja.get(q, -1.0) > _t:
		return false
	_ja[q] = _t + 9.0
	armas._som_em(q.global_position, "gude", 0.45, 1.15)
	armas.acertou.emit(null, q)
	return true

func _derrubar_quem_pisa() -> void:
	if _t < 0.35:
		return
	for i in armas.jogo.poderes.inimigos(global_position, raio + 1.0):
		if _pisou(i.global_position) and not i.fora() and Vector2(i.velocity.x, i.velocity.z).length() > 0.4 and _escorregou(i):
			i.derrubar(4.5, Vector3(i.velocity.x, 0, i.velocity.z).normalized() * 3.5)
	for g: Node3D in get_tree().get_nodes_in_group("pedestres"):
		if _pisou(g.global_position) and _escorregou(g):
			var d := g.global_basis.z
			if g.has_method("levar_golpe"):
				g.levar_golpe(d, false, null)
			elif g.get_parent() is Gente:
				g.get_parent().levar_golpe(g, d, null)
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		if not p.carro and p.is_on_floor() and _pisou(p.global_position) and Vector2(p.velocity.x, p.velocity.z).length() > 3.4 and _escorregou(p):
			p.escorregar()
