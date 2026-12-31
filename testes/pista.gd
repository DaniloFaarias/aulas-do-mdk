class_name Pista
extends Node3D
## Pista de provas do robô: um chão vazio, longe da cidade, onde cada carro é medido sempre do mesmo jeito.
## Só olha posição e giro do carro, então serve para comparar versões diferentes da física.

const V := 15.0          ## velocidade das provas; o ônibus passa de 20 por pouco
const DT := 1.0 / 60.0
var _corpo := StaticBody3D.new()

func _ready() -> void:
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	_corpo.add_child(c)
	add_child(_corpo)

func bloco(tam: Vector3, p: Vector3, inclina := 0.0) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	c.shape = s
	c.position = p
	c.rotation.x = inclina
	_corpo.add_child(c)

func carro(tipo: String, p: Vector3, v := 0.0, giro := 0.0, ligado := true) -> Carro:
	## Sem giro, o carro olha para -z (norte).
	var c := Carro.new()
	c.tipo = tipo
	c.position = p + Vector3(0, 0.05, 0)  # antes de entrar na árvore, para não esbarrar em quem está na origem
	c.rotation.y = giro
	add_child(c)
	c.ligado = ligado
	c.velocidade = v
	return c

func limpa() -> void:
	for c in get_children():
		if c is Carro:
			c.free()

func passo() -> void:
	await get_tree().physics_frame

func plano(c: Carro) -> Vector3:
	var v := c.get_real_velocity()
	return Vector3(v.x, 0, v.z)

func deriva(c: Carro) -> float:
	## Graus entre para onde o carro aponta e para onde ele vai.
	var v := plano(c)
	return 0.0 if v.length() < 2.0 else rad_to_deg(Vector3(-sin(c.rotation.y), 0, -cos(c.rotation.y)).angle_to(v))

func casco(c: Carro) -> Vector3:
	## Quanto a carroceria inclina sobre as rodas, em graus (x = bico para cima, z = para a esquerda).
	var n := c.get_node_or_null("casco") as Node3D
	return n.rotation_degrees if n else Vector3(0, 0, c.rotation_degrees.z)

func frenagem() -> Dictionary:
	## tipo -> {metros, mergulho, empina}
	var r := {}
	var cs := {}
	for t in Carro.tipos:
		cs[t] = carro(t, Vector3(cs.size() * 30.0, 0, 0))
		r[t] = {"metros": 0.0, "mergulho": 0.0, "empina": 0.0}
		cs[t].comando.mover.y = 1.0
	for i in 60:
		await passo()
		for t in cs:
			r[t].empina = maxf(r[t].empina, casco(cs[t]).x)
	var de := {}
	for t in cs:
		cs[t].comando.mover.y = 0.0
		cs[t].velocidade = V
	await passo()
	for t in cs:
		cs[t].velocidade = V
		de[t] = cs[t].global_position
		cs[t].comando.mover.y = -1.0
	for i in 300:
		await passo()
		for t in cs:
			r[t].mergulho = minf(r[t].mergulho, casco(cs[t]).x)
			if cs[t].comando.mover.y < 0.0 and cs[t].velocidade < 0.3:
				cs[t].comando.mover.y = 0.0
				cs[t].ligado = false
				r[t].metros = cs[t].global_position.distance_to(de[t])
	limpa()
	return r

func curva(mao: bool) -> Dictionary:
	## Volante todo para a direita por 2 s e depois solta tudo.
	## tipo -> {graus, recupera (s), rodou (graus depois de soltar), sobra (velocidade), inclina}
	var r := {}
	var cs := {}
	for t in Carro.tipos:
		cs[t] = carro(t, Vector3(cs.size() * 120.0, 0, 0), V)
		r[t] = {"graus": 0.0, "recupera": 99.0, "rodou": 0.0, "sobra": 0.0, "inclina": 0.0}
	for i in 20:
		await passo()
		for t in cs:
			cs[t].velocidade = V
	for t in cs:
		cs[t].comando.mover = Vector2(1, 1)
		if "freio_mao" in cs[t].comando:
			cs[t].comando.set("freio_mao", mao)
	for i in 120:
		await passo()
		for t in cs:
			r[t].graus = maxf(r[t].graus, deriva(cs[t]))
			var z := casco(cs[t]).z
			r[t].inclina = z if absf(z) > absf(r[t].inclina) else r[t].inclina
	var giro := {}
	for t in cs:
		cs[t].comando.mover = Vector2(0, 0.4)
		if "freio_mao" in cs[t].comando:
			cs[t].comando.set("freio_mao", false)
		giro[t] = [cs[t].rotation.y, cs[t].rotation.y]
	for i in 240:
		await passo()
		for t in cs:
			var y: float = cs[t].rotation.y
			var reto: bool = deriva(cs[t]) < 3.0 and absf(angle_difference(giro[t][1], y)) / DT < 0.08
			giro[t][1] = y
			r[t].rodou = maxf(r[t].rodou, absf(rad_to_deg(angle_difference(giro[t][0], y))))
			if not reto:
				r[t].recupera = 99.0
			elif r[t].recupera > 90.0:
				r[t].recupera = i * DT
	for t in cs:
		r[t].sobra = plano(cs[t]).length()
	limpa()
	return r

func canto() -> Array:
	## Volume do pneu: [andando reto, derrapando com o freio de mão]
	var c := carro("hatch", Vector3(0, 0, 600), V)
	c.comando.mover.y = 1.0
	var reto := 0.0
	for i in 60:
		await passo()
		reto = maxf(reto, c.canta())
	c.comando.mover.x = 1.0
	c.comando.freio_mao = true
	var lado := 0.0
	for i in 60:
		await passo()
		lado = maxf(lado, c.canta())
	limpa()
	return [reto, lado]

func salto(tipos: Array) -> Dictionary:
	## Rampa de 14 graus e 2,9 m de altura. tipo -> {rampa, ar, altura, tomba, antes, depois, chao, afunda}
	var r := {}
	var cs := {}
	var k := deg_to_rad(14.0)
	for t in tipos:
		var x := cs.size() * 30.0
		bloco(Vector3(8, 1, 12), Vector3(x, 0, -30) + Vector3(0, 6 * sin(k) - 0.5 * cos(k), -6 * cos(k) - 0.5 * sin(k)), k)
		cs[t] = carro(t, Vector3(x, 0, 0), minf(20.0, Carro.tipos[t].vmax))
		cs[t].comando.mover.y = 1.0
		r[t] = {"rampa": 0.0, "ar": 0.0, "altura": 0.0, "tomba": 0.0, "antes": 0.0, "depois": 0.0, "chao": false, "afunda": 0.0}
	var pousou := {}
	for i in 360:
		await passo()
		for t in cs:
			var c: Carro = cs[t]
			var z := c.global_position.z
			if z < -34.0 and z > -39.0:
				r[t].rampa = maxf(r[t].rampa, c.rotation_degrees.x)
				r[t].antes = plano(c).length()
			if z < -43.0 and not pousou.has(t):
				r[t].altura = maxf(r[t].altura, c.global_position.y)
				if c.is_on_floor() and c.global_position.y < 0.5:
					pousou[t] = i
				elif not c.is_on_floor():
					r[t].ar += DT
			if pousou.has(t):
				r[t].tomba = maxf(r[t].tomba, rad_to_deg(c.global_basis.y.angle_to(Vector3.UP)) if i > pousou[t] + 30 else 0.0)
				var n := c.get_node_or_null("casco") as Node3D
				r[t].afunda = minf(r[t].afunda, n.position.y if n else 0.0)
				if i == pousou[t] + 30:
					r[t].depois = plano(c).length()
	for t in cs:
		r[t].chao = cs[t].is_on_floor() and cs[t].global_position.y < 0.1
	limpa()
	return r

func beirada() -> Dictionary:
	## Cai devagar de um degrau de 1,5 m; e pousa atravessado, escorregando de lado. {passou, tomba, de_lado, torto}
	bloco(Vector3(8, 1.5, 20), Vector3(1200, 0.75, 0))
	var c := carro("hatch", Vector3(1200, 1.5, 0), 3.0)
	var l := carro("seda", Vector3(1240, 3.0, 0), 12.0)
	l.set("lateral", 8.0)
	for i in 420:
		c.comando.mover.y = 0.3
		await passo()
	var r := {"passou": -c.global_position.z, "altura": c.global_position.y, "tomba": rad_to_deg(c.global_basis.y.angle_to(Vector3.UP)), "torto": rad_to_deg(l.global_basis.y.angle_to(Vector3.UP)), "deriva": deriva(l)}
	limpa()
	return r

func meio_fio() -> Dictionary:
	## Sobe com as rodas da direita numa calçada de 7 cm. {roda, passou, sobe}
	bloco(Vector3(6, 0.4, 40), Vector3(503.0, -0.13, -30))
	var c := carro("hatch", Vector3(500, 0, 0), 9.0)
	var r := {"roda": 0.0, "passou": 0.0, "inclina": 0.0}
	for i in 180:
		c.velocidade = maxf(c.velocidade, 8.0)
		await passo()
		if c.global_position.z < -14.0 and c.global_position.z > -40.0:
			r.inclina = maxf(r.inclina, c.rotation_degrees.z)
	r.passou = -c.global_position.z
	limpa()
	return r

func batida(a: String, b: String, v := V) -> Dictionary:
	## a bate no meio da traseira de b, que está parado e desligado. {a, b, giro}
	var cb := carro(b, Vector3(0, 0, -20), 0.0, 0.0, false)
	var ca := carro(a, Vector3(0, 0, -20 + Carro.tipos[a].L / 2 + Carro.tipos[b].L / 2 + 3.0), v)
	var r := {"a": v, "b": 0.0, "andou": 0.0}
	var de := cb.global_position
	var quando := 999
	for i in 90:
		await passo()
		if plano(cb).length() > r.b:
			r.b = plano(cb).length()
			quando = i
		if i == quando + 6:
			r.a = -plano(ca).z
	r.andou = cb.global_position.distance_to(de)
	limpa()
	return r

func montado() -> Dictionary:
	## Larga cada carro em cima de um hatch parado. tipo -> altura depois de 5 s
	var cs := {}
	for t in Carro.tipos:
		var x := cs.size() * 30.0
		carro("hatch", Vector3(x, 0, 300), 0.0, 0.0, false)
		cs[t] = carro(t, Vector3(x + 0.2, 1.6, 299.7))
		cs[t].comando.mover.y = 0.5
	for i in 300:
		await passo()
	var r := {}
	for t in cs:
		r[t] = cs[t].global_position.y
	limpa()
	return r

func fila() -> Dictionary:
	## O motorista do trânsito vem a 10 m/s e acha um carro parado na frente. tipo -> folga que sobrou, em metros
	var guia := Transito.new()
	add_child(guia)
	var cs := {}
	var na_frente := {}
	for t in Carro.tipos:
		var x := cs.size() * 30.0
		cs[t] = carro(t, Vector3(x, 0, 300), 10.0)
		na_frente[t] = carro("hatch", Vector3(x, 0, 255), 0.0, 0.0, false)
	for i in 600:
		for t in cs:
			var livre := guia._frente(cs[t], 6.0 + cs[t].velocidade * 0.9)
			guia._mirar(cs[t], na_frente[t].global_position, minf(10.0, guia._da_para_parar(cs[t], livre - 2.2)), cs[t].comando)
		await passo()
	var r := {}
	for t in cs:
		var mexeu: float = na_frente[t].global_position.z - 255.0
		r[t] = -1.0 if absf(mexeu) > 0.1 else cs[t].global_position.z - na_frente[t].global_position.z - (cs[t].dados.L + na_frente[t].dados.L) / 2
	guia.free()
	limpa()
	return r

func parede() -> Dictionary:
	## Raspa a 12 graus; depois tenta sair virando; e bate de frente em outra parede.
	bloco(Vector3(1, 4, 200), Vector3(603, 2, -60))
	var c := carro("hatch", Vector3(600, 0, 20), V, deg_to_rad(-12.0))
	c.comando.mover.y = 0.6
	for i in 120:
		await passo()
	var r := {"raspa": plano(c).length(), "sai": 0.0, "frente": 0.0, "volta": 0.0}
	var x := c.global_position.x
	c.comando.mover.x = -0.5
	for i in 60:
		await passo()
	r.sai = x - c.global_position.x
	limpa()
	bloco(Vector3(20, 4, 1), Vector3(700, 2, -10.5))
	c = carro("hatch", Vector3(700, 0, 0), V)
	for i in 60:
		await passo()
		r.volta = maxf(r.volta, plano(c).z)
	r.frente = c.global_position.z - c.dados.L / 2
	limpa()
	return r

func camera() -> Dictionary:
	## Uma pessoa dirige pelo teclado, com o freio de mão no Espaço. A câmera tem de seguir sem tranco.
	var p := Personagem.new()
	add_child(p)
	var local := JogadorLocal.new()
	local.alvo = p
	add_child(local)
	var c := carro("hatch", Vector3(900, 0, 0), V, 0.0)
	p.entrar(c)
	local.virar_para(0.0)
	local._sem_mouse = 9.0
	var r := {"mao": false, "graus": 0.0, "atraso": 0.0, "passo": 0.0, "tranco": 0.0, "fim": 0.0}
	var y := 0.0
	var dy := 0.0
	for i in 330:
		if i == 30:
			for a in ["frente", "direita", "freio_mao"]:
				if InputMap.has_action(a):
					Input.action_press(a)
		if i == 120:
			for a in ["direita", "freio_mao"]:
				if InputMap.has_action(a):
					Input.action_release(a)
		await get_tree().process_frame
		await passo()
		if i > 40 and i < 110 and "freio_mao" in p.comando:
			r.mao = r.mao or p.comando.get("freio_mao")
		var e := local.camera.global_rotation.y
		var d := rad_to_deg(angle_difference(y, e))
		if i > 5:
			r.passo = maxf(r.passo, absf(d))
			r.tranco = maxf(r.tranco, absf(d - dy))
		y = e
		dy = d
		r.graus = maxf(r.graus, deriva(c))
		r.atraso = maxf(r.atraso, absf(rad_to_deg(angle_difference(e, c.rotation.y))))
	r.fim = absf(rad_to_deg(angle_difference(y, c.rotation.y)))
	Input.action_release("frente")
	p.sair()
	local.free()
	p.free()
	limpa()
	return r

# ---------- personagem ----------

func pessoa(p: Vector3, giro := 0.0) -> Personagem:
	var g := Personagem.new()
	g.position = p + Vector3(0, 0.02, 0)
	g.rotation.y = giro
	add_child(g)
	g.comando.olhar = giro
	return g

func pulo() -> Dictionary:
	var g := pessoa(Vector3(0, 0, 900))
	for i in 20:
		await passo()
	var r := {"altura": 0.0, "ar": 0.0, "duplo": 0.0}
	g.comando.pular = true
	for i in 90:
		await passo()
		r.altura = maxf(r.altura, g.global_position.y)
		r.ar += 0.0 if g.is_on_floor() else DT
		if i == 18:
			g.comando.pular = true  # no ar não vale
	r.duplo = r.altura
	g.free()
	return r

func corrida() -> Dictionary:
	## Segundos até 90% da corrida, metros para parar e segundos para dar meia-volta.
	var g := pessoa(Vector3(0, 0, 900))
	for i in 20:
		await passo()
	var r := {"arranca": 0.0, "para": 0.0, "volta": 0.0}
	g.comando.mover = Vector2(0, 1)
	g.comando.correr = true
	while -g.velocity.z < Personagem.CORRER * 0.9 and r.arranca < 3.0:
		await passo()
		r.arranca += DT
	g.comando.olhar = PI
	while g.velocity.z < Personagem.CORRER * 0.9 and r.volta < 3.0:
		await passo()
		r.volta += DT
	g.comando.mover = Vector2.ZERO
	var de := g.global_position
	for i in 60:
		await passo()
	r.para = g.global_position.distance_to(de)
	g.free()
	return r

func escalada(alto: float) -> float:
	## Corre contra um bloco e aperta o pulo na frente dele. Devolve a altura em que ficou.
	var x := 1400.0 + alto * 40.0
	bloco(Vector3(6, alto, 6), Vector3(x, alto / 2, 900))
	var g := pessoa(Vector3(x, 0, 906))
	g.comando.mover = Vector2(0, 1)
	for i in 110:
		await passo()
	g.comando.pular = true
	for i in 90:
		await passo()
		if i == 50:
			g.comando.mover = Vector2.ZERO
	var y := g.global_position.y
	g.free()
	return y

func inspetor(p: Vector3, giro: float) -> Inspetor:
	var n := Inspetor.new()
	n.na_rua = true
	n.position = p
	n.rotation.y = giro
	add_child(n)
	return n

func briga() -> Dictionary:
	## Soco em inspetor na frente e nas costas; cinco derrubam; depois a esquiva contra o braço dele.
	var r := {"frente": 0, "costas": 0, "empurra": 0.0, "cai": false, "levanta": false, "dano": 0.0, "esquivou": 0.0, "andou": 0.0, "recuo": 0.0, "folego": 0.0}
	var g := pessoa(Vector3(0, 0, 900))
	var a := inspetor(Vector3(0, 0, 898.9), PI)
	var b := inspetor(Vector3(0, 0, 901.0), 0.0)
	for n in [a, b]:
		n.visible = true
		n.estado = Inspetor.Estado.PATRULHA
	await passo()
	var de := a.global_position
	g.comando.golpear = true
	for i in 40:
		await passo()
	r.frente = 5 - a._aguenta
	r.costas = 5 - b._aguenta
	r.empurra = a.global_position.distance_to(de)
	b.free()
	for i in 12:
		g.vida = 100.0
		g.comando.mover = Vector2(0, 1) if g.global_position.distance_to(a.global_position) > 1.0 else Vector2.ZERO
		g.comando.golpear = true
		for k in 20:
			await passo()
		if a._caido:
			break
	r.cai = a._caido
	g.comando.mover = Vector2.ZERO
	for i in 440:
		await passo()
	r.levanta = not a._caido
	a.free()
	g.free()
	# parado, apanha; esquivando quando o braço sobe, não
	for esquiva in [false, true]:
		g = pessoa(Vector3(0, 0, 900))
		a = inspetor(Vector3(0, 0, 898.9), PI)
		a.acordar()
		var fez := false
		for i in 80:
			await passo()
			if esquiva and not fez and a._arma >= 0.0 and a._arma < 0.2:
				fez = true
				g.comando.esquivar = true
			if a._golpe > 0.0:
				break
		if esquiva:
			r.esquivou = 100.0 - g.vida
		else:
			r.dano = 100.0 - g.vida
		a.free()
		g.free()
	for anda in [true, false]:
		g = pessoa(Vector3(0, 0, 900))
		for i in 10:
			await passo()
		var onde := g.global_position
		g.comando.mover = Vector2(1, 0) if anda else Vector2.ZERO
		g.comando.esquivar = true
		await passo()
		r.folego = 100.0 - g.folego if anda else r.folego
		g.comando.mover = Vector2.ZERO
		for i in 50:
			await passo()
		r["andou" if anda else "recuo"] = g.global_position.distance_to(onde)
		g.free()
	return r

func camera_a_pe() -> Dictionary:
	## Encostado num canto, a câmera dá a volta inteira: nunca pode entrar na parede.
	## Depois a pessoa corre em linha reta e passa por degraus: o passo da câmera tem de ser liso.
	bloco(Vector3(12, 4, 1), Vector3(2000, 2, 899.0))
	bloco(Vector3(1, 4, 12), Vector3(2001.0, 2, 905.0))
	var g := pessoa(Vector3(2000.1, 0, 899.9))
	var local := JogadorLocal.new()
	local.alvo = g
	add_child(local)
	local.set_physics_process(false)
	var r := {"dentro": 0, "tapada": 0, "minimo": 9.0, "treme": 0.0, "sobe": 0.0}
	var espaco := get_world_3d().direct_space_state
	var ponto := PhysicsPointQueryParameters3D.new()
	ponto.collision_mask = 1
	for i in 360:
		local.virar_para(deg_to_rad(i * 2.0), -0.5 + 0.9 * absf(sin(i * 0.05)))
		await passo()
		await get_tree().process_frame
		var c := local.camera.global_position
		var olho := g.global_position + Vector3(0, 1.5, 0)
		ponto.position = c
		r.dentro += int(not espaco.intersect_point(ponto, 1).is_empty())
		r.tapada += int(not espaco.intersect_ray(PhysicsRayQueryParameters3D.create(olho, c, 1)).is_empty())
		r.minimo = minf(r.minimo, c.distance_to(olho))
	for k in 6:
		bloco(Vector3(4, 0.07 + k * 0.07, 40), Vector3(2100, 0.035 + k * 0.035, 860 - k * 1.5))
	g.position = Vector3(2100, 0.02, 900)
	g.reset_physics_interpolation()
	local.virar_para(0.0, -0.1)
	g.comando.olhar = 0.0
	g.comando.mover = Vector2(0, 1)
	g.comando.correr = true
	var ant := Vector3.ZERO
	var dv := Vector3.ZERO
	for i in 420:
		await passo()
		await get_tree().process_frame
		var c := local.camera.global_position
		var v := c - ant
		if i > 90:
			r.treme = maxf(r.treme, Vector2(v.x - dv.x, v.z - dv.z).length() * 100.0)
			r.sobe = maxf(r.sobe, absf(v.y) * 100.0)
		ant = c
		dv = v
	local.free()
	g.free()
	return r
