extends Node
## Joga sozinho e confere se o mundo funciona.
## Uso: godot --headless --path . --fixed-fps 60 res://testes/robo.tscn
## Com "-- fotos" (e janela), salva imagens em testes/fotos/
## Sem mais nada, roda tudo. Para ter resposta mais cedo, rode as partes ao mesmo tempo,
## cada uma num processo: "-- pista", "-- rua", "-- historia", "-- cenas", "-- poderes" e "-- missoes".
## "cenas" e "missoes" ainda se dividem: "-- missoes 1de3", "-- missoes 2de3" e "-- missoes 3de3".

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
	var tudo := not ("pista" in pede or "rua" in pede or "historia" in pede or "cenas" in pede or "poderes" in pede or "missoes" in pede)
	if tudo or "pista" in pede:
		_poses()
		await _pista()
	if tudo or "rua" in pede or "historia" in pede or "cenas" in pede or "poderes" in pede or "missoes" in pede:
		await _cidade(tudo or "rua" in pede, tudo or "historia" in pede, tudo or "cenas" in pede, tudo or "poderes" in pede, tudo or "missoes" in pede)
	_confere(_vigia.erros.is_empty(), "nenhum erro de script", ", ".join(_vigia.erros.slice(0, 3)))
	if _falhas.is_empty():
		print("ROBO: passou, %.0f s de jogo" % _tempo)
	for f in _falhas:
		printerr("ROBO: FALHOU ", f)
	get_tree().quit(0 if _falhas.is_empty() else 1)

func _cidade(rua: bool, historia: bool, cenas: bool, poderes: bool, missoes: bool) -> void:
	jogo = (load("res://cenas/jogo.tscn") as PackedScene).instantiate()
	add_child(jogo)
	jogo.local.set_physics_process(false)
	RenderingServer.render_loop_enabled = not fotos  # sem isso as fotos demoram demais
	if rua:
		await _rua()
	if historia:
		await _historia()
	if cenas:
		await _cenas()
	if missoes:
		await _missoes()
	if poderes:
		await _poderes()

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
	if t >= limite:
		print("    parou em %s, %s, indo para %s, vida %.0f, ação '%s', esbarra em %s, turma %s" % [p.global_position, "no carro" if p.carro else "a pé", destino, p.vida, p.acao, _esbarra(p), jogo.turma.map(func(x): return x.global_position)])
		print("    caminho ", NavigationServer3D.map_get_path(mapa, p.global_position, destino, true))
	return t < limite

func _esbarra(p: CharacterBody3D) -> Array:
	var r := []
	for i in p.get_slide_collision_count():
		var o := p.get_slide_collision(i).get_collider() as Node
		if o and absf(p.get_slide_collision(i).get_normal().y) < 0.7:
			r.append("%s em %s" % [o.name, p.get_slide_collision(i).get_position()])
	return r

func _limpar_rua(p: Vector3, d: float) -> void:
	## Tira o trânsito de perto, para um carro qualquer não entrar na frente do teste.
	for o: Carro in get_tree().get_nodes_in_group("carros"):
		if o.global_position.distance_to(p) < d and o != jogo.jogador.carro:
			jogo.transito.largar(o)
			o.free()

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
	if t >= limite and p.carro:
		print("    carro preso em %s, virado %.2f, esbarra em %s, perto %s" % [p.carro.global_position, p.carro.rotation.y, _esbarra(p.carro), get_tree().get_nodes_in_group("carros").filter(func(o): return o != p.carro and o.global_position.distance_to(p.carro.global_position) < 8.0).map(func(o): return o.global_position)])
	return p.carro != null and p.carro.global_position.distance_to(fim) < 10.0

func _usa() -> void:
	jogo.jogador.comando.usar = true
	await _espera(0.1)

func _poses() -> void:
	## Toca todas as animações num boneco: juntas válidas, pé no chão e troca de pose sem pulo.
	var m: Node3D = (load("res://assets/bonecos/danilo.glb") as PackedScene).instantiate()
	add_child(m)
	var a := Animador.new(m)
	_confere(Animador._clipes.size() == 28, "28 animações carregam", Animador._clipes.size())
	var ruins := []
	for nome in Animador._clipes:
		for k in 41:
			a._clipe(nome, k / 40.0)
			if not a._h.is_finite() or a._h.length() > 1.0 or a._q.any(func(q): return not q.is_normalized()):
				ruins.append(nome)
				break
	_confere(ruins.is_empty(), "poses são válidas", ruins)
	var pe := func() -> float:  # ponto mais baixo dos dois pés
		var y := INF
		for l in ["L", "R"]:
			y = minf(y, (m.find_child("canela_" + l, true, false) as Node3D).to_global(Vector3(0, -0.297, 0)).y)
		return y
	for t in [["parado", 0.0, 0.0], ["andando", 2.0, 0.0], ["correndo", 6.2, 0.0], ["agachado", 1.0, 1.0]]:
		var baixo := INF
		var alto := -INF
		var salto := 0.0
		var antes := Quaternion.IDENTITY
		for k in 240:
			a.atualizar(1.0 / 60.0, t[1], Animador.DE_PE, t[2])
			var q := (a._j[6] as Node3D).quaternion
			if k > 60:
				baixo = minf(baixo, pe.call())
				alto = maxf(alto, pe.call())
				salto = maxf(salto, rad_to_deg(q.angle_to(antes)))
			antes = q
		_confere(baixo > -0.12 and baixo < 0.08 and alto < 0.32, "pé no chão " + t[0], "de %.2f a %.2f m" % [baixo, alto])
		_confere(salto < 25.0, "perna sem pulo " + t[0], "%.1f graus por quadro" % salto)
	m.free()

func _objetos_e_rastro() -> void:
	## Peças de fora carregam e têm crédito; o carro que canta pneu risca o chão e solta fumaça.
	var creditos := FileAccess.get_file_as_string("res://assets/CREDITOS.md")
	_confere("animacoes/turma.json" in creditos and "objetos/" in creditos, "animações e objetos têm crédito")
	for f in ["banco", "cacamba", "cacamba_aberta", "palete", "blocos", "tabuas", "conteiner_verde", "conteiner_cinza", "palmeira", "arbusto", "capim", "flor_amarela", "flor_vermelha"]:
		var malha := Texturas.objeto(f)
		_confere(malha.get_surface_count() > 0 and malha.get_aabb().size.length() > 0.1, "objeto " + f, malha.get_aabb().size)
	var c: Carro = jogo.transito.criar("hatch", jogo.cidade.pontos["praca"] + Vector3(0, 0.3, 20), 0.0)
	await _espera(0.5)
	var antes := jogo.rastro.riscos
	_por(jogo.cidade.pontos["praca"] + Vector3(6, 0, 20))
	c.ligado = true
	c.velocidade = 12.0
	c.comando.freio_mao = true
	await _espera(0.6)
	_confere(jogo.rastro.riscos > antes + 6, "pneu risca o chão", "%d tiras" % (jogo.rastro.riscos - antes))
	_confere(c.find_children("*", "CPUParticles3D", false, false).size() == 1, "pneu solta fumaça")
	antes = jogo.rastro._mm.visible_instance_count
	_confere(antes <= Rastro.TIRAS, "marcas têm limite", antes)
	c.free()
	await _espera(0.2)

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
	_confere(Tela.versao() == "" and jogo.tela._txt.versao.visible, "versão só aparece no site")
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
	await _objetos_e_rastro()
	_por(pt["portao_colegio"] + Vector3(0, 0, 1.5))
	await _espera(0.5)
	_limpar_rua(p.global_position, 25.0)
	# teclado de verdade
	jogo.local.set_physics_process(true)
	var de := p.global_position
	Input.action_press("frente")
	Input.action_press("correr")
	await _espera(1.5)
	Input.action_release("frente")
	Input.action_release("correr")
	_confere(p.global_position.distance_to(de) > 4.0, "teclado move o jogador", "%.1f m, esbarra em %s" % [p.global_position.distance_to(de), _esbarra(p)])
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
	for x in jogo.gente.lista:  # um calmo e sozinho: o soco pega quem estiver mais perto
		if x.medo <= 0.0 and x.fora == Vector3.ZERO and jogo.gente.lista.all(func(y): return y == x or y.no.global_position.distance_to(x.no.global_position) > 5.0):
			g = x
			break
	g.para = 3.0
	_limpar_rua(g.no.global_position, 20.0)
	_por(g.no.global_position + Vector3(0, 0, 1.0))
	await _espera(0.3)
	p.rotation.y = 0.0
	Partida.procurado = 0.0
	p.comando.golpear = true
	await _espera(0.5)
	_confere(g.get("caido", 0.0) > 0.0 and Partida.procurado > 0.0, "pedestre leva soco, cai e a inspetoria sabe", "a %.2f m, medo %.1f, ação '%s', caíram %d, esbarra em %s" % [p.global_position.distance_to(g.no.global_position), g.medo, p.acao, jogo.gente.lista.filter(func(y): return y.get("caido", 0.0) > 0.0).size(), _esbarra(p)])
	Partida.procurado = 0.0
	_limpar_rua(pt["portao_colegio"], 25.0)  # ninguém passando na vaga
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
			# sozinho na rua: o E pega o carro mais perto, que podia ser um estacionado
			if not c.dados.has("moto") and c.tipo != "onibus" and get_tree().get_nodes_in_group("carros").all(func(o): return o == c or o.global_position.distance_to(c.global_position) > 9.0):
				_por(c.global_position + c.global_basis.x * -2.0)
				break
		await _espera(0.05)
		await _usa()
		if p.carro:
			break
	_confere(p.carro != null and Partida.procurado >= 1.0, "pega carro do trânsito e fica procurado", "carro %s, procurado %.2f" % [p.carro, Partida.procurado])
	if p.carro:
		p.carro.acender(false)
		p.carro.global_position = Vector3(Cidade.P * 5 - 20, 0.2, Cidade.P * 3 - 2.3)  # sempre o mesmo caminho
		p.carro.rotation.y = PI / 2
		var saiu := _tempo
		var ok := await _dirigir(pt["praca"])
		_confere(ok, "dirige pela cidade até a praça", "%s, %.0f s" % [p.global_position.snappedf(0.1), _tempo - saiu])
		await _foto("03_carro", p.carro.rotation.y + 0.12, -0.17)
	await _espera(3.0)  # o carro para antes: andando, um pedestre no caminho somaria outra estrela
	Partida.procurado = 0.0
	Partida.aprontou(3.0)
	await _espera(9.0)
	_confere(jogo.transito.viaturas.size() == 2, "viaturas perseguem", jogo.transito.viaturas.map(func(v): return int(v.global_position.distance_to(p.global_position))) + ["procurado %.2f" % Partida.procurado])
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
		for i in 180:  # a viatura pode estar empurrando, e andando ninguém desce
			p.carro.velocidade = 0.0
			p.carro.lateral = 0.0
			await _espera(0.02)
			if p.carro.plano().length() < 0.5:
				break
		await _usa()
	_confere(p.carro == null, "sai do carro", "" if not p.carro else "a %.1f m/s, missão '%s', a %.1f m da praça" % [p.carro.plano().length(), Partida.missao, p.global_position.distance_to(pt["praca"])])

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
	await _pula_cena("cebola_inicio")
	while not Partida.itens.is_empty() and _tempo < 900.0:
		_por(Partida.itens[0])
		await _espera(0.2)
	_por(pt["mercado"])
	await _espera(0.3)
	_confere("cebola" in Partida.feitas, "cumpre a missão da cebola", Partida.dinheiro)
	await _pula_cena("cebola_fim")
	await _foto("13_fim_de_tarde", 0.9, -0.05)
	# a primeira noite
	jogo.chamar_turma()
	jogo.ceu.hora = 22.5
	_por(pt["portao_colegio"])
	p.vida = 100000.0  # um inspetor da rua pode aparecer durante a espera
	await _espera(5.0)
	_confere(jogo.gente.lista.size() < 6 and jogo.transito.limite == 2, "madrugada esvazia a rua")
	await _foto("14_madrugada", 0.25, 0.0)
	await _usa()
	_confere(Partida.missao == "primeira_noite", "a primeira noite começa")
	await _pula_cena("primeira_noite_inicio")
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
	_limpar_rua(pt["portao_colegio"], 30.0)  # o E pega o carro mais perto, e um da rua pode estar passando
	var c := jogo.transito.criar("besouro", pt["portao_colegio"] + Vector3(0, 0, 5.4), -PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.2)
	await _usa()
	_confere(p.carro == c and Partida.passo == 4, "foge no besouro", "%s, passo %d, vida %.0f, a %.1f m" % [p.carro.dados.nome if p.carro else "a pé", Partida.passo, p.vida, p.global_position.distance_to(c.global_position)])
	await _espera(0.5)
	await _foto("17_fuga", p.carro.rotation.y + 0.35 if p.carro else 0.0, -0.12)
	c.global_position = pt["praca"] + Vector3(0, 0.2, 5)
	await _espera(0.3)
	_confere("primeira_noite" in Partida.feitas, "cumpre a primeira noite", Partida.dinheiro)
	await _pula_cena("primeira_noite_fim")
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

# ---------- cutscenes ----------

func _livre() -> bool:
	## O controle voltou inteiro: câmera do jogador, corpo visível e a tela limpa.
	var p := jogo.jogador
	return Partida.cena == "" and not p.em_cena and p.visible and get_viewport().get_camera_3d() == jogo.local.camera and jogo.cena.atores.is_empty() and jogo.tela._radar.visible and not jogo.tela._txt.legenda.visible

func _carro_perto(p: Personagem) -> float:
	var perto := INF
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		perto = minf(perto, c.global_position.distance_to(p.global_position))
	return perto

func _pula_cena(id: String) -> void:
	## Pula com o Comando, como o teclado faz.
	var abriu: bool = Partida.cena == id and jogo.jogador.em_cena
	await _espera(0.6)
	jogo.jogador.comando.pular = true
	await _espera(0.5)
	_confere(abriu and _livre(), "cena %s começa e pode ser pulada" % id)

func _cenas() -> void:
	var p := jogo.jogador
	if p.carro:
		p.sair()
	Partida.missao = ""
	Partida.procurado = 0.0
	for m in Partida.missoes:
		_confere(Partida.cenas.has(m + "_inicio") and Partida.cenas.has(m + "_fim"), "missão %s tem começo e fim filmados" % m)
	var mundo := p.get_world_3d().direct_space_state
	var fatia := _fatia()
	var qual := -1
	for id: String in Partida.cenas:
		qual += 1
		if qual % fatia[1] != fatia[0] - 1:
			continue
		jogo.ceu.hora = 22.5 if id.begins_with("primeira") else 11.0
		_por(jogo.cidade.pontos[Partida.cenas[id].ancora])
		Partida.puxou = p
		p.vida = 100000.0  # idem: a espera é de madrugada
		await _espera(4.5 if id == "primeira_noite_inicio" else 0.5)
		p.vida = 100.0
		var de := p.global_position
		Partida.abrir_cena(id)
		var planos: Array = Partida.cenas[id].planos
		var previsto := 0.0
		var ruim: Array[String] = []
		for k in planos.size():
			previsto += planos[k].tempo
			if planos[k].has("fala") and planos[k].tempo < 1.2 + planos[k].fala.length() / 17.0:
				ruim.append("plano %d curto para ler" % k)
		var levou := 0.0
		var viu := -1
		p.comando.mover = Vector2(0, 1)  # andar não vale durante a cena
		while Partida.cena != "" and levou < previsto + 3.0:
			await get_tree().process_frame
			_tempo += 1.0 / 60.0
			var c := jogo.cena
			levou = maxf(levou + 0.0001, c._total)  # o relógio da cena: tirar foto também gasta quadros
			if Partida.cena == "" or c.plano < 0:
				break
			var d: Dictionary = planos[c.plano]
			var olho := c.camera.global_position
			var ponto := PhysicsShapeQueryParameters3D.new()
			ponto.shape = SphereShape3D.new()
			ponto.shape.radius = 0.15
			ponto.collision_mask = 1
			ponto.transform.origin = olho
			if not mundo.intersect_shape(ponto, 1).is_empty() and not "plano %d com a câmera na parede" % c.plano in ruim:
				ruim.append("plano %d com a câmera na parede" % c.plano)
			if c._t > float(d.tempo) * 0.6 and viu != c.plano:
				viu = c.plano
				for n in c.atores:
					if c.atores[n].no.visible and c.atores[n].no.global_position.distance_to(olho - Vector3(0, 1.3, 0)) < 0.9:
						ruim.append("plano %d com %s colado na câmera" % [viu, n])
				if d.has("quem") and not d.get("voz", false):
					var rosto: Vector3 = c.atores[d.quem].no.global_position + Vector3(0, 1.4, 0)
					var tela := c.camera.unproject_position(rosto) / get_viewport().get_visible_rect().size
					if c.camera.is_position_behind(rosto) or tela.x < 0.08 or tela.x > 0.92 or tela.y < 0.15 or tela.y > 0.85:
						ruim.append("plano %d não mostra quem fala (%.2f, %.2f)" % [viu, tela.x, tela.y])
					elif mundo.intersect_ray(PhysicsRayQueryParameters3D.create(olho, rosto, 1)):
						ruim.append("plano %d com algo na frente de quem fala" % viu)
					for n in c.atores:  # nem outro ator pode tapar
						var no: Node3D = c.atores[n].no
						if n != d.quem and no.visible and c.atores[n].anim:
							var perto := Geometry3D.get_closest_point_to_segment(no.global_position + Vector3(0, 1.4, 0), olho, rosto)
							if perto.distance_to(no.global_position + Vector3(0, 1.4, 0)) < 0.38:
								ruim.append("plano %d com %s tapando quem fala" % [viu, n])
					var costas: float = (c.atores[d.quem].no.global_basis * Vector3.FORWARD).dot((olho - rosto).normalized())
					if costas < 0.1:
						ruim.append("plano %d mostra as costas de quem fala" % viu)
				var alto := get_viewport().get_visible_rect().size
				for f in 2:
					if jogo.tela._faixas[f].size.y < alto.y * 0.1 or jogo.tela._faixas[f].size.x < alto.x * 0.99:
						ruim.append("plano %d sem faixa preta" % viu)
				if fotos:
					await _foto("cena_%s_%d" % [id, viu])
		p.comando.mover = Vector2.ZERO
		_confere(absf(levou - previsto - Cena.PISCA) < 0.3, "cena %s vai até o fim" % id, "%.1f s, %d planos" % [levou, planos.size()])
		_confere(ruim.is_empty(), "cena %s bem filmada" % id, ", ".join(ruim))
		_confere(_livre() and Vector2(p.global_position.x - de.x, p.global_position.z - de.z).length() < 0.1, "cena %s devolve o controle" % id, "cena '%s', corpo visível %s, vida %.0f, radar %s, saiu %s do lugar, carro mais perto a %.1f m" % [Partida.cena, p.visible, p.vida, jogo.tela._radar.visible, p.global_position - de, _carro_perto(p)])
	# caído, ninguém começa missão; o hospital vem depois
	jogo.ceu.hora = 18.0
	_por(jogo.cidade.pontos["mercado"])
	await _espera(0.3)
	p.levar_dano(1000.0)
	await _usa()
	_confere(p.vida == 0.0 and Partida.missao == "" and Partida.cena == "", "caído não começa missão", Partida.missao)
	for k in 60:
		await get_tree().create_timer(0.1).timeout
		if p.vida > 0.0:
			break
	_confere(p.vida == 100.0 and p.global_position.distance_to(jogo.cidade.pontos["hospital"]) < 2.0, "acorda no hospital")
	await _espera(0.5)  # chega um pouco acima do chão
	# quem puxa a missão pode ser quem já está na cena
	jogo.trocar("kevin")
	Partida.abrir_cena("capacete_inicio")
	await _espera(0.2)
	var papel := jogo.cena._papel("jogador")
	_confere(papel != "kevin" and Partida.personagens.has(papel), "Kevin não conversa com ele mesmo", papel)
	p.levar_dano(50.0)
	_confere(p.vida == 100.0, "ninguém se machuca durante a cena")
	# carro do trânsito que parou em cima do jogador escondido não pode empurrá-lo depois
	var lugar := p.global_position
	var intruso := jogo.transito.criar("hatch", lugar + Vector3(0.4, 0.1, 0), 0.0)
	intruso.do_transito = true
	# teclado de verdade pula
	await _espera(0.5)
	for liga in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_SPACE
		e.pressed = liga
		Input.parse_input_event(e)
		await _espera(0.1)
	await _espera(0.5)
	_confere(_livre(), "Espaço pula a cena")
	_confere(p.global_position.distance_to(lugar) < 0.1, "carro em cima do jogador não o empurra depois da cena", "%.2f m" % p.global_position.distance_to(lugar))
	if is_instance_valid(intruso):
		intruso.free()
	# o relógio da missão espera a cena, e quem chega de carro continua no carro
	var c := jogo.transito.criar("hatch", jogo.cidade.pontos["praca"] + Vector3(0, 0.1, 2), 0.0)
	p.entrar(c)
	await _espera(0.2)  # senta antes, senão ele ainda está no Atacadão
	c.velocidade = 12.0
	Partida.missao = "regra67"
	Partida.passo = 1
	Partida.tempo = 30.0
	Partida.abrir_cena("regra67_inicio")
	await _espera(1.0)
	_confere(Partida.tempo == 30.0 and not c.visible and c.velocidade == 0.0, "relógio e carro esperam a cena")
	p.comando.pular = true
	await _espera(0.6)
	_confere(_livre() and p.carro == c and c.visible and Partida.tempo < 30.0, "carro volta depois da cena", "livre %s, no carro %s, carro visível %s, tempo %.1f, missão %s, cena %s" % [_livre(), p.carro == c, c.visible, Partida.tempo, Partida.missao, Partida.cena])
	Partida.terminar(false)
	p.sair()
	jogo.trocar("danilo")

# ---------- poderes ----------

func _bicho(longe: Vector3) -> Inspetor:
	## Inspetor de teste, acordado, virado para o jogador.
	var i := Inspetor.new()
	i.na_rua = true
	i.rota = [_arena + Vector3(-14, 0.2, 0), _arena + Vector3(14, 0.2, 0)]
	jogo.add_child(i)
	i.global_position = _arena + longe + Vector3(0, 0.2, 0)
	i.rotation.y = atan2(longe.x, longe.z)
	i.reset_physics_interpolation()
	i.acordar()
	return i

func _pedestre(longe: Vector3) -> Dictionary:
	jogo.gente.criar(_quadra, _lado, "gente_%d" % randi_range(1, 12), 0.0)
	var g: Dictionary = jogo.gente.lista[-1]
	g.fora = _arena + longe - jogo.gente._lugar(_quadra, _lado)[0]
	g.no.global_position = _arena + longe
	return g

var _arena := Vector3.ZERO
var _quadra := Vector2i.ZERO
var _lado := 0.5

func _palco(id: String) -> void:
	## Rua vazia, jogador inteiro no meio, sem recarga nem efeito do teste anterior.
	jogo.poderes.encerrar_tudo()
	jogo.poderes._recarga.clear()
	for i in get_tree().get_nodes_in_group("inimigos"):
		if i != jogo.inspetor:
			i.free()
	for g in jogo.gente.lista:
		g.no.free()
	jogo.gente.lista.clear()
	for m in get_tree().get_nodes_in_group("minis") + get_tree().get_nodes_in_group("circulos"):
		m.free()
	_limpar_rua(_arena, 60.0)
	var p := jogo.jogador
	p.vestir(id)
	p.comando = Comando.new()
	p.vida = 100.0
	p.folego = 100.0
	p._cansado = false
	Partida.procurado = 0.0
	_por(_arena)
	await _espera(0.4)

func _poder(qual: int, id := "") -> bool:
	if id != "":
		await _palco(id)
	jogo.jogador.comando.poder = qual
	await _espera(0.07)
	return jogo.poderes.falta(jogo.jogador, qual) > 2.0

func _poderes() -> void:
	var p := jogo.jogador
	var po := jogo.poderes
	var feitos := {}
	po.usou.connect(func(q: Personagem, d: Dictionary): feitos["%s %s" % [q.id, d.id]] = true)
	jogo.local.set_physics_process(false)
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	if p.carro:
		p.sair()
	jogo.ceu.hora = 10.0
	jogo.inspetor.dormir()
	# meio da rua, no meio da quadra da praça
	_quadra = Vector2i(int(jogo.cidade.pontos["praca"].x / Cidade.P), int(jogo.cidade.pontos["praca"].z / Cidade.P))
	_arena = jogo.cidade.centro(_quadra.x, _quadra.y) + Vector3(0, 0, Cidade.P / 2)
	_por(_arena)
	await _espera(1.0)

	var total := 0
	var certos := true
	for id in Jogo.TURMA:
		var quem: Object = po._gente[id]
		for d in Poderes.lista(id):
			total += 1
			certos = certos and quem.has_method(d.id) and d.recarga >= 5 and d.fala != "" and jogo.sons._tocadores.has(d.som)
	_confere(total == 29 and certos, "29 poderes com função, recarga, fala e som", total)

	# Danilo
	var i: Inspetor
	await _palco("danilo")
	i = _bicho(Vector3(0, 0, -5))
	await _espera(0.3)
	var via := i.estado == Inspetor.Estado.PERSEGUE
	await _poder(0)
	_confere(via and not i.ve(p) and i.estado != Inspetor.Estado.PERSEGUE and jogo.cidade.apagao > 5.0 and jogo.transito.cegas > 5.0, "Hackear cega o inspetor e apaga a cidade")
	await _espera(7.2)
	_confere(not i.perdido() and jogo.cidade.apagao <= 0.0, "Hackear acaba")
	await _palco("danilo")
	i = _bicho(Vector3(0, 0, -5))
	var g := _pedestre(Vector3(3, 0, 0))
	await _poder(1)
	await _espera(4.0)
	_confere(p.vida == 100.0 and i.efeitos.tem("encantado") and i.global_position.distance_to(p.global_position) > 1.8 and g.feitico == "encantado", "Feromônios param inspetor e pedestre")
	await _foto("60_feromonios", 0.5, -0.15)
	var sumiu := 0
	for n in 60:
		po._recarga.clear()
		po.parar(p, "invisivel")
		p.comando.poder = 2
		await _espera(0.02)
		sumiu += int(p.efeitos.tem("invisivel"))
	_confere(sumiu > 35 and sumiu < 58, "Abandono do Danilo falha às vezes", "sumiu %d de 60" % sumiu)

	# Enzo
	await _palco("enzo")
	jogo.chamar_turma()
	await _espera(0.3)
	var a: Personagem = jogo.turma[0]
	a.folego = 5.0
	p.folego = 5.0
	await _poder(0)
	p.comando.mover = Vector2(0, 1)
	p.comando.correr = true
	await _espera(1.0)
	_confere(p.folego == 100.0 and a.folego == 100.0 and a.efeitos.tem("folego"), "Cebola enche o fôlego da turma")
	jogo.chamar_turma()
	await _palco("enzo")
	i = _bicho(Vector3(0, 0, -2.5))
	await _poder(1)
	await _espera(0.5)
	_confere(i._caido and i.global_position.distance_to(_arena) > 4.0, "Giro joga o inspetor longe", "%.1f m" % i.global_position.distance_to(_arena))
	await _espera(0.4)
	_confere(p._visual.transform.is_equal_approx(Poder.EM_PE), "Giro devolve o boneco reto")
	await _palco("enzo")
	await _poder(2)
	p.levar_dano(50.0)
	p.comando.mover = Vector2(1, 0)
	p.comando.correr = true
	await _espera(1.0)
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	_confere(p.vida == 100.0 and v > Personagem.CORRER * 1.2, "Ficar seco corre muito e não leva dano", "%.1f m/s" % v)
	p.comando.mover = Vector2.ZERO
	po.parar(p, "rapido")
	p.levar_dano(10.0)
	_confere(p.folego < 5.0 and p.vida == 90.0 and p._visual.scale.is_equal_approx(Vector3.ONE), "Ficar seco cobra o fôlego no fim")

	await _palco("enzo")
	i = _bicho(Vector3(0, 0, -2))
	await _poder(2)
	await _espera(1.5)
	_confere(p.vida == 100.0 and i._caido, "quem bate em protegido cai")

	# Jojo
	await _palco("jojo")
	jogo.chamar_turma()
	await _espera(0.2)
	jogo.turma[0].vida = 20.0
	jogo.turma[1].vida = 0.0
	p.vida = 30.0
	await _poder(0)
	_confere(p.vida == 100.0 and jogo.turma.all(func(x): return x.vida == 100.0), "Curar cura a turma e levanta quem caiu")
	jogo.chamar_turma()
	await _palco("jojo")
	i = _bicho(Vector3(0, 0, -5))
	await _espera(0.3)
	via = i.estado == Inspetor.Estado.PERSEGUE
	Partida.procurado = 3.0
	await _poder(1)
	await _espera(0.1)
	_confere(via and not i.ve(p) and i.estado != Inspetor.Estado.PERSEGUE and not jogo.transito.a_vista(p), "Abandono do Jojo some da vista")
	await _foto("61_abandono", 0.4, -0.15)
	Partida.procurado = 0.0
	await _espera(8.2)
	_confere(not p.efeitos.tem("invisivel") and p._visual.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.material_override == null), "Abandono devolve a cor")
	await _palco("jojo")
	i = _bicho(Vector3(0, 0, -4))
	await _poder(2)
	await _espera(2.5)
	_confere(p.vida == 100.0 and i._caido, "Músculos: quem encosta voa")

	# Davi
	await _palco("davi")
	i = _bicho(Vector3(0, 0, -5))
	await _poder(0)
	await _espera(2.0)
	_confere(po.minis.size() == 4 and i.efeitos.tem("distraido") and p.vida == 100.0, "Minis distraem o inspetor", "ele está a %.1f m" % i.global_position.distance_to(p.global_position))
	await _foto("62_minis", 0.4, -0.2)
	await _espera(9.5)
	_confere(get_tree().get_nodes_in_group("minis").is_empty() and not i.perdido(), "Minis vão embora")
	await _palco("davi")
	i = _bicho(Vector3(0, 0, -3))
	await _poder(1)
	await _espera(0.9)
	_confere(i._caido and p._visual.basis.y.y < -0.9, "Break gira de cabeça e derruba")
	await _foto("63_break", 0.4, -0.1)
	await _espera(2.0)
	_confere(p._visual.transform.is_equal_approx(Poder.EM_PE), "Break termina de pé")
	await _palco("davi")
	Partida.procurado = 4.0
	i = _bicho(Vector3(0, 0, -5))
	await _poder(2)
	await _espera(2.0)
	_confere(Partida.procurado == 0.0 and i.global_position.distance_to(p.global_position) > 9.0, "Calma aí zera o procurado e manda embora", "%.1f m" % i.global_position.distance_to(p.global_position))

	# Alizum
	await _palco("alizum")
	i = _bicho(Vector3(0, 0, -5))
	await _poder(0)
	await _espera(0.5)
	_confere(not i.visible and not i.ameaca() and po.inimigos(_arena, 20.0).is_empty(), "Exorcizar bane o inspetor")
	i.efeitos.passar(60.0)
	_confere(i.visible and i.collision_layer == 4 and i.global_position.distance_to(p.global_position) > 10.0, "Banido volta longe", "%.1f m" % i.global_position.distance_to(p.global_position))
	await _palco("alizum")
	p.comando.olhar = PI / 2
	var de := p.global_position
	await _poder(1)
	_confere(p.global_position.distance_to(de) > 8.0 and absf(p.global_position.y - de.y) < 0.5, "Força maior reaparece lá na frente", "%.1f m" % p.global_position.distance_to(de))
	await _palco("alizum")
	_por(Vector3(-20, 0.2, _arena.z))
	await _espera(0.2)
	p.comando.olhar = PI / 2
	await _poder(1)
	_confere(p.global_position.x > -24.5, "Força maior não sai da cidade", p.global_position)
	await _palco("alizum")
	await _poder(2)
	i = _bicho(Vector3(0, 0, -7))
	var perto := INF
	for k in 240:
		await _espera(1.0 / 60.0)
		perto = minf(perto, i.global_position.distance_to(_arena))
	_confere(perto > 4.6 and p.vida == 100.0 and i.estado == Inspetor.Estado.PERSEGUE, "Bíblia: inspetor persegue mas não entra", "chega a %.1f m" % perto)
	await _foto("64_biblia", 0.0, -0.25)
	i.global_position = _arena + Vector3(1.5, 0.2, 0)
	await _espera(1.2)
	_confere(i.global_position.distance_to(_arena) > 4.5, "Bíblia empurra quem está dentro")

	# Kevin
	await _palco("kevin")
	await _poder(0)
	await _espera(0.6)
	var c := jogo.transito.mais_perto(p.global_position, 8.0)
	_confere(c != null and c.tipo == "besouro" and c.global_position.y < 0.6, "Fusca chega do lado", c.global_position.distance_to(p.global_position) if c else "não veio")
	await _foto("65_fusca", 0.3, -0.2)
	_por(_arena + Vector3(12, 0, 0))
	po._recarga.clear()
	await _poder(0)
	await _espera(0.3)
	var fuscas := get_tree().get_nodes_in_group("carros").filter(func(x): return x.tipo == "besouro" and x.global_position.distance_to(_arena) < 40.0)
	_confere(fuscas.size() == 1 and c.global_position.distance_to(p.global_position) < 9.0, "é sempre o mesmo Fusca", fuscas.size())
	po._recarga.clear()
	var outro := Personagem.new()
	outro.id = "enzo"
	jogo.add_child(outro)
	outro.entrar(c)
	_confere(not await _poder(0), "Fusca ocupado não sai do lugar")
	outro.sair()
	outro.queue_free()
	po._recarga.clear()
	_confere(await _poder(1) and get_tree().get_nodes_in_group("carros").any(func(x): return x.tipo == "moto" and x.global_position.distance_to(p.global_position) < 9.0), "Moto chega do lado")
	await _palco("kevin")
	jogo.chamar_turma()
	i = _bicho(Vector3(0, 0, -4))
	await _espera(0.3)
	await _poder(2)
	jogo.turma[0].levar_dano(40.0)
	_confere(i._caido and jogo.turma[0].vida == 100.0 and jogo.turma.all(func(x): return x.efeitos.tem("rapido")), "Valhalla protege a turma e derruba")
	await _foto("66_valhalla", 0.4, -0.2)
	jogo.chamar_turma()

	# Dias
	await _palco("dias")
	jogo.chamar_turma()
	await _espera(0.3)
	await _poder(0)
	p.comando.mover = Vector2(1, 0)
	await _espera(2.5)
	var voando := jogo.turma.filter(func(x): return is_instance_valid(x.levado_por))
	_confere(p.global_position.y > 3.5 and voando.size() == 1 and voando[0].global_position.y > 2.8 and p.global_position.distance_to(_arena) > 10.0, "Asas voam e levam um amigo", "%.1f m de altura" % p.global_position.y)
	i = _bicho(Vector3(0, 0, -5))
	i.global_position = Vector3(p.global_position.x, 0.2, p.global_position.z - 3.0)
	i.look_at(Vector3(p.global_position.x, 0.2, p.global_position.z))
	_confere(not i.ve(p), "inspetor não persegue quem voa")
	i.free()
	await _foto("67_asas", 0.4, 0.1)
	p.comando.mover = Vector2.ZERO
	await _espera(6.0)
	_confere(p.is_on_floor() and jogo.turma.all(func(x): return x.levado_por == null and x.global_position.y < 1.5), "Asas acabam e todos pousam", p.global_position)
	jogo.chamar_turma()
	await _palco("dias")
	_confere(not await _poder(1) and po.falta(p, 1) <= 1.0, "Liga da Justiça sem inspetor não gasta a recarga")
	await _espera(1.1)
	i = _bicho(Vector3(0, 0, -5))
	var outro_i := _bicho(Vector3(0, 0, -9))
	await _poder(1)
	de = i.global_position
	await _espera(1.5)
	_confere(i.efeitos.tem("preso") and i.global_position.distance_to(de) < 0.3 and not outro_i.efeitos.tem("preso"), "Liga da Justiça prende só o mais perto")
	outro_i.free()
	await _foto("68_liga", 0.2, -0.15)

	# Negueba
	await _palco("negueba")
	i = _bicho(Vector3(0, 0, -5))
	g = _pedestre(Vector3(3, 0, 0))
	await _poder(0)
	await _espera(2.0)
	_confere(i._anim.dancando and g.anim.dancando and p._anim.dancando and p.vida == 100.0, "Rebolar faz todo mundo dançar")
	await _foto("69_rebolar", 0.5, -0.15)
	p.comando.mover = Vector2(1, 0)
	await _espera(0.5)
	_confere(not p._anim.dancando and i._anim.dancando, "Negueba para de dançar quando anda")
	await _palco("negueba")
	c = jogo.transito.criar("hatch", _arena + Vector3(0, 0.2, -8.5), 0.0)
	i = _bicho(Vector3(1.5, 0, -6.5))
	i.efeitos.por("cego", 9.0)
	await _espera(0.3)
	var carro_de := c.global_position
	await _poder(1)
	await _espera(1.0)
	_confere(p.global_position.distance_to(_arena) > 3.0 and i._caido and c.global_position.distance_to(carro_de) > 0.5, "Bundada avança, derruba e empurra o carro", "andou %.1f m, carro %.1f m" % [p.global_position.distance_to(_arena), c.global_position.distance_to(carro_de)])
	await _palco("negueba")
	i = _bicho(Vector3(0, 0, -6))
	for k in 3:
		_pedestre(Vector3(3, 0, k - 1.0))
	var grana := Partida.dinheiro
	await _poder(2)
	await _espera(2.0)
	_confere(Partida.dinheiro == grana + 45 and i.global_position.distance_to(p.global_position) > 9.0, "Inveja: a rua paga e o inspetor foge", "R$ %d" % (Partida.dinheiro - grana))

	# Mauro
	await _palco("mauro")
	i = _bicho(Vector3(0, 0, -4))
	g = _pedestre(Vector3(3, 0, 0))
	await _espera(0.3)  # pisa no chão antes de medir
	await _poder(0)
	de = i.global_position
	var de_g: Vector3 = g.no.global_position
	await _espera(2.0)
	_confere(i.global_position.distance_to(de) < 0.1 and g.no.global_position.distance_to(de_g) < 0.1 and p.vida == 100.0, "Iogurte congela inspetor e pedestre", "andaram %.2f e %.2f m, vida %.0f" % [i.global_position.distance_to(de), g.no.global_position.distance_to(de_g), p.vida])
	await _foto("70_iogurte", 0.5, -0.15)
	await _espera(10.3)
	_confere(not i.perdido() and g.feitico == "" and i._visual.get_children().all(func(x): return x.is_queued_for_deletion() or not x.has_meta("enfeite")), "gelo derrete")
	await _palco("mauro")
	i = _bicho(Vector3(0, 0, -4))
	outro_i = _bicho(Vector3(8, 0, -4))
	outro_i.efeitos.por("cego", 30.0)
	outro_i.rota.clear()
	await _poder(1)
	de = p.global_position
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(1, 0)
	p.comando.correr = true
	await _espera(1.6)
	_confere(p.controla == i and p.global_position.distance_to(de) < 0.2 and i.global_position.distance_to(_arena + Vector3(0, 0, -4)) > 4.0 and outro_i._caido, "Controle dirige o inspetor e derruba outro", "andou %.1f m" % i.global_position.distance_to(_arena + Vector3(0, 0, -4)))
	await _foto("71_controle", 0.3, -0.15)
	p.comando.mover = Vector2.ZERO
	await _usa()
	_confere(p.controla == null and not i.efeitos.tem("controlado"), "E larga o controle")
	await _palco("mauro")
	await _poder(2)
	p.comando.mover = Vector2(1, 0)
	await _espera(1.8)
	v = Vector2(p.velocity.x, p.velocity.z).length()
	_confere(v > 9.0 and p.folego == 100.0, "Prancha surfa no asfalto", "%.1f m/s" % v)
	await _foto("72_prancha", 0.5, -0.15)

	# Souza
	await _palco("souza")
	i = _bicho(Vector3(0, 0, -5))
	await _poder(0)
	await _espera(2.0)
	_confere(po.loucura > 0.9 and i.global_position.distance_to(p.global_position) > 9.0, "Loucura alucina a cidade e perde o inspetor")
	await _foto("73_loucura", 0.5, -0.1)
	await _espera(6.6)
	_confere(po.loucura < 0.05, "Loucura passa", po.loucura)
	await _palco("souza")
	i = _bicho(Vector3(0, 0, -5))
	g = _pedestre(Vector3(3, 0, 0))
	await _poder(1)
	await _espera(2.5)
	_confere(g.medo > 4.0 and i.global_position.distance_to(p.global_position) > 9.0, "Espantar põe todo mundo para correr")
	await _palco("souza")
	i = _bicho(Vector3(0, 0, -9))
	p.vida = 40.0
	await _poder(2)
	_confere(p.vida == 75.0, "Aura de fome suga energia", p.vida)
	de = i.global_position
	await _espera(1.0)
	_confere(i.global_position.distance_to(de) < 2.4 and i.global_position.distance_to(de) > 0.8, "inspetor com fome anda devagar", "%.1f m em 1 s" % i.global_position.distance_to(de))
	_confere(feitos.size() == 29, "o robô usou os 29 poderes", feitos.size())

	# regras gerais
	await _palco("enzo")
	await _poder(0)
	var resta := po.falta(p, 0)
	p.comando.poder = 0
	await _espera(1.0)
	_confere(resta > 13.0 and absf(resta - 1.0 - po.falta(p, 0)) < 0.1, "recarga conta e segura o poder", "%.1f s" % po.falta(p, 0))
	jogo.trocar("jojo")
	jogo.trocar("enzo")
	_confere(po.falta(p, 0) > 10.0 and not p.efeitos.tem("folego"), "trocar de personagem não zera a recarga")
	await _palco("jojo")
	jogo.local.set_physics_process(true)
	var teclas := 0
	for t in [KEY_Q, KEY_R, KEY_V]:
		for liga in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = t
			e.pressed = liga
			Input.parse_input_event(e)
			await _espera(0.1)
		teclas += int(po.falta(p, teclas) > 5.0)
	jogo.local.set_physics_process(false)
	_confere(teclas == 3, "Q, R e V chegam pelo Comando", teclas)
	await _espera(0.1)
	await _foto("74_poderes_na_tela", 0.4, -0.15)
	await _palco("kevin")
	c = jogo.transito.criar("hatch", _arena + Vector3(2.5, 0.2, 0), 0.0)
	p.entrar(c)
	_confere(not await _poder(2), "no carro não usa poder")
	p.sair()
	await _palco("dias")
	await _poder(0)
	await _espera(0.5)
	Partida.abrir_cena("capacete_inicio" if Partida.cenas.has("capacete_inicio") else Partida.cenas.keys()[0])
	await _espera(0.2)
	_confere(not p.efeitos.tem("voando") and po._agora.is_empty() and not jogo.tela._poderes.visible, "cutscene encerra os poderes")
	while Partida.cena != "":
		p.comando.pular = true
		await _espera(0.1)
	await _palco("danilo")
	# dois ao mesmo tempo: nada disso pode ser só do primeiro jogador
	outro = Personagem.new()
	outro.id = "souza"
	jogo.add_child(outro)
	outro.global_position = _arena + Vector3(4, 0.2, 0)
	i = _bicho(Vector3(0, 0, -6))
	outro.comando.poder = 1
	await _espera(0.1)
	_confere(po.falta(outro, 1) > 5.0 and po.falta(p, 1) == 0.0 and i.efeitos.tem("fugindo"), "outro personagem também usa poder", "recargas %.1f e %.1f" % [po.falta(outro, 1), po.falta(p, 1)])
	outro.queue_free()
	await _palco("danilo")

# ---------- as nove missões ----------

func _fatia() -> Array:
	## "2de3" faz só a segunda terça parte; sem isso, faz tudo.
	for a in OS.get_cmdline_user_args():
		if a.length() == 4 and a.substr(1, 2) == "de":
			return [int(a[0]), int(a[3])]
	return [1, 1]

func _missoes() -> void:
	var fatia := _fatia()
	if fatia[0] == 1:
		_mapa_das_missoes()
	var provas := [_m_procedimento, _m_liga, _m_roda, _m_plantao, _m_forca, _m_conquista, _m_sistema, _m_bom_dia, _m_role]
	for k in provas.size():
		if k % fatia[1] == fatia[0] - 1:
			await provas[k].call()

func _mapa_das_missoes() -> void:
	## Contas que não precisam jogar: começos separados e tempo que dá para cumprir a pé.
	var pt := jogo.cidade.pontos
	var ids := Partida.missoes.keys()
	var juntas := []
	for a in ids.size():
		for b in a:
			if pt[Partida.missoes[ids[a]].inicio].distance_to(pt[Partida.missoes[ids[b]].inicio]) < 9.0:
				juntas.append([ids[a], ids[b]])
	_confere(juntas.is_empty(), "cada missão começa num lugar só dela", juntas)
	_confere(Passos.seta_de(Vector2(0, 1)) == 1 and Passos.seta_de(Vector2(-1, 0)) == 2 and Passos.seta_de(Vector2(0, -1)) == 3 and Passos.seta_de(Vector2(1, 0)) == 4 and Passos.seta_de(Vector2.ZERO) == 0, "as quatro setas da dança")

func _comeca(id: String, hora := 15.0) -> void:
	## Vai até o começo, aperta E e pula a cena.
	if Partida.missao != "":
		Partida.terminar(false)
	var p := jogo.jogador
	if p.carro:
		p.sair()
	p.vestir("danilo")
	p.comando = Comando.new()
	p.vida = 100.0
	Partida.procurado = 0.0
	jogo.ceu.hora = hora
	var o: Vector3 = jogo.cidade.pontos[Partida.missoes[id].inicio]
	_limpar_rua(o, 25.0)
	_por(o)
	await _espera(0.4)
	_confere(jogo.missao_aqui() == id, "o convite de %s aparece" % id, jogo.dica())
	await _usa()
	_confere(Partida.missao == id, "%s começa" % id)
	await _pula_cena(id + "_inicio")

func _acaba(id: String, antes: int) -> void:
	_confere(id in Partida.feitas and Partida.missao == "" and Partida.dinheiro == antes + int(Partida.missoes[id].recompensa), "cumpre %s e recebe" % id, Partida.dinheiro)
	await _pula_cena(id + "_fim")
	_confere(jogo.passos._pecas.is_empty() and jogo.passos._gente.is_empty() and jogo.passos._bichos.is_empty() and jogo.passos.passageiro == null, "%s não deixa nada na rua" % id)

func _livre_em(q: Vector3) -> bool:
	## Cabe uma pessoa em pé ali.
	var f := PhysicsShapeQueryParameters3D.new()
	f.shape = SphereShape3D.new()
	f.shape.radius = 0.3
	f.collision_mask = 1 | 16
	f.transform.origin = q + Vector3(0, 0.9, 0)
	return jogo.get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty()

func _recolhe(id: String) -> void:
	## Confere cada item e passa por todos, do mais perto para o mais longe.
	var total: int = Partida.passo_atual().quantos
	_confere(Partida.itens.size() == total and jogo.passos._pecas.size() == total, "%s põe os itens na rua" % id, total)
	var ruins := Partida.itens.filter(func(q): return not _livre_em(q))
	_confere(ruins.is_empty(), "dá para chegar em cada item de %s" % id, ruins)
	var tempo := Partida.tempo
	var onde := jogo.jogador.global_position
	var anda := 0.0
	var k := 0
	while not Partida.itens.is_empty() and Partida.passo_atual().get("tipo", "") == "coletar" and k < 40:
		k += 1
		var i := 0
		for n in Partida.itens.size():
			if Partida.itens[n].distance_to(onde) < Partida.itens[i].distance_to(onde):
				i = n
		var q: Vector3 = Partida.itens[i]
		anda += absf(q.x - onde.x) + absf(q.z - onde.z)
		onde = q
		if fotos and k <= (8 if id == "conquista" else 2):
			_por(q + Vector3(0, 0, 3.0))
			jogo.jogador.rotation.y = 0.0
			await _espera(0.1)
			await _foto("m_%s_%d" % [id, k], 0.25, -0.2)
		_por(q)
		await _espera(0.15)
	if tempo > 0.0:
		var precisa := anda / 3.7  # a média de quem corre até cansar e anda até recuperar; de carro sobra
		_confere(precisa < tempo, "o tempo de %s dá a pé" % id, "%.0f m, %.0f s de %.0f" % [anda, precisa, tempo])

func _chega(ponto: String) -> void:
	_por(jogo.cidade.pontos[ponto])
	await _espera(0.2)

func _m_procedimento() -> void:
	var d := Partida.dinheiro
	await _comeca("procedimento")
	var p := jogo.jogador
	await _chega("beco")
	_confere(Partida.passo == 1 and Partida.tempo > 100.0, "o relógio não recomeça a cada passo", Partida.tempo)
	p.comando.olhar = 0.0
	await _chega("cruzamento")
	_confere(Partida.passo == 1 and "dois lados" in jogo.tela.objetivo(), "sem olhar, o passo 2 não vale")
	for g in [0.4, 0.8, 0.4, 0.0, -0.4, -0.8]:
		p.comando.olhar = g
		await _espera(0.05)
	_confere(Partida.passo == 2, "olhar para os dois lados vale")
	await _chega("calcada_campo")
	_confere(Partida.passo == 2, "de pé, o passo 3 não vale")
	p.comando.agachar = true
	await _espera(0.2)
	await _foto("m_procedimento", 0.6, -0.1)
	p.comando.agachar = false
	_confere(Partida.passo == 3, "agachado vale")
	await _chega("esquina")
	await _acaba("procedimento", d)
	# de novo, até o tempo acabar
	await _comeca("procedimento")
	Partida.tempo = 0.2
	await _espera(0.5)
	_confere(Partida.missao == "" and Partida.cena == "", "sem tempo, a missão falha")

func _m_liga() -> void:
	var d := Partida.dinheiro
	await _comeca("liga")
	var antes := Partida.itens[0]
	await _espera(1.0)
	_confere(antes.distance_to(Partida.itens[0]) > 0.3, "pernilongo voa em volta")
	await _recolhe("liga")
	await _chega("mata")
	await _acaba("liga", d)

func _danca(certas: int) -> int:
	## Aperta certo nas primeiras e deixa as outras passarem.
	var p := jogo.jogador
	var t := 0.0
	var fez := 0
	while Partida.passo_atual().get("tipo", "") == "dancar" and t < 60.0:
		fez = maxi(fez, Partida.danca.acertos)
		p.comando.mover = Vector2.ZERO
		if fotos and Partida.danca.n == 4 and Partida.danca.seta != 0 and Partida.danca.t < 1.5 and Partida.danca.t > 1.4:
			var d := Partida.danca.duplicate()
			d.t = 1.4
			Partida.danca.t = 60.0  # a foto leva tempo; a seta espera por ela
			Partida.danca.dura = 80.0
			await _foto("m_roda", 0.3, -0.2)
			Partida.danca.merge(d, true)
		if Partida.danca.seta != 0 and Partida.danca.n < certas and Partida.danca.t < Partida.danca.dura - 0.25:
			p.comando.mover = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][Partida.danca.seta - 1]
		await _espera(1.0 / 60.0)
		t += 1.0 / 60.0
	p.comando.mover = Vector2.ZERO
	return fez

func _m_roda() -> void:
	var d := Partida.dinheiro
	await _comeca("roda_de_break")
	var o := jogo.jogador.global_position
	_confere(jogo.passos._gente.size() == 9, "a roda se forma")
	var fez := await _danca(9)
	_confere(fez == 9, "cada direção certa conta uma vez", fez)
	_confere(Partida.missao == "" and not "roda_de_break" in Partida.feitas, "nove no ritmo não bastam")
	await _comeca("roda_de_break")
	fez = await _danca(14)
	_confere(fez >= 13, "dá para acertar todas", fez)  # a última já fecha o passo
	_confere(jogo.jogador.global_position.distance_to(o) < 1.0, "dançando ninguém sai do lugar")
	await _acaba("roda_de_break", d)

func _m_plantao() -> void:
	var d := Partida.dinheiro
	var pt := jogo.cidade.pontos
	await _comeca("plantao")
	var p := jogo.jogador
	var c := jogo.transito.criar("besouro", pt["pronto_socorro"] + Vector3(0, 0, 5.4), PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.2)
	await _usa()
	_confere(p.carro == c and Partida.passo == 1, "com carro, começa a busca", Partida.passo)
	for k in 3:
		var a: Vector3 = pt["paciente_%d" % (k + 1)]
		_limpar_rua(a, 25.0)
		var lado := Vector3(0, 0, 4.4) if k < 2 else Vector3(-4.4, 0, 0)
		var quem := jogo.passos.passageiro
		_confere(quem != null and _livre_em(a), "o paciente %d espera na calçada" % (k + 1))
		c.global_position = a + lado + Vector3(0, 0.2, 0)
		c.rotation.y = PI / 2 if k < 2 else 0.0
		c.velocity = Vector3.ZERO
		c.reset_physics_interpolation()
		if k == 0:
			await _foto("m_plantao", 0.5, -0.2)
		await _espera(0.6)
		_confere(quem.carro == c and Partida.passo_atual().tipo == "chegar", "o paciente %d entra no carro" % (k + 1))
		if k == 0:  # a pé, sem o paciente, não vale
			await _usa()
			await _espera(0.3)
			await _chega("pronto_socorro")
			_confere(Partida.passo == 2 and "ficou no carro" in jogo.tela.objetivo(), "sem o paciente, o hospital não conta")
			_por(c.global_position + Vector3(0, 0, -1.8))
			await _espera(0.2)
			await _usa()
			_confere(p.carro == c, "volta para o carro")
		_limpar_rua(pt["pronto_socorro"], 25.0)
		c.global_position = pt["pronto_socorro"] + Vector3(0, 0.2, 4.6)
		c.velocity = Vector3.ZERO
		c.reset_physics_interpolation()
		await _espera(0.4)
	await _acaba("plantao", d)
	if p.carro:
		p.sair()

func _m_forca() -> void:
	var d := Partida.dinheiro
	await _comeca("forca_maior", 23.0)
	var p := jogo.jogador
	_por(p.global_position + Vector3(8, 0, 0))  # longe do Alizum, senão a volta já conta
	var metodo := 0
	var t := 0.0
	while Partida.missao == "forca_maior" and Partida.passo == 0 and t < 60.0:
		p.vida = 100.0
		await _espera(0.1)
		t += 0.1
		var de_pe := jogo.passos.alvos().filter(func(i): return i.na_rua and not i.fora())
		if de_pe.is_empty() or Partida.conta != metodo:
			metodo = maxi(metodo, Partida.conta)
			continue
		var i: Inspetor = de_pe[0]
		if metodo == 0:
			_confere(jogo.tela.marcas().any(func(m): return m[0].distance_to(i.global_position) < 0.1), "radar mostra quem derrubar")
		if metodo == 0:
			await _foto("m_forca", atan2(p.global_position.x - i.global_position.x, p.global_position.z - i.global_position.z), -0.1)
			i.derrubar(4.0, Vector3(3, 0, 0))
		elif metodo == 1:  # atropela
			var v := Vector3(9, 0, 0)
			_limpar_rua(i.global_position, 12.0)
			var c := jogo.transito.criar("besouro", i.global_position + Vector3(-5, 0.2, 0), -PI / 2)
			jogo.transito.largar(c)
			for n in 60:
				c.velocity = v
				c.velocidade = 9.0
				await _espera(1.0 / 60.0)
				if i.fora():
					break
			_confere(i.fora(), "carro derruba inspetor")
			c.queue_free()
		else:
			i.efeitos.por("banido", 5.0)
		await _espera(0.2)
		metodo += 1
		_confere(Partida.conta == metodo or Partida.passo == 1, "inspetor %d conta uma vez só" % metodo, Partida.conta)
	_confere(Partida.passo == 1, "três derrubados bastam", "%.0f s" % t)
	await _chega("cemiterio")
	await _acaba("forca_maior", d)

func _m_conquista() -> void:
	var d := Partida.dinheiro
	await _comeca("conquista")
	_confere("O mais perto: " in jogo.tela.objetivo(), "o texto diz o bairro do cartucho", jogo.tela.objetivo())
	await _recolhe("conquista")
	await _chega("fliperama")
	await _acaba("conquista", d)

func _m_sistema() -> void:
	var d := Partida.dinheiro
	await _comeca("sistema")
	await _recolhe("sistema")
	await _chega("lan")
	await _acaba("sistema", d)

func _m_bom_dia() -> void:
	var d := Partida.dinheiro
	await _comeca("bom_dia", 9.0)
	_confere(jogo.passos._gente.size() == 5, "cinco pessoas esperam o buquê")
	await _recolhe("bom_dia")
	await _chega("adega")
	await _acaba("bom_dia", d)

func _m_role() -> void:
	var d := Partida.dinheiro
	var pt := jogo.cidade.pontos
	await _comeca("role")
	var p := jogo.jogador
	await _chega("fliperama_rua")
	_confere(Partida.passo == 0 and "quatro" in jogo.tela.objetivo(), "sozinho, o rolê não anda")
	_por(pt["dormitorio"])
	jogo.chamar_turma()
	_limpar_rua(pt["dormitorio"], 25.0)
	var c := jogo.transito.criar("besouro", pt["dormitorio"] + Vector3(0, 0, 5.4), PI / 2)
	_por(c.global_position + Vector3(0, 0, -1.8))
	await _espera(0.3)
	await _usa()
	await _espera(0.5)
	_confere(p.carro == c and c.passageiros.size() >= 3, "a turma enche o carro", c.passageiros.size())
	for ponto in ["fliperama_rua", "lago_rua", "portao_colegio"]:
		_limpar_rua(pt[ponto], 25.0)
		c.global_position = pt[ponto] + Vector3(0, 0.2, 4.2)
		c.velocity = Vector3.ZERO
		c.reset_physics_interpolation()
		await _espera(0.3)
		if ponto == "lago_rua":
			_confere(jogo.tela._clarao > 0.0 and Partida.passo == 2, "a foto no lago dá um clarão")
	await _acaba("role", d)
	if p.carro:
		p.sair()
