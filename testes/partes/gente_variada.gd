extends ParteRobo
## A gente da rua: ninguém igual ao vizinho, criança e idoso conforme a hora, e o que cada um faz
## (anda junto, para para conversar, senta, olha o celular, reclama do esbarrão e do carro que passa raspando).
## Com "-- fotos gente_variada", tira as fotos testes/fotos/gente_*.png.

func _init() -> void:
	ordem = 15

func jogar() -> void:
	if fotos:
		await _fotos()
		return
	_dados()
	_malhas_novas()
	await _variedade()
	await _horario()
	await _comportamentos()
	await _esbarrao()
	await _carro_passando()

func _perto_de(p: Vector3, n: int) -> Array:
	var l: Array = jogo.gente.lista.filter(func(g): return is_instance_valid(g.no) and not g.get("visual", {}).is_empty())
	l.sort_custom(func(a, b): return a.no.global_position.distance_to(p) < b.no.global_position.distance_to(p))
	return l.slice(0, n)

func _dados() -> void:
	_confere(GenteVisual.chance("crianca", 3.0) == 0.0 and GenteVisual.chance("crianca", 12.5) > GenteVisual.chance("crianca", 21.0) * 3.0 and GenteVisual.chance("idoso", 9.0) > GenteVisual.chance("idoso", 21.0),
		"rotina diz quando sai criança e idoso", "criança 12h30 %.2f, 21h %.2f; idoso 9h %.2f" % [GenteVisual.chance("crianca", 12.5), GenteVisual.chance("crianca", 21.0), GenteVisual.chance("idoso", 9.0)])
	var faltam := []
	for g in ["escuro", "castanho", "claro", "grisalho"]:
		for i in 17:
			if not ResourceLoader.exists(GenteVisual.ROSTO % [g, i]):
				faltam.append("%s_%d" % [g, i])
	_confere(faltam.is_empty(), "os rostos desenhados existem", faltam.slice(0, 4))

func _malhas_novas() -> void:
	## 200 pessoas sorteadas: quantos jeitos de cada coisa, e quanto custa montar.
	var conta := {}
	var assin := {}
	for k in ["idade", "forma", "corte", "cima", "baixo", "pe", "chapeu", "cabelo", "pele", "rosto"]:
		conta[k] = {}
	var leva := {}
	for i in 200:
		var v := GenteVisual.sortear(9000 + i)
		assin[GenteVisual.assinatura(v)] = true
		for k in conta:
			conta[k][str(v[k])] = true
		for x in v.leva:
			leva[x] = true
	var resumo := {}
	for k in conta:
		resumo[k] = conta[k].size()
	_confere(assin.size() >= 195 and resumo.cima >= 8 and resumo.baixo >= 5 and resumo.corte >= 5 and resumo.chapeu >= 4 and resumo.pele >= 7 and resumo.rosto >= 25 and resumo.pe >= 4 and leva.size() >= 7,
		"200 sorteados saem diferentes", "%d visuais; %s; leva %s" % [assin.size(), resumo, leva.keys()])
	var t0 := Time.get_ticks_usec()
	var antes := GenteVisual.montadas
	var nos := []
	for i in 30:
		nos.append(GenteVisual.montar(GenteVisual.sortear(77000 + i)))
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / 30.0
	var malhas := 0
	var certas := 0
	for n: Node3D in nos:
		var m := n.find_children("*", "MeshInstance3D", true, false)
		malhas += m.size()
		certas += int(m.size() == 11 and m.all(func(x): return x.mesh is ArrayMesh and x.mesh.get_surface_count() == 1))
		n.free()
	_confere(certas == 30, "cada pessoa continua com 11 malhas de um desenho só", "%d de 30 certas, %.1f ms cada, %d malhas novas" % [certas, ms, GenteVisual.montadas - antes])
	antes = GenteVisual.montadas
	t0 = Time.get_ticks_usec()
	for i in 30:  # as mesmas pessoas de novo: tudo já está feito e se reparte
		GenteVisual.montar(GenteVisual.sortear(77000 + i)).free()
	_confere(GenteVisual.montadas == antes, "quem se repete reaproveita as malhas", "%d malhas novas, %.1f ms cada" % [GenteVisual.montadas - antes, (Time.get_ticks_usec() - t0) / 1000.0 / 30.0])
	var c := GenteVisual.sortear(5, {"idade": "crianca"})
	var i := GenteVisual.sortear(6, {"idade": "idoso"})
	var e := GenteVisual.sortear(7, {"escola": true})
	_confere(c.altura < 0.85 and i.cabelo in ["branco", "grisalho", "castanho"] and e.cima == "uniforme" and "mochila" in e.leva, "criança é baixa, idoso tem cabelo branco e aluno vai de uniforme e mochila")

func _variedade() -> void:
	var c := jogo.cidade
	jogo.ceu.hora = 10.0
	_por(c.pontos["praca_nova"] if c.pontos.has("praca_nova") else c.pontos["praca"])
	await _espera(10.0)
	var l := _perto_de(jogo.jogador.global_position, 20)
	var assin := {}
	var iguais := []
	for a in l:
		assin[a.no.get_meta("assinatura")] = true
		for b in l:
			if a != b and a.no.global_position.distance_to(b.no.global_position) < 4.0 and a.no.get_meta("assinatura") == b.no.get_meta("assinatura"):
				iguais.append(a.no.get_meta("assinatura"))
	_confere(l.size() >= 15 and assin.size() >= l.size() - 1 and iguais.is_empty(), "na praça, 20 pessoas com visuais diferentes e nenhum vizinho igual", "%d pessoas, %d visuais, %d pares iguais" % [l.size(), assin.size(), iguais.size()])
	var malhas := {}
	var total := 0
	for g in jogo.gente.lista:
		for m: MeshInstance3D in g.no.find_children("*", "MeshInstance3D", true, false):
			malhas[m.mesh] = true
			total += 1
	print("    %d pessoas na rua, %d malhas em uso, %d diferentes" % [jogo.gente.lista.size(), total, malhas.size()])
	_confere(jogo.gente.lista.all(func(g): return g.no.find_children("*", "MeshInstance3D", true, false).size() <= 13), "gente da rua não ganhou nó a mais (peso)")

func _horario() -> void:
	var idades := {}
	for g in jogo.gente.lista:
		var v: Dictionary = g.get("visual", {})
		if not v.is_empty():
			idades[v.idade] = idades.get(v.idade, 0) + 1
	_confere(idades.get("idoso", 0) >= 1 and idades.get("adulto", 0) + idades.get("jovem", 0) > idades.get("crianca", 0) + idades.get("idoso", 0), "de manhã tem idoso, e jovem e adulto são a maioria", idades)
	# saída da aula no portão do colégio
	var c := jogo.cidade
	jogo.ceu.hora = 12.2
	_por(c.pontos["portao_colegio"] + Vector3(0, 0, 3))
	await _espera(14.0)
	var alunos := 0
	var criancas := 0
	for g in jogo.gente.lista:
		var v: Dictionary = g.get("visual", {})
		alunos += int(v.get("cima", "") == "uniforme")
		criancas += int(v.get("idade", "") == "crianca")
	_confere(alunos >= 3 and criancas >= 4, "na saída do colégio tem aluno de uniforme e criança na rua", "%d de uniforme, %d crianças em %d" % [alunos, criancas, jogo.gente.lista.size()])

func _comportamentos() -> void:
	var c := jogo.cidade
	var ge := jogo.gente
	jogo.ceu.hora = 17.5
	_por(c.pontos["praca_nova"] if c.pontos.has("praca_nova") else c.pontos["praca"])
	var viu := {}
	var idades := {}
	for k in 30:
		await _espera(0.5)
		for g in ge.lista:
			var idade: String = g.get("visual", {}).get("idade", "")
			if not g.has("escola") and idade != "":
				if not idades.has(idade):
					idades[idade] = {}
				idades[idade][g.no] = true
			if g.anim.celular > 0.5 and g.fixo.is_empty():
				viu.celular = true
			if g.has("par"):
				viu.dupla = true
			if not g.fixo.is_empty() and g.fixo.senta:
				viu.sentado = true
			if g.anim.andar == "anda_formal" and g.fixo.is_empty():
				viu.formal = true
		if viu.size() == 4 and idades.get("crianca", {}).size() > 0 and k > 10:
			break
	_confere(idades.get("crianca", {}).size() >= 1 and idades.get("idoso", {}).size() >= 1, "no fim da tarde tem criança e idoso na rua", idades.keys().map(func(i): return "%s %d" % [i, idades[i].size()]))
	_confere(viu.has("sentado") and viu.size() >= 3 and ge.duplas > 0, "na rua movimentada tem quem senta, anda junto, olha o celular e anda de outro jeito", "%s, %d duplas saíram" % [viu.keys(), ge.duplas])
	var l := ge.na_calcada(jogo.jogador.global_position + Vector3(3, 0, 0))
	# idoso anda com passo formal, mais devagar; a dupla anda lado a lado
	var velho: Dictionary = ge._novo(l[0], l[1], "gente_1", 0.0, {"idade": "idoso"})
	_confere(velho.anim.andar == "anda_formal" and velho.v < 1.0 and velho.anim.passada < 0.9, "idoso anda devagar, de passo curto e formal", "%s, %.2f m/s" % [velho.anim.andar, velho.v])
	velho.some = true
	var um: Dictionary = ge._novo(l[0], l[1], "gente_1", 0.0, {"idade": "adulto"})
	ge._junto(um)
	var outro := ge._dele(um, "par")
	var saiu: Vector3 = um.no.global_position
	var longe := 0.0
	for k in 40:
		await _espera(0.1)
		if not outro.is_empty() and is_instance_valid(outro.no):
			longe = maxf(longe, um.no.global_position.distance_to(outro.no.global_position))
	_confere(not outro.is_empty() and um.has("par") and longe < 1.6 and um.no.global_position.distance_to(saiu) > 2.0, "a dupla anda junta, lado a lado", "até %.1f m um do outro, andaram %.1f m" % [longe, um.no.global_position.distance_to(saiu)])
	# dois vindo um na direção do outro pela mesma calçada
	_limpar_rua(ge.trama.calcada(l[0].x, l[0].y, l[1]), 35.0)  # carro passando assusta e acaba a conversa
	var t: Dictionary = Rotina.dados().tipos
	var era: float = t.papo
	t.papo = 1.0  # aqui o encontro vira conversa, para não depender da sorte
	var antes := ge.papos
	var a: Dictionary = ge.criar(l[0], l[1] - 2.5, "gente_1", 0.0).get_meta("gente")
	var b: Dictionary = ge.criar(l[0], l[1] + 2.5, "gente_1", 0.0).get_meta("gente")
	for x in [[a, 1.0], [b, -1.0]]:
		x[0].sent = x[1]
		x[0].para = 0.0
		x[0].v = 1.2
		x[0].beira = 0.3
		x[0].olha_celular = false  # quem olha o celular não para para conversar
	for k in 80:
		await _espera(0.1)
		if a.has("papo_com"):
			break
	t.papo = era
	if not a.has("papo_com") and not b.has("papo_com"):
		for x in [a, b]:
			print("    sem conversa: a %.1f m, livre %s, perto %s vai %d cruza %s medo %.1f conversou %s celular %s fixo %s some %s para %.1f s %.1f q %s" % [a.no.global_position.distance_to(b.no.global_position), ge._livre(x), x.perto, x.vai.size(), not x.cruza.is_empty(), x.medo, x.get("conversou", false), x.get("olha_celular", false), not x.fixo.is_empty(), x.get("some", false), x.para, x.s, x.q])
	if not a.has("papo_com") and b.has("papo_com"):  # se um terceiro passou na hora, vale o outro
		a = b
	var com := ge._dele(a, "papo_com")
	_confere(ge.papos > antes and not com.is_empty() and com.get("papo_com") == a.no, "dois que se cruzam param para conversar", "%d conversas" % (ge.papos - antes))
	var de: Vector3 = a.no.global_position
	await _espera(1.5)
	com = ge._dele(a, "papo_com")
	_confere(not com.is_empty() and a.no.global_position.distance_to(de) < 0.9 and a.no.global_position.distance_to(com.no.global_position) < 1.5, "e chegam perto e ficam ali de frente, conversando", "%s, a %.1f m, %s %s" % [a.anim.parado, a.no.global_position.distance_to(com.no.global_position) if not com.is_empty() else -1.0, a.get("por", ""), a.has("papo_com")])
	# quem anda olhando o celular
	var cel := {}
	var tentou := 0
	for k in 150:
		var x: Dictionary = ge._novo(l[0], l[1], "gente_1", 0.0, {"idade": "jovem"})
		tentou += 1
		if x.get("olha_celular", false):
			cel = x
			break
		x.some = true
	if not cel.is_empty():
		cel.para = 0.0
		cel.medo = 0.0
		await _espera(1.5)
	_confere(not cel.is_empty() and cel.anim.celular > 0.9 and "celular" in cel.visual.leva, "tem quem anda olhando o celular, com ele na mão", "%d tentativas, %s" % [tentou, "nenhum" if cel.is_empty() else "celular %.2f, medo %.1f, papo %s" % [cel.anim.celular, cel.medo, cel.has("papo_com")]])
	var vs := {"crianca": [], "idoso": []}
	for g in ge.lista:
		var idade: String = g.get("visual", {}).get("idade", "")
		if vs.has(idade) and not g.has("escola"):
			vs[idade].append(g.v)
	var media := func(x: Array) -> float: return x.reduce(func(m, n): return m + n, 0.0) / maxf(1.0, x.size())
	_confere(vs.idoso.is_empty() or vs.crianca.is_empty() or media.call(vs.idoso) < media.call(vs.crianca), "idoso anda mais devagar que criança", "%.2f contra %.2f m/s" % [media.call(vs.idoso), media.call(vs.crianca)])

func _calmo() -> Dictionary:
	var p := jogo.jogador
	for g in _perto_de(p.global_position, 40):
		if g.fixo.is_empty() and g.vai.is_empty() and g.cruza.is_empty() and g.medo <= 0.0 and not g.has("par") and not g.has("papo_com") and not g.has("escola") \
				and g.get("caido", 0.0) <= 0.0 and g.get("esbarrou_t", 0.0) < Time.get_ticks_msec() / 1000.0 and jogo.gente.lista.all(func(y): return y == g or y.no.global_position.distance_to(g.no.global_position) > 3.0):
			return g
	return {}

func _esbarrao() -> void:
	var g := _calmo()
	_confere(not g.is_empty(), "achou um pedestre calmo para esbarrar")
	if g.is_empty():
		return
	var antes := jogo.gente.reclamaram
	var de: Vector3 = g.no.global_position
	_limpar_rua(de, 15.0)
	var rumo: Vector3 = g.no.global_basis.z  # o boneco olha para +z
	g.para = 1.5
	_por(de + Vector3(rumo.x, 0, rumo.z).normalized() * 0.4 - Vector3(0, 0.15, 0))
	await _espera(0.8)
	_confere(jogo.gente.reclamaram > antes and g.get("esbarrou_t", 0.0) > 0.0 and g.has("olha_para") or g.anim.parado == "nao" or g.anim.parado == "bracos", "esbarrou: o pedestre para, olha e reclama", "reclamou %d, parado '%s'" % [jogo.gente.reclamaram - antes, g.anim.parado])
	_confere(g.no.has_node("fala"), "aparece o que ele disse")
	_por(de + Vector3(0, 0, 12))
	await _espera(0.2)

func _carro_passando() -> void:
	## Carro passa raspando na calçada: quem está ali vira para olhar.
	var tr := jogo.gente.trama
	var g := {}
	for volta in 2:
		for x in _perto_de(jogo.jogador.global_position, 80):
			if x.fixo.is_empty() and x.vai.is_empty() and x.cruza.is_empty() and x.medo <= 0.0 and not x.has("papo_com") and not x.has("par") and x.s > 24.0 and tr.comp[x.q.x * 2] - x.s > 8.0:
				g = x
				break
		if not g.is_empty():
			break
		_por(jogo.cidade.pontos["portao_colegio"] + Vector3(0, 0, 3))  # perto do colégio a avenida é comprida
		await _espera(8.0)
	_confere(not g.is_empty(), "achou pedestre numa calçada com rua antes dele")
	if g.is_empty():
		return
	g.para = 6.0
	var t: int = g.q.x
	_por(tr.calcada(t, g.q.y, g.s + 3.0))  # de perto, onde quem joga vê
	var de: float = g.s - 22.0
	var larg: float = jogo.cidade.ruas.trechos[t].largura
	var o := tr.ponto(t * 2, de, larg * 0.25 * g.q.y)
	var f := tr.ponto(t * 2, de + 1.0, larg * 0.25 * g.q.y) - o
	_limpar_rua(g.no.global_position, 40.0)
	await _espera(0.3)
	var c := jogo.transito.criar("hatch", o + Vector3(0, 0.4, 0), atan2(-f.x, -f.z))
	if c in jogo.transito._ia:
		jogo.transito.largar(c)
	await _espera(0.1)
	c.ligado = true
	c.velocidade = 15.0
	c.comando.mover = Vector2(0, 1)
	var olhou := false
	for k in 180:
		await _espera(1.0 / 60.0)
		c.velocidade = maxf(c.velocidade, 14.0)
		if g.get("olhou_t", 0.0) > 0.0:
			olhou = true
			break
	_confere(olhou, "carro passa raspando e o pedestre vira para olhar", "carro a %.1f m dele, %.1f m/s" % [c.global_position.distance_to(g.no.global_position), c.velocidade])
	c.queue_free()

# ---------- fotos ----------

func _fotos() -> void:
	var c := jogo.cidade
	var praca: Vector3 = c.pontos["praca_nova"] if c.pontos.has("praca_nova") else c.pontos["praca"]
	jogo.jogador.visible = false  # quem joga não tapa a vista
	jogo.ceu.hora = 10.0
	_por(praca)
	await _espera(12.0)
	await _foto("gente_rua", _da_rua(_mais_cheio()), -0.1)
	# de perto, em duas filas: cada um sorteado como na rua
	_por(praca)
	await _espera(0.5)
	await _fila("gente_fila", 100, {})
	await _fila("gente_costas", 300, {}, true)
	await _fila("gente_idades", 500, {"idades": true})
	jogo.ceu.hora = 12.25
	_por(c.pontos["portao_colegio"] + Vector3(0, 0, 3))
	await _espera(14.0)
	var kid := {}
	for g in _perto_de(jogo.jogador.global_position, 60):
		if g.get("visual", {}).get("cima", "") == "uniforme" and g.vai.is_empty():
			kid = g
			break
	await _foto("gente_colegio", _da_rua(kid if not kid.is_empty() else _mais_cheio()), -0.12)
	# conversa e ponto de ônibus no fim da tarde
	jogo.ceu.hora = 17.2
	_por(praca)
	await _espera(6.0)
	var ge := jogo.gente
	var l := ge.na_calcada(praca + Vector3(3, 0, 0))
	var t: Dictionary = Rotina.dados().tipos
	t.papo = 1.0
	var a: Dictionary = ge.criar(l[0], l[1] - 2.0, "gente_1", 0.0).get_meta("gente")
	var b: Dictionary = ge.criar(l[0], l[1] + 2.0, "gente_1", 0.0).get_meta("gente")
	a.sent = 1.0
	b.sent = -1.0
	for k in 60:
		await _espera(0.1)
		if a.has("papo_com"):
			break
	await _espera(1.5)
	t.papo = 0.22
	await _foto("gente_papo", _da_rua(a), -0.12)
	for g in ge.lista:
		if not g.fixo.is_empty() and g.fixo.senta and g.get("lugar", "") in ["ponto", "banco"]:
			var giro := _da_rua(g)
			await _espera(0.3)
			await _foto("gente_sentados", giro, -0.12)
			break
	jogo.jogador.visible = true

func _da_rua(g: Dictionary) -> float:
	## Quem joga fica na beira da rua, de frente para a pessoa na calçada.
	var tr := jogo.gente.trama
	var em := tr.ponto(g.q.x * 2, g.s, (tr.meio_da_calcada(g.q.x) - 2.2) * g.q.y)
	_limpar_rua(em, 12.0)
	_por(em)
	var d: Vector3 = g.no.global_position - em
	return atan2(-d.x, -d.z)

func _mais_cheio() -> Dictionary:
	## Quem anda na calçada com mais gente em volta.
	var melhor := {}
	var mais := -1
	for g in _perto_de(jogo.jogador.global_position, 60):
		if not g.fixo.is_empty() or not g.vai.is_empty():
			continue
		var n := jogo.gente.perto(g.no.global_position, 9.0).size()
		if n > mais:
			mais = n
			melhor = g
	return melhor

func _enquadrar(g: Dictionary, longe: float) -> float:
	## Põe quem joga na mesma calçada, uns metros antes, e devolve o giro da câmera para ver a pessoa.
	var tr := jogo.gente.trama
	var comp: float = tr.comp[g.q.x * 2]
	var s: float = g.s + longe if g.s + longe < comp - 2.0 else g.s - longe
	var em := tr.calcada(g.q.x, g.q.y, s)
	_por(em)
	var d: Vector3 = g.no.global_position - em
	return atan2(-d.x, -d.z)

func _fila(nome: String, semente: int, pede: Dictionary, costas := false) -> void:
	var p := jogo.jogador
	var frente := -p.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP)
	var nos := []
	for i in 10:
		var q := {}
		if pede.has("idades"):
			q.idade = ["crianca", "jovem", "adulto", "idoso", "crianca", "adulto", "idoso", "jovem", "adulto", "crianca"][i]
			if i == 4:
				q = {"escola": true}
		var n := GenteVisual.montar(GenteVisual.sortear(semente + i, q))
		jogo.add_child(n)
		n.global_position = p.global_position + frente * (1.0 + (i / 5) * 1.2) + lado * ((i % 5) - 2.0 + (i / 5) * 0.5) * 0.95
		n.look_at(n.global_position + (frente if costas else -frente), Vector3.UP, true)
		var a := Animador.new(n)
		a.parado = ["parado", "bracos", "conversa", "telefone"][i % 4]
		a.celular = 1.0 if "celular" in n.get_meta("visual").leva else 0.0
		for k in 30:
			a.atualizar(1.0 / 30.0, 0.0)
		nos.append(n)
	await _foto(nome, atan2(-frente.x, -frente.z), -0.12)
	for n in nos:
		n.queue_free()
