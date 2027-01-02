class_name Inspetor
extends CharacterBody3D
## O inspetor: patrulha, escuta, procura e persegue.

signal sofreu(i: Inspetor, o_que: String, dados: Array)  ## só no espelho: o que fizeram com ele aqui vai para quem hospeda

enum Estado { DORMINDO, PATRULHA, INVESTIGA, PERSEGUE }

const VISAO := 13.0
const V_PATRULHA := 1.25
const V_PERSEGUE := 4.6

var estado := Estado.DORMINDO
var na_rua := false  ## na rua ele anda em linha reta; no colégio usa os caminhos
var rota: Array[Vector3] = []
var presa: Personagem
var espelho := false ## em quem entrou numa partida: quem manda nele é o computador de quem hospeda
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
var efeitos := Efeitos.new()   ## poderes agindo nele: cego, encantado, congelado, dancando, fugindo, lento, preso, banido, controlado, distraido
var _de_quem: Node3D           ## quem encantou, espantou, controla ou distrai
var _enfeite: Node3D           ## gelo ou teia em volta dele

const PERDIDO := ["cego", "encantado", "congelado", "dancando", "fugindo", "preso", "banido", "controlado", "distraido"]  ## não vê nem ataca ninguém

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 0  # dormindo ele some e não tem corpo; acordar() põe a camada 4
	collision_mask = 1 | 8
	floor_max_angle = deg_to_rad(57)  # sobe por onde a turma sobe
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
	SemRosto.por(_visual)
	add_child(_visual)
	_anim = Animador.new(_visual)
	_anim.parado = "zumbi"
	_anim.andar = "anda_formal"
	visible = false
	efeitos.acabou.connect(_desencantar)

func dormir() -> void:
	if espelho:
		return
	efeitos.limpar()
	estado = Estado.DORMINDO
	visible = false
	collision_layer = 0  # invisível não pode barrar ninguém

func fora() -> bool:
	## No chão ou banido: conta como derrubado.
	return _caido or efeitos.tem("banido")

func _atropelado() -> void:
	## Carro rápido passa por cima e joga ele longe.
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		var v := c.plano()
		if v.length() > 5.0:
			var l := c.to_local(global_position)
			if absf(l.x) < c.dados.W / 2 + 0.35 and absf(l.z) < c.dados.L / 2 + 0.5 and absf(l.y) < 1.5:
				derrubar(6.0, v * 0.7)
				c.tranco = maxf(c.tranco, 6.0)
				return

func perdido() -> bool:
	return PERDIDO.any(efeitos.tem)

func ameaca() -> bool:
	return estado != Estado.DORMINDO and not perdido()

func enfeiticar(nome: String, dura: float, quem: Node3D = null) -> void:
	## Um poder pegou nele. Só um tira ele do ar por vez; "lento" soma com os outros.
	if espelho:
		sofreu.emit(self, "feitico", [nome, dura])
		return
	_enfeiticar(nome, dura, quem)

func _enfeiticar(nome: String, dura: float, quem: Node3D = null) -> void:
	if estado == Estado.DORMINDO or efeitos.tem("banido"):
		return
	if nome != "lento":
		for n in PERDIDO:
			if n != nome:
				efeitos.tirar(n)
		estado = Estado.PATRULHA
		presa = null
		_arma = -1.0
		_de_quem = quem
	var novo := not efeitos.tem(nome)
	efeitos.por(nome, dura)
	if not novo:
		return
	match nome:
		"congelado":
			_enfeite = Enfeite.gelo(_visual, 2.9, 1.7)  # o modelo é encolhido
		"preso":
			_enfeite = Enfeite.teia(self)
		"encantado":
			Enfeite.letra(self, "♥", Color(1.0, 0.45, 0.65), 2.5)
		"cego":
			Enfeite.letra(self, "?", Color(0.7, 0.9, 1.0), 2.5)
		"lento":
			Enfeite.cobrir(_visual, Enfeite.cor(Color(0.55, 0.2, 0.75, 0.4)))
		"controlado":
			Enfeite.cobrir(_visual, Enfeite.cor(Color(0.3, 1.0, 0.5, 0.3)))
		"banido":
			visible = false
			collision_layer = 0

func _desencantar(nome: String) -> void:
	match nome:
		"congelado":
			Enfeite.degelo(_visual, _enfeite)
		"preso":
			if is_instance_valid(_enfeite):
				_enfeite.queue_free()
		"lento":
			Enfeite.descobrir(_visual, Enfeite.cor(Color(0.55, 0.2, 0.75, 0.4)))
		"controlado":
			Enfeite.descobrir(_visual, Enfeite.cor(Color(0.3, 1.0, 0.5, 0.3)))
		"banido":  # volta pelo canto mais longe de todo mundo
			visible = true
			collision_layer = 4
			if not rota.is_empty():
				global_position = _canto_longe()
				reset_physics_interpolation()
	if nome != "lento":
		_de_quem = null
		_nav.target_position = global_position

func _canto_longe() -> Vector3:
	var melhor := rota[0]
	var longe := -1.0
	for r in rota:
		var d := INF
		for p: Node3D in get_tree().get_nodes_in_group("personagens"):
			d = minf(d, p.global_position.distance_to(r))
		if d > longe:
			longe = d
			melhor = r
	return melhor

func derrubar(dura: float, empurra: Vector3) -> void:
	## Vai ao chão de uma vez, sem contar socos.
	if espelho:
		sofreu.emit(self, "derrubar", [dura, empurra])
		return
	if estado == Estado.DORMINDO or efeitos.tem("banido"):
		return
	for n in ["encantado", "dancando", "congelado", "distraido"]:
		efeitos.tirar(n)
	_arma = -1.0
	_caido = true
	_tonto = maxf(_tonto, dura)
	_empurrao = empurra

static func protegido_por_circulo(arvore: SceneTree, p: Vector3) -> Node3D:
	## O círculo da Bíblia que contém este ponto.
	for c: Node3D in arvore.get_nodes_in_group("circulos"):
		if Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length() < c.get_meta("raio"):
			return c
	return null

func _enfeiticado(dt: float) -> bool:
	## O que ele faz enquanto está perdido. Devolve falso se a cabeça dele está no lugar.
	if efeitos.tem("congelado"):
		velocity = Vector3(0, velocity.y - 18.0 * dt if not is_on_floor() else -0.5, 0)
		move_and_slide()
		return true  # sem mexer nem a animação
	_anim.acao = ""
	_anim.perseguindo = false
	if efeitos.tem("preso") or efeitos.tem("dancando"):
		_mover(Vector3.ZERO, 0.0, dt)
	elif efeitos.tem("controlado"):
		if not is_instance_valid(_de_quem):
			efeitos.tirar("controlado")
			return false
		var c: Comando = _de_quem.comando
		var d := Vector3(c.mover.x, 0, -c.mover.y).limit_length(1.0).rotated(Vector3.UP, c.olhar)
		_mover(d.normalized(), (5.6 if c.correr else 2.4) * d.length(), dt)
	elif efeitos.tem("fugindo"):
		var de := _de_quem.global_position if is_instance_valid(_de_quem) else global_position + global_basis.z
		if na_rua:
			var d := global_position - de
			d.y = 0.0
			_nav.target_position = global_position + (d.normalized() if d.length() > 0.1 else -global_basis.z) * 20.0
		elif not rota.is_empty():
			_nav.target_position = _canto_longe()
		_mover(_rumo(), 5.4 if not _chegou() else 0.0, dt)
	elif efeitos.tem("distraido") or efeitos.tem("encantado"):
		if not is_instance_valid(_de_quem):
			efeitos.tirar("distraido")
			efeitos.tirar("encantado")
			return false
		var brinca := efeitos.tem("distraido")
		_nav.target_position = _de_quem.global_position
		var longe := global_position.distance_to(_de_quem.global_position)
		_anim.perseguindo = brinca
		_mover(_rumo(), (4.0 if brinca else 1.3) if longe > (0.9 if brinca else 2.4) else 0.0, dt)
	else:
		return false
	return true

func _rumo() -> Vector3:
	var d := (_nav.target_position if na_rua else _nav.get_next_path_position()) - global_position
	d.y = 0.0
	return d.normalized()

func _mover(dir: Vector3, v: float, dt: float) -> void:
	if v > 0.0 and dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 7.0))
	var vai := dir * v
	var c := protegido_por_circulo(get_tree(), global_position)
	if c and not efeitos.tem("controlado"):  # dentro do círculo ele é empurrado para fora
		var fora := global_position - c.global_position
		fora.y = 0.0
		vai = (fora.normalized() if fora.length() > 0.05 else Vector3.RIGHT) * 6.0
	elif not efeitos.tem("controlado") and protegido_por_circulo(get_tree(), global_position + vai * dt * 2.0):
		vai = Vector3.ZERO
	velocity = Vector3(vai.x, velocity.y - 18.0 * dt if not is_on_floor() else -0.5, vai.z)
	move_and_slide()
	_anim.atualizar(dt, Vector2(get_real_velocity().x, get_real_velocity().z).length())

func acordar() -> void:
	if espelho:
		return
	estado = Estado.PATRULHA
	visible = true
	collision_layer = 4

func ve(p: Personagem) -> bool:
	if p.vida <= 0.0 or p.carro or p.em_cena or p.efeitos.tem("invisivel") or p.efeitos.tem("voando") or perdido():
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
	atingir(d, 2 if forte else 1, 5.0 if forte else 2.5, quem)

func ouvir(p: Vector3) -> void:
	## Um barulho longe dos passos de alguém: vai ver o que é.
	if espelho:
		sofreu.emit(self, "ouvir", [p])
		return
	if estado in [Estado.PATRULHA, Estado.INVESTIGA] and not perdido() and not _caido:
		estado = Estado.INVESTIGA
		_espera = 0.0
		_nav.target_position = p

func atingir(d: Vector3, dano: int, empurra: float, quem: Node3D) -> void:
	## Ele não é gente: soco e tiro atrasam, não acabam. Cinco derrubam por 7 segundos.
	if espelho:
		sofreu.emit(self, "golpe", [d, dano, empurra])
		return
	if estado == Estado.DORMINDO or _caido:
		return
	_aguenta -= dano
	_arma = -1.0
	_empurrao = d * empurra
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
	if espelho or estado == Estado.DORMINDO:
		return
	efeitos.passar(dt)
	if efeitos.tem("banido"):
		return
	_anim.dancando = efeitos.tem("dancando") and _tonto <= 0.0
	if not _caido:
		_atropelado()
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
	if _enfeiticado(dt):
		return
	# arma o braço, acerta em 1 e ainda completa o movimento
	_anim.acao = "golpe" if _arma >= 0.0 or _golpe > 1.1 else ""
	_anim.acao_k = 1.0 - _arma / 0.45 if _arma >= 0.0 else 1.0 + (1.4 - _golpe) / 0.45
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		if ve(p):
			presa = p
			estado = Estado.PERSEGUE
			_perdeu = 0.0
		elif estado != Estado.PERSEGUE and not perdido() and not p.efeitos.tem("invisivel") and p.vida > 0.0 and p.barulho > global_position.distance_to(p.global_position):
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
			if not is_instance_valid(presa) or presa.vida <= 0.0 or presa.carro or presa.em_cena or presa.efeitos.tem("invisivel"):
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
	if efeitos.tem("lento"):
		v *= 0.4
	if _arma >= 0.0:
		v = 0.0
		_arma -= dt
		if _arma < 0.0:
			_golpe = 1.4
			if is_instance_valid(presa) and not presa.carro and not presa.intocavel() and not protegido_por_circulo(get_tree(), presa.global_position) and global_position.distance_to(presa.global_position) < 1.6:
				var d := presa.global_position - global_position
				d.y = 0.0
				presa.levar_dano(34.0)
				presa._balancar(d.normalized() * 4.0)
			elif is_instance_valid(presa) and presa.efeitos.tem("protegido") and global_position.distance_to(presa.global_position) < 1.6:
				var d := global_position - presa.global_position  # bateu em quem está protegido: quem voa é ele
				d.y = 0.0
				derrubar(4.0, d.normalized() * 9.0)
	_anim.perseguindo = estado == Estado.PERSEGUE
	_mover(_rumo() if v > 0.0 else Vector3.ZERO, v, dt)
