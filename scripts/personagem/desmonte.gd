class_name Desmonte
extends Node3D
## O boneco da turma solta as juntas quando cai sem vida, como brinquedo de montar: cada peça quica e rola
## sozinha. Quando a vida volta, as peças saltam do chão e encaixam de novo, dos pés para a cabeça.
## Nada do modelo muda: as peças são cópias das malhas de cada junta, e as de verdade só deixam de aparecer.

const ORDEM := ["canela_L", "canela_R", "perna_L", "perna_R", "corpo", "braco_L", "braco_R", "antebraco_L", "antebraco_R", "cabeca"]
const TREME := 0.25          ## antes de voltar, as peças tremem no chão
const ENTRE := 0.09          ## de uma peça para a outra
const VOO := 0.28            ## quanto cada peça leva para encaixar
const LONGE := 6.0           ## acordou mais longe que isto (no hospital): as peças vão junto

static var _sons := {}

var voltando := false
var acabou := false          ## já está inteiro
var pecas: Array[Dictionary] = []  ## {no: RigidBody3D, junta, centro, nos: [[malha, camadas]], de, pronta}
var _t := 0.0
var _som: AudioStreamPlayer3D
var _clique: AudioStreamPlayer3D
var _calado := 0.0

static func soltar(p: Personagem, visual: Node3D, embalo: Vector3) -> Desmonte:
	var d := Desmonte.new()
	d.top_level = true
	p.add_child(d)
	d.global_transform = Transform3D(Basis.IDENTITY, p.global_position)
	d._montar_pecas(visual, embalo)
	return d

func _montar_pecas(visual: Node3D, embalo: Vector3) -> void:
	_som = _falante("quica", 6)
	_clique = _falante("encaixa", 3)
	var meio := global_position + Vector3(0, 0.75, 0)
	for nome: String in ORDEM:
		var junta := visual.find_child(nome, true, false) as Node3D
		if not junta:
			continue
		var nos: Array = []
		for f in junta.get_children():
			if f.name not in ORDEM:
				_visiveis(f, nos)
		var caixa := AABB()
		var tem := false
		for par in nos:
			if par[0] is MeshInstance3D and par[0].mesh:
				var c: AABB = (junta.global_transform.affine_inverse() * par[0].global_transform) * par[0].mesh.get_aabb()
				caixa = caixa.merge(c) if tem else c
				tem = true
		if not tem:
			continue
		var centro := caixa.get_center()
		var corpo := RigidBody3D.new()
		corpo.collision_layer = 0          # ninguém tropeça nas peças
		corpo.collision_mask = 1 | 8 | 16
		corpo.mass = 0.6
		corpo.angular_damp = 1.2
		corpo.linear_damp = 0.15
		corpo.physics_material_override = PhysicsMaterial.new()
		corpo.physics_material_override.bounce = 0.42
		corpo.physics_material_override.friction = 0.7
		corpo.contact_monitor = true
		corpo.max_contacts_reported = 1
		corpo.continuous_cd = true
		var forma := CollisionShape3D.new()
		var tam := caixa.size * junta.global_basis.get_scale()
		if nome == "cabeca":  # a cabeça rola
			forma.shape = SphereShape3D.new()
			forma.shape.radius = minf(tam.x, minf(tam.y, tam.z)) * 0.48
		else:
			forma.shape = BoxShape3D.new()
			forma.shape.size = (tam * 0.88).max(Vector3.ONE * 0.06)
		corpo.add_child(forma)
		add_child(corpo)
		corpo.global_transform = Transform3D(junta.global_basis.orthonormalized(), junta.global_transform * centro)
		var casca := Node3D.new()
		corpo.add_child(casca)
		casca.global_transform = junta.global_transform
		for f in junta.get_children():
			if f.name not in ORDEM and f is Node3D:
				casca.add_child(f.duplicate(0))  # sem script nem sinal: é só a aparência
		for par in nos:
			par[0].layers = 0
		corpo.reset_physics_interpolation()
		var fora := corpo.global_position - meio
		fora.y = 0.0
		fora = (fora.normalized() if fora.length() > 0.05 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)).rotated(Vector3.UP, randf_range(-0.7, 0.7))
		corpo.linear_velocity = embalo.limit_length(6.0) * 0.5 + fora * randf_range(0.9, 2.2) + Vector3(0, randf_range(1.4, 3.2), 0)
		corpo.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		corpo.body_entered.connect(_quicou.bind(corpo))
		pecas.append({"no": corpo, "junta": junta, "centro": centro, "nos": nos, "de": corpo.global_transform, "pronta": false})
	_tocar(_falante("desmonta", 1), 0.0, 1.0)

static func _visiveis(n: Node, lista: Array) -> void:
	if n is VisualInstance3D:
		lista.append([n, n.layers])
	for f in n.get_children():
		_visiveis(f, lista)

func remontar(onde: Vector3) -> void:
	## A vida voltou. Se foi noutro lugar, as peças aparecem espalhadas em volta dele.
	voltando = true
	_t = 0.0
	var longe := onde.distance_to(global_position) > LONGE
	global_position = onde
	for i in pecas.size():
		var p := pecas[i]
		p.no.freeze = true
		p.no.collision_mask = 0
		if longe:
			var a := TAU * i / pecas.size()
			p.no.global_transform = Transform3D(Basis.from_euler(Vector3(randf() * TAU, a, PI / 2)), onde + Vector3(cos(a), 0.0, sin(a)) * randf_range(0.5, 0.9) + Vector3(0, 0.12, 0))
			p.no.reset_physics_interpolation()
		p.de = p.no.global_transform

func juntar() -> void:
	## Fica inteiro já, sem esperar: trocou de personagem ou caiu outra vez no meio da volta.
	for p in pecas:
		_encaixar(p)
	acabou = true
	queue_free()

func _encaixar(p: Dictionary) -> void:
	if p.pronta:
		return
	p.pronta = true
	p.no.visible = false
	for par in p.nos:
		if is_instance_valid(par[0]):
			par[0].layers = par[1]

func _physics_process(dt: float) -> void:
	_calado -= dt
	if acabou:
		return
	_t += dt
	if not voltando:
		for p in pecas:  # o plástico boia
			var c: RigidBody3D = p.no
			var fundo := Agua.nivel(c.global_position) - c.global_position.y
			if fundo > 0.0:
				c.sleeping = false
				c.linear_velocity = c.linear_velocity.lerp(Vector3(c.linear_velocity.x * 0.6, minf(fundo * 3.0, 1.5), c.linear_velocity.z * 0.6), 1.0 - exp(-dt * 6.0))
		return
	var faltam := false
	for i in pecas.size():
		var p := pecas[i]
		if p.pronta:
			continue
		var c: RigidBody3D = p.no
		var junta: Node3D = p.junta
		if not is_instance_valid(junta):
			p.pronta = true
			continue
		var k := (_t - TREME - i * ENTRE) / VOO
		if k >= 1.0:
			_encaixar(p)
			_tocar(_clique, -4.0, 0.9 + i * 0.045)
			continue
		faltam = true
		var de: Transform3D = p.de
		if k <= 0.0:
			c.global_transform = Transform3D(de.basis.rotated(Vector3.UP, sin(_t * 70.0 + i) * 0.12), de.origin + Vector3(0, absf(sin(_t * 45.0 + i * 2.0)) * 0.03, 0))
			continue
		k = k * k * (3.0 - 2.0 * k)
		var alvo := Transform3D(junta.global_basis.orthonormalized(), junta.global_transform * (p.centro as Vector3))
		c.global_transform = Transform3D(Basis(de.basis.get_rotation_quaternion().slerp(alvo.basis.get_rotation_quaternion(), k)), de.origin.lerp(alvo.origin, k) + Vector3(0, sin(k * PI) * 0.25, 0))
	if not faltam:
		acabou = true
		for p in pecas:
			p.no.queue_free()
		get_tree().create_timer(0.5).timeout.connect(queue_free)  # deixa o último clique tocar

# ---------- som ----------

func _quicou(_em: Node, c: RigidBody3D) -> void:
	var v := c.linear_velocity.length()
	if _calado > 0.0 or v < 0.5 or voltando:
		return
	_calado = 0.035
	_tocar(_som, lerpf(-16.0, -2.0, clampf(v / 5.0, 0.0, 1.0)), randf_range(0.8, 1.3) * (0.7 if c.mass > 1.0 else 1.0))

func _falante(nome: String, vozes: int) -> AudioStreamPlayer3D:
	if not _sons.has(nome):
		_sons[nome] = Sons.em_wav(amostras(nome))
	var t := AudioStreamPlayer3D.new()
	t.stream = _sons[nome]
	t.unit_size = 7.0
	t.max_distance = 40.0
	t.max_polyphony = vozes
	t.position.y = 0.5
	add_child(t)
	return t

static func _tocar(t: AudioStreamPlayer3D, db: float, tom: float) -> void:
	t.volume_db = db
	t.pitch_scale = tom
	t.play()

static func amostras(nome: String) -> PackedFloat32Array:
	## Plástico batendo em plástico: um estalo curto com dois tons que somem depressa.
	var s := PackedFloat32Array()
	s.resize(int(Sons.HZ * {"quica": 0.09, "encaixa": 0.11, "desmonta": 0.6}[nome]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nome)
	match nome:
		"quica":
			_estalo(s, 0.0, 1450.0, 0.7, rng)
		"encaixa":  # dois estalos colados: entrou e travou
			_estalo(s, 0.0, 1900.0, 0.45, rng)
			_estalo(s, 0.028, 2900.0, 0.7, rng)
		"desmonta":  # a chuva de peças, cada vez mais rala
			for i in 11:
				_estalo(s, 0.5 * pow(i / 11.0, 1.4), rng.randf_range(1000.0, 2600.0), 0.75 * (1.0 - i * 0.05), rng)
	return s

static func _estalo(s: PackedFloat32Array, em: float, tom: float, forca: float, rng: RandomNumberGenerator) -> void:
	var de := int(em * Sons.HZ)
	for i in range(de, mini(s.size(), de + int(0.085 * Sons.HZ))):
		var t := float(i - de) / Sons.HZ
		s[i] += forca * ((sin(TAU * tom * t) * 0.55 + sin(TAU * tom * 1.72 * t) * 0.3) * exp(-t * 75.0) + rng.randf_range(-1.0, 1.0) * 0.5 * exp(-t * 420.0))
