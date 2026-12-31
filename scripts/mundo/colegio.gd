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
	_no_mapa()
	Partida.energia_mudou.connect(_energia)
	Partida.missao_comecou.connect(func(_id): _abrir_para_a_historia())
	Partida.cena_comecou.connect(func(_id): _abrir_para_a_historia())

func _no_mapa() -> void:
	## O campus no radar e no mapa: caminhos, praça, prédios e quadra.
	var c := get_parent() as Cidade
	if not c:
		return
	var o := Vector2(position.x, position.z)
	var caminho := Color(0.66, 0.62, 0.54)
	var predio := Color(0.55, 0.30, 0.23)
	for r in [
		[terreno.position - o, terreno.size, Color(0.45, 0.58, 0.32)],
		[Vector2(-3.2, -58), Vector2(6.4, 66), caminho], [Vector2(-46, -34.7), Vector2(94, 3.2), caminho], [Vector2(-13, -44), Vector2(26, 22), caminho],
		[Vector2(-27, ColegioFora.PRINCIPAL - 13), Vector2(54, 13), predio], [Vector2(-14, ColegioFora.PRINCIPAL - 36), Vector2(28, 23), predio],
		[Vector2(-68, -66), Vector2(23, 12), predio], [Vector2(50, -64), Vector2(23, 12), predio], [Vector2(-84, -30), Vector2(24, 24), Color(0.52, 0.56, 0.58)],
		[Vector2(53, -17), Vector2(30, 18), Color(0.30, 0.52, 0.56)],
	]:
		c.plantas.append([Rect2(o + r[0], r[1]), r[2]])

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
	n.agent_radius = 0.45  # folga: o inspetor corta caminho nas quinas
	n.agent_height = 1.8
	n.agent_max_climb = 0.2
	return n

func _navegacao() -> void:
	## Três partes: o prédio principal e o dormitório, medidos pelos colisores, e o campus, uma grade
	## que desvia do que está plantado. As três se encostam na frente das portas.
	var n := _malha_vazia()
	n.geometry_source_group_name = ColegioDentro.GRUPO
	n.filter_baking_aabb = AABB(Vector3(-29, -1, ColegioFora.PRINCIPAL - 38), Vector3(58, 7.4, 54))
	navigation_mesh = n
	bake_navigation_mesh(false)
	var r := NavigationRegion3D.new()
	add_child(r)
	n = _malha_vazia()
	n.geometry_source_group_name = ColegioDentro.GRUPO_DORM
	n.filter_baking_aabb = AABB(Vector3(-72, -1, -74), Vector3(32, 3, 24))
	r.navigation_mesh = n
	r.bake_navigation_mesh(false)
	r = NavigationRegion3D.new()
	r.navigation_mesh = _grade()
	add_child(r)
	NavigationServer3D.map_set_edge_connection_margin(get_world_3d().navigation_map, 0.6)  # a grade é quadrada, e o resto, não

func _grade() -> NavigationMesh:
	var n := _malha_vazia()
	var passo := 2.0
	var x0 := -96.0
	var z0 := 5.0
	var colunas := 96
	var fileiras := 55
	var cheia := PackedByteArray()
	cheia.resize(colunas * fileiras)
	for c in fora.cheio:  # cada coisa marca as casas em que encosta
		var lugar: Transform3D = c[0].affine_inverse()
		var folga: float = passo / 2 + 0.3
		var raio: float = c[1].length() + folga * 1.5
		for j in range(maxi(0, int((z0 - lugar.origin.z - raio) / passo)), mini(fileiras, int((z0 - lugar.origin.z + raio) / passo) + 1)):
			for i in range(maxi(0, int((lugar.origin.x - raio - x0) / passo)), mini(colunas, int((lugar.origin.x + raio - x0) / passo) + 1)):
				var q: Vector3 = c[0] * Vector3(x0 + (i + 0.5) * passo, 0, z0 - (j + 0.5) * passo)
				if absf(q.x) < c[1].x + folga and absf(q.z) < c[1].y + folga:
					cheia[j * colunas + i] = 1
	var v := PackedVector3Array()
	for j in fileiras + 1:
		for i in colunas + 1:
			v.append(Vector3(x0 + i * passo, 0.15, z0 - j * passo))
	n.vertices = v
	for j in fileiras:
		for i in colunas:
			if cheia[j * colunas + i] == 0:
				var a := j * (colunas + 1) + i
				n.add_polygon(PackedInt32Array([a, a + colunas + 1, a + colunas + 2, a + 1]))
	return n
