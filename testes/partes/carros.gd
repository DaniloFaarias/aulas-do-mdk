extends ParteRobo
## Os veículos: modelo, medidas, rodas, luzes, quem vai dentro e o carro que capota.
## Primeiro num chão vazio, depois na cidade.

const TURMA := ["danilo", "enzo", "jojo", "davi", "alizum", "kevin", "dias", "negueba", "mauro", "souza"]

var _pi: Pista
var _olho: Camera3D

func _init() -> void:
	ordem = 1
	precisa_da_cidade = false

func jogar() -> void:
	Carro.carregar()
	_pi = Pista.new()
	add_child(_pi)
	if fotos:
		await _vitrine()
	else:
		await _medidas()
		await _rodas()
		await _luzes()
		await _cabecas()
		await _tomba()
		await _amassa()
	_pi.free()
	if not jogo:
		await robo._abrir_cidade(not "grade" in OS.get_cmdline_user_args(), false)
	await _na_cidade()

func _tamanho(c: Carro) -> AABB:
	return (c.get_node("casco/lataria") as MeshInstance3D).get_aabb()

func _medidas() -> void:
	for t in Carro.tipos:
		var d: Dictionary = Carro.tipos[t]
		var c := _pi.carro(t, Vector3.ZERO, 0.0, 0.0, false)
		await _pi.passo()
		var a := _tamanho(c)
		var moto := d.has("moto")
		# espelho, antena e giroflex passam um pouco da medida da batida
		var bate: bool = absf(a.size.z - d.L) < 0.12 and (moto or absf(a.end.y - d.teto) < 0.2 and a.size.x > d.W - 0.02 and a.size.x < d.W + 0.75 and absf(a.get_center().z - d.meio) < 0.08)
		_confere(ResourceLoader.exists("res://assets/carros/%s.glb" % d.modelo) and bate, d.nome + " tem modelo do tamanho dos dados", "%s para %s" % [a.size.snappedf(0.01), [d.W, d.get("teto", 0.0), d.L]])
		var ruim := []
		for i in c._rodas.size():
			var r := c._rodas[i] as MeshInstance3D
			var b := r.get_aabb()
			var p := r.position
			if absf(p.y - b.size.y / 2) > 0.02 or absf(b.size.y / 2 - d.roda) > 0.01:
				ruim.append("%d fora do chão" % i)
			if not moto and (absf(p.x) + b.size.x / 2 > d.W / 2 + 0.03 or absf(p.z - d.meio) + d.roda > d.L / 2):
				ruim.append("%d fora do casco" % i)
		_confere(ruim.is_empty() and a.position.y > 0.08, d.nome + " tem as rodas no chão e dentro do para-lama", ruim)
		_pi.limpa()
	_confere(CarroMalha._malhas.size() == Carro.tipos.size(), "cada modelo é carregado uma vez só")
	var c1 := _pi.carro("hatch", Vector3(0, 0, 0))
	var c2 := _pi.carro("hatch", Vector3(9, 0, 0))
	var m := func(c: Carro) -> Material: return (c.get_node("casco/lataria") as MeshInstance3D).get_active_material(0)
	_confere(m.call(c1) == m.call(c2) and c1.find_children("*", "MeshInstance3D", true, false).size() <= 7, "carros iguais dividem material e têm poucas peças", c1.find_children("*", "MeshInstance3D", true, false).size())
	_pi.limpa()

func _rodas() -> void:
	var cs := {}
	for t in Carro.tipos:
		cs[t] = _pi.carro(t, Vector3(cs.size() * 40.0, 0, 0), 5.0)
	for lado in [1.0, -1.0]:
		var ruim := []
		for t in cs:
			cs[t].comando.mover = Vector2(lado, 0.3)
		for i in 30:
			await _pi.passo()
		for t in cs:
			var c: Carro = cs[t]
			var n := c._rodas.size()
			for i in n:
				var bico: float = c._rodas[i].rotation.y * lado
				if (i < n / 2 and bico > -0.1) or (i >= n / 2 and bico != 0.0):
					ruim.append("%s %d %.2f" % [t, i, bico])
		_confere(ruim.is_empty(), "roda da frente esterça para a %s e a de trás não" % ("direita" if lado > 0 else "esquerda"), ruim)
	var torto := []
	for sentido in [1.0, -1.0]:
		for t in cs:
			cs[t].comando.mover = Vector2.ZERO
			cs[t].velocidade = 4.0 * sentido
			cs[t].lateral = 0.0
		await _pi.passo()
		var antes := {}
		for t in cs:
			antes[t] = cs[t]._rodas.map(func(r): return r.rotation.x)
		await _pi.passo()
		for t in cs:
			for i in cs[t]._rodas.size():
				var anda: float = -angle_difference(antes[t][i], cs[t]._rodas[i].rotation.x) * cs[t].dados.roda * 60.0
				if absf(anda - cs[t].velocidade) > 0.3:
					torto.append("%s %.1f" % [t, anda])
	_confere(torto.is_empty(), "roda gira no sentido e na velocidade do carro", torto)
	_pi.limpa()

func _luzes() -> void:
	var c := _pi.carro("hatch", Vector3.ZERO)
	var estacionado := _pi.carro("seda", Vector3(9, 0, 0), 0.0, 0.0, false)
	var luz := c.get_node("casco/luz") as MeshInstance3D
	var forca := func() -> Vector3: return luz.material_override.get_shader_parameter("forca") if luz.visible else Vector3.ZERO
	Carro.noite = 0.0
	c.comando.mover.y = 0.4
	c.velocidade = 8.0
	await _pi.passo()
	var dia: Vector3 = forca.call()
	Carro.noite = 1.0
	await _pi.passo()
	var noite: Vector3 = forca.call()
	_confere(dia == Vector3.ZERO and noite.x == 1.0 and noite.y > 0.2 and noite.y < 0.8 and c.luzes.facho.visible, "farol e lanterna acendem à noite e apagam de dia", [dia, noite])
	var acesos := []
	for t in Carro.tipos:
		var x := _pi.carro(t, Vector3(30.0 + acesos.size() * 12.0, 0, 0))
		await _pi.passo()
		acesos.append(x.luzes.farol and x.luzes.facho.visible and (x.get_node("casco/luz") as MeshInstance3D).visible)
	_confere(not false in acesos, "todo veículo tem farol", acesos)
	_confere(not estacionado.luzes.farol, "carro estacionado fica apagado")
	c.comando.mover.y = -1.0
	await _pi.passo()
	_confere(forca.call().y == 1.0, "luz de freio acende ao frear", forca.call())
	Carro.noite = 0.0
	await _pi.passo()
	_confere(forca.call().y == 1.0 and forca.call().x == 0.0 and not c.luzes.facho.visible, "de dia a luz de freio também funciona", forca.call())
	for i in 90:
		await _pi.passo()
	_confere(c.velocidade < -0.5 and forca.call().z == 1.0 and forca.call().y == 0.0, "ré acende branca", "%.1f m/s, %s" % [c.velocidade, forca.call()])
	# com alguém dirigindo, anoitece e a luz de verdade acende sozinha
	var g := _pi.pessoa(Vector3(3, 0, 0))
	g.entrar(c)
	Carro.noite = 1.0
	await _pi.passo()
	await _pi.passo()
	var de_noite := c._farois.size() == 2 and c._farois[0].visible and not c.luzes.facho.visible and not c._boneco.visible
	Carro.noite = 0.0
	await _pi.passo()
	_confere(de_noite and not c._farois[0].visible, "farol do jogador acende quando anoitece")
	g.sair()
	g.free()
	var v := _pi.carro("viatura", Vector3(20, 0, 0))
	CarroMalha.piscar(0.0)
	var a := CarroMalha._giroflex.map(func(m): return m.albedo_color)
	CarroMalha.piscar(0.2)
	var nomes: Array = CarroMalha._malhas.viatura.nomes
	var lat := v.get_node("casco/lataria") as MeshInstance3D
	_confere(a != CarroMalha._giroflex.map(func(m): return m.albedo_color) and lat.get_active_material(nomes.find("giro_v")) == CarroMalha._giroflex[0] and lat.get_active_material(nomes.find("giro_a")) == CarroMalha._giroflex[1], "giroflex da viatura pisca")
	_confere(v._boneco == null or v._boneco.visible, "carro do trânsito tem alguém na direção")
	_pi.limpa()

func _cabecas() -> void:
	## Todos da turma em todos os lugares de cada carro: cabeça abaixo do teto e dentro da largura.
	var gs: Array[Personagem] = []
	for id in TURMA:
		var g := Personagem.new()
		g.id = id
		g.position = Vector3(30, 0.1, gs.size() * 2.0)
		_pi.add_child(g)
		gs.append(g)
	for t in Carro.tipos:
		var d: Dictionary = Carro.tipos[t]
		if d.has("moto"):
			continue
		var c := _pi.carro(t, Vector3.ZERO, 0.0, 0.0, false)
		var pior := -INF
		var quem := ""
		var fora := -INF
		for lote in 3:
			var vai := gs.slice(lote * 4, mini(lote * 4 + 4, gs.size())).slice(0, int(d.vagas))
			for g in vai:
				g.entrar(c)
			for i in 20:
				await _pi.passo()
			for g in vai:
				var cabeca := g._visual.find_child("cabeca", true, false) as Node3D
				for m: MeshInstance3D in cabeca.find_children("*", "MeshInstance3D", false, false):
					var b := c.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
					if b.end.y - d.teto > pior:
						pior = b.end.y - d.teto
						quem = g.id
					fora = maxf(fora, maxf(absf(b.position.x), absf(b.end.x)) - d.W / 2)
			for g in vai:
				g.sair()
				g.global_position = Vector3(30, 0.1, gs.find(g) * 2.0)
		_confere(pior < -0.02 and fora < 0.0, "ninguém fura o teto: " + d.nome, "%s fica a %.0f cm do teto e %.0f cm do lado" % [quem, -pior * 100, -fora * 100])
		_pi.limpa()
	for g in gs:
		g.free()

# ---------- capotar ----------

func _tomba() -> void:
	# batida de lado: fraca não vira, muito forte vira
	for v in [12.0, 27.0]:
		var alvo := _pi.carro("hatch", Vector3(0, 0, -20), 0.0, PI / 2, false)
		var bate := _pi.carro("seda", Vector3(0, 0, -20 + 1.0 + 2.3 + 1.5), v)
		var g := _pi.pessoa(Vector3(5, 0, -20))
		g.entrar(alvo)
		alvo.ligado = false
		var virou := false
		var girou := 0.0
		for i in 60:
			await _pi.passo()
			virou = virou or alvo.capotado
			girou = maxf(girou, alvo.global_basis.y.angle_to(Vector3.UP))
		if v < 20.0:
			_confere(not virou and not bate.capotado, "batida de lado a %.0f m/s não capota" % v)
		else:
			_confere(virou and not bate.capotado and girou > 1.2 and g.vida < 95.0 and g.vida > 20.0, "batida de lado a %.0f m/s capota e machuca" % v, "girou %.0f°, vida %.0f" % [rad_to_deg(girou), g.vida])
		g.free()
		_pi.limpa()
	# rampa: inteira a 25 m/s não vira; só de um lado, rápido vira e devagar não
	var r := {}
	for q in [["reta", 0.0, 25.0], ["um lado", 1.6, 24.0], ["um lado devagar", 1.6, 8.0]]:
		var x := 300.0 + r.size() * 60.0
		var k := deg_to_rad(12.0)
		_pi.bloco(Vector3(8.0 if q[1] == 0.0 else 1.6, 1, 10), Vector3(x + q[1] * 0.75, 0, -30) + Vector3(0, 5 * sin(k) - 0.5 * cos(k), -5 * cos(k) - 0.5 * sin(k)), k)
		var c := _pi.carro("hatch", Vector3(x, 0, -10), q[2])
		c.comando.mover.y = 1.0 if q[2] > 10.0 else 0.0
		var virou := false
		for i in 240:
			await _pi.passo()
			virou = virou or c.capotado
			if q[2] < 10.0 and not virou:
				c.velocidade = maxf(c.velocidade, q[2])
		r[q[0]] = virou
		_pi.limpa()
	_confere(r["um lado"] and not r["reta"] and not r["um lado devagar"], "rampa só de um lado capota, e só em velocidade", r)
	# cair de lado: do teste antigo (3 m) não vira; de 8 m escorregando, vira
	var baixo := _pi.carro("seda", Vector3(1240, 3.0, 0), 12.0)
	baixo.lateral = 8.0
	var alto := _pi.carro("seda", Vector3(1300, 8.0, 0), 8.0)
	var moto := _pi.carro("moto", Vector3(1360, 8.0, 0), 8.0)
	for i in 5:
		await _pi.passo()
	for c in [alto, moto]:  # já no ar, atravessado
		c.lateral = 10.0
		c._giro = 0.0
	var caiu := [false, false, false]
	for i in 200:
		await _pi.passo()
		for k in 3:
			caiu[k] = caiu[k] or [baixo, alto, moto][k].capotado
	_confere(caiu == [false, true, false], "cair de lado só capota de muito alto, e moto não capota", caiu)
	_pi.limpa()
	await _rolagem()

func _rolagem() -> void:
	## Todos rolam, sossegam, deixam sair e voltam para cima das rodas.
	var cs := {}
	var gs := {}
	for t in Carro.tipos:
		if Carro.tipos[t].has("moto"):
			continue
		cs[t] = _pi.carro(t, Vector3(cs.size() * 40.0, 0, 1000), 12.0, 0.4 * cs.size())
		gs[t] = _pi.pessoa(Vector3(cs.size() * 40.0, 0, 1010))
		gs[t].entrar(cs[t])
	await _pi.passo()
	for t in cs:
		cs[t].capotar(cs[t].global_basis.z * 4.8)
	var tempo := {}
	var enterrou := []
	for i in 500:
		await _pi.passo()
		for t in cs:
			if not cs[t].tombo.ocupado() and not tempo.has(t):
				tempo[t] = i / 60.0
			if cs[t].global_position.y < -0.3 or not cs[t].global_transform.is_finite():
				enterrou.append(t)
	_confere(tempo.size() == cs.size() and enterrou.is_empty(), "todo carro que rola sossega", tempo.values().map(func(x): return snappedf(x, 0.1)))
	var deitados := cs.keys().filter(func(t): return cs[t].capotado)
	_confere(deitados.size() >= cs.size() / 2 and deitados.all(func(t): return not cs[t].ligado and cs[t].canta() == 0.0), "a maioria fica deitada e com o motor morto", "%d de %d" % [deitados.size(), cs.size()])
	for t in cs:  # acelerar não adianta
		gs[t].comando.mover.y = 1.0
	var onde := {}
	for t in deitados:
		onde[t] = cs[t].global_position
	for i in 30:
		await _pi.passo()
	_confere(deitados.all(func(t): return cs[t].global_position.distance_to(onde[t]) < 0.05), "deitado não anda")
	for t in cs:
		gs[t].comando.mover.y = 0.0
		gs[t].sair()
	for i in 40:
		await _pi.passo()
	var preso := []
	for t in cs:
		var p: Vector3 = gs[t].global_position
		var d: float = Vector2(p.x - cs[t].global_position.x, p.z - cs[t].global_position.z).length()
		if absf(p.y) > 0.1 or d > 7.5 or not _cabe(p):
			preso.append("%s em %s" % [t, p - cs[t].global_position])
	_confere(preso.is_empty(), "quem sai do carro virado fica em pé do lado", preso)
	var ruim := []
	for t in deitados:
		if not cs[t].tombo.is_in_group("usaveis") or cs[t].tombo.dica(gs[t]) == "" or cs[t].tombo.alcance <= 2.6 + cs[t].dados.L * 0.25:
			ruim.append(t + " não oferece")
		cs[t].tombo.usar(gs[t])
	for i in 90:
		await _pi.passo()
	for t in cs:
		if cs[t].capotado or cs[t].global_basis.y.y < 0.99 or absf(cs[t].global_position.y) > 0.1 or cs[t].collision_layer != 8 or cs[t].tombo.is_in_group("usaveis"):
			ruim.append("%s %s" % [t, cs[t].global_position])
		cs[t].ligado = true
		cs[t].comando.mover.y = 1.0
		onde[t] = cs[t].global_position
	for i in 60:
		await _pi.passo()
	for t in cs:
		if cs[t].global_position.distance_to(onde[t]) < 1.0:
			ruim.append(t + " não anda")
	_confere(ruim.is_empty(), "desvira e volta a andar", ruim)
	for t in gs:
		gs[t].free()
	_pi.limpa()

func _cabe(p: Vector3) -> bool:
	var f := PhysicsShapeQueryParameters3D.new()
	f.shape = SphereShape3D.new()
	f.shape.radius = 0.25
	f.collision_mask = 8
	f.transform.origin = p + Vector3(0, 0.9, 0)
	return _pi.get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty()

func _amassa() -> void:
	_pi.bloco(Vector3(20, 4, 1), Vector3(700, 2, 1489.5))
	var c := _pi.carro("hatch", Vector3(700, 0, 1500), 22.0)
	var malha := (c.get_node("casco/lataria") as MeshInstance3D).mesh
	for i in 60:
		await _pi.passo()
	var de: PackedVector3Array = malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var para: PackedVector3Array = (c.get_node("casco/lataria") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var mossa := 0.0
	var longe := 0.0
	for i in de.size():
		mossa = maxf(mossa, para[i].z - de[i].z)
		longe = maxf(longe, para[i].distance_to(de[i]) if de[i].z > 0.5 else 0.0)
	_confere(mossa > 0.05 and mossa < 0.35 and longe == 0.0, "batida amassa a frente e só ela", "%.0f cm" % (mossa * 100))
	_confere(not c._casco.has_node("fumaca"), "uma batida só não faz fumaça", c.estrago)
	for i in 3:
		c.position = Vector3(700, 0.05, 1500)
		c.rotation = Vector3.ZERO
		c.lateral = 0.0
		c._giro = 0.0
		c.velocidade = 22.0
		for k in 60:
			await _pi.passo()
	_confere(c._casco.has_node("fumaca"), "motor muito batido solta fumaça", c.estrago)
	var outro := _pi.carro("hatch", Vector3(720, 0, 1500))
	_confere((outro.get_node("casco/lataria") as MeshInstance3D).mesh == malha, "a mossa é só do carro que bateu")
	_pi.limpa()

# ---------- na cidade ----------

func _na_cidade() -> void:
	var p := jogo.jogador
	jogo.ceu.hora = 10.0
	Partida.procurado = 0.0
	p.vida = 100.0
	await _espera(1.0)
	var lugar: Vector3 = jogo.cidade.pontos["praca"] + Vector3(-13, 0, 20)  # longe de começo de missão
	_limpar_rua(lugar, 25.0)
	var c := jogo.transito.criar("hatch", lugar + Vector3(0, 0.2, 0), 0.0)
	_por(lugar + Vector3(-2.2, 0, 0))
	await _espera(0.3)
	await _usa()
	_confere(p.carro == c, "entra no carro da prova")
	c.capotar(c.global_basis.z * 4.0)
	await _espera(0.3)
	p.sair()  # no meio do rolo
	await _espera(1.0)
	_confere(p.global_position.distance_to(c.global_position) < 8.0 and _livre_em(p.global_position) and absf(p.global_position.y - lugar.y) < 1.0, "sair com o carro rolando não prende ninguém", p.global_position - c.global_position)
	await _espera(6.0)
	p.vida = 100.0
	c.capotado = false
	c.collision_layer = 8
	c.collision_mask = 1 | 8
	c.global_transform = Transform3D(Basis(Vector3.BACK, PI * 0.95), lugar + Vector3(0, 1.7, 0))
	p.entrar(c)
	c.capotar(Vector3.ZERO)
	await _espera(4.0)
	await _usa()
	await _espera(0.4)
	_confere(c.capotado and p.carro == null and p.vida > 0.0 and p.global_position.y < lugar.y + 1.0 and _livre_em(p.global_position), "E tira o jogador do carro capotado", p.global_position - c.global_position)
	if fotos:
		jogo.local.set_process(false)
		jogo.local.camera.global_position = c.global_position + Vector3(4.6, 2.2, 5.0)
		jogo.local.camera.look_at(c.global_position)
		await _foto("carro_capotado")
		jogo.local.set_process(true)
	_confere(jogo.dica() == "E  desvirar: " + c.dados.nome, "a tela oferece desvirar", jogo.dica())
	await _usa()
	await _espera(1.6)
	_confere(not c.capotado and c.global_basis.y.y > 0.95 and p.carro == null, "E desvira o carro", [c.global_position - lugar, c.capotado, c.tombo._desvira, p.carro, p.global_position - c.global_position])
	await _usa()
	_confere(p.carro == c and c.ligado, "e dá para entrar de novo")
	await _usa()
	c.free()
	await _transito_capotado()
	if fotos:
		await _fotos_na_rua()

func _transito_capotado() -> void:
	await _espera(6.0)
	var quais: Array = jogo.transito._ia.keys().filter(func(x): return not x.dados.has("moto")).slice(0, 4)
	for c in quais:
		c.capotar(c.global_basis.z * 4.0)
	await _espera(20.0)
	var andando := 0
	for c in jogo.transito._ia:
		andando += int(c.velocidade > 1.0)
	_confere(quais.size() == 4 and andando > 3, "trânsito segue com quatro carros capotados", "%d andando de %d" % [andando, jogo.transito.quantos()])
	for c in quais:
		if is_instance_valid(c):
			jogo.transito.largar(c)
			c.free()

func _fotos_na_rua() -> void:
	var p := jogo.jogador
	var meio := Vector3(Cidade.P * 2 + 40, 0, Cidade.P * 2)
	_limpar_rua(meio, 45.0)
	_por(meio + Vector3(0, 0, 8.5))
	await _espera(0.2)
	var fila := []
	for q in [["taxi", -7.0, 2.3, -PI / 2], ["hatch", 3.0, 2.3, -PI / 2], ["perua", 12.0, 2.3, -PI / 2], ["viatura", -3.0, -2.3, PI / 2], ["van", 8.0, -2.3, PI / 2], ["onibus", 20.0, -2.3, PI / 2]]:
		var c := jogo.transito.criar(q[0], meio + Vector3(q[1], 0.1, q[2]), q[3])
		c.ligado = true
		c.set_physics_process(false)
		fila.append(c)
	var cam := jogo.local.camera
	jogo.local.set_process(false)
	p.entrar(fila[1])
	for h in [["dia", 10.0], ["noite", 21.0]]:
		jogo.ceu.hora = h[1]
		await _espera(0.1)
		Carro.noite = jogo.ceu.noite
		for c in fila:
			c.set_physics_process(true)
		await _espera(0.1)
		for c in fila:
			c.set_physics_process(false)
		cam.fov = 60.0
		cam.global_position = meio + Vector3(-17, 3.4, 5.5)
		cam.look_at(meio + Vector3(0, 0.6, 0))
		await _foto("carros_rua_" + h[0])
		cam.global_position = meio + Vector3(20, 3.0, 5.0)
		cam.look_at(meio + Vector3(2, 0.8, 0))
		await _foto("carros_rua_%s_2" % h[0])
		var o: Vector3 = fila[1].global_position
		cam.fov = 45.0
		cam.global_position = o + Vector3(3.6, 1.7, 2.6)
		cam.look_at(o + Vector3(0, 0.95, 0))
		await _foto("carro_motorista_" + h[0])
	p.sair()
	Carro.noite = 0.0
	jogo.ceu.hora = 10.0
	jogo.local.set_process(true)
	for c in fila:
		c.free()

# ---------- fotos num chão vazio ----------

func _retrato(nome: String, de: Vector3, mira: Vector3, abre := 45.0) -> void:
	_olho.fov = abre
	_olho.global_position = de
	_olho.look_at(mira)
	_olho.make_current()
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	get_viewport().get_texture().get_image().save_png("res://testes/fotos/%s.png" % nome)

func _vitrine() -> void:
	_olho = Camera3D.new()
	add_child(_olho)
	var ceu := Ceu.new()
	add_child(ceu)
	ceu.hora = 9.5
	ceu.atualizar(0.0)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(500, 500)
	chao.mesh = plano
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.17, 0.175)
	chao.material_override = m
	add_child(chao)
	var todos := {}
	var lugares := []
	var compridos := Carro.tipos.keys().filter(func(t): return Carro.tipos[t].L > 5.8)  # ônibus, lixo e limusine vão atrás
	var filas := ceili((Carro.tipos.size() - compridos.size()) / 7.0)
	for i in Carro.tipos.size():
		lugares.append(Vector3(-9.9 + i % 7 * 3.3, 0.05, -(i / 7) * 6.5))
	for t in Carro.tipos:
		var c := Carro.new()
		c.tipo = t
		c.cor = Color(Carro.tipos[t].cores[0])
		var k := compridos.find(t)
		c.position = Vector3(-9.0 + k * 10.0, 0.05, -filas * 6.5 - 2.0) if k >= 0 else lugares.pop_front()
		_pi.add_child(c)
		todos[t] = c
	var longe := 1.0 + filas * 0.35
	for g in [["frente", PI + 0.55], ["tras", 0.45], ["lado", PI / 2]]:
		var k := 0
		for t in todos:
			todos[t].rotation.y = g[1] if not t in compridos else PI / 2 + 0.1
			if g[0] == "lado" and not t in compridos:
				todos[t].position = Vector3(-10.6 + k % 5 * 5.3, 0.05, -(k / 5) * 3.6)
				k += 1
		await _espera(0.3)
		await _retrato("carros_" + g[0], Vector3(0, 4.4, 11.5) * longe, Vector3(0, 0.2, -1.5 * longe), 56.0)
	var k := 0
	for t in todos:
		todos[t].position = Vector3(k * 14.0 - 190, 0.05, 40)
		todos[t].rotation.y = PI
		k += 1
	await _espera(0.2)
	for t in todos:
		var o: Vector3 = todos[t].position
		var l: float = todos[t].dados.L
		await _retrato("carro_%s_1" % t, o + Vector3(2.6, 1.7, 4.0) * (l / 4.2), o + Vector3(0, 0.75, 0), 42.0)
		await _retrato("carro_%s_2" % t, o + Vector3(-2.9, 1.6, -3.6) * (l / 4.2), o + Vector3(0, 0.75, 0), 42.0)
	for t in todos:
		todos[t].free()
	for n in [_olho, ceu, chao]:
		n.free()
