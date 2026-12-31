extends ParteRobo
## A cidade nova por fora: prédio, rua, marco, poste e semáforo. Só roda pedida com "-- nova quebrada".
## Com "-- fotos nova quebrada", tira as fotos; "1de6" depois disso tira só a primeira sexta parte.

var c: CidadeNova

func _init() -> void:
	ordem = 81

func jogar() -> void:
	if not jogo.cidade is CidadeNova:
		return
	c = jogo.cidade
	if fotos:
		await _fotos()
		return
	print("    abriu em %.1f s, com o motor" % (Time.get_ticks_msec() / 1000.0))
	_lotes()
	_chao_embaixo()
	await _portas()
	await _ancoras()
	_mapa()
	await _loja_de_armas()
	await _anda_na_calcada()
	await _sobe_meio_fio()
	await _atravessa()
	await _luzes()
	await _da_uma_volta()
	await _ponte()
	_tempo_de_montar()

# ---------- conferências ----------

func _lotes() -> void:
	var na_rua := []
	var no_ar := []
	var bairros := {}
	for l in c.regiao.lotes:
		bairros[l.bairro] = bairros.get(l.bairro, 0) + 1
		var canto := Casas.canto(l, 0.0)
		for k in 4:
			for q: Vector2 in [canto[k], (canto[k] + canto[(k + 1) % 4]) / 2]:
				var r := c.ruas.perto(Vector3(q.x, 0, q.y), 14.0)
				if r.is_empty():
					continue
				var e: Dictionary = c.ruas.trechos[r.trecho]
				if r.longe < e.largura / 2 + (0.6 if e.tipo == "estrada" else Vias.CALCADA - 0.3):
					na_rua.append([l.n, l.bairro, l.em, r.longe])
				if c.regiao.altura(q.x, q.y) < l.baixo - 0.6:
					no_ar.append([l.n, l.bairro, l.em])
	_confere(c.regiao.lotes.size() > 1100 and bairros.size() == 8, "todo bairro tem casa", bairros)
	_confere(na_rua.is_empty(), "nenhum prédio invade rua ou calçada", na_rua.slice(0, 4))
	_confere(no_ar.is_empty(), "a base de todo prédio chega ao chão", no_ar.slice(0, 4))
	var juntos := 0
	for x in c._celas.values():
		for i in x.size():
			for j in i:
				for p in Geometry2D.intersect_polygons(Casas.canto(x[i], -0.15), Casas.canto(x[j], -0.15)):
					juntos += 1
	_confere(juntos == 0, "um prédio não entra no outro", juntos)

func _chao_embaixo() -> void:
	## O terreno não fura o asfalto nem a calçada, nem nas ladeiras.
	var fura := []
	for i in c.ruas.trechos.size():
		var e: Dictionary = c.ruas.trechos[i]
		var d := 2.0
		while d < e.comp - 2.0:
			for l in [-0.9, -0.4, 0.0, 0.4, 0.9]:
				var p := c.ruas.ponto([i, 1], d, l * e.largura / 2)
				if c.regiao.altura(p.x, p.z) > p.y + 0.06:
					fura.append([i, p])
			d += 4.0
	_confere(fura.is_empty(), "o mato não fura o asfalto", "%d pontos %s" % [fura.size(), fura.slice(0, 3)])

func _raio(de: Vector3, ate: Vector3, camada := 1) -> Dictionary:
	return jogo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, camada))

func _portas() -> void:
	## Na frente de cada porta há chão, na altura dela.
	var ruins := []
	var viu := 0
	for k in range(0, c.regiao.lotes.size(), 9):
		var l: Dictionary = c.regiao.lotes[k]
		c.pedacos.garantir(l.em, 12.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var p: Vector3 = l.em + Basis(Vector3.UP, l.giro) * Vector3(0, 0, l.fundo / 2 + 0.45)
		var h := _raio(p + Vector3(0, 1.6, 0), p - Vector3(0, 4, 0))
		if not h.is_empty() and h.position.y - l.em.y > 1.0:  # balcão de boteco: olha do lado dele
			p += Basis(Vector3.UP, l.giro) * Vector3(l.frente * 0.42, 0, 0)
			h = _raio(p + Vector3(0, 1.6, 0), p - Vector3(0, 4, 0))
		viu += 1
		if h.is_empty() or absf(h.position.y - l.em.y) > (0.9 if l.bairro == "Morro" else 0.75):
			ruins.append([l.n, l.bairro, l.em, h.get("position", Vector3.ZERO).y - l.em.y])
	_confere(ruins.is_empty(), "porta não fica enterrada nem no ar", "%d vistas, ruins: %s" % [viu, ruins.slice(0, 5)])

func _ancoras() -> void:
	var presas := []
	var falta := []
	for n in JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade.json")).ancoras:
		if not c.dados_json.ancoras.has(n):
			falta.append(n)
	for n in c.dados_json.ancoras:
		c.pedacos.garantir(c.pontos[n], 30.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if not _livre_em(c.pontos[n]):
			var f := PhysicsShapeQueryParameters3D.new()
			f.shape = SphereShape3D.new()
			f.shape.radius = 0.3
			f.collision_mask = 17
			f.transform.origin = c.pontos[n] + Vector3(0, 0.9, 0)
			presas.append([n, c.pontos[n], jogo.get_world_3d().direct_space_state.intersect_shape(f, 1).map(func(x): return x.collider.shape_owner_get_owner(x.shape).position)])
	_confere(falta.is_empty(), "todo lugar das missões tem o seu na região", falta)
	_confere(presas.is_empty(), "ninguém nasce dentro de parede", presas)
	# as cenas filmam em volta: até 5 m de lado e de frente, sem parede
	var apertadas := []
	for id in Partida.cenas:
		var n: String = Partida.cenas[id].ancora
		if not c.dados_json.ancoras.has(n) or n in apertadas:
			continue
		c.pedacos.garantir(c.pontos[n], 30.0)
		await get_tree().physics_frame
		for plano in Partida.cenas[id].planos:
			for q in [plano.get("de"), plano.get("ate")]:
				if q != null and not _livre_em(c.pontos[n] + Vector3(q[0], maxf(0.0, q[1] - 0.9), q[2])) and not n in apertadas:
					apertadas.append(n)
	_confere(apertadas.is_empty(), "há lugar para a câmera de cada cena", apertadas)
	var a := c.pontos
	_confere(_pela_rua(a["praca"], a["atacadao"]) < 1300.0, "dá para ir da praça ao Atacadão no tempo da Regra 67", "%.0f m" % _pela_rua(a["praca"], a["atacadao"]))

func _pela_rua(de: Vector3, ate: Vector3) -> float:
	return Rotas.comprimento(c.rotas.caminho(de, ate))

func _mapa() -> void:
	var tipos := {}
	for f in c.formas:
		tipos[f[2]] = tipos.get(f[2], 0) + 1
	_confere(tipos.get("terra", 0) > 0 and tipos.get("agua", 0) > 1 and tipos.get("parque", 0) > 2 and tipos.get("predio", 0) == c.regiao.lotes.size(), "o mapa tem terra, água, parque e prédio", tipos)
	_confere(c.bairros.size() >= 8 and c.lugares.size() >= 10 and c.bairro(c.pontos["mercado"]) == "Centro" and c.bairro(c.pontos["praca"]) == "Praça do Palanque", "os bairros têm nome", c.bairro(c.pontos["mercado"]))

func _loja_de_armas() -> void:
	## O terreno da outra frente: plano, com piso e sem nada em cima.
	var r: Array = c.reservas["loja_armas"]
	c.pedacos.garantir(Vector3(r[0], 0, r[1]), 20.0)
	await _espera(0.1)
	var loja: Array = jogo.find_children("*", "LojaArmas", true, false)
	_confere(loja.size() == 1 and Vector2(loja[0].global_position.x - r[0], loja[0].global_position.z - r[1]).length() < 0.5, "a loja de armas está no terreno dela", loja)
	var corpos: Array = loja[0].find_children("*", "CollisionObject3D", true, false).map(func(x): return [x, x.collision_layer])
	for x in corpos:  # tira a loja da frente do raio para medir o chão
		x[0].collision_layer = 0
	await _espera(0.1)
	var y := []
	for u in [-0.45, -0.2, 0.0, 0.2, 0.45]:
		for v in [-0.45, 0.0, 0.45]:
			var p := Vector3(r[0], 0, r[1]) + Basis(Vector3.UP, deg_to_rad(r[2])) * Vector3(r[3] * u, 0, r[4] * v)
			y.append(_raio(p + Vector3(0, 9, 0), p - Vector3(0, 3, 0)).get("position", Vector3(0, -99, 0)).y)
	for x in corpos:
		x[0].collision_layer = x[1]
	_confere(y.max() - y.min() < 0.05 and y.max() < 0.3, "o terreno da loja de armas está livre e plano", "%.2f a %.2f" % [y.min(), y.max()])

func _sobe_meio_fio() -> void:
	## Do asfalto, andando reto para a calçada: sobe o meio-fio sem pular.
	var p := jogo.jogador
	var subiu := 0
	var vezes := 0
	var ruins := []
	for k in c.planta.ladrilhos.keys():
		var q: Dictionary = c.planta.ladrilhos[k]
		if vezes >= 12 or not q.has("calcada"):
			continue
		var x: Array = q.calcada[0]
		var d: PackedFloat32Array = c.dados.slice(x[0], x[0] + x[1] * 8)
		var i: int = 8 * (int(x[1]) / 2)
		if d.size() < i + 8 or d[i + 6] < 0.14:  # só onde há meio-fio de verdade, fora das rampas
			continue
		var b := Vector3(d[i], d[i + 1], d[i + 2])
		var n := Vector3(d[i + 3], 0, d[i + 4])
		c.pedacos.garantir(b, 40.0)
		await _espera(0.2)
		var h := _raio(b - n * 2.0 + Vector3(0, 3, 0), b - n * 2.0 - Vector3(0, 3, 0))
		if h.is_empty():
			continue
		vezes += 1
		_limpar_rua(b, 25.0)  # um carro passando na frente empurra o teste
		p.global_position = h.position + Vector3(0, 0.1, 0)
		p.velocity = Vector3.ZERO
		await _espera(0.3)
		p.comando.olhar = atan2(-n.x, -n.z)
		p.comando.mover = Vector2(0, 1)
		var alto := -INF
		for f in 150:
			await _espera(1.0 / 60.0)
			if (p.global_position - b).dot(n) > 0.5:
				alto = maxf(alto, p.global_position.y - b.y)
		p.comando.mover = Vector2.ZERO
		if alto > 0.1:
			subiu += 1
		else:
			ruins.append([b.snappedf(0.1), snappedf((p.global_position - b).dot(n), 0.01)])
	_confere(vezes >= 8 and subiu >= vezes - 1, "sobe do asfalto para a calçada sem pular", "%d de %d; %s" % [subiu, vezes, ruins.slice(0, 4)])

func _anda_na_calcada() -> void:
	## Dá a volta no quarteirão pela calçada, dobrando as esquinas, sem cair nem travar.
	var perto := []   # a volta que passa mais perto da praça
	for k in c.planta.ladrilhos.values():
		for x in k.get("calcada", []):
			var d: PackedFloat32Array = c.dados.slice(x[0], x[0] + x[1] * 8)
			for i in range(0, d.size(), 8):
				perto.append([Vector2(d[i] - 185.0, d[i + 2] - 100.0).length(), Vector3(d[i] + d[i + 3] * 2.35, d[i + 1] + Vias.MEIO_FIO, d[i + 2] + d[i + 4] * 2.35),
						Vector3(d[i] + d[i + 3] * 1.0, d[i + 1] + Vias.MEIO_FIO, d[i + 2] + d[i + 4] * 1.0)])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	# cada ponto da volta vem com o seu par rente à outra borda, por onde se contorna uma mesa de bar
	var pares: Array = perto.slice(0, 900).map(func(x): return [x[1], x[2]])
	perto = pares.map(func(x): return x[0])
	var p := jogo.jogador
	_por(perto[0])
	c.pedacos.garantir(perto[0], 90.0)
	await _espera(0.3)
	var andou := 0.0
	var caiu := 0
	var t := 0.0
	var ant := p.global_position
	var rumo := Vector3.ZERO
	var preso := 0.0    # parado contra algo da calçada
	var borda := 0      # 1: contornando pela outra borda
	var desvio := 0.0   # quanto falta andar por ela
	var recua := 0.0
	while t < 60.0 and andou < 110.0:
		var onde := p.global_position
		pares = pares.filter(func(x): return Vector2(x[0].x - onde.x, x[0].z - onde.z).length() > 1.0 and Vector2(x[1].x - onde.x, x[1].z - onde.z).length() > 1.0)
		var alvo := Vector3.INF
		var nota := 6.0
		for x in pares:  # o mais perto, sem dar meia-volta
			var q: Vector3 = x[borda]
			var l := (q - onde) * Vector3(1, 0, 1)
			var n := l.length() - 2.5 * l.normalized().dot(rumo)
			if l.length() < 6.0 and n < nota:
				nota = n
				alvo = q
		if alvo == Vector3.INF:
			break
		rumo = rumo.lerp(((alvo - onde) * Vector3(1, 0, 1)).normalized(), 0.2)
		var d := alvo - p.global_position
		p.comando.olhar = atan2(-d.x, -d.z)
		p.comando.mover = Vector2(0, -1 if recua > 0.0 else 1)  # recua um passo antes de contornar
		recua -= 1.0 / 60.0
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
		var passo := Vector2(p.global_position.x - ant.x, p.global_position.z - ant.z).length()
		andou += passo
		desvio -= passo
		if borda == 1 and desvio <= 0.0:
			borda = 0
		preso = preso + 1.0 / 60.0 if passo < 0.01 else 0.0
		if preso > 0.4:  # empacou: troca de borda por uns metros, como quem contorna
			borda = 1 - borda
			desvio = 7.0
			preso = -0.5
			recua = 0.35
		ant = p.global_position
		caiu += int(p.global_position.y < c.ruas.perto(p.global_position, 20.0).em.y - 0.1)
	p.comando.mover = Vector2.ZERO
	_confere(andou > 60.0 and t < 60.0 and caiu == 0, "dá para dobrar a esquina pela calçada", "%.0f m em %.0f s, parou em %s, esbarra em %s" % [andou, t, p.global_position, _esbarra(p)])

func _luzes() -> void:
	_confere(c.postes.size() > 400 and c.postes[0].y - c.regiao.altura(c.postes[0].x, c.postes[0].z) > 5.0, "há poste pela região toda", c.postes.size())
	var antes := jogo.ceu.hora
	jogo.ceu.hora = 21.5
	_por(c.pontos["mercado"])
	await _espera(0.5)
	_confere(c._luzes.any(func(l): return l.visible and l.light_energy > 1.0 and l.global_position.distance_to(jogo.jogador.global_position) < 60.0), "o poste acende de noite")
	jogo.ceu.hora = antes
	var mudou := 0
	var erros := 0
	var ult := {}
	for q in 26:
		await _espera(0.8)
		for k in range(0, c.vias.luzes.size(), 9):
			var l: Array = c.vias.luzes[k]
			var verde: bool = c.vias.cores.get_pixel(k, 2).g > 0.5
			var fechado: bool = c.vias.cores.get_pixel(k, 0).r > 0.5
			erros += int(verde and fechado)
			if verde != c.ruas.aberto(l[2]):
				await _espera(0.15)
				erros += int((c.vias.cores.get_pixel(k, 2).g > 0.5) != c.ruas.aberto(l[2]))
			mudou += int(ult.has(k) and ult[k] != verde)
			ult[k] = verde
	_confere(mudou > 10 and erros == 0, "semáforo troca junto com o trânsito", "%d trocas, %d erros" % [mudou, erros])

func _carro_na_frente(x: Carro) -> Carro:
	## Outro carro do trânsito colado na frente deste, até 7 m.
	for o: Carro in get_tree().get_nodes_in_group("carros"):
		var d := o.global_position - x.global_position
		if o != x and d.length() < 7.0 and d.normalized().dot(-x.global_basis.z) > 0.6:
			return o
	return null

func _da_uma_volta() -> void:
	## Um carro com Comando faz um passeio pela cidade: colégio, centro, conjunto, morro e rodovia.
	var nos := []
	for n in [[227, 0], [227, 31], [260, 98], [255, 200], [316, 212], [357, 310], [237, 281], [113, 265], [42, 276], [47, 85], [152, 102], [375, 88], [451, 77], [535, 129], [553, 176], [442, 250], [340, 156]]:
		var melhor := 0
		for k in c.ruas.nos.size():
			if Vector2(c.ruas.nos[k].x - n[0], c.ruas.nos[k].z - n[1]).length() < Vector2(c.ruas.nos[melhor].x - n[0], c.ruas.nos[melhor].z - n[1]).length():
				melhor = k
		nos.append(melhor)
	var vai := []
	for k in nos.size() - 1:
		vai.append_array(_caminho(nos[k], nos[k + 1], vai[-1] if not vai.is_empty() else []))
	var ini := c.ruas.ponto(vai[0], 6.0, c.ruas.trechos[vai[0][0]].faixa)
	c.pedacos.garantir(ini, 60.0)
	var frente := c.ruas.direcao(vai[0], 6.0)
	var x := jogo.transito.criar("hatch", ini + Vector3(0, 0.3, 0), atan2(-frente.x, -frente.z))
	x.ligado = true
	_por(ini + Vector3(0, 0, 0))
	jogo.jogador.process_mode = Node.PROCESS_MODE_DISABLED
	jogo.jogador.collision_layer = 0
	var linha := _faixa(vai)
	var k := 0
	var t := 0.0
	var parado := 0.0
	var fila := 0.0
	var andou := 0.0
	while k < linha.size() - 1 and t < 420.0 and parado < 6.0:
		while k < linha.size() - 1 and Vector2(linha[k].x - x.global_position.x, linha[k].z - x.global_position.z).length() < 4.5:
			k += 1
		var a: Vector3 = linha[mini(k + 5, linha.size() - 1)] - linha[k]
		var b: Vector3 = linha[k] - linha[maxi(k - 2, 0)]
		jogo.transito._mirar(x, linha[k], 9.0 if a.normalized().dot(b.normalized()) > 0.93 else 5.0, x.comando)
		jogo.jogador.global_position = x.global_position + Vector3(0, 6, 0)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
		andou += absf(x.velocidade) / 60.0
		var na_frente := _carro_na_frente(x)
		if na_frente and absf(x.velocidade) < 2.0:  # parado ou empurrando, atrás de outro carro (ônibus no ponto, sinal) é trânsito, não buraco do mapa
			fila += 1.0 / 60.0
			if fila > 8.0:  # cansou de esperar: tira ele, como _limpar_rua
				jogo.transito.largar(na_frente)
				na_frente.free()
				fila = 0.0
		else:
			fila = 0.0
			parado = parado + 1.0 / 60.0 if absf(x.velocidade) < 0.5 else 0.0
	jogo.jogador.process_mode = Node.PROCESS_MODE_INHERIT
	jogo.jogador.collision_layer = 2
	_confere(k >= linha.size() - 1 and andou > 1200.0, "carro dá a volta na cidade sem prender", "%d ruas, ponto %d de %d, %.0f m em %.0f s, em %s, esbarra em %s" % [vai.size(), k, linha.size(), andou, t, x.global_position, _esbarra(x)])
	x.queue_free()

func _faixa(vai: Array) -> Array:
	## Os pontos da mão direita, com a esquina em curva, de 2 em 2 metros.
	var r := []
	for i in vai.size():
		var s: Array = vai[i]
		var e: Dictionary = c.ruas.trechos[s[0]]
		var a := minf(c.vias._boca(s), e.comp * 0.45)
		var b: float = e.comp - minf(c.vias._boca([s[0], -s[1]]), e.comp * 0.45)
		var ini := c.ruas.ponto(s, a, e.faixa)
		if not r.is_empty():
			var ult: Vector3 = r[-1]
			var v := c.ruas.direcao(vai[i - 1], c.ruas.trechos[vai[i - 1][0]].comp)
			var u := c.ruas.direcao(s, a)
			var q := (ult + ini) / 2
			if absf(v.cross(u).y) > 0.2:  # onde as duas mãos se cruzam
				var w := ini - ult
				q = ult + v * (w.cross(u).y / v.cross(u).y)
			for k in range(1, 6):
				r.append(ult.lerp(q, k / 6.0).lerp(q.lerp(ini, k / 6.0), k / 6.0))
		var d := a
		while d < b:
			r.append(c.ruas.ponto(s, d, e.faixa))
			d += 2.0
	return r

func _caminho(de: int, ate: int, veio: Array) -> Array:
	## Sentidos de um cruzamento a outro, sem voltar por onde veio.
	var fila := [[0.0, de, []]]
	var visto := {}
	while not fila.is_empty():
		fila.sort_custom(func(a, b): return a[0] < b[0])
		var x: Array = fila.pop_front()
		if x[1] == ate:
			return x[2]
		if visto.has(x[1]):
			continue
		visto[x[1]] = true
		for s in c.ruas.saem[x[1]]:
			if x[2].is_empty() and not veio.is_empty() and s[0] == veio[0]:
				continue
			fila.append([x[0] + c.ruas.trechos[s[0]].comp, c.ruas.destino(s), x[2] + [s]])
	return []

func _ponte() -> void:
	## Carro de lado, no limite, não passa do guarda-corpo.
	var p := c.ruas.ponto([2, 1], 420.0, 3.0)
	c.pedacos.garantir(p, 60.0)
	_por(p)
	await _espera(0.2)
	var v := c.ruas.direcao([2, 1], 420.0)
	var fora := (v + v.cross(Vector3.UP) * 0.8).normalized()
	var x := jogo.transito.criar("hatch", p + Vector3(0, 0.3, 0), atan2(-fora.x, -fora.z))
	x.ligado = true
	for k in 240:
		x.comando.mover = Vector2(0, 1)
		await _espera(1.0 / 60.0)
	_confere(x.global_position.y > 2.0 and x.global_position.distance_to(p) > 4.0, "o guarda-corpo segura o carro na ponte", x.global_position)
	x.queue_free()

func _tempo_de_montar() -> void:
	var pior := 0.0
	var soma := 0.0
	var n := 0
	var qual := ""
	var susto := 0.0
	for p: Vector3 in [Vector3(170, 0, 60), Vector3(300, 0, 300), Vector3(500, 0, 230), Vector3(-30, 0, -30), Vector3(40, 0, 290), Vector3(640, 0, -430), Vector3(1500, 0, 230), Vector3(900, 0, -650), Vector3(460, 0, 80)]:
		var k := CidadeNova.ladrilho(p)
		var de := Time.get_ticks_usec()
		var no := c._ladrilho(k, Rect2(k.x * CidadeNova.LADO, k.y * CidadeNova.LADO, CidadeNova.LADO, CidadeNova.LADO))
		var ms := (Time.get_ticks_usec() - de) / 1000.0
		add_child(no)
		for x: Callable in no.get_meta("depois"):
			de = Time.get_ticks_usec()
			x.call()
			susto = maxf(susto, (Time.get_ticks_usec() - de) / 1000.0)
		no.free()
		soma += ms
		n += 1
		if ms > pior:
			pior = ms
			qual = str(k)
	_confere(pior < 400.0, "ladrilho se monta depressa", "média %.0f ms, pior %.0f ms em %s" % [soma / n, pior, qual])
	_confere(susto < 60.0, "nenhuma malha sozinha engasga o quadro", "a maior levou %.1f ms" % susto)

# ---------- fotos ----------

func _fotos() -> void:
	## [nome, de onde, para onde, hora, campo de visão]
	var l := [
		["quebrada", Vector3(487, 2.6, 96.5), Vector3(430, 5.6, 63), 17.2, 62],
		["rua", Vector3(283, 2.6, 290), Vector3(330, 4.0, 302), 16.2, 62],
		["aerea", Vector3(80, 120, 560), Vector3(300, 0, 250), 16.6, 60],
		["praia", Vector3(1470, 3.4, 489), Vector3(1540, 2.0, 516), 17.3, 62],
		["morro", Vector3(-30, 3.0, 118), Vector3(-52, 32, 20), 16.0, 65],
		["praca", Vector3(311, 3.6, 197), Vector3(298, 2.4, 172), 16.0, 65],
		["centro", Vector3(376, 3, 233), Vector3(330, 6, 212), 15.0, 65],
		["noite", Vector3(212, 2.6, 98), Vector3(250, 3.5, 99), 20.5, 62],
		["ponte", Vector3(640, 26, 230), Vector3(850, 14, 190), 16.6, 60],
		["campo", Vector3(410, 7, 472), Vector3(448, 1, 440), 16.0, 65],
		["vila", Vector3(150, 2.6, 102), Vector3(100, 5, 93), 15.5, 65],
		["portao", Vector3(232, 4, 16), Vector3(200, 3, -30), 15.5, 70],
		["canal", Vector3(146, 5, 380), Vector3(150, -1.5, 420), 15.5, 65],
		["viela", Vector3(-7.5, 34, 22), Vector3(-7, 36, -8), 15.5, 70],
		["esquina", Vector3(219, 9, 111), Vector3(209, 0, 100), 14.0, 65],
		["posto", Vector3(470, 4, 98), Vector3(487, 3, 70), 16.5, 65],
		["nova", Vector3(1518, 3, 266), Vector3(1455, 10, 272), 15.0, 65],
		["interior", Vector3(607, 34, -440), Vector3(640, 32, -432), 16.0, 65],
		["serra", Vector3(700, 95, -300), Vector3(1000, 60, -560), 16.0, 60],
		["estacao", Vector3(24, 7, 214), Vector3(50, 2, 196), 16.0, 65],
		["hospital", Vector3(405, 5, 530), Vector3(424, 6, 500), 16.0, 65],
		["lago", Vector3(222, 4, 513), Vector3(196, 0.5, 490), 16.0, 65],
		["cemiterio", Vector3(437, 5, -425), Vector3(430, 2, -455), 21.0, 65],
		["atacadao", Vector3(1300, 4, 123), Vector3(1298, 4, 90), 16.0, 75],
		["fliperama", Vector3(456, 3, 262), Vector3(472, 5, 240), 19.2, 70],
		["viaduto", Vector3(462, 16, 60), Vector3(420, 8, 90), 16.0, 65],
		["conjunto", Vector3(47, 3, 330), Vector3(56, 5, 365), 15.0, 70],
		["quadra", Vector3(80, 6, 172), Vector3(44, 1, 150), 15.0, 65],
		["represa", Vector3(1120, 70, -290), Vector3(1126, 34, -410), 16.0, 65],
		["porto", Vector3(1560, 8, 90), Vector3(1590, 4, 50), 15.0, 65],
		["hosp_velho", Vector3(812, 5, -560), Vector3(808, 6, -590), 21.0, 65],
	]
	var f := _fatia()
	jogo.tela.visible = false
	jogo.local.set_process(false)
	jogo.jogador.visible = false
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	var cam := jogo.local.camera
	for i in l.size():
		if i % f[1] != f[0] - 1:
			continue
		var x: Array = l[i]
		jogo.ceu.hora = x[3]
		_por(x[2] if x[0] != "aerea" else Vector3(250, 0, 300))
		c.pedacos.garantir(x[1], 520.0)
		await _espera(0.3)
		cam.fov = x[4]
		var de: Vector3 = x[1]
		var ate: Vector3 = x[2]
		if de.y < 10.0:  # rente ao chão: a altura conta dali
			ate.y += c.chao(de.x, de.z)
			de.y += c.chao(de.x, de.z)
		cam.global_position = de
		cam.look_at(ate)
		RenderingServer.render_loop_enabled = true
		for k in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://testes/fotos/q_%s.png" % x[0])
		var n := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		_confere(n > 50 and n < 1500, "peso: " + x[0], "%d desenhos" % n)
		print("PESO ", x[0], " ", n, " desenhos, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " mil triângulos")
		RenderingServer.render_loop_enabled = false

func _atravessa() -> void:
	## Atravessa ruas a pé, de calçada a calçada, em lugares sorteados. Poste, árvore e banco no
	## caminho barram de verdade, então algumas falham; parede invisível ou meio-fio alto, não.
	var p := jogo.jogador
	var ruins := []
	var n := 0
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for k in 40:
		var i := r.randi_range(0, c.ruas.trechos.size() - 1)
		var e: Dictionary = c.ruas.trechos[i]
		if e.get("ponte", false) or e.tipo in ["rodovia"] or e.comp < 30.0:
			continue
		var d: float = r.randf_range(10.0, e.comp - 10.0)
		var meio: float = e.largura / 2.0
		var de := c.ruas.ponto([i, 1], d, meio + 1.6)
		var ate := c.ruas.ponto([i, 1], d, -(meio + 1.6))
		c.pedacos.garantir(de, 40.0)
		await _espera(0.15)
		var h := _raio(de + Vector3(0, 4, 0), de - Vector3(0, 4, 0))
		if h.is_empty():
			continue
		_limpar_rua(de, 30.0)
		n += 1
		p.global_position = h.position + Vector3(0, 0.1, 0)
		p.velocity = Vector3.ZERO
		await _espera(0.2)
		var t := 0.0
		var dir := (ate - de) * Vector3(1, 0, 1)
		var total := dir.length()
		dir = dir.normalized()
		p.comando.olhar = atan2(-dir.x, -dir.z)
		p.comando.mover = Vector2(0, 1)
		var parado := 0.0
		var ant := p.global_position
		while t < 10.0 and (p.global_position - de).dot(dir) < total:
			await _espera(1.0 / 60.0)
			t += 1.0 / 60.0
			parado = parado + 1.0 / 60.0 if p.global_position.distance_to(ant) < 0.01 else 0.0
			ant = p.global_position
			if parado > 1.0:
				break
		p.comando.mover = Vector2.ZERO
		if (p.global_position - de).dot(dir) < total - 0.3:
			ruins.append([i, e.tipo, p.global_position.snappedf(0.1), snappedf((p.global_position - de).dot(dir), 0.1), snappedf(total, 0.1), _esbarra(p)])
	_confere(n >= 20 and ruins.size() <= n / 6, "atravessa a rua a pé, de calçada a calçada", "%d de %d; %s" % [n - ruins.size(), n, ruins.slice(0, 4)])
