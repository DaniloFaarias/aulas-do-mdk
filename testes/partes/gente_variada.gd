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
	_confere(certas == 30 and ms < 40.0, "cada pessoa continua com 11 malhas de um desenho só, e montar é rápido", "%d de 30 certas, %.1f ms cada, %d malhas novas" % [certas, ms, GenteVisual.montadas - antes])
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
	_confere(idades.get("crianca", 0) >= 1 and idades.get("idoso", 0) >= 1 and idades.get("adulto", 0) + idades.get("jovem", 0) > idades.get("crianca", 0), "de dia tem criança, idoso, jovem e adulto", idades)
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
	for k in 30:
		await _espera(0.5)
		for g in ge.lista:
			if g.anim.celular > 0.5 and g.fixo.is_empty():
				viu.celular = true
			if g.has("par"):
				viu.dupla = true
			if not g.fixo.is_empty() and g.fixo.senta:
				viu.sentado = true
			if g.anim.andar == "anda_formal" and g.fixo.is_empty():
				viu.formal = true
		if viu.size() == 4:
			break
	_confere(viu.has("dupla") and viu.has("sentado") and viu.has("formal"), "tem quem anda junto, quem senta e quem anda de outro jeito", "%s, %d duplas saíram" % [viu.keys(), ge.duplas])
	# dois vindo um na direção do outro pela mesma calçada
	var l := ge.na_calcada(jogo.jogador.global_position + Vector3(3, 0, 0))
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
	for k in 80:
		await _espera(0.1)
		if a.has("papo_com"):
			break
	t.papo = era
	_confere(ge.papos > antes and a.get("papo_com") == b.no and b.get("papo_com") == a.no, "dois que se cruzam param para conversar", "%d conversas, a %.1f m um do outro" % [ge.papos - antes, a.no.global_position.distance_to(b.no.global_position)])
	var de: Vector3 = a.no.global_position
	await _espera(2.0)
	_confere(a.has("papo_com") and a.no.global_position.distance_to(de) < 0.6, "e ficam ali de frente, conversando", a.anim.parado)
	# quem anda olhando o celular
	var cel := {}
	for k in 80:
		var x: Dictionary = ge.criar(l[0], l[1], "gente_1", 0.0).get_meta("gente")
		if x.get("olha_celular", false):
			cel = x
			break
		x.some = true
	if not cel.is_empty():
		cel.para = 0.0
		await _espera(1.0)
	_confere(not cel.is_empty() and cel.anim.celular > 0.9 and "celular" in cel.visual.leva, "tem quem anda olhando o celular, com ele na mão")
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
	var rumo: Vector3 = -g.no.global_basis.z
	_por(de + Vector3(rumo.x, 0, rumo.z).normalized() * 0.35 - Vector3(0, 0.15, 0))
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
	jogo.ceu.hora = 10.0
	_por(praca)
	await _espera(10.0)
	await _foto("gente_praca", _para_o_povo(), -0.12)
	# de perto, numa fila: cada um sorteado como na rua
	await _fila("gente_fila", 100, {})
	await _fila("gente_costas", 300, {}, true)
	await _fila("gente_idades", 500, {"idades": true})
	jogo.ceu.hora = 12.25
	_por(c.pontos["portao_colegio"] + Vector3(0, 0, 3))
	await _espera(14.0)
	await _foto("gente_colegio", _para_o_povo(), -0.12)
	jogo.ceu.hora = 17.5
	_por(praca)
	var t: Dictionary = Rotina.dados().tipos
	t.papo = 1.0
	await _espera(12.0)
	for g in jogo.gente.lista:  # vai para perto de uma conversa ou de quem está sentado
		if g.has("papo_com") or (not g.fixo.is_empty() and g.fixo.senta):
			_por(g.no.global_position + Vector3(2.2, 0, 2.2))
			await _espera(0.5)
			await _foto("gente_papo", atan2(2.2, 2.2), -0.2)
			break
	t.papo = 0.22

func _para_o_povo() -> float:
	## Vira a câmera para onde há mais gente perto.
	var p := jogo.jogador.global_position
	var m := Vector3.ZERO
	for g in _perto_de(p, 12):
		m += (g.no.global_position - p).normalized()
	return atan2(-m.x, -m.z) + PI if m.length() > 0.1 else 0.0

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
		n.global_position = p.global_position + frente * (3.4 + (i % 2) * 0.8) + lado * (i - 4.5) * 0.85
		n.look_at(n.global_position + (frente if costas else -frente), Vector3.UP, true)
		var a := Animador.new(n)
		a.parado = ["parado", "bracos", "conversa", "telefone"][i % 4]
		a.celular = 1.0 if "celular" in n.get_meta("visual").leva else 0.0
		for k in 30:
			a.atualizar(1.0 / 30.0, 0.0)
		nos.append(n)
	await _foto(nome, atan2(-frente.x, -frente.z), -0.05)
	for n in nos:
		n.queue_free()
