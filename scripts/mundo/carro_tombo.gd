class_name CarroTombo
extends Node3D
## O carro que capota. Enquanto rola, um corpo rígido com o peso dele manda na posição; quando sossega,
## vira de novo um Carro, deitado, até alguém chegar a pé e desvirar com E (grupo "usaveis").

const LEVANTA := 0.9         ## segundos para desvirar

var alcance := 3.0
var _carro: Carro
var _corpo: RigidBody3D
var _t := 0.0
var _calmo := 0.0
var _v := Vector3.ZERO       ## velocidade do quadro anterior, para achar as pancadas
var _dentro: Array[Personagem] = []
var _de: Transform3D
var _ate: Transform3D
var _desvira := -1.0

func _init(c: Carro) -> void:
	_carro = c
	alcance = 2.9 + c.dados.L * 0.25  # vence sempre a distância de entrar no carro

func rolando() -> bool:
	return _corpo != null

func ocupado() -> bool:
	return _corpo != null or _desvira >= 0.0

func velocidade() -> Vector3:
	return _corpo.linear_velocity if _corpo else Vector3.ZERO

func rolar(v: Vector3, giro: Vector3) -> void:
	var d := _carro.dados
	_corpo = RigidBody3D.new()
	_corpo.top_level = true
	_corpo.collision_layer = 8
	_corpo.collision_mask = 1 | 8
	_corpo.mass = 900.0 * d.peso
	_corpo.continuous_cd = true
	_corpo.angular_damp = 0.6
	_corpo.gravity_scale = 1.6
	var m := PhysicsMaterial.new()
	m.friction = 0.55
	m.bounce = 0.12
	_corpo.physics_material_override = m
	var cintura: float = lerpf(d.roda, d.teto, 0.62)
	for q in [[Vector3(d.W * 0.98, cintura - 0.12, d.L * 0.97), 0.12 + (cintura - 0.12) / 2, 0.0], [Vector3(d.W * 0.74, d.teto - cintura, d.L * 0.42), (cintura + d.teto) / 2, 0.15]]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[0]
		c.shape = b
		c.position = Vector3(0, q[1], d.meio + q[2])
		_corpo.add_child(c)
	add_child(_corpo)
	_corpo.global_transform = _carro.global_transform.orthonormalized()
	_corpo.linear_velocity = v
	_corpo.angular_velocity = giro
	_corpo.reset_physics_interpolation()
	_v = v
	_t = 0.0
	_calmo = 0.0
	_dentro = _carro.quem_esta()
	_carro.collision_layer = 0
	_carro.collision_mask = 0

func passo(dt: float) -> void:
	_soltar_quem_saiu()
	if _desvira >= 0.0:
		_levantar(dt)
		return
	_t += dt
	_carro.global_transform = _corpo.global_transform.orthonormalized()
	var bate := (_corpo.linear_velocity - _v).length()
	_v = _corpo.linear_velocity
	if bate > 1.5:
		_carro.tranco = maxf(_carro.tranco, bate * 1.6)
	_calmo = _calmo + dt if _v.length() < 0.5 and _corpo.angular_velocity.length() < 0.5 else 0.0
	if _calmo > 0.35 or _t > 7.0 or _carro.global_position.y < -30.0:
		_sossegar()

func _sossegar() -> void:
	_corpo.queue_free()
	_corpo = null
	_carro.collision_layer = 8
	_carro.collision_mask = 1 | 8
	if _carro.global_basis.y.y > 0.7:  # deu a volta inteira e caiu em pé
		_carro.de_pe()
	else:
		add_to_group("usaveis")

func deitado(dt: float) -> void:
	## Parado de lado ou de rodas para cima. Se empurram, arrasta no chão.
	_soltar_quem_saiu()
	var v := _carro.plano()
	if v.length() < 0.05:
		return
	_carro.velocity = v + Vector3.DOWN * 2.0
	_carro.move_and_slide()
	_carro._mudar_plano(v.move_toward(Vector3.ZERO, 9.0 * dt))

# ---------- desvirar ----------

func dica(_quem: Personagem) -> String:
	return "desvirar: " + _carro.dados.nome if _carro.capotado and not ocupado() else ""

func usar(quem: Personagem) -> void:
	if dica(quem) == "":
		return
	var meio := Vector3(0, _carro.dados.teto / 2, _carro.dados.meio)
	var centro := _carro.global_transform * meio
	var f := -_carro.global_basis.z
	f.y = 0.0
	if f.length() < 0.3:
		f = _carro.global_basis.y
		f.y = 0.0
	var b := Basis.looking_at(f.normalized())
	var chao := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(centro + Vector3(0, 0.5, 0), centro + Vector3(0, -6, 0), 1))
	_de = _carro.global_transform.orthonormalized()
	_ate = Transform3D(b, Vector3(centro.x, (chao.position.y if chao else centro.y - meio.y) + 0.06, centro.z) - b * Vector3(0, 0, meio.z))
	_desvira = 0.0
	_carro.collision_layer = 0
	_carro.collision_mask = 0
	remove_from_group("usaveis")
	quem.conjurar()

func _levantar(dt: float) -> void:
	_desvira = minf(1.0, _desvira + dt / LEVANTA)
	var meio := Vector3(0, _carro.dados.teto / 2, _carro.dados.meio)
	var k := smoothstep(0.0, 1.0, _desvira)
	var b := Basis(_de.basis.get_rotation_quaternion().slerp(_ate.basis.get_rotation_quaternion(), k))
	var centro := (_de * meio).lerp(_ate * meio, k) + Vector3(0, sin(PI * k) * _carro.dados.W * 0.28, 0)
	_carro.global_transform = Transform3D(b, centro - b * meio)
	if _desvira >= 1.0:
		_desvira = -1.0
		_carro.collision_layer = 8
		_carro.collision_mask = 1 | 8
		_carro.de_pe()
		for p: Personagem in get_tree().get_nodes_in_group("personagens"):
			var l := _carro.global_transform.affine_inverse() * p.global_position
			if not p.carro and absf(l.x) < _carro.dados.W / 2 + 0.3 and absf(l.z - _carro.dados.meio) < _carro.dados.L / 2 + 0.3 and absf(l.y) < 2.0:
				_por_do_lado(p)

# ---------- quem sai ----------

func _soltar_quem_saiu() -> void:
	## Personagem.sair() supõe o carro em pé: de lado, a pessoa sairia dentro do chão. Aqui ela vai para um lugar livre.
	var agora := _carro.quem_esta()
	for p in _dentro:
		if is_instance_valid(p) and not p.carro and not p in agora:
			_por_do_lado(p)
	_dentro = agora

func _por_do_lado(p: Personagem) -> void:
	var d := _carro.dados
	var centro := _carro.global_transform * Vector3(0, d.teto / 2, d.meio)
	var f := _carro.global_basis.z
	f.y = 0.0
	f = f.normalized() if f.length() > 0.3 else Vector3.BACK
	var s := f.cross(Vector3.UP)
	var longe: float = maxf(d.W, d.teto) / 2 + 0.6
	var espaco := get_world_3d().direct_space_state
	for q in [-s * longe, s * longe, -s * longe + f * 1.3, s * longe - f * 1.3, f * (d.L / 2 + 0.7), -f * (d.L / 2 + 0.7), -s * (longe + 1.2), s * (longe + 1.2)]:
		var h := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(centro + q + Vector3(0, 1.0, 0), centro + q + Vector3(0, -4, 0), 1 | 16))
		if not h:
			continue
		var cabe := PhysicsShapeQueryParameters3D.new()
		cabe.shape = SphereShape3D.new()
		cabe.shape.radius = 0.3
		cabe.collision_mask = 1 | 8 | 16
		cabe.transform.origin = h.position + Vector3(0, 0.9, 0)
		if espaco.intersect_shape(cabe, 1).is_empty() and not espaco.intersect_ray(PhysicsRayQueryParameters3D.create(centro, h.position + Vector3(0, 0.9, 0), 1)):
			_mover(p, h.position + Vector3(0, 0.1, 0))
			return
	_mover(p, centro + Vector3(0, d.W, 0))  # apertado: sobe em cima

func _mover(p: Personagem, q: Vector3) -> void:
	p.global_position = q
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
