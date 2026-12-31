extends ParteRobo
## Trânsito e gente em cima das ruas, nas duas cidades: "-- transito" e "-- nova transito".
## Na região demora: dá para dividir, "-- nova transito 1de7".

var tr: Transito
var ge: Gente
var tm: Trama
var _pistas := 0          ## medidas de carro na pista
var _fora := []
var _vermelho := []
var _pisou := 0
var _mal := []            ## gente fora da calçada e da faixa
var _faixas := 0
var _antes := {}

func _init() -> void:
	ordem = 60

func jogar() -> void:
	tr = jogo.transito
	ge = jogo.gente
	var nova := jogo.cidade is CidadeNova
	jogo.ceu.hora = 7.6
	jogo.jogador.vida = 1e6
	await _espera(1.0)
	tm = Trama.da(jogo.cidade)
	_rotina()
	_trama()
	if fotos:
		await _fotos(nova)
		return
	var partes := [[_horarios, 20], [_na_frente, 5], [_batida, 6], [_capotou, 6], [_escola, 25]]  # [o quê, segundos que leva]
	if nova:
		for l in [Vector3(326, 0, 162), Vector3(40, 0, 20), Vector3(470, 0, 100), Vector3(1530, 0, 260), Vector3(-60, 0, 260)]:
			partes.append([_rodar.bind([l], 125.0), 55])
		partes.append_array([[_longe, 45], [_viatura_chega, 12], [_onibus, 15], [_bar, 5]])
	else:
		partes.append([_rodar.bind([jogo.cidade.no(2, 3), jogo.cidade.no(4, 2)], 90.0), 40])
	partes.append_array([[_peso, 8], [_dois_jogadores, 8]])
	var so := OS.get_environment("SO")  # para quem conserta: SO="_onibus" roda só ela
	var f := _fatia()                   # "1de7" faz a sétima parte do tempo, não da lista
	var cesta := []
	cesta.resize(f[1])
	cesta.fill(0)
	partes.sort_custom(func(x, y): return x[1] > y[1])
	for x in partes:
		var k := cesta.find(cesta.min())
		cesta[k] += x[1]
		if k == f[0] - 1 and (so == "" or x[0].get_method() in so.split(" ")):
			await x[0].call()

# ---------- contas, sem esperar ----------

func _rotina() -> void:
	_confere(Rotina.aberta("padaria", 6.0) and not Rotina.aberta("padaria", 22.0) and Rotina.aberta("bar", 20.0) and not Rotina.aberta("bar", 8.0) and Rotina.aberta("armas", 10.0) and not Rotina.aberta("armas", 3.0) and Rotina.aberta("colegio", 7.0), "cada loja tem o seu horário")
	_confere(Rotina.dentro([[22, 2]], 23.0) and Rotina.dentro([[22, 2]], 1.0) and not Rotina.dentro([[22, 2]], 12.0), "horário que vira a noite")
	var pico := Rotina.quantos("transito", 7.5, "avenida", "Centro")
	_confere(pico >= 28 and Rotina.quantos("transito", 18.0, "avenida", "Centro") >= 28 and Rotina.quantos("transito", 14.0, "avenida", "Centro") < pico * 0.8 and Rotina.quantos("transito", 3.0, "avenida", "Centro") <= 2, "trânsito tem pico de manhã e no fim da tarde")
	_confere(Rotina.quantos("transito", 7.5, "estrada", "") < pico * 0.5 and Rotina.quantos("gente", 3.0, "rua", "Centro") == 0, "estrada tem menos carro e a madrugada não tem gente")
	var ouviu := []
	var ouve := func(tipo, abriu): ouviu.append([tipo, abriu])
	Rotina.passar(7.9)
	Rotina.avisa.loja_mudou.connect(ouve)
	Rotina.passar(8.1)
	Rotina.passar(8.2)
	Rotina.avisa.loja_mudou.disconnect(ouve)
	_confere(ouviu.has(["loja", true]) and ouviu.size() == 2, "a loja avisa quando abre", ouviu)
	Rotina.passar(jogo.ceu.hora)

func _trama() -> void:
	var tortas := []
	var apertadas := 0
	for s in tm.sent.size():
		if tm.segue[s].is_empty():
			tortas.append(s)
		for p in tm.segue[s]:
			var v := tm.virada(s, p)
			var a: Vector3 = v.curva.sample_baked(0.0)
			var b: Vector3 = v.curva.sample_baked(v.comp)
			if a.distance_to(tm.ponto(s, tm.comp[s] - tm.corte[s], tm.faixa[s])) > 0.05 or b.distance_to(tm.ponto(p, tm.entrada(p), tm.faixa[p])) > 0.05 or v.comp > 60.0:
				tortas.append([s, p, v.comp])
			apertadas += int(v.v < 3.0)
	_confere(tortas.is_empty(), "toda virada sai da pista de cá e chega na de lá", tortas.slice(0, 5))
	print("    viradas apertadas: ", apertadas)
	var ruins := []
	for t in jogo.cidade.ruas.trechos.size():
		if not tm.tem_calcada(t):
			continue
		for lado in [1, -1]:
			for s in [t * 2, t * 2 + 1]:
				var k := tm.quina(s, lado)
				if not tm.tem_calcada(k.viz >> 1) or k.viz == s:
					continue
				var a := tm.ponto(s, k.a, tm.meio_da_calcada(t) * lado)
				var b := tm.ponto(k.viz, k.b, tm.meio_da_calcada(k.viz >> 1) * k.lado)
				if k.has("meio") or k.get("fim", false):
					continue
				if jogo.cidade is Cidade and not jogo.cidade is CidadeNova and a.distance_to(b) > 4.0:
					ruins.append([t, k.viz, snappedf(a.distance_to(b), 0.1)])
				for q in [0.2, 0.5, 0.8]:  # a esquina redonda se corta reto: nem pelo asfalto, nem por dentro do lote
					var m := a.lerp(b, q)
					var x := jogo.cidade.ruas.perto(m, 30.0)
					var sobra: float = x.longe - jogo.cidade.ruas.trechos[x.trecho].largura / 2
					if sobra < -0.3 or sobra > Trama.CALCADA + 1.8:
						ruins.append([t, k.viz, "meio da quina a %.1f m do asfalto" % sobra])
	_confere(ruins.size() <= 2, "as calçadas se encontram na quina", ruins)

# ---------- a rua andando ----------

func _ir_para(p: Vector3) -> void:
	jogo.cidade.pedacos.garantir(p, 60.0)
	var l := ge.na_calcada(p)
	_por(ge._calcada(l[0], l[1]) if not l.is_empty() else p)
	_limpar_rua(jogo.jogador.global_position, 7.0)

func _rodar(lugares: Array, cada: float) -> void:
	## Deixa a cidade viver e mede tudo. O jogador muda de lugar, sempre na calçada.
	_pistas = 0
	_pisou = 0
	_faixas = 0
	for l in [_fora, _vermelho, _mal]:
		l.clear()
	var pior := 0
	var andaram := 0.0
	var vezes := 0
	tr.trilho = 90.0  # metade do tempo, os carros de perto vão com o corpo de verdade
	for o in lugares:
		_ir_para(o)
		await _espera(6.0)
		_antes.clear()
		var fim := _tempo + cada
		var fracao := []  # quantos andam, segundo a segundo: um instante só depende do sinal
		while _tempo < fim:
			await _espera(1.0 / 60.0)
			if _tempo > fim - cada / 2:
				tr.trilho = 16.0
			_medir_carros()
			if Engine.get_physics_frames() % 60 == 0 and tr.quantos() > 0:
				fracao.append(tr._ia.values().filter(func(e): return e.v > 1.0).size() / float(tr.quantos()))
			if Engine.get_physics_frames() % 12 == 0:
				_medir_gente()
		var presos := tr._ia.values().filter(func(e): return e.travado > 12.0)
		var movem := tr._ia.values().filter(func(e): return e.v > 1.0).size()
		pior = maxi(pior, presos.size())
		andaram += fracao.reduce(func(x, y): return x + y, 0.0) / fracao.size()
		vezes += 1
		print("    %s: %d carros, %d andando, %d presos, %d pessoas; %.0f + %.0f us" % [o, tr.quantos(), movem, presos.size(), ge.lista.size(), tr.custo, ge.custo])
		if movem < tr.quantos() * 0.3:
			presos = tr._ia.values().filter(func(e): return e.v <= 1.0)
		for e in presos:
			print("      preso: ", e.c.tipo, " em ", e.c.global_position.snappedf(0.1), " s ", e.s, " d ", snappedf(e.d, 0.1), "/", snappedf(tm.comp[e.s], 0.1), " fora ", snappedf(e.fora, 0.1), " livre ", e.livre, " barra ", [e.barra.name, e.barra.get("tipo"), e.barra.global_position.snappedf(0.1), tr._ia.get(e.barra, {}).get("travado", -1), tr._ia.get(e.barra, {}).get("lado", 0), tr._ia.get(e.barra, {}).get("fora", 0)] if is_instance_valid(e.barra) else "", " trilho ", e.trilho, " vira ", not e.vira.is_empty(), " vez ", e.vez, " travado ", snappedf(e.travado, 0.1), " no sinal ", e.no_sinal, " porque ", _porque(e))
	_confere(pior <= 3 and andaram / vezes > 0.35, "a rua não engarrafa", "no pior lugar %d presos, %.0f%% andando" % [pior, andaram / vezes * 100])
	_confere(_fora.size() <= _pistas / 200, "ninguém sai da pista nas curvas", "%d de %d medidas; %s" % [_fora.size(), _pistas, _fora.slice(0, 5)])
	_confere(_vermelho.size() == 0, "ninguém passa no vermelho", _vermelho.slice(0, 5))
	_confere(_mal.size() <= _pisou / 80 and _pisou > 500, "pedestre fica na calçada, no chão certo", "%d de %d; %s" % [_mal.size(), _pisou, _mal.slice(0, 6)])
	_confere(_faixas > 5, "gente atravessa na faixa", "%d medidas de gente atravessando" % _faixas)

func _acima(c: Carro) -> float:
	## Quanto o carro está acima do chão de verdade; de longe, onde ninguém olha, vale o desenho da rua.
	var p := c.global_position
	if tr._ia[c].longe > 150.0:
		return p.y - tr.caminho(tr._ia[c], 0.0).y
	var h := jogo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.6, 0), p - Vector3(0, 2.0, 0), 1))
	return p.y - h.position.y if h else 9.0

func _porque(e: Dictionary) -> String:
	## O que segura um carro parado.
	var r := []
	var l := tr._da_frente(e, false)
	if l:
		r.append("%s a %.1f m, v %.1f, travado %.1f" % [l[0].c.name, l[1], l[0].v, l[0].travado])
	if e.vira.is_empty():
		for o in tr._filas.get(e.s ^ 1, []):
			if o.desvio < 0.0:
				r.append("contramão %s em %.1f volta em %.1f v %.1f livre %.1f" % [o.c.name, tm.comp[e.s] - o.d, tm.comp[e.s] - o.volta_em, o.v, o.livre])
		r.append("para em %.1f, sinal %s, saída %s" % [tm.pare(e.s, e.c.dados.L), jogo.cidade.ruas.aberto(tm.sent[e.s]), tr._filas.get(e.prox, []).map(func(o): return [o.c.name, snappedf(o.d - tm.entrada(e.prox), 0.1), snappedf(o.v, 0.1), snappedf(o.travado, 0.1)])])
		r.append("virando %s" % [tr._virando.get(tm.ate[e.s], []).map(func(o): return [o.c.name, o.s, o.prox, snappedf(o.d, 0.1), o.vira.is_empty(), snappedf(o.v, 0.1), snappedf(o.travado, 0.1)])])
	return ", ".join(r)

func _medir_carros() -> void:
	for c in tr._ia:
		var e: Dictionary = tr._ia[c]
		if c.capotado or e.susto > 0.0 or tr._quadro - e.get("bateu", -9999) < 900:
			continue
		var velho: Array = _antes.get(c, [])
		_antes[c] = [e.s, e.vira.is_empty(), e.d]
		var s: int = e.s
		var linha: float = tm.pare(s, c.dados.L) + 0.7
		if e.vira.is_empty() and not velho.is_empty() and velho[0] == s and velho[2] < linha and e.d >= linha and tm.grau(tm.ate[s]) > 2 and jogo.cidade.ruas.tem_semaforo(tm.ate[s]):
			# fechado há mais de um segundo e meio?
			if e.v > 2.0 and not _aberto_ha(s, 0.0) and not _aberto_ha(s, 1.9):
				_vermelho.append([c.tipo, s, snappedf(e.v, 0.1), e.trilho, velho, snappedf(e.d, 0.1), snappedf(tm.pare(s, c.dados.L), 0.1), snappedf(tm.comp[s], 0.1), snappedf(e.fora, 0.1), c.name])
		if e.vira.is_empty() and Engine.get_physics_frames() % 6 == 0 and e.d < tm.comp[s] - tm.corte[s] - 1.0:
			_pistas += 1
			var q := tm.ponto(s, e.d, tm.faixa[s])
			var longe := Vector2(q.x - c.global_position.x, q.z - c.global_position.z).length()
			var lado: float = (c.global_position - tm.ponto(s, e.d)).dot(tm.rumo(s, e.d).cross(Vector3.UP))
			var cabe: float = jogo.cidade.ruas.trechos[s >> 1].largura / 2 + 0.25 - c.dados.W / 2
			# quem ainda está voltando para a faixa (fim de ultrapassagem) não conta: o corpo leva um segundo para alcançar a linha
			if lado > cabe or (lado < -0.4 and e.lado > 0.4 and absf(e.lado - tm.faixa[s]) < 0.3) or absf(_acima(c)) > 0.45 or longe > 6.0:
				_fora.append([c.tipo, c.global_position.snappedf(0.1), "lado %.1f de %.1f" % [lado, cabe], snappedf(e.v, 0.1), "trilho" if e.trilho else "corpo", s, snappedf(e.lado, 0.1), snappedf(e.fora, 0.1), snappedf(_acima(c), 0.01), snappedf(c.global_position.y - q.y, 0.01)])

func _aberto_ha(s: int, seg: float) -> bool:
	var c := jogo.cidade
	c._t -= seg
	c.ruas.t -= seg
	var r := c.ruas.aberto(tm.sent[s])
	c._t += seg
	c.ruas.t += seg
	return r

func _medir_gente() -> void:
	var mundo := jogo.get_world_3d().direct_space_state
	for g in ge.lista:
		if g.medo > 0.0 or g.get("caido", 0.0) > 0.0 or g.fora.length() > 0.1 or g.get("some_no_fim", false):
			continue
		var p: Vector3 = g.no.global_position
		if p.distance_to(jogo.jogador.global_position) > 100.0:
			continue
		_pisou += 1
		var r := jogo.cidade.ruas.perto(p, 40.0)
		var meio: float = jogo.cidade.ruas.trechos[r.trecho].largura / 2 if not r.is_empty() else 0.0
		if r.is_empty():
			_mal.append(["longe da rua", p])
			continue
		if r.longe < meio - 0.1:
			var s: int = r.trecho * 2
			var ate: float = minf(absf(r.d - tm.travessia(s)), absf(tm.comp[s] - r.d - tm.travessia(s ^ 1)))
			if ate > 1.6:
				_mal.append(["no asfalto", p.snappedf(0.1), r.trecho, snappedf(ate, 0.1), g.vai.size()])
			else:
				_faixas += 1
		if g.fixo.get("senta", false):  # o raio acertaria o banco: o chão dele é o da calçada
			if absf(ge._calcada(g.q, g.s).y - p.y) > 0.3:
				_mal.append(["sentado", p.snappedf(0.1), r.trecho])
			continue
		var h := mundo.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.7, 0), p - Vector3(0, 1.0, 0), 1))
		if h.is_empty() or absf(h.position.y - p.y) > 0.2:
			_mal.append(["altura", p.snappedf(0.1), r.trecho, snappedf(h.get("position", Vector3.INF).y - p.y, 0.01), g.vai.size(), snappedf(r.longe - meio, 0.1), h.get("shape", -1), h.collider.get_child(h.shape).shape.get_class() if h else ""])

func _horarios() -> void:
	var conta := {}
	for h in [[7.6, "manhã"], [14.0, "tarde"], [23.5, "madrugada"], [17.6, "fim de tarde"]]:
		jogo.ceu.hora = h[0]
		await _espera(3.0)
		_ir_para(jogo.cidade.pontos["portao_colegio"] + Vector3(randf_range(-8, 8), 0, 60))
		await _espera(12.0)
		conta[h[1]] = [tr.quantos(), ge.lista.size()]
		_ir_para(jogo.cidade.pontos["portao_colegio"])
	for i in ge.inspetores:
		i.queue_free()
	ge.inspetores.clear()
	_confere(conta["manhã"][0] >= conta["tarde"][0] + 4 and conta["fim de tarde"][0] >= conta["tarde"][0] + 4 and conta["manhã"][0] >= 20, "horário de pico tem mais carro", conta)
	_confere(conta.madrugada[0] <= 3 and conta.madrugada[1] <= 3, "a madrugada é vazia", conta.madrugada)
	_confere(conta["manhã"][1] >= 28, "de manhã tem bastante gente", conta["manhã"])

func _reta() -> Array:
	## Um sentido comprido perto do colégio, para ensaiar: [sentido, distância]
	var melhor := []
	var maior := 0.0
	for s in tm.sent.size():
		if tm.tipo(s) in ["rua", "avenida"] and tm.comp[s] > 70.0 and tm.tem_calcada(s >> 1) and tm.ponto(s, 40.0).distance_to(jogo.cidade.pontos["portao_colegio"]) < 260.0:
			var reto := tm.rumo(s, 15.0).dot(tm.rumo(s, tm.comp[s] - 15.0)) + tm.rumo(s, 15.0).dot(tm.rumo(s, tm.comp[s] / 2))
			if reto > maior:
				maior = reto
				melhor = [s, 20.0]
	return melhor

func _na_frente() -> void:
	## O jogador fica parado na pista: o carro freia, buzina e depois passa pelo outro lado.
	jogo.ceu.hora = 10.0
	var r := _reta()
	var s: int = r[0]
	_por(tm.ponto(s, 48.0, tm.faixa[s]))
	await _espera(0.5)
	_limpar_rua(jogo.jogador.global_position, 120.0)
	var c := tr.por_na_rua("hatch", s, 12.0)
	c.velocidade = 9.0
	var vida := jogo.jogador.vida
	var buzinas := tr.efeitos.buzinas
	var perto := INF
	var passou := false
	for i in 60 * 16:
		await _espera(1.0 / 60.0)
		if not is_instance_valid(c) or not tr._ia.has(c):
			break
		perto = minf(perto, c.global_position.distance_to(jogo.jogador.global_position))
		if tr._ia[c].s != s or tr._ia[c].d > 53.0:
			passou = true
			break
	_confere(perto > 1.6 and perto < 9.0 and jogo.jogador.vida >= vida, "o carro para antes de pegar quem está na frente", "%.1f m" % perto)
	_confere(tr.efeitos.buzinas > buzinas, "e buzina", tr.efeitos.buzinas - buzinas)
	_confere(passou, "e, cansado de esperar, passa pelo lado")

func _batida() -> void:
	var r := _reta()
	var s: int = r[0]
	_por(ge._calcada(Vector2i(s >> 1, 1), 35.0))
	await _espera(0.3)
	_limpar_rua(jogo.jogador.global_position, 120.0)
	var c := tr.por_na_rua("seda", s, 24.0)
	c.velocidade = 10.0
	var o := tr.criar("van", tm.ponto(s, 33.0, tm.faixa[s] - 0.6) + Vector3(0, 0.1, 0), atan2(-tm.rumo(s, 33.0).x, -tm.rumo(s, 33.0).z) + PI)
	o.ligado = true
	o.velocidade = 8.0
	var acendeu := false
	for i in 180:
		await _espera(1.0 / 60.0)
		acendeu = acendeu or tr.efeitos.alerta(c)
	_confere(acendeu, "quem bate liga o pisca-alerta")
	o.free()
	var e: Dictionary = tr._ia.get(c, {})
	await _espera(9.0)
	_confere(not tr.efeitos.alerta(c) and (e.is_empty() or c.capotado or e.v > 0.5 or e.no_sinal or tr._ia.get(c, {}).is_empty()), "e depois segue viagem", "v %.1f" % e.get("v", -1.0))

func _capotou() -> void:
	## Carro da rua que virou sai do caminho: dali a pouco está de pé e segue.
	var r := _reta()
	_por(ge._calcada(Vector2i(r[0] >> 1, 1), 35.0) + Vector3(0, 0, 0))
	await _espera(0.3)
	_limpar_rua(jogo.jogador.global_position, 120.0)
	var c := tr.por_na_rua("hatch", r[0], 14.0)
	await _espera(0.2)
	c.capotar(c.global_basis.z * 5.0)
	await _espera(26.0)
	_confere(not is_instance_valid(c) or not c.capotado, "carro da rua que capota não fecha a esquina para sempre")

func _escola() -> void:
	var portao: Vector3 = jogo.cidade.pontos["portao_colegio"]
	jogo.ceu.hora = 6.7
	_ir_para(portao + Vector3(70, 0, 8))
	var conta := 0
	var entrou := {}
	var vistos := {}
	for i in 60 * 70:
		await _espera(1.0 / 60.0)
		if i % 20 == 0:
			for g in ge.lista:
				if g.get("escola", "") == "vai":
					vistos[g.no.get_instance_id()] = g
			for k in vistos.keys():
				if vistos[k].get("some_no_fim", false):
					entrou[k] = true
			conta = maxi(conta, vistos.size())
	_confere(conta >= 4, "às sete os alunos vão para o colégio", "%d a caminho" % conta)
	_confere(entrou.size() >= 1, "e entram pelo portão", entrou.size())
	jogo.ceu.hora = 12.1
	await _espera(10.0)
	_confere(ge.lista.any(func(g): return g.get("escola", "") == "volta"), "ao meio-dia eles saem")

# ---------- só na região ----------

func _longe() -> void:
	## Um carro atravessa a ponte e outro sobe a serra. O jogador vai junto, para o mundo existir em volta.
	jogo.ceu.hora = 14.0
	for l in [["a ponte", 2, 200.0, 700.0], ["a serra", 41, 250.0, 700.0]]:
		var s: int = l[1] * 2
		var p := jogo.jogador
		p.process_mode = Node.PROCESS_MODE_DISABLED
		p.global_position = tm.ponto(s, l[2] - 40.0) + Vector3(0, 0.3, 0)
		await _espera(0.5)
		var c := tr.por_na_rua("picape", s, l[2])
		var corpo := 0
		var alto := [INF, -INF]
		var ok := false
		var pior := 0.0
		for i in 60 * 90:
			await _espera(1.0 / 60.0)
			if not is_instance_valid(c) or not tr._ia.has(c):
				break
			var e: Dictionary = tr._ia[c]
			p.global_position = c.global_position + Vector3(0, 6, 0)  # em cima, sem encostar
			corpo += int(not e.trilho)
			pior = maxf(pior, absf(c.global_position.y - e.y))
			alto = [minf(alto[0], c.global_position.y), maxf(alto[1], c.global_position.y)]
			if e.s != s or e.d >= l[3]:
				ok = true
				break
		_confere(ok and corpo > 300 and pior < 1.0, "carro vence " + l[0], "altura de %.0f a %.0f m, %d quadros no chão, erro %.2f" % [alto[0], alto[1], corpo, pior])
		p.process_mode = Node.PROCESS_MODE_INHERIT

func _viatura_chega() -> void:
	for l in [["no Centro", Vector3(326, 0, 262)], ["na Quebrada", Vector3(511, 0, 267)], ["na Cidade Nova", Vector3(1531, 0, 262)]]:
		_ir_para(l[1])
		Partida.procurado = 0.0
		await _espera(2.0)
		var perto := INF
		var levou := 0.0
		for i in 40:
			Partida.procurado = 3.0
			jogo.jogador.vida = 1e6
			await _espera(1.0)
			levou += 1.0
			for v in tr.viaturas:
				perto = minf(perto, v.global_position.distance_to(jogo.jogador.global_position))
			if perto < 14.0:
				break
		_confere(perto < 14.0, "viatura chega " + l[0], "%.0f m em %.0f s" % [perto, levou])
		Partida.procurado = 0.0
		await _espera(0.6)
	# longe de qualquer rua: vai reto, sem erro
	var v := tr.criar("viatura", Vector3(-60, 60, 260), 0.0)
	v.set_physics_process(false)
	v.global_position = Vector3(-60, 60, 4000)
	v.remove_meta("via")
	tr._perseguir(v, 1.0 / 60.0)
	_confere(not v.has_meta("via") and v.comando.mover != Vector2.ZERO, "viatura sem rua por perto vai reto até o jogador", v.comando.mover)
	v.free()
	_confere(tr.viaturas.is_empty(), "perdoado, elas vão embora")

func _onibus() -> void:
	jogo.ceu.hora = 9.0
	_confere(tr.linhas.size() == 2 and tr.linhas.all(func(l): return l.volta > 800.0 and l.paradas.size() >= 8), "as linhas fecham a volta", tr.linhas.map(func(l): return "%s %.0f m, %d pontos" % [l.nome, l.volta, l.paradas.size()]))
	var l: LinhaDeOnibus = tr.linhas[0]
	var p: Dictionary = l.paradas[4]
	_ir_para(p.em + (p.em - tm.ponto(p.s, p.d)).normalized() * 0.1)
	await _espera(1.0)
	for k in 40:  # se a rua está ocupada bem ali, o ônibus entra um pouco antes ou depois
		l.frota[0].carro = null
		l.frota[0].q = p.q - 80.0 - k * 4.0
		l.frota[0].espera = 0.0
		tr._enche = 3
		await _espera(0.3)
		if l.frota[0].carro != null:
			break
	for x in ge.lugares.lista:  # com alguém esperando
		if x.tipo == "ponto" and x.em.distance_to(p.em) < 14.0 and not x.quem.any(func(g): return is_instance_valid(g.no) and not g.fixo.is_empty()):
			ge.lugares._povoar(x, [jogo.jogador])
	var subiram := ge.lugares.embarcaram
	var perto := INF
	var parou := 0.0
	for i in 60 * 70:
		await _espera(1.0 / 60.0)
		var o = l.frota[0].carro
		if o != null and is_instance_valid(o) and tr._ia.has(o) and tr._ia[o].get("parado_no_ponto", false):
			perto = minf(perto, o.global_position.distance_to(p.em))
			parou += 1.0 / 60.0
		elif parou > 1.0:
			break
	_confere(parou > 4.0 and perto < 6.0, "o ônibus para no ponto", "%.1f s, a %.1f m" % [parou, perto])
	_confere(ge.lugares.embarcaram > subiram, "e quem esperava embarca", ge.lugares.embarcaram - subiram)

func _bar() -> void:
	var bares := ge.lugares.lista.filter(func(x): return x.tipo == "bar")
	jogo.ceu.hora = 20.5
	_ir_para(bares[bares.size() / 2].em)
	await _espera(3.0)
	var cheios := ge.lista.filter(func(g): return g.get("lugar", "") == "bar" and not g.fixo.is_empty()).size()
	_confere(cheios >= 2, "à noite tem gente no bar", "%d pessoas, %d bares na região" % [cheios, bares.size()])
	jogo.ceu.hora = 9.5
	_ir_para(bares[bares.size() / 2].em + Vector3(90, 0, 0))
	await _espera(3.0)
	_confere(not ge.lista.any(func(g): return g.get("lugar", "") == "bar"), "de manhã o bar está vazio")
	_confere(ge.lista.any(func(g): return g.get("lugar", "") in ["roda", "banco", "banca", "ponto"]), "de dia tem roda de conversa, banco, banca e ponto", ge.lista.map(func(g): return g.get("lugar", "")).filter(func(x): return x != ""))

# ---------- peso e gente demais ----------

func _peso() -> void:
	jogo.ceu.hora = 7.8
	_ir_para(Vector3(326, 0, 162) if jogo.cidade is CidadeNova else jogo.cidade.no(3, 2))
	await _espera(25.0)
	var corpos := tr._ia.values().filter(func(e): return not e.trilho).size()
	var c: Carro = null
	for x in tr._ia:
		if not tr._ia[x].trilho:
			c = x
	var fisica := 0.0
	if c:
		var t0 := Time.get_ticks_usec()
		for i in 60:
			c._physics_process(1.0 / 60.0)
		fisica = (Time.get_ticks_usec() - t0) / 60.0
	var tudo := tr.custo + ge.custo + fisica * corpos
	print("    trânsito %.0f us, gente %.0f us, %d corpos a %.0f us: %.2f ms" % [tr.custo, ge.custo, corpos, fisica, tudo / 1000.0])
	_confere(tudo < 3000.0, "trânsito e gente são leves", "%.2f ms com %d carros e %d pessoas" % [tudo / 1000.0, tr.quantos(), ge.lista.size()])

func _dois_jogadores() -> void:
	## Longe do primeiro, o segundo também tem rua viva.
	var outro := Personagem.new()
	jogo.add_child(outro)
	var o: Vector3 = Vector3(1530, 0, 262) if jogo.cidade is CidadeNova else jogo.cidade.no(6, 5)
	var l := ge.na_calcada(o)
	outro.global_position = ge._calcada(l[0], l[1]) + Vector3(0, 0.2, 0)
	Partida.jogadores.append(outro)
	await _espera(12.0)
	var carros := tr._ia.keys().filter(func(c): return c.global_position.distance_to(outro.global_position) < 190.0).size()
	var gente := ge.lista.filter(func(g): return g.no.global_position.distance_to(outro.global_position) < 125.0).size()
	_confere(carros >= 10 and gente >= 12, "o segundo jogador também tem rua cheia", "%d carros, %d pessoas" % [carros, gente])
	Partida.jogadores.erase(outro)
	outro.queue_free()
	await _espera(1.0)

func _olhar(nome: String, de: Vector3, para: Vector3) -> void:
	var cam := jogo.local.camera
	cam.global_position = de
	cam.look_at(para)
	cam.reset_physics_interpolation()
	jogo.jogador.visible = false
	await _espera(0.1)
	await _foto("transito_" + nome)

func _lugar_de(tipo: String, perto: Vector3) -> Dictionary:
	var l := ge.lugares.lista.filter(func(x): return x.tipo == tipo)
	l.sort_custom(func(a, b): return a.em.distance_to(perto) < b.em.distance_to(perto))
	return l[0]

func _fotos(nova: bool) -> void:
	jogo.local.set_process(false)
	jogo.tela.visible = false
	var centro := Vector3(470, 0, 240) if nova else jogo.cidade.no(3, 2)
	var no := 0
	for n in jogo.cidade.ruas.nos.size():
		if tm.grau(n) >= 4 and jogo.cidade.ruas.nos[n].distance_to(centro) < jogo.cidade.ruas.nos[no].distance_to(centro):
			no = n
	centro = jogo.cidade.ruas.nos[no]
	var s := Trama.numero(jogo.cidade.ruas.saem[no][0])
	var pega := func(hora: float, onde: Vector3, espera: float) -> void:
		jogo.ceu.hora = hora
		jogo.local.camera.global_position = Vector3(0, 500, 0)
		_ir_para(onde)
		tr._enche = 6
		ge._enche = 6
		await _espera(espera)
	var fila: Array[Callable] = [
		func():
			await pega.call(7.8, centro, 22.0)
			await _olhar("manha", tm.ponto(s, 3.0, 0.4) + Vector3(0, 2.6, 0), tm.ponto(s, 32.0) + Vector3(0, 0.6, 0))
			await _olhar("cruzamento", tm.ponto(s, 16.0, -7.0) + Vector3(0, 7.5, 0), centro)
			var moto = tr._ia.keys().filter(func(c): return c.dados.has("moto"))
			if not moto.is_empty():
				var m: Carro = moto[0]
				await _olhar("motoboy", m.global_position + m.global_basis * Vector3(2.2, 1.3, -2.4), m.global_position + Vector3(0, 0.7, 0)),
		func():
			var portao: Vector3 = jogo.cidade.pontos["portao_colegio"]
			await pega.call(12.05, portao + Vector3(30, 0, 8), 16.0)
			await _olhar("criancas", portao + Vector3(6.5, 2.3, 4.0), portao + Vector3(-1.5, 0.6, -0.5))]
	if nova:
		fila.append_array([
			func():
				var b := _lugar_de("bar", centro)
				await pega.call(20.4, b.em, 8.0)
				await _olhar("bar", b.em - b.fora * 4.6 + b.junto * 1.8 + Vector3(0, 1.7, 0), b.em + b.fora * 0.6 + Vector3(0, 0.6, 0)),
			func():
				await pega.call(16.8, tm.ponto(4, 420.0, 8.0), 14.0)
				await _olhar("ponte", tm.ponto(4, 380.0, 0.0) + Vector3(0, 5.0, 0), tm.ponto(4, 440.0) + Vector3(0, 0.5, 0)),
			func():
				for t in ["ponto", "banca", "banco", "roda"]:
					var b := _lugar_de(t, centro)
					await pega.call(9.0, b.em, 6.0)
					await _olhar(t, b.em - b.fora * 4.2 + b.junto * 1.8 + Vector3(0, 1.8, 0), b.em + Vector3(0, 0.8, 0)),
			func():
				var l := ge.na_calcada(centro + Vector3(25, 0, 12))
				var x := ge._novo(l[0], 30.0, "gente_4", 0.0)
				await pega.call(10.0, ge._calcada(l[0], 30.0), 0.5)
				ge.lugares.cachorro(x)
				await _espera(1.5)
				var o: Vector3 = x.no.global_position
				await _olhar("cachorro", o + x.no.global_basis * Vector3(1.6, 1.0, 2.6), o + Vector3(0, 0.5, 0))])
	var f := _fatia()
	for i in range(fila.size() * (f[0] - 1) / f[1], fila.size() * f[0] / f[1]):
		await fila[i].call()
	jogo.local.set_process(true)
	jogo.tela.visible = true
