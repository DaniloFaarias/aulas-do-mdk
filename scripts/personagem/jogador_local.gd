class_name JogadorLocal
extends Node3D
## Lê teclado e mouse, preenche o Comando do personagem e cuida da câmera.

var alvo: Personagem
var camera := Camera3D.new()
var _giro := 0.0
var _incl := -0.12
var _dist := 2.6
var _pe := Vector3.INF  ## posição suavizada de quem está a pé: degrau não sacode a tela
var _perto := false    ## câmera colada: o boneco some para não tapar tudo
var _bola := SphereShape3D.new()
var _sem_mouse := 0.0
var _vira := 0.0       ## rapidez com que a câmera do carro está girando, em rad/s
var roda := false             ## escolhendo a arma: o mouse aponta para uma delas em vez de virar a câmera
var roda_mira := Vector2.ZERO
var roda_radio := false       ## dirigindo, o B abre a roda de estações do rádio no lugar da de armas
var roda_turma := false       ## no controle, segurar para baixo escolhe com quem se joga
var mira := 0.0               ## de 0 a 1, quanto a câmera já chegou no ombro
var _gatilho := false         ## o clique começou no jogo, e não num botão da tela
var _agachado := false        ## no controle, agachar é um toque: agacha e fica
var _trava: Node3D = null     ## mira assistida: em quem a câmera grudou
var _mirava := false
var _gatilho_soco := false
var _vida := 100.0            ## para o controle tremer quando se apanha
var _ritmo := Vector3.ZERO    ## e quando o carro bate
var _coice := 0.0             ## o que a câmera subiu com o tiro e ainda vai descer
var _alt := INF        ## altura suavizada do carro, para o meio-fio não sacudir a tela

func _ready() -> void:
	add_to_group("leitores")  # Partida.pausar para a leitura com um menu aberto em rede
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # a câmera já anda em todo quadro
	_bola.radius = 0.2
	camera.fov = 68.0
	camera.near = 0.08
	camera.far = 380.0 if Ajustes.leve else 900.0  # no navegador, a neblina esconde o resto
	add_child(camera)
	camera.make_current()
	if get_parent() is Jogo:  # o mar, os barcos e o trem vêm com a cidade nova
		Agua.ligar(get_parent())
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func virar_para(angulo: float, inclinacao := -0.12) -> void:
	_giro = angulo
	_incl = inclinacao

func tranco(graus: float) -> void:
	## O coice da arma. Metade volta sozinha.
	var a := deg_to_rad(graus)
	_incl = clampf(_incl + a, -1.1, 0.75)
	_giro += a * randf_range(-0.35, 0.35)
	_coice += a * 0.5
	Controles.vibrar(0.3, clampf(graus * 0.25, 0.15, 0.9), 0.12)

func _na_mao() -> Dictionary:
	## A arma que os botões do mouse comandam agora; vazio se eles são do soco e da esquiva.
	if not alvo or alvo.carro or alvo.nadando or alvo.controla or not Partida.bolsas.has(alvo):
		return {}
	return Armas.tabela.get(Partida.bolsas[alvo].mao, {})

func _para_onde() -> Vector3:
	## O que está no meio da tela, sem contar o que fica entre a câmera e quem joga.
	var frente := -camera.global_basis.z
	var de := camera.global_position + frente * maxf(0.0, (alvo.global_position + Vector3(0, 1.3, 0) - camera.global_position).dot(frente))
	var h := Armas.raio(self, de, de + frente * 120.0, Armas.amigos(alvo))
	return h.em

func _tecla_de_arma(e: InputEvent) -> bool:
	var c := alvo.comando
	if alvo.carro:  # dirigindo, a roda do mouse e o B são do rádio; no controle, a seta para a esquerda
		if e is InputEventJoypadButton and e.is_action("arma_roda"):
			return true  # o LB dirigindo não faz nada
		if e.is_action_pressed("arma_proxima") or e.is_action_pressed("arma_anterior"):
			Radio.proxima(1 if e.is_action("arma_proxima") else -1)
			return true
		if e.is_action_pressed("radio_proxima") or e.is_action_pressed("radio_anterior"):
			Radio.proxima(1 if e.is_action("radio_proxima") else -1)
			return true
		if e.is_action_pressed("roda_radio") or e.is_action_pressed("arma_roda"):
			roda_radio = true
			roda_mira = Vector2.ZERO
			return true
		if e.is_action_released("roda_radio") or e.is_action_released("arma_roda"):
			if roda_radio and roda_mira.length() > 20.0:
				Radio.escolher(Radio.na_roda(roda_mira))
			roda_radio = false
			return true
	elif roda_radio:
		roda_radio = false
	if e.is_action_pressed("arma_proxima") or e.is_action_pressed("arma_anterior"):
		c.arma = 1 if e.is_action("arma_proxima") else -1
	elif e.is_action_pressed("arma_guardar"):
		c.sacar = "mao" if Partida.bolsa(alvo).mao != "" else "ultima"
	elif e.is_action_pressed("recarregar") and (not e is InputEventJoypadButton or int(_na_mao().get("pente", 0)) > 0):  # sem pente, o B do controle é soco
		c.recarregar = true
	elif e.is_action_pressed("arma_roda"):
		roda = not Partida.bolsa(alvo).itens.is_empty() and not alvo.carro
		roda_mira = Vector2.ZERO
	elif e.is_action_released("arma_roda"):
		if roda and roda_mira.length() > 20.0:
			c.sacar = Armas.na_roda(Partida.bolsa(alvo), roda_mira)
		roda = false
	elif not e is InputEventKey and e.is_action_pressed("atirar") and not _na_mao().is_empty():
		_gatilho = true
		c.atirar = true
	elif not e is InputEventKey and e.is_action_pressed("mirar") and _na_mao().get("uso", "pancada") != "pancada":
		pass  # quem segura o botão é lido em _physics_process
	else:
		return false
	return true

func _unhandled_input(e: InputEvent) -> void:
	if Partida.cena != "":
		if e.is_action_pressed("pular_cena"):
			alvo.comando.pular = true
			get_viewport().set_input_as_handled()
		return
	if (roda or roda_radio or roda_turma) and e is InputEventMouseMotion:
		roda_mira = (roda_mira + e.relative).limit_length(90.0)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_giro -= e.relative.x * 0.0026 * Ajustes.sensibilidade
		_incl = clampf(_incl - e.relative.y * 0.0022 * Ajustes.sensibilidade, -1.1, 0.75)
		_sem_mouse = 0.0
	elif e.is_action_pressed("soltar_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED  # este clique só prende o mouse
	elif _tecla_de_arma(e):
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("jato") and not alvo.carro:
		alvo.comando.jato = true
	elif e.is_action_pressed("roda_turma") and not alvo.carro and alvo.vida > 0.0:
		roda_turma = true
		roda_mira = Vector2.ZERO
	elif e.is_action_released("roda_turma"):
		if roda_turma and roda_mira.length() > 20.0:
			var quem := na_roda_turma(roda_mira)
			if quem != alvo.id and Jogo.liberado(quem) and alvo.vida > 0.0:
				(get_parent() as Jogo).trocar(quem)
		roda_turma = false
	elif e.is_action_pressed("agachar_troca") and not alvo.carro:
		if alvo.mochila and not alvo.is_on_floor() and not alvo.nadando:
			alvo.comando.jato = true  # no ar, com o jetpack, liga e desliga
		else:
			_agachado = not _agachado
	elif e.is_action_pressed("nitro") and alvo.carro:
		alvo.comando.nitro = true
	elif e.is_action_pressed("golpear"):
		alvo.comando.golpear = true
	elif e.is_action_pressed("esquivar"):
		alvo.comando.esquivar = not (alvo.mochila and alvo.mochila.ligada)  # no jetpack o mesmo botão desce
	elif e.is_action_pressed("pular") and not alvo.carro:
		alvo.comando.pular = true
	elif e.is_action_pressed("usar"):
		alvo.comando.usar = true
	elif alvo.carro and e.is_action_pressed("poder_3") and (get_parent().bicos.atual != "" or get_parent().bicos.oferta() != ""):
		get_parent().bicos.alternar()  # dirigindo não se usa poder: a mesma tecla é a do bico
	elif alvo.carro and e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		pass  # dirigindo, a seta é do rádio: nem avisa que poder é só a pé
	elif e.is_action_pressed("poder_1") or e.is_action_pressed("poder_2") or e.is_action_pressed("poder_3"):
		alvo.comando.poder = 0 if e.is_action("poder_1") else (1 if e.is_action("poder_2") else 2)
	elif e.is_action_pressed("lanterna") and not alvo.carro:
		alvo.lanterna.visible = not alvo.lanterna.visible

static func na_roda_turma(dir: Vector2) -> String:
	return Jogo.TURMA[posmod(roundi((dir.angle() + PI / 2) / TAU * Jogo.TURMA.size()), Jogo.TURMA.size())]

func _tremer() -> void:
	## O controle treme quando se apanha e quando o carro bate.
	if alvo.vida < _vida - 0.5:
		Controles.vibrar(0.5, clampf((_vida - alvo.vida) / 25.0, 0.3, 1.0), 0.22)
	_vida = alvo.vida
	var v := alvo.carro.velocity if alvo.carro else Vector3.ZERO
	if alvo.carro and _ritmo != Vector3.ZERO and v.distance_to(_ritmo) > 3.0:
		Controles.vibrar(0.4, clampf(v.distance_to(_ritmo) / 14.0, 0.3, 1.0), 0.3)
	_ritmo = v

func _mira_assistida(dt: float, olho: Vector2) -> void:
	## Como no GTA: no controle, apertar a mira gruda em quem estiver perto do centro, e a alavanca direita solta.
	var c := alvo.comando
	if c.mirar and not _mirava and Controles.no_controle and Ajustes.assiste:
		_trava = _quem_travar()
	_mirava = c.mirar
	if not c.mirar or olho.length() > 0.45 or not _vale_travar(_trava):
		_trava = null
		return
	var d := _trava.global_position + Vector3(0, 1.0, 0) - camera.global_position
	var k := 1.0 - exp(-dt * 16.0)
	_giro = lerp_angle(_giro, atan2(-d.x, -d.z), k)
	_incl = clampf(lerpf(_incl, atan2(d.y, Vector2(d.x, d.z).length()), k), -1.1, 0.75)

func _vale_travar(o: Variant) -> bool:
	return is_instance_valid(o) and o.is_inside_tree() and o.visible and not (o is Personagem and (o.vida <= 0.0 or o.carro)) and not (o is Inspetor and o._caido)

func _quem_travar() -> Node3D:
	var melhor: Node3D = null
	var nota := 0.34  # uns 20 graus
	var de := camera.global_position
	for g in ["inimigos", "personagens", "pedestres"]:
		for o: Node3D in get_tree().get_nodes_in_group(g):
			if o == alvo or not _vale_travar(o) or o is Personagem and (o as Personagem).get_rid() in Armas.amigos(alvo):
				continue
			var d := o.global_position + Vector3(0, 1.0, 0) - de
			if d.length() > 45.0 or d.length() < 1.0:
				continue
			var n := (-camera.global_basis.z).angle_to(d) + d.length() * 0.002 + (0.08 if g == "pedestres" else 0.0)
			if n < nota:
				var h := Armas.raio(self, de, de + d * 0.97, Armas.amigos(alvo))
				if h.quem == null or h.quem == o or h.quem.get_parent() == o:
					nota = n
					melhor = o
	return melhor

func _physics_process(dt: float) -> void:
	if not alvo:
		return
	var c := alvo.comando
	if Partida.cena != "":
		c.mover = Vector2.ZERO
		c.freio_mao = false
		c.mirar = false
		c.atirar = false
		_gatilho = false
		roda = false
		roda_turma = false
		return
	c.mover = Vector2(Input.get_axis("esquerda", "direita"), Input.get_axis("tras", "frente"))
	var pedal := Input.get_action_strength("acelerar") - Input.get_action_strength("re")
	var voa := alvo.carro is Aeronave
	if alvo.carro and not voa and (Controles.no_controle or absf(pedal) > 0.05):
		c.mover.y = clampf(pedal, -1.0, 1.0)  # no controle, só os gatilhos andam: a alavanca um pouco torta na curva freava o carro
	# no helicóptero, Espaço e gatilho direito sobem; no jetpack o gatilho é da arma, e quem sobe é o botão do pulo
	c.subir = Input.get_axis("descer", "subir") if alvo.carro else Input.get_axis("jato_desce", "jato_sobe")
	var olho := Vector2(Input.get_axis("olhar_esquerda", "olhar_direita"), Input.get_axis("olhar_cima", "olhar_baixo"))
	if roda or roda_radio or roda_turma:
		if olho.length() > 0.3:
			roda_mira = olho.normalized() * 90.0
	elif olho.length() > 0.0:  # a alavanca direita gira a câmera
		var fino := olho * lerpf(0.55, 1.0, olho.length()) * lerpf(1.0, 0.45, mira)  # de leve, mira com calma
		_giro -= fino.x * 2.9 * dt * Ajustes.sensibilidade
		_incl = clampf(_incl - fino.y * 2.0 * dt * Ajustes.sensibilidade, -1.1, 0.75)
		_sem_mouse = 0.0
	c.correr = Input.is_action_pressed("correr")
	_agachado = _agachado and not alvo.carro and not c.correr and not alvo.nadando  # correr levanta
	c.agachar = Input.is_action_pressed("agachar") or _agachado or alvo.nadando and Input.is_action_pressed("mergulhar")
	c.freio_mao = Input.is_action_pressed("freio_mao")
	c.buzina = Input.is_action_pressed("buzina")
	_giro += alvo.embalo_giro * dt  # no trem, a câmera faz a curva junto
	c.olhar = _giro
	c.inclinar = _incl
	var a := _na_mao()
	roda = roda and Input.is_action_pressed("arma_roda")
	c.mirar = a.get("uso", "pancada") != "pancada" and Input.is_action_pressed("mirar")
	c.atirar = _gatilho and not a.is_empty()
	_gatilho = _gatilho and Input.is_action_pressed("atirar")
	_mira_assistida(dt, olho if not (roda or roda_radio or roda_turma) else Vector2.ZERO)
	c.olhar = _giro
	c.inclinar = _incl
	var puxou := Input.get_action_strength("acelerar") > 0.3  # de mãos vazias, o gatilho direito também bate
	if puxou and not _gatilho_soco and a.is_empty() and not alvo.carro:
		c.golpear = true
	_gatilho_soco = puxou
	_tremer()
	var canhao := alvo.carro != null and alvo.carro.jocar != null and alvo.carro.motorista == alvo
	if canhao:  # o band-aid do Jocar
		c.atirar = Input.is_action_pressed("canhao") and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Controles.no_controle or DisplayServer.get_name() == "headless")
	c.alvo = _para_onde() if canhao or not a.is_empty() else Vector3.INF
	var volta := _coice * (1.0 - exp(-dt * 7.0))
	_coice -= volta
	_incl -= volta
	_sem_mouse += dt
	if alvo.carro and _sem_mouse > 1.2 and (alvo.carro.plano().length() > 1.0 or voa):  # o helicóptero gira parado
		# olha entre o bico e o caminho: na derrapagem dá para ver o carro de lado e a rua à frente
		var quer := alvo.carro.rotation.y - alvo.carro.deriva() * 0.6
		_vira += (angle_difference(_giro, quer) * 16.0 - _vira * 8.0) * dt  # mola sem balanço
		_giro += _vira * dt
		_incl = lerpf(_incl, -0.17, 1.0 - exp(-dt * 2.0))
	else:
		_vira = 0.0
	if alvo.carro:
		var y := alvo.carro.global_position.y
		_alt = y if absf(y - _alt) > 3.0 else lerpf(_alt, y, 1.0 - exp(-dt * 12.0))
	else:
		_alt = INF

func _process(dt: float) -> void:
	if not alvo or Partida.cena != "":
		return
	alvo.apontar_lanterna(_incl)
	var no_carro := alvo.carro != null
	var grande := 0.0 if not no_carro else maxf(0.0, alvo.carro.dados.L - 3.9)
	var ritmo := alvo.carro.plano().length() if no_carro else 0.0
	var base: Vector3
	var olha: CharacterBody3D = alvo.controla if alvo.controla else alvo  # com o poder do Mauro, segue o inspetor
	if no_carro:
		base = alvo.carro.get_global_transform_interpolated().origin
		if _alt < INF:
			base.y += _alt - alvo.carro.global_position.y
		base.y += 1.7 + grande * 0.3
		_pe = Vector3.INF
	else:
		base = olha.get_global_transform_interpolated().origin
		if _pe == Vector3.INF or _pe.distance_to(base) > 2.5:
			_pe = base
		# segue a velocidade e corrige a diferença aos poucos: sem atraso na reta e sem tranco na quina
		_pe += (Vector3(olha.velocity.x, 0, olha.velocity.z) + (alvo.embalo if olha == alvo else Vector3.ZERO)) * dt
		var falta := base - _pe
		_pe += Vector3(falta.x * (1.0 - exp(-dt * 9.0)), falta.y * (1.0 - exp(-dt * 13.0)), falta.z * (1.0 - exp(-dt * 9.0)))
		base = _pe + Vector3(0, lerpf(1.5, 1.1, alvo._agacha), 0)
	mira = lerpf(mira, 1.0 if alvo.comando.mirar and alvo.mirando else 0.0, 1.0 - exp(-dt * 12.0))
	var b := Basis.from_euler(Vector3(_incl, _giro, 0))
	if Input.is_action_pressed("olhar_tras") and not alvo.comando.mirar and not alvo.em_cena and not Partida.parado:
		b = Basis.from_euler(Vector3(-0.12, _giro + PI, 0))  # enquanto segura, olha para trás
	# primeiro o ombro, depois para trás; em cada trecho uma bolinha vê até onde dá para ir
	var ombro := base if no_carro else _ate_onde(base, base + b.x * lerpf(0.42, 0.72, mira))
	var longe := 6.2 + grande * 1.1 + ritmo * 0.05 if no_carro else lerpf(3.1, 2.15, mira) + (2.0 if alvo.vida <= 0.0 else 0.0)  # caído, recua para ver as peças
	var volta := b.z * longe + Vector3(0, 0.12 if not no_carro else 0.5, 0)
	var livre := longe * _quanto(ombro, volta)
	# chega na hora quando tem parede e volta devagar quando ela acaba
	_dist = minf(livre, lerpf(_dist, livre, 1.0 - exp(-dt * 5.0)))
	camera.global_position = ombro + volta * (_dist / longe)
	_na_agua()
	var cola := olha == alvo and _dist < (0.75 if not _perto else 0.95)
	if not no_carro and cola != _perto:
		_perto = cola
		alvo.mostrar(not cola)
	elif no_carro and _perto:
		_perto = false
		alvo.mostrar(true)
	camera.global_basis = b
	for p: Node3D in get_tree().get_nodes_in_group("personagens") + get_tree().get_nodes_in_group("pedestres"):
		if p != alvo and not p.has_meta("anteparo"):  # ninguém tapa a câmera
			p.visible = p.global_position.distance_to(camera.global_position - Vector3(0, 1.3, 0)) > 1.3
	camera.fov = lerpf(camera.fov, 68.0 + ritmo * 0.35 - mira * 16.0, 1.0 - exp(-dt * (4.0 if mira < 0.05 else 14.0)))

func _na_agua() -> void:
	## A câmera fica do mesmo lado da água que a cabeça de quem joga, nunca no meio.
	var agua := Agua.nivel(camera.global_position)
	var fundo := false
	if agua > -INF:
		var dele := Agua.nivel(alvo.global_position)
		fundo = alvo.submerso and absf(dele - agua) < 1.0
		var y := camera.global_position.y
		camera.global_position.y = minf(y, agua - 0.35) if fundo else maxf(y, agua + 0.3)
	if Agua.mundo:
		Agua.mundo.olhar_de_baixo(camera, fundo)

func _quanto(de: Vector3, vai: Vector3) -> float:
	## Fração do caminho que uma bolinha percorre sem encostar no cenário.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1
	q.transform.origin = de
	q.motion = vai
	return get_world_3d().direct_space_state.cast_motion(q)[0]

func _ate_onde(de: Vector3, ate: Vector3) -> Vector3:
	return de.lerp(ate, _quanto(de, ate - de))
