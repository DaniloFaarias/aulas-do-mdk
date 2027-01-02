class_name Jocar
extends Node3D
## O que o Jocar, o carro secreto do Jojo, tem além de um carro: canhão no teto que solta band-aid gigante e
## trava quem leva, espinhos que saltam das rodas quando outro carro encosta, turbo curto de oxigênio de
## hospital, que se recarrega sozinho, e luzes laranja. Fica dentro do casco; os números do carro estão em dados/carros.json.

const RECARGA := 1.6          ## entre um band-aid e outro
const TURBO := 1.5            ## segundos de empurrão com o tanque cheio
const ENCHE := 9.0            ## segundos para o tanque encher
const PERTO := 1.5            ## folga do lado em que os espinhos saltam
const ALVO_MAIOR := 70.0
const LARANJA := Color(1.0, 0.48, 0.06)
const COBRE := Color(0.72, 0.38, 0.18)
const CHAPA := Color(0.10, 0.10, 0.11)

signal atirou(de: Vector3, v: Vector3)

var carro: Carro
var espera := 0.0
var oxigenio := 1.0
var espinhos := 0.0           ## 0 recolhidos, 1 para fora
var tiros := 0
var _torre := Node3D.new()
var _cano := Node3D.new()
var _boca := Node3D.new()
var _pontas: Array[Node3D] = []
var _brilho := OmniLight3D.new()
var _recuo := 0.0
var _rasgou := {}             ## carro -> segundos até o espinho poder pegar nele de novo
var _vapor: CPUParticles3D

func _ready() -> void:
	name = "jocar"
	_torre.position = Vector3(0, 1.58, 0.34)
	add_child(_torre)
	var metal := Texturas.liso(CHAPA, 0.5)
	var cobre := Texturas.liso(COBRE, 0.35)
	_peca(_torre, _cilindro(0.30, 0.34, 0.10), metal, Vector3(0, 0.05, 0))
	_peca(_torre, _cilindro(0.20, 0.24, 0.16), metal, Vector3(0, 0.17, 0))
	_cano.position.y = 0.22
	_torre.add_child(_cano)
	_peca(_cano, Enfeite.caixa(Vector3(0.30, 0.20, 0.46)), metal, Vector3(0, 0, 0.06))
	_peca(_cano, _cilindro(0.095, 0.105, 0.72), metal, Vector3(0, 0, -0.46), Vector3(PI / 2, 0, 0))
	for z in [-0.30, -0.78]:
		_peca(_cano, _cilindro(0.13, 0.13, 0.07), cobre, Vector3(0, 0, z), Vector3(PI / 2, 0, 0))
	_boca.position.z = -0.86
	_cano.add_child(_boca)
	# o tanque de oxigênio deitado atrás da cabine, com válvula e faixa branca
	var verde := Texturas.liso(Color(0.16, 0.42, 0.28), 0.4)
	_peca(self, _cilindro(0.13, 0.13, 0.96), verde, Vector3(0, 1.42, 1.44), Vector3(0, 0, PI / 2))
	_peca(self, _cilindro(0.133, 0.133, 0.16), Texturas.liso(Color(0.92, 0.92, 0.90), 0.5), Vector3(0, 1.42, 1.44), Vector3(0, 0, PI / 2))
	for l: float in [-1.0, 1.0]:
		_peca(self, Enfeite.bola(0.128), verde, Vector3(l * 0.48, 1.42, 1.44))
		_peca(self, _cilindro(0.15, 0.15, 0.05), metal, Vector3(l * 0.30, 1.42, 1.44), Vector3(0, 0, PI / 2))
		# luzes laranja: uma linha de cada lado e a barra de trás
		var luz := _peca(self, Enfeite.caixa(Vector3(0.02, 0.03, 1.7)), Enfeite.cor(LARANJA), Vector3(l * 1.005, 0.60, 0))
		luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_peca(self, _cilindro(0.045, 0.045, 0.16), cobre, Vector3(0.64, 1.42, 1.44), Vector3(0, 0, PI / 2))
	_peca(self, Enfeite.caixa(Vector3(1.30, 0.025, 0.03)), Enfeite.cor(LARANJA), Vector3(0, 1.415, 2.01))
	_peca(self, Enfeite.caixa(Vector3(0.84, 0.03, 0.03)), Enfeite.cor(LARANJA), Vector3(0, 1.00, -2.15))
	_brilho.light_color = LARANJA
	_brilho.light_energy = 1.6
	_brilho.omni_range = 3.4
	_brilho.position.y = 0.35
	_brilho.visible = false
	add_child(_brilho)
	for r in carro._rodas:  # uma coroa de espinhos em cada roda, para fora
		var fora := signf(r.position.x)
		var n := Node3D.new()
		n.position.x = fora * 0.15
		r.add_child(n)
		_peca(n, _cilindro(0.15, 0.17, 0.06), cobre, Vector3(fora * 0.02, 0, 0), Vector3(0, 0, PI / 2))
		for k in 6:
			var a := TAU * k / 6.0
			_peca(n, _cilindro(0.0, 0.045, 0.34), metal, Vector3(fora * 0.18, cos(a) * 0.20, sin(a) * 0.20), Vector3(0, 0, -fora * PI / 2))
		_peca(n, _cilindro(0.0, 0.07, 0.44), cobre, Vector3(fora * 0.23, 0, 0), Vector3(0, 0, -fora * PI / 2))
		n.scale.x = 0.1
		_pontas.append(n)
	_vapor = CPUParticles3D.new()
	_vapor.emitting = false
	_vapor.amount = 26
	_vapor.lifetime = 0.5
	_vapor.local_coords = false
	_vapor.position = Vector3(0, 0.62, 2.45)
	_vapor.direction = Vector3(0, 0.1, 1)
	_vapor.spread = 16.0
	_vapor.gravity = Vector3(0, 1.0, 0)
	_vapor.initial_velocity_min = 4.0
	_vapor.initial_velocity_max = 7.0
	_vapor.scale_amount_min = 0.5
	_vapor.scale_amount_max = 1.3
	_vapor.mesh = Enfeite.bola(0.11)
	_vapor.material_override = Enfeite.cor(Color(0.85, 0.97, 1.0, 0.35))
	add_child(_vapor)

static func _cilindro(de_cima: float, de_baixo: float, alto: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = de_cima
	c.bottom_radius = de_baixo
	c.height = alto
	c.radial_segments = 14
	c.rings = 1
	return c

static func _peca(pai: Node3D, malha: Mesh, m: Material, p := Vector3.ZERO, giro := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malha
	n.material_override = m
	n.position = p
	n.rotation = giro
	n.visibility_range_end = 140.0
	pai.add_child(n)
	return n

func turbo() -> bool:
	## O nitro daqui é de graça, mas só com o tanque cheio pela metade.
	if oxigenio < 0.5:
		return false
	carro.nitro_t = TURBO * oxigenio
	carro.nitro_novo = true
	oxigenio = 0.0
	return true

func _physics_process(dt: float) -> void:
	espera = maxf(0.0, espera - dt)
	oxigenio = minf(1.0, oxigenio + dt / ENCHE) if carro.nitro_t <= 0.0 else oxigenio
	_vapor.emitting = carro.nitro_t > 0.0
	_brilho.visible = Carro.noite > 0.3 and (carro.motorista != null or carro.remoto)
	_recuo = move_toward(_recuo, 0.0, dt * 1.2)
	_cano.position.z = _recuo
	var dono := carro.motorista
	var mira := -carro.global_basis.z
	if dono and carro.ligado and not carro.capotado:
		var c := dono.comando
		var alvo := c.alvo if c.alvo != Vector3.INF else carro.global_position + Vector3.FORWARD.rotated(Vector3.UP, c.olhar) * 40.0
		var t := alvo.distance_to(_cano.global_position) / CurativoGigante.RAPIDO
		mira = (alvo + Vector3(0, CurativoGigante.PESO * t * t / 2.0, 0) - _cano.global_position).normalized()  # o band-aid cai um pouco no caminho
		if c.atirar and espera <= 0.0 and not carro.remoto:
			_atirar(mira)
	var l := global_basis.inverse() * mira
	_torre.rotation.y = lerp_angle(_torre.rotation.y, atan2(-l.x, -l.z), 1.0 - exp(-dt * 12.0))
	_cano.rotation.x = lerp_angle(_cano.rotation.x, clampf(asin(clampf(l.y, -1.0, 1.0)), -0.15, 0.7), 1.0 - exp(-dt * 12.0))
	_espetar(dt)

func _atirar(mira: Vector3) -> void:
	espera = RECARGA
	tiros += 1
	_recuo = 0.16
	var de := _cano.global_position + mira * 1.0
	var v := mira * CurativoGigante.RAPIDO + carro.plano() * 0.6
	soltar(carro, de, v)
	atirou.emit(de, v)
	var j := _jogo()
	if j:
		j.sons.tocar("arremesso", 0.6, 0.6)
		j.sons.tocar("elastico", 0.5, 0.7)
		if carro.motorista == j.jogador:
			j.local.tranco(0.8)

func _jogo() -> Jogo:
	return carro.get_parent().get_parent() as Jogo if carro.get_parent() else null

static func soltar(de_quem: Carro, de: Vector3, v: Vector3, enfeite := false) -> CurativoGigante:
	var b := CurativoGigante.new()
	b.de_quem = de_quem
	b.velocidade = v
	b.enfeite = enfeite
	de_quem.get_parent().add_child(b)
	b.global_position = de
	b.reset_physics_interpolation()
	return b

func _espetar(dt: float) -> void:
	## Outro carro colado do lado: os espinhos saltam, empurram e furam o pneu dele.
	for k in _rasgou.keys():
		_rasgou[k] -= dt
		if not is_instance_valid(k) or _rasgou[k] <= 0.0:
			_rasgou.erase(k)
	var quer := 0.0
	if carro.motorista and carro.ligado and not carro.capotado and absf(carro.velocidade) > 2.0:
		for o: Carro in get_tree().get_nodes_in_group("carros"):
			if o == carro or o is Aeronave or o is Barco or o.global_position.distance_squared_to(carro.global_position) > 64.0:
				continue
			var q := carro.global_transform.affine_inverse() * o.global_position
			var folga: float = absf(q.x) - carro.dados.W / 2.0 - o.dados.W / 2.0
			if folga > PERTO or absf(q.z) > (carro.dados.L + o.dados.L) / 2.0:
				continue
			quer = 1.0
			if folga < 0.55 and espinhos > 0.6 and not _rasgou.has(o) and not carro.remoto:
				_rasgou[o] = 1.2
				var lado := carro.global_basis.x * signf(q.x)
				o.empurrar(lado * 4.0, o.global_position - lado * o.dados.W / 2.0)
				var j := _jogo()
				if j and not o.remoto:
					j.armas.furar(o, randi() % o._rodas.size())
	espinhos = move_toward(espinhos, quer, dt * 5.0)
	for n in _pontas:
		n.scale.x = lerpf(0.1, 1.0, espinhos)
