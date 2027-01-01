extends ParteRobo
## Por dentro da cidade: entra andando em cada lugar, compra, pinta, dorme, guarda o carro, arromba o
## hospital velho, joga no fliperama e troca o rádio. Só roda na região: "-- nova interiores".
## Com "-- fotos nova interiores", só as fotos; "1de6" tira a primeira sexta parte.

const LOJAS := {"padaria": "padaria", "boteco": "bar", "mercado": "mercado", "atacadao": "mercado", "fliperama": "fliperama", "lan": "fliperama", "oficina": "oficina", "autopecas": "loja"}

var c: CidadeNova
var it: Interiores
var p: Personagem

func _init() -> void:
	ordem = 83

func jogar() -> void:
	if not jogo.cidade is CidadeNova:
		return
	c = jogo.cidade
	it = jogo.interiores
	p = jogo.jogador
	if fotos:
		await _fotos()
		return
	var so := OS.get_environment("SO")
	if so != "":
		for f in so.split(","):
			await call(f)
		return
	_dados()
	for nome in c.interiores:
		await _entrar(nome)
	await _fora_de_hora()
	await _balcoes()
	await _oficina()
	await _casa()
	await _acorda()
	await _fliperama()
	await _trancada()
	await _embaixo()
	await _inspetor()
	await _radio()
	await _some_de_longe()

# ---------- ferramentas ----------

func _em(nome: String, q: Vector3) -> Vector3:
	return c.interiores[nome].onde * q

func _ficar(q: Vector3) -> void:
	_por(q)
	c.pedacos.garantir(q, 40.0)
	p.comando.mover = Vector2.ZERO
	await _espera(0.1)

func _andar(para: Vector3, limite := 6.0, chega := 0.45) -> bool:
	## Em linha reta, com o corpo do jogador e a câmera atrás.
	var t := 0.0
	while t < limite and _reto(para, p.global_position) > chega:
		var d := para - p.global_position
		p.comando.olhar = atan2(-d.x, -d.z)
		jogo.local.virar_para(p.comando.olhar)
		p.comando.mover = Vector2(0, 1)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return t < limite

func _camera_livre() -> bool:
	## A câmera não atravessou parede: do rosto até ela não há nada, e ela não está dentro de nada.
	var mundo := jogo.get_world_3d().direct_space_state
	var cam := jogo.local.camera.global_position
	var f := PhysicsShapeQueryParameters3D.new()
	f.shape = SphereShape3D.new()
	f.shape.radius = 0.08
	f.collision_mask = 1
	f.transform.origin = cam
	return mundo.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 1.45, 0), cam, 1)).is_empty() and mundo.intersect_shape(f, 1).is_empty()

func _la(nome: String) -> Lugar:
	## O lugar montado, com o jogador na calçada dele: longe de todo mundo ele se desmonta.
	await _ficar(_em(nome, Vector3(0, 0, c.interiores[nome].d / 2 + 3.5)))
	return it.garantir(nome)

func _tecla(k: Key) -> void:
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = liga
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

func _hora(h: float) -> void:
	jogo.ceu.hora = h
	Rotina.passar(h)

# ---------- os dados ----------

func _dados() -> void:
	var ruins := []
	for n in c.interiores:
		var d: Dictionary = c.interiores[n]
		for v in d.vaos:
			if absf(v[0]) + v[1] / 2.0 > d.w / 2 - 0.25 or v[3] > d.alto:
				ruins.append("%s: vão fora da parede %s" % [n, v])
		for a in d.get("ancoras", {}):
			if it.lugar_em(c.pontos[a] + Vector3(0, 0.5, 0)) != n:
				ruins.append("%s: âncora %s fora do lugar" % [n, a])
		if d.has("fundo"):  # o que fica embaixo da terra não aparece no terreno
			for x in range(-18, 19, 3):
				for z in range(-18, 7, 3):
					var q: Vector3 = d.onde * Vector3(x, 0, z)
					if c.regiao.altura(q.x, q.z) < d.onde.origin.y + d.fundo + 9.6 and absf(x) < 17:
						ruins.append("%s: a terra é baixa demais em %s" % [n, q])
	_confere(ruins.is_empty(), "os lugares cabem nos prédios e as âncoras caem dentro", ruins.slice(0, 4))
	_confere(["pista_hospital", "pista_estacao", "pista_cemiterio"].all(func(n): return c.pontos.has(n)) and it.ronda("hospital").size() >= 6 and it.ronda("estacao").size() >= 3 and it.ronda("cemiterio").size() >= 3, "o terror tem pistas e rondas com nome", "%d no hospital" % it.ronda("hospital").size())
	_confere(it.lugar_em(c.pontos["hospital"]) == "" and it.lugar_em(c.pontos["oficina"]) == "" and not it.dentro(c.pontos["mercado"]), "as âncoras das missões continuam na calçada")

# ---------- entrar ----------

func _entrar(nome: String) -> void:
	_hora(14.0)
	var d: Dictionary = c.interiores[nome]
	Partida.abertas.append("hospital_velho")
	await _ficar(_em(nome, Vector3(0, 0, d.d / 2 + 6.0)))
	var de := Time.get_ticks_usec()
	var l := it.garantir(nome)
	var ms := (Time.get_ticks_usec() - de) / 1000.0
	await _espera(0.2)
	for v in d.vaos:
		if not v[4] in ["porta", "enrolar", "torta"] or v[2] > 0.0:
			continue
		if nome == "casa" and v[4] == "enrolar":
			continue  # de fora, a pé, a garagem só abre para carro
		var x: float = v[0]
		await _ficar(_em(nome, Vector3(x, 0.0, d.d / 2 + 2.6)))
		var preso := true
		var ruim := 0
		for k in 2:
			preso = not await _andar(_em(nome, Vector3(x, 0, d.d / 2 - [0.2, 1.7][k])))
			await get_tree().process_frame
			ruim += int(not _camera_livre())
		var dentro := it.lugar_em(p.global_position + Vector3(0, 0.3, 0)) == nome
		_confere(not preso and dentro, "%s: entra andando (%s)" % [d.nome, v[4]], "%.0f ms, parou em %s, esbarra em %s" % [ms, d.onde.affine_inverse() * p.global_position, _esbarra(p)] if preso or not dentro else "%.0f ms" % ms)
		for g in 6:  # olha em volta: a câmera fica do lado de dentro da parede
			jogo.local.virar_para(g * TAU / 6, -0.2)
			await _espera(0.15)
			await get_tree().process_frame
			ruim += int(not _camera_livre())
		_confere(ruim == 0, "%s: câmera não atravessa parede" % d.nome, ruim)
		var volta := await _andar(_em(nome, Vector3(x, 0, d.d / 2 + 2.4)))
		_confere(volta and it.lugar_em(p.global_position) == "", "%s: e sai" % d.nome)
	Partida.abertas.clear()

func _fora_de_hora() -> void:
	var ruins := []
	for nome in LOJAS:
		var d: Dictionary = c.interiores[nome]
		_hora(3.0)
		var v: Array = d.vaos.filter(func(q): return q[4] in ["porta", "enrolar"])[0]
		await _ficar(_em(nome, Vector3(v[0], 0, d.d / 2 + 2.6)))
		it.garantir(nome)
		await _espera(1.6)
		if await _andar(_em(nome, Vector3(v[0], 0, d.d / 2 - 1.5)), 2.0):
			ruins.append(nome + " deixou entrar")
		var u := jogo.usavel()
		if not u or not u.dica(p).contains("abre das"):
			ruins.append(nome + " não avisa o horário")
		else:
			jogo.tela._txt.fala.text = ""
			u.usar(p)
			if not jogo.tela._txt.fala.text.contains("Fechado"):
				ruins.append(nome + " não responde a quem bate")
		# quem ficou dentro sai
		await _ficar(_em(nome, Vector3(v[0], 0.05, d.d / 2 - 1.6)))
		if not await _andar(_em(nome, Vector3(v[0], 0, d.d / 2 + 2.2)), 7.0):
			ruins.append(nome + " prendeu quem estava dentro")
	_confere(ruins.is_empty(), "fora do horário a porta não abre, avisa, e ninguém fica preso", ruins)
	_hora(14.0)

# ---------- serviços ----------

func _abrir_balcao(nome: String) -> bool:
	## Chega no balcão e aperta E.
	var l := await _la(nome)
	for x: PontoLugar in l.find_children("*", "PontoLugar", true, false):
		if x.dica_ is Callable or x.dica_ in ["passar no caixa"]:
			await _ficar(x.global_position + c.interiores[nome].onde.basis * (Vector3(0, -0.9, 0.35) if nome != "mercado" and nome != "atacadao" else Vector3(0.5, -0.9, 0.0)))
			if jogo.usavel() == x:
				await _usa()
				return it.servicos.aberto()
	return false

func _balcoes() -> void:
	jogo.transito.cegas = 9999.0  # aqui se testa o balcão, não a perseguição
	Partida.missao = ""
	Partida.procurado = 0.0
	var ruins := []
	for nome in ["padaria", "boteco", "mercado", "atacadao", "lan", "hospital", "academia", "autopecas"]:
		Partida.treino = {"corrida": 0, "forca": 0}
		Partida.nitro = 0
		Partida.pecas = {"pneu": false, "suspensao": false}
		if not await _abrir_balcao(nome):
			ruins.append(nome + " não abriu")
			continue
		if not get_tree().paused:
			ruins.append(nome + " não para o relógio")
		Partida.dinheiro = 0
		p.vida = 10.0
		p.efeitos.limpar()
		Partida.procurado = 3.0
		for i in it.servicos._opcoes.size():
			it.servicos.escolher(i)
			it.servicos.comprar()
			if Partida.dinheiro != 0 or p.vida != 10.0 or Partida.procurado != 3.0 or p.efeitos.tem("folego") or not it.servicos._recado.text.contains("Faltam"):
				ruins.append("%s fez fiado no item %d: %s" % [nome, i, it.servicos._recado.text])
		Partida.dinheiro = 1000
		for i in it.servicos._opcoes.size():
			var o: Dictionary = it.servicos._opcoes[i]
			var tinha := Partida.dinheiro
			p.vida = 10.0
			p.efeitos.limpar()
			Partida.procurado = 3.0
			_hora(14.0)
			Partida.bolsa(p).itens.clear()
			it.servicos.escolher(i)
			it.servicos.comprar()
			var fez: bool = {"curar": p.vida == minf(100.0, 10.0 + float(o.get("vida", 0))), "folego": p.efeitos.tem("folego"), "arma": Partida.bolsa(p).itens.has(o.get("arma", "")), "ficha": Partida.procurado == 1.0, "hora": absf(jogo.ceu.hora - 15.0) < 0.05, "treino": Partida.treino.get(o.get("tipo", ""), 0) == 1, "nitro": Partida.nitro == int(o.get("cargas", 0)), "peca": Partida.pecas.get(o.get("peca", ""), false) == true}[o.faz]
			if not fez or Partida.dinheiro != tinha - int(o.preco):
				ruins.append("%s: %s não fez efeito ou cobrou errado" % [nome, o.nome])
		await _tecla(KEY_ESCAPE)
		if it.servicos.aberto() or get_tree().paused:
			ruins.append(nome + " não fechou")
			it.servicos.fechar()
	_confere(ruins.is_empty(), "todo balcão cobra e faz efeito, e sem dinheiro não faz", ruins.slice(0, 6))
	Partida.procurado = 0.0
	Partida.bolsa(p).itens.clear()
	p.efeitos.limpar()
	_hora(14.0)
	# a turma come junto
	jogo.chamar_turma()
	await _abrir_balcao("padaria")
	Partida.dinheiro = 20
	p.vida = 40.0
	for a in jogo.turma:
		a.vida = 30.0
	it.servicos.escolher(0)
	it.servicos.comprar()
	_confere(p.vida == 100.0 and jogo.turma.all(func(a): return a.vida == 100.0) and Partida.dinheiro == 0, "a padaria enche a vida da turma inteira por R$ 20", jogo.turma.map(func(a): return a.vida))
	Partida.dinheiro = 50
	it.servicos.comprar()
	_confere(Partida.dinheiro == 50, "quem está inteiro não paga à toa")
	it.servicos.fechar()
	jogo.chamar_turma()
	jogo.transito.cegas = 0.0

# ---------- oficina ----------

func _dirige_ate(x: Carro, para: Vector3, v: float, limite := 9.0) -> bool:
	var t := 0.0
	while t < limite and _reto(x.global_position, para) > 0.9:
		jogo.transito._mirar(x, para, v, p.comando)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	p.comando.freio_mao = true
	await _espera(0.8)
	p.comando.freio_mao = false
	return t < limite

func _oficina() -> void:
	jogo.transito.cegas = 9999.0
	_hora(14.0)
	var l: Lugar = await _la("oficina")
	var fora := _em("oficina", Vector3(-6.6, 0.1, 12.5))
	_limpar_rua(fora, 14.0)
	await _ficar(fora + Vector3(0, 0, 0))
	_limpar_rua(fora, 14.0)
	var x := jogo.transito.criar("hatch", fora, l.global_rotation.y)
	x.pintar(Color.WHITE)
	x._estragar(Vector3(9, 0, 0), x.global_position + Vector3(0, 0.8, 0) + x.global_basis.x)
	x._estragar(Vector3(60, 0, 0), x.global_position + Vector3(0, 0.8, 0) - x.global_basis.x)
	var torta: Mesh = x._casco.get_node("lataria").mesh
	p.entrar(x)
	await _espera(0.3)
	Partida.procurado = 4.0
	Partida.dinheiro = 49
	var chegou := await _dirige_ate(x, _em("oficina", Vector3(-6.6, 0, 0.4)), 4.0)
	_confere(chegou and l.no_box(x) and it.servicos.aberto(), "entra de carro no box e o painel abre", "carro em %s, esbarra em %s" % [l.to_local(x.global_position), _esbarra(x)])
	if not it.servicos.aberto():
		p.sair()
		x.free()
		return
	Partida.procurado = 4.0  # no caminho as estrelas podem baixar sozinhas; o que se confere é a compra
	it.servicos.escolher(6)
	it.servicos.comprar()
	_confere(it.servicos.aberto() and Partida.dinheiro == 49 and Partida.procurado == 4.0 and x.cor == Color.WHITE, "sem os R$ 50 a oficina não pinta", [it.servicos.aberto(), Partida.dinheiro, Partida.procurado, x.cor, it.servicos._recado.text])
	Partida.dinheiro = 60
	await _tecla(KEY_ENTER)
	_confere(not it.servicos.aberto() and Partida.dinheiro == 10 and l.pintando > 0.0, "pagou, começou", Partida.dinheiro)
	await _espera(1.6)
	_confere(l.entrada.k == 0.0 and not l.entrada._trava.disabled, "a porta desce durante a pintura", l.entrada.k)
	await _espera(3.6)
	var quer := Color(Servicos.dados.oficina.cores[6][1])
	var lata: MeshInstance3D = x._casco.get_node("lataria")
	var tinta := false
	for i in lata.mesh.get_surface_count():
		var m := lata.get_surface_override_material(i) as StandardMaterial3D
		tinta = tinta or (m and m.albedo_color.is_equal_approx(quer))
	_confere(x.cor.is_equal_approx(quer) and tinta, "a oficina troca a cor do carro", x.cor)
	_confere(Partida.procurado == 0.0, "e zera o procurado", Partida.procurado)
	_confere(x.estrago == 0.0 and lata.mesh != torta and lata.mesh == CarroMalha._modelo("hatch").casco and not x._casco.has_node("fumaca"), "e desamassa a lataria")
	_confere(l.entrada.k > 0.9, "a porta sobe no fim", l.entrada.k)
	# sai de ré
	var t := 0.0
	while t < 8.0 and l.to_local(x.global_position).z < 9.0:
		p.comando.mover = Vector2(0, -1)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	_confere(t < 8.0, "e o carro sai de ré", l.to_local(x.global_position))
	p.sair()
	jogo.transito.cegas = 0.0
	await _espera(0.1)
	x.queue_free()

# ---------- casa ----------

func _casa() -> void:
	var guardava := [Partida.salvar, Partida.arquivo]
	Partida.arquivo = "user://robo_interiores.json"
	Partida.salvar = true
	Partida.garagem = {}
	_hora(23.0)
	var l: Lugar = await _la("casa")
	var cama: PontoLugar = l.find_children("*", "PontoLugar", true, false)[0]
	await _ficar(c.pontos["casa_cama"] + Vector3(0, 0.1, 0) + c.interiores.casa.onde.basis * Vector3(0, 0, 1.0))
	_confere(jogo.usavel() == cama, "chega na cama", jogo.usavel())
	Partida.procurado = 2.0
	_confere(it.dormir(p) != "" and jogo.ceu.hora > 22.0, "procurado não dorme")
	Partida.procurado = 0.0
	Partida.dinheiro = 321
	p.vida = 30.0
	cama.usar(p)
	await get_tree().create_timer(2.8).timeout
	await _espera(0.2)
	_confere(absf(jogo.ceu.hora - 7.0) < 0.2 and p.vida == 100.0, "a cama passa a noite e descansa", "%.2f h" % jogo.ceu.hora)
	var d = JSON.parse_string(FileAccess.get_file_as_string(Partida.arquivo))
	_confere(d is Dictionary and int(d.dinheiro) == 321 and float(d.hora) == 7.0, "e grava o jogo", d)
	# anda da sala para a cozinha e o quarto
	await _ficar(c.pontos["casa_sala"])
	await _espera(0.2)
	var rota := [Vector3(-0.2, 0, 1.6), Vector3(-0.2, 0, -1.2)]
	var ok := true
	for q in rota:
		ok = ok and await _andar(_em("casa", q), 5.0)
	_confere(ok, "da sala se chega na cozinha", "%s, toca %s" % [l.to_local(p.global_position), range(p.get_slide_collision_count()).map(func(k): return [l.to_local(p.get_slide_collision(k).get_position()), p.get_slide_collision(k).get_normal(), p.get_slide_collision(k).get_collider_shape().shape.size if p.get_slide_collision(k).get_collider_shape() else null, l.to_local(p.get_slide_collision(k).get_collider_shape().global_position)])])
	await _ficar(_em("casa", Vector3(3.4, 0.05, 1.3)))
	_confere(await _andar(_em("casa", Vector3(3.4, 0, -1.4)), 5.0), "e no quarto", l.to_local(p.global_position))
	# garagem
	var fora := _em("casa", Vector3(-2.75, 0.1, 10.8))
	_limpar_rua(fora, 12.0)
	await _ficar(fora)
	_limpar_rua(fora, 12.0)
	var x := jogo.transito.criar("besouro", fora, l.global_rotation.y)
	x.pintar(Color("#6d3a78"))
	p.entrar(x)
	await _espera(0.3)
	var chegou := await _dirige_ate(x, _em("casa", Vector3(-2.75, 0, 3.2)), 3.0, 12.0)
	_confere(chegou and l.na_garagem(x.global_position), "o carro entra na garagem", "%s, porta %.1f, toca %s" % [l.to_local(x.global_position), l.portao.k, range(x.get_slide_collision_count()).map(func(k): return [x.get_slide_collision(k).get_collider().get_parent().name, l.to_local(x.get_slide_collision(k).get_position()), x.get_slide_collision(k).get_normal()])])
	await _usa()
	await _espera(0.5)
	_confere(p.carro == null and Partida.garagem.get("tipo", "") == "besouro" and Partida.garagem.get("cor", "") == "#6d3a78", "descer guarda o carro", Partida.garagem)
	_confere(it.lugar_em(p.global_position) == "casa" and _livre_em(p.global_position), "e dá para descer dentro da garagem", l.to_local(p.global_position))
	# outra partida: o arquivo devolve o carro
	x.free()
	it.lugares.erase("casa")
	l.free()
	Partida.garagem = {}
	var jogadores := Partida.jogadores.duplicate()
	Partida.zerar()
	Partida.jogadores.assign(jogadores)
	_confere(Partida.garagem.get("tipo", "") == "besouro" and Partida.dinheiro == 321 and Partida.hora == 7.0, "o arquivo lembra do carro, do dinheiro e da hora", Partida.garagem)
	l = it.garantir("casa")
	await _espera(0.5)
	_confere(is_instance_valid(l.guardado) and l.guardado.tipo == "besouro" and l.guardado.cor.is_equal_approx(Color("#6d3a78")) and l.na_garagem(l.guardado.global_position), "e ele está na garagem na partida seguinte")
	var novo: Carro = l.guardado
	if novo:  # tirar o carro esvazia a vaga
		novo.global_position = _em("casa", Vector3(-2.75, 0.1, 11.0))
		await _espera(0.3)
		_confere(Partida.garagem.is_empty(), "carro que saiu não fica guardado", Partida.garagem)
		novo.queue_free()
	DirAccess.remove_absolute(Partida.arquivo)
	Partida.salvar = guardava[0]
	Partida.arquivo = guardava[1]
	Partida.hora = -1.0

func _acorda() -> void:
	_hora(14.0)
	await _ficar(c.pontos["mercado"])
	Partida.dinheiro = 80
	p.levar_dano(1000.0)
	for k in 60:
		await get_tree().create_timer(0.1).timeout
		if p.vida > 0.0:
			break
	await _espera(0.4)
	_confere(p.vida == 100.0 and it.lugar_em(p.global_position + Vector3(0, 0.3, 0)) == "hospital" and _reto(p.global_position, c.pontos["leito"]) < 1.0 and Partida.dinheiro == 30, "quem cai acorda na enfermaria", p.global_position)
	# e sai do hospital andando
	var ok := true
	for q in [Vector3(9.6, 0, 1.4), Vector3(5.6, 0, 1.4), Vector3(1.0, 0, 3.0), Vector3(0, 0, 10.2)]:
		ok = ok and await _andar(_em("hospital", q), 7.0)
	_confere(ok and it.lugar_em(p.global_position) == "", "e sai do hospital pela recepção", (c.interiores.hospital.onde as Transform3D).affine_inverse() * p.global_position)

# ---------- fliperama ----------

func _fliperama() -> void:
	_hora(15.0)
	var l: Lugar = await _la("fliperama")
	var m: PontoLugar = l.get_node("maquina")
	await _ficar(m.global_position + c.interiores.fliperama.onde.basis * Vector3(0, -0.9, 0.3))
	var j := it.jogo_da_cebola
	Partida.dinheiro = 1
	await _usa()
	_confere(not j.aberto() and Partida.dinheiro == 1, "sem ficha não joga")
	Partida.dinheiro = 5
	Partida.respeito = 10
	await _usa()
	_confere(j.aberto() and get_tree().paused and Partida.dinheiro == 3, "a máquina abre o minijogo e cobra a ficha", Partida.dinheiro)
	var antes := j.faca
	for k in 10:
		await get_tree().process_frame
	_confere(j.faca != antes, "a faca corre")
	j.faca = j.alvo
	await _tecla(KEY_SPACE)
	var um := j.cortes
	for k in 15:
		j.faca = j.alvo
		j.cortar()
	_confere(um == 1 and j.cortes == 16 and j.largura < 0.2, "acertar no verde corta, e vai apertando", "%d cortes" % j.cortes)
	for k in 3:
		j.faca = j.alvo + j.largura
		j.cortar()
	_confere(not j.jogando and Partida.respeito == 12 and j.ganhou == 2, "três erros acabam, e paga em respeito", Partida.respeito)
	await _tecla(KEY_ESCAPE)
	_confere(not j.aberto() and not get_tree().paused, "e devolve o jogo")
	for k in 4:
		Partida.dinheiro = 2
		j.abrir(p, l)
		j.cortes = 40
		j.fechar()
	_confere(Partida.respeito == 16, "há limite de respeito por dia", Partida.respeito)

# ---------- terror ----------

func _porta_velha() -> PortaLugar:
	## O hospital velho de novo, trancado.
	if it.lugares.has("hospital_velho"):
		it.lugares.hospital_velho.free()
		it.lugares.erase("hospital_velho")
	Partida.abertas.clear()
	return it.garantir("hospital_velho").get_node("entrada")

func _trancada() -> void:
	_hora(14.0)
	var frente := Vector3(0, 0, 9.3)
	await _la("hospital_velho")
	var x := _porta_velha()
	await _ficar(_em("hospital_velho", frente))
	_confere(not await _andar(_em("hospital_velho", Vector3(0, 0, 5.4)), 2.5) and x.trancada, "o hospital velho está trancado", p.global_position)
	_confere(jogo.usavel() == x and x.dica(p).contains("forçar"), "e a porta diz isso")
	await _usa()
	_confere(x.trancada, "forçar com a mão não abre")
	var era := p.id
	# 1: o Danilo hackeia
	jogo.trocar("danilo")
	jogo.poderes.usar(p, 0)
	await _espera(0.2)
	_confere(not x.trancada and "hospital_velho" in Partida.abertas, "Hackear abre o cadeado")
	_confere(await _andar(_em("hospital_velho", Vector3(0, 0, 5.4)), 4.0), "e se entra pela porta", p.global_position)
	# 2: o Negueba arromba
	x = _porta_velha()
	jogo.trocar("negueba")
	jogo.poderes.usar(p, 0)  # rebolar não abre
	await _ficar(_em("hospital_velho", Vector3(0, 0, 8.6)))
	await _espera(0.3)
	_confere(x.trancada, "outro poder não abre a porta")
	var vai: Vector3 = c.interiores.hospital_velho.onde.basis * Vector3(0, 0, -1)
	p.comando.olhar = atan2(-vai.x, -vai.z)
	jogo.poderes.usar(p, 1)
	await _espera(1.2)
	_confere(not x.trancada and x.caiu and x.k > 0.9 and x._trava.disabled, "a Bundada põe a porta no chão")
	_confere(await _andar(_em("hospital_velho", Vector3(0, 0, 5.2)), 4.0), "e se passa por cima dela", p.global_position)
	# 3: o Dias entra voando pela janela
	x = _porta_velha()
	jogo.trocar("dias")
	await _ficar(_em("hospital_velho", Vector3(8.0, 0, 13.0)))
	jogo.poderes.usar(p, 0)
	await _espera(1.6)
	var entrou := await _andar(_em("hospital_velho", Vector3(8.0, 0, 4.6)), 4.5)
	jogo.poderes.parar(p, "voando")
	await _espera(1.0)
	var em := (c.interiores.hospital_velho.onde as Transform3D).affine_inverse() * p.global_position
	_confere(entrou and x.trancada and absf(em.y - 3.5) < 0.3 and it.lugar_em(p.global_position + Vector3(0, 0.3, 0)) == "hospital_velho", "com as Asas se entra pela janela quebrada", em)
	# de dentro, o trinco abre
	await _ficar(_em("hospital_velho", Vector3(0, 0.05, 6.0)))
	_confere(jogo.usavel() == x and x.dica(p).contains("trinco"), "de dentro há um trinco", jogo.usavel())
	await _usa()
	_confere(not x.trancada, "e ninguém fica preso lá")
	jogo.trocar(era)

func _anda_pelo_caminho(nome: String, pontos: Array) -> Array:
	## De ponto em ponto pelo caminho assado, com o corpo do jogador.
	var ruins := []
	for q in pontos:
		if not await _ir(q, 1.0, 40.0):
			ruins.append(q)
	return ruins

func _assado(l: LugarDoTerror) -> bool:
	for k in 300:
		if l.nav.navigation_mesh.get_polygon_count() > 0:
			break
		await _espera(0.05)
	await _espera(0.2)
	return l.nav.navigation_mesh.get_polygon_count() > 0

func _embaixo() -> void:
	## Alçapão da estação e da cripta: desce, chega na pista a pé e volta.
	for q in [["estacao_velha", "estacao_velha_alcapao", "pista_estacao", "estacao_velha_tunel"], ["cripta", "cripta_alcapao", "pista_cemiterio", "cripta_fundo"]]:
		var d: Dictionary = c.interiores[q[0]]
		await _ficar(_em(q[0], Vector3(0, 0, d.d / 2 + 4.0)))
		var l: LugarDoTerror = it.garantir(q[0])
		_confere(await _assado(l), "%s tem caminho para o inspetor" % d.nome, l.nav.navigation_mesh.get_polygon_count())
		await _ficar(c.pontos[q[1]])
		var u := jogo.usavel()
		_confere(u != null and u.dica(p).contains("descer"), "%s tem por onde descer" % d.nome, u)
		if not u:
			continue
		u.usar(p)
		await get_tree().create_timer(2.0).timeout
		await _espera(0.3)
		var y: float = p.global_position.y - d.onde.origin.y
		_confere(y < -8.0 and y > float(d.fundo) and p.is_on_floor(), "%s: desce" % d.nome, y)
		var foi := await _ir(c.pontos[q[2]], 1.2, 40.0)
		_confere(foi, "%s: chega na pista andando" % d.nome, d.onde.affine_inverse() * p.global_position)
		await _ficar(c.pontos[q[3]])
		u = jogo.usavel()
		if u:
			u.usar(p)
			await get_tree().create_timer(2.0).timeout
			await _espera(0.3)
		_confere(absf(p.global_position.y - d.onde.origin.y) < 0.4, "%s: e volta" % d.nome, p.global_position.y - d.onde.origin.y)

func _inspetor() -> void:
	## Um inspetor de teste faz a ronda inteira do hospital velho, nos dois andares.
	var l: LugarDoTerror = it.garantir("hospital_velho")
	await _ficar(_em("hospital_velho", Vector3(0, 0, 14.0)))
	_confere(await _assado(l), "o hospital velho tem caminho para o inspetor", l.nav.navigation_mesh.get_polygon_count())
	var mapa := jogo.get_world_3d().navigation_map
	var ruins := []
	for n in ["pista_hospital", "pista_hospital_2", "pista_hospital_3", "hospital_velho_janela", "hospital_velho_escada", "ronda_hospital_5", "ronda_hospital_7"]:
		var cam := NavigationServer3D.map_get_path(mapa, c.pontos["ronda_hospital_1"], c.pontos[n], true)
		if cam.is_empty() or cam[-1].distance_to(c.pontos[n]) > 1.3:
			ruins.append(n if cam.is_empty() else [n, l.to_local(cam[-1])])
	_confere(ruins.is_empty(), "do corredor se chega em todo canto do hospital", ruins)
	var i := Inspetor.new()
	i.rota = it.ronda("hospital")
	jogo.add_child(i)
	i.global_position = i.rota[0] + Vector3(0, 0.1, 0)
	i.reset_physics_interpolation()
	i.acordar()
	var viu := {}
	var alto := false
	for k in 9000:
		await _espera(1.0 / 60.0)
		for r in i.rota.size():
			if i.global_position.distance_to(i.rota[r]) < 1.4:
				viu[r] = true
		alto = alto or i.global_position.y > l.global_position.y + 3.0
		if viu.size() == i.rota.size():
			break
	_confere(viu.size() == i.rota.size() and alto, "o inspetor faz a ronda nos dois andares", "%d de %d, parou em %s" % [viu.size(), i.rota.size(), l.to_local(i.global_position)])
	i.queue_free()

# ---------- rádio ----------

func _radio() -> void:
	var r := jogo.radio
	var creditos := FileAccess.get_file_as_string("res://assets/CREDITOS.md") + FileAccess.get_file_as_string("res://assets/musicas/CREDITOS.md")
	var sem := []
	for e in Radio.dados.estacoes:
		for m in Radio.dados.estacoes[e].musicas:
			if not ResourceLoader.exists("res://assets/musicas/%s.ogg" % m[0]) or not creditos.contains(m[0]) or m[1] == "" or m[2] == "":
				sem.append(m[0])
	_confere(sem.is_empty() and Radio.dados.ordem.size() >= 3, "toda música do rádio existe e tem crédito", sem)
	await _ficar(c.calcada(Vector3(230, 0, 150)))
	for k in 60:
		await get_tree().process_frame
	var era := r.estacao
	Radio.proxima()
	_confere(r.estacao == era and r.volume == 0.0, "a pé, sem carro por perto, não há rádio", "'%s' e '%s', %.2f" % [era, r.estacao, r.volume])
	_limpar_rua(p.global_position, 12.0)
	var a := jogo.transito.criar("hatch", p.global_position + Vector3(0, 0.1, 0), 0.0)
	p.entrar(a)
	for k in 90:
		await get_tree().process_frame
	_confere(r.estacao in Radio.dados.ordem and a.get_meta("radio") == r.estacao and r._som.playing and r.volume > 0.3, "entrar no carro liga o rádio dele", "%s, volume %.2f" % [r.estacao, r.volume])
	var viu := {}
	var todas: int = Radio.dados.ordem.size() + 1  # as estações e o silêncio
	for k in todas:
		viu[r.estacao] = true
		Radio.proxima()
		for q in 3:
			await get_tree().process_frame
	_confere(viu.size() == todas and viu.has(""), "a tecla passa por todas as estações e pelo silêncio", viu.keys())
	Radio.proxima()
	if r.estacao == "":
		Radio.proxima()
	var ficou := r.estacao
	_confere(Partida.radio == ficou and r._painel.visible, "a última escolhida fica guardada, e aparece na tela", Partida.radio)
	# a roda de estações: segurar B dirigindo, apontar e soltar; a roda do mouse passa para a próxima
	var l: Array = [""] + Radio.dados.ordem
	var quer: String = l[(l.find(ficou) + 2) % l.size()]
	var ev := InputEventAction.new()
	ev.action = "arma_roda"
	ev.pressed = true
	jogo.local._unhandled_input(ev)
	jogo.local.roda_mira = Vector2.from_angle(-PI / 2 + l.find(quer) * TAU / l.size()) * 70.0
	for k in 3:
		await get_tree().process_frame
	_confere(jogo.local.roda_radio and r._roda.visible and not jogo.local.roda and Radio.na_roda(jogo.local.roda_mira) == quer, "dirigindo, o B abre a roda do rádio e não a de armas")
	ev = InputEventAction.new()
	ev.action = "arma_roda"
	ev.pressed = false
	jogo.local._unhandled_input(ev)
	await get_tree().process_frame
	_confere(r.estacao == quer and not r._roda.visible, "soltar o B sintoniza a estação apontada", "%s, queria %s" % [r.estacao, quer])
	ev = InputEventAction.new()
	ev.action = "arma_proxima"
	ev.pressed = true
	jogo.local._unhandled_input(ev)
	_confere(r.estacao == l[(l.find(quer) + 1) % l.size()], "a roda do mouse passa para a próxima estação", r.estacao)
	Radio.escolher(ficou)
	if r.estacao == "":
		Radio.proxima()
	ficou = r.estacao
	var b := jogo.transito.criar("seda", p.global_position + Vector3(6, 0.1, 0), 0.0)
	b.set_meta("radio", "rock" if ficou != "rock" else "laje")
	await _usa()
	for k in 60:
		await get_tree().process_frame
	_confere(p.carro == null and r._filtro.cutoff_hz < 2000.0 and r.volume < 0.3 and r.volume > 0.0, "fora do carro o som abafa", "%.0f Hz, %.2f" % [r._filtro.cutoff_hz, r.volume])
	p.entrar(b)
	for k in 5:
		await get_tree().process_frame
	_confere(r.estacao == b.get_meta("radio") and r.estacao != ficou, "cada carro tem a sua estação")
	p.sair()
	p.entrar(a)
	for k in 60:
		await get_tree().process_frame
	_confere(r.estacao == ficou, "e lembra dela", r.estacao)
	Partida.cena = "teste"
	for k in 60:
		await get_tree().process_frame
	_confere(r.volume < 0.15, "na cena o rádio baixa", r.volume)
	Partida.cena = ""
	p.sair()
	await _ficar(c.calcada(Vector3(230, 0, 150)))
	a.queue_free()
	b.queue_free()
	for k in 60:
		await get_tree().process_frame
	_confere(r.volume == 0.0 and not r._som.playing, "sem o carro, silêncio", r.volume)

func _some_de_longe() -> void:
	await _ficar(c.pontos["praca"])
	it.garantir("padaria")
	await _ficar(c.regiao.ancoras["orla"])
	await _espera(0.5)
	var perto: Array = it.lugares.keys().filter(func(n): return c.interiores[n].onde.origin.distance_to(p.global_position) > Interiores.LONGE)
	_confere(perto.is_empty() and it._tampas.padaria.visible, "interior longe de todo mundo se desmonta", perto)
	await _ficar(_em("padaria", Vector3(0, 0, 60.0)))
	var pior := 0.0
	for k in 60:
		var de := Time.get_ticks_usec()
		it._physics_process(0.0)
		pior = maxf(pior, (Time.get_ticks_usec() - de) / 1000.0)
		await get_tree().process_frame
	_confere(it.lugares.has("padaria") and it.lugares.padaria.passos.is_empty(), "e monta aos poucos quando alguém chega", "o pior passo levou %.0f ms" % pior)

# ---------- fotos ----------

func _fotos() -> void:
	## [lugar, nome, de onde, para onde, hora, lanterna]; o resto conta do meio do lugar
	var l := [
		["oficina", "fora", Vector3(9, 2.4, 19), Vector3(-2, 2.4, 4), 15.0], ["oficina", "dentro", Vector3(1.6, 2.6, 5.0), Vector3(-6.0, 0.9, -3.0), 15.0], ["oficina", "escritorio", Vector3(10.0, 2.2, 5.0), Vector3(6.4, 1.2, -2.0), 15.0],
		["padaria", "fora", Vector3(4.5, 1.9, 13), Vector3(-0.5, 1.9, 4), 15.0], ["padaria", "dentro", Vector3(3.6, 2.1, 4.4), Vector3(-1.2, 1.1, -2.6), 15.0], ["padaria", "vitrine", Vector3(0.2, 1.55, 0.6), Vector3(-1.6, 0.8, -1.9), 15.0],
		["boteco", "fora", Vector3(5, 1.9, 13), Vector3(-0.5, 1.8, 4), 17.0], ["boteco", "dentro", Vector3(3.9, 2.2, 4.8), Vector3(-1.2, 1.0, -2.4), 17.0], ["boteco", "balcao", Vector3(-3.6, 1.9, 0.2), Vector3(1.6, 1.3, -4.6), 17.0],
		["mercado", "fora", Vector3(6, 2.0, 17), Vector3(-1, 2.2, 6), 15.0], ["mercado", "dentro", Vector3(1.4, 2.2, 6.6), Vector3(-4.4, 1.0, -2.0), 15.0], ["mercado", "frios", Vector3(4.8, 1.8, -5.6), Vector3(-6.0, 1.1, -7.0), 15.0],
		["atacadao", "fora", Vector3(12, 3.0, 28), Vector3(-1, 3.0, 9), 15.0], ["atacadao", "dentro", Vector3(3.0, 2.4, 8.8), Vector3(-7.0, 1.8, -4.0), 15.0], ["atacadao", "estante", Vector3(13.8, 1.9, 7.5), Vector3(13.4, 2.0, -6.0), 15.0],
		["fliperama", "fora", Vector3(8, 2.2, 21), Vector3(-1, 2.8, 8), 19.5], ["fliperama", "dentro", Vector3(1.8, 2.3, 7.6), Vector3(-4.0, 1.2, -5.0), 19.5], ["fliperama", "maquinas", Vector3(-1.4, 1.7, -4.6), Vector3(-3.6, 1.2, -8.6), 19.5],
		["lan", "fora", Vector3(5, 1.9, 14), Vector3(-0.5, 2.0, 5), 19.0], ["lan", "dentro", Vector3(1.4, 2.3, 5.2), Vector3(-2.6, 1.0, -4.0), 19.0], ["lan", "balcao", Vector3(1.2, 1.7, -1.6), Vector3(4.2, 1.2, -5.0), 19.0],
		["hospital", "fora", Vector3(10, 2.6, 24), Vector3(-1, 4.0, 7), 15.0], ["hospital", "recepcao", Vector3(4.8, 2.3, 6.2), Vector3(-1.6, 1.1, -3.4), 15.0], ["hospital", "enfermaria", Vector3(8.6, 2.2, 4.2), Vector3(13.6, 0.9, -3.0), 15.0],
		["casa", "fora", Vector3(5, 2.2, 14), Vector3(-0.5, 2.6, 5), 16.0], ["casa", "sala", Vector3(-0.6, 2.0, 5.8), Vector3(2.8, 0.7, 1.6), 20.0], ["casa", "cozinha", Vector3(0.2, 2.0, -0.6), Vector3(-2.2, 0.9, -5.4), 20.0], ["casa", "quarto", Vector3(4.0, 2.0, -0.7), Vector3(2.2, 0.6, -5.4), 20.0], ["casa", "garagem", Vector3(-1.6, 2.0, 5.6), Vector3(-3.2, 0.9, 0.6), 20.0],
		["hospital_velho", "fora", Vector3(9, 2.0, 20), Vector3(1, 4.6, 6), 21.0], ["hospital_velho", "saguao", Vector3(1.6, 1.8, 6.4), Vector3(-0.6, 1.4, 0.0), 23.0], ["hospital_velho", "corredor", Vector3(-2.4, 1.7, 0.4), Vector3(14, 1.2, -0.2), 23.0], ["hospital_velho", "capela", Vector3(-5.0, 1.9, 2.2), Vector3(-15.0, 1.1, 4.8), 23.0], ["hospital_velho", "enfermaria", Vector3(-5.0, 1.8, -2.2), Vector3(-13.0, 0.7, -5.6), 23.0], ["hospital_velho", "necroterio", Vector3(7.0, 1.8, -2.4), Vector3(14.6, 0.9, -5.0), 23.0], ["hospital_velho", "escada", Vector3(-2.6, 1.8, -2.0), Vector3(2.6, 2.0, -6.6), 23.0], ["hospital_velho", "cirurgia", Vector3(-6.0, 5.4, -2.2), Vector3(-11.0, 4.6, -5.0), 23.0], ["hospital_velho", "janela", Vector3(5.0, 5.2, 2.2), Vector3(9.4, 4.6, 6.4), 21.0], ["hospital_velho", "cela", Vector3(-7.0, 5.3, 1.9), Vector3(-13.0, 4.6, 6.4), 23.0], ["hospital_velho", "arquivo", Vector3(9.4, 1.8, 1.9), Vector3(13.0, 1.2, 6.0), 23.0],
		["estacao_velha", "fora", Vector3(6, 2.0, 13), Vector3(-0.5, 2.2, 3), 21.0], ["estacao_velha", "saguao", Vector3(-1.8, 1.9, 2.8), Vector3(5.6, 1.3, -2.4), 23.0], ["estacao_velha", "bilheteria", Vector3(-3.6, 1.8, -2.8), Vector3(-9.4, 1.2, 1.0), 23.0], ["estacao_velha", "tunel", Vector3(5.4, -8.2, -2.2), Vector3(-8.0, -8.6, -4.6), 23.0], ["estacao_velha", "maquinas", Vector3(-13.4, -8.3, -8.6), Vector3(-15.6, -9.2, -11.4), 23.0],
		["cripta", "fora", Vector3(5, 2.0, 15), Vector3(-0.4, 2.6, 3), 21.0], ["cripta", "capela", Vector3(2.4, 1.9, 3.2), Vector3(-0.8, 1.1, -3.2), 23.0], ["cripta", "nave", Vector3(-1.0, -7.3, -0.4), Vector3(0.5, -8.0, -12.0), 23.0], ["cripta", "camara", Vector3(1.4, -7.4, -12.9), Vector3(-0.6, -8.3, -16.6), 23.0], ["cripta", "braco", Vector3(2.8, -7.3, -9.4), Vector3(6.4, -8.4, -7.0), 23.0],
	]
	var f := _fatia()
	jogo.tela.visible = false
	jogo.local.set_process(false)
	p.set_physics_process(false)
	p._visual.visible = false
	p.visible = true  # a lanterna é dele
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	var cam := jogo.local.camera
	Partida.abertas.clear()
	for i in l.size():
		if i * f[1] / l.size() != f[0] - 1:
			continue
		var x: Array = l[i]
		_hora(x[4])
		if jogo.ceu.madrugada():
			jogo.ceu.terror = 1.0
		var de := _em(x[0], x[2])
		var ate := _em(x[0], x[3])
		p.global_position = de - Vector3(0, 1.3, 0)
		c.pedacos.garantir(de, 90.0 if x[1] != "fora" else 160.0)
		it.garantir(x[0])
		await _espera(0.9)
		p.global_position = de - Vector3(0, 1.4, 0)
		p.comando.olhar = 0.0
		p.rotation = Vector3.ZERO
		p.lanterna.visible = c.interiores[x[0]].get("breu", false)
		p.lanterna.look_at(ate)
		p.reset_physics_interpolation()
		p.lanterna.reset_physics_interpolation()
		await _espera(0.1)
		cam.fov = 72.0
		cam.global_position = de
		cam.look_at(ate)
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://testes/fotos/int_%s_%s.png" % [x[0], x[1]])
		var n := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		_confere(n > 5 and n < 1500, "peso: %s %s" % [x[0], x[1]], "%d desenhos, %d mil triângulos" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		RenderingServer.render_loop_enabled = false
