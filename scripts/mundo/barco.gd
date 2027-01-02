class_name Barco
extends Carro
## Barco com a mesma cara de um Carro: quem entra vira motorista ou passageiro, e a câmera, o radar e as
## missões nem percebem a diferença. Fica fora do grupo "carros": o trânsito não o conhece.
## Os números de cada um estão em dados/barcos.json.

const AGARRA := 1.4          ## quanto a quilha segura o escorregão de lado, por segundo

static var modelos: Dictionary = {}

var alcance := 5.0
var agua := 0.0              ## altura da água onde ele vive
var rastro: BarcoRastro
var _t := randf() * 9.0
var _arfa := Vector3.ZERO    ## o casco: x = proa para cima, y = altura, z = deita na curva
var _spray: CPUParticles3D
var _lampada: OmniLight3D

func _ready() -> void:
	add_to_group("barcos")
	add_to_group("usaveis")
	dados = modelos[tipo]
	agua = global_position.y
	alcance = 3.4 + dados.L * 0.25
	collision_layer = 8
	collision_mask = 1 | 8
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_casco.name = "casco"
	add_child(_casco)
	BarcoMalha.montar(self, _casco, tipo, dados, cor)
	rastro = BarcoRastro.new()
	rastro.largura = dados.W
	add_child(rastro)
	_spray = Agua.mundo._gota()
	_spray.reparent(_casco, false)
	_spray.position = Vector3(0, 0.05, -dados.L * 0.28)
	_spray.one_shot = false
	_spray.explosiveness = 0.0
	_spray.amount = 40
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(dados.W * 0.45, 0.05, 0.5)
	_spray.direction = Vector3(0, 0.8, 0.5)
	_lampada = OmniLight3D.new()
	_lampada.light_color = Color(1.0, 0.86, 0.62)
	_lampada.omni_range = 9.0
	_lampada.light_energy = 1.4
	_lampada.position = Vector3(0, dados.teto + 0.3, -0.6)
	_lampada.visible = false
	_casco.add_child(_lampada)

func acender(sim: bool) -> void:
	_lampada.visible = sim

func capotar(_giro_: Vector3) -> void:
	pass

func canta() -> float:
	return 0.0

func rodas_de_tras() -> Array[Vector3]:
	return []

func assento(p: Personagem) -> Transform3D:
	var i := 0 if p == motorista else passageiros.find(p) + 1
	var b: Array = dados.bancos[mini(i, dados.bancos.size() - 1)]
	return _casco.global_transform * Transform3D(Basis(), Vector3(b[0], b[1], b[2]))

# ---------- subir e descer ----------

func dica(quem: Personagem) -> String:
	if quem.carro or passageiros.size() + (1 if motorista else 0) >= int(dados.vagas):
		return ""
	return ("subir: " if motorista else "pilotar: ") + dados.nome

func usar(quem: Personagem) -> void:
	if dica(quem) == "":
		return
	quem.entrar(self)
	if quem == motorista:
		acender(Carro.noite > 0.4)
		Partida.aconteceu("dirigir", tipo)
	for a: Personagem in get_tree().get_nodes_in_group("personagens"):
		if a.amigo_de == quem and not a.carro and passageiros.size() + 1 < int(dados.vagas) and a.global_position.distance_to(quem.global_position) < 14.0:
			a.entrar(self)

func desembarque(p: Personagem) -> Vector3:
	## No píer, se houver um do lado; na areia, se a água for rasa; senão, na água mesmo.
	var eu := global_position
	for x in Agua.mundo.pieres:
		var d := clampf((eu - x[0]).dot(x[1]) + p.vaga * 0.8 * float(p.amigo_de != null), 0.5, x[2] - 0.5)
		var q: Vector3 = x[0] + x[1] * d
		if Vector2(q.x - eu.x, q.z - eu.z).length() < dados.W / 2 + 3.2:
			return Vector3(q.x, x[3] + 0.1, q.z)
	for v: Vector3 in [-global_basis.z * (dados.L / 2 + 0.8), global_basis.x * (dados.W / 2 + 0.9), -global_basis.x * (dados.W / 2 + 0.9)]:
		var q := eu + v
		var h := agua - Agua.fundura(q - Vector3(0, 0.5, 0))
		if agua - h < 1.0:
			return Vector3(q.x, h + 0.15, q.z)
	var lado := 1.0 if p.vaga % 2 == 0 else -1.0
	return eu + global_basis.x * lado * (dados.W / 2 + 0.6) + global_basis.z * p.vaga * 0.7 - Vector3(0, Personagem.BOIA, 0)

# ---------- navegar ----------

func _physics_process(dt: float) -> void:
	_t += dt
	if remoto:  # a Rede põe onde ele está; aqui só balança
		_no_balanco(velocidade, dt)
		return
	var c := ultimo_comando()
	var manda := motorista != null and motorista.vida > 0.0 and not motorista.em_cena
	if motorista and motorista.em_cena:
		velocidade = 0.0
		lateral = 0.0
	var acelera := c.mover.y if manda else 0.0
	var vm: float = dados.vmax
	var antes := velocidade
	velocidade += acelera * dados.acel * (1.0 if acelera > 0.0 else 0.45) * dt
	velocidade -= velocidade * (dados.acel / vm if absf(acelera) > 0.05 else 0.42) * dt  # a água freia sozinha
	if manda and c.freio_mao:
		velocidade = move_toward(velocidade, 0.0, 3.0 * dt)
	velocidade = clampf(velocidade, -vm * 0.3, vm)
	var leme: float = -c.mover.x if manda else 0.0
	var pega := clampf(absf(velocidade) / 5.0, 0.0, 1.0) * (1.0 - 0.35 * absf(velocidade) / vm)
	_giro = lerpf(_giro, leme * dados.volta * pega * signf(velocidade), 1.0 - exp(-dt * 2.4))
	_girar(_giro * dt)
	lateral *= exp(-dt * AGARRA)
	_encalhar(dt)
	var ideal := Agua.mundo.segura(global_position, plano())
	velocity = Vector3(ideal.x, 0, ideal.z)
	var parado := velocity.length() < 0.02
	if not parado:
		var de := global_position
		move_and_slide()
		var andou := (global_position - de) / dt
		andou.y = 0.0
		if (ideal - andou).length() > 1.0:
			tranco = maxf(tranco, (ideal - andou).length())
			_mudar_plano(andou * 0.7)
		_atropelar()
	_no_balanco(antes, dt)

func _no_balanco(antes: float, dt: float) -> void:
	# o casco: arfa na onda, empina quando acelera e deita para dentro da curva
	var corre := clampf(absf(velocidade) / 12.0, 0.0, 1.0)
	var onda := sin(_t * 1.15) * 0.05 + sin(_t * 0.7 + global_position.x * 0.2) * 0.04
	var alvo := Vector3(sin(_t * 0.9) * 0.018 + clampf((velocidade - antes) / dt, -8.0, 8.0) * 0.012 + corre * 0.045 + sin(_t * 7.0) * 0.012 * corre, onda + corre * 0.05, sin(_t * 0.8 + 1.0) * 0.025 + _giro * corre * 0.30)
	_arfa = _arfa.lerp(alvo, 1.0 - exp(-dt * 4.0))
	global_position.y = agua
	_casco.position.y = _arfa.y
	_casco.rotation = Vector3(_arfa.x, 0, _arfa.z)
	rastro.passar(global_position + global_basis.z * dados.L * 0.42, global_basis.x, velocidade, dt)
	_spray.emitting = absf(velocidade) > 4.0
	_spray.initial_velocity_min = absf(velocidade) * 0.12
	_spray.initial_velocity_max = absf(velocidade) * 0.32

func _encalhar(dt: float) -> void:
	## No raso o barco para, e a própria água o devolve.
	for e: float in [-1.0, 1.0]:
		var p: Vector3 = global_position + global_basis.z * e * dados.L * 0.45
		if Agua.fundura(p - Vector3(0, 0.3, 0)) >= dados.calado:
			continue
		if velocidade * -e > 0.0:
			velocidade *= exp(-dt * 9.0)
			velocidade += e * 1.2 * dt
		var v := plano()
		if absf(lateral) > 0.1:
			_mudar_plano(v - global_basis.x * lateral * minf(1.0, dt * 8.0))

func _atropelar() -> void:
	if absf(velocidade) < 4.0:
		return
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		if p.carro or not p.nadando or p.has_meta("levou"):
			continue
		var l := global_transform.affine_inverse() * p.global_position
		if absf(l.x) < dados.W / 2 + 0.4 and absf(l.z) < dados.L / 2 + 0.5:
			p.set_meta("levou", true)
			var quem: WeakRef = weakref(p)
			get_tree().create_timer(1.5).timeout.connect(func():
				if quem.get_ref():
					(quem.get_ref() as Node).remove_meta("levou"))
			p.levar_dano(minf(25.0, maxf(0.0, p.vida - 1.0)))
			p.velocity = plano() * 0.6 + global_basis.x * (3.0 if l.x >= 0.0 else -3.0)
			tranco = maxf(tranco, 4.0)
