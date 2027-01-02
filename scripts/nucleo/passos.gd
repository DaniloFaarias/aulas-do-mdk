class_name Passos
extends Node3D
## O que cada passo de missão põe na rua: itens, passageiro, inspetores e a roda de dança.
## O que já foi feito mora em Partida; aqui ficam só os bonecos, as peças e as conferências.

signal contou(i: Inspetor, n: int)         ## a Rede conta para a turma
signal apareceu(em: Vector3, giro: float)   ## o vulto, idem

const NOMES := {"cebolas": "cebola", "pernilongos": "pernilongo", "cartuchos": "cartucho", "terminais": "terminal", "buques": "pessoa"}

var jogo: Jogo
var passageiro: Personagem       ## quem o passo mandou buscar
var juntos: Array[Personagem] = []  ## os que já estão no carro, quando o passo diz "junta"
var _mesa: Array[Node3D] = []    ## as esfihas que ainda estão na mesa
var _mastiga := 0.0
var _pecas: Array[Node3D] = []   ## uma por item de Partida.itens, na mesma ordem
var _base: Array[Vector3] = []   ## de onde cada pernilongo não se afasta
var _gente: Array = []           ## figurantes: [nó, animador]
var _bichos: Array[Inspetor] = []
var _t := 0.0
var _espera := 0.0
var _seta_antes := 0
var _olhou := Vector2.ZERO       ## quanto já virou para cada lado
var _giro := INF
var _delirio := 12.0             ## segundos até a próxima alucinação, nas missões da história
var vulto: Node3D = null         ## o inspetor que aparece e some: só visto, não tem corpo
var _vulto_t := 0.0
var alucinou := 0                ## para o robô

func _ready() -> void:
	Partida.objetivo_mudou.connect(func(_x): _preparar())
	Partida.cena_comecou.connect(func(_id): visible = false)
	Partida.cena_acabou.connect(func(_id): visible = true)
	Partida.missao_acabou.connect(func(_id, _ok): _guardar())
	Partida.houve.connect(func(f, _d):
		if f == "mordida":
			_mordeu())

func _preparar() -> void:
	for n in _pecas:
		n.queue_free()
	_pecas.clear()
	_base.clear()
	for g in _gente:
		g[0].queue_free()
	_gente.clear()
	Partida.itens.clear()
	Partida.danca.clear()
	_olhou = Vector2.ZERO
	_giro = INF
	var p := Partida.passo_atual()
	match p.get("tipo", ""):
		"coletar":
			_espalhar(p)
		"buscar":
			if p.get("junta", false) and is_instance_valid(passageiro):
				if passageiro.carro:
					juntos.append(passageiro)
				else:  # quem pegou foi alguém noutro computador: aqui ele não fica esperando
					passageiro.queue_free()
				passageiro = null
			_soltar_passageiro()
			passageiro = Personagem.new()
			passageiro.id = jogo.historia.livre(p.quem) if p.quem in Jogo.TURMA else p.quem
			jogo.add_child(passageiro)
			passageiro.global_position = jogo.cidade.pontos[p.alvo] + Vector3(0, 0.1, 0)
			passageiro.lanterna.visible = false
			passageiro.reset_physics_interpolation()
		"dancar":
			if is_instance_valid(Partida.puxou) and Partida.puxou.carro:
				Partida.puxou.sair()
			Partida.danca = {"seta": 0, "t": 1.5, "dura": 1.5, "n": 0, "acertos": 0, "veio": 0}
			_roda()
		"comer":
			_por_mesa(p)

func _guardar() -> void:
	_soltar_juntos()
	_soltar_passageiro()
	_sumir_vulto()
	for i in _bichos:
		if is_instance_valid(i):
			jogo.gente.inspetores.erase(i)
			i.queue_free()
	_bichos.clear()

func _soltar_juntos() -> void:
	for x in juntos:
		if is_instance_valid(x):
			if x.carro:
				x.sair()
			x.queue_free()
	juntos.clear()

func _por_mesa(p: Dictionary) -> void:
	## A mesa de esfiha na calçada, com quem veio no carro em volta.
	var quem := []
	for x in juntos + [passageiro]:
		if is_instance_valid(x):
			quem.append(x.id)
			if x.carro:
				x.sair()
			x.queue_free()
	juntos.clear()
	passageiro = null
	for id in ["dias", "enzo", "kevin"]:  # quem entrou no meio da missão também vê a mesa cheia
		if quem.size() < 3 and not jogo.historia.ocupado(id):
			quem.append(id)
	var n := Node3D.new()
	add_child(n)
	n.position = jogo.cidade.pontos[p.alvo]
	_pecas.append(n)
	_base.append(n.position)
	_mesa.clear()
	Enfeite.peca(n, Enfeite.caixa(Vector3(1.5, 0.05, 0.9)), Enfeite.cor(Color(0.86, 0.20, 0.14), false), Vector3(0, 0.76, 0))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.08, 0.74, 0.08)), Enfeite.cor(Color(0.5, 0.5, 0.5), false), Vector3(0, 0.37, 0))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.7, 0.04, 0.7)), Enfeite.cor(Color(0.3, 0.3, 0.3), false), Vector3(0, 0.03, 0))
	for k in int(p.quantos):
		var q := Vector3(-0.56 + (k % 5) * 0.28, 0.81, -0.30 + (k / 5) * 0.20)
		var e := Node3D.new()
		n.add_child(e)
		e.position = q
		Enfeite.peca(e, Enfeite.bola(0.085), Enfeite.cor(Color(0.86, 0.62, 0.32), false), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.34, 1))
		Enfeite.peca(e, Enfeite.bola(0.055), Enfeite.cor(Color(0.44, 0.22, 0.13), false), Vector3(0, 0.014, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
		_mesa.append(e)
	for k in quem.size():
		var a := PI * 0.5 + k * PI * 0.5
		var m: Node3D = (load("res://assets/bonecos/%s.glb" % quem[k]) as PackedScene).instantiate()
		n.add_child(m)
		m.position = Vector3(cos(a) * 1.35, 0, sin(a) * 1.0)
		m.rotation.y = atan2(-cos(a), -sin(a))
		var anim := Animador.new(m)
		anim.parado = ["conversa", "bracos", "parado"][k % 3]
		_gente.append([m, anim])

func morder() -> void:
	## Mais uma esfiha. Quem aperta E do lado da mesa come por todos.
	if _mastiga <= 0.0:
		_mastiga = 0.28
		Partida.fato("mordida")

func _mordeu() -> void:
	if not _mesa.is_empty():
		jogo.sons.tocar("ploft", 0.25, randf_range(1.2, 1.6))
		(_mesa.pop_back() as Node3D).queue_free()

func _soltar_passageiro() -> void:
	if is_instance_valid(passageiro):
		if passageiro.carro:
			passageiro.sair()
			passageiro.add_collision_exception_with(jogo.jogador)
		_ir_embora(passageiro)
	passageiro = null

func _ir_embora(p: Personagem) -> void:
	## Anda para o hospital e some pouco depois.
	var d: Vector3 = jogo.cidade.pontos["hospital"] - p.global_position
	p.comando.olhar = atan2(-d.x, -d.z)
	p.comando.mover = Vector2(0, 1)
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(p):
		p.queue_free()

# ---------- itens ----------

func _espalhar(p: Dictionary) -> void:
	## Cada item nasce numa âncora de dados/cidade.json.
	for nome in p.onde:
		var pos: Vector3 = jogo.cidade.pontos[nome]
		Partida.itens.append(pos)
		_base.append(pos)
		_pecas.append(_peca(NOMES[p.alvo], pos))

func _peca(nome: String, p: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var c := func(malha: Mesh, cor: Color, onde: Vector3, giro := Vector3.ZERO, escala := Vector3.ONE, brilha := false): return Enfeite.peca(n, malha, Enfeite.cor(cor, brilha), onde, giro, escala)
	match nome:
		"cebola":
			c.call(Enfeite.bola(0.3), Color(0.80, 0.48, 0.68), Vector3(0, 0.8, 0), Vector3.ZERO, Vector3(1, 0.9, 1))
			c.call(Enfeite.caixa(Vector3(0.05, 0.3, 0.05)), Color(0.45, 0.65, 0.3), Vector3(0, 1.15, 0))
		"pernilongo":
			c.call(Enfeite.bola(0.13), Color(0.2, 0.18, 0.22), Vector3(0, 1.5, 0), Vector3.ZERO, Vector3(0.8, 0.8, 2.0))
			c.call(Enfeite.caixa(Vector3(0.02, 0.02, 0.32)), Color(0.2, 0.18, 0.22), Vector3(0, 1.44, -0.36))
			for l in [-1.0, 1.0]:
				c.call(Enfeite.caixa(Vector3(0.5, 0.01, 0.16)), Color(0.8, 0.95, 1.0, 0.6), Vector3(l * 0.28, 1.62, 0.03), Vector3(0, 0, l * 0.35), Vector3.ONE, true)
				for k in 3:
					c.call(Enfeite.caixa(Vector3(0.02, 0.4, 0.02)), Color(0.2, 0.18, 0.22), Vector3(l * 0.14, 1.28, -0.12 + k * 0.12), Vector3(0, 0, l * 0.5))
		"cartucho":
			c.call(Enfeite.caixa(Vector3(0.5, 0.56, 0.1)), Color(0.45, 0.47, 0.52), Vector3(0, 1.0, 0))
			c.call(Enfeite.caixa(Vector3(0.36, 0.3, 0.12)), Color(0.95, 0.75, 0.25), Vector3(0, 1.04, 0), Vector3.ZERO, Vector3.ONE, true)
			c.call(Enfeite.caixa(Vector3(0.34, 0.08, 0.08)), Color(0.15, 0.15, 0.17), Vector3(0, 0.70, 0))
		"terminal":
			c.call(Enfeite.caixa(Vector3(0.7, 1.3, 0.5)), Color(0.36, 0.40, 0.44), Vector3(0, 0.65, 0))
			c.call(Enfeite.caixa(Vector3(0.54, 0.4, 0.04)), Color(0.9, 0.25, 0.2), Vector3(0, 0.98, 0.25), Vector3.ZERO, Vector3.ONE, true)
			c.call(Enfeite.caixa(Vector3(0.5, 0.05, 0.22)), Color(0.12, 0.13, 0.15), Vector3(0, 0.68, 0.32), Vector3(0.3, 0, 0))
		"pessoa":  # espera o buquê
			var m: Node3D = (load("res://assets/bonecos/gente_%d.glb" % randi_range(1, 12)) as PackedScene).instantiate()
			n.add_child(m)
			_gente.append([m, Animador.new(m)])
	return n

func pegar(i: int) -> void:
	## Alguém chegou no item i.
	var p := Partida.passo_atual()
	var n := _pecas[i]
	jogo.sons.tocar("ponto", 0.4, 1.0 + 0.06 * (int(p.quantos) - Partida.itens.size()))
	Enfeite.onda(jogo, n.position, 1.4, Color(0.96, 0.84, 0.36), 0.3)
	if p.alvo == "buques":
		Enfeite.letra(jogo.jogador, "♥", Color(1.0, 0.45, 0.65), 1.5)
	n.queue_free()
	_gente = _gente.filter(func(g): return not n.is_ancestor_of(g[0]))
	_pecas.remove_at(i)
	var fica := _base[i]
	_base.remove_at(i)
	Partida.itens[i] = fica  # o lugar fixo: o pernilongo voa, e cada computador o vê num ponto
	Partida.pegou(i)

func pegaram(onde: Vector3) -> void:
	## Alguém noutro computador recolheu o que nasceu ali.
	for i in _base.size():
		if _base[i].distance_to(onde) < 0.6 and i < Partida.itens.size():
			pegar(i)
			return

func so_estes(l: Array) -> void:
	## Entrou no meio: some o que a turma já tinha recolhido.
	for i in range(_pecas.size() - 1, -1, -1):
		if i < Partida.itens.size() and not l.any(func(p): return p.distance_to(_base[i]) < 0.6):
			pegar(i)

# ---------- roda de break ----------

func _roda() -> void:
	## Gente em volta, batendo o pé e dançando.
	var meio: Vector3 = Partida.puxou.global_position if is_instance_valid(Partida.puxou) else jogo.jogador.global_position
	for k in 9:
		var a := TAU * k / 9.0 + 0.35
		var m: Node3D = (load("res://assets/bonecos/gente_%d.glb" % (k % 12 + 1)) as PackedScene).instantiate()
		add_child(m)
		m.position = meio + Vector3(cos(a), 0, sin(a)) * 3.6
		m.position.y = 0.07
		m.rotation.y = atan2(-cos(a), -sin(a))
		var anim := Animador.new(m)
		anim.dancando = k % 3 == 0
		anim.parado = ["parado", "bracos", "conversa"][k % 3]
		_gente.append([m, anim])

static func seta_de(m: Vector2) -> int:
	## 1 cima, 2 esquerda, 3 baixo, 4 direita; 0 é nada apertado.
	if m.length() < 0.5:
		return 0
	if absf(m.y) >= absf(m.x):
		return 1 if m.y > 0.0 else 3
	return 4 if m.x > 0.0 else 2

func _dancar(p: Dictionary, dt: float) -> void:
	var quem: Personagem = Partida.puxou if is_instance_valid(Partida.puxou) else jogo.jogador
	quem.efeitos.por("na_roda", 0.2)
	quem.efeitos.por("dancando", 0.2)
	if quem.remoto:  # as setas e a nota são do computador de quem dança
		return
	var d := Partida.danca
	var s := seta_de(quem.comando.mover)
	var nova := s if s != _seta_antes else 0
	_seta_antes = s
	d.t -= dt
	d.veio = maxf(0.0, absf(d.veio) - dt) * signf(d.veio)
	if d.seta == 0:  # respiro entre uma seta e outra
		if d.t <= 0.0:
			d.seta = randi_range(1, 4)
			d.dura = maxf(0.85, 1.9 - d.n * 0.07)
			d.t = d.dura
		return
	if nova == 0 and d.t > 0.0:
		return
	var certo: bool = nova == d.seta
	d.acertos += int(certo)
	d.n += 1
	d.veio = 0.35 if certo else -0.35
	d.seta = 0
	d.t = 0.3
	jogo.sons.tocar("batidao" if certo else "golpe", 0.4, 1.0 if certo else 0.7)
	if certo:
		Enfeite.onda(jogo, quem.global_position, 3.0, Color.from_hsv(randf(), 0.6, 1.0), 0.35)
	if d.n >= int(p.quantos):
		if d.acertos >= int(p.acertos):
			Partida.aconteceu("dancar", p.alvo)
		else:
			Partida.falou.emit("Só %d no ritmo. Precisa de %d. De novo!" % [d.acertos, int(p.acertos)])
			Partida.terminar(false)

# ---------- inspetores ----------

func alvos() -> Array[Inspetor]:
	## Os acordados que ainda não contaram, os da missão e os que já rondavam a rua.
	var r: Array[Inspetor] = []
	for i: Inspetor in get_tree().get_nodes_in_group("inimigos"):
		if i.estado != Inspetor.Estado.DORMINDO and not i.is_queued_for_deletion() and not i.has_meta("contado"):
			r.append(i)
	return r

func _cacar(p: Dictionary, dt: float) -> void:
	## Cada inspetor vale uma vez, caia ele por soco, poder, carro ou exorcismo.
	if jogo.transito.espelho:  # quem hospeda põe na rua e conta
		return
	var de_pe := 0
	for i in alvos():
		if i.na_rua and i.global_position.y < _chao(i.global_position) - 3.0 and not i.fora():  # furou o chão: não conta, e vem outro
			_bichos.erase(i)
			jogo.gente.inspetores.erase(i)
			i.queue_free()
			continue
		if i.fora():
			i.set_meta("contado", true)
			Enfeite.letra(i, "%d" % (Partida.conta + 1), Color(0.96, 0.84, 0.36), 1.6, 2.4)
			jogo.sons.tocar("ponto", 0.4)
			if i in _bichos:
				_sumir(i)
			var chegou := Partida.contar(int(p.quantos))
			contou.emit(i, Partida.conta)
			if chegou:
				Partida.aconteceu("derrubar", p.alvo)
				return
		elif i.na_rua and Transito.longe_de(i.global_position, Partida.todos()) < 50.0:
			de_pe += 1
	_espera -= dt
	if _espera <= 0.0 and de_pe < int(p.quantos) - Partida.conta:
		_espera = 2.0
		_nascer()

func _sumir(i: Inspetor) -> void:
	await get_tree().create_timer(2.2).timeout
	if is_instance_valid(i):
		Enfeite.onda(jogo, i.global_position, 1.5, Color(0.6, 0.5, 0.9), 0.4)
		_bichos.erase(i)
		jogo.gente.inspetores.erase(i)
		i.queue_free()

func _chao(p: Vector3) -> float:
	return jogo.cidade.chao(p.x, p.z) if jogo.cidade is CidadeNova else 0.0

func _nascer() -> void:
	var o: Vector3 = Partida.todos().pick_random().global_position  # em volta de qualquer um da turma
	var a := randf() * TAU
	for tenta in 12:
		var p := o + Vector3(cos(a + tenta), 0, sin(a + tenta)) * randf_range(17.0, 26.0)
		if not jogo.cidade.dentro(p):
			continue
		var chao := _chao(p)
		p.y = chao + 1.0
		var forma := PhysicsShapeQueryParameters3D.new()
		forma.shape = SphereShape3D.new()
		forma.shape.radius = 0.6
		forma.collision_mask = 1 | 8
		forma.transform.origin = p
		if not get_world_3d().direct_space_state.intersect_shape(forma, 1).is_empty():
			continue
		var i := Inspetor.new()
		i.na_rua = true
		i.rota = [o + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), p]
		i.set_meta("missao", true)
		jogo.gente.add_child(i)
		i.global_position = Vector3(p.x, chao + 0.2, p.z)
		i.reset_physics_interpolation()
		i.acordar()
		jogo.gente.inspetores.append(i)
		_bichos.append(i)
		return

# ---------- condições para chegar ----------

func pode(p: Dictionary) -> bool:
	## "pede" é o que falta além de estar no lugar.
	var j := jogo.jogador
	match p.get("pede", ""):
		"agachado":
			return not j.carro and j.comando.agachar
		"olhar":
			return _olhou.x > 0.6 and _olhou.y > 0.6
		"passageiro":
			return j.carro != null and is_instance_valid(passageiro) and passageiro.carro == j.carro
		"turma":
			return j.carro != null and j.carro.passageiros.size() >= 3
		"carro":
			return j.carro != null
	return true

func atualizar(dt: float) -> void:
	_t += dt
	_mastiga -= dt
	_alucinar(dt)
	var p := Partida.passo_atual()
	for g in _gente:
		g[1].atualizar(dt, 0.0)
	match p.get("tipo", ""):
		"coletar":
			for i in _pecas.size():
				if p.alvo == "pernilongos":
					var a := jogo.cidade._t * 0.55 + i * 1.7
					var q := _base[i] + Vector3(cos(a) * 3.0, 0, sin(a * 1.3) * 2.6)
					_pecas[i].rotation.y = atan2(_pecas[i].position.x - q.x, _pecas[i].position.z - q.z)
					_pecas[i].position = q + Vector3(0, sin(_t * 5.0 + i) * 0.15, 0)
					Partida.itens[i] = q
				elif p.alvo == "cartuchos" or p.alvo == "cebolas":
					_pecas[i].rotation.y = _t * 1.6
		"buscar":
			for j: Personagem in Partida.jogadores:
				var c := j.carro
				if c and is_instance_valid(passageiro) and c.plano().length() < 2.0 and c.global_position.distance_to(passageiro.global_position) < 6.5:
					if c.passageiros.size() + 1 >= int(c.dados.vagas):  # a turma dá o lugar
						for x in c.passageiros.duplicate():
							if x.amigo_de:
								x.sair()
								break
					if c.passageiros.size() + 1 < int(c.dados.vagas):
						passageiro.entrar(c)
						jogo.sons.tocar("passo", 0.5, 0.6)
						Partida.aconteceu("buscar", p.alvo)
					break
		"dirigir":  # já estava dirigindo quando o passo começou
			for j: Personagem in Partida.jogadores:
				if j.carro:
					Partida.aconteceu("dirigir", j.carro.tipo)
					break
		"derrubar":
			_cacar(p, dt)
		"dancar":
			_dancar(p, dt)
		"chegar":
			if p.get("pede", "") == "olhar" and jogo._perto(jogo.alvo_atual(), 5.0):
				var o := jogo.jogador.comando.olhar
				if _giro == INF:
					_giro = o
				var d := angle_difference(_giro, o)
				_olhou = Vector2(maxf(_olhou.x, d), maxf(_olhou.y, -d))

# ---------- alucinação ----------

func _alucinar(dt: float) -> void:
	## Nas missões da história, lá dentro dos lugares do terror, a cabeça prega peça: a tela entorta,
	## o coração dispara e um inspetor aparece na frente e some. Ele não tem corpo nem ataca.
	if vulto:
		_vulto_t -= dt
		if _vulto_t <= 0.0:
			_sumir_vulto()
	var m := Partida.missao
	if m == "" or jogo.transito.espelho or not Partida.missoes[m].get("historia", false) or Partida.cena != "":
		return  # em rede, o vulto é o de quem hospeda
	var la := Partida.todos().filter(func(q): return jogo.interiores.dentro(q.global_position))
	if la.is_empty():
		return
	_delirio -= dt
	if _delirio > 0.0:
		return
	_delirio = randf_range(18.0, 32.0)
	var p: Personagem = la.pick_random()
	var cam := get_viewport().get_camera_3d()
	var frente := Vector3.FORWARD.rotated(Vector3.UP, p.comando.olhar)
	if p == jogo.jogador and cam:
		frente = (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var olho := p.global_position + Vector3(0, 1.5, 0)
	var ate := olho + frente * 7.0
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(olho, ate, 1))
	if h:
		ate = h.position - frente * 0.8
	if olho.distance_to(ate) < 2.5:  # parede colada na cara: não cabe, fica só o susto
		_susto()
		return
	var giro := atan2(p.global_position.x - ate.x, p.global_position.z - ate.z)
	mostrar_vulto(Vector3(ate.x, p.global_position.y, ate.z), giro)
	apareceu.emit(Vector3(ate.x, p.global_position.y, ate.z), giro)

func _susto() -> void:
	alucinou += 1
	jogo.tela.delirio = 1.6
	jogo.sons.tocar("coracao", 0.55, 0.85)

func mostrar_vulto(em: Vector3, giro: float) -> void:
	_sumir_vulto()
	if em.distance_to(jogo.jogador.global_position) < 25.0:
		_susto()
	vulto = (load("res://assets/bonecos/inspetor.glb") as PackedScene).instantiate()
	vulto.scale = Vector3.ONE * 0.74
	SemRosto.por(vulto)
	add_child(vulto)
	vulto.global_position = em
	vulto.rotation.y = giro
	_vulto_t = 1.3

func _sumir_vulto() -> void:
	if is_instance_valid(vulto):
		vulto.queue_free()
	vulto = null
