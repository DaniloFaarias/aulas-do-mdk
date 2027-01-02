class_name Fadinha
extends Node3D
## A companhia do Enzo: uma luzinha lilás com asas e um broto de cebola na cabeça. Voa em volta do ombro, deixa
## brilho por onde passa, corre atrás do carro e fica vermelha quando há inspetor acordado por perto.
## Quem tem companhia está em dados/personagens.json ("companhia"). É só enfeite e aviso: não bate nem cura.

const AVISA := 13.0           ## metros até o inspetor para ela mudar de cor
const CALMA := Color(0.86, 0.66, 1.0)
const SUSTO := Color(1.0, 0.30, 0.24)

var dono: Personagem
var perigo: Inspetor = null   ## de quem ela está avisando
var rodando := 0.0            ## segundos de rodopio que faltam, no poder do giro
var _t := randf() * 10.0
var _olha := 0.0
var _avisou := 0.0
var _vel := Vector3.ZERO
var _cor := CALMA
var _asas: Array[MeshInstance3D] = []
var _miolo := StandardMaterial3D.new()
var _brilho := StandardMaterial3D.new()
var _luz := OmniLight3D.new()
var _rastro := CPUParticles3D.new()
static var _mancha: GradientTexture2D
static var _asa: GradientTexture2D  ## oval de vidro com a beirada mais clara

func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not _mancha:
		_mancha = GradientTexture2D.new()
		_mancha.width = 64
		_mancha.height = 64
		_mancha.fill = GradientTexture2D.FILL_RADIAL
		_mancha.fill_from = Vector2(0.5, 0.5)
		_mancha.fill_to = Vector2(1.0, 0.5)
		_mancha.gradient = Gradient.new()
		_mancha.gradient.offsets = [0.0, 0.25, 1.0]
		_mancha.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]
	if not _asa:
		_asa = _mancha.duplicate()
		_asa.gradient = Gradient.new()
		_asa.gradient.offsets = [0.0, 0.7, 0.86, 0.95, 1.0]
		_asa.gradient.colors = [Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.50), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)]
	_miolo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_peca(Enfeite.bola(0.045), _miolo)
	_peca(Enfeite.caixa(Vector3(0.012, 0.05, 0.012)), Enfeite.cor(Color(0.42, 0.78, 0.36)), Vector3(0, 0.06, 0), Vector3(0, 0, 0.25))
	_peca(Enfeite.caixa(Vector3(0.012, 0.04, 0.012)), Enfeite.cor(Color(0.42, 0.78, 0.36)), Vector3(0.012, 0.055, 0), Vector3(0, 0, -0.5))
	_brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_brilho.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_brilho.albedo_texture = _mancha
	var q := QuadMesh.new()
	q.size = Vector2(0.52, 0.52)
	_peca(q, _brilho)
	var vidro := StandardMaterial3D.new()
	vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	vidro.albedo_color = Color(0.93, 0.95, 1.0, 0.85)
	vidro.albedo_texture = _asa
	for k in 4:  # duas grandes em cima e duas pequenas embaixo; o pé da asa fica no corpo
		var a := QuadMesh.new()
		a.size = Vector2(0.19, 0.095) if k < 2 else Vector2(0.12, 0.065)
		a.center_offset = Vector3(a.size.x * 0.55, 0, 0)
		_asas.append(_peca(a, vidro, Vector3(0, 0.012 if k < 2 else -0.015, 0.02)))
	_luz.omni_range = 3.2
	_luz.light_energy = 0.0
	_luz.shadow_enabled = false
	add_child(_luz)
	_rastro.amount = 16
	_rastro.lifetime = 0.8
	_rastro.local_coords = false
	_rastro.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rastro.emission_sphere_radius = 0.05
	_rastro.gravity = Vector3(0, -0.5, 0)
	_rastro.initial_velocity_max = 0.12
	_rastro.scale_amount_min = 0.3
	_rastro.scale_amount_max = 1.0
	var some := Curve.new()
	some.add_point(Vector2(0, 1))
	some.add_point(Vector2(1, 0))
	_rastro.scale_amount_curve = some
	var g := QuadMesh.new()
	g.size = Vector2(0.06, 0.06)
	g.material = _brilho
	_rastro.mesh = g
	_rastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rastro)
	global_position = _lugar()

func _peca(malha: Mesh, m: Material, p := Vector3.ZERO, giro := Vector3.ZERO) -> MeshInstance3D:
	return Enfeite.peca(self, malha, m, p, giro)

func rodopiar(dura: float) -> void:
	## Gira junto com ele no "Aprendi no joguinho".
	rodando = dura
	soar(1.0, 0.5)

func soar(tom := 1.0, forte := 0.3) -> void:
	if dono.get_parent() is Jogo:
		(dono.get_parent() as Jogo).sons.tocar("fadinha", forte, tom)

func _lugar() -> Vector3:
	## Onde ela quer estar agora.
	var p := dono.global_position
	if rodando > 0.0:
		var a := rodando * TAU * 4.0
		return p + Vector3(cos(a) * 1.7, 1.0 + sin(a * 0.5) * 0.25, sin(a) * 1.7)
	if is_instance_valid(dono.carro):
		return dono.carro.global_position + dono.carro.global_basis * Vector3(0.9, float(dono.carro.dados.get("teto", 1.4)) + 0.35, 0.2) + Vector3(0, sin(_t * 2.6) * 0.08, 0)
	var alto := 1.72 - 0.5 * float(dono.comando.agachar) if dono.vida > 0.0 else 0.75
	if dono.nadando:
		alto = 2.0 if not dono.submerso else 1.4
	var volta := Vector3(0.50 + sin(_t * 0.7) * 0.12, alto + sin(_t * 2.3) * 0.07, 0.12 + cos(_t * 0.9) * 0.16)
	if is_instance_valid(perigo):  # aponta: fica do lado de onde ele vem
		var d := perigo.global_position - p
		d.y = 0.0
		return p + d.normalized() * 0.95 + Vector3(0, alto + sin(_t * 9.0) * 0.05, 0)
	return p + Basis(Vector3.UP, dono.rotation.y) * volta

func _procurar() -> void:
	perigo = null
	var perto := AVISA
	for i: Inspetor in get_tree().get_nodes_in_group("inimigos"):
		var d := i.global_position.distance_to(dono.global_position)
		if d < perto and i.ameaca() and not i.fora():
			perto = d
			perigo = i
	if perigo and _avisou <= 0.0 and dono in Partida.jogadores:
		soar(1.35, 0.22)
	if perigo:
		_avisou = 14.0         # só torna a soar depois de um tempo sem ninguém por perto

func _process(dt: float) -> void:
	visible = Partida.cena == "" and dono._visual.visible and not dono.efeitos.tem("invisivel")
	_rastro.emitting = visible
	_t += dt
	_avisou -= dt
	rodando = maxf(0.0, rodando - dt)
	_olha -= dt
	if _olha <= 0.0:
		_olha = 0.3
		_procurar()
	var quer := _lugar()
	var falta := quer - global_position
	if falta.length() > 12.0:  # ele foi levado para longe de uma vez
		global_position = quer
		_rastro.restart()
	else:
		global_position += falta * (1.0 - exp(-dt * (22.0 if rodando > 0.0 else 9.0 if dono.carro else 5.5)))
	if dono.comando and Vector2(falta.x, falta.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-falta.x, -falta.z), 1.0 - exp(-dt * 5.0))
	else:
		rotation.y = lerp_angle(rotation.y, dono.rotation.y, 1.0 - exp(-dt * 3.0))
	_cor = _cor.lerp(SUSTO if perigo else CALMA, 1.0 - exp(-dt * 7.0))
	var pulsa := 0.86 + sin(_t * (15.0 if perigo else 3.4)) * 0.14
	_miolo.albedo_color = _cor.lerp(Color.WHITE, 0.6)
	_brilho.albedo_color = Color(_cor.r, _cor.g, _cor.b, 0.9 * pulsa)
	_luz.light_color = _cor
	_luz.light_energy = 0.75 * pulsa * Carro.noite
	var bate := sin(_t * 34.0) * 0.75
	for k in 4:
		var lado := 1.0 if k % 2 == 0 else -1.0
		_asas[k].rotation = Vector3(0, 0.0 if lado > 0 else PI, 0) + Vector3(0, -lado * 0.35, (0.45 if k < 2 else -0.35) + bate * (0.6 if k < 2 else 0.45))
