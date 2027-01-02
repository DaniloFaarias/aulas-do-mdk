class_name Aeronave
extends Carro
## Helicóptero e avião pequeno com a mesma cara de um Carro: quem entra vira piloto ou passageiro, e a
## câmera, o radar e as missões nem percebem a diferença. Fica fora do grupo "carros": o trânsito não o conhece.
## A física é a dos jogos de 2004, sem aerodinâmica de verdade. Os números estão em dados/aeronaves.json.
## Comando: no helicóptero, mover.y inclina para a frente e para trás, mover.x gira e subir sobe ou desce.
## No avião, subir acelera ou freia, mover.y arfa (para trás levanta o nariz) e mover.x deita a asa, que faz a curva.

const QUEDA := 22.0          ## gravidade de quem não está sendo segurado pelo rotor ou pela asa

static var modelos := {}
static var config := {}      ## o arquivo inteiro: lugares, heliponto, pista e mochila

var cid: Node                ## a cidade: dá a altura do chão onde a física ainda não montou
var alcance := 5.0
var rotor := 0.0             ## de 0 a 1: quanto o rotor (ou a hélice) está girando
var acelerador := 0.0        ## avião: de 0 a 1
var arfa := 0.0              ## avião: nariz para cima, em radianos
var rola := 0.0              ## avião: asa direita para baixo é negativo
var vel := Vector3.ZERO      ## velocidade no mundo
var no_chao := true
var altura := 0.0            ## metros do pé até o chão de baixo
var destruido := false
var pousos := 0              ## quantas vezes tocou o chão vindo do ar sem quebrar; o robô lê
var helice: Node3D
var cauda: Node3D
var disco: MeshInstance3D
var luzinhas: Array[MeshInstance3D] = []
var _som: AudioStreamPlayer3D
var _t := 0.0
var _incl := Vector2.ZERO    ## casco do helicóptero: x = bico para baixo, y = deita para o lado
var _farol: SpotLight3D

static func carregar_modelos() -> void:
	if modelos.is_empty():
		config = JSON.parse_string(FileAccess.get_file_as_string("res://dados/aeronaves.json"))
		modelos = config.tipos

static func de_voo(t: String) -> bool:
	carregar_modelos()
	return modelos.has(t)

func heli() -> bool:
	return dados.tipo == "heli"

func _ready() -> void:
	carregar_modelos()
	add_to_group("aeronaves")
	if not remoto:
		add_to_group("usaveis")
	dados = modelos[tipo]
	alcance = 3.2 + dados.L * 0.22
	collision_layer = 8
	collision_mask = 1 | 8
	floor_max_angle = deg_to_rad(38)
	floor_snap_length = 0.25
	safe_margin = 0.03
	for c: Array in dados.caixas:
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(c[0], c[1], c[2])
		f.shape = b
		f.position = Vector3(c[3], c[4], c[5])
		add_child(f)
	_casco.name = "casco"
	add_child(_casco)
	AeronaveMalha.montar(self, _casco, dados, cor)
	luzinhas[3].visible = false  # a que pisca só acende ligada
	_som = AeronaveSom.tocador(self, "rotor" if heli() else "helice")
	_som.position = Vector3(0, 2.5 if heli() else 1.3, 0 if heli() else -3.0)
	_farol = SpotLight3D.new()
	_farol.light_color = Color(1.0, 0.95, 0.82)
	_farol.light_energy = 6.0
	_farol.spot_range = 60.0
	_farol.spot_angle = 24.0
	_farol.position = Vector3(0, 0.7, -2.2) if heli() else Vector3(-1.5, 2.1, -1.5)
	_farol.rotation.x = -0.45 if heli() else -0.08
	_farol.visible = false
	_casco.add_child(_farol)

# ---------- o que o Carro faz e aqui não serve ----------

func acender(sim: bool) -> void:
	_farol.visible = sim

func capotar(_giro_: Vector3) -> void:
	pass

func canta() -> float:
	return 0.0

func deriva() -> float:
	return 0.0

func rodas_de_tras() -> Array[Vector3]:
	return []

func usar_nitro() -> bool:
	return false

func plano() -> Vector3:
	return Vector3(vel.x, 0, vel.z)

func _mudar_plano(v: Vector3) -> void:
	vel.x = v.x
	vel.z = v.z

func empurrar(v: Vector3, _onde := Vector3.INF) -> void:
	## Um carro bateu: só empurra, sem amassar a lataria feita por código.
	vel += Vector3(v.x, 0, v.z)
	tranco = maxf(tranco, v.length())
	estrago += v.length() * 0.5

func pintar(nova: Color) -> void:
	cor = nova

func consertar() -> void:
	estrago = 0.0
	destruido = false
	var f := _casco.get_node_or_null("fumaca")
	if f:
		_casco.remove_child(f)
		f.queue_free()

func assento(p: Personagem) -> Transform3D:
	var i := 0 if p == motorista else passageiros.find(p) + 1
	var b: Array = dados.bancos[mini(i, dados.bancos.size() - 1)]
	return _casco.global_transform * Transform3D(Basis(), Vector3(b[0], b[1], b[2]))

# ---------- subir e descer ----------

func dica(quem: Personagem) -> String:
	if quem.carro or destruido or passageiros.size() + (1 if motorista else 0) >= int(dados.vagas):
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

func pode_sair(quem: Personagem) -> bool:
	## No ar só sai quem tem a mochila a jato; os outros esperam o pouso.
	return altura < 2.5 or quem.mochila != null

# ---------- voar ----------

func _physics_process(dt: float) -> void:
	_t += dt
	if rotor > 0.0 or ligado:  # parado e desligado, nada gira nem pisca
		_girar_helices(dt)
	if remoto:  # a Rede põe onde ele está; aqui só gira
		rotor = move_toward(rotor, 1.0 if ligado else 0.0, dt * 0.5)
		if Engine.get_physics_frames() % 10 == 0:  # quem vai de carona só sai no chão
			_medir_chao()
		return
	var c := ultimo_comando()
	c.nitro = false
	var manda := motorista != null and motorista.vida > 0.0 and not motorista.em_cena and ligado and not destruido
	rotor = move_toward(rotor, 1.0 if manda else 0.0, dt * float(dados.liga if manda else dados.desliga))
	if not manda and no_chao and rotor <= 0.0 and vel.length() < 0.05:
		return  # estacionado: nem gasta a física
	_medir_chao()
	if heli():
		_helicoptero(c, manda, dt)
	else:
		_aviao(c, manda, dt)
	_andar(dt)
	velocidade = -global_basis.z.dot(plano())
	lateral = global_basis.x.dot(plano())

func _medir_chao() -> void:
	## Altura até o chão de baixo: pelo raio, e pela conta do terreno onde a física não montou.
	var de := global_position + Vector3(0, 0.6, 0)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de - Vector3(0, 400, 0), 1))
	var y: float = h.position.y if h else (cid.regiao.altura(global_position.x, global_position.z) if cid else global_position.y)
	if not h and cid and global_position.y < y - 0.3:  # o chão sumiu debaixo dele: volta para cima
		global_position.y = y
		vel.y = maxf(vel.y, 0.0)
	var agua := Agua.nivel(global_position) if Agua.mundo else -INF
	altura = global_position.y - maxf(y, agua)

func _helicoptero(c: Comando, manda: bool, dt: float) -> void:
	var segura := clampf((rotor - 0.6) / 0.4, 0.0, 1.0)  # rotor devagar não sustenta
	var quer := -QUEDA
	if manda:
		quer = c.subir * float(dados.sobe if c.subir > 0.0 else dados.desce)
		if altura > float(dados.teto_voo):
			quer = minf(quer, -1.0)
	var vy := lerpf(-QUEDA, quer, segura)
	vel.y = move_toward(vel.y, vy, (10.0 if segura > 0.99 else QUEDA) * dt)
	if no_chao and vel.y < 0.0:
		vel.y = -1.0
	var voando := not no_chao or vel.y > 0.5
	var frente := -global_basis.z
	var h := plano()
	var pede := c.mover.y if manda and voando else 0.0
	h += frente * pede * float(dados.acel) * segura * dt
	h *= exp(-dt * float(dados.acel) / float(dados.vmax))  # o ar freia: no bico todo para baixo, chega na vmax
	if not voando:
		h = h.move_toward(Vector3.ZERO, 14.0 * dt)  # esqui não escorrega
	vel.x = h.x
	vel.z = h.z
	var gira := -c.mover.x * deg_to_rad(dados.gira) * segura if manda and (voando or c.subir > 0.0) else 0.0
	_giro = lerpf(_giro, gira, 1.0 - exp(-dt * 3.0))
	rotation.y += _giro * dt
	# o casco: bico para baixo quando acelera, deita na curva e balança um pouco no ar
	var lado := clampf(-_giro * h.length() * 0.012, -0.35, 0.35)
	var alvo := Vector2(pede * deg_to_rad(dados.inclina), lado) if voando else Vector2.ZERO
	_incl = _incl.lerp(alvo, 1.0 - exp(-dt * 3.0))
	var treme := sin(_t * 1.7) * 0.012 * segura * float(voando)
	_casco.rotation = Vector3(-_incl.x + treme, 0, _incl.y + sin(_t * 1.3) * 0.01 * float(voando))

func _aviao(c: Comando, manda: bool, dt: float) -> void:
	var decola: float = dados.decola
	var voa := speed_ar()
	# motor: Espaço (ou gatilho direito) acelera, Ctrl freia; sem nada, fica onde estava
	if manda:
		if c.subir > 0.1:
			acelerador = move_toward(acelerador, 1.0, dt * 0.8)
		elif c.subir < -0.1:
			acelerador = move_toward(acelerador, 0.0, dt * 1.2)
	else:
		acelerador = move_toward(acelerador, 0.0, dt)
	var empuxo := acelerador * float(dados.acel) * rotor
	var arrasto := float(dados.acel) * voa * voa / (float(dados.vmax) * float(dados.vmax))
	voa += (empuxo - arrasto - 9.0 * sin(arfa) * 0.55) * dt
	if no_chao:
		voa = move_toward(voa, 0.0, (0.6 + (float(dados.freio) if manda and c.subir < -0.1 else 0.0)) * dt)
		if destruido:
			voa = move_toward(voa, 0.0, 8.0 * dt)
	voa = clampf(voa, 0.0, float(dados.vmax) * 1.15)
	var sustenta := clampf((voa - decola * 0.6) / (decola * 0.4), 0.0, 1.0)
	if destruido:
		sustenta = 0.0
	if no_chao:
		rola = move_toward(rola, 0.0, dt * 2.0)
		var nariz := 0.0
		if manda and c.mover.y < -0.2 and voa > decola * 0.85:
			nariz = 0.22  # roda do nariz sai do chão: vai decolar
		arfa = move_toward(arfa, nariz, dt * 0.8)
		# na pista, A e D viram pelo trem do nariz
		var taxi := -c.mover.x * 0.75 * clampf(voa / 6.0, 0.0, 1.0) if manda else 0.0
		_giro = lerpf(_giro, taxi, 1.0 - exp(-dt * 5.0))
	else:
		if manda:
			arfa += -c.mover.y * deg_to_rad(dados.arfa) * dt * lerpf(0.4, 1.0, sustenta)
			rola = move_toward(rola, -c.mover.x * deg_to_rad(dados.rola_max), deg_to_rad(dados.rola) * dt)
		else:
			rola = move_toward(rola, 0.0, dt * 0.5)
		if sustenta < 0.8:  # devagar demais: o nariz cai sozinho
			arfa = move_toward(arfa, -0.5, dt * (0.9 - sustenta))
		arfa = clampf(arfa, -1.0, 1.0)
		_giro = rola * float(dados.curva) * sustenta
	rotation.y += _giro * dt
	var dir := Basis(Vector3.UP, rotation.y) * Vector3(0, sin(arfa), -cos(arfa))
	var queda := vel.y - dir.y * voa if not no_chao else 0.0  # o que está caindo a mais do que o nariz manda
	queda = move_toward(queda, 0.0, QUEDA * sustenta * dt) - QUEDA * (1.0 - sustenta) * dt
	vel = dir * voa + Vector3(0, queda, 0)
	if no_chao and vel.y < 0.0:
		vel.y = -1.0
	_casco.rotation = Vector3(arfa, 0, rola)

func speed_ar() -> float:
	## Velocidade na direção do nariz.
	var dir := Basis(Vector3.UP, rotation.y) * Vector3(0, sin(arfa), -cos(arfa))
	return maxf(0.0, vel.dot(dir))

func _andar(dt: float) -> void:
	var antes := vel
	var estava := no_chao
	floor_snap_length = 0.25 if vel.y <= 0.0 else 0.0
	velocity = vel
	move_and_slide()
	no_chao = is_on_floor()
	if no_chao:
		if not estava and antes.y < -0.3:
			_pousar(-antes.y)
		vel.y = maxf(vel.y, 0.0) if vel.y > 0.5 else 0.0
	var bateu := 0.0
	for i in get_slide_collision_count():
		var k := get_slide_collision(i)
		var n := k.get_normal()
		if n.y > 0.6:
			continue
		var contra := -antes.dot(n)
		if contra <= 0.0:
			continue
		bateu = maxf(bateu, contra)
		vel -= n * vel.dot(n) * (1.0 if vel.dot(n) < 0.0 else 0.0)
		var o := k.get_collider() as Carro
		if o and not o is Aeronave:
			o.empurrar(-n * contra * 0.4, k.get_position())
	if bateu > 2.0:
		tranco = maxf(tranco, bateu)
		estrago += bateu
		if motorista and bateu > 6.0:
			motorista.levar_dano(bateu * 0.6)
		if bateu > float(dados.batida):
			quebrar()
	if not heli() and no_chao:  # no chão, o avião anda para onde o nariz aponta
		var h := plano()
		var f := -global_basis.z
		var certo := f * h.dot(f)
		h = h.lerp(certo, 1.0 - exp(-dt * 6.0))
		_mudar_plano(h)

func _pousar(queda: float) -> void:
	var torto := absf(rola) > 0.6 or (not heli() and arfa < -0.35) or (heli() and _incl.length() > 0.45)
	if queda > float(dados.pouso_duro) or (torto and queda > 3.0):
		quebrar()
		return
	tranco = maxf(tranco, queda * 0.4)
	_casco.position.y = 0.0
	pousos += 1

func quebrar() -> void:
	## Pouso duro demais ou batida forte: motor morre, sai fumaça e quem está dentro se machuca.
	if destruido:
		return
	destruido = true
	tranco = maxf(tranco, 12.0)
	estrago += 40.0
	for p in quem_esta():
		p.levar_dano(35.0)
	if not _casco.has_node("fumaca"):
		var f := _fumaca()
		f.position = Vector3(0, 2.4 if heli() else 1.4, 0.4 if heli() else -2.6)
		f.amount = 24
		_casco.add_child(f)

func _girar_helices(dt: float) -> void:
	if helice:
		var giro: float = rotor * float(dados.helice) * dt
		if heli():
			helice.rotate_y(giro)
		else:
			helice.rotate_z(giro)
	if cauda:
		cauda.rotate_x(rotor * float(dados.helice) * 4.0 * dt)
	if disco:  # rápido demais para o olho: vira um borrão
		(disco.mesh.material as StandardMaterial3D).albedo_color.a = clampf((rotor - 0.5) * 0.5, 0.0, 0.22)
	if not luzinhas.is_empty():
		var pisca := fmod(_t, 1.2) < 0.12 and (ligado or rotor > 0.05)
		if luzinhas[3].visible != pisca:
			luzinhas[3].visible = pisca
	# o barulho: sobe com o rotor; o do avião engrossa com o acelerador
	if _som:
		var v := rotor * (0.75 if heli() else 0.55 + 0.35 * acelerador)
		if v < 0.01:
			if _som.playing:
				_som.stop()
		else:
			if not _som.playing:
				_som.play()
			_som.volume_db = linear_to_db(v) - 4.0
			_som.pitch_scale = maxf(0.2, (0.45 + 0.55 * rotor) * (1.0 if heli() else 0.8 + 0.4 * acelerador) * float(dados.tom))
