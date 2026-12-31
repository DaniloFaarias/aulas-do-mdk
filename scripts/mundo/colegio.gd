class_name Colegio
extends NavigationRegion3D
## O Colégio MDK: terreno, prédios, âncoras, portas, portão, energia e a hora das coisas.
## O desenho está em colegio_fora.gd e colegio_dentro.gd; aqui fica o que eles têm em comum.
## Onde fica e as âncoras estão em dados/colegio.json. O resto do jogo só usa "pontos", "terreno",
## dentro(), ronda(), atualizar() e _energia().

signal fez_som(nome: String, forca: float, tom: float)   ## o Jogo toca

const AULA := [6.5, 18.6]          ## das seis e meia às seis e meia tem aluno no campus

var pontos := {}         ## âncoras, já em metros do mundo
var terreno := Rect2()   ## só o colégio constrói aqui dentro
var fora := ColegioFora.new()
var salas := ColegioDentro.new()
var portao := ColegioPortao.new()
var alunos: Array[ColegioAluno] = []
var hora := -1.0
var _corte := false      ## alguém derrubou a energia
var _papeis: Array = []  ## o que cada aluno faz
var _cascas: Array = []  ## [prédio, retângulo] de tudo que tem telhado e dá para entrar

func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/colegio.json"))
	terreno = Rect2(d.terreno[0], d.terreno[1], d.terreno[2], d.terreno[3])
	position = Vector3(d.em[0], d.em[1], d.em[2])
	for nome in d.ancoras:
		pontos[nome] = position + Vector3(d.ancoras[nome][0], d.ancoras[nome][1], d.ancoras[nome][2])
	_papeis = d.alunos

func _ready() -> void:
	fora.colegio = self
	fora.area = Rect2(terreno.position - Vector2(position.x, position.z), terreno.size)
	fora.montar()
	add_child(fora)
	salas.position.z = ColegioFora.PRINCIPAL
	salas.montar()
	add_child(salas)
	portao.position.z = ColegioFora.MURO
	add_child(portao)
	for p in salas.portas:
		p.fez_som.connect(_som_de.bind(p))
	portao.fez_som.connect(_som_de.bind(portao))
	_cascas = [
		[salas, Rect2(-27, -13, 54, 13)], [salas, Rect2(-5, 0, 10, 2)], [salas, Rect2(-14, -36, 28, 23)],
		[salas.dormitorio, Rect2(-12.5, -11, 25, 11)],
	]
	_navegacao()
	Partida.energia_mudou.connect(_energia)
	Partida.missao_comecou.connect(func(_id): _abrir_para_a_historia())
	Partida.cena_comecou.connect(func(_id): _abrir_para_a_historia())

func dentro(p: Vector3) -> bool:
	## Debaixo do telhado: ali quem ronda é o inspetor do colégio, e não os da rua.
	for c in _cascas:
		var q: Vector3 = c[0].to_local(p)
		if c[1].has_point(Vector2(q.x, q.z)) and q.y < 13.0:
			return true
	return false

func ronda() -> Array[Vector3]:
	## Por onde o inspetor passa.
	var r: Array[Vector3] = []
	while pontos.has("ronda_%d" % (r.size() + 1)):
		r.append(pontos["ronda_%d" % (r.size() + 1)])
	return r

func _energia(ligada: bool) -> void:
	_corte = not ligada

static func noite_da_hora(h: float) -> float:
	## A mesma curva do Ceu: 0 de dia, 1 de noite.
	return 1.0 - smoothstep(-0.16, 0.20, sin((h - 6.0) / 12.0 * PI))

func tem_luz() -> bool:
	## De dia e de tarde a escola funciona. Às 22h a chave geral cai, e só o disjuntor traz a luz de volta.
	var c := get_parent() as Cidade
	if _corte or (c and c.apagao > 0.0):
		return false
	return Partida.energia or (ColegioPortao.da_hora(hora) and not ColegioPortao.da_historia())

func atualizar(dt: float, nova: float) -> void:
	## Chamado em todo passo de física, com a hora do jogo.
	if hora < 0.0:
		hora = nova
		portao.ja(hora)
		salas.entrada.escancarar()
	hora = nova
	var noite := noite_da_hora(hora)
	var tarde := clampf(1.0 - absf(sin((hora - 6.0) / 12.0 * PI) - 0.05) / 0.32, 0.0, 1.0)
	var luz := tem_luz()
	fora.atualizar(hora, noite, _corte)
	salas.atualizar(dt, noite, tarde, luz, not ColegioPortao.da_hora(hora))
	var gente := get_tree().get_nodes_in_group("personagens")
	for i: Inspetor in get_tree().get_nodes_in_group("inimigos"):
		if i.estado != Inspetor.Estado.DORMINDO and not i.efeitos.tem("banido"):
			gente.append(i)
	for p in salas.portas:
		p.atualizar(dt, gente)
	portao.atualizar(dt, hora, gente)
	_alunos(dt)

func _abrir_para_a_historia() -> void:
	if ColegioPortao.da_historia():
		portao.ja(hora)
		salas.entrada.escancarar()

func _som_de(nome: String, forca: float, tom: float, de: Node3D) -> void:
	## Porta longe se ouve baixo: dá para saber que o inspetor está vindo.
	var perto := INF
	for j: Node3D in Partida.jogadores:
		perto = minf(perto, j.global_position.distance_to(de.global_position))
	var k := 1.0 - smoothstep(3.0, 26.0, perto)
	if k > 0.05:
		fez_som.emit(nome, forca * k, tom)

# ---------- alunos ----------

func _alunos(dt: float) -> void:
	var tem_aula: bool = hora > AULA[0] and hora < AULA[1]
	var perto := INF
	for j: Node3D in Partida.jogadores:
		perto = minf(perto, j.global_position.distance_to(global_position + Vector3(0, 0, -45)))
	if not tem_aula or perto > 130.0:
		for a in alunos:
			a.queue_free()
		alunos.clear()
		return
	if alunos.size() < _papeis.size() and perto < 110.0:  # um por passo, para não engasgar
		var d: Dictionary = _papeis[alunos.size()]
		var a := ColegioAluno.new()
		var rota: Array[Vector3] = []
		for p in d.em:
			rota.append(Vector3(p[0], p[1], p[2]))
		add_child(a)
		a.montar(int(d.modelo), rota, float(d.giro), d.jeito)
		a.reset_physics_interpolation()
		alunos.append(a)
	var cam := get_viewport().get_camera_3d()
	for a in alunos:
		a.atualizar(dt, cam.global_position if cam else Vector3.ZERO)

# ---------- navegação ----------

func _malha_vazia() -> NavigationMesh:
	var n := NavigationMesh.new()
	n.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	n.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	n.cell_size = 0.15
	n.cell_height = 0.1
	n.agent_radius = 0.3
	n.agent_height = 1.8
	n.agent_max_climb = 0.2
	return n

func _navegacao() -> void:
	## Três partes: o prédio principal e o dormitório, medidos pelos colisores, e o campus, uma grade
	## que desvia do que está plantado. Ligações juntam as três nas portas.
	var n := _malha_vazia()
	n.geometry_source_group_name = ColegioDentro.GRUPO
	n.filter_baking_aabb = AABB(Vector3(-29, -1, ColegioFora.PRINCIPAL - 38), Vector3(58, 7.4, 54))
	navigation_mesh = n
	bake_navigation_mesh(false)
	var r := NavigationRegion3D.new()
	salas.dormitorio.add_child(r)
	n = _malha_vazia()
	n.geometry_source_group_name = ColegioDentro.GRUPO_DORM
	n.filter_baking_aabb = AABB(Vector3(-13, -1, -12), Vector3(26, 3, 15))
	r.navigation_mesh = n
	r.bake_navigation_mesh(false)
	r = NavigationRegion3D.new()
	r.navigation_mesh = _grade()
	add_child(r)
	_ligar(Vector3(0, 0, ColegioFora.PRINCIPAL + 12.0), Vector3(0, 0, ColegioFora.PRINCIPAL + 15.5))
	var t := transform.affine_inverse() * salas.dormitorio.global_transform
	_ligar(t * Vector3(0, 0.05, 1.5), t * Vector3(0, 0, 5.0))

func _ligar(a: Vector3, b: Vector3) -> void:
	var l := NavigationLink3D.new()
	l.start_position = a
	l.end_position = b
	add_child(l)

func _grade() -> NavigationMesh:
	var n := _malha_vazia()
	var passo := 3.0
	var v := PackedVector3Array()
	var qual := {}
	var ponta := func(i: int, j: int) -> int:
		var k := Vector2i(i, j)
		if not qual.has(k):
			qual[k] = v.size()
			v.append(Vector3(i * passo, 0.0, 5.0 - j * passo))
		return qual[k]
	var polis: Array[PackedInt32Array] = []
	for j in 37:
		for i in range(-32, 32):
			if fora.vazio((i + 0.5) * passo, 5.0 - (j + 0.5) * passo, passo / 2 + 0.35):
				polis.append(PackedInt32Array([ponta.call(i, j), ponta.call(i, j + 1), ponta.call(i + 1, j + 1), ponta.call(i + 1, j)]))
	n.vertices = v
	for p in polis:
		n.add_polygon(p)
	return n
