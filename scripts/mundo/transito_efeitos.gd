class_name TransitoEfeitos
extends Node3D
## O que o trânsito mostra e faz ouvir: buzina e freada vindas do carro certo, pisca-alerta de quem
## bateu e o motoboy em cima da moto. Os sons são os de scripts/nucleo/sons.gd.

signal soou(c: Carro, nome: String)  ## buzina, freada ou batida: quem hospeda manda para a turma
signal chegou_no_ponto(onibus: Carro, ponto: Vector3)

const VOZES := 4
const BAU := Color(0.72, 0.13, 0.10)   ## a mochila de entrega

var transito: Transito
var buzinas := 0              ## quantas já tocaram, para o robô
var freadas := 0
var _vozes: Array[AudioStreamPlayer3D] = []
var _qual := 0
var _alertas := {}            ## Carro -> malha das quatro luzes
var _em_cima := {}            ## moto -> boneco
static var _luz: StandardMaterial3D
static var _bau: Material

func _ready() -> void:
	for i in VOZES:
		var a := AudioStreamPlayer3D.new()
		a.unit_size = 9.0
		a.max_distance = 80.0
		add_child(a)
		_vozes.append(a)

func _som(nome: String, p: Vector3, forte: float, tom: float, dura := 0.0) -> void:
	var sons := (transito.get_parent() as Jogo).sons if transito.get_parent() is Jogo else null
	if not sons or not sons._tocadores.has(nome) or Transito.longe_de(p, transito.olhos()) > 80.0:
		return
	_qual = (_qual + 1) % VOZES
	var a := _vozes[_qual]
	var som := sons.gravacao(nome)
	a.stream = som
	a.global_position = p + Vector3(0, 0.7, 0)
	a.volume_db = linear_to_db(forte)
	a.pitch_scale = tom
	a.play()
	if dura > 0.0:  # o som do pneu é um laço
		get_tree().create_timer(dura).timeout.connect(func():
			if a.stream == som:
				a.stop())

func buzina(c: Carro, e: Dictionary) -> void:
	var agora := Engine.get_physics_frames()
	if agora < e.get("buzinou", 0):
		return
	e.buzinou = agora + randi_range(120, 330)
	buzinas += 1
	soou.emit(c, "buzina")
	tocar_buzina(c)

func tocar_buzina(c: Carro) -> void:
	var sons := (transito.get_parent() as Jogo).sons if transito.get_parent() is Jogo else null
	if sons and Transito.longe_de(c.global_position, transito.olhos()) < Sons.BUZINA_LONGE:
		# um toque, às vezes dois ("bi-bi"); a buzina certa e o volume vêm de Sons.buzinar
		var dois := randf() < 0.35
		sons.buzinar(c, false, 0.16 if dois else randf_range(0.3, 0.7))
		if dois:
			var quem: WeakRef = weakref(c)  # o carro pode sumir antes do segundo toque
			get_tree().create_timer(0.28).timeout.connect(func():
				if quem.get_ref():
					sons.buzinar(quem.get_ref(), false, 0.22))

func freada(c: Carro) -> void:
	if Engine.get_physics_frames() < int(c.get_meta("freou", 0)):
		return
	c.set_meta("freou", Engine.get_physics_frames() + 150)
	freadas += 1
	soou.emit(c, "freada")
	_som("pneu", c.global_position, 0.5, 1.1, 0.45)

func bateu(c: Carro) -> void:
	soou.emit(c, "batida")
	_som("batida", c.global_position, 0.6, randf_range(0.85, 1.1))
	_som("lataria", c.global_position, 0.35, randf_range(0.85, 1.1))
	if _alertas.has(c):
		return
	if not _luz:
		_luz = StandardMaterial3D.new()
		_luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var b := BoxMesh.new()
	b.size = Vector3(0.16, 0.1, 0.06)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b
	mm.instance_count = 4
	var alto: float = c.dados.farol[1] if c.dados.has("farol") else 0.7
	var meio: float = c.dados.get("meio", 0.0)
	for i in 4:
		var frente := -1.0 if i < 2 else 1.0
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3((c.dados.W / 2 - 0.13) * (1.0 if i % 2 else -1.0), alto, meio + frente * c.dados.L / 2)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = _luz
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c._casco.add_child(m)
	_alertas[c] = m

func alerta(c: Carro) -> bool:
	return _alertas.has(c)

func _physics_process(_dt: float) -> void:
	if _alertas.is_empty():
		return
	var aceso := Engine.get_physics_frames() % 44 < 24
	_luz.albedo_color = Color(1.0, 0.62, 0.08) if aceso else Color(0.32, 0.17, 0.04)
	for c in _alertas.keys():
		if not is_instance_valid(c):
			_alertas.erase(c)
		elif not c.capotado and (not transito._ia.has(c) or transito._ia[c].susto <= 0.0):
			_alertas[c].queue_free()
			_alertas.erase(c)

func motoboy(c: Carro, mochila := true, qual := 0) -> void:
	## Um da rua, de mochila de entrega (ou sem, se a moto já tem baú). A pose é uma só: não gasta nada por quadro.
	if not _bau:
		_bau = Texturas.liso(BAU)
	qual = qual if qual > 0 else randi_range(1, 12)
	c.set_meta("motoboy", qual)
	var n: Node3D = (load("res://assets/bonecos/gente_%d.glb" % qual) as PackedScene).instantiate()
	n.rotation.y = PI
	n.position = Vector3(0, 0.12, 0.30)
	c._casco.add_child(n)
	var a := Animador.new(n)
	a.atualizar(0.0, 0.0, Animador.NA_MOTO)
	_em_cima[c] = n
	if not mochila:
		return
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.42, 0.42, 0.34)
	m.mesh = b
	m.material_override = _bau
	m.position = Vector3(0, 0.92, -0.36)
	n.add_child(m)
	_em_cima[c] = n

func soltar(c: Carro) -> void:
	if _em_cima.has(c):
		if is_instance_valid(_em_cima[c]):
			_em_cima[c].queue_free()
		_em_cima.erase(c)
