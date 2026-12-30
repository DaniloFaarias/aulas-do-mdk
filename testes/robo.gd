extends Node
## Joga sozinho e confere se o mundo funciona.
## Uso: godot --headless --path . --fixed-fps 60 res://testes/robo.tscn
## Com "-- fotos" (e janela), salva imagens em testes/fotos/

var jogo: Jogo
var fotos := false
var _tempo := 0.0
var _falhas: Array[String] = []

func _ready() -> void:
	fotos = "fotos" in OS.get_cmdline_user_args()
	Partida.salvar = false
	jogo = (load("res://cenas/jogo.tscn") as PackedScene).instantiate()
	add_child(jogo)
	jogo.local.set_physics_process(false)
	RenderingServer.render_loop_enabled = not fotos  # sem isso as fotos demoram demais
	await _roteiro()
	if _falhas.is_empty():
		print("ROBO: passou, %.0f s de jogo" % _tempo)
	for f in _falhas:
		printerr("ROBO: FALHOU ", f)
	get_tree().quit(0 if _falhas.is_empty() else 1)

func _confere(ok: bool, nome: String, detalhe = "") -> void:
	print("  ", "ok   " if ok else "ERRO ", nome, "  ", detalhe)
	if not ok:
		_falhas.append(nome)

func _espera(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame
		_tempo += 1.0 / 60.0

func _foto(nome: String, giro := INF, incl := -0.15) -> void:
	if not fotos:
		return
	if giro != INF:
		jogo.local.virar_para(giro, incl)
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	jogo.local._sem_mouse = -99.0
	for i in 3:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://testes/fotos/%s.png" % nome)
	RenderingServer.render_loop_enabled = false

func _por(p: Vector3) -> void:
	jogo.jogador.global_position = p + Vector3(0, 0.2, 0)
	jogo.jogador.velocity = Vector3.ZERO

func _ir(destino: Vector3, chega := 0.8, limite := 40.0) -> bool:
	## Anda dentro do colégio pelo caminho navegável.
	var p := jogo.jogador
	var mapa := jogo.get_world_3d().navigation_map
	var t := 0.0
	while t < limite:
		var alvo := destino
		for c in NavigationServer3D.map_get_path(mapa, p.global_position, destino, true):
			if Vector2(c.x - p.global_position.x, c.z - p.global_position.z).length() > 0.35:
				alvo = c
				break
		if Vector2(destino.x - p.global_position.x, destino.z - p.global_position.z).length() < chega:
			break
		var d := alvo - p.global_position
		p.comando.olhar = atan2(-d.x, -d.z)
		p.comando.mover = Vector2(0, 1)
		p.comando.correr = true
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return t < limite

func _dirigir(destino: Vector3, limite := 120.0) -> bool:
	## Dirige pelas ruas, cruzamento por cruzamento.
	var p := jogo.jogador
	var t := 0.0
	var pontos := []
	var o := p.carro.global_position
	var n := Vector2i(roundi(o.x / Cidade.P), roundi(o.z / Cidade.P))
	var m := Vector2i(roundi(destino.x / Cidade.P), roundi(destino.z / Cidade.P))
	pontos.append(n)
	while n != m:
		n += Vector2i(signi(m.x - n.x), 0) if m.x != n.x else Vector2i(0, signi(m.y - n.y))
		pontos.append(n)
	while t < limite and not pontos.is_empty():
		var a := jogo.cidade.no(pontos[0].x, pontos[0].y)
		if p.carro.global_position.distance_to(a) < 10.0:
			pontos.pop_front()
			continue
		if not jogo.transito.desencalhar(p.carro, 1.0 / 60.0, 7.0, p.comando):
			jogo.transito._mirar(p.carro, a, 13.0 if p.carro.global_position.distance_to(a) > 25.0 else 7.0, p.comando)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return pontos.is_empty()

func _usa() -> void:
	jogo.jogador.comando.usar = true
	await _espera(0.1)

func _roteiro() -> void:
	var p := jogo.jogador
	var pt := jogo.cidade.pontos
	jogo.ceu.hora = 10.0
	await _espera(1.0)
	_confere(p.is_on_floor(), "jogador pisa na calçada", p.global_position)
	for id in Partida.missoes:
		_confere(pt.has(Partida.missoes[id].inicio), "missão %s tem lugar" % id)
		for s in Partida.missoes[id].passos:
			if s.tipo in ["chegar", "usar"]:
				_confere(pt.has(s.alvo), "lugar %s existe" % s.alvo)
	await _espera(12.0)
	var andando := 0
	for c in jogo.transito._ia:
		andando += int(c.velocidade > 1.0)
	_confere(jogo.transito.quantos() > 12 and andando > 4, "trânsito circula", "%d carros, %d andando" % [jogo.transito.quantos(), andando])
	_confere(jogo.gente.lista.size() > 15, "tem gente na rua", jogo.gente.lista.size())
	await _foto("01_rua_dia", PI * 0.5, -0.1)
	await _espera(45.0)
	var presos := 0
	for c in jogo.transito._ia:
		presos += int(jogo.transito._ia[c].travado > 12.0)
	_confere(presos <= 3, "trânsito não trava", "%d travados" % presos)
	# teclado de verdade
	jogo.local.set_physics_process(true)
	var de := p.global_position
	Input.action_press("frente")
	Input.action_press("correr")
	await _espera(1.5)
	Input.action_release("frente")
	Input.action_release("correr")
	_confere(p.global_position.distance_to(de) > 4.0, "teclado move o jogador", "%.1f m" % p.global_position.distance_to(de))
	var meu := jogo.transito.criar("hatch", pt["portao_colegio"] + Vector3(0, 0.1, 6.5), -PI / 2)
	_por(meu.global_position + Vector3(0, 0, -1.7))
	await _espera(0.2)
	for liga in [true, false]:
		var e := InputEventAction.new()
		e.action = "usar"
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.1)
	de = meu.global_position
	Input.action_press("frente")
	await _espera(1.5)
	Input.action_release("frente")
	_confere(p.carro == meu and meu.global_position.distance_to(de) > 3.0, "E entra no carro e W acelera")
	jogo.local.set_physics_process(false)
	meu.velocidade = 0.0
	if p.carro:
		p.sair()
	_por(pt["portao_colegio"] + Vector3(0, 0, 1.5))
	jogo.chamar_turma()
	await _espera(1.0)
	_confere(jogo.turma.size() == 3, "turma vem")
	await _espera(4.0)
	await _foto("02_turma", p.rotation.y, -0.1)
	# cada tipo de veículo anda
	for tipo in Carro.tipos:
		for o: Carro in get_tree().get_nodes_in_group("carros"):  # libera a pista
			if o.global_position.distance_to(Vector3(Cidade.P * 2 + 24, 0, Cidade.P * 2)) < 28.0:
				jogo.transito.largar(o)
				o.free()
		var c := jogo.transito.criar(tipo, Vector3(Cidade.P * 2 + 14, 0.2, Cidade.P * 2 + 2.3), -PI / 2)
		await _espera(0.4)
		c.ligado = true
		c.comando.mover = Vector2(0, 1)
		var x := c.global_position.x
		await _espera(1.6)
		_confere(c.global_position.x - x > 2.5, "%s anda" % c.dados.nome, "%.1f m" % (c.global_position.x - x))
		c.free()
	# rouba um carro do trânsito e dirige
	for tenta in 4:  # o carro está andando, então pode escapar
		for c in jogo.transito._ia:
			if not c.dados.has("moto") and c.tipo != "onibus":
				_por(c.global_position + c.global_basis.x * -2.0)
				break
		await _espera(0.05)
		await _usa()
		if p.carro:
			break
	_confere(p.carro != null and Partida.procurado >= 1.0, "pega carro do trânsito e fica procurado")
	if p.carro:
		p.carro.acender(false)
		p.carro.global_position = Vector3(Cidade.P * 5 - 20, 0.2, Cidade.P * 3 - 2.3)  # sempre o mesmo caminho
		p.carro.rotation.y = PI / 2
		var ok := await _dirigir(pt["praca"])
		_confere(ok, "dirige pela cidade até a praça", p.global_position)
		await _foto("03_carro", p.carro.rotation.y + 0.12, -0.17)
	Partida.procurado = 0.0
	Partida.aprontou(3.0)
	await _espera(9.0)
	_confere(jogo.transito.viaturas.size() == 2, "viaturas perseguem", jogo.transito.viaturas.map(func(v): return int(v.global_position.distance_to(p.global_position))))
	await _foto("04_viaturas")
	Partida.procurado = 0.0
	p.vida = 100.0
	if p.carro:
		p.carro.velocidade = 0.0
		await _usa()
	_confere(p.carro == null, "sai do carro")
	for l in [["05_praca", "praca", 0.0], ["06_centro", "mercado", 0.5], ["07_atacadao", "atacadao", 0.3], ["08_vila", "oficina", 0.4], ["09_estacao", "estacao", 0.3], ["10_cemiterio", "cemiterio", 0.0], ["11_lago", "lago", 0.2]]:
		_por(pt[l[1]] + Vector3(0, 0, 5))
		p.comando.olhar = l[2]
		p.rotation.y = l[2]
		await _espera(3.0)
		_confere(p.global_position.y > -0.5, "chão em " + l[1], p.global_position)
		await _foto(l[0], l[2], -0.02)
	# sobe o morro pela escadaria
	var base := jogo.cidade.centro(0, 3)
	_por(base + Vector3(0, 0, 36))
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(0, 1)
	await _espera(17.0)
	p.comando.mover = Vector2.ZERO
	_confere(p.global_position.y > 7.0, "sobe a escadaria do morro", p.global_position)
	await _foto("12_morro", PI, -0.2)
	# coleta
	jogo.ceu.hora = 18.0
	_por(pt["mercado"])
	await _espera(0.3)
	await _usa()
	_confere(Partida.missao == "cebola" and Partida.itens.size() == 6, "missão de coleta começa")
	while not Partida.itens.is_empty() and _tempo < 900.0:
		_por(Partida.itens[0])
		await _espera(0.2)
	_por(pt["mercado"])
	await _espera(0.3)
	_confere("cebola" in Partida.feitas, "cumpre a missão da cebola", Partida.dinheiro)
	await _foto("13_fim_de_tarde", 0.9, -0.05)
	# a primeira noite
	jogo.chamar_turma()
	jogo.ceu.hora = 22.5
	_por(pt["portao_colegio"])
	await _espera(5.0)
	_confere(jogo.gente.lista.size() < 6 and jogo.transito.limite == 2, "madrugada esvazia a rua")
	await _foto("14_madrugada", 0.25, 0.0)
	await _usa()
	_confere(Partida.missao == "primeira_noite", "a primeira noite começa")
	_por(pt["entrada"] + Vector3(0, 0, 1))
	p.vida = 100000.0
	await _espera(0.4)
	_confere(Partida.passo == 1, "entra no colégio")
	await _foto("15_colegio", 0.2, -0.03)
	_confere(await _ir(pt["disjuntor"], 0.9), "acha o disjuntor")
	await _usa()
	_confere(Partida.energia and jogo.inspetor.estado != Inspetor.Estado.DORMINDO, "luz liga, inspetor acorda")
	_confere(await _ir(pt["caderno"], 0.9, 60.0), "acha o caderno")
	await _usa()
	_confere(Partida.passo == 3, "pega o caderno")
	var col := jogo.cidade.colegio.global_position
	jogo.inspetor.global_position = col + Vector3(6, 0.1, -27.9)
	jogo.inspetor.rotation.y = PI / 2
	_por(col + Vector3(-1, 0, -27.9))
	p.rotation.y = -PI / 2
	p.comando.olhar = -PI / 2
	jogo.local.virar_para(-PI / 2, 0.02)
	await _espera(0.45)
	_confere(jogo.inspetor.estado == Inspetor.Estado.PERSEGUE, "inspetor vê e persegue")
	await _foto("16_inspetor")
	var antes := p.vida
	await _espera(4.0)
	_confere(p.vida < antes, "inspetor alcança e fere")
	p.vida = 100.0
	Partida.passo = 3
	var c := jogo.transito.criar("besouro", pt["portao_colegio"] + Vector3(0, 0, 5.4), -PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.2)
	await _usa()
	_confere(p.carro == c and Partida.passo == 4, "foge no besouro")
	await _espera(0.5)
	await _foto("17_fuga", p.carro.rotation.y + 0.35 if p.carro else 0.0, -0.12)
	c.global_position = pt["praca"] + Vector3(0, 0.2, 5)
	await _espera(0.3)
	_confere("primeira_noite" in Partida.feitas, "cumpre a primeira noite", Partida.dinheiro)
	if fotos:
		jogo.tela.abrir_mapa(true)
		await _foto("18_mapa")
		jogo.tela.abrir_mapa(false)
	if p.carro:
		c.velocidade = 0.0
		await _usa()
	for id in Jogo.TURMA:
		jogo.trocar(id)
	_confere(true, "os dez bonecos carregam")
