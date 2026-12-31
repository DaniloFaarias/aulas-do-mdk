extends Lugar
## Oficina do Fusca: dois boxes e o escritório. No box da esquerda quem entra de carro escolhe a cor; a
## porta desce, a pintura acontece e a inspetoria perde o rastro.

const BOX := Rect2(-9.4, -4.6, 5.8, 9.6)     ## onde o carro tem de parar, em x e z

var entrada: PortaLugar        ## a do box de pintura
var pintando := 0.0            ## segundos que faltam
var _carro: Carro
var _cor := Color.WHITE
var _visto: Carro              ## já ofereceu o serviço a este; só volta quando ele sair
var _nevoa: CPUParticles3D
var _elevador: Node3D

func montar() -> void:
	passos.append_array([_casca, _portas, _box, _bancada, _escritorio, _pneus, _luz])

func _m(o: ObraLugar) -> Dictionary:
	return {"piso": o.foto("garagem", 3.2, Color(0.82, 0.82, 0.84), 0.7), "teto": o.foto("zinco", 2.4, Color(1, 1, 1)), "parede": o.foto("reboco", 2.6, Color(1.0, 0.98, 0.92)), "barra": 1.35, "mat_barra": o.foto("reboco", 2.6, Color(0.42, 0.52, 0.66)), "rodape": o.cor(Color(0.14, 0.15, 0.17))}

func _casca() -> void:
	var o := obra(0)
	comodo(o, -w, 2.6, -d, d, 0.0, alto, _m(o), {"s": da_frente(-INF, 2.6)})
	var e := obra(1)
	var m := _m(e)
	m.piso = e.foto("ceramica", 2.2, Color(0.88, 0.86, 0.82), 0.45)
	m.mat_barra = e.foto("madeira", 1.4, Color(0.75, 0.55, 0.40))
	m.barra = 1.0
	m.teto = e.foto("reboco", 3.0, Color(1, 1, 0.97))
	comodo(e, 2.8, w, -d, d, 0.0, 3.1, m, {"s": da_frente(2.8, INF), "o": [[1.2, 1.1, 0.0, 2.2], [-2.6, 2.6, 0.95, 2.3]]})
	# janela do escritório para a oficina
	pano(o, "l", -w, 2.6, -d, d, 0.0, alto, _m(o), [[1.2, 1.1, 0.0, 2.2], [-2.6, 2.6, 0.95, 2.3]], false)
	o.terminar(self, 130.0)
	batente(e, Vector3(2.7, 0, -2.6), PI / 2, 2.6, 2.3, e.cor(Color(0.35, 0.36, 0.38), 0.5), 0.26, 0.95)
	for f: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
		e.face(Vector3(2.7, 1.62, -2.6) + f * 0.01, f, 2.6, 1.35, ObraLugar.vidro())
	e.colisor(Vector3(0.1, 1.4, 2.6), Vector3(2.7, 1.62, -2.6))
	e.terminar(self, 90.0)

func _portas() -> void:
	var o := obra(0)
	frente(o, 0, Color(0.62, 0.20, 0.14), o.cor(Color(0.30, 0.31, 0.34), 0.5))
	entrada = portas[0]
	for p in portas:
		p.sai_a_pe = true
	porta(o, 1, Vector3(2.7, 0, 1.2), PI / 2, 1.1, 2.2, "madeira", Color(0.62, 0.42, 0.28), o.foto("madeira", 1.2, Color(0.50, 0.34, 0.24)))
	o.terminar(self, 130.0)

func _box() -> void:
	## Cabine de pintura: plástico pendurado, latas, respingo de cor no chão, e o elevador no outro box.
	var o := obra(0)
	var ferro := o.cor(Color(0.88, 0.66, 0.12), 0.5)
	var preto := o.cor(Color(0.10, 0.10, 0.11), 0.6)
	for x in [-9.7, -3.5]:  # faixas do box no chão
		o.caixa(Vector3(0.12, 0.012, 9.2), Vector3(x, 0.006, 0.4), ferro, false)
	o.caixa(Vector3(6.3, 0.012, 0.12), Vector3(-6.6, 0.006, -4.2), ferro, false)
	for k in 26:  # respingos
		var r := acaso.randf_range(0.05, 0.28)
		o.disco(Vector2(r, r * acaso.randf_range(0.6, 1.0)), Vector3(acaso.randf_range(-9.2, -4.0), 0.008 + k * 0.0004, acaso.randf_range(-3.8, 4.2)), o.cor(Color(Servicos.carregar().oficina.cores[acaso.randi() % 12][1]), 0.4), 12)
	for s in [-1.0, 1.0]:  # cortina de plástico nos trilhos
		o.tubo(Vector3(-6.6 + s * 3.2, 3.5, -4.4), Vector3(-6.6 + s * 3.2, 3.5, 3.6), 0.03, o.cor(Color(0.6, 0.62, 0.64), 0.4), 6)
	for k in 14:
		var z := -4.3 + k * 0.33
		var m := ObraLugar.vidro()
		o.quad(m, Vector3(-9.85, 0.25, z), Vector3(-9.8, 3.5, z), Vector3(-9.8 + 0.08 * (k % 2), 3.5, z + 0.33), Vector3(-9.85 + 0.12 * (k % 2), 0.25, z + 0.33))
	for k in 9:  # prateleira de tinta
		var c := Color(Servicos.carregar().oficina.cores[k][1])
		for a in 2:
			o.torno([[0.11, 0.0], [0.11, 0.26], [0.10, 0.27], [0.0, 0.27]], Vector3(-9.3 + k * 0.32, 1.52 + a * 0.55, -5.55), o.cor(Color(0.75, 0.76, 0.76), 0.35), 12)
			o.torno([[0.112, 0.07], [0.112, 0.19]], Vector3(-9.3 + k * 0.32, 1.52 + a * 0.55, -5.55), o.cor(c, 0.5), 12)
	for a in 2:
		o.caixa(Vector3(3.2, 0.04, 0.4), Vector3(-8.0, 1.5 + a * 0.55, -5.55), o.foto("madeira", 1.2), false)
	letra("PINTURA", Vector3(-6.6, 3.35, -5.7), 0.42, 0.0, Color(0.20, 0.30, 0.45), 0)
	letra("Buzine se estiver com pressa.\nNão adianta, mas alivia.", Vector3(-6.0, 2.65, -5.7), 0.15, 0.0, Color(0.30, 0.28, 0.26), 0)
	# elevador de duas colunas no segundo box
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.34, 3.6, 0.42), Vector3(-0.6 + s * 1.65, 1.8, -1.6), o.cor(Color(0.68, 0.16, 0.12), 0.45))
		o.caixa(Vector3(0.6, 0.05, 0.9), Vector3(-0.6 + s * 1.65, 0.03, -1.6), preto, false)
		for z: float in [-0.75, 0.75]:
			o.caixa(Vector3(1.0, 0.09, 0.12), Vector3(-0.6 + s * 1.12, 1.42, -1.6 + z * 0.8), preto, false, s * z * 0.5)
	o.caixa(Vector3(3.7, 0.2, 0.3), Vector3(-0.6, 3.7, -1.6), o.cor(Color(0.68, 0.16, 0.12), 0.45), false)
	o.terminar(self, 70.0)
	_elevador = Node3D.new()  # o Fusca do dono, que nunca fica pronto
	_elevador.position = Vector3(-0.6, 1.45, -1.6)
	add_child(_elevador)
	Carro.carregar()
	for r in CarroMalha.montar(_elevador, Carro.tipos.besouro, Color("#4f9fc4")).slice(0, 2):
		r.visible = false
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = Vector3(1.6, 1.4, 3.8)
	f.position.y = 0.85
	corpo.add_child(f)
	_elevador.add_child(corpo)

func _bancada() -> void:
	var o := obra(0)
	o.camada = 16
	var mad := o.foto("madeira", 1.1, Color(0.80, 0.66, 0.50))
	o.mesa(Vector3(0.2, 0, -5.3), Vector3(4.2, 0.92, 0.75), mad, o.cor(Color(0.25, 0.30, 0.36), 0.5))
	o.peca("bench_vice_01", Vector3(-1.4, 0.92, -5.2), 0.3, 1.3)
	o.peca("metal_toolbox", Vector3(0.2, 0.92, -5.3), 0.2, 1.1)
	o.peca("metal_tool_chest", Vector3(-3.0, 0, -5.25), 0.0, 1.0, true)
	o.peca("barrel_03", Vector3(-10.1, 0, 3.6), 0.4, 1.0, true)
	o.peca("barrel_03", Vector3(-10.2, 0, 2.8), 1.9, 1.0, true)
	o.peca("metal_jerrycan_green", Vector3(-10.2, 0, 2.05), 1.4, 1.1)
	o.peca("hand_truck", Vector3(2.2, 0, 3.4), -PI / 2, 1.0)
	# painel de ferramenta com o contorno de cada uma
	o.caixa(Vector3(3.8, 1.25, 0.05), Vector3(0.2, 1.95, -5.7), o.foto("madeira", 0.9, Color(0.95, 0.80, 0.55)), false)
	var aco := o.cor(Color(0.70, 0.71, 0.73), 0.3)
	var cabo := [o.cor(Color(0.75, 0.16, 0.10)), o.cor(Color(0.88, 0.62, 0.10)), o.cor(Color(0.12, 0.25, 0.50))]
	for k in 13:
		var x := -1.45 + k * 0.27
		var h := 0.24 + 0.2 * absf(sin(k * 1.7))
		o.tubo(Vector3(x, 2.35, -5.64), Vector3(x, 2.35 - h, -5.64), 0.016, aco, 6)
		if k % 3 == 0:
			o.caixa(Vector3(0.18, 0.09, 0.07), Vector3(x, 2.38, -5.63), aco, false)
		elif k % 3 == 1:
			o.torno([[0.05, 0.0], [0.06, 0.03], [0.05, 0.05], [0.03, 0.03]], Vector3(x, 2.33, -5.64), aco, 10)
		o.tubo(Vector3(x, 2.35 - h, -5.64), Vector3(x, 2.35 - h - 0.17, -5.64), 0.024, cabo[k % 3], 6)
	letra("FERRAMENTA NÃO SE EMPRESTA.\nNEM PARA O KEVIN.", Vector3(0.2, 2.78, -5.68), 0.15, 0.0, Color(0.55, 0.12, 0.08), 0)
	o.terminar(self, 60.0)

func _escritorio() -> void:
	var o := obra(1)
	o.camada = 16
	o.balcao(Vector3(7.0, 0, -0.6), 3.6, o.foto("madeira", 1.2, Color(0.72, 0.52, 0.38)), o.foto("granilite", 1.0, Color(0.95, 0.93, 0.9), 0.35))
	o.peca("CashRegister_01", Vector3(8.2, 1.05, -0.65), PI, 0.75)
	for k in 4:
		o.peca("plastic_monobloc_chair_01", Vector3(10.2, 0, 1.0 + k * 0.85), -PI / 2, 1.0, true)
	o.peca("steel_frame_shelves_01", Vector3(7.2, 0, -5.3), 0.0, 1.0, true)
	for k in 6:
		o.torno([[0.07, 0.0], [0.07, 0.2], [0.03, 0.24], [0.03, 0.28], [0.0, 0.28]], Vector3(6.75 + k * 0.17, 1.32, -5.3), o.cor([Color(0.70, 0.12, 0.10), Color(0.12, 0.12, 0.13), Color(0.85, 0.65, 0.15)][k % 3], 0.4), 9)
	o.caixa(Vector3(1.4, 0.95, 0.04), Vector3(4.6, 1.8, -5.7), o.cor(Color(0.93, 0.90, 0.80)), false)
	letra("PINTURA R$ 50\nCONSERTO: VEM JUNTO\nPERGUNTA: NÃO FAÇA", Vector3(4.6, 1.8, -5.66), 0.16, 0.0, Color(0.15, 0.20, 0.35), 1)
	o.peca("round_wooden_table_02", Vector3(4.6, 0, 3.6), 0.0, 1.0, true)
	for k in 2:
		o.peca("GreenChair_01", Vector3(4.6, 0, 3.6 + (k * 2 - 1) * 0.85), PI * k, 0.95, true)
	o.peca("planter_box_01", Vector3(3.5, 0, -5.2), 0.0, 0.8, true)
	o.caixa(Vector3(2.6, 0.012, 1.8), Vector3(7.0, 0.006, 1.2), o.foto("tapete", 1.4, Color(0.72, 0.62, 0.58)), false)
	o.peca("wall_clock", Vector3(10.72, 2.3, -2.0), -PI / 2, 1.4)
	o.terminar(self, 45.0)
	atendente("gente_4", Vector3(7.0, 0, -1.5), 0.0)
	ponto(Vector3(7.0, 0.95, 0.1), 2.2, "perguntar da pintura", func(q):
		avisar(q, "Traz o carro no primeiro box, o da esquerda, e para lá dentro. São %s, com conserto e memória fraca." % Estilo.dinheiro(int(Servicos.carregar().oficina.preco))))

func _pneus() -> void:
	var o := obra(0)
	o.camada = 16
	for t_ in [[-4.0, -5.4, 4], [1.9, -4.6, 5], [2.0, 4.9, 3], [-10.2, -2.6, 5]]:
		for k in t_[2]:
			o.peca("old_tyre", Vector3(t_[0] + acaso.randf_range(-0.05, 0.05), 0.09 + k * 0.18, t_[1] + acaso.randf_range(-0.05, 0.05)), acaso.randf() * TAU)
		o.colisor(Vector3(0.7, t_[2] * 0.18, 0.7), Vector3(t_[0], t_[2] * 0.09, t_[1]))
	o.terminar(self, 45.0)

func _luz() -> void:
	var o := obra(0)
	for q in [[-6.6, 1.6], [-6.6, -2.8], [-0.6, 1.8], [-0.6, -3.6]]:
		lampada(o, 0, Vector3(q[0], alto - 0.25, q[1]), 1.9, 8.5, "tubo", q[0] == -0.6 and q[1] > 0.0, Color(0.96, 0.96, 0.90))
		for s: float in [-0.7, 0.7]:
			o.tubo(Vector3(q[0] + s, alto, q[1]), Vector3(q[0] + s, alto - 0.25, q[1]), 0.008, o.cor(Color(0.1, 0.1, 0.1)), 4)
	o.terminar(self, 90.0)
	o = obra(1)
	lampada(o, 1, Vector3(6.8, 3.1, 1.8), 1.3, 7.0)
	lampada(o, 1, Vector3(6.8, 3.1, -3.0), 1.1, 6.5)
	o.terminar(self, 60.0)
	_nevoa = CPUParticles3D.new()
	_nevoa.position = Vector3(-6.6, 0.9, 0.0)
	_nevoa.emitting = false
	_nevoa.amount = 60
	_nevoa.lifetime = 1.4
	_nevoa.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_nevoa.emission_box_extents = Vector3(1.6, 0.6, 2.8)
	_nevoa.gravity = Vector3(0, 0.3, 0)
	_nevoa.initial_velocity_max = 0.6
	_nevoa.scale_amount_min = 0.7
	_nevoa.scale_amount_max = 1.6
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 0.35))
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = g
	q.material = m
	_nevoa.mesh = q
	add_child(_nevoa)

# ---------- o serviço ----------

func no_box(c: Carro) -> bool:
	var p := to_local(c.global_position)
	return BOX.has_point(Vector2(p.x, p.z)) and absf(p.y) < 1.5

func atualizar(dt: float, gente: Array) -> void:
	super(dt, gente)
	if pintando > 0.0:
		_pintar(dt)
		return
	if is_instance_valid(_visto) and not no_box(_visto):
		_visto = null
	if not aberto() or Partida.cena != "":
		return
	for p: Personagem in Partida.jogadores:
		var c := p.carro
		if c and c.motorista == p and c != _visto and no_box(c) and c.plano().length() < 0.6:
			_visto = c
			if c.dados.has("moto"):
				avisar(p, "Moto a gente só admira. Traz um carro.")
			else:
				inter.servicos.abrir(p, self, "oficina", pagar.bind(c))
			return

func pagar(o: Dictionary, c: Carro) -> String:
	var erro := inter.servicos.cobrar(int(Servicos.dados.oficina.preco))
	if erro == "":
		_carro = c
		_cor = Color(o.cor)
		pintando = 4.2
		entrada.presa = true
	return erro

func _pintar(dt: float) -> void:
	## Porta desce, nuvem de tinta na cor, porta sobe.
	var antes := pintando
	pintando = maxf(0.0, pintando - dt)
	if not is_instance_valid(_carro):
		pintando = 0.0
		entrada.presa = false
		return
	_carro.velocidade = 0.0
	_carro.lateral = 0.0
	if antes > 2.9 and pintando <= 2.9:
		_nevoa.color = Color(_cor.lightened(0.15), 0.8)
		_nevoa.restart()
		_nevoa.emitting = true
		som("jato", 0.7, 1.0, _nevoa.global_position)
	if antes > 1.6 and pintando <= 1.6:
		_carro.pintar(_cor)
		_carro.consertar()
		Partida.procurado = 0.0
		som("jato", 0.5, 1.25, _nevoa.global_position)
	if antes > 0.7 and pintando <= 0.7:
		_nevoa.emitting = false
	if pintando <= 0.0:
		entrada.presa = false
		for p in Partida.jogadores:
			if p.carro == _carro:
				avisar(p, "Pronto. Carro novo, dono novo, passado nenhum.")
