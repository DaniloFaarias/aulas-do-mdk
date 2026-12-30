class_name JogadorLocal
extends Node3D
## Lê teclado e mouse, preenche o Comando do personagem e cuida da câmera.

var alvo: Personagem
var camera := Camera3D.new()
var _giro := 0.0
var _incl := -0.12
var _dist := 2.6
var _sem_mouse := 0.0
var _vira := 0.0       ## rapidez com que a câmera do carro está girando, em rad/s
var _alt := INF        ## altura suavizada do carro, para o meio-fio não sacudir a tela

func _ready() -> void:
	camera.fov = 68.0
	camera.near = 0.08
	camera.far = 900.0
	add_child(camera)
	camera.make_current()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func virar_para(angulo: float, inclinacao := -0.12) -> void:
	_giro = angulo
	_incl = inclinacao

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_giro -= e.relative.x * 0.0026
		_incl = clampf(_incl - e.relative.y * 0.0022, -1.1, 0.75)
		_sem_mouse = 0.0
	elif e.is_action_pressed("soltar_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("usar"):
		alvo.comando.usar = true
	elif e.is_action_pressed("lanterna") and not alvo.carro:
		alvo.lanterna.visible = not alvo.lanterna.visible

func _physics_process(dt: float) -> void:
	if not alvo:
		return
	var c := alvo.comando
	c.mover = Vector2(Input.get_axis("esquerda", "direita"), Input.get_axis("tras", "frente"))
	c.correr = Input.is_action_pressed("correr")
	c.agachar = Input.is_action_pressed("agachar")
	c.freio_mao = Input.is_action_pressed("freio_mao")
	c.olhar = _giro
	_sem_mouse += dt
	if alvo.carro and _sem_mouse > 1.2 and alvo.carro.plano().length() > 1.0:
		# olha entre o bico e o caminho: na derrapagem dá para ver o carro de lado e a rua à frente
		var quer := alvo.carro.rotation.y - alvo.carro.deriva() * 0.6
		_vira += (angle_difference(_giro, quer) * 16.0 - _vira * 8.0) * dt  # mola sem balanço
		_giro += _vira * dt
		_incl = lerpf(_incl, -0.17, 1.0 - exp(-dt * 2.0))
	else:
		_vira = 0.0
	if alvo.carro:
		var y := alvo.carro.global_position.y
		_alt = y if absf(y - _alt) > 3.0 else lerpf(_alt, y, 1.0 - exp(-dt * 12.0))
	else:
		_alt = INF

func _process(dt: float) -> void:
	if not alvo:
		return
	alvo.apontar_lanterna(_incl)
	var no_carro := alvo.carro != null
	var grande := 0.0 if not no_carro else maxf(0.0, alvo.carro.dados.L - 3.9)
	var ritmo := alvo.carro.plano().length() if no_carro else 0.0
	var base := alvo.carro.global_position + Vector3(0, 1.7 + grande * 0.3, 0) if no_carro else alvo.global_position + Vector3(0, 1.1 if alvo.comando.agachar else 1.5, 0)
	if no_carro and _alt < INF:
		base.y += _alt - alvo.carro.global_position.y
	var b := Basis.from_euler(Vector3(_incl, _giro, 0))
	var ombro := base if no_carro else base + b.x * 0.42
	var longe := 6.2 + grande * 1.1 + ritmo * 0.05 if no_carro else 3.1
	var fim := ombro + b.z * longe + Vector3(0, 0.12 if not no_carro else 0.5, 0)
	var q := PhysicsRayQueryParameters3D.create(base, fim, 1)
	var bate := get_world_3d().direct_space_state.intersect_ray(q)
	var livre := longe if bate.is_empty() else maxf(0.35, base.distance_to(bate.position) - 0.25)
	_dist = minf(livre, lerpf(_dist, livre, 1.0 - exp(-dt * 6.0)))
	camera.global_position = ombro.lerp(fim, clampf(_dist / longe, 0.0, 1.0)) if bate.is_empty() else base.lerp(fim, clampf(_dist / base.distance_to(fim), 0.0, 1.0))
	camera.global_basis = b
	for p: Node3D in get_tree().get_nodes_in_group("personagens") + get_tree().get_nodes_in_group("pedestres"):
		if p != alvo:  # ninguém tapa a câmera
			p.visible = p.global_position.distance_to(camera.global_position - Vector3(0, 1.3, 0)) > 1.3
	camera.fov = lerpf(camera.fov, 68.0 + ritmo * 0.35, 1.0 - exp(-dt * 4.0))
