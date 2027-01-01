extends ParteRobo
## A Boné e Cia: a loja abre o balcão, o boné vai preso na cabeça e acompanha a animação, cobra certo,
## fica no arquivo e volta, cada um da turma tem o seu, tirar tudo tira, e sem dinheiro não leva.
## Com "-- fotos roupas", tira também retratos da turma de boné e fotos da loja.

const ARQUIVO := "user://robo_roupas.json"

var c: CidadeNova
var it: Interiores
var p: Personagem
var s: Servicos

func _init() -> void:
	ordem = 84

func jogar() -> void:
	if not jogo.cidade is CidadeNova:
		return
	c = jogo.cidade
	it = jogo.interiores
	p = jogo.jogador
	s = it.servicos
	var guardava := [Partida.salvar, Partida.arquivo, Partida.dinheiro]
	Partida.arquivo = ARQUIVO
	Partida.salvar = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO))
	Partida.visual = {}
	Partida.missao = ""
	Partida.procurado = 0.0
	jogo.transito.cegas = 9999.0
	if p.id != "danilo":
		jogo.trocar("danilo")
	_hora(14.0)
	await _loja()
	await _sem_dinheiro()
	await _compra_bone()
	await _segue_a_cabeca()
	await _o_resto()
	await _arquivo()
	await _troca()
	await _turma()
	await _tirar()
	if fotos:
		await _fotos()
	Partida.visual = {}
	Roupas.aplicar(p)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO))
	Partida.salvar = guardava[0]
	Partida.arquivo = guardava[1]
	Partida.dinheiro = guardava[2]

# ---------- ferramentas ----------

func _hora(h: float) -> void:
	jogo.ceu.hora = h
	Rotina.passar(h)

func _em(q: Vector3) -> Vector3:
	return c.interiores.bone.onde * q

func _tecla(k: Key) -> void:
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = liga
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

func _abrir() -> bool:
	## Chega no balcão pela frente e aperta E.
	if s.aberto():
		return true
	await _ficar(_em(Vector3(0.3, 0, c.interiores.bone.d / 2 + 3.5)))
	var l := it.garantir("bone")
	for x: PontoLugar in l.find_children("*", "PontoLugar", true, false):
		await _ficar(x.global_position + c.interiores.bone.onde.basis * Vector3(0, -0.9, 0.35))
		if jogo.usavel() == x:
			await _usa()
			return s.aberto()
	return false

func _ficar(q: Vector3) -> void:
	_por(q)
	c.pedacos.garantir(q, 40.0)
	p.comando.mover = Vector2.ZERO
	await _espera(0.1)

func _fechar() -> void:
	if s.aberto():
		await _tecla(KEY_ESCAPE)

func _item(nome: String) -> int:
	for i in s._opcoes.size():
		if s._opcoes[i].nome == nome:
			return i
	return -1

func _comprar(nome: String) -> void:
	s.escolher(_item(nome))
	s.comprar()

func _peca(quem: Personagem, lugar: String) -> MeshInstance3D:
	var n := quem._visual.find_child("roupa_" + lugar, true, false)
	return n as MeshInstance3D

func _caixa_de(m: MeshInstance3D) -> AABB:
	return m.transform * m.get_aabb()

# ---------- conferências ----------

func _loja() -> void:
	var d: Dictionary = c.interiores.get("bone", {})
	_confere(d.get("letreiro", "") == "BONÉ E CIA" and d.has("onde") and Obra.letreiros.has("BONÉ E CIA"), "a Boné e Cia tem lote e letreiro", d.get("onde", ""))
	var perto := []
	for n in c.interiores:
		if n != "bone" and c.interiores[n].has("onde") and c.interiores[n].onde.origin.distance_to(d.onde.origin) < 60.0:
			perto.append(n)
	_confere(perto.is_empty(), "a Boné e Cia fica longe das outras lojas", perto)
	var abriu := await _abrir()
	_confere(abriu and get_tree().paused and s.qual == "bone", "o balcão da Boné e Cia abre e para o relógio", s.qual)
	var l: Lugar = it.garantir("bone")
	_confere(l.find_children("*", "AtendenteLugar", true, false).size() == 1, "tem vendedor no balcão")
	var tipos := {}
	for o in s._opcoes:
		tipos[String(o.get("estilo", o.get("peca", "")))] = true
	_confere(["reto", "curvo", "tras", "escuro", "corrente", "colete", "jaqueta", "tirar"].all(func(k): return tipos.has(k) or s._opcoes.any(func(o): return o.get("peca", "") == k)), "vende boné de três jeitos, óculos, corrente, roupa e tirar tudo", tipos.keys())
	_confere(s._opcoes.all(func(o): return o.peca == "tirar" or (int(o.preco) >= 15 and int(o.preco) <= 60)), "preços entre R$ 15 e R$ 60")

func _sem_dinheiro() -> void:
	Partida.dinheiro = 0
	var ruins := []
	for o in s._opcoes:
		if o.peca == "tirar":
			continue
		_comprar(o.nome)
		if Partida.dinheiro != 0 or not Partida.visual.is_empty() or not s._recado.text.contains("Faltam") or _peca(p, Roupas.LUGAR[o.peca]) != null:
			ruins.append(o.nome)
	_confere(ruins.is_empty(), "sem dinheiro não leva nada", ruins)

func _compra_bone() -> void:
	Partida.dinheiro = 500
	var o: Dictionary = s._opcoes[_item("Boné aba reta preto")]
	_comprar(o.nome)
	var b := _peca(p, "cabeca")
	var cab: Node3D = p._visual.find_child("cabeca", true, false)
	_confere(Partida.dinheiro == 500 - int(o.preco) and Partida.visual.get("danilo", {}).get("cabeca", {}).get("estilo", "") == "reto", "comprar o boné cobra R$ %d e guarda" % int(o.preco), Partida.dinheiro)
	_confere(b != null and b.get_parent() == cab and b.mesh.get_surface_count() > 0, "o boné fica pendurado na junta da cabeça", b.get_parent().name if b else "nada")
	if b == null:
		return
	# no lugar: a copa cobre o alto da cabeça e a aba fica acima dos olhos
	var cabeca := Roupas._caixa(Roupas._de("danilo", cab))
	var olhos := Roupas._rosto(cab)
	var a := _caixa_de(b)
	_confere(a.end.y > cabeca.end.y and a.end.y < cabeca.end.y + 0.08 and a.position.y > olhos[0].y + 0.02 and a.end.z > cabeca.end.z, "o boné assenta no alto da cabeça, aba na frente e acima dos olhos", "%s / cabeça %s, olho %.2f" % [a, cabeca, olhos[0].y])
	var antes := Partida.dinheiro
	_comprar(o.nome)
	_confere(Partida.dinheiro == antes and s._recado.text.contains("Já está"), "o mesmo boné duas vezes não cobra")

func _segue_a_cabeca() -> void:
	await _fechar()
	var b := _peca(p, "cabeca")
	var cab: Node3D = p._visual.find_child("cabeca", true, false)
	if b == null:
		_confere(false, "o boné acompanha a cabeça")
		return
	var perto := b.transform
	var giros := []
	var longe := 0.0
	var de := b.global_position
	p.comando.mover = Vector2(0, 1)
	p.comando.correr = true
	for k in 40:
		await _espera(1.0 / 60.0)
		giros.append(cab.quaternion)  # o giro da cabeça em relação ao corpo: é a animação
		longe = maxf(longe, (b.global_transform.origin - cab.global_transform * perto.origin).length())
	p.comando.mover = Vector2.ZERO
	p.comando.correr = false
	var mexeu := 0.0
	for q: Quaternion in giros:
		mexeu = maxf(mexeu, q.angle_to(giros[0]))
	_confere(longe < 0.001 and mexeu > 0.02 and b.global_position.distance_to(de) > 0.2, "o boné acompanha a cabeça quando ele anda", "cabeça girou %.2f rad, desvio %.4f m" % [mexeu, longe])

func _o_resto() -> void:
	await _abrir()
	var ruins := []
	for nome in ["Óculos escuros", "Corrente dourada", "Colete jeans"]:
		var o: Dictionary = s._opcoes[_item(nome)]
		var antes := Partida.dinheiro
		_comprar(nome)
		var lugar: String = Roupas.LUGAR[o.peca]
		var m := _peca(p, lugar)
		var junta := String(Roupas.JUNTA[lugar])
		if Partida.dinheiro != antes - int(o.preco) or m == null or m.get_parent().name != junta:
			ruins.append("%s: %d, %s" % [nome, antes - Partida.dinheiro, m.get_parent().name if m else "nada"])
	_confere(ruins.is_empty(), "óculos na cabeça, corrente e colete no tronco, cada um cobrado", ruins)
	var cab: Node3D = p._visual.find_child("cabeca", true, false)
	var oc := _peca(p, "olhos")
	var olhos := Roupas._rosto(cab)
	if oc:
		var a := _caixa_de(oc)
		_confere(absf(a.get_center().y - olhos[0].y) < 0.05 and a.end.z > olhos[0].z + 0.01, "os óculos ficam na frente dos olhos", "%s / olho %s" % [a, olhos[0]])
	# a jaqueta troca o colete: um só no tronco, com as mangas nos braços
	_comprar("Jaqueta aberta preta")
	var mangas := p._visual.find_children("roupa_tronco_*", "", true, false)
	_confere(Partida.visual.danilo.tronco.peca == "jaqueta" and p._visual.find_children("roupa_tronco", "", true, false).size() == 1 and mangas.size() == 2 and mangas.all(func(x): return x.get_parent().name.begins_with("braco_")), "a jaqueta troca o colete e põe manga nos dois braços", mangas.map(func(x): return x.get_parent().name))
	_comprar("Colete jeans")
	_confere(p._visual.find_children("roupa_tronco_*", "", true, false).is_empty(), "de colete, sem manga")
	await _fechar()

func _arquivo() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO)) if FileAccess.file_exists(ARQUIVO) else null
	_confere(d is Dictionary and d.get("visual", {}).get("danilo", {}).size() == 4, "o arquivo guarda o que ele veste", d.get("visual", {}) if d is Dictionary else "sem arquivo")
	var tinha: Dictionary = Partida.visual.duplicate(true)
	Partida.visual = {}
	p.vestir(p.id)
	_confere(_peca(p, "cabeca") == null, "sem nada em Partida, o boneco volta sem boné")
	var jogadores := Partida.jogadores.duplicate()
	Partida.zerar()  # outra partida: lê o arquivo de novo
	Partida.jogadores.assign(jogadores)
	p.vestir(p.id)
	_confere(Partida.visual == tinha and _peca(p, "cabeca") != null and _peca(p, "tronco") != null, "recarregou a partida e o boné voltou", Partida.visual.keys())
	Partida.dinheiro = 500
	Partida.missao = ""

func _troca() -> void:
	jogo.trocar("enzo")
	_confere(p.id == "enzo" and _peca(p, "cabeca") == null and Partida.visual.has("danilo"), "o Enzo não veste o boné do Danilo")
	await _abrir()
	_comprar("Boné pra trás verde")
	await _fechar()
	var b := _peca(p, "cabeca")
	_confere(b != null and Partida.visual.enzo.cabeca.estilo == "tras" and Partida.visual.danilo.cabeca.estilo == "reto", "a compra vale para quem está jogando", Partida.visual.keys())
	jogo.trocar("danilo")
	var de_volta := _peca(p, "cabeca")
	_confere(p.id == "danilo" and de_volta != null and de_volta.mesh == Roupas._prontas.get("danilo|" + JSON.stringify(Partida.visual.danilo.cabeca), [null])[0] and _peca(p, "tronco") != null, "de volta ao Danilo, o boné e o colete dele voltam")

func _turma() -> void:
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	for id in Jogo.TURMA:
		if id != "danilo":
			Partida.visual[id] = {"cabeca": Partida.visual.enzo.cabeca.duplicate()}
	jogo.chamar_turma()
	await _espera(0.2)
	var ruins := []
	for a: Personagem in jogo.turma:
		if _peca(a, "cabeca") == null:
			ruins.append(a.id)
	_confere(jogo.turma.size() == 3 and ruins.is_empty(), "a turma chamada vem de boné", ruins)
	jogo.chamar_turma()
	for id in Jogo.TURMA:
		if id != "danilo" and id != "enzo":
			Partida.visual.erase(id)

func _tirar() -> void:
	await _abrir()
	var antes := Partida.dinheiro
	_comprar("Tirar tudo")
	_confere(not Partida.visual.has("danilo") and p._visual.find_children("roupa_*", "", true, false).is_empty() and Partida.visual.has("enzo"), "tirar tudo tira do Danilo e deixa o do Enzo", Partida.visual.keys())
	_comprar("Tirar tudo")
	_confere(Partida.dinheiro == antes and s._recado.text.contains("jeito de sempre"), "tirar tudo de novo não faz nada")
	await _fechar()

# ---------- fotos ----------

func _fotos() -> void:
	jogo.tela.visible = false
	var cam := Camera3D.new()
	jogo.add_child(cam)
	cam.fov = 40.0
	cam.current = true
	var l: Lugar = it.garantir("bone")
	var base := _em(Vector3(-0.6, 0, 1.0))
	await _ficar(base)
	p.set_physics_process(false)
	p.global_position = base
	p.rotation.y = 0.0
	# a turma de boné reto: um retrato de cada
	var jeitos := [{"peca": "bone", "estilo": "reto", "cor": "#1c1d22", "cor2": "#e9e4d6"}, {"peca": "bone", "estilo": "curvo", "cor": "#2c4f9c", "cor2": "#e9e4d6"}, {"peca": "bone", "estilo": "tras", "cor": "#2f7a3f", "cor2": "#e3c43d"}]
	var k := 0
	for id in Jogo.TURMA:
		Partida.visual[id] = {"cabeca": jeitos[k % 3]}
		k += 1
		p.vestir(id)
		await _retrato(cam, "roupa_%s" % id, 0.5, 1.9)
	# o Danilo com tudo, de três lados
	Partida.visual.danilo = {"cabeca": jeitos[0], "olhos": {"peca": "oculos", "estilo": "escuro", "cor": "#141416", "cor2": "#1a262b"}, "pescoco": {"peca": "corrente", "estilo": "grossa", "cor": "#d8a832", "cor2": "#e9d27a"}, "tronco": {"peca": "colete", "estilo": "jeans", "cor": "#3c5c8a", "cor2": "#d9c38f"}}
	p.vestir("danilo")
	for q in [[0.0, "frente"], [0.9, "lado"], [PI, "costas"]]:
		await _retrato(cam, "roupa_danilo_tudo_" + q[1], q[0], 2.6)
	await _retrato(cam, "roupa_danilo_rosto", 0.25, 1.3)
	Partida.visual.jojo = {"cabeca": jeitos[1], "olhos": {"peca": "oculos", "estilo": "espelho", "cor": "#c9c9c6", "cor2": "#5fb0d6"}, "tronco": {"peca": "jaqueta", "estilo": "aberta", "cor": "#1e1f23", "cor2": "#b5382d"}}
	p.vestir("jojo")
	await _retrato(cam, "roupa_jojo_jaqueta", 0.5, 2.6)
	await _retrato(cam, "roupa_jojo_jaqueta_costas", PI - 0.5, 2.6)
	# andando: o boné vai junto
	p.set_physics_process(true)
	p.comando.mover = Vector2(0, 1)
	await _espera(0.5)
	p.comando.mover = Vector2.ZERO
	p.set_physics_process(false)
	await _retrato(cam, "roupa_jojo_andando", 0.6, 2.6)
	p.set_physics_process(true)
	p.vestir("danilo")
	# a loja
	var fotos_loja := [["porta", Vector3(0.3, 1.8, 4.6), Vector3(-1.5, 1.0, -4.0)], ["bones", Vector3(-1.2, 1.6, -1.2), Vector3(-3.0, 1.3, -5.6)], ["provador", Vector3(-0.5, 1.7, 1.4), Vector3(5.0, 1.2, -3.0)], ["balcao", Vector3(1.0, 1.6, 2.6), Vector3(4.4, 1.0, -0.6)], ["araras", Vector3(1.6, 1.7, 0.2), Vector3(-5.0, 1.0, 1.0)]]
	p.global_position = _em(Vector3(-3.0, 0, 4.0))
	for f in fotos_loja:
		cam.fov = 70.0
		cam.global_position = _em(f[1])
		cam.look_at(_em(f[2]))
		await _foto("roupa_loja_" + f[0])
	cam.global_position = _em(Vector3(5.0, 2.2, c.interiores.bone.d / 2 + 11.0))
	cam.look_at(_em(Vector3(-0.5, 2.0, c.interiores.bone.d / 2)))
	c.pedacos.garantir(cam.global_position, 90.0)
	await _espera(0.5)
	await _foto("roupa_loja_fora")
	cam.queue_free()
	jogo.local.camera.current = true
	jogo.tela.visible = true

func _retrato(cam: Camera3D, nome: String, giro: float, dist: float) -> void:
	## Câmera na altura do rosto, girando em volta dele (0 = de frente).
	var cab: Node3D = p._visual.find_child("cabeca", true, false)
	await _espera(0.15)
	var alvo := cab.global_position + Vector3(0, 0.28, 0) if dist < 2.0 else p.global_position + Vector3(0, 1.0, 0)
	var frente := -p.global_basis.z
	cam.fov = 40.0
	cam.global_position = alvo + (Basis(Vector3.UP, giro) * frente) * dist + Vector3(0, 0.15, 0)
	cam.look_at(alvo)
	await _foto(nome)
