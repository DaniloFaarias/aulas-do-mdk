class_name Voo
extends Node3D
## O que voa na região: o heliponto do hospital com o helicóptero, a pista do aeroclube com o teco-teco e a
## mochila a jato no alto do morro. Lugares e números em dados/aeronaves.json.
## Quem deixa uma aeronave longe (ou quebrada) encontra outra no lugar dela quando ninguém estiver olhando.

const LONGE := 220.0         ## ninguém a menos que isto: dá para trocar a aeronave sem ninguém ver

var jogo: Node
var aeronaves: Array[Aeronave] = []
var casas: Array[Transform3D] = []  ## onde cada uma fica estacionada
var heliponto := Vector3.ZERO
var pista_de := Vector3.ZERO
var pista_ate := Vector3.ZERO
var mochila: Node3D          ## a mochila pendurada, que qualquer um pega
var _conta := 0.0

static func areas() -> Array[PackedVector2Array]:
	## Chão sem capim: a pista e o heliponto. A cidade nova pergunta antes de montar o mato.
	Aeronave.carregar_modelos()
	var c := Aeronave.config
	var r: Array[PackedVector2Array] = []
	var a := Vector2(c.pista.de[0], c.pista.de[1])
	var b := Vector2(c.pista.ate[0], c.pista.ate[1])
	var lado := (b - a).normalized().orthogonal() * (float(c.pista.largura) / 2 + 3.0)
	var rumo := (b - a).normalized() * 8.0
	r.append(PackedVector2Array([a - rumo - lado, b + rumo - lado, b + rumo + lado, a - rumo + lado]))
	var h := Vector2(c.heliponto.em[0], c.heliponto.em[1])
	var e := float(c.heliponto.raio) + 2.0
	r.append(PackedVector2Array([h + Vector2(-e, -e), h + Vector2(e, -e), h + Vector2(e, e), h + Vector2(-e, e)]))
	return r

func _chao(x: float, z: float) -> float:
	return jogo.cidade.chao(x, z)

func _ready() -> void:
	Aeronave.carregar_modelos()
	var c: Dictionary = Aeronave.config
	_heliponto(c.heliponto)
	_pista(c.pista)
	for l: Dictionary in c.lugares:
		var p := Vector3(l.em[0], 0, l.em[1])
		p.y = heliponto.y if l.tipo == "helicoptero" and Vector2(p.x - heliponto.x, p.z - heliponto.z).length() < 6.0 else _chao(p.x, p.z) + 0.05
		casas.append(Transform3D(Basis(Vector3.UP, deg_to_rad(l.rumo)), p))
		aeronaves.append(null)
		_criar(aeronaves.size() - 1)
	_mochila(c.mochila)

func _criar(i: int) -> void:
	var l: Dictionary = Aeronave.config.lugares[i]
	var a := Aeronave.new()
	a.tipo = l.tipo
	a.cid = jogo.cidade
	a.cor = Color(Aeronave.modelos[l.tipo].cores[int(l.cor) % Aeronave.modelos[l.tipo].cores.size()])
	add_child(a)
	a.global_transform = casas[i]
	a.reset_physics_interpolation()
	aeronaves[i] = a

func _physics_process(dt: float) -> void:
	_conta += dt
	if _conta < 2.0:
		return
	_conta = 0.0
	if jogo.transito.espelho:  # em rede, quem hospeda diz onde elas estão
		return
	for i in aeronaves.size():
		var a := aeronaves[i]
		if is_instance_valid(a) and (a.motorista or not a.passageiros.is_empty()):
			continue
		if is_instance_valid(a) and not a.destruido and a.global_position.distance_to(casas[i].origin) < 15.0:
			continue
		if _alguem_perto(casas[i].origin) or (is_instance_valid(a) and _alguem_perto(a.global_position)):
			continue
		if is_instance_valid(a):
			a.queue_free()
		_criar(i)

func _alguem_perto(p: Vector3) -> bool:
	for j in Partida.todos():
		if j.global_position.distance_to(p) < LONGE:
			return true
	return false

func marcas() -> Array:
	## Para o mapa e o radar: o heliponto, a pista e o gancho da mochila a jato.
	var cor: Color = Tela.LEGENDA[13][2]
	return [[heliponto, cor, 6.0, false, "H", "q"], [(pista_de + pista_ate) / 2, cor, 6.0, false, "P", "q"], [mochila.global_position, cor, 6.0, false, "J", "q"]]

# ---------- chão ----------

func _placa(texto: String, p: Vector3, giro: float) -> void:
	var b := Label3D.new()
	b.text = texto
	b.font_size = 64
	b.pixel_size = 0.012
	b.outline_size = 12
	b.modulate = Color(0.96, 0.95, 0.9)
	b.position = p
	b.rotation.y = giro
	b.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y  # de qualquer lado se lê
	b.visibility_range_end = 120.0
	add_child(b)

func _heliponto(d: Dictionary) -> void:
	## Laje redonda de concreto, um pouco acima do terreno, com o H e o círculo amarelo.
	var r := float(d.raio)
	var em := Vector3(d.em[0], 0, d.em[1])
	var alto := -INF
	var baixo := INF
	for k in 17:
		var q := em + (Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * r if k < 16 else Vector3.ZERO)
		var y := _chao(q.x, q.z)
		alto = maxf(alto, y)
		baixo = minf(baixo, y)
	em.y = alto + 0.12
	heliponto = em
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	add_child(corpo)
	corpo.global_position = em
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = r
	cil.height = em.y - baixo + 0.6
	forma.shape = cil
	forma.position.y = -cil.height / 2
	corpo.add_child(forma)
	var m := Molde.new()
	var concreto := Molde.tinta("cimento", Color(0.78, 0.78, 0.76), 0.5, 0.9)
	var amarelo := Molde.tinta("", Color(0.95, 0.78, 0.15), 1.0, 0.7)
	var branco := Molde.tinta("", Color(0.94, 0.94, 0.92), 1.0, 0.7)
	m.cilindro(r, r, cil.height, Vector3(0, -cil.height, 0), concreto, 32)
	for k in 32:  # o anel amarelo, em gomos
		var a0 := TAU * k / 32.0
		var a1 := TAU * (k + 1) / 32.0
		var p0 := Vector3(cos(a0), 0.012, sin(a0))
		var p1 := Vector3(cos(a1), 0.012, sin(a1))
		m.quad(amarelo, p0 * Vector3(r - 1.3, 1, r - 1.3), p0 * Vector3(r - 0.7, 1, r - 0.7), p1 * Vector3(r - 0.7, 1, r - 0.7), p1 * Vector3(r - 1.3, 1, r - 1.3))
	for x: float in [-1.5, 1.5]:  # o H
		m.caixa(Vector3(0.6, 0.02, 4.2), Vector3(x, 0.012, 0), branco, false)
	m.caixa(Vector3(2.4, 0.02, 0.6), Vector3(0, 0.012, 0), branco, false)
	m.malhas(corpo, 400.0)
	_biruta(em + Vector3(r + 2.5, 0, -r * 0.5))
	_placa(d.nome, em + Vector3(0, 0.4, r + 0.8), 0.0)

func _pista(d: Dictionary) -> void:
	## Faixa de asfalto colada no terreno, com as listras do meio, a cabeceira, as luzes da beira,
	## a biruta e um hangar de lata na ponta de onde se sai.
	var a := Vector3(d.de[0], 0, d.de[1])
	var b := Vector3(d.ate[0], 0, d.ate[1])
	a.y = _chao(a.x, a.z)
	b.y = _chao(b.x, b.z)
	pista_de = a
	pista_ate = b
	var rumo := (b - a) * Vector3(1, 0, 1)
	var comp := rumo.length()
	rumo = rumo.normalized()
	var lado := rumo.cross(Vector3.UP)
	var w := float(d.largura) / 2
	var m := Molde.new()
	var asfalto := Molde.tinta("asfalto", Color(0.55, 0.55, 0.56), 0.15, 0.95)
	var tinta := Molde.tinta("", Color(0.93, 0.93, 0.9), 1.0, 0.8)
	var luz := Molde.tinta("", Color(1.0, 0.85, 0.4), 1.0, 0.4)
	var passo := 5.0
	var n := int(comp / passo)
	var reg: Regiao = jogo.cidade.regiao  # longe das ruas: a altura do terreno basta, e é bem mais rápida
	var em := func(t: float, s: float, sobe := 0.0) -> Vector3:
		var p := a + rumo * t + lado * s
		return Vector3(p.x, reg.altura(p.x, p.z) + 0.07 + sobe, p.z)
	for i in n:
		var t0 := i * passo
		var t1 := minf(comp, (i + 1) * passo)
		for k in 4:  # quatro tiras na largura, para acompanhar o terreno torto
			var s0 := -w + w * 2 * k / 4.0
			var s1 := -w + w * 2 * (k + 1) / 4.0
			m.quad(asfalto, em.call(t0, s0), em.call(t1, s0), em.call(t1, s1), em.call(t0, s1))
		if i % 6 < 3 and t0 > 30.0 and t1 < comp - 30.0:  # listra do meio
			m.quad(tinta, em.call(t0, -0.35, 0.01), em.call(t1, -0.35, 0.01), em.call(t1, 0.35, 0.01), em.call(t0, 0.35, 0.01))
		for s: float in [-w + 0.6, w - 0.6]:  # faixa da beira
			m.quad(tinta, em.call(t0, s - 0.2, 0.01), em.call(t1, s - 0.2, 0.01), em.call(t1, s + 0.2, 0.01), em.call(t0, s + 0.2, 0.01))
		if i % 6 == 0:
			for s: float in [-w - 0.8, w + 0.8]:
				var p: Vector3 = em.call(t0, s)
				m.cilindro(0.08, 0.06, 0.35, p - Vector3(0, 0.07, 0), luz)
	for cab: float in [8.0, comp - 20.0]:  # as listras da cabeceira
		for k in 8:
			var s := -w + 2.0 + k * (w * 2 - 4.0) / 7.0
			m.quad(tinta, em.call(cab, s - 0.5, 0.01), em.call(cab + 12.0, s - 0.5, 0.01), em.call(cab + 12.0, s + 0.5, 0.01), em.call(cab, s + 0.5, 0.01))
	m.malhas(self, 900.0)
	# hangar do lado de onde o avião sai
	var h := a + rumo * 35.0 - lado * (w + 22.0)
	h.y = _chao(h.x, h.z)
	var hangar := StaticBody3D.new()
	hangar.collision_layer = 1
	add_child(hangar)
	hangar.global_transform = Transform3D(Basis.looking_at(-lado), h)  # a boca aberta olha para a pista
	var o := Molde.new()
	var lata := Molde.tinta("", Color(0.62, 0.66, 0.68), 1.0, 0.45, 0.6)
	var fundo := Molde.tinta("", Color(0.38, 0.4, 0.42), 1.0, 0.7)
	var piso := Molde.tinta("cimento", Color(0.7, 0.7, 0.68), 0.4, 0.9)
	var L := 18.0
	var P := 14.0
	var alto := 6.0
	o.caixa(Vector3(L, 0.3, P), Vector3(0, -0.15, 0), piso, false)
	o.colisor(Vector3(L, 0.6, P), Vector3(0, -0.3, 0))
	for e: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.2, alto, P), Vector3(e * L / 2, alto / 2, 0), lata, false)
		o.colisor(Vector3(0.3, alto, P), Vector3(e * L / 2, alto / 2, 0))
	o.caixa(Vector3(L, alto, 0.2), Vector3(0, alto / 2, P / 2), fundo, false)
	o.colisor(Vector3(L, alto, 0.3), Vector3(0, alto / 2, P / 2))
	var arco := []
	for k in 9:  # telhado em arco
		var g := PI * k / 8.0
		arco.append(PackedVector3Array([Vector3(-cos(g) * L / 2, alto + sin(g) * 2.2, -P / 2), Vector3(-cos(g) * L / 2, alto + sin(g) * 2.2, P / 2)]))
	o.costura(lata, arco)
	o.colisor(Vector3(L, 0.4, P), Vector3(0, alto + 2.0, 0))
	o.colisores(hangar)
	o.malhas(hangar, 500.0)
	_placa("AEROCLUBE", hangar.global_transform * Vector3(0, alto + 1.0, -P / 2 - 0.1), hangar.global_rotation.y + PI)
	_biruta(a + rumo * 60.0 + lado * (w + 10.0))
	_placa(d.nome, a - rumo * 6.0 + lado * (w + 3.0) + Vector3(0, 1.6, 0), atan2(-rumo.x, -rumo.z) + PI)

func _biruta(p: Vector3) -> void:
	## Mastro com o saco listrado que mostra o vento.
	p.y = _chao(p.x, p.z)
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	var m := Molde.new()
	m.cano(Vector3.ZERO, Vector3(0, 6.0, 0), 0.06, Molde.tinta("", Color(0.85, 0.85, 0.82), 1.0, 0.5, 0.4))
	m.malhas(n, 300.0)
	var saco := Node3D.new()  # deitado, saindo do alto do mastro
	saco.position = Vector3(0.05, 5.75, 0)
	saco.rotation = Vector3(0, 0.6, -PI / 2 + 0.15)
	n.add_child(saco)
	var s := Molde.new()
	for k in 4:
		var cor := Color(0.95, 0.42, 0.12) if k % 2 == 0 else Color(0.95, 0.95, 0.92)
		s.cilindro(0.42 - k * 0.07, 0.35 - k * 0.07, 0.6, Vector3(0, k * 0.6, 0), Molde.tinta("", cor, 1.0, 0.8))
	s.malhas(saco, 300.0)

# ---------- mochila ----------

class Cabide extends Node3D:
	## A mochila pendurada num gancho. Cada um pega a sua; a do cabide não acaba.
	var alcance := 2.2
	var nome := "jetpack"
	var solta := 0.0           ## segundos que fica no chão quando alguém a tirou; zero é a do gancho, que não some

	func _ready() -> void:
		add_to_group("usaveis")
		var m := Molde.new()
		var ferro := Molde.tinta("", Color(0.3, 0.31, 0.33), 1.0, 0.6, 0.5)
		if solta <= 0.0:
			m.cano(Vector3(0, 0, 0), Vector3(0, 1.6, 0), 0.04, ferro)
			m.cano(Vector3(0, 1.6, 0), Vector3(0, 1.6, 0.3), 0.03, ferro)
			m.cilindro(0.3, 0.3, 0.05, Vector3.ZERO, ferro)
			m.malhas(self, 80.0)
		var pendurada := Node3D.new()
		pendurada.position = Vector3(0, 1.25, 0.32) if solta <= 0.0 else Vector3(0, 0.5, 0)
		add_child(pendurada)
		Mochila.malha(pendurada, false)
		var luz := OmniLight3D.new()  # um brilho fraco, para quem procura à noite
		luz.light_color = Color(1.0, 0.7, 0.35)
		luz.light_energy = 0.6
		luz.omni_range = 3.0
		luz.position = Vector3(0, 1.8, 0.4)
		add_child(luz)

	func _process(dt: float) -> void:
		if solta > 0.0:
			solta -= dt
			if solta <= 0.0:
				queue_free()

	func dica(quem: Personagem) -> String:
		return "" if quem.mochila or quem.carro else "pegar: " + nome

	func usar(quem: Personagem) -> void:
		if dica(quem) == "":
			return
		quem.pegar_mochila()
		quem.mochila.ligar()
		if solta > 0.0:
			remove_from_group("usaveis")
			queue_free()
		if quem in Partida.jogadores:
			get_parent().jogo.tela.falar("Jetpack! {jato_sobe} sobe, {jato_desce} desce, {andar} voa para onde você olha. No chão, segure {jato_sobe} para subir de novo. {usar} tira.", 7.0)

func _mochila(d: Dictionary) -> void:
	var p := Vector3(d.em[0], 0, d.em[1])
	p.y = _chao(p.x, p.z)
	mochila = Cabide.new()
	mochila.nome = str(d.nome).to_lower()
	mochila.solta = 0.0
	add_child(mochila)
	mochila.global_position = p

func deixar_mochila(quem: Personagem) -> void:
	## Quem tirou a mochila deixa ela no chão por dois minutos, para pegar de novo.
	quem.largar_mochila()
	var e := quem.global_position
	var q := PhysicsRayQueryParameters3D.create(e + Vector3(0, 0.5, 0), e - Vector3(0, 400, 0), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or Agua.nivel(r.position) > r.position.y:
		return  # caiu na água
	var c := Cabide.new()
	c.solta = 120.0
	c.nome = mochila.nome
	add_child(c)
	c.global_position = r.position
