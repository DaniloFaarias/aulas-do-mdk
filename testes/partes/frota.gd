extends ParteRobo
## A frota nova do bairro (01/01/2027): cada veículo novo carrega, dá para entrar e dirigir, anda e freia
## dentro dos números de dados/carros.json e aparece no trânsito, na pista e nas curvas.
## Primeiro num chão vazio, depois na cidade. As medidas que valem para todos (tamanho, rodas, farol,
## cabeça no teto, capotar, frenagem, derrapagem, fila) já estão nas partes carros e pista.

const NOVOS := ["escolar", "resgate", "coleta", "gas", "motobau", "scooter", "rebaixado", "autoescola", "limusine", "cabine"]
const SERVICO := {"resgate": ["giro_v", "giro_b"], "coleta": ["giro_l"]}  ## luzes que piscam
const FISICA := ["vmax", "acel", "vagas", "peso", "freio", "aderencia", "resposta", "derrapa", "derrapa_mao", "mola", "tom", "frequencia"]

var _pi: Pista

func _init() -> void:
	ordem = 2
	precisa_da_cidade = false

func jogar() -> void:
	Carro.carregar()
	_pi = Pista.new()
	add_child(_pi)
	_dados()
	await _pilotar()
	await _servico()
	_pi.free()
	if not jogo:
		await robo._abrir_cidade(not "grade" in OS.get_cmdline_user_args(), false)
	await _no_transito()

# ---------- os dados ----------

func _dados() -> void:
	var falta := []
	for t in NOVOS:
		if not Carro.tipos.has(t):
			falta.append(t + " não está nos dados")
			continue
		var d: Dictionary = Carro.tipos[t]
		for k in FISICA + ["nome", "cores", "modelo", "L", "W", "eixo", "roda", "farol"]:
			if not d.has(k):
				falta.append("%s sem %s" % [t, k])
		if not ResourceLoader.exists("res://assets/carros/%s.glb" % d.get("modelo", "")):
			falta.append(t + " sem modelo")
		if d.get("cores", []).is_empty() or int(d.get("frequencia", 0)) < 1 or String(d.get("nome", "")).length() < 4:
			falta.append(t + " sem cor, frequência ou nome")
	_confere(falta.is_empty(), "os %d veículos novos têm modelo, física, cores, nome e frequência" % NOVOS.size(), falta)
	var nomes := {}
	for t in Carro.tipos:
		nomes[Carro.tipos[t].nome] = true
	_confere(Carro.tipos.size() >= 25 and nomes.size() == Carro.tipos.size(), "a frota tem pelo menos 25 tipos, cada um com nome próprio", "%d tipos, %d nomes" % [Carro.tipos.size(), nomes.size()])

# ---------- dirigir num chão vazio ----------

func _pilotar() -> void:
	## Cada um com alguém da turma ao volante: arranca, chega na velocidade máxima, anda reto e freia.
	var cs := {}
	var gs := {}
	var carona := {}
	for t in NOVOS:
		var x := cs.size() * 40.0
		cs[t] = _pi.carro(t, Vector3(x, 0, 0), 0.0, 0.0, false)
		gs[t] = _pi.pessoa(Vector3(x + 3, 0, 0))
		gs[t].entrar(cs[t])
		if int(Carro.tipos[t].vagas) > 1:
			carona[t] = _pi.pessoa(Vector3(x - 3, 0, 0))
			carona[t].entrar(cs[t])
	for i in 10:
		await _pi.passo()
	var fora := []
	for t in NOVOS:
		if cs[t].motorista != gs[t] or gs[t].carro != cs[t] or not cs[t].ligado or (carona.has(t) and not cs[t].passageiros.has(carona[t])):
			fora.append(t)
	_confere(fora.is_empty(), "dá para entrar em todos, com carona onde cabe", fora)
	# arrancada: tempo até a metade da velocidade máxima, comparado com a conta do motor
	var de := {}
	var meio := {}
	var topo := {}
	for t in NOVOS:
		de[t] = cs[t].global_position
		gs[t].comando.mover = Vector2(0, 1)
	for i in 60 * 16:
		await _pi.passo()
		for t in NOVOS:
			if not meio.has(t) and cs[t].velocidade >= Carro.tipos[t].vmax * 0.5:
				meio[t] = (i + 1) / 60.0
	var ruim := []
	var torto := []
	for t in NOVOS:
		var d: Dictionary = Carro.tipos[t]
		var conta: float = d.vmax / (0.75 * d.acel) * log(1.0 / (1.0 - 0.375))
		var real: float = cs[t].get_real_velocity().length()
		topo[t] = real
		if not meio.has(t) or absf(meio[t] - conta) > conta * 0.25 + 0.1 or real < d.vmax * 0.93 or real > d.vmax * 1.03:
			ruim.append("%s: metade em %s s (conta %.1f), chega a %.1f de %d m/s" % [t, snappedf(meio.get(t, -1.0), 0.01), conta, real, d.vmax])
		var p: Vector3 = cs[t].global_position - de[t]
		if absf(p.x) > 1.0 or -p.z < d.vmax * 6.0 or cs[t].capotado:
			torto.append("%s andou %s" % [t, p.snappedf(0.1)])
	_confere(ruim.is_empty(), "cada novo arranca e chega na velocidade dos dados", ruim)
	_confere(torto.is_empty(), "e anda reto, sem capotar", torto)
	# freada: de onde estiver até parar, comparada com v² / 2·freio
	var v0 := {}
	var parou := {}
	for t in NOVOS:
		de[t] = cs[t].global_position
		v0[t] = cs[t].velocidade
		gs[t].comando.mover = Vector2(0, -1)
	for i in 60 * 8:
		await _pi.passo()
		for t in NOVOS:
			if not parou.has(t) and cs[t].velocidade < 0.3:
				parou[t] = cs[t].global_position.distance_to(de[t])
				gs[t].comando.mover = Vector2.ZERO
	ruim.clear()
	for t in NOVOS:
		var conta: float = v0[t] * v0[t] / (2.0 * Carro.tipos[t].freio)
		if not parou.has(t) or absf(parou[t] - conta) > conta * 0.2 + 1.0:
			ruim.append("%s: parou em %s m (conta %.0f)" % [t, snappedf(parou.get(t, -1.0), 0.1), conta])
	_confere(ruim.is_empty(), "cada novo freia na distância dos dados", ruim)
	for t in NOVOS:
		gs[t].sair()
		if carona.has(t):
			carona[t].sair()
	await _pi.passo()
	for g in gs.values() + carona.values():
		g.free()
	_pi.limpa()

func _servico() -> void:
	## Ambulância e lixo têm luz própria que pisca; o giroflex da viatura continua vermelho e azul.
	var ruim := []
	var vistos := []
	for t in SERVICO:
		var c := _pi.carro(t, Vector3(vistos.size() * 20.0, 0, 400))
		vistos.append(c)
		var nomes: Array = CarroMalha._malhas[Carro.tipos[t].modelo].nomes
		var lat := c.get_node("casco/lataria") as MeshInstance3D
		for n in SERVICO[t]:
			var i := nomes.find(n)
			var m: Material = lat.get_active_material(i) if i >= 0 else null
			var mat: Material = CarroMalha._giroflex[0] if n == "giro_v" and CarroMalha._giroflex.size() > 0 else CarroMalha._servico.get(n)
			if m == null or m != mat:
				ruim.append("%s sem %s" % [t, n])
	var antes := CarroMalha._servico.values().map(func(m): return m.albedo_color)
	CarroMalha.piscar(0.2)
	var depois := CarroMalha._servico.values().map(func(m): return m.albedo_color)
	CarroMalha.piscar(0.0)
	_confere(ruim.is_empty() and CarroMalha._servico.size() == 2 and antes != depois, "ambulância e lixo têm luz de serviço que pisca", ruim)
	var v := _pi.carro("viatura", Vector3(60, 0, 400))
	var lat := v.get_node("casco/lataria") as MeshInstance3D
	var nomes: Array = CarroMalha._malhas.viatura.nomes
	_confere(CarroMalha._giroflex.size() == 2 and lat.get_active_material(nomes.find("giro_a")) == CarroMalha._giroflex[1] and not nomes.has("giro_l") and not nomes.has("giro_b"), "a viatura continua com o giroflex de sempre")
	_pi.limpa()

# ---------- na cidade ----------

func _no_transito() -> void:
	var tr := jogo.transito
	var tm := Trama.da(jogo.cidade)
	var p := jogo.jogador
	jogo.ceu.hora = 10.0
	Partida.procurado = 0.0
	p.vida = 1e6
	await _espera(1.0)
	# quantos de cada no sorteio
	var total := tr._sorteio.size()
	var novos := tr._sorteio.filter(func(t): return t in NOVOS).size()
	var sem := NOVOS.filter(func(t): return tr._sorteio.count(t) != int(Carro.tipos[t].frequencia))
	_confere(sem.is_empty() and novos > total * 0.2 and novos < total * 0.45, "os novos entram no sorteio do trânsito, sem tomar a rua", "%d de %d; fora da conta: %s" % [novos, total, sem])
	var grandes := NOVOS.filter(func(t): return Carro.tipos[t].L > Transito.VAGA_MAIOR)
	_confere(grandes.size() >= 1 and grandes.all(func(t): return not t in tr._vaga_sorteio) and NOVOS.filter(func(t): return not t in grandes).all(func(t): return t in tr._vaga_sorteio), "caminhão de lixo e limusine não estacionam em vaga de carro", grandes)
	# põe um de cada na pista, perto, e acompanha
	tr.trilho = 90.0
	var meus := {}
	var por := func(t: String) -> void:  # perto: longe de 60 m e fora da tela, o trânsito some com quem sobra
		for tenta in 30:
			var l := tr._lugar(p.global_position, 18.0, 55.0)
			if not l.is_empty():
				meus[t] = tr.por_na_rua(t, l[0], l[1])
				return
	for t in NOVOS:
		por.call(t)
	_confere(meus.size() == NOVOS.size(), "cada novo entra no trânsito", meus.keys())
	var andou := {}
	var onde := {}
	var fora := {}
	var viras := {}
	var medidas := 0
	var vistos := {}
	var novas := {}
	for t in meus:
		andou[t] = 0.0
		onde[t] = meus[t].global_position
		fora[t] = []
	for i in 60 * 35:
		await _espera(1.0 / 60.0)
		if i % 6:
			continue
		for c in tr._ia:
			if c.tipo in NOVOS and not meus.values().has(c):
				vistos[c.tipo] = true
		for t in meus:
			if not is_instance_valid(meus[t]) or not tr._ia.has(meus[t]):
				if andou[t] < 20.0 and novas.get(t, 0) < 4:  # sumiu antes de andar: põe outro
					novas[t] = novas.get(t, 0) + 1
					por.call(t)
					onde[t] = meus[t].global_position
				continue
			var c: Carro = meus[t]
			var e: Dictionary = tr._ia[c]
			andou[t] += Vector2(c.global_position.x - onde[t].x, c.global_position.z - onde[t].z).length()
			onde[t] = c.global_position
			if e.trilho or c.capotado or e.susto > 0.0 or tr._quadro - e.get("bateu", -9999) < 900:
				continue
			medidas += 1
			if e.vira.is_empty():
				if e.d < tm.comp[e.s] - tm.corte[e.s] - 1.0:
					var lado: float = (c.global_position - tm.ponto(e.s, e.d)).dot(tm.rumo(e.s, e.d).cross(Vector3.UP))
					var cabe: float = jogo.cidade.ruas.trechos[e.s >> 1].largura / 2 + 0.25 - c.dados.W / 2
					var longe := Vector2(tm.ponto(e.s, e.d, tm.faixa[e.s]).x - c.global_position.x, tm.ponto(e.s, e.d, tm.faixa[e.s]).z - c.global_position.z).length()
					if (lado > cabe and absf(e.lado - tm.faixa[e.s]) < 0.3) or longe > 6.0:
						fora[t].append("reta: lado %.1f de %.1f, %.1f m da faixa" % [lado, cabe, longe])
			else:
				viras[t] = viras.get(t, 0) + 1
				var q: Vector3 = e.vira.curva.sample_baked(clampf(e.u, 0.0, e.vira.comp))
				var dv := Vector2(q.x - c.global_position.x, q.z - c.global_position.z).length()
				if dv > 3.0 + c.dados.L * 0.15:
					fora[t].append("curva: %.1f m do traço" % dv)
	var parados := NOVOS.filter(func(t): return not meus.has(t) or andou[t] < 20.0)
	_confere(parados.is_empty(), "os novos andam pela rua", NOVOS.map(func(t): return "%s %.0f m%s" % [t, andou.get(t, 0.0), " (%d de novo)" % novas[t] if novas.has(t) else ""]))
	var saiu := NOVOS.filter(func(t): return meus.has(t) and fora[t].size() > 3)
	_confere(saiu.is_empty() and medidas > 200, "os novos ficam na pista e cabem nas curvas", "%d medidas, %d em curva; %s" % [medidas, viras.values().reduce(func(a, b): return a + b, 0), saiu.map(func(t): return [t, fora[t].slice(0, 3)])])
	_confere(viras.size() >= 3, "os novos viram nas esquinas", viras)
	_confere(vistos.size() >= 2, "os novos aparecem sozinhos no trânsito", vistos.keys())
	var virados := meus.values().filter(func(c): return is_instance_valid(c) and c.capotado)
	_confere(virados.is_empty(), "nenhum novo capota dirigindo sozinho", virados.map(func(c): return c.tipo))
	var motos := []
	for t in ["motobau", "scooter"]:  # põe de novo, pertinho, para ver quem pilota
		por.call(t)
		motos.append(meus[t])
	var mochila := func(c: Carro) -> bool: return tr.efeitos._em_cima[c].get_children().any(func(x): return x is MeshInstance3D and x.mesh is BoxMesh)
	_confere(motos.all(func(c): return tr.efeitos._em_cima.has(c) and not mochila.call(c)), "Motoboy e Cinquentinha têm quem pilote, sem mochila a mais")
	for c in meus.values():
		if is_instance_valid(c):
			tr.largar(c)
			c.free()
	tr.trilho = 16.0
