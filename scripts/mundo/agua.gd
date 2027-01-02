class_name Agua
extends Node3D
## O que a água da região faz: diz a altura dela em cada ponto, afunda carro, segura o inspetor na beira,
## respinga e mostra o fundo a quem mergulha. Também põe no mundo os píeres, os barcos e o trem.
## A malha da água é do Terreno. Na cidade em grade não existe, e nivel() responde sempre -INF.

const CARRO_BOIA := 2.2      ## segundos até o carro começar a descer
const CARRO_DESCE := 0.75    ## m/s
const RASO_DE_BICHO := 0.45  ## até onde o inspetor entra
const VIGIA := 14.0          ## segundos que ele fica olhando da beira

static var mundo: Agua

var jogo: Jogo
var cid: CidadeNova
var reg: Regiao
var barcos: Array[Barco] = []
var trem: Trem
var pieres: Array = []           ## [ponta na terra, direção, comprimento, altura do piso]
var respingos := 0               ## quantos já houve, para o robô
var _represas: Array = []        ## [polígono, retângulo, nível]
var _rio: Array[Vector3] = []    ## eixo do rio, na altura da água
var _rio_area := Rect2()
var _lago := Transform3D.IDENTITY
var _afundando := {}             ## Carro -> segundos na água
var _seco := {}                  ## inimigo -> último lugar seco
var _vigia := {}                 ## inimigo -> segundos parado na beira
var _gotas: Array[CPUParticles3D] = []
var _rodas: Array = []           ## [malha, idade, tamanho]
var _vozes: Array[AudioStreamPlayer3D] = []
var _vez := 0
var _teto: MeshInstance3D        ## a superfície vista de baixo
var _turvo: Environment
var _fundo := false
var _quadro := 0
var _mar := 0.0
var _ondas := 0.0

static func ligar(j: Jogo) -> void:
	if j.cidade is CidadeNova:
		var a := Agua.new()
		a.jogo = j
		a.cid = j.cidade
		a.reg = a.cid.regiao
		a.name = "agua"
		j.add_child(a)

static func cavar(cidade: CidadeNova) -> void:
	## A represa dos dados tem o fundo chato, com um metro de água. Aqui ela ganha fundo de represa e uma
	## margem mais alta que a água. O meio fica como está, porque é dele que o Terreno tira o nível.
	var r := cidade.regiao
	for p in r.agua:
		var c := Vector2.ZERO
		for q in p:
			c += q / p.size()
		var y := r.altura(c.x, c.y) + 1.0
		for j in r._lin:
			for i in r._col:
				var x := Vector2(i, j) * r._passo - r.origem
				var k := _dentro(p, c, x)
				if k > 1.5:
					continue
				var a := j * r._col + i
				if k < 1.12:
					var meio := smoothstep(6.0, 26.0, x.distance_to(c))
					r._alt[a] = y - 1.0 - 4.2 * smoothstep(1.02, 0.72, k) * meio if k < 1.02 else lerpf(y - 1.0, y + 0.5, (k - 1.02) / 0.10)
				elif cidade.ruas.perto(Vector3(x.x, y, x.y), 14.0).is_empty():
					r._alt[a] = maxf(r._alt[a], y + 0.6 * (1.0 - smoothstep(1.2, 1.4, k)))
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/barcos.json")).subida
	var s0 := Vector2(s.de[0], s.de[1])   # a rampa que leva da estrada até a margem
	var s1 := Vector2(s.ate[0], s.ate[1])
	var y0: float = cidade.ruas.perto(Vector3(s0.x, 0, s0.y), 30.0).em.y - 0.1
	var y1 := r.altura(s1.x, s1.y)
	for j in r._lin:
		for i in r._col:
			var x := Vector2(i, j) * r._passo - r.origem
			var q := Geometry2D.get_closest_point_to_segment(x, s0, s1)
			if q.distance_to(x) < 6.5 and cidade.ruas.perto(Vector3(x.x, 0, x.y), 7.0).is_empty():
				var h := lerpf(y0, y1, s0.distance_to(q) / s0.distance_to(s1))
				var rua := cidade.ruas.perto(Vector3(x.x, 0, x.y), 14.0)
				if not rua.is_empty() and s0.distance_to(q) < 12.0:  # no pé da rampa, a grade de 5 m não vaza no asfalto ao lado
					h = minf(h, rua.em.y - 0.1 + maxf(0.0, rua.longe - 7.0) * 0.3)
				r._alt[j * r._col + i] = h
	for k in cidade.planta.ladrilhos.values():  # planta que ficou no lugar antigo do chão
		if not k.has("coisas"):
			continue
		for i in range(k.coisas[0], k.coisas[0] + k.coisas[1] * 6, 6):
			var x := Vector2(cidade.dados[i + 1], cidade.dados[i + 3])
			if Geometry2D.get_closest_point_to_segment(x, s0, s1).distance_to(x) < 12.0:
				cidade.dados[i + 2] = r.altura(x.x, x.y) - (60.0 if Geometry2D.get_closest_point_to_segment(x, s0, s1).distance_to(x) < 4.5 else 0.0)
				continue
			for p in r.agua:
				if x.distance_to(p[0]) < 260.0:
					var v := _dentro(p, (p[0] + p[p.size() / 2]) / 2.0, x)
					if v < 1.45:
						cidade.dados[i + 2] = r.altura(x.x, x.y) - (60.0 if v < 1.1 else 0.0)

static func _dentro(p: PackedVector2Array, c: Vector2, x: Vector2) -> float:
	## Quantas vezes o polígono teria de crescer, a partir do meio, para chegar em x.
	var d := x - c
	if d.length() < 0.5:
		return 0.0
	for k in p.size():
		var q = Geometry2D.segment_intersects_segment(c, c + d.normalized() * 400.0, p[k], p[(k + 1) % p.size()])
		if q != null:
			return d.length() / q.distance_to(c)
	return 9.0

# ---------- perguntas ----------

static func nivel(p: Vector3) -> float:
	## Altura da água neste lugar, ou -INF se ali não há água. Embaixo da terra também não há.
	return mundo._nivel(p) if mundo else -INF

static func fundura(p: Vector3) -> float:
	var n := nivel(p)
	return 0.0 if n == -INF else n - mundo._chao(p, n)

func _chao(p: Vector3, n: float) -> float:
	var h := reg.altura(p.x, p.z)
	return n - 0.45 if h > n else h  # canal e lago têm fundo próprio, raso

func _nivel(p: Vector3) -> float:
	var h := reg.altura(p.x, p.z)
	if p.y < h - 4.5:
		return -INF
	if h < reg.mar:
		return reg.mar
	var q := Vector2(p.x, p.z)
	for r in _represas:
		if r[1].has_point(q) and h < r[2] and Geometry2D.is_point_in_polygon(q, r[0]):
			return r[2]
	if _rio_area.has_point(q):
		var melhor := 7.5
		var n := -INF
		for e in _rio:
			var d := Vector2(e.x - p.x, e.z - p.z).length()
			if d < melhor and h < e.y:
				melhor = d
				n = e.y
		return n
	if absf(p.x - 146.0) < 14.0 and p.z > 196.0 and p.z < 612.0:
		for e in cid.marcos._canal:
			if absf(e[0].z - p.z) < 2.6 and absf(e[0].x - p.x) < 4.0:
				var n := maxf(e[0].y - Marcos.FUNDO, reg.mar - 0.9) + 0.45
				return n if p.y < n + 0.6 else -INF
	var l := _lago * p
	if absf(l.x) < 16.0 and absf(l.z) < 9.0 and absf(l.y) < 2.0 and (l.x / 14.6) ** 2 + (l.z / 8.6) ** 2 < 1.0:
		return p.y - l.y + 0.12
	return -INF

func segura(p: Vector3, v: Vector3) -> Vector3:
	## No fim do mapa a corrente traz de volta.
	var r := reg.limites().grow(-30.0)
	for e: int in [0, 2]:
		var x: float = p[e]
		var de: float = r.position.x if e == 0 else r.position.y
		var ate: float = r.end.x if e == 0 else r.end.y
		if x < de:
			v[e] = maxf(v[e], minf(4.0, (de - x) * 0.6))
		elif x > ate:
			v[e] = minf(v[e], -minf(4.0, (x - ate) * 0.6))
	return v

# ---------- montagem ----------

func _enter_tree() -> void:
	mundo = self

func _exit_tree() -> void:
	if mundo == self:
		mundo = null
		if _fundo:
			Sons.abafar(false)

func _ready() -> void:
	process_physics_priority = 10  # depois que os carros e os bichos andaram
	for p in reg.agua:
		var c := Vector2.ZERO
		for q in p:
			c += q / p.size()
		var g := PackedVector2Array()
		var area := Rect2(c, Vector2.ZERO)
		for q in p:
			g.append(c + (q - c) * 1.12)
			area = area.expand(g[-1])
		_represas.append([g, area, reg.altura(c.x, c.y) + 1.0])
	var total := reg.rio.get_baked_length()
	var n := int(total / 6.0)
	var y := INF
	for k in n + 1:  # a mesma conta de Terreno._rio
		var p := reg.rio.sample_baked(total * k / n)
		y = maxf(reg.mar, minf(y, reg.altura(p.x, p.z) + 1.1))
		_rio.append(Vector3(p.x, y, p.z))
		_rio_area = Rect2(p.x, p.z, 0, 0) if k == 0 else _rio_area.expand(Vector2(p.x, p.z))
	_rio_area = _rio_area.grow(8.0)
	var l: Array = cid.reservas.lago
	var b := Basis(Vector3.UP, deg_to_rad(l[2]))
	_lago = Transform3D(b, Vector3(l[0], cid.planta.planos.lago, l[1]) + b * Vector3(0, 0, -5.0)).affine_inverse()
	for i in 5:
		_gotas.append(_gota())
	for i in 10:
		var m := MeshInstance3D.new()
		var f := PlaneMesh.new()
		f.size = Vector2.ONE
		m.mesh = f
		m.material_override = _espuma(true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_rodas.append([m, 1.0, 1.0])
	for i in 6:
		var a := AudioStreamPlayer3D.new()
		a.unit_size = 6.0
		a.max_distance = 70.0
		add_child(a)
		_vozes.append(a)
	_teto = MeshInstance3D.new()
	var t := PlaneMesh.new()
	t.size = Vector2(160, 160)
	_teto.mesh = t
	var tm := ShaderMaterial.new()
	tm.shader = load("res://shaders/agua_por_baixo.gdshader")
	tm.set_shader_parameter("onda", Obra.ruido)
	_teto.material_override = tm
	_teto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_teto.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_teto.visible = false
	add_child(_teto)
	_por_barcos()
	add_child(AguaBichos.new())
	trem = Trem.new()
	trem.jogo = jogo
	trem.cid = cid
	add_child(trem)

func _por_barcos() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/barcos.json"))
	Barco.modelos = d.tipos
	for x in d.pieres:
		var p := BarcoPier.new()
		p.montar(self, x)
		add_child(p)
		pieres.append([p.de, p.rumo, p.comp, p.piso])
		cid.lugares.append({"nome": x.nome, "em": p.de, "tipo": "lazer"})
		for b in x.barcos:  # [tipo, metros pelo píer, lado, cor]
			var n := Barco.new()
			n.tipo = b[0]
			n.cor = Color(b[3])
			var larg: float = Barco.modelos[b[0]].W
			var em: Vector3 = p.de + p.rumo * b[1] + p.rumo.cross(Vector3.UP) * b[2] * (BarcoPier.LARGO / 2 + larg / 2 + 0.35)
			n.position = Vector3(em.x, _nivel(em - Vector3(0, 1, 0)), em.z)
			n.rotation.y = atan2(-p.rumo.x, -p.rumo.z)
			add_child(n)
			barcos.append(n)

static func _espuma(roda: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/espuma.gdshader")
	m.set_shader_parameter("ruido", Obra.ruido)
	m.set_shader_parameter("roda", roda)
	return m

func _gota() -> CPUParticles3D:
	var g := CPUParticles3D.new()
	g.emitting = false
	g.one_shot = true
	g.amount = 26
	g.lifetime = 0.75
	g.explosiveness = 0.92
	g.direction = Vector3.UP
	g.spread = 38.0
	g.gravity = Vector3(0, -13, 0)
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	g.emission_sphere_radius = 0.3
	g.scale_amount_min = 0.4
	g.scale_amount_max = 1.3
	g.mesh = gotinha()
	g.visibility_range_end = 90.0
	add_child(g)
	return g

static var _gotinha: QuadMesh
static func gotinha() -> QuadMesh:
	if not _gotinha:
		_gotinha = QuadMesh.new()
		_gotinha.size = Vector2(0.09, 0.09)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_color = Color(0.82, 0.90, 0.92, 0.75)
		var t := GradientTexture2D.new()
		t.gradient = Gradient.new()
		t.gradient.set_color(0, Color.WHITE)
		t.gradient.set_color(1, Color(1, 1, 1, 0))
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 16
		t.height = 16
		m.albedo_texture = t
		_gotinha.material = m
	return _gotinha

# ---------- respingo e som ----------

func som(nome: String, p: Vector3, forte: float, tom := 1.0) -> void:
	if not jogo.sons or not jogo.sons._tocadores.has(nome):
		return
	_vez += 1
	var a := _vozes[_vez % _vozes.size()]
	a.stream = jogo.sons.gravacao(nome)
	a.global_position = p
	a.volume_db = linear_to_db(clampf(forte, 0.01, 1.5))
	a.pitch_scale = tom
	a.play()

func respingo(p: Vector3, forca: float) -> void:
	## forca de 0 a 1: do pé na água rasa ao carro que cai da ponte.
	var n := _nivel(p)
	if n == -INF:
		return
	respingos += 1
	p.y = n
	som("respingo" if forca > 0.3 else "bracada", p, 0.25 + forca * 0.9, lerpf(1.25, 0.65, forca) * randf_range(0.92, 1.08))
	if forca > 0.2:
		var g := _gotas[respingos % _gotas.size()]
		g.global_position = p
		g.initial_velocity_min = 1.0 + forca * 3.0
		g.initial_velocity_max = 2.0 + forca * 6.5
		g.emission_sphere_radius = 0.2 + forca * 0.8
		g.scale_amount_max = 1.3 + forca * 2.5
		g.reset_physics_interpolation()
		g.restart()
	_roda(p, 1.0 + forca * 5.0)

func bracada(p: Vector3, fundo: bool, rapido: bool) -> void:
	if fundo:
		som("bolhas", p, 0.3, randf_range(0.8, 1.1))
	else:
		som("bracada", p, 0.55 if rapido else 0.32, randf_range(0.85, 1.1))
		p.y = _nivel(p)
		if p.y > -INF:
			_roda(p, 2.4 if rapido else 1.7)

func _roda(p: Vector3, tam: float) -> void:
	var r: Array = _rodas.pop_front()
	_rodas.append(r)
	r[0].global_position = p + Vector3(0, 0.04, 0)
	r[1] = 0.0
	r[2] = tam

func olhar_de_baixo(cam: Camera3D, sim: bool) -> void:
	## Turvo e abafado para quem mergulhou.
	if sim:
		var luz := 1.0 - jogo.ceu.noite * 0.88
		if not _turvo:
			_turvo = jogo.ceu._env.duplicate()
			_turvo.fog_density = 0.085
			_turvo.fog_sky_affect = 1.0
		var cor := Color(0.07, 0.25, 0.28) if absf(_nivel(cam.global_position) - reg.mar) < 1.0 else Color(0.10, 0.20, 0.15)
		_turvo.fog_light_color = cor * luz
		_turvo.ambient_light_color = Color(0.45, 0.80, 0.82)
		_turvo.ambient_light_energy = 0.15 + 0.6 * luz
		_teto.global_position = Vector3(cam.global_position.x, _nivel(cam.global_position) - 0.02, cam.global_position.z)
		_teto.material_override.set_shader_parameter("cor", Color(0.32, 0.62, 0.62) * luz)
	if sim == _fundo:
		return
	_fundo = sim
	cam.environment = _turvo if sim else null
	_teto.visible = sim
	Sons.abafar(sim)

# ---------- a cada passo ----------

func _physics_process(dt: float) -> void:
	_quadro += 1
	for r in _rodas:
		if r[1] < 1.0:
			r[1] += dt / 1.3
			var m: MeshInstance3D = r[0]
			m.visible = r[1] < 1.0
			var e: float = r[2] * (0.35 + 0.65 * sqrt(minf(1.0, r[1])))
			m.scale = Vector3(e, 1, e)
			m.set_instance_shader_parameter("some", minf(1.0, r[1]))
	if _quadro % 6 == 0:
		for c: Carro in get_tree().get_nodes_in_group("carros"):
			_ver_carro(c)
	for c in _afundando.keys():
		if is_instance_valid(c):
			_afundar(c, dt)
		else:
			_afundando.erase(c)
	if Partida.cena == "":
		for i: Node3D in get_tree().get_nodes_in_group("inimigos"):
			if i is Inspetor:
				_na_beira(i, dt)
	_som_do_mar(dt)

func _ver_carro(c: Carro) -> void:
	if c.remoto:  # quem afunda é o de verdade, no outro computador
		return
	var n := _nivel(c.global_position)
	if n - c.global_position.y < 0.6 or c.capotado and c.tombo.ocupado() or fundura(c.global_position) < 1.0:
		return
	jogo.transito.largar(c)
	c.remove_from_group("carros")  # ninguém mais entra nele, e o trânsito esquece
	c.set_physics_process(false)
	c.ligado = false
	c.set_meta("afundou", true)
	_afundando[c] = 0.0
	respingo(c.global_position, 1.0)

func _afundar(c: Carro, dt: float) -> void:
	## Boia um pouco, embica e desce. Quando o teto some, quem está dentro sai sozinho.
	var t: float = _afundando[c] + dt
	_afundando[c] = t
	var p := c.global_position
	var n := _nivel(p)
	var fundo := _chao(p, n) + 0.1
	if n == -INF or t > 200.0 or t > 40.0 and Transito.longe_de(p, jogo.transito.olhos()) > 90.0:
		if c.quem_esta().is_empty():
			_afundando.erase(c)
			c.queue_free()
			return
	var v := c.plano() * exp(-dt * 1.6)
	c._mudar_plano(v)
	if t < 0.05 + dt:
		_seguro_no_carro(c)
	var y := p.y
	if t < CARRO_BOIA:
		y = lerpf(y, n - c.dados.teto * 0.5 + sin(t * 3.0) * 0.08, 1.0 - exp(-dt * 3.0))
	else:
		y = maxf(fundo, y - CARRO_DESCE * minf(1.0, (t - CARRO_BOIA) * 0.6) * dt)
	c.global_position = Vector3(p.x + v.x * dt, maxf(y, fundo) if t > 0.6 else y, p.z + v.z * dt)
	var deita := 0.0 if y <= fundo + 0.1 else -0.38 * smoothstep(0.4, CARRO_BOIA + 1.0, t)
	c.rotation.x = lerp_angle(c.rotation.x, deita, 1.0 - exp(-dt * 1.2))
	c.rotation.z = lerp_angle(c.rotation.z, sin(t * 1.1) * 0.05 if y > fundo + 0.1 else 0.06, 1.0 - exp(-dt * 1.2))
	if t > 4.0:
		c.acender(false)
	if y + c.dados.teto < n - 0.05:
		for q in c.quem_esta():
			q.sair()
			q.global_position.y = maxf(q.global_position.y, y + 0.6)
	if y > fundo + 0.05 and _quadro % 24 == 0:
		_roda(Vector3(p.x, n, p.z) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), randf_range(1.2, 3.0))
		som("bolhas", p, 0.4, randf_range(0.5, 0.8))

func _seguro_no_carro(c: Carro) -> void:
	for q in c.quem_esta():
		if q in Partida.jogadores and jogo.tela:
			jogo.tela.falar("O carro está afundando. Aperte {usar} e nade.", 4.0)

func afundou(c: Carro) -> bool:
	return _afundando.has(c)

# ---------- o inspetor não nada ----------

func _na_beira(i: Inspetor, dt: float) -> void:
	## Ele para onde a água começa, fica de olho em quem nada e, depois de um tempo, desiste.
	if i.estado == Inspetor.Estado.DORMINDO:
		_soltar_vigia(i)
		return
	var p := i.global_position
	var n := _nivel(p)
	if n - p.y < RASO_DE_BICHO:
		_seco[i] = p
	elif _seco.has(i) and _seco[i].distance_to(p) < 6.0:
		i.global_position = Vector3(_seco[i].x, maxf(p.y, _seco[i].y), _seco[i].z)
		i.velocity = Vector3.ZERO
		if not _vigia.has(i) and i._tonto <= 0.0 and not i.perdido():
			_vigia[i] = 0.0
			i.set_physics_process(false)
	else:  # nasceu ou foi jogado no fundo: volta para a terra
		var r := cid.calcada(p)
		i.global_position = r
		i.reset_physics_interpolation()
	if not _vigia.has(i):
		return
	_vigia[i] += dt
	var olha: Personagem = null
	var longe := 45.0
	for q: Personagem in get_tree().get_nodes_in_group("personagens"):
		var d := q.global_position.distance_to(i.global_position)
		if q.vida > 0.0 and d < longe:
			longe = d
			olha = q
	var na_agua: bool = olha != null and (olha.nadando or olha.carro is Barco)
	if i._tonto > 0.0 or i.perdido() or not na_agua or _vigia[i] > VIGIA:
		_soltar_vigia(i)
		if not na_agua or i._tonto > 0.0:
			return
		var volta := cid.calcada(i.global_position)  # cansou de esperar
		i.presa = null
		i.estado = Inspetor.Estado.INVESTIGA
		i._nav.target_position = volta
		return
	var d := olha.global_position - i.global_position
	i.efeitos.passar(dt)
	i.rotation.y = lerp_angle(i.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 5.0))
	i._anim.acao = ""
	i._anim.perseguindo = longe < 6.0
	i._mover(Vector3.ZERO, 0.0, dt)

func vigiando(i: Inspetor) -> bool:
	return _vigia.has(i)

func _soltar_vigia(i: Inspetor) -> void:
	if _vigia.has(i):
		_vigia.erase(i)
		i.set_physics_process(true)

# ---------- som ----------

func _som_do_mar(dt: float) -> void:
	if not jogo.sons:
		return
	if _quadro % 30 == 1:
		var o := get_viewport().get_camera_3d().global_position
		var tem := 0.0
		for k in 8:
			for d: float in [12.0, 35.0]:
				if reg.altura(o.x + cos(k * PI / 4) * d, o.z + sin(k * PI / 4) * d) < reg.mar:
					tem += {12.0: 0.03, 35.0: 0.01}[d]
		_mar = clampf(tem, 0.0, 0.2)  # só na beira, e baixo
		_ondas = ONDAS * ondas_em(o) * (1.0 - jogo.ceu.terror * 0.7)
		if jogo.interiores.dentro(jogo.jogador.global_position):
			_ondas *= 0.15
		elif jogo.jogador.carro:
			_ondas *= 0.5
		BarcoPier.acender(get_tree(), jogo.ceu.noite > 0.4)
	var agora := db_to_linear(jogo.sons._tocadores.mar.volume_db)
	jogo.sons.volume("mar", move_toward(agora, _mar, dt * 0.3))
	agora = db_to_linear(jogo.sons._tocadores.ondas.volume_db)
	jogo.sons.volume("ondas", move_toward(agora, _ondas, dt * 0.15))

const ONDAS := 0.35       ## o mais alto que a onda fica, com o pé na água
const ONDAS_ATE := 45.0   ## daqui em diante não se ouve nada

func ondas_em(o: Vector3) -> float:
	## Quanto se ouve da praia em o, de 0 a 1: só com água do mar e areia, as duas, ali perto. Nada de onda
	## na cidade, no rio, no cais de pedra nem do alto do avião.
	var agua := INF
	var areia := INF
	for d: float in [0.0, 6.0, 12.0, 20.0, 30.0, 42.0]:
		if d >= agua and d >= areia:
			break
		for k in (1 if d == 0.0 else 12):
			var x := o.x + cos(k * PI / 6) * d
			var z := o.z + sin(k * PI / 6) * d
			if d < agua and reg.altura(x, z) < reg.mar:
				agua = d
			if d < areia and cid.terreno.cobre(x, z).b > 0.5:
				areia = d
	if agua == INF or areia == INF:
		return 0.0
	var longe := Vector2(maxf(agua, areia), maxf(0.0, o.y - reg.mar - 4.0)).length()
	return pow(clampf(1.0 - (longe - 6.0) / (ONDAS_ATE - 6.0), 0.0, 1.0), 1.5)
