class_name Carro
extends CharacterBody3D
## Qualquer veículo. Obedece a um Comando: do jogador, do trânsito ou da inspetoria.
## Os números de cada um estão em dados/carros.json:
##   freio e aderencia em m/s², resposta = rapidez com que o bico obedece ao volante,
##   derrapa e derrapa_mao = graus de deriva no volante todo, sem e com freio de mão,
##   mola = quantos graus o casco inclina para cada m/s² de tranco.

const GRAVIDADE := 22.0
const DEGRAU := 0.3         ## quina mais alta que a roda ainda sobe: meio-fio e calçada alta
const SOBRA := 1.3        ## quanto o volante todo pede a mais do que o pneu aguenta
const SOBRA_MAO := 1.7
const RE := 7.0           ## velocidade máxima de ré
# capotar é só para o exagero
const DE_LADO := 12.0     ## tranco de lado, em m/s, que vira o carro numa batida com outro
const QUEDA_DE_LADO := 130.0  ## escorregão de lado x velocidade da queda, na hora de pousar
const RAMPA := 15.0       ## saindo a esta velocidade de uma rampa que só levanta um lado, ele gira
const QUILOS := 1000.0    ## "peso" nos dados é relativo: 1,0 é um hatch de uma tonelada
const TRANCO_MAIOR := 30.0  ## nenhum empurrão muda mais que isto, em m/s: o carro roda e capota, mas não sai voando pelo mapa
const FUMACA := 45.0      ## soma dos trancos que faz o motor fumar

static var tipos: Dictionary = {}
static var pista_molhada := 0.0  ## 0 seca, 1 encharcada; a Chuva escreve aqui
static var noite := 0.0    ## 0 = dia, 1 = noite fechada; quem cuida da partida escreve aqui

signal empurrado(c: Carro, v: Vector3, onde: Vector3)  ## só no remoto: o tranco vai para o computador que manda nele
signal travou(c: Carro, t: float)     ## só no remoto: levou um band-aid do Jocar, e quem trava é o computador que manda nele
signal amassou(c: Carro, v: Vector3, onde: Vector3)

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
var capotado := false            ## rolando ou de rodas para cima; motor não pega
var tombo: CarroTombo            ## só existe em quem já capotou
var luzes: CarroLuzes
var estrago := 0.0               ## soma das batidas fortes
var _mossas := 0
var _torto := 0.0                ## há quanto tempo só um lado sobe a rampa
var _boneco: MeshInstance3D      ## quem dirige no trânsito, que não é um Personagem
var _escuro := false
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
var nitro_t := 0.0               ## segundos de nitro que ainda faltam
var nitro_novo := false          ## acabou de soltar uma carga; quem toca o som apaga
var remoto := false              ## dirigido noutro computador: a Rede põe onde ele está, aqui só gira roda e acende luz
var mundo_id := 0                ## em quem entrou na partida: o número deste carro do mundo de quem hospeda; qualquer um pode pegar
var preso_t := 0.0               ## segundos travado pelo band-aid gigante do Jocar
var jocar: Jocar                 ## o canhão, os espinhos e o turbo; só no Jocar
var _chama: Node3D               ## o fogo azul do escapamento, só enquanto tem nitro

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
	safe_margin = 0.02  # com a folga de fábrica, de 1 mm, o Godot refaz a conta do chão e o carro pesa o dobro
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	var alto: float = 0.7 if dados.has("moto") else dados.teto - dados.roda - 0.1
	caixa.size = Vector3(dados.W, alto, dados.L)
	forma.shape = caixa
	forma.position = Vector3(0, dados.roda + 0.1 + alto / 2, dados.get("meio", 0.0))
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
	luzes = CarroLuzes.new(self, _casco)
	if dados.get("jocar", false):
		jocar = Jocar.new()
		jocar.carro = self
		_casco.add_child(jocar)

func acender(sim: bool) -> void:
	## Faróis de verdade só no carro do jogador, para não pesar.
	if sim and _farois.is_empty():
		for x in ([0.0] if dados.has("moto") else [-dados.farol[0], dados.farol[0]] if dados.has("farol") else []):
			var l := SpotLight3D.new()
			l.position = Vector3(x, dados.farol[1], dados.farol[2] - 0.1)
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
	var b: Array = dados.banco
	return _casco.global_transform * Transform3D(Basis(), Vector3(b[0] * (-1.0 if i % 2 == 0 else 1.0), b[1], b[2] + i / 2 * dados.fila))

func quem_esta() -> Array[Personagem]:
	var r: Array[Personagem] = passageiros.duplicate()
	if motorista:
		r.push_front(motorista)
	return r

func ultimo_comando() -> Comando:
	return motorista.comando if motorista else comando

func plano() -> Vector3:
	## Velocidade no chão, no mundo.
	if tombo and tombo.rolando():
		return tombo.velocidade() * Vector3(1, 0, 1)
	return Basis(Vector3.UP, rotation.y) * Vector3(lateral, 0, -velocidade)

func deriva() -> float:
	## Ângulo entre o bico e o caminho, em radianos. Positivo: o carro escorrega para a direita.
	return atan2(lateral, velocidade) if not capotado and velocidade > 1.0 and Vector2(velocidade, lateral).length() > 3.0 else 0.0

func canta() -> float:
	## Quanto o pneu está cantando, de 0 a 1: escorregando de lado ou com a roda presa no freio de mão.
	if _ar > 0.0 or _sobre or capotado:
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
	_aparencia()
	_nitro(dt)
	preso_t = maxf(0.0, preso_t - dt)
	if remoto:
		_volante = lerpf(_volante, -ultimo_comando().mover.x * 0.4, 1.0 - exp(-dt * 7.0))
		_girar_rodas(ultimo_comando(), dt)
		return
	if capotado:
		if tombo.ocupado():
			tombo.passo(dt)
		else:
			tombo.deitado(dt)
		return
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
	if not capotado:
		_acompanhar_chao(dt)
	if capotado:
		return
	_balancar(forca, dt)
	_girar_rodas(c, dt)

func _girar_rodas(c: Comando, dt: float) -> void:
	var esterco := clampf(_volante - deriva() * 0.8, -0.65, 0.65)  # na derrapagem a roda aponta para o caminho
	for i in _rodas.size():
		var gira: float = 0.0 if c.freio_mao and ligado and i >= _rodas.size() / 2 else velocidade / dados.roda * dt
		_rodas[i].rotation = Vector3(fposmod(_rodas[i].rotation.x - gira, TAU), esterco if i < _rodas.size() / 2 else 0.0, 0)

func _aparencia() -> void:
	## Luzes e o motorista do trânsito. Só mexe em alguma coisa quando muda.
	var escuro := noite > 0.4
	if escuro != _escuro:
		_escuro = escuro
		if motorista:  # anoiteceu com gente dirigindo: o farol de verdade acende sozinho
			acender(escuro)
	luzes.atualizar(ultimo_comando(), not _farois.is_empty() and _farois[0].visible)
	var tem := ligado and not motorista and dados.has("banco")
	if tem and not _boneco:
		_boneco = CarroMalha.boneco(tipo == "viatura")
		_boneco.position = Vector3(-dados.banco[0], dados.banco[1], dados.banco[2])
		_casco.add_child(_boneco)
	if _boneco:
		_boneco.visible = tem

func _motor(c: Comando, dt: float) -> void:
	if preso_t > 0.0:  # as rodas coladas: arrasta até parar
		velocidade = move_toward(velocidade, 0.0, dados.freio * 1.6 * dt)
		return
	var acelera := c.mover.y if ligado else 0.0
	var a: float = dados.acel
	var vm: float = dados.vmax * (float(peca_da_loja("nitro").vmax) if nitro_t > 0.0 else 1.0)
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
	if nitro_t > 0.0 and ligado and velocidade > -0.5:  # o nitro empurra até com o pé fora do acelerador
		velocidade = minf(vm, velocidade + float(peca_da_loja("nitro").empurrao) * dt)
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
	var ad := aderencia()
	var pega: float = ad * (0.5 if mao else 1.0 - 0.1 * pedal)
	var teto: float = ad * (SOBRA_MAO if mao else SOBRA)
	var quer: float = velocidade / (dados.eixo * 2.0) * tan(_volante) * (1.5 if mao else 1.0)
	quer = clampf(quer, -teto / v, teto / v)
	# quanto mais de lado, mais o bico volta para o caminho: o equilíbrio é o ângulo pedido nos dados
	var volta: float = (teto - pega) / (deg_to_rad((dados.derrapa_mao if mao else dados.derrapa) * peca("pneu", "derrapa")) * v)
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
		velocity -= (Vector3.UP if do_transito else global_basis.y) * 2.0  # aperta contra o chão; na ladeira, apertar reto para baixo empurrava o carro para trás
	else:
		_queda -= GRAVIDADE * dt
		velocity = ideal + Vector3(0, _queda, 0)
	move_and_slide()
	var degrau := estava and is_on_wall() and absf(velocidade) > 0.4 and motorista in Partida.jogadores and _subir_degrau()  # o trânsito fica na pista
	if is_on_floor():
		if estava:  # degrau: o casco fica para trás e a mola traz de volta
			_mola.y -= clampf(global_position.y - de.y - _queda * dt, -0.08, 0.08)
		else:
			_mola_v.y += maxf(_queda, -9.0) * 0.2
			if absf(lateral) > 5.0 and absf(lateral * _queda) > limite_pouso():
				capotar(_para_o_lado(plano()))
				return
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
	if not degrau and not _bater(ideal) and not _sobre:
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
				o._batida_de_lado(-n * impulso / o.dados.peso)
				impulso /= dados.peso
			empurrar(n * impulso, onde)
			if o:
				_batida_de_lado(n * impulso)
			if capotado:
				return true
			var v := plano()  # raspar gasta um pouco, sem grudar
			var corre := v - n * v.dot(n)
			_mudar_plano(v - corre.limit_length(impulso * 0.12))
	var perdeu := (plano() - ideal).length()
	if bateu and perdeu > 5.0 and motorista and not capotado:
		motorista.levar_dano(perdeu * 0.35 * blindagem())
	return bateu

func empurrar(v: Vector3, onde := Vector3.INF) -> void:
	## Muda a velocidade de uma vez. Fora do centro, também faz rodar.
	v = v.limit_length(TRANCO_MAIOR)
	if remoto:
		if v.length() > 0.3:
			empurrado.emit(self, v, onde)
		return
	_mudar_plano(plano() + v)
	tranco = maxf(tranco, v.length())
	if onde != Vector3.INF:
		var braco := onde - global_position
		_giro = clampf(_giro + (braco.z * v.x - braco.x * v.z) * 6.0 / (dados.L * dados.L + dados.W * dados.W), -4.0, 4.0)
	var l := Basis(Vector3.UP, rotation.y).inverse() * v
	_mola_v += Vector3(-l.z, 0, -l.x) * 0.07 if not dados.has("moto") else Vector3.ZERO
	if v.length() > 6.0 and onde != Vector3.INF:
		_estragar(v, onde)

func _estragar(v: Vector3, onde: Vector3) -> void:
	## Lataria amassada onde bateu e, com muita pancada somada, fumaça no capô.
	if blindagem() < 1.0:
		v *= blindagem()
		if v.length() < 3.0:  # a chapa nem sente
			return
	estrago += v.length()
	amassou.emit(self, v, onde)
	if dados.has("moto"):
		return
	var perto := Partida.jogadores.is_empty() or Partida.jogadores.any(func(p): return p.global_position.distance_to(global_position) < 70.0)
	if _mossas < 5 and perto:
		_mossas += 1
		var volta := _casco.global_transform.affine_inverse()
		CarroMalha.amassar(_casco, volta * onde, (volta.basis * v).normalized(), clampf(v.length() * 0.015, 0.08, 0.2))
	if estrago > FUMACA and not _casco.has_node("fumaca"):
		_casco.add_child(_fumaca())

func blindagem() -> float:
	## Quanto da pancada passa para dentro: 1 é um carro comum.
	return float(dados.get("blindado", 1.0))

func prender(t: float) -> void:
	## Band-aid gigante em cima: as rodas travam por t segundos.
	if remoto:
		travou.emit(self, t)
		return
	preso_t = maxf(preso_t, t)

func pintar(nova: Color) -> void:
	cor = nova
	CarroMalha.pintar(_casco, dados.modelo, nova)

func consertar() -> void:
	## Como novo: lataria no lugar, motor sem fumaça e pneu cheio.
	estrago = 0.0
	_mossas = 0
	CarroMalha.desamassar(_casco, dados.modelo)
	var f := _casco.get_node_or_null("fumaca")
	if f:
		_casco.remove_child(f)
		f.queue_free()
	if has_meta("furados"):
		remove_meta("furados")
		dados = tipos[tipo]
		for r in _rodas:
			r.scale = Vector3.ONE

func _fumaca() -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.name = "fumaca"
	f.position = Vector3(0, dados.teto * 0.62, dados.meio - dados.L * 0.36)
	f.amount = 14
	f.lifetime = 1.8
	f.local_coords = false
	f.direction = Vector3.UP
	f.spread = 14.0
	f.gravity = Vector3(0, 0.5, 0)
	f.initial_velocity_min = 0.7
	f.initial_velocity_max = 1.3
	f.scale_amount_min = 0.5
	f.scale_amount_max = 1.1
	f.visibility_range_end = 80.0
	var folha := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.set_color(0, Color.WHITE)
	t.gradient.set_color(1, Color(1, 1, 1, 0))
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = t
	folha.material = m
	f.mesh = folha
	var some := Gradient.new()
	some.set_color(0, Color(0.22, 0.22, 0.23, 0.6))
	some.set_color(1, Color(0.45, 0.45, 0.46, 0.0))
	f.color_ramp = some
	return f

# ---------- capotar ----------

func _batida_de_lado(v: Vector3) -> void:
	if remoto:  # quem manda nele é que vê se capota
		return
	var l := Basis(Vector3.UP, rotation.y).inverse() * v
	if absf(l.x) > DE_LADO * peca("suspensao", "de_lado") and absf(l.x) > absf(l.z):
		capotar(_para_o_lado(v))

func _para_o_lado(v: Vector3) -> Vector3:
	## Giro de quem tropeça nas próprias rodas indo para v.
	return Vector3.UP.cross(v).normalized() * clampf(2.0 + v.length() * 0.25, 4.0, 7.0)

func capotar(giro: Vector3) -> void:
	## giro em rad/s, no mundo. Moto não capota.
	if capotado or remoto or dados.has("moto"):
		return
	var v := plano()
	if motorista:
		motorista.levar_dano((8.0 + minf(27.0, v.length() * 0.9)) * blindagem())
	if not tombo:
		tombo = CarroTombo.new(self)
		tombo.position = Vector3(0, dados.teto / 2, dados.meio)
		add_child(tombo)
	tranco = maxf(tranco, 8.0)
	estrago += 15.0
	ligado = false
	capotado = true
	tombo.rolar(v + Vector3(0, maxf(3.4, -_queda * 0.2), 0), giro + Vector3(0, _giro * 0.5, 0))
	velocidade = 0.0
	lateral = 0.0
	_giro = 0.0
	_volante = 0.0
	_mola = Vector3.ZERO
	_mola_v = Vector3.ZERO
	_casco.transform = Transform3D.IDENTITY

func de_pe() -> void:
	## Voltou para cima das rodas, sozinho ou desvirado: anda de novo.
	capotado = false
	rotation = Vector3(0, atan2(global_basis.z.x, global_basis.z.z), 0)
	velocidade = 0.0
	lateral = 0.0
	_giro = 0.0
	_queda = 0.0
	_ar = 0.0
	_torto = 0.0
	ligado = motorista != null or do_transito

func _subir_degrau() -> bool:
	## Meio-fio e calçada alta: a roda bate numa quina baixa e o carro passa por cima, subindo ou descendo,
	## em vez de parar como numa parede. Só quinas até DEGRAU; muro continua sendo muro.
	var quer := global_basis * Vector3(lateral, 0, -velocidade)
	quer.y = 0.0
	if quer.length() < 0.3 or get_wall_normal().dot(quer.normalized()) > -0.3:
		return false
	var t := global_transform
	var cima := Vector3(0, DEGRAU, 0)
	if test_move(t, cima):
		return false
	t.origin += cima
	var frente := quer.normalized() * maxf(quer.length() * get_physics_process_delta_time(), 0.22)
	if test_move(t, frente):
		return false
	t.origin += frente
	var bate := KinematicCollision3D.new()
	if not test_move(t, Vector3(0, -DEGRAU - 0.08, 0), bate) or bate.get_normal().y < 0.45:
		return false
	t.origin += bate.get_travel()
	_mola.y -= clampf(t.origin.y - global_position.y, -0.12, 0.12)  # o casco sente o tranco, a mola devolve
	global_position = t.origin
	reset_physics_interpolation()
	return true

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
	if not do_transito and absf(velocidade) < 4.0 and _ar <= 0.0 and alt.max() > -INF and alt.min() == -INF and absf(rotation.x) < 0.3:
		# parado de nível numa ladeira forte, um eixo fica longe do chão: procura mais fundo, senão ele nunca se deita nela
		for i in alt.size():
			if alt[i] == -INF:
				var p := global_transform * Vector3(_rodas[i].position.x, 0, _rodas[i].position.z)
				var h := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - cima * 1.5, 1))
				if h:
					alt[i] = (h.position - p).dot(cima)
	var moto := dados.has("moto")
	var fr := maxf(alt[0], alt[1]) if not moto else alt[0]
	var tr := maxf(alt[2], alt[3]) if not moto else alt[1]
	if not moto:  # subindo rápido com um lado só na rampa: o outro fica para trás e ele gira
		var desnivel := clampf(maxf(alt[1], alt[3]), -0.8, 0.8) - clampf(maxf(alt[0], alt[2]), -0.8, 0.8)
		_torto = _torto + dt if absf(desnivel) > 0.45 and velocidade > RAMPA and velocity.y > 2.0 else 0.0
		if _torto > 0.15:
			capotar(global_basis.z * signf(desnivel) * clampf(velocity.y * 0.9, 4.0, 6.0))
			return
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
	var k: float = deg_to_rad(dados.mola * peca("suspensao", "mola"))
	var alvo := Vector3(clampf(forca.y, -15.0, 15.0) * k, 0, clampf(forca.x, -15.0, 15.0) * k)
	if dados.has("moto"):
		alvo.z = -atan(forca.x / 18.0)
	_mola_v += ((alvo - _mola) * 90.0 - _mola_v * 9.0) * dt
	_mola += _mola_v * dt
	var lim := 0.8 if dados.has("moto") else 0.16
	_mola = _mola.clamp(Vector3(-0.16, -0.13, -lim), Vector3(0.16, 0.10, lim))
	_casco.position.y = _mola.y
	_casco.rotation = Vector3(_mola.x, 0, _mola.z)

# ---------- autopeças: nitro e peças ----------
# Decisão: o que se compra na autopeças é da turma, não de um carro. Vale em qualquer carro que um
# jogador dirigir (o roubado na rua também); o trânsito e a inspetoria nunca têm.

static var _loja := {}           ## item de dados/servicos.json por "nitro", "pneu" e "suspensao"

static func peca_da_loja(nome: String) -> Dictionary:
	if _loja.is_empty():
		for o in Servicos.carregar().autopecas.itens:
			_loja[o.get("peca", o.faz)] = o
	return _loja[nome]

func do_jogador() -> bool:
	return motorista != null and Partida.jogadores.has(motorista)

func peca(nome: String, campo: String) -> float:
	## O número que a peça muda; 1 sem ela ou com outra pessoa dirigindo.
	if not do_jogador() or not Partida.pecas.get(nome, false):
		return 1.0
	return float(peca_da_loja(nome).get(campo, 1.0))

func aderencia() -> float:
	## Na pista molhada o carro de quem joga escorrega mais; barco não sente.
	return float(dados.aderencia) * peca("pneu", "aderencia") * (1.0 - 0.22 * pista_molhada * float(do_jogador()))

func limite_pouso() -> float:
	## Escorregão de lado x velocidade da queda que o pouso aguenta sem capotar.
	return QUEDA_DE_LADO * peca("pneu", "pouso")

func usar_nitro() -> bool:
	## Solta uma carga, se tem e se ninguém já está queimando uma. O Jocar usa o tanque dele.
	if jocar and nitro_t <= 0.0 and do_jogador() and ligado and not capotado:
		return jocar.turbo()
	if nitro_t > 0.0 or not do_jogador() or not ligado or capotado or Partida.nitro <= 0:
		return false
	Partida.nitro -= 1
	Partida._guardar()
	nitro_t = float(peca_da_loja("nitro").segundos)
	nitro_novo = true
	return true

func _nitro(dt: float) -> void:
	var c := ultimo_comando()
	if c.nitro:
		c.nitro = false
		usar_nitro()
	if capotado or not ligado:
		nitro_t = 0.0
	nitro_t = maxf(0.0, nitro_t - dt)
	if nitro_t > 0.0 and not _chama:
		_chama = _fogo()
		_casco.add_child(_chama)
	if _chama:
		_chama.visible = nitro_t > 0.0
		if _chama.visible:  # tremendo, e mais curto quando a carga acaba
			var k := clampf(nitro_t / 0.4, 0.3, 1.0) * randf_range(0.8, 1.15)
			for f in _chama.get_children():
				if f is MeshInstance3D:
					f.scale = Vector3(1.0, k, 1.0)
			(_chama.get_node("luz") as OmniLight3D).light_energy = 2.2 * k

func _fogo() -> Node3D:
	## Duas chamas azuis saindo do escapamento, com brilho que acende o chão atrás.
	var n := Node3D.new()
	n.name = "chama"
	var moto := dados.has("moto")
	var atras: float = dados.get("meio", 0.0) + dados.L / 2.0 + 0.05
	var y: float = dados.roda * (0.9 if moto else 0.75)
	var lados := [0.0] if moto else [-dados.W * 0.28, dados.W * 0.28]
	for x: float in lados:
		for camada in 2:  # fora azul, miolo quase branco
			var m := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.09 if camada == 0 else 0.05
			cone.height = 0.75 if camada == 0 else 0.45
			cone.radial_segments = 10
			cone.rings = 1
			cone.cap_top = false
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.albedo_color = Color(0.25, 0.55, 1.0, 0.85) if camada == 0 else Color(0.85, 0.95, 1.0, 0.95)
			cone.material = mat
			m.mesh = cone
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# o cone nasce em pé; deita para trás (+z), com a boca no cano
			var b := Basis(Vector3.RIGHT, PI / 2)
			m.transform = Transform3D(b, Vector3(x, y, atras))
			m.mesh = cone
			# o pivô do cone é o meio: empurra meio comprimento para fora
			m.position += Vector3(0, 0, cone.height / 2.0)
			n.add_child(m)
	var l := OmniLight3D.new()
	l.name = "luz"
	l.position = Vector3(0, y, atras + 0.5)
	l.light_color = Color(0.35, 0.6, 1.0)
	l.light_energy = 2.2
	l.omni_range = 4.5
	n.add_child(l)
	return n
