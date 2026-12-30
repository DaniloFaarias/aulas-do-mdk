class_name Personagem
extends CharacterBody3D
## Qualquer um da turma. Obedece a um Comando e não sabe quem está mandando.

signal caiu

const ANDAR := 2.0
const CORRER := 6.2
const AGACHADO := 1.2

@export var id := "danilo"

var comando := Comando.new()
var vida := 100.0
var folego := 100.0
var carro: Carro = null
var barulho := 0.0  ## até quantos metros ele é ouvido
var lanterna: SpotLight3D
var _visual: Node3D
var _anim: Animador
var _agacha := 0.0
var _cansado := false
var amigo_de: Personagem = null  ## se for da turma, segue este
var vaga := 0

func _ready() -> void:
	add_to_group("personagens")
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	floor_max_angle = deg_to_rad(52)
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.28
	capsula.height = 1.75
	forma.shape = capsula
	forma.position.y = 0.88
	add_child(forma)
	lanterna = SpotLight3D.new()
	lanterna.light_color = Color(1.0, 0.94, 0.8)
	lanterna.light_energy = 5.0
	lanterna.spot_range = 20.0
	lanterna.spot_angle = 27.0
	lanterna.spot_attenuation = 0.8
	lanterna.shadow_enabled = true
	lanterna.position = Vector3(0.22, 1.35, -0.32)
	add_child(lanterna)
	vestir(id)

func vestir(novo: String) -> void:
	id = novo
	if _visual:
		_visual.queue_free()
	_visual = (load("res://assets/bonecos/%s.glb" % id) as PackedScene).instantiate()
	_visual.rotation.y = PI  # o modelo olha para +Z e o Godot anda para -Z
	add_child(_visual)
	_anim = Animador.new(_visual)

func _physics_process(dt: float) -> void:
	if carro:
		global_transform = carro.assento(self)
		_visual.scale = Vector3.ONE * (1.0 if carro.dados.has("moto") else 0.72)  # cabeção tem que caber
		_anim.atualizar(dt, 0.0, Animador.NA_MOTO if carro.dados.has("moto") else Animador.SENTADO)
		barulho = 25.0 if absf(carro.velocidade) > 2.0 else 0.0
		return
	if vida <= 0.0:
		velocity = Vector3(0, velocity.y - 18.0 * dt, 0)
		move_and_slide()
		_anim.atualizar(dt, 0.0, Animador.CAIDO)
		return
	if amigo_de:
		_seguir()
	var querer := Vector3(comando.mover.x, 0, -comando.mover.y).limit_length(1.0).rotated(Vector3.UP, comando.olhar)
	var correndo := comando.correr and not _cansado and not comando.agachar and querer.length() > 0.1
	folego = clampf(folego + (-16.0 if correndo else 11.0) * dt, 0.0, 100.0)
	if folego <= 0.0:
		_cansado = true
	elif folego > 25.0:
		_cansado = false
	var v := AGACHADO if comando.agachar else (CORRER if correndo else ANDAR)
	var plano := Vector3(velocity.x, 0, velocity.z).lerp(querer * v, 1.0 - exp(-dt * 9.0))
	velocity = Vector3(plano.x, velocity.y - 18.0 * dt if not is_on_floor() else -0.5, plano.z)
	move_and_slide()
	if querer.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-querer.x, -querer.z), 1.0 - exp(-dt * 11.0))
	_agacha = move_toward(_agacha, 1.0 if comando.agachar else 0.0, dt * 5.0)
	var real := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	barulho = 0.0 if real < 0.4 else (2.5 if comando.agachar else (14.0 if correndo else 6.0))
	_anim.atualizar(dt, real, Animador.DE_PE, _agacha)

func apontar_lanterna(inclinacao: float) -> void:
	lanterna.rotation = Vector3(inclinacao, comando.olhar - rotation.y, 0)

func levar_dano(q: float) -> void:
	if vida <= 0.0:
		return
	vida = maxf(0.0, vida - q)
	if vida <= 0.0:
		caiu.emit()

func _seguir() -> void:
	## A turma anda ao lado, sem tapar a câmera.
	var a: float = amigo_de.rotation.y + [1.45, -1.45, 0.85, -0.85][vaga % 4]
	var lugar := amigo_de.global_position + Vector3(-sin(a), 0, -cos(a)) * (1.8 if vaga < 2 else 3.0)
	var d := lugar - global_position
	d.y = 0.0
	comando.olhar = atan2(-d.x, -d.z)
	comando.mover = Vector2(0, 1) if d.length() > 0.7 else Vector2.ZERO
	comando.correr = d.length() > 2.5
	if d.length() > 28.0:
		global_position = amigo_de.global_position + Vector3(-sin(a), 0.3, -cos(a)) * 2.0

func entrar(c: Carro) -> void:
	carro = c
	if c.motorista:
		c.passageiros.append(self)
	else:
		c.motorista = self
		c.ligado = true
		c.do_transito = false
	collision_layer = 0
	lanterna.visible = false

func sair() -> void:
	_visual.scale = Vector3.ONE
	var lado := -1.0 if carro.motorista == self or vaga % 2 else 1.0
	global_position = carro.global_position + carro.global_basis.x * lado * (carro.dados.W / 2 + 0.5) + carro.global_basis.z * vaga * 0.7 + Vector3(0, 0.15, 0)
	rotation = Vector3(0, carro.rotation.y, 0)
	if carro.motorista == self:
		carro.motorista = null
		carro.ligado = false
		carro.acender(false)
	carro.passageiros.erase(self)
	carro = null
	collision_layer = 2
	velocity = Vector3.ZERO
