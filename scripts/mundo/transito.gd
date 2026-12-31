class_name Transito
extends Node3D
## Trânsito, carros estacionados e viaturas. Só existe em volta do jogador, como nos jogos de 2004.

const PERTO := 65.0
const LONGE := 190.0

var cid: Cidade
var foco: Personagem
var limite := 20
var _ia := {}          ## Carro -> {a, b, espera, travado}
var _parados := {}     ## índice da vaga -> Carro
var viaturas: Array[Carro] = []
var cegas := 0.0       ## enquanto dura, as viaturas não acham ninguém
var _conta := 0.0
var _pisca := 0.0
var _sorteio: Array[String] = []

func _ready() -> void:
	Carro.carregar()
	for t in Carro.tipos:
		for k in int(Carro.tipos[t].frequencia):
			_sorteio.append(t)

func criar(tipo: String, p: Vector3, giro: float) -> Carro:
	var c := Carro.new()
	c.tipo = tipo
	var cores: Array = Carro.tipos[tipo].cores
	c.cor = Color(cores.pick_random())
	c.position = p  # antes de entrar na árvore, para não esbarrar em quem está na origem
	c.rotation.y = giro
	add_child(c)
	c.reset_physics_interpolation()
	return c

func quantos() -> int:
	return _ia.size()

func largar(c: Carro) -> void:
	## O carro deixou de ser do trânsito (o jogador pegou).
	_ia.erase(c)
	viaturas.erase(c)
	for k in _parados:
		if _parados[k] == c:
			_parados[k] = null

func mais_perto(p: Vector3, d: float) -> Carro:
	var melhor: Carro = null
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		var q: float = Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length() - c.dados.L * 0.25
		if q < d and not c.motorista:
			d = q
			melhor = c
	return melhor

func a_vista(p: Personagem) -> bool:
	## Tem viatura perto e ela consegue ver?
	return cegas <= 0.0 and not p.efeitos.tem("invisivel") and viaturas.any(func(v): return v.global_position.distance_to(p.global_position) < 38.0)

func atualizar(dt: float) -> void:
	if cid is CidadeNova:
		return  # falta ensinar as ruas curvas
	cegas = maxf(0.0, cegas - dt)
	for c in _ia.keys():
		_guiar(c, _ia[c], dt)
	for c in viaturas:
		_perseguir(c, dt)
	_pisca += dt
	CarroMalha.piscar(_pisca)
	_conta -= dt
	if _conta > 0.0:
		return
	_conta = 0.25
	var o := foco.global_position
	for c in _ia.keys():
		var d: float = c.global_position.distance_to(o)
		if d > LONGE or c.global_position.y < -8.0 or (_ia[c].travado > 18.0 and d > 40.0) or (_ia.size() > limite and d > 60.0):
			_ia.erase(c)
			c.queue_free()
	if _ia.size() < limite:
		_nascer(o)
	for k in cid.vagas.size():
		var v: Array = cid.vagas[k]
		var d := Vector2(v[0].x - o.x, v[0].z - o.z).length()
		if d < 130.0 and not _parados.has(k):
			_parados[k] = criar(v[2] if v[2] != "" else _sorteio.pick_random(), v[0] + Vector3(0, 0.1, 0), v[1])
		elif d > 220.0 and _parados.has(k):
			if _parados[k] and not _parados[k].motorista:
				_parados[k].queue_free()
			_parados.erase(k)
	_inspetoria(o)

func _livre(p: Vector3, d: float) -> bool:
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		if c.global_position.distance_to(p) < d:
			return false
	return true

func _trecho(o: Vector3, perto: float, longe: float) -> Array:
	## Um ponto de rua a certa distância: [a, b, posição, giro]
	for tenta in 12:
		var a := Vector2i(randi_range(0, cid.colunas), randi_range(0, cid.fileiras))
		var b: Vector2i = cid.vizinhos(a).pick_random()
		var dir := Vector3(b.x - a.x, 0, b.y - a.y)
		var p := cid.no(a.x, a.y) + dir * randf_range(14.0, 60.0) + Vector3(-dir.z, 0, dir.x) * Cidade.FAIXA
		var d := p.distance_to(o)
		if d > perto and d < longe and _livre(p, 11.0):
			return [a, b, p, atan2(-dir.x, -dir.z)]
	return []

func _nascer(o: Vector3) -> void:
	var t := _trecho(o, PERTO, 150.0)
	if t.is_empty():
		return
	var c := criar(_sorteio.pick_random(), t[2] + Vector3(0, 0.05, 0), t[3])
	c.do_transito = true
	c.ligado = true
	c.velocidade = 6.0
	_ia[c] = {"a": t[0], "b": t[1], "prox": _escolhe(t[0], t[1]), "travado": 0.0, "teima": 0.0}

func _escolhe(a: Vector2i, b: Vector2i) -> Vector2i:
	var v := cid.vizinhos(b)
	v.erase(a)
	return v.pick_random()

func _mirar(c: Carro, alvo: Vector3, v: float, cmd: Comando) -> void:
	var l := c.global_basis.inverse() * (alvo - c.global_position)
	var torto := atan2(l.x, -l.z)
	cmd.mover.x = clampf(torto * 2.2, -1.0, 1.0)
	if absf(torto) > 0.3:  # freia antes da curva: a rua é estreita e o pneu tem limite
		var fecha := clampf((absf(torto) - 0.3) / 1.3, 0.0, 1.0)
		v = minf(v, lerpf(14.0, 4.5, fecha) * sqrt(c.dados.aderencia / 12.0))
	var falta := v - c.velocidade
	cmd.mover.y = clampf(falta * 0.6, -1.0, 1.0)
	if v < 0.1 and c.velocidade < 0.4:
		c.velocidade = move_toward(c.velocidade, 0.0, 0.2)
		cmd.mover.y = 0.0

func _guiar(c: Carro, e: Dictionary, dt: float) -> void:
	var a := cid.no(e.a.x, e.a.y)
	var d := Vector3(e.b.x - e.a.x, 0, e.b.y - e.a.y)
	var lado := Vector3(-d.z, 0, d.x)
	var s := (c.global_position - a).dot(d)
	if s > Cidade.P - 3.4:
		e.a = e.b
		e.b = e.prox
		e.prox = _escolhe(e.a, e.b)
		return
	var v := 10.0
	var alvo := a + d * (s + 7.0 + c.velocidade * 0.35) + lado * Cidade.FAIXA
	var ate: float = Cidade.P - Cidade.RUA - 2.6 - c.dados.L / 2 - s
	var vira: bool = (e.prox - e.b) != (e.b - e.a)
	if s + 8.0 > Cidade.P:
		var d2 := Vector3(e.prox.x - e.b.x, 0, e.prox.y - e.b.y)
		alvo = cid.no(e.b.x, e.b.y) + d2 * maxf(3.0, s + 8.0 - Cidade.P) + Vector3(-d2.z, 0, d2.x) * Cidade.FAIXA
	if vira and s > Cidade.P - 16.0 or s < 5.0:
		v = 4.6
	var fechado := not cid.aberto(e.b, d.z != 0.0)
	if fechado and ate > -1.0 and ate < 22.0:
		v = minf(v, minf(maxf(0.0, ate * 0.7), _da_para_parar(c, ate)))
	var livre := _frente(c, 6.0 + c.velocidade * 0.9)
	e.teima = maxf(0.0, e.teima - dt)
	if e.teima <= 0.0:
		v = minf(v, _da_para_parar(c, livre - 2.2))
	if c.velocidade < 0.5 and not (fechado and ate < 6.0):
		e.travado += dt
		if e.travado > 7.0 and fmod(e.travado, 7.0) < dt:
			e.teima = 2.5
	else:
		e.travado = 0.0
	_mirar(c, alvo, v, c.comando)

func _da_para_parar(c: Carro, espaco: float) -> float:
	## Maior velocidade que ainda para nesse espaço, com folga: o ônibus freia antes do hatch.
	return minf(maxf(0.0, espaco) * 1.3, sqrt(2.0 * c.dados.freio * 0.6 * maxf(0.0, espaco)))

func _frente(c: Carro, longe: float) -> float:
	## Distância livre à frente do carro.
	var livre := longe
	var f := -c.global_basis.z
	var r := c.global_basis.x
	var meio: float = c.dados.L / 2
	for g in ["carros", "personagens", "pedestres"]:
		for o: Node3D in get_tree().get_nodes_in_group(g):
			if o == c or (o is Personagem and o.carro):
				continue
			var q := o.global_position - c.global_position
			var ad := q.dot(f)
			if ad < 0.0 or ad > longe + 10.0:
				continue
			var folga := 1.15
			var tam := 0.4
			if o is Carro:
				var cruza := absf(o.global_basis.z.dot(f))
				tam = lerpf(o.dados.W / 2, o.dados.L / 2, cruza)
				folga = lerpf(o.dados.L / 2, 0.95, cruza) + 0.8
			if absf(q.dot(r)) < folga:
				livre = minf(livre, ad - meio - tam)
	return livre

# ---------- inspetoria ----------

func _inspetoria(o: Vector3) -> void:
	var quer := clampi(int(ceil(Partida.procurado)) - 1, 0, 3)
	while viaturas.size() > quer:
		viaturas.pop_back().queue_free()
	for c in viaturas.duplicate():
		if c.global_position.distance_to(o) > 170.0:
			viaturas.erase(c)
			c.queue_free()
	if viaturas.size() < quer:
		var t := []
		for tenta in 4:  # vindo para cá: de costas, ela ia embora até sumir do mapa
			t = _trecho(o, 55.0, 110.0)
			if not t.is_empty() and cid.no(t[1].x, t[1].y).distance_to(o) < cid.no(t[0].x, t[0].y).distance_to(o):
				break
			t = []
		if not t.is_empty():
			var c := criar("viatura", t[2] + Vector3(0, 0.05, 0), t[3])
			c.ligado = true
			c.set_meta("de", t[0])
			c.set_meta("para", t[1])
			viaturas.append(c)

func _pela_rua(c: Carro, o: Vector3) -> Vector3:
	## Ponto a seguir no eixo da rua, de cruzamento em cruzamento, até perto de o.
	var limite_no := Vector2i(cid.colunas, cid.fileiras)
	var p := c.global_position
	var m := Vector2i(roundi(o.x / Cidade.P), roundi(o.z / Cidade.P)).clamp(Vector2i.ZERO, limite_no)
	var perto := Vector2i(roundi(p.x / Cidade.P), roundi(p.z / Cidade.P)).clamp(Vector2i.ZERO, limite_no)
	if not c.has_meta("para"):
		c.set_meta("de", perto)
		c.set_meta("para", perto)
		var falta := cid.no(perto.x, perto.y) - p
		var bico := -c.global_basis.z
		if falta.length() > 10.0 and falta.dot(bico) < 0.0:  # já passou dele: segue para o da frente
			var frente := perto + (Vector2i(int(signf(bico.x)), 0) if absf(bico.x) > absf(bico.z) else Vector2i(0, int(signf(bico.z))))
			c.set_meta("para", frente.clamp(Vector2i.ZERO, limite_no))
	var de: Vector2i = c.get_meta("de", perto)
	var para: Vector2i = c.get_meta("para", perto)
	if p.distance_to(cid.no(para.x, para.y)) > Cidade.P * 1.3:  # saiu do caminho: recomeça
		de = perto
		para = perto
	if p.distance_to(cid.no(para.x, para.y)) < 10.0 and para != m:
		var melhor := INF
		var vai := para
		for q in cid.vizinhos(para):  # voltar por onde veio custa caro: a rua é estreita
			var custo := Vector2(m - q).length() + (2.5 if q == de else 0.0)
			if custo < melhor:
				melhor = custo
				vai = q
		de = para
		para = vai
	c.set_meta("de", de)
	c.set_meta("para", para)
	var fim := cid.no(para.x, para.y)
	if de == para:
		return fim
	var a := cid.no(de.x, de.y)
	var d := (fim - a).normalized()
	var s := (p - a).dot(d)
	var fora := (p - a - d * s).length()
	return a + d * clampf(s + maxf(3.0, 13.0 - fora), 0.0, Cidade.P)  # longe do eixo, volta primeiro para a rua

func _perseguir(c: Carro, dt: float) -> void:
	c.comando.freio_mao = false
	if cegas > 0.0 or foco.efeitos.tem("invisivel"):  # perdeu de vista: para e procura
		c.comando.mover = Vector2.ZERO
		c.comando.freio_mao = true
		return
	var o := foco.global_position
	var alvo := o
	var d := c.global_position.distance_to(o)
	var reta := d
	if d > 26.0:  # longe: vai pelas ruas
		alvo = _pela_rua(c, o)
		var para: Vector2i = c.get_meta("para")
		reta = c.global_position.distance_to(cid.no(para.x, para.y))
	else:
		c.remove_meta("para")
	var v := 21.0 if reta > 24.0 else 9.0  # corre na reta e freia para o cruzamento
	if not foco.carro and d < 9.0:
		v = 0.0
	if desencalhar(c, dt, v, c.comando):
		return
	_mirar(c, alvo, v, c.comando)
	c.comando.mover.y = clampf(c.comando.mover.y * 2.0, -1.0, 1.0)

func desencalhar(c: Carro, dt: float, v: float, cmd: Comando) -> bool:
	## Dá ré quando fica preso. Devolve verdadeiro enquanto manobra.
	var re: float = c.get_meta("re", 0.0)
	if re > 0.0:
		c.set_meta("re", re - dt)
		cmd.mover = Vector2(c.get_meta("lado", -0.8), -1.0)
		return true
	var preso: float = c.get_meta("preso", 0.0)
	preso = preso + dt if absf(c.velocidade) < 1.0 and v > 0.0 else 0.0
	if preso > 1.4:
		c.set_meta("re", randf_range(1.0, 2.2))
		c.set_meta("lado", [-0.8, 0.8].pick_random())
		preso = 0.0
	c.set_meta("preso", preso)
	return false
