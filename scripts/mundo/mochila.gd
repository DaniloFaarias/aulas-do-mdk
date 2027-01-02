class_name Mochila
extends Node3D
## A mochila a jato nas costas de quem pegou. Liga e desliga pelo Comando (jato, ou pular no ar); ligada,
## quem a usa paira, sobe com subir e desce com subir negativo. Não gasta combustível, como nos jogos de 2004:
## voa quanto quiser, com uma pistola na mão se quiser, e tira quando cansar (E).
## O voo em si fica em Personagem._jato, junto dos outros jeitos de andar. Os números estão em dados/aeronaves.json.

var dono: Personagem
var ligada := false
var sobe := 8.0
var desce := 8.0
var anda := 16.0
var arranca := 10.0          ## m/s por segundo para ganhar velocidade; para soltar, freia: o corpo escorrega no ar
var freia := 6.0
var teto := 200.0            ## metros acima do mar: dali não sobe mais
var _segura := 0.0           ## há quanto tempo se segura o subir com os pés no chão
var _pousado := 0.0
var _chamas: Array[Node3D] = []
var _som: AudioStreamPlayer3D

func _ready() -> void:
	Aeronave.carregar_modelos()
	var d: Dictionary = Aeronave.config.mochila
	sobe = float(d.sobe)
	desce = float(d.desce)
	anda = float(d.anda)
	arranca = float(d.arranca)
	freia = float(d.freia)
	teto = float(d.teto)
	position = Vector3(0, 1.22, 0.2)  # nas costas: o boneco olha para -z
	_montar()
	_som = AeronaveSom.tocador(self, "jato", 120.0)
	_som.unit_size = 6.0

static func volume(forte: float) -> float:
	## O chiado cansa: no máximo, a força do motor de um carro acelerando tudo.
	return 0.10 + 0.09 * forte

static func malha(pai: Node3D, chama := true) -> Array[Node3D]:
	## Dois tanques, a caixa do meio e os bicos; devolve as chamas, que só aparecem ligadas.
	var m := Molde.new()
	var tanque := Molde.tinta("", Color(0.72, 0.74, 0.76), 1.0, 0.25, 0.8)
	var caixa := Molde.tinta("", Color(0.82, 0.55, 0.12), 1.0, 0.45)
	var escuro := Molde.tinta("", Color(0.1, 0.1, 0.11), 1.0, 0.6)
	m.caixa(Vector3(0.34, 0.42, 0.14), Vector3(0, 0, 0.0), caixa, false)
	for e: float in [-1.0, 1.0]:
		m.cilindro(0.1, 0.1, 0.5, Vector3(e * 0.15, -0.28, 0.1), tanque)
		m.bola(0.1, Vector3(e * 0.15, 0.22, 0.1), tanque, 0.8)
		m.cilindro(0.05, 0.08, 0.12, Vector3(e * 0.15, -0.4, 0.1), escuro)
	m.caixa(Vector3(0.44, 0.05, 0.05), Vector3(0, 0.12, -0.08), escuro, false)
	m.malhas(pai, 80.0)
	var r: Array[Node3D] = []
	if not chama:
		return r
	for e: float in [-1.0, 1.0]:
		var f := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.07
		cone.bottom_radius = 0.0
		cone.height = 0.55
		cone.radial_segments = 8
		cone.rings = 1
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.0, 0.62, 0.2, 0.9)
		cone.material = mat
		f.mesh = cone
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position = Vector3(e * 0.15, -0.74, 0.1)
		f.visible = false
		pai.add_child(f)
		r.append(f)
	return r

func _montar() -> void:
	_chamas = Mochila.malha(self)
	var luz := OmniLight3D.new()
	luz.name = "luz"
	luz.light_color = Color(1.0, 0.6, 0.25)
	luz.light_energy = 1.5
	luz.omni_range = 4.0
	luz.position = Vector3(0, -0.9, 0.1)
	luz.visible = false
	add_child(luz)
	_chamas.append(luz)

func ligar() -> bool:
	if ligada or dono.carro:
		return false
	ligada = true
	_pousado = 0.0
	if dono.is_on_floor():  # do chão, dá um pulo para sair
		dono.velocity.y = maxf(dono.velocity.y, sobe * 0.8)
	return true

func quer_sair(dt: float) -> bool:
	## Segurar o subir no chão acende o jato; um toque só continua sendo o pulo.
	_segura = _segura + dt if dono.comando.subir > 0.5 else 0.0
	return _segura > 0.3 and ligar()

func desligar() -> void:
	ligada = false

func alternar() -> void:
	if ligada:
		desligar()
	else:
		ligar()

func pousou(dt: float) -> void:
	## Ligada e parada no chão sem pedir para subir: desliga sozinha.
	_pousado += dt
	if _pousado > 0.35:
		desligar()

func _physics_process(dt: float) -> void:
	if not is_instance_valid(dono):
		return
	if ligada and (dono.carro or dono.vida <= 0.0 or dono.em_cena):
		desligar()
	if not ligada:
		_pousado = 0.0
	visible = not dono.carro
	var forte := clampf(0.55 + 0.45 * dono.comando.subir, 0.3, 1.0) if ligada else 0.0
	for f in _chamas:
		f.visible = ligada
		if ligada and f is MeshInstance3D:
			f.scale = Vector3(1.0, forte * randf_range(0.8, 1.15), 1.0)
	if ligada:
		if not _som.playing:
			_som.play()
		_som.volume_db = linear_to_db(volume(forte))
		_som.pitch_scale = 0.85 + 0.3 * forte
	elif _som.playing:
		_som.stop()
