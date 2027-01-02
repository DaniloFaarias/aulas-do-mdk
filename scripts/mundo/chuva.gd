class_name Chuva
extends Node3D
## O que a chuva faz em volta da câmera: gotas, respingos no chão, som, trovão e asfalto molhado.
## Quem decide se chove é o Ceu. Debaixo de teto não cai gota e o som fica abafado.

const ALTO := 9.0
var jogo: Jogo
var coberto := 0.0             ## 0 a céu aberto, 1 debaixo de teto
var _gotas := GPUParticles3D.new()
var _respingos := GPUParticles3D.new()
var _olha := 0.0
var _teto := false

func _ready() -> void:
	top_level = true
	_montar(_gotas, 500 if Ajustes.leve else 1500, 0.85, Vector3(13, 1, 13), Vector2(0.016, 0.75), Color(0.80, 0.87, 0.95, 0.30))
	(_gotas.process_material as ParticleProcessMaterial).initial_velocity_min = 17.0
	(_gotas.process_material as ParticleProcessMaterial).initial_velocity_max = 21.0
	_montar(_respingos, 120 if Ajustes.leve else 380, 0.16, Vector3(10, 0.02, 10), Vector2(0.13, 0.13), Color(0.85, 0.92, 1.0, 0.30))
	_virar_anel(_respingos)
	jogo.ceu.trovejou.connect(_trovao)

func _montar(g: GPUParticles3D, quantas: int, vida: float, caixa: Vector3, tamanho: Vector2, cor: Color) -> void:
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = caixa
	p.direction = Vector3(0.12, -1, 0.05)
	p.spread = 1.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # gota colada na câmera vira risco grosso
	m.distance_fade_min_distance = 1.2
	m.distance_fade_max_distance = 4.0
	var q := QuadMesh.new()
	q.size = tamanho
	q.material = m
	g.amount = quantas
	g.lifetime = vida
	g.process_material = p
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-16, -22, -16), Vector3(32, 30, 32))
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.emitting = false
	add_child(g)

func _virar_anel(g: GPUParticles3D) -> void:
	## O respingo é um anelzinho deitado no chão, que abre e some.
	var cores := Gradient.new()
	cores.offsets = [0.0, 0.45, 0.72, 0.95]
	cores.colors = [Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)]
	var anel := GradientTexture2D.new()
	anel.width = 32
	anel.height = 32
	anel.gradient = cores
	anel.fill = GradientTexture2D.FILL_RADIAL
	anel.fill_from = Vector2(0.5, 0.5)
	anel.fill_to = Vector2(1.0, 0.5)
	var q := g.draw_pass_1 as QuadMesh
	q.orientation = PlaneMesh.FACE_Y
	var m := q.material as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.albedo_texture = anel
	var abre := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 0.2))
	c.add_point(Vector2(1, 1))
	abre.curve = c
	var p := g.process_material as ParticleProcessMaterial
	p.scale_curve = abre
	p.scale_min = 0.5
	p.scale_max = 1.3

func atualizar(dt: float) -> void:
	var ceu := jogo.ceu
	Carro.pista_molhada = ceu.molhado
	Rotina.chuva = ceu.chuva
	if jogo.cidade is CidadeNova:
		Obra.molhar(ceu.molhado)
	var cam := jogo.get_viewport().get_camera_3d().global_position
	var aqui := jogo.jogador.global_position
	_olha -= dt
	if _olha <= 0.0:
		_olha = 0.25
		_teto = jogo.interiores.dentro(aqui) or _tapado(aqui + Vector3(0, 1.9, 0)) or _tapado(cam)
	coberto = move_toward(coberto, 1.0 if _teto else 0.0, dt * 2.5)
	var cai := ceu.chuva > 0.03
	var debaixo := Agua.nivel(cam) > cam.y
	_gotas.emitting = cai and not _teto and not debaixo
	_gotas.visible = _gotas.emitting
	_gotas.amount_ratio = clampf(ceu.chuva, 0.05, 1.0)
	_gotas.global_position = cam + Vector3(0, ALTO, 0)
	_respingos.emitting = _gotas.emitting
	_respingos.visible = _gotas.visible
	_respingos.amount_ratio = _gotas.amount_ratio
	_respingos.global_position = aqui + Vector3(0, 0.05, 0)
	jogo.sons.volume("chuva", ceu.chuva * 0.30 * (1.0 - coberto * 0.65) * (0.7 if jogo.jogador.carro else 1.0))

func _tapado(p: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(0, 25, 0), 1)).is_empty()

func _trovao(atraso: float) -> void:
	## O clarão chega antes do som; quanto mais longe, mais fraco e mais grave.
	get_tree().create_timer(atraso).timeout.connect(func(): jogo.sons.tocar("trovao", lerpf(0.55, 0.22, atraso / 2.5) * (1.0 - coberto * 0.4), lerpf(1.0, 0.75, atraso / 2.5)))
