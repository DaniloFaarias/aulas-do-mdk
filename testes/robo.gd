extends Node
## Joga sozinho e confere se o mundo funciona.
## Uso: godot --headless --path . --fixed-fps 60 res://testes/robo.tscn
## Com "-- fotos" (e janela), salva imagens em testes/fotos/
## Sem mais nada, roda tudo. Para ter resposta mais cedo, rode as partes ao mesmo tempo,
## cada uma num processo: "-- pista", "-- rua" e "-- historia".

var jogo: Jogo
var fotos := false
var _tempo := 0.0
var _falhas: Array[String] = []

class Vigia extends Logger:
	## Erro de script também reprova: uma prova que nem rodou não pode contar como passada.
	var erros: Array[String] = []
	func _log_error(_f: String, arquivo: String, linha: int, _c: String, porque: String, _e: bool, tipo: int, _p: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			erros.append("%s:%d %s" % [arquivo, linha, porque])

var _vigia := Vigia.new()

func _ready() -> void:
	OS.add_logger(_vigia)
	var pede := OS.get_cmdline_user_args()
	fotos = "fotos" in pede
	Partida.salvar = false
	var tudo := not ("pista" in pede or "rua" in pede or "historia" in pede)
	if tudo or "pista" in pede:
		await _pista()
	if tudo or "rua" in pede or "historia" in pede:
		await _cidade(tudo or "rua" in pede, tudo or "historia" in pede)
	_confere(_vigia.erros.is_empty(), "nenhum erro de script", ", ".join(_vigia.erros.slice(0, 3)))
	if _falhas.is_empty():
		print("ROBO: passou, %.0f s de jogo" % _tempo)
	for f in _falhas:
		printerr("ROBO: FALHOU ", f)
	get_tree().quit(0 if _falhas.is_empty() else 1)

func _cidade(rua: bool, historia: bool) -> void:
	jogo = (load("res://cenas/jogo.tscn") as PackedScene).instantiate()
	add_child(jogo)
	jogo.local.set_physics_process(false)
	RenderingServer.render_loop_enabled = not fotos  # sem isso as fotos demoram demais
	if rua:
		await _rua()
	if historia:
		await _historia()

func _confere(ok: bool, nome: String, detalhe = "") -> void:
	print("  ", "ok   " if ok else "ERRO ", nome, "  ", detalhe)
	if not ok:
		_falhas.append(nome)

func _espera(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame
		_tempo += 1.0 / 60.0

func _foto(nome: String, giro := INF, incl := -0.15) -> void:
	if not fotos:
		return
	if giro != INF:
		jogo.local.virar_para(giro, incl)
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	jogo.local._sem_mouse = -99.0
	for i in 3:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://testes/fotos/%s.png" % nome)
	RenderingServer.render_loop_enabled = false

func _por(p: Vector3) -> void:
	jogo.jogador.global_position = p + Vector3(0, 0.2, 0)
	jogo.jogador.velocity = Vector3.ZERO
	jogo.jogador.reset_physics_interpolation()

func _ir(destino: Vector3, chega := 0.8, limite := 40.0) -> bool:
	## Anda dentro do colégio pelo caminho navegável.
	var p := jogo.jogador
	var mapa := jogo.get_world_3d().navigation_map
	var t := 0.0
	while t < limite:
		var alvo := destino
		for c in NavigationServer3D.map_get_path(mapa, p.global_position, destino, true):
			if Vector2(c.x - p.global_position.x, c.z - p.global_position.z).length() > 0.35:
				alvo = c
				break
		if Vector2(destino.x - p.global_position.x, destino.z - p.global_position.z).length() < chega:
			break
		var d := alvo - p.global_position
		p.comando.olhar = atan2(-d.x, -d.z)
		p.comando.mover = Vector2(0, 1)
		p.comando.correr = true
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return t < limite

func _dirigir(destino: Vector3, limite := 120.0) -> bool:
	## Dirige pelas ruas, cruzamento por cruzamento.
	var p := jogo.jogador
	var t := 0.0
	var fim := jogo.cidade.no(roundi(destino.x / Cidade.P), roundi(destino.z / Cidade.P))
	p.carro.remove_meta("para")
	while t < limite and p.carro and p.carro.global_position.distance_to(fim) >= 10.0:
		var alvo := jogo.transito._pela_rua(p.carro, fim)
		var para: Vector2i = p.carro.get_meta("para")
		var reta := p.carro.global_position.distance_to(jogo.cidade.no(para.x, para.y)) > 25.0
		if not jogo.transito.desencalhar(p.carro, 1.0 / 60.0, 7.0, p.comando):
			jogo.transito._mirar(p.carro, alvo, 13.0 if reta else 7.0, p.comando)
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return p.carro != null and p.carro.global_position.distance_to(fim) < 10.0

func _usa() -> void:
	jogo.jogador.comando.usar = true
	await _espera(0.1)

func _pista() -> void:
	## Mede a física do carro num chão vazio, antes de abrir a cidade.
	Carro.carregar()
	var pi := Pista.new()
	add_child(pi)
	var fr := await pi.frenagem()
	var solta := await pi.curva(false)
	var mao := await pi.curva(true)
	var salto := await pi.salto(Carro.tipos.keys())
	for t in Carro.tipos:
		var nome: String = Carro.tipos[t].nome
		var f: Dictionary = fr[t]
		_confere(f.metros > 7.5 and f.metros < 18.0 and f.mergulho < -1.0 and f.empina > 0.5, nome + " freia com peso", "%.1f m a 54 km/h, mergulha %.1f°, empina %.1f°" % [f.metros, -f.mergulho, f.empina])
		var s: Dictionary = solta[t]
		var m: Dictionary = mao[t]
		_confere(s.graus > 3.0 and s.graus < 20.0, nome + " solta a traseira", "%.0f° sem freio de mão" % s.graus)
		_confere(m.graus > 12.0 and m.graus < 60.0 and m.graus > s.graus * 1.8, nome + " derrapa no freio de mão", "%.0f°" % m.graus)
		_confere(s.recupera < 1.5 and m.recupera < 1.5 and s.rodou < 45.0 and m.rodou < 45.0, nome + " volta para a reta sozinho", "%.2f s sem e %.2f s com freio de mão" % [s.recupera, m.recupera])
		_confere(s.inclina < -15.0 if Carro.tipos[t].has("moto") else s.inclina > 1.5, nome + " inclina na curva", "%.1f°" % s.inclina)
		var j: Dictionary = salto[t]
		_confere(absf(j.rampa - 14.0) < 2.0, nome + " acompanha a rampa", "%.1f°" % j.rampa)
		_confere(j.ar > 0.4 and j.ar < 1.4 and j.chao and j.tomba < 5.0 and j.afunda < -0.02 and j.depois > j.antes * 0.7, nome + " pousa e segue", "%.2f s no ar, sobe a %.1f m, afunda %.0f cm, %.0f → %.0f m/s" % [j.ar, j.altura, -j.afunda * 100, j.antes, j.depois])
	for t in Carro.tipos:
		var c := pi.carro(t, Vector3(0, 0, 600))
		var esq: Node3D = c._rodas[0]
		var pintou := false
		for m: MeshInstance3D in c.get_node("casco").find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var mt := m.get_active_material(i) as StandardMaterial3D
				pintou = pintou or (mt and mt.albedo_color.is_equal_approx(c.cor))
		var meia: float = 0.0 if c.dados.has("moto") else c.dados.W / 2
		_confere(pintou and c._rodas.size() == (2 if c.dados.has("moto") else 4) and absf(esq.position.z + c.dados.eixo) < 0.03 and absf(absf(esq.position.x) - meia) < 0.25, Carro.tipos[t].nome + " tem pintura e rodas no lugar")
		pi.limpa()
	var pneu := await pi.canto()
	_confere(pneu[0] < 0.05 and pneu[1] > 0.5, "pneu canta só quando derrapa", "%.2f na reta, %.2f derrapando" % pneu)
	_confere(fr.onibus.metros > fr.hatch.metros * 1.3 and fr.esportivo.metros < fr.hatch.metros, "cada um freia do seu jeito")
	var b := await pi.beirada()
	_confere(b.passou > 12.0 and b.altura < 0.1 and b.tomba < 5.0, "cai do degrau sem travar", "%.0f m" % b.passou)
	_confere(b.torto < 5.0 and b.deriva < 3.0, "pousa de lado sem capotar", "%.1f°" % b.torto)
	var g := await pi.meio_fio()
	_confere(g.passou > 20.0 and g.inclina > 1.0, "sobe no meio-fio e inclina", "%.1f°" % g.inclina)
	var igual := await pi.batida("hatch", "hatch")
	var pesado := await pi.batida("onibus", "hatch")
	var leve := await pi.batida("hatch", "onibus")
	_confere(igual.b > 6.0 and igual.a < 9.0, "batida mexe com os dois", "15 m/s: quem bate fica com %.1f, o outro sai a %.1f" % [igual.a, igual.b])
	_confere(pesado.b > igual.b * 1.3 and pesado.a > 8.0 and pesado.b < 22.0, "ônibus leva o carro embora", "%.1f e %.1f m/s" % [pesado.a, pesado.b])
	_confere(leve.b < igual.b * 0.5 and leve.a < 2.0, "carro quase não mexe o ônibus", "%.1f e %.1f m/s" % [leve.a, leve.b])
	var fila := await pi.fila()
	_confere(fila.values().all(func(f): return f > 0.3 and f < 6.0), "todos param atrás de um carro parado", "a %.1f m, o ônibus a %.1f m" % [fila.hatch, fila.onibus])
	var em_cima := await pi.montado()
	_confere(em_cima.values().all(func(y): return y < 0.1), "ninguém fica montado em outro carro", em_cima.values().map(func(y): return snappedf(y, 0.01)))
	var w := await pi.parede()
	_confere(w.raspa > 10.0 and w.sai > 3.0, "raspar na parede não gruda", "segue a %.1f m/s e sai %.1f m para o lado" % [w.raspa, w.sai])
	_confere(w.volta > 1.0 and w.frente > -10.1, "bate de frente e volta", "%.1f m/s" % w.volta)
	var cam := await pi.camera()
	_confere(cam.mao and cam.graus > 20.0, "Espaço puxa o freio de mão pelo Comando", "%.0f° de deriva" % cam.graus)
	_confere(cam.passo < 2.0 and cam.tranco < 0.2 and cam.atraso < 55.0 and cam.fim < 3.0, "câmera acompanha a derrapagem sem tranco", "gira até %.0f°/s, fica a até %.0f° do bico e volta a %.1f°" % [cam.passo * 60, cam.atraso, cam.fim])
	var pu := await pi.pulo()
	_confere(pu.altura > 0.85 and pu.altura < 1.15 and pu.ar > 0.4 and pu.ar < 0.8, "pulo sobe um metro e não repete no ar", "%.2f m, %.2f s" % [pu.altura, pu.ar])
	var co := await pi.corrida()
	_confere(co.arranca > 0.2 and co.arranca < 0.7 and co.para > 0.4 and co.para < 1.6 and co.volta > 0.4 and co.volta < 1.1, "corrida tem peso", "arranca em %.2f s, para em %.1f m, meia-volta em %.2f s" % [co.arranca, co.para, co.volta])
	var baixo := await pi.escalada(1.2)
	var alto := await pi.escalada(2.8)
	_confere(absf(baixo - 1.2) < 0.08 and alto < 0.1, "sobe em obstáculo baixo, não em muro alto", "%.2f m e %.2f m" % [baixo, alto])
	var lu := await pi.briga()
	_confere(lu.frente == 1 and lu.costas == 0 and lu.empurra > 0.1, "soco acerta só quem está na frente", "empurra %.1f m" % lu.empurra)
	_confere(lu.cai and lu.levanta, "inspetor cai com cinco socos e levanta depois")
	_confere(lu.dano > 30.0 and lu.esquivou == 0.0, "esquiva na hora certa evita o golpe", "parado perde %.0f, esquivando perde %.0f" % [lu.dano, lu.esquivou])
	_confere(lu.andou > 1.8 and lu.andou < 3.6 and lu.recuo > 0.8 and lu.recuo < 2.4 and lu.folego > 10.0, "esquiva anda e gasta fôlego", "%.1f m, para trás %.1f m, fôlego %.0f" % [lu.andou, lu.recuo, lu.folego])
	var ca := await pi.camera_a_pe()
	_confere(ca.dentro == 0 and ca.tapada == 0, "câmera não atravessa parede", "360 giros num canto, chega a %.2f m da cabeça" % ca.minimo)
	_confere(ca.treme < 1.0 and ca.sobe < 4.0, "câmera não treme", "%.2f cm de tranco, %.1f cm por quadro nos degraus" % [ca.treme, ca.sobe])
	_tempo += 75.0
	pi.free()

func _rua() -> void:
	var p := jogo.jogador
	var pt := jogo.cidade.pontos
	jogo.ceu.hora = 10.0
	await _espera(1.0)
	_confere(p.is_on_floor(), "jogador pisa na calçada", p.global_position)
	for id in Partida.missoes:
		_confere(pt.has(Partida.missoes[id].inicio), "missão %s tem lugar" % id)
		for s in Partida.missoes[id].passos:
			if s.tipo in ["chegar", "usar"]:
				_confere(pt.has(s.alvo), "lugar %s existe" % s.alvo)
	await _espera(12.0)
	var andando := 0
	for c in jogo.transito._ia:
		andando += int(c.velocidade > 1.0)
	_confere(jogo.transito.quantos() > 12 and andando > 4, "trânsito circula", "%d carros, %d andando" % [jogo.transito.quantos(), andando])
	_confere(jogo.gente.lista.size() > 15, "tem gente na rua", jogo.gente.lista.size())
	await _foto("01_rua_dia", PI * 0.5, -0.1)
	await _espera(45.0)
	var presos := 0
	for c in jogo.transito._ia:
		presos += int(jogo.transito._ia[c].travado > 12.0)
	_confere(presos <= 3, "trânsito não trava", "%d travados" % presos)
	_confere(["motor", "motor_moto", "pneu", "batida"].all(func(n): return jogo.sons._tocadores[n].stream is AudioStreamOggVorbis) and jogo.sons._tocadores["pneu"].stream.loop and not jogo.sons._tocadores["batida"].stream.loop, "sons do carro carregam")
	# teclado de verdade
	jogo.local.set_physics_process(true)
	var de := p.global_position
	Input.action_press("frente")
	Input.action_press("correr")
	await _espera(1.5)
	Input.action_release("frente")
	Input.action_release("correr")
	_confere(p.global_position.distance_to(de) > 4.0, "teclado move o jogador", "%.1f m" % p.global_position.distance_to(de))
	for t in [["pular", KEY_SPACE], ["golpear", KEY_J], ["esquivar", KEY_X]]:
		var fez := [""]
		var ouve := func(n): fez[0] = n
		p.agiu.connect(ouve)
		for liga in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = t[1]
			e.pressed = liga
			Input.parse_input_event(e)
			await _espera(0.1)
		await _espera(1.2)
		p.agiu.disconnect(ouve)
		_confere(fez[0] in {"pular": ["pular", "subir"], "golpear": ["soco"], "esquivar": ["recuo", "esquiva"]}[t[0]], "tecla faz " + t[0], fez[0])
	var g: Dictionary = jogo.gente.lista[0]
	_por(g.no.global_position + Vector3(0, 0, 1.0))
	p.rotation.y = 0.0
	Partida.procurado = 0.0
	p.comando.golpear = true
	await _espera(0.5)
	_confere(g.get("caido", 0.0) > 0.0 and Partida.procurado > 0.0, "pedestre leva soco, cai e a inspetoria sabe")
	Partida.procurado = 0.0
	for o: Carro in get_tree().get_nodes_in_group("carros"):  # ninguém passando na vaga
		if o.global_position.distance_to(pt["portao_colegio"]) < 25.0:
			jogo.transito.largar(o)
			o.free()
	var meu := jogo.transito.criar("hatch", pt["portao_colegio"] + Vector3(0, 0.1, 6.5), -PI / 2)
	_por(meu.global_position + Vector3(0, 0, -1.7))
	await _espera(0.2)
	for liga in [true, false]:
		var e := InputEventAction.new()
		e.action = "usar"
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.1)
	de = meu.global_position
	Input.action_press("frente")
	await _espera(1.5)
	Input.action_release("frente")
	_confere(p.carro == meu and meu.global_position.distance_to(de) > 3.0, "E entra no carro e W acelera", "%s, andou %.1f m" % [p.carro.dados.nome if p.carro else "a pé", meu.global_position.distance_to(de)])
	if p.carro != meu or meu.global_position.distance_to(de) <= 3.0:
		for o: Carro in get_tree().get_nodes_in_group("carros"):
			if o.global_position.distance_to(meu.global_position) < 8.0:
				print("    perto: ", o.dados.nome, " ", o.global_position - meu.global_position, " v ", o.velocidade, " meu" if o == meu else "")
	jogo.local.set_physics_process(false)
	meu.velocidade = 0.0
	if p.carro:
		p.sair()
	_por(pt["portao_colegio"] + Vector3(0, 0, 1.5))
	jogo.chamar_turma()
	await _espera(1.0)
	_confere(jogo.turma.size() == 3, "turma vem")
	await _espera(4.0)
	await _foto("02_turma", p.rotation.y, -0.1)
	# cada tipo de veículo anda
	for tipo in Carro.tipos:
		for o: Carro in get_tree().get_nodes_in_group("carros"):  # libera a pista
			if o.global_position.distance_to(Vector3(Cidade.P * 2 + 24, 0, Cidade.P * 2)) < 28.0:
				jogo.transito.largar(o)
				o.free()
		var c := jogo.transito.criar(tipo, Vector3(Cidade.P * 2 + 14, 0.2, Cidade.P * 2 + 2.3), -PI / 2)
		await _espera(0.4)
		c.ligado = true
		c.comando.mover = Vector2(0, 1)
		var x := c.global_position.x
		await _espera(1.6)
		_confere(c.global_position.x - x > 2.5, "%s anda" % c.dados.nome, "%.1f m" % (c.global_position.x - x))
		c.free()
	# rouba um carro do trânsito e dirige
	for tenta in 4:  # o carro está andando, então pode escapar
		for c in jogo.transito._ia:
			if not c.dados.has("moto") and c.tipo != "onibus":
				_por(c.global_position + c.global_basis.x * -2.0)
				break
		await _espera(0.05)
		await _usa()
		if p.carro:
			break
	_confere(p.carro != null and Partida.procurado >= 1.0, "pega carro do trânsito e fica procurado")
	if p.carro:
		p.carro.acender(false)
		p.carro.global_position = Vector3(Cidade.P * 5 - 20, 0.2, Cidade.P * 3 - 2.3)  # sempre o mesmo caminho
		p.carro.rotation.y = PI / 2
		var saiu := _tempo
		var ok := await _dirigir(pt["praca"])
		_confere(ok, "dirige pela cidade até a praça", "%s, %.0f s" % [p.global_position.snappedf(0.1), _tempo - saiu])
		await _foto("03_carro", p.carro.rotation.y + 0.12, -0.17)
	Partida.procurado = 0.0
	Partida.aprontou(3.0)
	await _espera(9.0)
	_confere(jogo.transito.viaturas.size() == 2, "viaturas perseguem", jogo.transito.viaturas.map(func(v): return int(v.global_position.distance_to(p.global_position))))
	await _foto("04_viaturas")
	var perto := INF
	for i in 25:
		Partida.procurado = 3.0
		await _espera(1.0)
		for v in jogo.transito.viaturas:
			perto = minf(perto, v.global_position.distance_to(p.global_position))
		if perto < 20.0:
			break
	_confere(perto < 20.0, "viatura chega no jogador", "%.0f m" % perto)
	if p.carro and fotos:
		await _fotos_do_carro()
	Partida.procurado = 0.0
	p.vida = 100.0
	if p.carro:
		p.carro.velocidade = 0.0
		await _usa()
	_confere(p.carro == null, "sai do carro")

func _fotos_do_carro() -> void:
	## O mesmo trecho de rua, vazio: derrapando com o freio de mão e mergulhando numa freada.
	Partida.procurado = 0.0
	var p := jogo.jogador
	var c := p.carro
	for foto in ["19_derrapagem", "20_freada"]:
		for o: Carro in get_tree().get_nodes_in_group("carros"):
			if o != c and o.global_position.distance_to(Vector3(Cidade.P * 2 + 40, 0, Cidade.P * 2)) < 60.0:
				jogo.transito.largar(o)
				o.free()
		c.global_position = Vector3(Cidade.P * 2 + 14, 0.1, Cidade.P * 2 + 2.3)
		c.rotation = Vector3(0, -PI / 2, 0)
		c.lateral = 0.0
		c.velocidade = 16.0
		p.comando.mover = Vector2(0, 1)
		await _espera(0.5)
		var derrapa: bool = foto == "19_derrapagem"
		p.comando.mover = Vector2(-1, 1) if derrapa else Vector2(0, -1)
		p.comando.freio_mao = derrapa
		await _espera(0.7 if derrapa else 0.35)
		await _foto(foto, c.rotation.y + (0.3 if derrapa else 1.3), -0.14)
		p.comando.freio_mao = false
		p.comando.mover = Vector2.ZERO
		await _espera(1.5)
	# todos os veículos lado a lado, no gramado da praça
	var vitrine := []
	for t in Carro.tipos:
		var i := vitrine.size()
		var v := jogo.transito.criar(t, jogo.cidade.pontos["praca"] + Vector3(-13 + i % 6 * 5.0, 0.3, 14 + i / 6 * 9.0), PI + 0.5)
		vitrine.append(v)
	await _espera(0.5)
	jogo.local.set_process(false)
	jogo.local.camera.global_position = jogo.cidade.pontos["praca"] + Vector3(0, 8, 35)
	jogo.local.camera.look_at(jogo.cidade.pontos["praca"] + Vector3(0, 0, 17))
	await _foto("21_veiculos")
	jogo.local.set_process(true)
	for v in vitrine:
		v.free()
	await _foto("22_de_perto", c.rotation.y + 2.6, -0.05)
	if fotos:
		if p.carro:
			p.sair()
		await _espera(0.5)
		var sala: Vector3 = jogo.cidade.pontos["praca"] + Vector3(0, 0.1, 22)
		for t in [["23_pulo", "pular", 0.2, 0.0], ["24_soco", "golpear", 0.17, 0.0], ["25_cambalhota", "esquivar", 0.2, 1.0]]:
			_por(sala)
			p.rotation.y = 0.0
			p.comando.olhar = 0.0
			p.comando.mover = Vector2(0, 1.0 if t[1] != "golpear" else 0.0)
			await _espera(0.4)
			p.comando.set(t[1], true)
			await _espera(t[2])
			jogo.local.virar_para(1.9, -0.05)
			await _foto(t[0])
			p.comando.mover = Vector2.ZERO
			await _espera(1.0)

func _historia() -> void:
	if jogo.turma.is_empty():  # rodando só esta parte: a turma já estaria na rua
		jogo.chamar_turma()
	var p := jogo.jogador
	var pt := jogo.cidade.pontos
	for l in [["05_praca", "praca", 0.0], ["06_centro", "mercado", 0.5], ["07_atacadao", "atacadao", 0.3], ["08_vila", "oficina", 0.4], ["09_estacao", "estacao", 0.3], ["10_cemiterio", "cemiterio", 0.0], ["11_lago", "lago", 0.2]]:
		_por(pt[l[1]] + Vector3(0, 0, 5))
		p.comando.olhar = l[2]
		p.rotation.y = l[2]
		await _espera(3.0)
		_confere(p.global_position.y > -0.5, "chão em " + l[1], p.global_position)
		await _foto(l[0], l[2], -0.02)
	# sobe o morro pela escadaria
	var base := jogo.cidade.centro(0, 3)
	_por(base + Vector3(0, 0, 36))
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(0, 1)
	await _espera(17.0)
	p.comando.mover = Vector2.ZERO
	_confere(p.global_position.y > 7.0, "sobe a escadaria do morro", p.global_position)
	await _foto("12_morro", PI, -0.2)
	# coleta
	jogo.ceu.hora = 18.0
	_por(pt["mercado"])
	await _espera(0.3)
	await _usa()
	_confere(Partida.missao == "cebola" and Partida.itens.size() == 6, "missão de coleta começa")
	while not Partida.itens.is_empty() and _tempo < 900.0:
		_por(Partida.itens[0])
		await _espera(0.2)
	_por(pt["mercado"])
	await _espera(0.3)
	_confere("cebola" in Partida.feitas, "cumpre a missão da cebola", Partida.dinheiro)
	await _foto("13_fim_de_tarde", 0.9, -0.05)
	# a primeira noite
	jogo.chamar_turma()
	jogo.ceu.hora = 22.5
	_por(pt["portao_colegio"])
	await _espera(5.0)
	_confere(jogo.gente.lista.size() < 6 and jogo.transito.limite == 2, "madrugada esvazia a rua")
	await _foto("14_madrugada", 0.25, 0.0)
	await _usa()
	_confere(Partida.missao == "primeira_noite", "a primeira noite começa")
	_por(pt["entrada"] + Vector3(0, 0, 1))
	p.vida = 100000.0
	await _espera(0.4)
	_confere(Partida.passo == 1, "entra no colégio")
	await _foto("15_colegio", 0.2, -0.03)
	_confere(await _ir(pt["disjuntor"], 0.9), "acha o disjuntor")
	await _usa()
	_confere(Partida.energia and jogo.inspetor.estado != Inspetor.Estado.DORMINDO, "luz liga, inspetor acorda")
	_confere(await _ir(pt["caderno"], 0.9, 60.0), "acha o caderno")
	await _usa()
	_confere(Partida.passo == 3, "pega o caderno")
	var col := jogo.cidade.colegio.global_position
	jogo.inspetor.global_position = col + Vector3(6, 0.1, -27.9)
	jogo.inspetor.rotation.y = PI / 2
	_por(col + Vector3(-1, 0, -27.9))
	p.rotation.y = -PI / 2
	p.comando.olhar = -PI / 2
	jogo.local.virar_para(-PI / 2, 0.02)
	await _espera(0.45)
	_confere(jogo.inspetor.estado == Inspetor.Estado.PERSEGUE, "inspetor vê e persegue")
	await _foto("16_inspetor")
	var antes := p.vida
	await _espera(4.0)
	_confere(p.vida < antes, "inspetor alcança e fere")
	p.vida = 100.0
	Partida.passo = 3
	var c := jogo.transito.criar("besouro", pt["portao_colegio"] + Vector3(0, 0, 5.4), -PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.2)
	await _usa()
	_confere(p.carro == c and Partida.passo == 4, "foge no besouro")
	await _espera(0.5)
	await _foto("17_fuga", p.carro.rotation.y + 0.35 if p.carro else 0.0, -0.12)
	c.global_position = pt["praca"] + Vector3(0, 0.2, 5)
	await _espera(0.3)
	_confere("primeira_noite" in Partida.feitas, "cumpre a primeira noite", Partida.dinheiro)
	if fotos:
		jogo.tela.abrir_mapa(true)
		await _foto("18_mapa")
		jogo.tela.abrir_mapa(false)
	if p.carro:
		c.velocidade = 0.0
		await _usa()
	for id in Jogo.TURMA:
		jogo.trocar(id)
	_confere(true, "os dez bonecos carregam")
