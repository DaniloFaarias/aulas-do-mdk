extends LugarDoTerror
## Seca Bem Desidratados: recepção com o relógio de ponto, a sala das máquinas e a secagem, onde o ventilador
## do fundo sopra. De dia é uma fábrica vazia que cheira a cebola. Na noite da fábrica ela tem gente pendurada
## em cabide, com crachá, e a plateia sentada no meio.

const X := -4.9              ## parede entre as salas da frente e a secagem
const Z := 1.9               ## parede entre a recepção e a sala das máquinas
const BAIXO := 3.2           ## forro das duas salas pequenas
const COBRE := 3.6           ## até quantos metros atrás de alguma coisa o vento não pega
const FILEIRAS := [6.4, 8.0, 9.6]

var cebolas := {}            ## número -> nó da cebola, enquanto ninguém comeu
var _noite := Node3D.new()   ## o que só existe durante a missão
var _sangue := Node3D.new()
var _pendurados: Array = []  ## [nó, peito, respira]
var _plateia: Array = []     ## [braços, antebraços, cabeça, compasso]
var _pas: Node3D
var _giro := 1.2
var _sopra := 0.0
var _bate := 0.0
var _po: CPUParticles3D

func montar() -> void:
	caixa_nav = AABB(Vector3(-w, -0.4, -d), Vector3(w * 2, 2.8, d * 2))
	add_child(_noite)
	add_child(_sangue)
	_sangue.add_to_group("sangue")
	_sangue.visible = Ajustes.sangue
	_noite.visible = false
	passos.append_array([_recepcao, _maquinas, _secagem, _ventilador, _coisas, _cebolas, _torneiras, _luz])
	for k in 20:
		passos.append(_pendurar.bind(k))
	for k in 21:
		passos.append(_sentar.bind(k))
	passos.append_array([_sujar, assar])

func _velha(o: ObraLugar) -> Dictionary:
	var m := parede_velha(o, Color(0.60, 0.62, 0.56), Color(0.50, 0.56, 0.52))
	m.piso = o.foto("cimento", 2.2, Color(0.52, 0.51, 0.48), 0.7)
	return m

func _recepcao() -> void:
	var o := obra(0)
	comodo(o, -w, X - 0.1, Z + 0.1, d, 0.0, BAIXO, _velha(o), {"s": da_frente(-INF, X), "l": [[6.0, 1.8, 0.0, 2.4]]})
	var ferro := o.foto("ferrugem", 1.1, Color(0.46, 0.48, 0.44))
	frente(o, 0, Color(0.30, 0.34, 0.32), ferro)
	batente(o, Vector3(X, 0, 6.0), PI / 2, 1.8, 2.4, ferro, DIVISA + 0.04)
	letra("SECA BEM\nDESIDRATADOS", Vector3(-10.0, 2.55, Z + 0.13), 0.3, 0.0, Color(0.86, 0.80, 0.62), 0)
	var placa := letra("SECA BEM", Vector3(5.6, 5.5, float(dados.d) / 2 + 0.06), 1.5, 0.0, Color(0.80, 0.68, 0.38), -1, 10)  # a da fachada
	placa.visibility_range_end = 130.0
	letra("VOCÊ NÃO SUA.\nVOCÊ COLABORA.", Vector3(-w + 0.03, 1.9, 7.6), 0.2, PI / 2, Color(0.60, 0.20, 0.15), 0)
	letra("REGRA 9\nÉ PROIBIDO BEBER\nDEPOIS DAS 22H", Vector3(X - 0.13, 1.95, 3.4), 0.17, -PI / 2, Color(0.72, 0.68, 0.58), 0)
	letra("AVISO DO RH: cebola não é bebida.\nPare de perguntar.", Vector3(X - 0.13, 1.25, 3.4), 0.085, -PI / 2, Color(0.66, 0.62, 0.50), 0)
	o.camada = 16
	o.balcao(Vector3(-12.2, 0, 4.0), 2.6, o.foto("tabua_velha", 1.3, Color(0.44, 0.38, 0.32)), ferro, 0.0)
	# relógio de ponto e os cartões
	o.caixa(Vector3(0.42, 0.5, 0.2), Vector3(-7.4, 1.45, Z + 0.2), ferro, false)
	letra("67:67", Vector3(-7.4, 1.55, Z + 0.31), 0.13, 0.0, Color(0.90, 0.30, 0.20), 0)
	for a in 5:
		for k in 8:
			o.caixa(Vector3(0.07, 0.12, 0.01), Vector3(-6.9 + k * 0.12, 1.0 + a * 0.19, Z + 0.13), o.cor(Color(0.66, 0.60, 0.44).darkened(acaso.randf() * 0.3)), false)
	for k in 3:
		o.peca("plastic_monobloc_chair_01", Vector3(-w + 0.5, 0, 8.4 + k * 0.7 - 0.6), PI / 2, 1.0, true)
	entulho(o, -w + 0.4, X - 0.5, Z + 0.5, d - 0.4, 0.0, 22)
	o.terminar(self, 55.0)

func _maquinas() -> void:
	var o := obra(1)
	comodo(o, -w, X - 0.1, -d, Z - 0.1, 0.0, BAIXO, _velha(o), {"l": [[-6.0, 1.8, 0.0, 2.4]]})
	var ferro := o.foto("ferrugem", 1.1, Color(0.46, 0.48, 0.44))
	batente(o, Vector3(X, 0, -6.0), PI / 2, 1.8, 2.4, ferro, DIVISA + 0.04)
	# o painel do secador
	o.caixa(Vector3(2.0, 1.7, 0.3), Vector3(-12.6, 1.15, -d + 0.2), o.cor(Color(0.30, 0.36, 0.34), 0.5), false)
	o.colisor(Vector3(2.0, 2.0, 0.4), Vector3(-12.6, 1.0, -d + 0.2))
	for k in 10:
		o.caixa(Vector3(0.1, 0.1, 0.04), Vector3(-13.35 + (k % 5) * 0.37, 1.6 - (k / 5) * 0.35, -d + 0.37), ObraLugar.brilho([Color(0.9, 0.25, 0.15), Color(0.95, 0.70, 0.2), Color(0.3, 0.7, 0.35)][k % 3]), false)
	o.tubo(Vector3(-12.6, 0.75, -d + 0.36), Vector3(-12.6, 1.0, -d + 0.58), 0.035, o.cor(Color(0.75, 0.12, 0.08), 0.4), 8)
	letra("SECADOR\nLIGA        DESLIGA", Vector3(-12.6, 2.2, -d + 0.03), 0.16, 0.0, Color(0.80, 0.74, 0.56), 1)
	# os dutos que vão para a secagem
	for k in 3:
		o.tubo(Vector3(-w + 0.3, 2.3 + k * 0.32, -2.6 - k * 0.5), Vector3(X - 0.1, 2.3 + k * 0.32, -2.6 - k * 0.5), 0.14, ferro, 10)
	for q in [[-13.6, -2.2, 0.3], [-12.8, -2.6, 1.1], [-13.5, -3.2, 2.0]]:
		o.peca("barrel_03", Vector3(q[0], 0, q[1]), q[2], 1.0, true)
	o.camada = 16
	o.peca("metal_tool_chest", Vector3(-8.0, 0, -d + 0.5), 0.0, 1.0, true)
	o.peca("drawer_cabinet", Vector3(-w + 0.4, 0, -6.0), PI / 2, 1.0, true)
	sessenta_e_sete(o, Vector3(-9.6, 1.7, Z - 0.1), Vector3.FORWARD, 1.4, 1)
	pichar("ELE ENTREGA\nTODA QUINTA", Vector3(-w + 0.02, 1.8, -0.6), PI / 2, 0.24, 1, Color(0.16, 0.15, 0.14))
	entulho(o, -w + 0.4, X - 0.5, -d + 0.8, Z - 0.5, 0.0, 26)
	o.terminar(self, 55.0)

func _secagem() -> void:
	var o := obra(2)
	comodo(o, X + 0.1, w, -d, d, 0.0, alto, _velha(o), {"o": [[6.0, 1.8, 0.0, 2.4], [-6.0, 1.8, 0.0, 2.4]]})
	var ferro := o.foto("ferrugem", 1.1, Color(0.42, 0.40, 0.36))
	for z: float in [8.4, 4.4, -4.0, -8.4]:  # os trilhos em que tudo fica pendurado
		o.tubo(Vector3(X + 0.3, 3.35, z), Vector3(w - 1.0, 3.35, z), 0.05, ferro, 7)
		for k in 5:
			var x := X + 1.2 + k * 4.3
			o.tubo(Vector3(x, 3.35, z), Vector3(x, alto, z), 0.022, ferro, 5)
	for k in 4:  # vigas
		o.caixa(Vector3(0.28, 0.34, d * 2), Vector3(X + 2.6 + k * 5.0, alto - 0.17, 0), ferro, false)
	for q in [[0.9, 6.2], [3.1, -5.9], [12.4, 5.9], [12.4, -5.9]]:  # colunas
		o.caixa(Vector3(0.75, alto, 1.05), Vector3(q[0], alto / 2, q[1]), o.foto("cimento", 1.8, Color(0.46, 0.45, 0.42)), true)
	o.caixa(Vector3(1.1, 0.02, d * 1.9), Vector3(5.0, 0.008, 0), o.cor(Color(0.16, 0.16, 0.15), 0.5), false)  # a canaleta
	sessenta_e_sete(o, Vector3(X + 0.1, 2.6, 0), Vector3.RIGHT, 2.6, 2)
	letra("SETOR DE SECAGEM\nSILÊNCIO: GENTE TRABALHANDO", Vector3(4.8, 4.4, -d + 0.04), 0.34, 0.0, Color(0.62, 0.58, 0.46), 2)
	entulho(o, X + 0.5, w - 0.5, -d + 0.5, d - 0.5, 0.0, 60)
	o.terminar(self, 70.0)
	poeira(Vector3(5, 1.8, 0), Vector3(18, 3.2, 18))

func _ventilador() -> void:
	var o := obra(2)
	var c := Vector3(w - 0.35, 2.9, 0.0)
	var lata := o.foto("ferrugem", 1.4, Color(0.38, 0.42, 0.40))
	o.caixa(Vector3(0.5, 5.0, 5.0), c + Vector3(0.28, 0, 0), lata, false)
	o.colisor(Vector3(1.0, 5.4, 5.2), c + Vector3(0.1, -0.2, 0))
	o.terminar(self, 70.0)
	var aro := Enfeite.peca(self, Enfeite.roda(1.95, 2.2), Enfeite.cor(Color(0.26, 0.28, 0.27), false), c, Vector3(0, 0, PI / 2))
	aro.layers = 1 << 14
	_pas = Node3D.new()
	_pas.position = c - Vector3(0.05, 0, 0)
	add_child(_pas)
	for k in 5:
		var pa := Node3D.new()
		pa.rotation.x = TAU * k / 5
		_pas.add_child(pa)
		Enfeite.peca(pa, Enfeite.caixa(Vector3(0.05, 1.75, 0.55)), Enfeite.cor(Color(0.20, 0.21, 0.20), false), Vector3(0, 1.02, 0), Vector3(0, 0.45, 0))
	for k in 5:  # grade
		Enfeite.peca(self, Enfeite.caixa(Vector3(0.03, 4.2, 0.03)), Enfeite.cor(Color(0.14, 0.14, 0.14), false), c + Vector3(-0.28, 0, -1.6 + k * 0.8))
	_po = CPUParticles3D.new()
	_po.position = c + Vector3(-0.6, -0.9, 0)
	_po.emitting = false
	_po.amount = 90
	_po.lifetime = 1.5
	_po.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_po.emission_box_extents = Vector3(0.2, 1.9, 9.0)
	_po.direction = Vector3.LEFT
	_po.spread = 5.0
	_po.gravity = Vector3.ZERO
	_po.initial_velocity_min = 11.0
	_po.initial_velocity_max = 15.0
	var risco := BoxMesh.new()
	risco.size = Vector3(0.5, 0.012, 0.012)
	risco.material = Enfeite.cor(Color(0.75, 0.70, 0.58, 0.55))
	_po.mesh = risco
	add_child(_po)

func _coisas() -> void:
	## Caixotes empilhados: é atrás deles que se escapa da rajada.
	var o := obra(2)
	o.camada = 1
	for q in [[0.2, 2.5], [-0.5, -1.7], [3.4, -2.9], [-2.2, 8.9], [10.9, 8.9]]:
		for k in 4:
			for s: float in [-0.59, 0.59]:
				o.peca("wooden_crate_02", Vector3(q[0] + 0.03 * (k % 2), k * 0.435 + 0.01, q[1] + s), 0.05 * s * (k % 3), 1.0)
		o.colisor(Vector3(0.6, 1.8, 2.3), Vector3(q[0], 0.9, q[1]))
	o.peca("hand_truck", Vector3(-3.6, 0, 1.2), 0.9, 1.0)
	letra("CEBOLA\nDO SEU\nOSVALDO", Vector3(0.2 - 0.29, 0.9, 2.5), 0.16, -PI / 2, Color(0.20, 0.12, 0.08), 2)
	o.terminar(self, 55.0)

func _cebolas() -> void:
	## Cada uma só serve uma vez, para quem comer primeiro; o alívio é de todos.
	var onde := [[-7.0, 9.2, 0], [-1.0, 3.9, 2], [-2.6, -3.4, 2], [2.0, -8.9, 2], [12.9, 8.2, 2], [-9.4, -0.6, 1], [4.1, -1.3, 2], [1.2, 8.9, 2]]
	for i in onde.size():
		var q: Array = onde[i]
		var n := Node3D.new()
		n.position = Vector3(q[0], 0, q[1])
		add_child(n)
		var o := obra(q[2])
		o.camada = 0
		o.peca("plastic_crate_02", Vector3.ZERO, 0.3 * i, 1.0)
		for k in 5:
			o.peca("yellow_onion", Vector3(cos(k * 1.3) * 0.11, 0.2 + 0.05 * (k % 2), sin(k * 1.3) * 0.09), k * 1.1, 1.5)
		o.terminar(n, 40.0)
		var brilho := OmniLight3D.new()  # no breu, a cebola se acha
		brilho.light_color = Color(1.0, 0.82, 0.45)
		brilho.light_energy = 0.5
		brilho.omni_range = 2.2
		brilho.position.y = 0.9
		n.add_child(brilho)
		cebolas[i] = n
		var p := ponto(Vector3(q[0], 0.5, q[1]), 1.8, func(_x): return "comer uma cebola" if Partida.sede >= 0.0 and cebolas.has(i) else "", func(_x): Partida.fato("cebola", i))
		p.name = "cebola_%d" % i

func comeram(i: int) -> void:
	if cebolas.has(i):
		som("ploft", 0.35, 1.3, cebolas[i].global_position)
		cebolas[i].queue_free()
		cebolas.erase(i)

func _torneiras() -> void:
	var o := obra(0)
	o.caixa(Vector3(0.5, 1.0, 0.45), Vector3(-w + 0.3, 0.5, 5.6), o.cor(Color(0.72, 0.74, 0.74), 0.4), true)
	o.caixa(Vector3(0.3, 0.06, 0.2), Vector3(-w + 0.32, 1.04, 5.6), o.cor(Color(0.35, 0.55, 0.65), 0.2), false)
	o.terminar(self, 45.0)
	var q := obra(1)
	q.caixa(Vector3(0.9, 0.16, 0.5), Vector3(-6.3, 0.85, -d + 0.28), q.foto("azulejo_branco", 0.8, Color(0.75, 0.78, 0.76)), true)
	q.tubo(Vector3(-6.3, 1.3, -d + 0.05), Vector3(-6.3, 1.3, -d + 0.3), 0.025, q.cor(Color(0.72, 0.62, 0.30), 0.3), 6)
	q.terminar(self, 45.0)
	var g := obra(2)
	g.torno([[0.0, 0.0], [0.17, 0.0], [0.17, 0.42], [0.06, 0.5], [0.0, 0.5]], Vector3(-4.3, 0.9, 0.0), g.cor(Color(0.35, 0.62, 0.78), 0.15), 14)
	g.caixa(Vector3(0.5, 0.9, 0.5), Vector3(-4.3, 0.45, 0.0), g.cor(Color(0.78, 0.78, 0.74)), true)
	g.terminar(self, 45.0)
	for p: Vector3 in [Vector3(-w + 0.7, 0.9, 5.6), Vector3(-6.3, 0.9, -d + 0.7), Vector3(-3.9, 0.9, 0.0)]:
		ponto(p, 1.7, "beber água", _beber)

func _beber(quem: Node3D) -> void:
	if Partida.regra == "":
		avisar(quem, "Seco. Aqui secam até o encanamento.")
		return
	Partida.fato("beber")

# ---------- quem está lá de noite ----------

func _pendurar(k: int) -> void:
	## Gente em cabide, como roupa, com crachá. Alguns ainda respiram.
	var vagas := [[-2.9, 8.4], [-1.1, 8.4], [2.8, 8.4], [4.8, 8.4], [7.4, 8.4], [9.3, 8.4], [2.4, 4.4], [4.3, 4.4], [-3.0, -4.0], [-1.0, -4.0], [5.2, -4.4], [1.4, -4.0], [-2.8, -8.4], [-0.6, -8.4], [3.6, -8.4], [5.7, -8.4], [7.7, -8.4], [9.8, -8.4], [11.6, 8.4], [11.8, -8.4]]
	var v := GenteVisual.sortear(900 + k % 6, {"idade": "adulto"})
	v.pele = (v.pele as Color).lerp(Color(0.52, 0.42, 0.32), 0.72)
	v.cima_cor = Color(0.58, 0.58, 0.52)
	v.cima_cor2 = Color(0.50, 0.50, 0.45)
	v.estampa = "liso"
	v.leva = []
	v.chapeu = ""
	var n := Node3D.new()
	_noite.add_child(n)
	n.position = Vector3(vagas[k][0], 3.35, vagas[k][1])
	n.rotation.y = -PI / 2 + acaso.randf_range(-0.5, 0.5)
	var m := GenteVisual.montar(v)
	n.add_child(m)
	m.position.y = -2.72
	var a := Animador.new(m)
	a.atualizar(0.0, 0.0)
	var cab := m.find_child("cabeca", true, false) as Node3D
	cab.rotation = Vector3(0.55, acaso.randf_range(-0.3, 0.3), acaso.randf_range(-0.25, 0.25))
	var ferro := Enfeite.cor(Color(0.20, 0.20, 0.20), false)
	for s: float in [-1.0, 1.0]:  # o cabide passa por dentro da camisa
		(m.find_child("braco_" + ("L" if s > 0.0 else "R"), true, false) as Node3D).rotation = Vector3(0.05, 0, s * 0.10)
		Enfeite.peca(n, Enfeite.caixa(Vector3(0.42, 0.035, 0.035)), ferro, Vector3(s * 0.19, -1.13, -0.16), Vector3(0, 0, -s * 0.32))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.03, 1.1, 0.03)), ferro, Vector3(0, -0.53, -0.16))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.13, 0.17, 0.012)), Enfeite.cor(Color(0.88, 0.88, 0.82), false), Vector3(0.09, -1.52, 0.235))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.09, 0.03, 0.014)), Enfeite.cor(Color(0.62, 0.16, 0.12), false), Vector3(0.09, -1.47, 0.237))
	_pendurados.append([n, m.find_child("corpo", true, false), k % 3 == 1])

func _sentar(k: int) -> void:
	## A plateia: cinza, sem rosto, de frente para o palco. No meio da primeira fila, alguém do tamanho do Enzo.
	var f := k / 7
	var z := (k % 7 - 3) * 1.45
	var p := Vector3(FILEIRAS[f], 0, z)
	var o := obra(2)
	o.camada = 1
	o.peca("plastic_monobloc_chair_01", p + Vector3(0.05, 0, 0), -PI / 2, 1.0)
	o.terminar(_noite, 50.0)
	var m: Node3D
	if k == 3:
		m = (load("res://assets/bonecos/enzo.glb") as PackedScene).instantiate()
	else:
		var v := GenteVisual.sortear(700 + k % 5, {"idade": "adulto"})
		v.pele = Color(0.48, 0.48, 0.47)
		v.cabelo = "preto"
		v.cima_cor = Color(0.24, 0.25, 0.27).lightened(0.06 * (k % 3))
		v.cima_cor2 = v.cima_cor
		v.baixo_cor = Color(0.16, 0.16, 0.18)
		v.pe_cor = Color(0.10, 0.10, 0.10)
		v.estampa = "liso"
		v.leva = []
		v.chapeu = ""
		m = GenteVisual.montar(v)
	_noite.add_child(m)
	m.position = p + Vector3(0, -0.06, 0)
	m.rotation.y = -PI / 2
	SemRosto.por(m, "")
	var a := Animador.new(m)
	a.atualizar(0.0, 0.0, Animador.SENTADO)
	var j := []
	for nome in ["braco_L", "braco_R", "antebraco_L", "antebraco_R", "cabeca"]:
		j.append(m.find_child(nome, true, false))
	_plateia.append([j, acaso.randf_range(0.30, 0.40), acaso.randf()])
	if k % 7 == 3:
		var c := StaticBody3D.new()
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = Vector3(0.7, 1.2, 9.6)
		s.position = Vector3(p.x, 0.6, 0)
		c.add_child(s)
		c.add_to_group("plateia")
		add_child(c)

func _sujar() -> void:
	## Separado do resto para a opção "menos sangue" apagar.
	var o := obra(2)
	for q in [[2.8, 8.2], [4.3, 4.6], [-1.0, -4.2], [5.7, -8.2], [9.3, 8.3], [3.2, 0.3]]:
		mancha(o, Vector3(q[0], 0.012, q[1]), acaso.randf_range(0.3, 0.6))
	o.terminar(_sangue, 40.0)
	_passou_a_noite()

func _luz() -> void:
	var o := obra(0)
	lampada(o, 0, Vector3(-9.6, BAIXO, 6.0), 0.9, 7.5, "tubo", true, Color(0.90, 1.0, 0.86))
	o.terminar(self, 50.0)
	o = obra(1)
	lampada(o, 1, Vector3(-10.0, BAIXO, -5.0), 0.8, 7.5, "bulbo", true, Color(1.0, 0.72, 0.42))
	o.terminar(self, 50.0)
	o = obra(2)
	lampada(o, 2, Vector3(3.2, alto, 0.0), 1.5, 8.5, "globo", false, Color(1.0, 0.90, 0.66))
	lampada(o, 2, Vector3(-1.5, alto - 1.2, 7.0), 0.7, 7.0, "bulbo", true, Color(0.86, 1.0, 0.78))
	lampada(o, 2, Vector3(0.5, alto - 1.2, -7.0), 0.7, 7.0, "bulbo", true, Color(0.86, 1.0, 0.78))
	lampada(o, 2, Vector3(11.0, alto - 1.0, 0.0), 0.6, 8.0, "", false, Color(0.70, 0.85, 1.0))
	o.terminar(self, 60.0)

# ---------- o que a história manda fazer ----------

func calada() -> bool:
	## Depois da verdade, ninguém mais bate palma.
	return Partida.missao == "noite_fabrica" and Partida.passo >= 6

func no_vento(p: Vector3) -> bool:
	## Está na secagem e não tem nada entre ele e o ventilador.
	var q := to_local(p)
	if q.x < X + 0.1 or q.x > w - 0.9 or absf(q.z) > d or q.y < -1.0 or q.y > alto:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + global_basis.x * COBRE, 1)).is_empty()

func soprar(t: float) -> void:
	_sopra = 1.0 if t > Historia.AVISO else 0.0
	_giro = lerpf(1.2, 26.0, clampf(t / Historia.AVISO, 0.0, 1.0))

func palmas(t: float) -> void:
	_bate = maxf(_bate, t)

func arrancar(quem: Node3D) -> void:
	## A rajada leva um pedaço: lascas secas, da cor da pele.
	if not Ajustes.sangue:
		return
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.amount = 14
	f.lifetime = 0.9
	f.explosiveness = 0.9
	f.direction = -global_basis.x + Vector3(0, 0.25, 0)
	f.spread = 22.0
	f.initial_velocity_min = 4.0
	f.initial_velocity_max = 9.0
	f.angular_velocity_max = 500.0
	var b := BoxMesh.new()
	b.size = Vector3(0.07, 0.015, 0.05)
	b.material = Enfeite.cor(Color(0.74, 0.55, 0.42), false)
	f.mesh = b
	jogo.add_child(f)
	f.global_position = quem.global_position + Vector3(0, 1.1, 0)
	f.emitting = true
	get_tree().create_timer(1.5).timeout.connect(f.queue_free)

func _passou_a_noite() -> void:
	var sim := Partida.missao == "noite_fabrica"
	_noite.visible = sim
	_sangue.visible = sim and Ajustes.sangue
	for c in get_children():
		if c.is_in_group("plateia"):
			(c as StaticBody3D).collision_layer = 1 if sim else 0

func atualizar(dt: float, gente: Array) -> void:
	super(dt, gente)
	if _noite.visible != (Partida.missao == "noite_fabrica"):
		_passou_a_noite()
		if _noite.visible and cebolas.size() < 8:  # tentou de novo: as caixas voltam cheias
			for n in cebolas.values():
				n.queue_free()
			cebolas.clear()
			for c in get_children():
				if str(c.name).begins_with("cebola_"):
					c.name = "velha"
					c.queue_free()
			_cebolas()
	if jogo.historia.rajada < 0.0:
		_sopra = 0.0
		_giro = move_toward(_giro, 0.0 if Partida.missao == "noite_fabrica" and Partida.passo >= 3 else 1.2, dt * 9.0)
	_pas.rotation.x += _giro * dt
	_po.emitting = _sopra > 0.0
	if not _noite.visible:
		return
	for i in _pendurados.size():
		var x: Array = _pendurados[i]
		x[0].rotation.z = sin(_t * 1.1 + i) * 0.02 - _sopra * (0.28 + 0.06 * sin(_t * 9.0 + i * 2.0))
		if x[2]:
			x[1].scale = Vector3(1, 1, 1) * (1.0 + 0.022 * maxf(0.0, sin(_t * 1.5 + i)))
	_bate = maxf(0.0, _bate - dt)
	var quieta := calada()
	for x in _plateia:
		var j: Array = x[0]
		var k := 0.0
		if _bate > 0.0:
			k = 0.5 + 0.5 * cos(TAU * (_t / x[1] + x[2]))
		for s in 2:
			var q := 1.0 - s * 2.0
			var alvo := Vector3(-1.05, 0, -q * lerpf(0.05, 0.42, k)) if _bate > 0.0 else Vector3(-0.75, 0, q * 0.10)
			(j[s] as Node3D).rotation = (j[s] as Node3D).rotation.lerp(alvo, minf(1.0, dt * 22.0))
			(j[2 + s] as Node3D).rotation = (j[2 + s] as Node3D).rotation.lerp(Vector3(-1.0 if _bate > 0.0 else -0.35, 0, 0), minf(1.0, dt * 14.0))
		(j[4] as Node3D).rotation.x = lerpf((j[4] as Node3D).rotation.x, 0.75 if quieta else -0.05, minf(1.0, dt * 1.5))
