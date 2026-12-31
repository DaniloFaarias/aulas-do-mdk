class_name Jogo
extends Node3D
## Junta tudo: cidade, céu, trânsito, gente, turma, missões e tela.

const TURMA := ["danilo", "enzo", "jojo", "davi", "alizum", "kevin", "dias", "negueba", "mauro", "souza"]

var cidade: Cidade
var ceu: Ceu
var transito: Transito
var gente: Gente
var jogador: Personagem
var local: JogadorLocal
var inspetor: Inspetor          ## o do colégio
var turma: Array[Personagem] = []
var tela: Tela
var sons: Sons
var cena: Cena
var rastro := Rastro.new()
var poderes: Poderes
var medo := 0.0
var _passo := 0.0
var _rotacao := 0.6    ## tom do motor do jogador, suavizado
var _forca := 0.0      ## volume do motor
var _pneu := 0.0       ## volume do pneu cantando
var _marcas := {}
var _itens: Array[Node3D] = []

func _ready() -> void:
	randomize()
	Partida.zerar()
	cidade = Cidade.new()
	add_child(cidade)
	ceu = Ceu.new()
	add_child(ceu)
	jogador = Personagem.new()
	add_child(jogador)
	jogador.global_position = cidade.pontos["portao_colegio"] + Vector3(0, 0.1, 1.5)
	jogador.reset_physics_interpolation()
	jogador.caiu.connect(_caiu)
	jogador.acertou.connect(func(forte): sons.tocar("batida", 0.45 if forte else 0.28, 1.3 if forte else 1.7))
	jogador.pousou.connect(func(queda): sons.tocar("passo", clampf(queda * 0.08, 0.25, 0.8), 0.7))
	jogador.agiu.connect(func(nome): sons.tocar("passo", 0.3, {"soco": 2.2, "pular": 1.2}.get(nome, 0.9)))
	Partida.jogadores.append(jogador)
	local = JogadorLocal.new()
	local.alvo = jogador
	add_child(local)
	local.virar_para(PI * 0.82)
	jogador.rotation.y = PI * 0.82
	transito = Transito.new()
	transito.cid = cidade
	transito.foco = jogador
	add_child(transito)
	add_child(rastro)
	gente = Gente.new()
	gente.cid = cidade
	gente.foco = jogador
	gente.ceu = ceu
	add_child(gente)
	inspetor = Inspetor.new()
	var base := cidade.colegio.global_position
	for p in [Vector3(-14, 0.1, -27.9), Vector3(0, 0.1, -20), Vector3(13, 0.1, -27.9), Vector3(4.6, 0.1, -40.9), Vector3(-9, 0.1, -37)]:
		inspetor.rota.append(base + p)
	add_child(inspetor)
	sons = Sons.new()
	add_child(sons)
	cena = Cena.new()
	cena.cidade = cidade
	cena.sons = sons
	cena.transito = transito
	add_child(cena)
	poderes = Poderes.new()
	poderes.jogo = self
	add_child(poderes)
	tela = Tela.new()
	tela.jogo = self
	add_child(tela)
	for id in Partida.missoes:
		_marcas[id] = _marcador(cidade.pontos[Partida.missoes[id].inicio], Color(0.96, 0.84, 0.36))
	_marcas["alvo"] = _marcador(Vector3.ZERO, Color(0.95, 0.35, 0.25))
	Partida.energia_mudou.connect(func(_l):
		sons.tocar("luz", 0.5)
		inspetor.acordar())
	Partida.missao_comecou.connect(func(_id):
		sons.tocar("ponto", 0.4)
		if inspetor.estado != Inspetor.Estado.DORMINDO or not Partida.energia:
			inspetor.dormir()
			inspetor.global_position = base + Vector3(-17, 0.1, -16.6)
			inspetor.reset_physics_interpolation())
	Partida.missao_acabou.connect(func(_id, ok): sons.tocar("ponto" if ok else "golpe", 0.5, 0.7 if ok else 0.6))
	Partida.objetivo_mudou.connect(func(_t): _espalhar())
	tela.grande("AULAS DO MDK", 5.0)
	tela.falar("A cidade é de vocês. M abre o mapa, E entra nos carros, Espaço pula, clique soca, botão direito esquiva. Q, R e V são os poderes.", 9.0)

func _marcador(p: Vector3, cor: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.3
	c.bottom_radius = 1.3
	c.height = 1.7
	c.cap_top = false
	c.cap_bottom = false
	m.mesh = c
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/marcador.gdshader")
	mat.set_shader_parameter("cor", cor)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = p + Vector3(0, 0.85, 0)
	return m

func _espalhar() -> void:
	for i in _itens:
		i.queue_free()
	_itens.clear()
	Partida.itens.clear()
	var p := Partida.passo_atual()
	if p.get("tipo", "") != "coletar":
		return
	var meio: Vector3 = cidade.pontos[Partida.missoes[Partida.missao].inicio]
	var q := Vector2i(int(meio.x / Cidade.P), int(meio.z / Cidade.P))
	for k in int(p.quantos):
		var qq := Vector2i(clampi(q.x + k % 2, 0, cidade.colunas - 1), clampi(q.y + k / 3 % 2, 0, cidade.fileiras - 1))
		var pos: Vector3 = gente._lugar(qq, 0.35 + k * 1.37)[0]
		Partida.itens.append(pos)
		var n := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.32
		s.height = 0.58
		n.mesh = s
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.86, 0.62, 0.76)
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.2, 0.3)
		n.material_override = mat
		add_child(n)
		n.position = pos + Vector3(0, 0.8, 0)
		_itens.append(n)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("recomecar"):
		get_tree().reload_current_scene()
	elif Partida.cena != "":
		return
	elif e.is_action_pressed("turma"):
		chamar_turma()
	elif e.is_action_pressed("buzina") and jogador.carro:
		sons.tocar("buzina", 0.35)
		gente.assustar(jogador.global_position, 9.0)
	elif e.is_action_pressed("dormir") and Partida.missao == "" and Partida.procurado <= 0.0:
		ceu.hora = 22.0 if not ceu.madrugada() else 7.0
	elif e is InputEventKey and e.pressed and not e.echo and jogador.vida > 0.0:
		var k := int(e.physical_keycode) - KEY_0
		if k >= 0 and k <= 9:
			trocar(TURMA[(k + 9) % 10])

func trocar(id: String) -> void:
	for a in turma:
		if a.id == id:
			a.vestir(jogador.id)
	jogador.vestir(id)
	tela.falar(Partida.personagens[id].nome + ". " + Partida.personagens[id].jeito, 5.0)

func chamar_turma() -> void:
	if not turma.is_empty():
		for a in turma:
			if a.carro:
				a.sair()
			a.queue_free()
		turma.clear()
		return
	var livres := TURMA.filter(func(i): return i != jogador.id)
	livres.shuffle()
	for k in 3:
		var a := Personagem.new()
		a.id = livres[k]
		a.amigo_de = jogador
		a.vaga = k
		add_child(a)
		a.lanterna.visible = false
		a.global_position = jogador.global_position + Vector3(cos(k * 2.1), 0.2, sin(k * 2.1)) * 2.0
		a.reset_physics_interpolation()
		turma.append(a)

func alvo_atual() -> Vector3:
	var p := Partida.passo_atual()
	if p.is_empty() or not cidade.pontos.has(p.alvo):
		return Vector3.INF
	return cidade.pontos[p.alvo]

func missao_aqui() -> String:
	if Partida.missao != "":
		return ""
	for id in Partida.missoes:
		if _perto(cidade.pontos[Partida.missoes[id].inicio], 2.6 if not jogador.carro else 4.0):
			return id
	return ""

func dica() -> String:
	if tela.mapa_aberto:
		return ""
	if jogador.controla:
		return "E  largar o controle"
	var m := missao_aqui()
	if m != "":
		if Partida.missoes[m].get("so_a_noite", false) and ceu.noite < 0.7:
			return "Volte de noite. T espera até as 22h."
		return "E  começar: " + Partida.missoes[m].titulo
	if jogador.carro:
		return ""
	var p := Partida.passo_atual()
	if p.get("tipo", "") == "usar" and _perto(alvo_atual(), 1.7):
		return "E  " + p.get("verbo", "usar")
	var c := transito.mais_perto(jogador.global_position, 2.6)
	return "E  entrar: " + c.dados.nome if c else ""

func _perto(onde: Vector3, d: float) -> bool:
	return Vector2(onde.x - jogador.global_position.x, onde.z - jogador.global_position.z).length() < d

func pegar(i: int) -> void:
	## Alguém recolheu o item i da missão.
	_itens[i].queue_free()
	_itens.remove_at(i)
	sons.tocar("ponto", 0.4)
	Partida.pegou(i)

func usar() -> void:
	if jogador.vida <= 0.0:
		return
	if jogador.controla:
		poderes.parar(jogador, "controlando")
		return
	var m := missao_aqui()
	if m != "" and (not jogador.carro or absf(jogador.carro.velocidade) < 3.0):
		if not Partida.missoes[m].get("so_a_noite", false) or ceu.noite >= 0.7:
			Partida.comecar(m, jogador)
			return
	if jogador.carro:
		if jogador.carro.plano().length() < 4.0:
			for a in turma:
				if a.carro:
					a.sair()
			jogador.sair()
			jogador.lanterna.visible = ceu.noite > 0.5
		return
	var p := Partida.passo_atual()
	if p.get("tipo", "") == "usar" and _perto(alvo_atual(), 1.7):
		Partida.aconteceu("usar", p.alvo)
		return
	var c := transito.mais_perto(jogador.global_position, 2.6)
	if c:
		if c.do_transito:
			gente.expulsar(c)
			Partida.aprontou(1.0)
		transito.largar(c)
		c.velocidade = 0.0
		c.lateral = 0.0
		c.tranco = 0.0
		jogador.entrar(c)
		c.acender(ceu.noite > 0.4)
		for a in turma:
			if c.passageiros.size() + 1 < int(c.dados.vagas) and a.global_position.distance_to(jogador.global_position) < 14.0:
				a.entrar(c)
		Partida.aconteceu("dirigir", c.tipo)

func _caiu() -> void:
	tela.grande("TE PEGARAM", 4.0)
	Partida.terminar(false)
	Partida.procurado = 0.0
	if jogador.carro:
		jogador.sair()
	await get_tree().create_timer(4.0).timeout
	while Partida.cena != "":  # a ambulância não entra no meio de uma cena
		await get_tree().process_frame
	jogador.vida = 100.0
	jogador.global_position = cidade.pontos["hospital"] + Vector3(0, 0.3, 0)
	jogador.reset_physics_interpolation()
	Partida.dinheiro = maxi(0, Partida.dinheiro - 50)
	tela.falar("O Jojo remendou você no hospital velho. Foram R$ 50.", 6.0)

func _physics_process(dt: float) -> void:
	if jogador.comando.usar and Partida.cena == "":
		jogador.comando.usar = false
		usar()
	var o := jogador.global_position
	ceu.atualizar(dt)
	var olho := get_viewport().get_camera_3d().global_position  # na cena, a câmera é outra
	cidade.atualizar(dt, olho, ceu.noite, maxf(medo, ceu.terror * 0.4))
	transito.limite = int(lerpf(20.0, 9.0, ceu.noite)) if not ceu.madrugada() else 2
	transito.atualizar(dt)
	gente.atualizar(dt)
	poderes.atualizar(dt)
	Partida.atualizar(dt, transito.a_vista(jogador))
	if Partida.cena != "":
		for m in _marcas.values():
			m.visible = false
		_clima(dt)
		return
	var p := Partida.passo_atual()
	if p.get("tipo", "") == "chegar" and _perto(alvo_atual(), 6.0 if jogador.carro else 3.0):
		Partida.aconteceu("chegar", p.alvo)
	for i in range(Partida.itens.size() - 1, -1, -1):
		if _perto(Partida.itens[i], 2.4 if jogador.carro else 1.2):
			pegar(i)
			break
	if tela.ponto != Vector3.INF and _perto(tela.ponto, 7.0):
		tela.ponto = Vector3.INF
	for id in Partida.missoes:
		_marcas[id].visible = Partida.missao == ""
	var a := alvo_atual()
	_marcas["alvo"].visible = a != Vector3.INF
	if a != Vector3.INF:
		_marcas["alvo"].position = a + Vector3(0, 0.85, 0)
	_clima(dt)

func _clima(dt: float) -> void:
	var quer := 0.0
	for i in gente.inspetores + [inspetor]:
		if i.ameaca():
			var d: float = i.global_position.distance_to(jogador.global_position)
			quer = maxf(quer, clampf(1.0 - d / 18.0, 0.0, 1.0) * (1.0 if i.estado == Inspetor.Estado.PERSEGUE else 0.55))
	medo = move_toward(medo, quer, dt * 0.8)
	sons.volume("vento", 0.06 + ceu.terror * 0.28)
	sons.volume("coracao", medo * 0.9)
	sons.tom("coracao", 1.0 + medo * 0.7)
	sons.volume("chiado", maxf(0.0, medo - 0.35) * 0.5)
	var c := jogador.carro
	sons.rua(transito._ia.keys(), transito.viaturas, get_viewport().get_camera_3d().global_position, dt)
	var moto := c != null and c.dados.has("moto")
	_forca = lerpf(_forca, 0.13 + 0.13 * maxf(0.0, jogador.comando.mover.y) if c else 0.0, 1.0 - exp(-dt * 6.0))
	sons.volume("motor", 0.0 if moto else _forca)
	sons.volume("motor_moto", _forca if moto else 0.0)
	_pneu = lerpf(_pneu, c.canta() if c else 0.0, 1.0 - exp(-dt * 12.0))
	sons.volume("pneu", _pneu * 0.55)
	if c:
		if c.tranco > 2.0:
			sons.tocar("batida", clampf(c.tranco * 0.05, 0.12, 0.7), randf_range(0.8, 1.1))
		c.tranco = 0.0
		_rotacao = lerpf(_rotacao, Sons.giro_do_motor(c), 1.0 - exp(-dt * 9.0))
		sons.tom("motor_moto" if moto else "motor", _rotacao)
		sons.tom("pneu", 0.85 + clampf(c.plano().length() / 60.0, 0.0, 0.35))
		return
	var v := Vector2(jogador.velocity.x, jogador.velocity.z).length()
	if v > 0.5:
		_passo += dt * v
		if _passo > (1.25 if v > 3.0 else 0.7):
			_passo = 0.0
			sons.tocar("passo", 0.10 if jogador.comando.agachar else 0.35, randf_range(0.85, 1.15))
