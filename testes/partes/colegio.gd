extends ParteRobo
## O Colégio MDK: entrar andando, portas, escada, cada cômodo, portão, muro, relógio, energia e alunos.

const COMODOS := ["refeitorio", "diretoria", "sala_inspetor", "biblioteca", "manutencao", "mezanino", "sala_1", "sala_2"]

var c: Colegio
var p: Personagem
var pt: Dictionary

func _init() -> void:
	ordem = 5

func jogar() -> void:
	c = jogo.cidade.colegio
	p = jogo.jogador
	pt = jogo.cidade.pontos
	jogo.local.set_physics_process(false)
	Partida.missao = ""
	Partida.energia = false
	Partida.procurado = 0.0
	if p.carro:
		p.sair()
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	p.vida = 100000.0
	jogo.inspetor.dormir()
	jogo.ceu.hora = 10.0
	await _planta()
	await _a_pe()
	await _portas()
	await _camera()
	await _alunos()
	_relogio()
	await _portao()
	await _muro()
	await _inspetor()
	await _energia()
	if fotos:
		await _album()
	p.vida = 100.0
	Partida.procurado = 0.0
	jogo.ceu.hora = 10.0
	_por(jogo.cidade.nasce + Vector3(0, 0, 1.5))
	await _espera(0.5)

func _no_mundo(x: float, y: float, z: float) -> Vector3:
	return c.global_position + Vector3(x, y, z)

func _raio(a: Vector3, b: Vector3) -> Dictionary:
	return c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))

func _planta() -> void:
	## Montagem, âncoras e navegação.
	var t0 := Time.get_ticks_msec()
	var outro := Colegio.new()
	outro.position.y = -500.0
	jogo.add_child(outro)
	var levou := Time.get_ticks_msec() - t0
	outro.free()
	_confere(levou < 1500, "o colégio monta rápido", "%d ms" % levou)
	_confere(c.terreno == Rect2(110, -165, 200, 157.5), "o terreno é o combinado")
	var presas := []
	for n in c.pontos:
		if not _livre_em(c.pontos[n]):
			presas.append(n)
	_confere(presas.is_empty() and c.pontos.size() >= 12, "nenhuma âncora dentro de parede", presas)
	_confere(c.ronda().size() == 5 and c.ronda().all(c.dentro) and COMODOS.all(func(n): return c.dentro(pt[n])) and c.dentro(pt["dormitorio_colegio"]) and c.dentro(pt["entrada"]) and not c.dentro(pt["portao_colegio"]) and not c.dentro(_no_mundo(0, 0, -30)), "dentro() sabe o que tem telhado")
	var a: Vector3 = pt["corredor_a"]
	var b: Vector3 = pt["corredor_b"]
	_confere(absf(a.distance_to(b) - 7.0) < 0.1 and _raio(a + Vector3(0, 1.4, 0), b + Vector3(0, 1.4, 0)).is_empty(), "corredor reto e livre", a.distance_to(b))
	_confere(pt["inspetor"].distance_to(pt["disjuntor"]) > 25.0, "o inspetor dorme longe do disjuntor", "%.0f m" % pt["inspetor"].distance_to(pt["disjuntor"]))
	var planta := jogo.cidade.plantas.filter(func(q): return c.terreno.encloses(q[0]))
	_confere(planta.size() >= 8, "o campus aparece no radar e no mapa", planta.size())
	await _espera(0.2)
	var mapa := c.get_world_3d().navigation_map
	var ruins := []
	for n in COMODOS + ["dormitorio_colegio", "inspetor", "disjuntor", "caderno", "ronda_1", "ronda_2", "ronda_3", "ronda_4", "ronda_5"]:
		var cam := NavigationServer3D.map_get_path(mapa, _no_mundo(0, 0, 3), pt[n], true)
		if cam.is_empty() or cam[-1].distance_to(pt[n]) > 0.8:
			ruins.append("%s (%s)" % [n, cam[-1] if cam.size() else "sem caminho"])
	_confere(ruins.is_empty(), "do portão se chega a todo cômodo pela navegação", ruins)

func _a_pe() -> void:
	## Com o corpo do jogador, do portão a cada cômodo e de volta.
	_por(pt["portao_colegio"])
	await _espera(0.2)
	_confere(await _ir(pt["entrada"], 0.8, 60.0) and p.global_position.y > 0.5, "do portão ao saguão a pé", p.global_position)
	for n in COMODOS:
		var ok := await _ir(pt[n], 0.9, 60.0)
		_confere(ok and absf(p.global_position.y - pt[n].y) < 0.5, "chega andando: " + n, p.global_position)
	_confere(await _ir(pt["dormitorio_colegio"], 0.9, 90.0), "chega andando: dormitório", p.global_position)
	_confere(await _ir(pt["portao_colegio"] - Vector3(0, 0, 4), 1.5, 60.0), "e volta para o portão")
	# a escada, sem navegação: reto pelo tapete
	_por(_no_mundo(0, 0.65, ColegioFora.PRINCIPAL - 10.0))
	p.comando.olhar = 0.0
	p.comando.correr = false
	p.comando.mover = Vector2(0, 1)
	await _espera(8.5)
	p.comando.mover = Vector2.ZERO
	_confere(absf(p.global_position.y - ColegioDentro.CIMA) < 0.15, "sobe a escadaria até o mezanino", p.global_position)
	p.comando.olhar = PI
	p.comando.mover = Vector2(0, 1)
	await _espera(8.0)
	p.comando.mover = Vector2.ZERO
	_confere(absf(p.global_position.y - ColegioDentro.F) < 0.15, "e desce", p.global_position)

func _porta_de(sala: String) -> ColegioPorta:
	var melhor: ColegioPorta = null
	for d in c.salas.portas:
		if not melhor or d.global_position.distance_to(pt[sala]) < melhor.global_position.distance_to(pt[sala]):
			melhor = d
	return melhor

func _portas() -> void:
	var d := _porta_de("refeitorio")
	for x in c.salas.portas:
		x.fechar()
	_por(_no_mundo(0, 0.65, ColegioFora.PRINCIPAL - 8.0))
	await _espera(1.0)
	var eixo := d.global_basis.z
	var pe := d.global_position - Vector3(0, 1, 0)
	_por(pe + eixo * 1.4)
	await _espera(0.3)
	_confere(d._k == 0.0 and not _raio(d.global_position + eixo, d.global_position - eixo).is_empty(), "porta fechada segura gente e olhar")
	var dica := jogo.dica()
	var ouviu := [0]
	var ouve := func(_n, _f, _t): ouviu[0] += 1
	c.fez_som.connect(ouve)
	await _usa()
	await _espera(0.6)
	_confere(dica == "E  abrir a porta" and d._k == 1.0 and ouviu[0] > 0 and _raio(d.global_position + eixo, d.global_position - eixo).is_empty(), "E abre a porta, com som", "'%s', %.1f, %d sons" % [dica, d._k, ouviu[0]])
	var ponta := (d._folhas[0].global_transform * Vector3(d.larg / 2, 0, 0)) - d.global_position
	_confere(ponta.dot(eixo) < 0.0, "a folha abre para longe de quem usa")
	dica = jogo.dica()
	await _usa()
	await _espera(0.6)
	_confere(dica == "E  fechar a porta" and d._k == 0.0 and not d._trava.disabled, "E fecha a porta", dica)
	# fechar em cima de alguém não prende
	await _usa()
	await _espera(0.4)
	_por(pe)
	d.fechar()
	await _espera(1.0)
	var esperou := d._k > 0.0 and d._trava.disabled
	p.comando.olhar = atan2(-eixo.x, -eixo.z)
	p.comando.mover = Vector2(0, 1)
	await _espera(1.2)
	p.comando.mover = Vector2.ZERO
	await _espera(0.6)
	_confere(esperou and p.global_position.distance_to(pe) > 1.2 and d._k == 0.0, "porta não fecha em cima de ninguém", "%.1f m, porta em %.1f" % [p.global_position.distance_to(pe), d._k])
	# correndo, abre no encontrão
	_por(pe + eixo * 3.0)
	p.folego = 100.0
	p.comando.olhar = atan2(eixo.x, eixo.z)
	p.comando.correr = true
	p.comando.mover = Vector2(0, 1)
	await _espera(1.1)
	p.comando.mover = Vector2.ZERO
	_confere(d.to_local(p.global_position).z < -1.0, "quem chega correndo passa direto", d.to_local(p.global_position))
	# e a turma também não fica para trás da porta
	d.fechar()
	await _espera(0.8)
	var amigo := Personagem.new()
	amigo.id = "enzo"
	amigo.amigo_de = p
	jogo.add_child(amigo)
	amigo.lanterna.visible = false
	amigo.global_position = pe + eixo * 2.5 + Vector3(0, 0.1, 0)
	_por(pe - eixo * 4.0)
	await _espera(4.0)
	_confere(d.to_local(amigo.global_position).z < 0.0, "a turma abre a porta para seguir", d.to_local(amigo.global_position))
	amigo.free()
	c.fez_som.disconnect(ouve)

func _camera() -> void:
	## A câmera de verdade, em volta do jogador, nunca fica do outro lado da parede nem do teto.
	var fora_da_sala := []
	var coladas := {}
	for n in ["entrada", "corredor_a", "mezanino", "sala_1", "refeitorio", "diretoria", "biblioteca", "manutencao"]:
		_por(pt[n])
		await _espera(0.4)
		coladas[n] = 0
		for k in 12:
			jogo.local.virar_para(k * TAU / 12.0, -0.12)
			for q in 4:
				await get_tree().process_frame
			var olho := jogo.local.camera.global_position
			if not _raio(p.global_position + Vector3(0, 1.5, 0), olho).is_empty() or not c.dentro(olho):
				fora_da_sala.append("%s %d" % [n, k])
			coladas[n] += int(olho.distance_to(p.global_position + Vector3(0, 1.5, 0)) < 1.2)
	_confere(fora_da_sala.is_empty(), "câmera não atravessa parede", fora_da_sala)
	_confere(coladas.values().all(func(x): return x <= 4), "cômodo tem folga para a câmera", coladas)

func _alunos() -> void:
	_por(_no_mundo(0, 0.1, -10))
	await _espera(1.0)
	var antes := c.alunos.map(func(a): return a.global_position)
	await _espera(6.0)
	var andaram := 0
	for i in mini(antes.size(), c.alunos.size()):
		andaram += int(antes[i].distance_to(c.alunos[i].global_position) > 1.0)
	_confere(c.alunos.size() >= 12 and andaram >= 3, "de dia tem aluno no campus", "%d, %d andando" % [c.alunos.size(), andaram])
	var a: ColegioAluno = c.alunos[1]
	_por(a.global_position + Vector3(0, 0, 0.9))
	await _espera(0.2)
	p.rotation.y = 0.0
	p.comando.golpear = true
	await _espera(0.6)
	_confere(c.alunos.any(func(x): return x._caido > 0.0) and Partida.procurado > 0.0, "bater em aluno chama a inspetoria", Partida.procurado)
	Partida.procurado = 0.0
	jogo.ceu.hora = 20.0
	await _espera(0.3)
	_confere(c.alunos.is_empty(), "de noite o pátio esvazia", c.alunos.size())

func _relogio() -> void:
	## Três e quinze: o ponteiro das horas passou um quarto do 3 e o dos minutos aponta para o 3.
	var ruim := []
	for h in [[3.25, 97.5, 90.0], [12.0, 0.0, 0.0], [21.5, 285.0, 180.0]]:
		c.fora.atualizar(h[0], 0.0, false)
		for par in c.fora.ponteiros:
			for k in 2:
				var ang := fposmod(rad_to_deg(-par[k].rotation.z), 360.0)
				if absf(wrapf(ang - h[k + 1], -180.0, 180.0)) > 0.5:
					ruim.append("%s: %.1f" % [h[0], ang])
	_confere(c.fora.ponteiros.size() == 4 and ruim.is_empty(), "o relógio da torre marca a hora do jogo", ruim)

func _passa_no_portao(de: float, para: float) -> bool:
	_por(_no_mundo(0.6, 0.1, de))
	await _espera(0.2)
	p.comando.olhar = 0.0 if para < de else PI
	p.comando.correr = true
	p.folego = 100.0
	p.comando.mover = Vector2(0, 1)
	await _espera(1.6)
	p.comando.mover = Vector2.ZERO
	return signf(p.global_position.z - c.global_position.z - ColegioFora.MURO) == signf(para - ColegioFora.MURO)

func _portao() -> void:
	jogo.ceu.hora = 21.9
	_por(_no_mundo(20, 0.1, -2))
	await _espera(0.5)
	_confere(c.portao.aberto and await _passa_no_portao(11.0, 4.0), "antes das 22h o portão está aberto")
	_por(_no_mundo(20, 0.1, -2))
	jogo.ceu.hora = 21.995
	await _espera(4.0)
	_confere(not c.portao.aberto and c.portao._k == 0.0, "o portão fecha às 22h", jogo.ceu.relogio())
	_confere(not await _passa_no_portao(11.0, 4.0), "fechado, não passa")
	var falou := [""]
	var ouve := func(t): falou[0] = t
	Partida.falou.connect(ouve)
	var trinco: Node3D = get_tree().get_nodes_in_group("usaveis").filter(func(n): return n is ColegioPortao.Trinco)[0]
	trinco.usar(p)
	_confere(not c.portao.aberto and "muro" in falou[0], "por fora ele não abre, mas conta do muro", falou[0])
	Partida.falou.disconnect(ouve)
	# por dentro, ninguém fica preso
	_por(_no_mundo(2.0, 0.1, 6.0))
	await _espera(0.3)
	var dica := jogo.dica()
	await _usa()
	await _espera(2.6)
	_confere(dica == "E  abrir o portão" and c.portao.aberto and await _passa_no_portao(4.0, 11.0), "por dentro sempre abre com E", dica)
	_por(_no_mundo(20, 0.1, -2))
	await _espera(12.0)
	_confere(not c.portao.aberto and c.portao._k == 0.0, "e fecha de novo sozinho")
	# fechar com alguém no meio espera
	c.portao.segurar(3.0)
	await _espera(2.5)
	_por(_no_mundo(0, 0.1, ColegioFora.MURO))
	await _espera(4.0)
	_confere(c.portao._k > 0.0 and c.portao._trava.disabled, "o portão não fecha em cima de ninguém", c.portao._k)
	_por(_no_mundo(20, 0.1, -2))
	await _espera(4.0)
	# carro que ficou lá dentro sai
	var carro := jogo.transito.criar("hatch", _no_mundo(0, 0.1, -1), PI)
	_por(carro.global_position + Vector3(2.0, 0, 0))
	await _espera(0.2)
	p.entrar(carro)
	await _espera(0.5)
	_confere(c.portao.aberto, "carro de dentro sai de madrugada")
	p.sair()
	carro.free()
	_por(_no_mundo(20, 0.1, -2))
	await _espera(8.0)
	# a primeira noite
	Partida.missao = "primeira_noite"
	await _espera(2.6)
	_confere(c.portao.aberto and c.portao._k == 1.0, "na primeira noite o portão fica aberto")
	Partida.missao = ""
	await _espera(3.0)
	jogo.ceu.hora = 4.995
	await _espera(3.5)
	_confere(c.portao.aberto and c.portao._k == 1.0, "o portão abre às 5h", jogo.ceu.relogio())

func _muro() -> void:
	## Fechado, dá para pular onde o muro caiu, dos dois lados, e só ali.
	jogo.ceu.hora = 23.0
	for s in [1.0, -1.0]:
		var de := _no_mundo(ColegioFora.BRECHA, 0.1, ColegioFora.MURO + s * 0.75)
		_por(de)
		p.comando.correr = false
		p.comando.olhar = 0.0 if s > 0.0 else PI
		p.rotation.y = p.comando.olhar
		p.comando.mover = Vector2(0, 1)
		await _espera(0.2)
		p.comando.pular = true
		await _espera(1.8)
		p.comando.mover = Vector2.ZERO
		var z := p.global_position.z - c.global_position.z - ColegioFora.MURO
		_confere(z * s < -0.4 and p.global_position.y < 0.5, "pula o muro caído " + ("de fora para dentro" if s > 0.0 else "de dentro para fora"), p.global_position)
	var passou := []
	for x in [-60.0, -18.0, 25.0, 70.0]:
		_por(_no_mundo(x, 0.1, ColegioFora.MURO + 0.75))
		p.comando.olhar = 0.0
		p.rotation.y = 0.0
		p.comando.mover = Vector2(0, 1)
		for k in 3:
			await _espera(0.3)
			p.comando.pular = true
		await _espera(0.8)
		p.comando.mover = Vector2.ZERO
		if p.global_position.z - c.global_position.z < ColegioFora.MURO:
			passou.append(x)
	_confere(passou.is_empty(), "no resto o muro segura", passou)

func _inspetor() -> void:
	## Sai da sala dele, abre as portas e vai aonde precisar, até no pátio.
	var i := jogo.inspetor
	for d in c.salas.portas:
		d.fechar()
	_por(_no_mundo(60, 0.1, 2))  # longe, para ele não caçar ninguém
	p.lanterna.visible = false
	await _espera(0.8)
	i.global_position = pt["inspetor"]
	i.reset_physics_interpolation()
	i.acordar()
	i._i = 0
	var portas_antes := c.salas.portas.filter(func(d): return d.aberta).size()
	var abriu := 0
	var chegou := {}
	var t := 0.0
	while t < 260.0 and chegou.size() < 5:
		await _espera(0.25)
		t += 0.25
		p.vida = 100000.0
		abriu = maxi(abriu, c.salas.portas.filter(func(d): return d.aberta).size())
		for k in 5:
			if i.global_position.distance_to(c.ronda()[k]) < 1.4:
				chegou[k] = true
	_confere(portas_antes == 0 and abriu > 0 and chegou.size() == 5, "o inspetor abre as portas e faz a ronda inteira, escada incluída", "%d pontos em %.0f s, está em %s" % [chegou.size(), t, i.global_position])
	# persegue alguém que foge para o pátio
	i.global_position = pt["entrada"]
	i.reset_physics_interpolation()
	_por(_no_mundo(0, 0.1, -50))
	i.presa = p
	i.estado = Inspetor.Estado.PERSEGUE
	i._perdeu = 0.0
	i._nav.target_position = p.global_position
	await _espera(6.0)
	_confere(not c.dentro(i.global_position), "a perseguição sai do prédio", i.global_position)
	i.dormir()
	i.global_position = pt["inspetor"]
	p.vida = 100000.0

func _claro(sala: int) -> float:
	## Quanta luz os cômodos têm agora: soma das luzes acesas que iluminam aquele.
	var s := 0.0
	for l in c.salas.luzes:
		if l[0].light_cull_mask & (1 << sala):
			s += l[0].light_energy
	return s

func _energia() -> void:
	_por(pt["entrada"])
	Partida.energia = false
	var saguao: int = ColegioDentro.FORMA["saguao"]
	jogo.ceu.hora = 10.0
	c._energia(false)
	await _espera(0.2)
	var dia := _claro(saguao)
	var cinza := ColegioObra._penumbra
	_confere(dia > 1.5 and cinza > 0.9 and not c.salas.acesa, "de dia tem luz de janela mesmo sem energia", "%.1f, céu %.2f" % [dia, cinza])
	c._energia(true)
	await _espera(0.2)
	_confere(c.salas.acesa and _claro(saguao) > dia, "de dia as lâmpadas funcionam")
	jogo.ceu.hora = 23.0
	await _espera(0.2)
	_confere(not c.salas.acesa and _claro(saguao) < 0.05 and ColegioObra._penumbra < 0.3, "de madrugada, sem a chave geral, é escuro", _claro(saguao))
	Partida.energia = true
	Partida.energia_mudou.emit(true)
	await _espera(0.2)
	_confere(c.salas.acesa and _claro(saguao) > 5.0, "o disjuntor traz a luz de volta", _claro(saguao))
	c._energia(false)
	await _espera(0.1)
	var piscou := not c.salas.acesa
	c._energia(true)
	await _espera(0.1)
	_confere(piscou and c.salas.acesa, "a loucura do Souza apaga e acende")
	jogo.inspetor.dormir()
	jogo.ceu.hora = 19.5
	await _espera(0.2)
	var acesas := c.fora.vidros.filter(func(v): return v.emission_energy_multiplier > 0.3).size()
	jogo.ceu.hora = 3.0
	await _espera(0.2)
	var tarde := c.fora.vidros.filter(func(v): return v.emission_energy_multiplier > 0.3).size()
	_confere(acesas == 4 and tarde == 0, "janelas acendem à noite e dormem de madrugada", "%d às 19h30, %d às 3h" % [acesas, tarde])
	Partida.energia = false

# ---------- fotos ----------

func _vista(nome: String, hora: float, de: Vector3, para: Vector3, fov := 68.0) -> void:
	## Foto de uma câmera solta, em metros a partir do colégio.
	jogo.ceu.hora = hora
	jogo.ceu.terror = 1.0 if jogo.ceu.madrugada() else 0.0
	c.portao.ja(hora)
	await _espera(0.4)
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.near = 0.08
	cam.far = 900.0
	cam.fov = fov
	jogo.add_child(cam)
	cam.global_position = c.global_position + de
	cam.look_at(c.global_position + para)
	cam.make_current()
	jogo.local.set_process(false)
	jogo.tela.visible = false
	await _foto("col_" + nome)
	jogo.tela.visible = true
	jogo.local.set_process(true)
	jogo.local.camera.make_current()
	cam.free()

func _album() -> void:
	var pr := ColegioFora.PRINCIPAL
	c.salas.entrada.escancarar()
	_por(_no_mundo(-2, 0.1, -10))
	await _espera(2.0)
	await _vista("campus", 16.0, Vector3(-26, 34, 65.9), Vector3(-1, 5.5, -36), 44.0)
	await _vista("portao", 9.0, Vector3(3, 2.2, 17), Vector3(0, 5, -20))
	await _vista("patio", 14.0, Vector3(-3, 2.4, -33), Vector3(0, 4, -62), 44.0)
	await _vista("dormitorio_fora", 15.0, Vector3(-38, 3, -30), Vector3(-56, 3.5, -58))
	await _vista("quadra", 15.0, Vector3(48, 4, 4), Vector3(68, 1.5, -12))
	await _vista("noite_fora", 19.6, Vector3(-9, 2.4, -18), Vector3(2, 7, -62))
	await _vista("madrugada_fora", 1.0, Vector3(-9, 2.4, -18), Vector3(2, 7, -62))
	_por(_no_mundo(-1.2, 0.7, pr - 7))
	p.rotation.y = 0.0
	await _vista("saguao", 15.0, Vector3(-1, 2.95, pr - 0.4), Vector3(0.25, 3.5, pr - 14), 44.0)
	await _vista("saguao_noite", 20.0, Vector3(-1, 2.95, pr - 0.4), Vector3(0.25, 3.5, pr - 14), 44.0)
	p.lanterna.visible = true
	p.apontar_lanterna(0.0)
	await _vista("saguao_escuro", 1.0, Vector3(-1, 2.95, pr - 0.4), Vector3(0.25, 3.5, pr - 14), 44.0)
	Partida.energia = true
	await _vista("saguao_madrugada_com_luz", 1.0, Vector3(-1, 2.95, pr - 0.4), Vector3(0.25, 3.5, pr - 14), 44.0)
	Partida.energia = false
	p.lanterna.visible = false
	await _vista("saguao_de_cima", 11.0, Vector3(8.2, 6.6, pr - 18), Vector3(-3, 1.5, pr - 3))
	for v in [["refeitorio", Vector3(-10.5, 2.6, -1.4), Vector3(-20, 1.6, -9)], ["diretoria", Vector3(10.3, 2.6, -11.9), Vector3(14.5, 1.4, -4)], ["inspetoria", Vector3(19.4, 2.6, -11.5), Vector3(24.5, 1.8, -5)], ["corredor", Vector3(-13, 2.4, -24.2), Vector3(6, 1.6, -24.2)], ["biblioteca", Vector3(-4.6, 2.7, -27), Vector3(-10.5, 1.2, -34)], ["manutencao", Vector3(4.2, 2.6, -27.4), Vector3(11, 1.4, -35)], ["sala_1", Vector3(-13, 6.9, -23), Vector3(-4, 5.4, -29)], ["sala_2", Vector3(3, 6.9, -23), Vector3(10, 5.2, -29)]]:
		_por(_no_mundo(0, 0.7, pr - 20) if v[0] != "corredor" else pt["corredor_a"])
		await _vista(v[0], 10.0, v[1] + Vector3(0, 0, pr), v[2] + Vector3(0, 0, pr))
	await _vista("dormitorio", 10.0, Vector3(-45.5, 2.4, -65), Vector3(-58, 1.0, -61))
	# do jeito que se joga: a câmera do jogador, de madrugada, com a lanterna
	jogo.ceu.hora = 1.0
	jogo.ceu.terror = 1.0
	for v in [["jogo_corredor_escuro", "corredor_a", -PI / 2], ["jogo_manutencao_escuro", "disjuntor", 0.3], ["jogo_biblioteca_escuro", "caderno", 0.2]]:
		_por(pt[v[1]] + Vector3(-0.5, 0, 1.0))
		p.rotation.y = v[2]
		p.comando.olhar = v[2]
		p.lanterna.visible = true
		await _espera(0.6)
		await _foto("col_" + v[0], v[2], -0.08)
