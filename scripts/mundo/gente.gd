class_name Gente
extends Node3D
## Pedestres de dia e inspetores na madrugada, sempre em volta do jogador.

const ANEL := 35.6   ## distância do meio da quadra até onde se anda na calçada

var cid: Cidade
var foco: Personagem
var ceu: Ceu
var lista: Array = []       ## [{no, anim, q, s, sent, v, medo}]
var inspetores: Array[Inspetor] = []
var _conta := 0.0

func atualizar(dt: float) -> void:
	var o := foco.global_position
	for p in lista.duplicate():
		_andar(p, dt, o)
	_conta -= dt
	if _conta > 0.0:
		return
	_conta = 0.2
	var quer := int(lerpf(28.0, 12.0, ceu.noite)) if not ceu.madrugada() else 0
	for p in lista.duplicate():
		var d: float = p.no.global_position.distance_to(o)
		if d > 120.0 or (lista.size() > quer and d > 30.0):
			lista.erase(p)
			p.no.queue_free()
	if lista.size() < quer:
		_nascer(o)
	_madrugada(o)

func _lugar(q: Vector2i, s: float) -> Array:
	## Ponto do anel da quadra e a direção de caminhada: s vai de 0 a 4.
	var c := cid.centro(q.x, q.y)
	var l := int(s) % 4
	var k := (fposmod(s, 1.0) * 2.0 - 1.0) * ANEL
	match l:
		0: return [c + Vector3(k, 0, ANEL), Vector3.RIGHT]
		1: return [c + Vector3(ANEL, 0, -k), Vector3.FORWARD]
		2: return [c + Vector3(-k, 0, -ANEL), Vector3.LEFT]
	return [c + Vector3(-ANEL, 0, k), Vector3.BACK]

func _nascer(o: Vector3) -> void:
	for tenta in 6:
		var q := Vector2i(clampi(int(o.x / Cidade.P) + randi_range(-1, 1), 0, cid.colunas - 1), clampi(int(o.z / Cidade.P) + randi_range(-1, 1), 0, cid.fileiras - 1))
		var s := randf() * 4.0
		var l := _lugar(q, s)
		var d: float = l[0].distance_to(o)
		if d > 35.0 and d < 105.0:
			criar(q, s, "gente_%d" % randi_range(1, 12), 0.0)
			return

func criar(q: Vector2i, s: float, modelo: String, medo: float) -> Node3D:
	var n: Node3D = (load("res://assets/bonecos/%s.glb" % modelo) as PackedScene).instantiate()
	n.add_to_group("pedestres")
	add_child(n)
	lista.append({"no": n, "anim": Animador.new(n), "q": q, "s": s, "sent": 1.0 if randf() < 0.5 else -1.0, "v": randf_range(1.1, 1.7), "medo": medo, "fora": Vector3.ZERO, "para": 0.0})
	lista[-1].anim.parado = ["parado", "parado", "telefone", "telefone", "bracos", "conversa"].pick_random()
	n.global_position = _lugar(q, s)[0]
	n.reset_physics_interpolation()
	return n

func expulsar(c: Carro) -> void:
	## O motorista sai correndo quando o carro é tomado.
	var p := c.global_position - c.global_basis.x * 1.8
	var q := Vector2i(clampi(int(p.x / Cidade.P), 0, cid.colunas - 1), clampi(int(p.z / Cidade.P), 0, cid.fileiras - 1))
	var melhor := 0.0
	var dist := INF
	for k in 32:
		var d: float = _lugar(q, k / 8.0)[0].distance_to(p)
		if d < dist:
			dist = d
			melhor = k / 8.0
	var n := criar(q, melhor, "gente_%d" % randi_range(1, 12), 9.0)
	n.global_position = p
	n.reset_physics_interpolation()
	lista[-1].fora = p - _lugar(q, melhor)[0]

func assustar(p: Vector3, raio: float, dura := 6.0) -> void:
	for g in lista:
		if g.no.global_position.distance_to(p) < raio:
			g.medo = dura

func perto(p: Vector3, raio: float) -> Array:
	return lista.filter(func(g): return g.no.global_position.distance_to(p) < raio)

func enfeiticar(p: Dictionary, nome: String, dura: float, quem: Node3D = null) -> void:
	## Poder em pedestre: dancando, encantado ou congelado. Um de cada vez.
	_desencantar(p)
	p.feitico = nome
	p.feitico_t = dura
	p.de_quem = quem
	p.medo = 0.0
	if nome == "congelado":
		p.gelo = Enfeite.gelo(p.no)
	elif nome == "encantado":
		Enfeite.letra(p.no, "♥", Color(1.0, 0.45, 0.65), 2.5)

func _desencantar(p: Dictionary) -> void:
	if p.get("feitico", "") == "congelado":
		Enfeite.degelo(p.no, p.gelo)
	p.feitico = ""
	p.anim.dancando = false

func levar_golpe(no: Node3D, d: Vector3, quem: Node3D) -> void:
	## Pedestre cai, levanta e sai correndo. A inspetoria não gosta.
	for p in lista:
		if p.no == no and p.get("caido", 0.0) <= 0.0:
			p.caido = 3.5
			p.fora += d * 0.8
			no.global_position += d * 0.8
			no.rotation.y = atan2(-d.x, -d.z)
			assustar(no.global_position, 9.0)
			if quem in Partida.jogadores:
				Partida.aprontou(0.5)

func _andar(p: Dictionary, dt: float, o: Vector3) -> void:
	p.anim.suave = p.no.global_position.distance_squared_to(o) < 900.0
	if p.get("caido", 0.0) > 0.0:
		p.caido -= dt
		p.medo = 8.0
		p.anim.atualizar(dt, 0.0, Animador.CAIDO)
		return
	if p.get("feitico", "") != "":
		p.feitico_t -= dt
		if p.feitico_t <= 0.0:
			_desencantar(p)
		elif p.feitico != "congelado":
			p.anim.dancando = p.feitico == "dancando"
			if p.feitico == "encantado" and is_instance_valid(p.de_quem):
				var olha: Vector3 = p.de_quem.global_position - p.no.global_position
				p.no.rotation.y = lerp_angle(p.no.rotation.y, atan2(olha.x, olha.z), 1.0 - exp(-dt * 6.0))
			p.anim.atualizar(dt, 0.0)
			return
		else:
			return
	p.medo = maxf(0.0, p.medo - dt)
	p.para -= dt
	if p.para < -14.0 and randf() < dt * 0.15:
		p.para = randf_range(2.0, 5.0)
	var v: float = 5.2 if p.medo > 0.0 else (0.0 if p.para > 0.0 else p.v)
	p.s = fposmod(p.s + p.sent * v * dt / (ANEL * 2.0), 4.0)
	var l := _lugar(p.q, p.s)
	p.fora = p.fora.move_toward(Vector3.ZERO, dt * 3.0)
	# pula para o lado quando vem carro
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		if absf(c.velocidade) > 4.0:
			var q: Vector3 = p.no.global_position - c.global_position
			q.y = 0.0
			if q.length() < 2.6 + absf(c.velocidade) * 0.13 and q.dot(-c.global_basis.z * signf(c.velocidade)) > -1.0 and absf(q.dot(c.global_basis.x)) < 1.9:
				p.fora += c.global_basis.x * (signf(q.dot(c.global_basis.x)) if absf(q.dot(c.global_basis.x)) > 0.05 else 1.0) * dt * 13.0
				p.medo = 5.0
				if c.motorista and not p.get("contou", false):
					p.contou = true
					Partida.aprontou(0.34)
	var antes: Vector3 = p.no.global_position
	var alvo: Vector3 = l[0] + p.fora
	alvo.y = 0.07
	p.no.global_position = alvo
	var dir: Vector3 = (alvo - antes) if (alvo - antes).length() > 0.004 else l[1] * p.sent
	p.no.rotation.y = lerp_angle(p.no.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 9.0))
	p.anim.atualizar(dt, v)

func _madrugada(o: Vector3) -> void:
	var quer := 0
	if ceu.madrugada() and not foco.carro and ceu.terror > 0.6 and not dentro_do_colegio(o):
		quer = 3
	for i in inspetores.duplicate():
		if i.has_meta("missao"):
			continue  # quem cuida deste é a missão
		if (i.global_position.distance_to(o) > 95.0 and not i.efeitos.tem("banido") and not i.efeitos.tem("controlado")) or not ceu.madrugada():
			inspetores.erase(i)
			i.queue_free()
	if inspetores.size() < quer:
		var a := randf() * TAU
		var p := o + Vector3(cos(a), 0, sin(a)) * randf_range(42.0, 60.0)
		p = Vector3(roundf(p.x / Cidade.P) * Cidade.P + 3.0, 0.2, p.z) if randf() < 0.5 else Vector3(p.x, 0.2, roundf(p.z / Cidade.P) * Cidade.P + 3.0)
		if p.distance_to(o) > 25.0:
			var i := Inspetor.new()
			i.na_rua = true
			i.rota = [p, o + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))]
			add_child(i)
			i.global_position = p
			i.reset_physics_interpolation()
			i.acordar()
			inspetores.append(i)

func dentro_do_colegio(p: Vector3) -> bool:
	var q := p - cid.colegio.global_position
	return absf(q.x) < 22.0 and q.z < -13.0 and q.z > -43.0
