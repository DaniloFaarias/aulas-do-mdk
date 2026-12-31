class_name Carro
extends CharacterBody3D
## Qualquer veículo. Obedece a um Comando: do jogador, do trânsito ou da inspetoria.
## Os números de cada um estão em dados/carros.json:
##   freio e aderencia em m/s², resposta = rapidez com que o bico obedece ao volante,
##   derrapa e derrapa_mao = graus de deriva no volante todo, sem e com freio de mão,
##   mola = quantos graus o casco inclina para cada m/s² de tranco.

const GRAVIDADE := 22.0
const SOBRA := 1.3        ## quanto o volante todo pede a mais do que o pneu aguenta
const SOBRA_MAO := 1.7
const RE := 7.0           ## velocidade máxima de ré

static var tipos: Dictionary = {}

var tipo := "hatch"
var dados: Dictionary
var cor := Color.WHITE
var motorista: Personagem
var passageiros: Array[Personagem] = []
var comando := Comando.new()     ## usado quando quem dirige não é um Personagem
var velocidade := 0.0            ## para a frente do carro, em m/s
var lateral := 0.0               ## para a direita do carro, em m/s: é a derrapagem
var tranco := 0.0                ## força da última batida; quem toca o som zera
var do_transito := false
var ligado := false
var _volante := 0.0
var _rodas: Array[Node3D] = []
var _farois: Array[SpotLight3D] = []
var _casco := Node3D.new()       ## lataria e faróis, que balançam sobre as rodas
var _giro := 0.0                 ## quanto o carro está girando, em rad/s
var _ar := 0.0                   ## há quanto tempo está sem chão
var _sobre: Carro                ## outro carro que está debaixo deste
var _queda := 0.0                ## velocidade vertical no ar
var _mola := Vector3.ZERO        ## x = bico para cima, y = altura, z = inclinação para a esquerda
var _mola_v := Vector3.ZERO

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
	_casco.name = "casco"
	add_child(_casco)
	_rodas = CarroMalha.montar(_casco, dados, cor)
	if not dados.has("moto"):  # na moto a roda deita junto
		for r in _rodas:
			_casco.remove_child(r)
			add_child(r)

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
			_casco.add_child(l)
			_farois.append(l)
	for l in _farois:
		l.visible = sim

func assento(p: Personagem) -> Transform3D:
	var i := 0 if p == motorista else passageiros.find(p) + 1
	if dados.has("moto"):
		return _casco.global_transform * Transform3D(Basis(), Vector3(0, 0.12, 0.30 + i * 0.36))
	var fila := i / 2
	return _casco.global_transform * Transform3D(Basis(), Vector3((-0.42 if i % 2 == 0 else 0.42) * dados.W * 0.5, dados.teto - 1.40, 0.22 + fila * 0.72))

func ultimo_comando() -> Comando:
	return motorista.comando if motorista else comando

func plano() -> Vector3:
	## Velocidade no chão, no mundo.
	return Basis(Vector3.UP, rotation.y) * Vector3(lateral, 0, -velocidade)

func deriva() -> float:
	## Ângulo entre o bico e o caminho, em radianos. Positivo: o carro escorrega para a direita.
	return atan2(lateral, velocidade) if velocidade > 1.0 and Vector2(velocidade, lateral).length() > 3.0 else 0.0

func canta() -> float:
	## Quanto o pneu está cantando, de 0 a 1: escorregando de lado ou com a roda presa no freio de mão.
	if _ar > 0.0 or _sobre:
		return 0.0
	var trava := 0.6 if ultimo_comando().freio_mao and ligado and absf(velocidade) > 4.0 else 0.0
	return maxf(trava, clampf((absf(lateral) - 1.0) / 5.0, 0.0, 1.0))

func rodas_de_tras() -> Array[Vector3]:
	## Onde cada roda de trás encosta no chão, no mundo.
	var r: Array[Vector3] = []
	for i in range(_rodas.size() / 2, _rodas.size()):
		var p := _rodas[i].position
		r.append(global_transform * Vector3(p.x, p.y - dados.roda, p.z))
	return r

func _mudar_plano(v: Vector3) -> void:
	var l := Basis(Vector3.UP, rotation.y).inverse() * v
	velocidade = -l.z
	lateral = l.x

func _physics_process(dt: float) -> void:
	if not ligado and not _sobre and _ar <= 0.0 and Vector2(velocidade, lateral).length() < 0.05 and absf(_giro) < 0.02 and _mola.length() + _mola_v.length() < 0.004 and is_on_floor():
		return
	var c := ultimo_comando()
	var no_chao := _ar < 0.08 and not _sobre
	var antes := Vector2(lateral, velocidade)
	if no_chao:
		_motor(c, dt)
	var forca := Vector2(0, (velocidade - antes.y) / dt)  # o que os pneus fizeram: x = lado, y = frente
	var vira := -c.mover.x if ligado else 0.0
	var rapido := clampf(absf(velocidade) / 26.0, 0.0, 1.0)
	_volante = lerpf(_volante, vira * lerpf(0.62, 0.11, sqrt(rapido)), 1.0 - exp(-dt * 7.0))
	if no_chao:
		forca.x = _pneus(c.freio_mao and ligado, absf(vira), absf(c.mover.y) if ligado else 0.0, dt)
	else:
		_girar(_giro * dt)
	_andar(dt)
	_acompanhar_chao(dt)
	_balancar(forca, dt)
	var esterco := clampf(_volante - deriva() * 0.8, -0.65, 0.65)  # na derrapagem a roda aponta para o caminho
	for i in _rodas.size():
		var gira: float = 0.0 if c.freio_mao and ligado and i >= _rodas.size() / 2 else velocidade / dados.roda * dt
		_rodas[i].rotation = Vector3(fposmod(_rodas[i].rotation.x - gira, TAU), esterco if i < _rodas.size() / 2 else 0.0, 0)

func _motor(c: Comando, dt: float) -> void:
	var acelera := c.mover.y if ligado else 0.0
	var a: float = dados.acel
	var vm: float = dados.vmax
	var mao := c.freio_mao and ligado
	if acelera > 0.0:
		if velocidade < 0.0:
			velocidade = minf(velocidade + acelera * dados.freio * dt, 0.5)
		elif velocidade < vm:
			velocidade = minf(vm, velocidade + acelera * a * (1.0 - 0.75 * velocidade / vm) * (0.4 if mao else 1.0) * dt)
	elif acelera < 0.0:
		if velocidade > 0.0:
			velocidade = maxf(velocidade + acelera * dados.freio * dt, -0.5)
		elif velocidade > -RE:
			velocidade = maxf(-RE, velocidade + acelera * a * 0.7 * dt)
	else:
		velocidade *= exp(-dt * 0.35)
	if mao:
		velocidade = move_toward(velocidade, 0.0, dados.freio * 0.45 * dt)
	if not ligado:
		velocidade = move_toward(velocidade, 0.0, dt * 6.0)
	if velocidade > vm or velocidade < -RE:  # passou do limite numa batida ou rodada: volta aos poucos
		velocidade = move_toward(velocidade, clampf(velocidade, -RE, vm), dt * 10.0)

func _girar(angulo: float) -> void:
	## Vira o bico sem mudar o caminho: a diferença vira velocidade lateral.
	var v := plano()
	rotation.y += angulo
	_mudar_plano(v)

func _pneus(mao: bool, vira: float, pedal: float, dt: float) -> float:
	## Volante e aderência. O pneu segura até um limite; o que o volante pede além disso solta a traseira.
	## Devolve a aceleração lateral que o pneu deu, positiva para a direita.
	var v := maxf(3.0, Vector2(velocidade, lateral).length())
	var pega: float = dados.aderencia * (0.5 if mao else 1.0 - 0.1 * pedal)
	var teto: float = dados.aderencia * (SOBRA_MAO if mao else SOBRA)
	var quer: float = velocidade / (dados.eixo * 2.0) * tan(_volante) * (1.5 if mao else 1.0)
	quer = clampf(quer, -teto / v, teto / v)
	# quanto mais de lado, mais o bico volta para o caminho: o equilíbrio é o ângulo pedido nos dados
	var volta: float = (teto - pega) / (deg_to_rad(dados.derrapa_mao if mao else dados.derrapa) * v)
	volta = lerpf(maxf(volta, 2.5), volta, vira)  # soltou o volante, endireita sozinho
	_giro = lerpf(_giro, quer - volta * deriva(), 1.0 - exp(-dt * dados.resposta))
	_girar(_giro * dt)
	var de := lateral
	lateral = move_toward(lateral, 0.0, pega * dt)
	return (lateral - de) / dt

func _andar(dt: float) -> void:
	var estava := is_on_floor()
	var de := global_position
	var ideal := plano()
	if estava:
		velocity = global_basis * Vector3(lateral, 0, -velocidade)
		_queda = velocity.y
		velocity.y -= 2.0  # aperta contra o chão
	else:
		_queda -= GRAVIDADE * dt
		velocity = ideal + Vector3(0, _queda, 0)
	move_and_slide()
	if is_on_floor():
		if estava:  # degrau: o casco fica para trás e a mola traz de volta
			_mola.y -= clampf(global_position.y - de.y - _queda * dt, -0.08, 0.08)
		else:
			_mola_v.y += maxf(_queda, -9.0) * 0.2
		_ar = 0.0
	else:
		_ar += dt
		if is_on_ceiling():
			_queda = minf(_queda, 0.0)
	_sobre = null
	for i in get_slide_collision_count():
		var k := get_slide_collision(i)
		if k.get_collider() is Carro and k.get_normal().y > 0.64:
			_sobre = k.get_collider()
	if _sobre:  # teto de carro não é chão: escorrega para o lado mais perto e cai
		var lado := _sobre.global_basis.x
		_mudar_plano(plano() + lado * (1.0 if (global_position - _sobre.global_position).dot(lado) >= 0.0 else -1.0) * 9.0 * dt)
	if not _bater(ideal) and not _sobre:
		var andou := (global_position - de) / dt
		andou.y = 0.0
		if ideal.length() > 0.5 and andou.dot(ideal.normalized()) < ideal.length() * 0.5:
			_mudar_plano(ideal.lerp(andou, 0.6))  # enroscou em algo que não é parede

func _bater(ideal: Vector3) -> bool:
	## Paredes tiram só a parte da velocidade que ia contra elas; carros trocam impulso conforme o peso.
	var bateu := false
	for i in get_slide_collision_count():
		var k := get_slide_collision(i)
		for j in k.get_collision_count():
			var n := k.get_normal(j)
			if absf(n.y) > 0.64:
				continue
			n = Vector3(n.x, 0, n.z).normalized()
			bateu = true
			var o := k.get_collider(j) as Carro
			var contra := (plano() - (o.plano() if o else Vector3.ZERO)).dot(n)
			if contra >= 0.0:
				continue
			var onde := k.get_position(j)
			var impulso := -contra * (1.25 if contra < -2.0 else 1.0)
			if o:
				impulso /= 1.0 / dados.peso + 1.0 / o.dados.peso
				o.empurrar(-n * impulso / o.dados.peso, onde)
				impulso /= dados.peso
			empurrar(n * impulso, onde)
			var v := plano()  # raspar gasta um pouco, sem grudar
			var corre := v - n * v.dot(n)
			_mudar_plano(v - corre.limit_length(impulso * 0.12))
	var perdeu := (plano() - ideal).length()
	if bateu and perdeu > 5.0 and motorista:
		motorista.levar_dano(perdeu * 0.35)
	return bateu

func empurrar(v: Vector3, onde := Vector3.INF) -> void:
	## Muda a velocidade de uma vez. Fora do centro, também faz rodar.
	_mudar_plano(plano() + v)
	tranco = maxf(tranco, v.length())
	if onde != Vector3.INF:
		var braco := onde - global_position
		_giro = clampf(_giro + (braco.z * v.x - braco.x * v.z) * 6.0 / (dados.L * dados.L + dados.W * dados.W), -4.0, 4.0)
	var l := Basis(Vector3.UP, rotation.y).inverse() * v
	_mola_v += Vector3(-l.z, 0, -l.x) * 0.07 if not dados.has("moto") else Vector3.ZERO

func _acompanhar_chao(dt: float) -> void:
	## Quatro raios, um por roda: o carro se deita na rampa e cada roda procura o seu chão.
	var espaco := get_world_3d().direct_space_state
	var cima := global_basis.y
	var alt: Array[float] = []
	for r in _rodas:
		var p := global_transform * Vector3(r.position.x, 0, r.position.z)
		var q := PhysicsRayQueryParameters3D.create(p + cima * 0.6, p - cima * 0.6, 1)
		var h := espaco.intersect_ray(q)
		alt.append((h.position - p).dot(cima) if h else -INF)
	var moto := dados.has("moto")
	var fr := maxf(alt[0], alt[1]) if not moto else alt[0]
	var tr := maxf(alt[2], alt[3]) if not moto else alt[1]
	var k := 1.0 - exp(-dt * 14.0)
	if _ar > 0.0 and maxf(fr, tr) < -0.15:  # no ar: o bico cai junto com o carro, sem capotar
		rotation.x = lerp_angle(rotation.x, clampf(atan2(_queda, maxf(8.0, absf(velocidade))) * 0.5, -0.3, 0.3), 1.0 - exp(-dt * 2.0))
		rotation.z = lerp_angle(rotation.z, 0.0, 1.0 - exp(-dt * 3.0))
	else:
		if fr > -INF and tr > -INF:
			var lados := 0.0
			if not moto:
				fr = (alt[0] + alt[1]) / 2 if minf(alt[0], alt[1]) > -INF else fr
				tr = (alt[2] + alt[3]) / 2 if minf(alt[2], alt[3]) > -INF else tr
				if alt.min() > -INF:
					lados = (alt[1] + alt[3] - alt[0] - alt[2]) / 2 / (dados.W - 0.16)
			rotation.x = clampf(rotation.x + atan((fr - tr) / (dados.eixo * 2.0)) * k, -0.7, 0.7)
			rotation.z = clampf(rotation.z + atan(lados) * k, -0.5, 0.5)
		elif fr == -INF and tr == -INF:  # em cima de outro carro, por exemplo
			rotation.x = lerp_angle(rotation.x, 0.0, k * 0.3)
			rotation.z = lerp_angle(rotation.z, 0.0, k * 0.3)
	if not moto:
		for i in _rodas.size():
			_rodas[i].position.y = lerpf(_rodas[i].position.y, dados.roda + clampf(alt[i], -0.08, 0.10), 1.0 - exp(-dt * 25.0))

func _balancar(forca: Vector2, dt: float) -> void:
	## Molas do casco: freou, mergulha; acelerou, empina; na curva, cai para fora (a moto deita para dentro).
	var k: float = deg_to_rad(dados.mola)
	var alvo := Vector3(clampf(forca.y, -15.0, 15.0) * k, 0, clampf(forca.x, -15.0, 15.0) * k)
	if dados.has("moto"):
		alvo.z = -atan(forca.x / 18.0)
	_mola_v += ((alvo - _mola) * 90.0 - _mola_v * 9.0) * dt
	_mola += _mola_v * dt
	var lim := 0.8 if dados.has("moto") else 0.16
	_mola = _mola.clamp(Vector3(-0.16, -0.13, -lim), Vector3(0.16, 0.10, lim))
	_casco.position.y = _mola.y
	_casco.rotation = Vector3(_mola.x, 0, _mola.z)
