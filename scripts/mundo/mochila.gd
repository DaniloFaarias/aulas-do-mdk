class_name Mochila
extends Node3D
## A mochila a jato nas costas de quem pegou. Liga e desliga pelo Comando (jato, ou pular no ar); ligada,
## quem a usa paira, sobe com subir e desce com subir negativo. Gasta combustível voando e enche de novo no chão.
## O voo em si fica em Personagem._jato, junto dos outros jeitos de andar. Os números estão em dados/aeronaves.json.

var dono: Personagem
var combustivel := 100.0     ## de 0 a 100
var ligada := false
var sobe := 7.0
var desce := 6.0
var anda := 11.0
var _gasto := 7.0            ## por segundo, voando
var _recarga := 25.0         ## por segundo, parado no chão
var _pousado := 0.0
var _chamas: Array[Node3D] = []
var _som: AudioStreamPlayer3D
var _barra: Control
var _cheio: ColorRect

func _ready() -> void:
	Aeronave.carregar_modelos()
	var d: Dictionary = Aeronave.config.mochila
	sobe = float(d.sobe)
	desce = float(d.desce)
	anda = float(d.anda)
	_gasto = 100.0 / float(d.combustivel)
	_recarga = 100.0 * float(d.recarga)
	position = Vector3(0, 1.22, 0.2)  # nas costas: o boneco olha para -z
	_montar()
	_som = AeronaveSom.tocador(self, "jato", 120.0)
	_som.unit_size = 6.0
	if dono in Partida.jogadores:
		_tela()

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

func _tela() -> void:
	## Barrinha do combustível, embaixo e no meio, só para quem joga aqui.
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	_barra = Control.new()
	_barra.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_barra.position = Vector2(-200, -62)  # em cima do nome do bairro, longe das falas do meio
	_barra.size = Vector2(180, 14)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_barra)
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.06, 0.07, 0.7)
	fundo.size = Vector2(180, 14)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(fundo)
	_cheio = ColorRect.new()
	_cheio.color = Color(0.95, 0.6, 0.18)
	_cheio.position = Vector2(2, 2)
	_cheio.size = Vector2(176, 10)
	_cheio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(_cheio)
	var nome := Label.new()
	nome.text = "JATO"
	nome.position = Vector2(-44, -5)
	nome.add_theme_font_size_override("font_size", 14)
	nome.add_theme_color_override("font_outline_color", Color.BLACK)
	nome.add_theme_constant_override("outline_size", 4)
	_barra.add_child(nome)

func ligar() -> bool:
	if ligada or combustivel < 3.0 or dono.carro:
		return false
	ligada = true
	_pousado = 0.0
	if dono.is_on_floor():  # do chão, dá um pulo para sair
		dono.velocity.y = maxf(dono.velocity.y, sobe * 0.8)
	return true

func desligar() -> void:
	ligada = false

func alternar() -> void:
	if ligada:
		desligar()
	else:
		ligar()

func voar(dt: float, subindo: float) -> void:
	## Chamado por quem voa, a cada passo: gasta e, sem combustível, desliga.
	combustivel = maxf(0.0, combustivel - _gasto * (1.0 + 0.4 * maxf(0.0, subindo)) * dt)
	if combustivel <= 0.0:
		desligar()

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
		if dono.is_on_floor() or dono.carro:
			combustivel = minf(100.0, combustivel + _recarga * dt)
	visible = not dono.carro
	var forte := clampf(0.55 + 0.45 * dono.comando.subir, 0.3, 1.0) if ligada else 0.0
	for f in _chamas:
		f.visible = ligada
		if ligada and f is MeshInstance3D:
			f.scale = Vector3(1.0, forte * randf_range(0.8, 1.15), 1.0)
	if ligada:
		if not _som.playing:
			_som.play()
		_som.volume_db = linear_to_db(0.35 + 0.45 * forte)
		_som.pitch_scale = 0.85 + 0.3 * forte
	elif _som.playing:
		_som.stop()
	if _barra:
		_barra.visible = (ligada or combustivel < 99.5) and not dono.carro
		_cheio.size.x = 176.0 * combustivel / 100.0
		_cheio.color = Color(0.95, 0.6, 0.18) if combustivel > 25.0 else Color(0.95, 0.25, 0.18)
