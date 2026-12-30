class_name Carro
extends CharacterBody3D
## Qualquer veículo. Obedece a um Comando: do jogador, do trânsito ou da inspetoria.

static var tipos: Dictionary = {}

var tipo := "hatch"
var dados: Dictionary
var cor := Color.WHITE
var motorista: Personagem
var passageiros: Array[Personagem] = []
var comando := Comando.new()     ## usado quando quem dirige não é um Personagem
var velocidade := 0.0
var do_transito := false
var ligado := false
var _volante := 0.0
var _rodas: Array[Node3D] = []
var _farois: Array[SpotLight3D] = []
var _tomba := 0.0

static func carregar() -> void:
	if tipos.is_empty():
		tipos = JSON.parse_string(FileAccess.get_file_as_string("res://dados/carros.json"))

func _ready() -> void:
	carregar()
	add_to_group("carros")
	dados = tipos[tipo]
	collision_layer = 8
	collision_mask = 1 | 8
	floor_max_angle = deg_to_rad(50)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	var alto: float = 0.7 if dados.has("moto") else dados.teto - dados.roda - 0.1
	caixa.size = Vector3(dados.W, alto, dados.L)
	forma.shape = caixa
	forma.position.y = dados.roda + 0.1 + alto / 2
	add_child(forma)
	for x in ([0.0] if dados.has("moto") else [-dados.W / 2 + dados.roda, dados.W / 2 - dados.roda]):
		for z in [-dados.eixo, dados.eixo]:
			var r := CollisionShape3D.new()
			var bola := SphereShape3D.new()
			bola.radius = dados.roda
			r.shape = bola
			r.position = Vector3(x, dados.roda, z)
			add_child(r)
	_rodas = CarroMalha.montar(self, dados, cor)

func acender(sim: bool) -> void:
	## Faróis de verdade só no carro do jogador, para não pesar.
	if sim and _farois.is_empty():
		for x in ([0.0] if dados.has("moto") else [-dados.W * 0.33, dados.W * 0.33]):
			var l := SpotLight3D.new()
			l.position = Vector3(x, 0.75, -dados.L / 2 - 0.1)
			l.rotation.x = -0.05
			l.light_color = Color(1.0, 0.94, 0.78)
			l.light_energy = 7.0
			l.spot_range = 38.0
			l.spot_angle = 27.0
			add_child(l)
			_farois.append(l)
	for l in _farois:
		l.visible = sim

func assento(p: Personagem) -> Transform3D:
	var i := 0 if p == motorista else passageiros.find(p) + 1
	if dados.has("moto"):
		return global_transform * Transform3D(Basis(), Vector3(0, 0.12, 0.30 + i * 0.36))
	var fila := i / 2
	return global_transform * Transform3D(Basis(), Vector3((-0.42 if i % 2 == 0 else 0.42) * dados.W * 0.5, dados.teto - 1.40, 0.22 + fila * 0.72))

func ultimo_comando() -> Comando:
	return motorista.comando if motorista else comando

func _physics_process(dt: float) -> void:
	if not ligado and absf(velocidade) < 0.05:
		if is_on_floor():
			return
	var c := ultimo_comando()
	var acelera := c.mover.y if ligado else 0.0
	var vira := -c.mover.x if ligado else 0.0
	var a: float = dados.acel
	var vm: float = dados.vmax
	if acelera > 0.0:
		velocidade += acelera * (a * (1.0 - 0.75 * maxf(0.0, velocidade) / vm) if velocidade >= 0.0 else 17.0) * dt
	elif acelera < 0.0:
		velocidade += acelera * (16.0 if velocidade > 0.0 else a * 0.7) * dt
	else:
		velocidade *= exp(-dt * 0.7)
	if not ligado:
		velocidade = move_toward(velocidade, 0.0, dt * 6.0)
	velocidade = clampf(velocidade, -7.0, vm)
	var rapido := clampf(absf(velocidade) / 26.0, 0.0, 1.0)
	_volante = lerpf(_volante, vira * lerpf(0.62, 0.11, sqrt(rapido)), 1.0 - exp(-dt * 7.0))
	rotation.y += velocidade / (dados.eixo * 2.0) * tan(_volante) * dt
	var antes := global_position
	velocity = -global_basis.z * velocidade + Vector3(0, -2.0 if is_on_floor() else velocity.y - 20.0 * dt, 0)
	move_and_slide()
	var andou := (global_position - antes).dot(-global_basis.z) / maxf(dt, 0.0001)
	if absf(andou) < absf(velocidade) * 0.7:
		_bateu(absf(velocidade) - absf(andou))
		velocidade = lerpf(velocidade, andou, 0.6)
	_tomba = lerpf(_tomba, _volante * rapido * (2.4 if dados.has("moto") else -0.25), 1.0 - exp(-dt * 6.0))
	rotation.z = _tomba
	for i in _rodas.size():
		_rodas[i].rotation = Vector3(_rodas[i].rotation.x - velocidade / dados.roda * dt, _volante if i < _rodas.size() / 2 else 0.0, 0)

func _bateu(forca: float) -> void:
	for i in get_slide_collision_count():
		var o := get_slide_collision(i).get_collider()
		if o is Carro and o != self:
			var k: Vector3 = (o.global_position - global_position).normalized()
			o.empurrar(k * forca * 0.55 * dados.peso / o.dados.peso)
	if motorista and forca > 5.0:
		motorista.levar_dano(forca * 0.35)

func empurrar(v: Vector3) -> void:
	velocidade += v.dot(-global_basis.z)
	if not ligado or do_transito:
		var c := move_and_collide(Vector3(v.x, 0, v.z) * 0.06)
		if c:
			velocidade *= 0.5
