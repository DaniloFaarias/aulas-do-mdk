class_name Inspetor
extends CharacterBody3D
## O inspetor: patrulha, escuta, procura e persegue.

enum Estado { DORMINDO, PATRULHA, INVESTIGA, PERSEGUE }

const VISAO := 13.0
const V_PATRULHA := 1.25
const V_PERSEGUE := 4.6

var estado := Estado.DORMINDO
var na_rua := false  ## na rua ele anda em linha reta; no colégio usa os caminhos
var rota: Array[Vector3] = []
var presa: Personagem
var _visual: Node3D
var _anim: Animador
var _nav := NavigationAgent3D.new()
var _i := 0
var _perdeu := 0.0
var _espera := 0.0
var _golpe := 0.0
var _arma := -1.0        ## tempo até o braço descer; dá para esquivar
var _tonto := 0.0
var _caido := false
var _aguenta := 5        ## socos até cair
var _empurrao := Vector3.ZERO

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 4
	collision_mask = 1 | 8
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.28
	capsula.height = 1.9
	forma.shape = capsula
	forma.position.y = 0.96
	add_child(forma)
	_nav.path_desired_distance = 0.5
	_nav.target_desired_distance = 0.7
	_nav.radius = 0.35
	add_child(_nav)
	_visual = (load("res://assets/bonecos/inspetor.glb") as PackedScene).instantiate()
	_visual.rotation.y = PI
	_visual.scale = Vector3.ONE * 0.74
	add_child(_visual)
	_anim = Animador.new(_visual)
	_anim.parado = "zumbi"
	_anim.andar = "anda_formal"
	visible = false

func acordar() -> void:
	estado = Estado.PATRULHA
	visible = true

func ve(p: Personagem) -> bool:
	if p.vida <= 0.0 or p.carro or p.em_cena:
		return false
	var olho := global_position + Vector3(0, 1.8, 0)
	var dele := p.global_position + Vector3(0, 0.7 if p.comando.agachar else 1.4, 0)
	var d := olho.distance_to(dele)
	var alcance := VISAO * (1.35 if p.lanterna.visible else 0.75) * (0.6 if p.comando.agachar else 1.0)
	if d > alcance:
		return false
	if d > 2.0 and (-global_basis.z).dot((dele - olho).normalized()) < 0.35:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(olho, dele, 1)).is_empty()

func levar_golpe(d: Vector3, forte: bool, quem: Node3D) -> void:
	## Ele não é gente: soco atrasa, não acaba. Cinco derrubam por 7 segundos.
	if estado == Estado.DORMINDO or _caido:
		return
	_aguenta -= 2 if forte else 1
	_arma = -1.0
	_empurrao = d * (5.0 if forte else 2.5)
	_caido = _aguenta <= 0
	_tonto = 7.0 if _caido else 0.7
	_anim.lado = -_anim.lado
	if quem is Personagem:
		presa = quem
		estado = Estado.PERSEGUE
		_perdeu = 0.0
		_nav.target_position = quem.global_position

func _chegou() -> bool:
	return global_position.distance_to(_nav.target_position) < 1.2 if na_rua else _nav.is_navigation_finished()

func _physics_process(dt: float) -> void:
	if estado == Estado.DORMINDO:
		return
	_golpe = maxf(0.0, _golpe - dt)
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 12.0 * dt)
	if _tonto > 0.0:
		_tonto -= dt
		if _tonto <= 0.0 and _caido:
			_caido = false
			_aguenta = 5
		velocity = Vector3(_empurrao.x, velocity.y - 18.0 * dt if not is_on_floor() else -0.5, _empurrao.z)
		move_and_slide()
		_anim.acao = "" if _caido else "apanhar"
		_anim.acao_k = 1.0 - clampf(_tonto / 0.7, 0.0, 1.0)
		_anim.atualizar(dt, 0.0, Animador.CAIDO if _caido else Animador.DE_PE)
		return
	# arma o braço, acerta em 1 e ainda completa o movimento
	_anim.acao = "golpe" if _arma >= 0.0 or _golpe > 1.1 else ""
	_anim.acao_k = 1.0 - _arma / 0.45 if _arma >= 0.0 else 1.0 + (1.4 - _golpe) / 0.45
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		if ve(p):
			presa = p
			estado = Estado.PERSEGUE
			_perdeu = 0.0
		elif estado != Estado.PERSEGUE and p.vida > 0.0 and p.barulho > global_position.distance_to(p.global_position):
			estado = Estado.INVESTIGA
			_nav.target_position = p.global_position
	var v := 0.0
	match estado:
		Estado.PATRULHA:
			v = V_PATRULHA
			if rota.is_empty():
				v = 0.0
			elif Vector2(global_position.x - rota[_i].x, global_position.z - rota[_i].z).length() < 1.0:
				_espera += dt
				v = 0.0
				if _espera > 1.6:
					_espera = 0.0
					_i = (_i + 1) % rota.size()
			else:
				_nav.target_position = rota[_i]
		Estado.INVESTIGA:
			v = 2.1
			if _chegou():
				v = 0.0
				_espera += dt
				rotation.y += sin(_espera * 2.0) * dt * 1.4
				if _espera > 3.0:
					_espera = 0.0
					estado = Estado.PATRULHA
		Estado.PERSEGUE:
			v = V_PERSEGUE
			_perdeu += dt
			if not is_instance_valid(presa) or presa.vida <= 0.0 or presa.carro or presa.em_cena:
				estado = Estado.PATRULHA
			else:
				if _perdeu < 1.2:
					_nav.target_position = presa.global_position
				elif _perdeu > 6.0 or _chegou():
					estado = Estado.INVESTIGA
				if global_position.distance_to(presa.global_position) < 1.15:
					v = 0.0
					if _golpe <= 0.0 and _arma < 0.0:
						_arma = 0.45
	if _arma >= 0.0:
		v = 0.0
		_arma -= dt
		if _arma < 0.0:
			_golpe = 1.4
			if is_instance_valid(presa) and not presa.carro and not presa.intocavel() and global_position.distance_to(presa.global_position) < 1.6:
				var d := presa.global_position - global_position
				d.y = 0.0
				presa.levar_dano(34.0)
				presa._balancar(d.normalized() * 4.0)
	_anim.perseguindo = estado == Estado.PERSEGUE
	var dir := Vector3.ZERO
	if v > 0.0:
		dir = (_nav.target_position if na_rua else _nav.get_next_path_position()) - global_position
		dir.y = 0.0
		dir = dir.normalized()
		if dir.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 7.0))
	velocity = Vector3(dir.x * v, velocity.y - 18.0 * dt if not is_on_floor() else -0.5, dir.z * v)
	move_and_slide()
	_anim.atualizar(dt, Vector2(get_real_velocity().x, get_real_velocity().z).length())
