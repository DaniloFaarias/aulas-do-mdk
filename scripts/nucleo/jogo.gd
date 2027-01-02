class_name Jogo
extends Node3D
## Junta tudo: cidade, céu, trânsito, gente, turma, missões e tela.

const TURMA := ["danilo", "enzo", "jojo", "davi", "alizum", "kevin", "dias", "negueba", "mauro", "souza"]

## A região grande é o mundo do jogo. A cidade antiga, em grade, abre com "-- grade" depois do nome do projeto.
static var mundo_novo := not "grade" in OS.get_cmdline_user_args()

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
var bicos: Bicos                ## táxi, entrega, frete e resgate, fora das missões
var chuva: Chuva                ## gotas, som e pista molhada; quem decide o tempo é o Ceu
var poderes: Poderes
var armas: Armas
var interiores: Interiores      ## lojas, casa da turma e lugares do terror, por dentro
var saltos: Saltos              ## as rampas da cidade; só na região
var voo: Voo                    ## helicóptero, avião e mochila a jato; só na região
var garagem_jojo: GaragemJojo   ## onde fica o Jocar; só na região
var codigos: Codigos            ## as palavras secretas digitadas no meio do jogo
var temas: Temas                ## a música da história
var radio: Radio                ## o rádio dos carros
var passos: Passos              ## o que a missão põe na rua
var historia: Historia          ## o que os capítulos põem no mundo: regra da noite, sede, conversas e substitutos
var rede: Rede                  ## jogar com a turma noutros computadores; existe só quando há partida
var medo := 0.0
var _passo := 0.0
var _rotacao := 0.6    ## tom do motor do jogador, suavizado
var _forca := 0.0      ## volume do motor
var _arranque := 0.0   ## segundos até o motor de um carro que estava desligado pegar
var _pneu := 0.0       ## volume do pneu cantando
var _buzinou := false  ## a buzina do jogador já estava apertada no quadro anterior
var _no_carro: Carro = null  ## em que carro o jogador estava: a troca faz o som da porta
var _marcas := {}

func _ready() -> void:
	randomize()
	Partida.zerar()
	cidade = CidadeNova.new() if mundo_novo else Cidade.new()
	add_child(cidade)
	ceu = Ceu.new()
	ceu.ar = 0.5 if cidade is CidadeNova else 1.0
	if Partida.hora >= 0.0:
		ceu.hora = Partida.hora
	add_child(ceu)
	jogador = Personagem.new()
	if Partida.quem in TURMA and liberado(Partida.quem):  # o jogo salvo lembra com quem estava
		jogador.id = Partida.quem
	add_child(jogador)
	jogador.global_position = cidade.nasce + Vector3(0, 0.1, 1.5)
	if Partida.onde != Vector3.INF and cidade is CidadeNova:  # e onde estava
		cidade.pedacos.garantir(Partida.onde, 60.0)
		jogador.global_position = Partida.onde + Vector3(0, 0.2, 0)
	jogador.reset_physics_interpolation()
	jogador.caiu.connect(_caiu)
	jogador.acertou.connect(func(forte): sons.tocar("soco_forte" if forte else "soco", 0.5 if forte else 0.38, randf_range(0.92, 1.08)))
	jogador.pousou.connect(func(queda): sons.tocar(_chao_do_passo(), clampf(queda * 0.08, 0.25, 0.8), 0.8))
	jogador.agiu.connect(func(nome):
		if nome in ["soco", "esquiva"]:  # o braço (ou o corpo) cortando o ar
			sons.tocar("zunido", 0.22 if nome == "soco" else 0.3, randf_range(1.0, 1.15) if nome == "soco" else 0.75)
		else:
			sons.tocar(_chao_do_passo(), 0.3, 1.1 if nome == "pular" else 0.95))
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
	inspetor.rota = cidade.colegio.ronda()
	add_child(inspetor)
	sons = Sons.new()
	add_child(sons)
	cidade.colegio.fez_som.connect(sons.tocar)
	cena = Cena.new()
	cena.cidade = cidade
	cena.sons = sons
	cena.transito = transito
	add_child(cena)
	poderes = Poderes.new()
	poderes.jogo = self
	add_child(poderes)
	armas = Armas.new()
	armas.jogo = self
	add_child(armas)
	interiores = Interiores.new()
	interiores.jogo = self
	add_child(interiores)
	if cidade is CidadeNova:
		saltos = Saltos.new()
		saltos.jogo = self
		add_child(saltos)
		voo = Voo.new()
		voo.jogo = self
		add_child(voo)
		garagem_jojo = GaragemJojo.new()
		garagem_jojo.jogo = self
		add_child(garagem_jojo)
	codigos = Codigos.new()
	codigos.jogo = self
	add_child(codigos)
	temas = Temas.new()
	temas.jogo = self
	add_child(temas)
	radio = Radio.new()
	radio.jogo = self
	add_child(radio)
	passos = Passos.new()
	passos.jogo = self
	add_child(passos)
	bicos = Bicos.new()
	bicos.jogo = self
	add_child(bicos)
	chuva = Chuva.new()
	chuva.jogo = self
	add_child(chuva)
	historia = Historia.new()
	historia.jogo = self
	add_child(historia)
	tela = Tela.new()
	tela.jogo = self
	add_child(tela)
	historia.ligar_tela()
	Rede.ler_linha()
	if Rede.modo != "":
		abrir_rede()
	var medidor := Medidor.new()
	medidor.cidade = cidade
	add_child(medidor)
	for id in Partida.missoes.keys():  # a cidade velha dos testes não tem os lugares do terror: a história fica de fora
		if not cidade.pontos.has(Partida.missoes[id].inicio):
			Partida.missoes.erase(id)
			Partida.cenas.erase(id + "_inicio")
			Partida.cenas.erase(id + "_fim")
			for p in Partida.historia.capitulos.values():
				p.missoes.erase(id)
	for id in Partida.cenas.keys():  # as cenas do meio das missões
		if not cidade.pontos.has(Partida.cenas[id].ancora):
			Partida.cenas.erase(id)
	for id in Partida.missoes:
		_marcas[id] = _marcador(cidade.pontos[Partida.missoes[id].inicio], Color(0.96, 0.84, 0.36))
	_marcas["alvo"] = _marcador(Vector3.ZERO, Estilo.ROXO)
	Partida.energia_mudou.connect(func(_l):
		sons.tocar("luz", 0.5)
		inspetor.acordar())
	Partida.missao_comecou.connect(func(_id):
		sons.tocar("ponto", 0.4)
		if inspetor.estado != Inspetor.Estado.DORMINDO or not Partida.energia:
			inspetor.dormir()
			inspetor.global_position = cidade.pontos["inspetor"]
			inspetor.reset_physics_interpolation())
	Partida.missao_acabou.connect(func(_id, ok): sons.tocar("ponto" if ok else "golpe", 0.5, 0.7 if ok else 0.6))
	tela.grande("AULAS DO MDK", 5.0)
	tela.falar("A cidade é de vocês.", 3.0)  # as teclas quem ensina é a caixinha de dicas
	if Abertura.aviso != "":  # a atualização não deu certo: conta uma vez
		tela.falar(Abertura.aviso, 9.0)
		Abertura.aviso = ""
	if get_parent() == get_tree().root and not get_tree().root.get_children().any(func(n): return n is Cartazes):
		historia.abrir.call_deferred()  # recomeçou ou trocou de jogo salvo: a abertura, que faria isto, não passa de novo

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

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("recomecar"):
		get_tree().reload_current_scene()
	elif Partida.cena != "" or Partida.parado:
		return
	elif e.is_action_pressed("turma"):
		chamar_turma()
	elif e.is_action_pressed("dormir") and Partida.missao == "" and Partida.procurado <= 0.0:
		ceu.hora = 22.0 if not ceu.madrugada() else 7.0
	elif e is InputEventKey and e.pressed and not e.echo and jogador.vida > 0.0:
		var k := int(e.physical_keycode) - KEY_0
		if k >= 0 and k <= 9:
			if liberado(TURMA[(k + 9) % 10]):
				trocar(TURMA[(k + 9) % 10])
			else:
				tela.falar("%s sumiu. Ninguém sabe dele." % Partida.nome_de(TURMA[(k + 9) % 10]), 4.0)

func abrir_rede() -> void:
	## Hospeda ou entra conforme Rede.modo e Rede.ip. Chamada de novo, fecha a anterior.
	if rede:
		rede._limpar()
		rede.queue_free()
	rede = Rede.new()
	rede.jogo = self
	rede.mudou.connect(func(t): tela.falar(t, 4.0))
	add_child(rede)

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
	var livres := TURMA.filter(func(i): return i != jogador.id and liberado(i))
	livres.shuffle()
	for k in 3:
		var a := Personagem.new()
		a.id = livres[k]
		a.amigo_de = jogador
		a.vaga = k
		add_child(a)
		a.lanterna.visible = false
		a.global_position = jogador.global_position + Vector3(cos(k * 2.1), 0.2, sin(k * 2.1)) * 2.0
		a.ajudou.connect(_ajudou)
		a.reset_physics_interpolation()
		turma.append(a)

func _ajudou(quem: Personagem, o_que: String) -> void:
	## Alguém da turma fez o seu truque na briga.
	sons.tocar("poder", 0.35, 1.15)
	tela.falar("%s %s." % [Partida.nome_de(quem.id), o_que], 2.5)

func alvo_atual() -> Vector3:
	var p := Partida.passo_atual()
	if p.is_empty():
		return bicos.alvo  # sem missão, o do bico
	if p.tipo == "apanhar" or not cidade.pontos.has(p.alvo):
		return Vector3.INF
	return cidade.pontos[p.alvo]

func missao_aqui() -> String:
	if Partida.missao != "":
		return ""
	for id in Partida.missoes:
		if aberta(id) and _perto(cidade.pontos[Partida.missoes[id].inicio], 2.6 if not jogador.carro else 4.0):
			return id
	return ""

static func aberta(id: String) -> bool:
	## A história vem em ordem: uma missão com "depois" só aparece quando as outras já foram feitas.
	return Partida.falta_antes(id) == ""

static func liberado(id: String) -> bool:
	## Quem está "sumido" em dados/personagens.json só volta para a turma depois do palanque. Era o caso do
	## Souza; o Danilo pediu para ele jogar desde o começo até o jogo ficar completo.
	## Dentro das missões dos capítulos ele some de qualquer jeito (dados/capitulos.json, "sumidos").
	if Partida.fora_da_historia(id):
		return false
	return not Partida.personagens.get(id, {}).get("sumido", false) or "palanque" in Partida.feitas

func dica() -> String:
	if tela.mapa_aberto:
		return ""
	if jogador.controla:
		return Controles.nome("usar") + "  largar o controle"
	var m := missao_aqui()
	if m != "":
		if Partida.missoes[m].get("so_a_noite", false) and ceu.noite < 0.7:
			return Controles.texto("Volte de noite: {dormir} espera até as 22h.") if Controles.no_controle else "Volte de noite. T espera até as 22h."
		return Controles.nome("usar") + "  começar: " + Partida.missoes[m].titulo
	if jogador.carro:
		if jogador.carro.capotado:
			return Controles.nome("usar") + "  sair do carro"
		var b := bicos.oferta()
		return Controles.texto("{bico}  %s" % Bicos.tabela[b].verbo) if b != "" and jogador.carro.plano().length() < 6.0 else ""
	var p := Partida.passo_atual()
	if p.get("tipo", "") == "usar" and _perto(alvo_atual(), 1.7):
		return Controles.nome("usar") + "  " + p.get("verbo", "usar")
	if p.get("tipo", "") == "comer" and _perto(alvo_atual(), 2.6):
		return Controles.nome("usar") + "  comer mais uma"
	var u := usavel()
	if u:
		return Controles.nome("usar") + "  " + u.dica(jogador)
	var k := rede.turma.carona_perto(jogador.global_position) if rede and rede.turma else null
	if k:
		return Controles.nome("usar") + "  carona com " + Partida.personagens.get(k.motorista.id, {}).get("nome", k.motorista.id)
	var c := transito.mais_perto(jogador.global_position, 2.6)
	if not c and jogador.mochila:
		return Controles.nome("usar") + "  tirar o jetpack" if not jogador.mochila.ligada else ""
	if c and c.capotado and c.mundo_id > 0:
		return Controles.nome("usar") + "  desvirar: " + c.dados.nome
	return Controles.nome("usar") + "  entrar: " + c.dados.nome if c else ""

func usavel() -> Node3D:
	## Porta, portão, cama: qualquer nó do grupo "usaveis", com dica(quem) e usar(quem).
	## "alcance" diz a que distância; dica vazia é porque agora não dá.
	var melhor: Node3D = null
	var perto := INF
	if jogador.carro:
		return null
	for n: Node3D in get_tree().get_nodes_in_group("usaveis"):
		var d := n.global_position.distance_to(jogador.global_position + Vector3(0, 0.9, 0))
		if d < perto and d < float(n.alcance) and n.dica(jogador) != "":
			perto = d
			melhor = n
	return melhor

func _perto(onde: Vector3, d: float) -> bool:
	return Vector2(onde.x - jogador.global_position.x, onde.z - jogador.global_position.z).length() < d

func pegar(i: int) -> void:
	## Alguém recolheu o item i da missão.
	passos.pegar(i)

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
		if jogador.carro is Aeronave and not jogador.carro.pode_sair(jogador):
			tela.falar("Pouse antes de sair.", 2.5)
			return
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
	if p.get("tipo", "") == "comer" and _perto(alvo_atual(), 2.6):
		passos.morder()
		return
	if jogador.mochila and jogador.mochila.ligada:  # no ar, E tira o jetpack e quem voava cai
		voo.deixar_mochila(jogador)
		return
	var u := usavel()
	if u:
		u.usar(jogador)
		return
	var k := rede.turma.carona_perto(jogador.global_position) if rede and rede.turma else null
	if k:
		jogador.entrar(k)
		return
	var c := transito.mais_perto(jogador.global_position, 2.6)
	if not c and jogador.mochila:
		voo.deixar_mochila(jogador)
		return
	if c and c.capotado and c.mundo_id > 0:  # o carro é do computador de quem hospeda: ele é que desvira
		jogador.conjurar()
		transito.pediu_desvirar.emit(c)
		return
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
	Partida.fato("morreu")
	Partida.terminar(false)
	Partida.procurado = 0.0
	if jogador.carro:
		jogador.sair()
	await get_tree().create_timer(4.0).timeout
	while Partida.cena != "":  # a ambulância não entra no meio de uma cena
		await get_tree().process_frame
	jogador.vida = 100.0
	var onde := cidade.acorda
	if cidade.pontos.has("leito"):  # na região, acorda na enfermaria, do lado da cama
		interiores.garantir("hospital")
		onde = cidade.pontos["leito"]
	jogador.global_position = onde + Vector3(0, 0.3, 0)
	jogador.reset_physics_interpolation()
	Partida.dinheiro = maxi(0, Partida.dinheiro - 50)
	tela.falar("O Jojo remendou você, e o hospital cobrou. Foram R$ 50.", 6.0)

func _physics_process(dt: float) -> void:
	if jogador.comando.usar and Partida.cena == "":
		jogador.comando.usar = false
		usar()
	var o := jogador.global_position
	ceu.manda = historia.manda()
	ceu.atualizar(dt)
	chuva.atualizar(dt)
	Carro.noite = ceu.noite
	var olho := get_viewport().get_camera_3d().global_position  # na cena, a câmera é outra
	cidade.atualizar(dt, olho, ceu.noite, maxf(medo, ceu.terror * 0.4))
	cidade.colegio.atualizar(dt, ceu.hora)
	transito.limite = int(lerpf(20.0, 9.0, ceu.noite)) if not ceu.madrugada() else 2
	transito.atualizar(dt)
	gente.atualizar(dt)
	poderes.atualizar(dt)
	bicos.atualizar(dt)
	armas.atualizar(dt)
	historia.atualizar(dt)
	Partida.atualizar(dt, transito.espelho or Partida.todos().any(transito.a_vista))  # quem hospeda conta o tempo do procurado
	if Partida.cena != "":
		for m in _marcas.values():
			m.visible = false
		_clima(dt)
		return
	var p := Partida.passo_atual()
	passos.atualizar(dt)
	if p.get("tipo", "") == "chegar" and p == Partida.passo_atual() and _perto(alvo_atual(), 6.0 if jogador.carro else 3.0) and passos.pode(p):
		if p.get("foto", false):
			tela.clarao()
			sons.tocar("luz", 0.4, 1.6)
		Partida.aconteceu("chegar", p.alvo)
	for i in range(Partida.itens.size() - 1, -1, -1):
		if _perto(Partida.itens[i], 2.8 if jogador.carro else 1.6) and absf(Partida.itens[i].y - jogador.global_position.y) < 2.5:
			pegar(i)
			break
	if tela.ponto != Vector3.INF and _perto(tela.ponto, 7.0):
		tela.ponto = Vector3.INF
	for id in Partida.missoes:
		_marcas[id].visible = Partida.missao == "" and aberta(id)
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
	sons.volume("vento", ceu.terror * 0.2)  # só no terror; de dia a rua não chia
	sons.volume("coracao", medo * 0.9)
	sons.tom("coracao", 1.0 + medo * 0.7)
	sons.volume("chiado", maxf(0.0, medo - 0.35) * 0.5)
	var c := jogador.carro
	_ambiente(c)
	_porta(c)
	var buzina := c != null and jogador.comando.buzina
	if buzina:
		sons.buzinar(c, true)
		if not _buzinou:
			gente.assustar(jogador.global_position, 9.0)
	_buzinou = buzina
	sons.rua(transito._ia.keys(), transito.viaturas, get_viewport().get_camera_3d().global_position, dt, c != null)
	_arranque = maxf(0.0, _arranque - dt)
	_forca = lerpf(_forca, 0.13 + 0.13 * maxf(0.0, jogador.comando.mover.y) if c and _arranque <= 0.0 else 0.0, 1.0 - exp(-dt * (6.0 if _arranque <= 0.0 else 30.0)))
	_pneu = lerpf(_pneu, c.canta() if c else 0.0, 1.0 - exp(-dt * 12.0))
	sons.volume("pneu", _pneu * 0.55)
	if c:
		if c.tranco > 2.0:
			sons.tocar("batida", clampf(c.tranco * 0.05, 0.12, 0.7), randf_range(0.8, 1.1))
			if c.tranco > 5.0:  # batida de verdade: a lata e o vidro por cima do baque
				sons.tocar("lataria", clampf(c.tranco * 0.035, 0.15, 0.55), randf_range(0.85, 1.1))
		c.tranco = 0.0
		if c.nitro_novo:  # soltou uma carga de nitro
			c.nitro_novo = false
			sons.tocar("nitro", 0.6)
		_rotacao = lerpf(_rotacao, Sons.giro_do_motor(c), 1.0 - exp(-dt * 9.0))
		sons.motor(c, _rotacao, _forca)
		sons.tom("pneu", 0.85 + clampf(c.plano().length() / 60.0, 0.0, 0.35))
		return
	sons.motor(null, _rotacao, 0.0)
	var v := Vector2(jogador.velocity.x, jogador.velocity.z).length()
	if v > 0.5:
		_passo += dt * v
		if _passo > (1.25 if v > 3.0 else 0.7):
			_passo = 0.0
			var chao := _chao_do_passo()
			sons.tocar(chao, (0.10 if jogador.comando.agachar else 0.32) * (1.25 if chao != "passo" else 1.0), randf_range(0.88, 1.12))

func _chao_do_passo() -> String:
	## Que passo faz o chão debaixo do jogador: cimento e asfalto ("passo"), grama e terra ou areia.
	## Só o terreno da região tem grama ou areia; o que cobre ali vem de Terreno.cobre.
	var p := jogador.global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p + Vector3(0, -0.6, 0), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or not (r.collider as Object).has_meta("terreno") or not cidade is CidadeNova:
		return "passo"
	var cor: Color = cidade.terreno.cobre(p.x, p.z)
	if cor.b > 0.5 and cor.b >= cor.g:
		return "passo_areia"
	return "passo" if cor.g > 0.5 else "passo_grama"

const CIDADE_AO_FUNDO := 0.03  ## quase nada: fundo que se percebe cansa

func _ambiente(c: Carro) -> void:
	## A cidade ao fundo de dia e os grilos à noite. Dentro do carro, de um lugar ou no terror, mais baixo.
	var abafa := (0.45 if c else 1.0) * (0.35 if interiores.dentro(jogador.global_position) else 1.0)
	if c and Radio.aqui != null and Radio.aqui.volume > 0.05:
		abafa *= 0.5
	sons.volume("cidade", CIDADE_AO_FUNDO * (1.0 - ceu.noite * 0.65) * (1.0 - ceu.terror) * abafa)
	sons.volume("grilos", 0.05 * ceu.noite * (1.0 - ceu.terror * 0.5) * abafa)

func _porta(c: Carro) -> void:
	## Entrou ou saiu do carro: abre e, um instante depois, fecha a porta. Moto e barco não têm porta.
	var antes := _no_carro
	_no_carro = c
	var qual := c if c else antes
	if c != antes and c and c.has_meta("frio"):  # estava desligado: gira a chave antes do motor
		c.remove_meta("frio")
		_arranque = 0.8
		var qual_era: WeakRef = weakref(c)
		var moto := c.dados.has("moto")
		get_tree().create_timer(0.4).timeout.connect(func():
			if qual_era.get_ref() and jogador.carro == qual_era.get_ref():
				sons.tocar("partida", 0.3, 1.2 if moto else randf_range(0.95, 1.05)))
	if c == antes or not is_instance_valid(qual) or qual is Barco or qual.dados.has("moto"):
		return
	sons.tocar("porta_abre", 0.35, randf_range(0.95, 1.05))
	get_tree().create_timer(0.55 if c else 0.45).timeout.connect(func(): sons.tocar("porta_fecha", 0.42, randf_range(0.93, 1.05)))
