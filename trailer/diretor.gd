extends Node
## Diretor do trailer: abre o jogo de verdade, arruma uma cena e move a câmera sempre do mesmo jeito.
## Fotos:  xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 res://trailer/diretor.tscn -- fotos turma jetpack
## Filme:  o mesmo, sem "fotos" e com "saida=<pasta>": um JPG por quadro, em <pasta>/<plano>/. Veja trailer/LEIA.md.
## Cada plano é uma função _p_<nome>() aqui embaixo.

const SAIDA := "res://testes/fotos/trailer_%s.png"   ## pasta fora do Git

var jogo: Jogo
var cam := Camera3D.new()
var fotos := false
var pasta := ""          ## onde saem os quadros do filme
var jogando := false     ## câmera e HUD de quem joga, no lugar da câmera do diretor
var _semente := 67

func _ready() -> void:
	var pede := Array(OS.get_cmdline_user_args())
	fotos = "fotos" in pede
	pede.erase("fotos")
	for a in pede.duplicate():
		if a.begins_with("saida="):
			pasta = a.trim_prefix("saida=")
			pede.erase(a)
	if not fotos and pasta == "":
		printerr("TRAILER: diga fotos ou saida=<pasta>")
		get_tree().quit(1)
		return
	Partida.salvar = false
	Jogo.mundo_novo = true
	jogo = (load("res://cenas/jogo.tscn") as PackedScene).instantiate()
	add_child(jogo)
	jogo.local.set_physics_process(false)
	jogo.local.set_process(false)
	jogo.local.set_process_unhandled_input(false)
	cam.near = 0.08
	cam.far = 900.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	if not fotos:  # sem placa de vídeo: o que mais pesa e menos se vê num vídeo em movimento
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED if OS.get_environment("SEM_MSAA") == "1" else Viewport.MSAA_2X
		if OS.get_environment("SOMBRA") == "1":
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		if OS.get_environment("SEM_FILME") == "1":
			jogo.tela.get_child(0).visible = false
	RenderingServer.render_loop_enabled = false  # a arrumação não precisa ser desenhada
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	for nome in pede:
		if not has_method("_p_" + nome):
			printerr("TRAILER: não existe o plano ", nome)
			get_tree().quit(1)
			return
		seed(_semente)
		await call("_p_" + nome)
		_desmontar()
		await _espera(0.2)
	get_tree().quit()

func _process(_dt: float) -> void:
	# sem HUD e sem marcas de missão; o filme da tela (cor da noite e do medo) fica
	var t := jogo.tela
	t._hud.visible = jogando
	t._fala_t = 0.0
	t._grande_t = 0.0
	t._versao_t = 0.0
	t._bairro_t = 0.0
	for c in jogo.radio.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	for m in jogo._marcas.values():
		m.visible = false
	if jogando:
		jogo.local.camera.make_current()
	else:
		cam.make_current()

func _jogar(sim: bool, giro := 0.0, incl := -0.12) -> void:
	## Liga a câmera e o HUD de quem joga. O teclado continua desligado: quem manda é o plano.
	jogando = sim
	jogo.local.set_process(sim)
	jogo.local._pe = Vector3.INF
	jogo.local.virar_para(giro, incl)

func _seguir_carro(c: Carro) -> void:
	## A câmera de quem dirige acompanha o bico, como em jogador_local.gd.
	var l := jogo.local
	l._vira += (angle_difference(l._giro, c.rotation.y - c.deriva() * 0.6) * 16.0 - l._vira * 8.0) / 30.0
	l._giro += l._vira / 30.0
	l._incl = -0.17

# ---------- ferramentas ----------

var _elenco: Array[Node] = []

func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame

func _levar(p: Vector3, hora: float) -> void:
	## Leva o jogador (e a cidade em volta dele) para um lugar e uma hora.
	jogo.ceu.hora = hora
	jogo.ceu.terror = 1.0 if jogo.ceu.madrugada() else 0.0
	var j := jogo.jogador
	if j.carro:
		j.sair()
	jogo.cidade.pedacos.garantir(p, 120.0)
	j.comando = Comando.new()
	j.vida = 100.0
	j.velocity = Vector3.ZERO
	j.global_position = p + Vector3(0, 0.2, 0)
	j.reset_physics_interpolation()
	cam.global_position = p + Vector3(0, 3, 6)
	await _espera(0.3)

func _ator(id: String, p: Vector3, giro: float) -> Personagem:
	## Um personagem de verdade, que obedece ao Comando que o plano escrever.
	var a := Personagem.new()
	a.id = id
	jogo.add_child(a)
	a.lanterna.visible = false
	a.global_position = _chao(p) + Vector3(0, 0.05, 0)
	a.rotation.y = giro
	a.comando.olhar = giro
	a.reset_physics_interpolation()
	_elenco.append(a)
	return a

func _chao(p: Vector3) -> Vector3:
	var h := jogo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.5, 0), p - Vector3(0, 6, 0), 1))
	return h.position if h else p

func _limpar_carros(p: Vector3, d: float) -> void:
	for o: Carro in get_tree().get_nodes_in_group("carros"):
		if o.global_position.distance_to(p) < d and not o.motorista is Personagem and not o is Aeronave:
			jogo.transito.largar(o)
			o.free()

func _desmontar() -> void:
	_jogar(false)
	Partida.procurado = 0.0
	jogo.poderes.encerrar_tudo()
	jogo.jogador.largar_mochila()
	for a in _elenco:
		if is_instance_valid(a):
			a.queue_free()
	_elenco.clear()

func _olhar(de: Vector3, para: Vector3, fov := 45.0) -> void:
	cam.global_position = de
	cam.look_at(para)
	cam.fov = fov

func _rodar(nome: String, dura: float, camera: Callable, em := [0.5]) -> void:
	## Filma: camera(k, t) põe a câmera a cada quadro, com k de 0 a 1. Nas fotos, salva nos instantes de "em".
	print("TRAILER: ", nome)
	var t := 0.0
	var n := 0
	var fila := em.duplicate()
	if not fotos:
		DirAccess.make_dir_recursive_absolute(pasta + "/" + nome)
	while t < dura - 0.001:
		camera.call(clampf(t / dura, 0.0, 1.0), t)
		if not fotos:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [pasta, nome, n], 0.95)
			n += 1
		elif not fila.is_empty() and t >= float(fila[0]) * dura:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SAIDA % ("%s_%d" % [nome, int(fila.pop_front() * 100)]))
			RenderingServer.render_loop_enabled = false
		await get_tree().process_frame
		t += 1.0 / 30.0
	RenderingServer.render_loop_enabled = false

static func _suave(a: Vector3, b: Vector3, k: float) -> Vector3:
	return a.lerp(b, smoothstep(0.0, 1.0, k))

# ---------- planos de dia ----------

func _p_turma() -> void:
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o, 16.6)
	_limpar_carros(o, 30.0)
	jogo.jogador.visible = false
	jogo.jogador.global_position = o + Vector3(0, 0.2, -14)
	var id := Jogo.TURMA
	for k in id.size():
		var a := _ator(id[k], o + Vector3((k - 4.5) * 0.95, 0, 0.5 * absf(k - 4.5) - 1.0), PI)
		a.comando.mover = Vector2(0, 1)
	await _rodar("turma", 5.0, func(k, _t):
		var meio := Vector3.ZERO
		for a in _elenco:
			meio += a.global_position / _elenco.size()
		_olhar(meio + Vector3(lerpf(-2.5, 1.5, k), 1.0, 7.5), meio + Vector3(0, 1.0, 0), 50.0), [0.1, 0.5])
	jogo.jogador.visible = true

func _p_passinho() -> void:
	var o: Vector3 = jogo.cidade.pontos["roda"]
	await _levar(o, 15.0)
	_limpar_carros(o, 25.0)
	jogo.jogador.vestir("negueba")
	jogo.jogador.rotation.y = PI
	await _espera(2.0)
	jogo.poderes.usar(jogo.jogador, 0)
	for k in 5:
		var a: float = lerpf(-1.1, 1.1, k / 4.0)
		var x := _ator(["enzo", "kevin", "jojo", "dias", "mauro"][k], o + Vector3(sin(a) * 3.2, 0, -cos(a) * 3.2), PI + a)
		x.efeitos.por("dancando", 9.0)
	await _rodar("passinho", 5.0, func(k, _t): _olhar(_suave(o + Vector3(-1.6, 0.9, 4.2), o + Vector3(1.4, 1.3, 3.6), k), o + Vector3(0, 0.95, 0), 48.0), [0.2, 0.6])

func _p_break() -> void:
	var o: Vector3 = jogo.cidade.pontos["roda"]
	await _levar(o, 14.0)
	jogo.jogador.vestir("davi")
	await _espera(1.5)
	jogo.poderes.usar(jogo.jogador, 0)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		_ator(["enzo", "kevin", "jojo", "danilo", "mauro", "souza"][k], o + Vector3(sin(a), 0, cos(a)) * 5.4, a)
	await _espera(0.5)
	jogo.poderes.usar(jogo.jogador, 1)
	await _rodar("break", 3.5, func(k, _t): _olhar(o + Vector3(sin(k * 1.2 - 0.3) * 4.2, 1.2, cos(k * 1.2 - 0.3) * 4.2), o + Vector3(0, 0.8, 0), 55.0), [0.3, 0.6])

func _p_salto() -> void:
	## O fusca pega uma rampa da cidade.
	var s: Dictionary = jogo.saltos.lista[0]
	var de: Vector3 = s.no.global_position
	var r: Array = JSON.parse_string(FileAccess.get_file_as_string("res://dados/saltos.json")).saltos[0].rumo
	var rumo := Vector3(r[0], 0, r[1]).normalized()
	await _levar(de - rumo * 60.0, 16.8)
	_limpar_carros(de, 120.0)
	var c := jogo.transito.criar("fusca" if Carro.tipos.has("fusca") else "hatch", _chao(de - rumo * 60.0) + Vector3(0, 0.2, 0), atan2(-rumo.x, -rumo.z))
	jogo.jogador.vestir("kevin")
	await _espera(0.5)
	jogo.jogador.entrar(c)
	c.velocidade = 24.0
	jogo.jogador.comando.mover = Vector2(0, 1)
	var lado := rumo.cross(Vector3.UP)
	var olho := _chao(de + rumo * 24.0 + lado * 7.0) + Vector3(0, 1.1, 0)
	await _rodar("salto", 4.5, func(_k, _t): _olhar(olho, c.global_position + Vector3(0, 0.8, 0), 52.0), [0.45, 0.55, 0.65])

func _p_jocar() -> void:
	## O Jocar na avenida ao anoitecer, soltando um band-aid gigante. Só para a abertura do jogo.
	var r := jogo.cidade.ruas
	var x := r.perto(jogo.cidade.pontos["praca"])
	var s := [x.trecho, 1]
	var em := r.ponto(s, r.trechos[x.trecho].comp * 0.5, 2.0)
	var v := r.direcao(s, r.trechos[x.trecho].comp * 0.5)
	await _levar(em, 18.6)
	_limpar_carros(em, 60.0)
	var c := jogo.transito.criar("jocar", _chao(em) + Vector3(0, 0.2, 0), atan2(-v.x, -v.z))
	jogo.jogador.vestir("jojo")
	await _espera(0.6)
	jogo.jogador.entrar(c)
	c.acender(true)
	c.jocar._brilho.visible = true
	jogo.jogador.comando.alvo = em + v * 30.0 + Vector3(0, 2.0, 0)
	await _espera(0.5)
	var lado := v.cross(Vector3.UP)
	c.jocar.espinhos = 1.0
	c.jocar._atirar((v + Vector3(0, 0.05, 0) - lado * 0.10).normalized())
	await _espera(0.07)
	await _rodar("jocar", 0.3, func(_k, _t): _olhar(em + v * 5.4 - lado * 3.0 + Vector3(0, 0.75, 0), em + v * 0.9 + Vector3(0, 1.15, 0), 52.0), [0.0])

func _p_jetpack() -> void:
	var o: Vector3 = jogo.voo.mochila.global_position
	await _levar(o, 16.9)
	var j := jogo.jogador
	j.vestir("danilo")
	await _espera(0.5)
	j.pegar_mochila()
	j.mochila.ligar()
	j.comando.subir = 1.0
	j.comando.olhar = 0.9 + PI * 0.75  # do mar para a cidade
	await _espera(4.0)
	j.comando.subir = 0.1
	j.comando.mover = Vector2(0, 1)
	await _espera(1.0)
	await _rodar("jetpack", 5.0, func(k, _t):
		var f := -j.global_basis.z
		var l := j.global_basis.x
		_olhar(j.global_position - f * lerpf(3.4, 4.6, k) + l * lerpf(2.4, -1.6, k) + Vector3(0, 1.9, 0), j.global_position + f * 6.0 + Vector3(0, -1.0, 0), 60.0), [0.1, 0.5, 0.9])

func _p_aviao() -> void:
	var a: Aeronave
	for x in jogo.voo.aeronaves:
		if x.tipo == "aviao":
			a = x
	await _levar(a.global_position + Vector3(3, 0, 0), 17.0)
	var j := jogo.jogador
	j.vestir("mauro")
	await _espera(0.5)
	j.entrar(a)
	j.comando.subir = 1.0
	while a.altura < 30.0:  # piloto automático: corre, puxa o manche e nivela
		jogo.cidade.pedacos.garantir(a.global_position, 60.0)
		j.comando.mover.y = -1.0 if a.speed_ar() > 25.0 and a.arfa < 0.24 else 0.0
		await _espera(0.1)
	j.comando.mover = Vector2(0.35, 0)
	await _rodar("aviao", 5.0, func(k, _t):
		j.comando.mover.y = clampf((a.arfa - 0.08) * 5.0, -1.0, 1.0)
		j.comando.mover.x = 0.45 if k > 0.35 else 0.0
		var f := -a.global_basis.z
		var l := a.global_basis.x
		_olhar(a.global_position + f * lerpf(9.0, -9.0, k) + l * 9.0 + Vector3(0, 2.0, 0), a.global_position + Vector3(0, 1.2, 0), 55.0), [0.1, 0.5, 0.9])
	j.sair()

func _p_minis() -> void:
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o, 11.0)
	jogo.jogador.vestir("davi")
	await _espera(1.0)
	jogo.poderes.usar(jogo.jogador, 0)
	await _espera(0.6)
	await _rodar("minis", 3.0, func(k, _t): _olhar(o + Vector3(lerpf(-2, 2, k), 0.55, 5.0), o + Vector3(0, 0.7, 0), 50.0), [0.4, 0.8])

# ---------- planos de noite ----------

func _p_palanque() -> void:
	## O palanque sem ninguém, de noite.
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o, 22.1)
	jogo.jogador.visible = false
	var m := o + Vector3(0, 1.1, -13.9)
	await _espera(0.6)
	await _rodar("palanque", 9.0, func(k, _t): _olhar(m + Vector3(lerpf(3.0, 1.0, k), 0.3, lerpf(12.0, 5.0, k)), m + Vector3(0, 1.9, 0), 42.0), [0.1, 0.9])
	jogo.jogador.visible = true

func _p_corredor() -> void:
	var meio: Vector3 = (jogo.cidade.pontos["corredor_a"] as Vector3) * Vector3(0, 1, 1) + Vector3(jogo.cidade.colegio.global_position.x, 0, 0)
	await _levar(meio + Vector3(-9, 0.5, 0), 23.0)
	var i := jogo.inspetor
	var j := jogo.jogador
	j.vestir("danilo")
	j.rotation.y = -PI / 2
	j.comando.olhar = -PI / 2
	j.lanterna.visible = true
	i.acordar()
	i.set_physics_process(false)
	i.global_position = _chao(meio + Vector3(9, 0.5, 0))
	i.rotation.y = PI / 2
	i.reset_physics_interpolation()
	await _espera(0.5)
	await _rodar("corredor", 6.0, func(k, t):
		i._anim.atualizar(get_process_delta_time(), 0.9)
		i.global_position.x = meio.x + 9.0 - t * 0.9
		var p := j.global_position
		_olhar(p + Vector3(lerpf(-2.6, -1.5, k), 1.55, 0.55), p + Vector3(8, 1.3, 0), 48.0), [0.1, 0.6, 0.95])
	i.set_physics_process(true)
	i.dormir()

func _p_inspetor() -> void:
	## Rua vazia, neblina e a cartola parada debaixo do poste.
	var o: Vector3 = jogo.cidade.pontos["portao_colegio"]
	await _levar(o + Vector3(0, 0, 6), 23.5)
	jogo.jogador.visible = false
	var i := Inspetor.new()
	jogo.add_child(i)
	_elenco.append(i)
	i.acordar()
	i.set_physics_process(false)
	i.global_position = _chao(o)
	i.rotation.y = PI
	await _espera(0.5)
	await _rodar("inspetor", 5.0, func(k, _t):
		i._anim.atualizar(get_process_delta_time(), 0.0)
		_olhar(_suave(o + Vector3(0.8, 1.1, 9.0), o + Vector3(0.3, 1.5, 2.3), k), o + Vector3(0, 1.75, 0), 40.0), [0.1, 0.6, 1.0 - 0.03])
	jogo.jogador.visible = true

func _p_loucura() -> void:
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o, 22.6)
	var j := jogo.jogador
	j.vestir("souza")
	j.rotation.y = PI
	await _espera(0.5)
	jogo.poderes.usar(j, 0)
	await _espera(1.5)
	await _rodar("loucura", 4.0, func(k, _t): _olhar(o + Vector3(0, 1.2, lerpf(6.0, 3.0, k)), o + Vector3(0, 1.3, 0), 50.0), [0.3, 0.8])

func _p_praca_vazia() -> void:
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o, 22.05)
	jogo.jogador.visible = false
	for g in get_tree().get_nodes_in_group("pedestres"):
		g.visible = false
	_limpar_carros(o, 90.0)
	await _rodar("praca_vazia", 4.0, func(k, _t): _olhar(o + Vector3(lerpf(-2.5, -1.9, k), 1.0, 7.0), o + Vector3(0, 1.0, 0), 50.0), [0.5])
	jogo.jogador.visible = true

func _p_fuga() -> void:
	## Correndo para a câmera, com as cartolas atrás.
	var n: Array = jogo.cidade.ruas.trechos
	var o: Vector3 = jogo.cidade.pontos["portao_colegio"]
	var e: Dictionary = jogo.cidade.ruas.perto(o)
	var s := [e.trecho, 1]
	var onde: Vector3 = e.em
	await _levar(onde, 23.3)
	_limpar_carros(onde, 90.0)
	var j := jogo.jogador
	j.vestir("danilo")
	j.lanterna.visible = true
	var d: float = e.d
	var r: Vector3 = jogo.cidade.ruas.direcao(s, d)
	if n[e.trecho].comp - d < 40.0:
		r = -r
	j.comando.olhar = atan2(-r.x, -r.z)
	j.comando.mover = Vector2(0, 1)
	j.comando.correr = true
	var lado := r.cross(Vector3.UP)
	var bichos: Array[Inspetor] = []
	for k in 4:
		var i := Inspetor.new()
		jogo.add_child(i)
		_elenco.append(i)
		i.acordar()
		i.set_physics_process(false)
		i.global_position = _chao(onde - r * (3.6 + k * 1.5) + lado * [0.7, -1.3, 1.9, -0.4][k])
		i.rotation.y = atan2(-r.x, -r.z)
		i.reset_physics_interpolation()
		i._anim.perseguindo = true
		bichos.append(i)
	await _rodar("fuga", 4.0, func(k, t):
		j.folego = 100.0
		for i in bichos:
			i._anim.atualizar(1.0 / 30.0, 5.4)
			i.global_position = _chao(i.global_position + r * 5.7 / 30.0)
		var p := j.global_position
		_olhar(p + r * lerpf(3.4, 2.6, k) + lado * lerpf(1.0, 0.2, k) + Vector3(sin(t * 19.0) * 0.03, 1.15 + sin(t * 27.0) * 0.03, 0), p + Vector3(0, 1.25, 0) - r * 2.0, 55.0), [0.2, 0.7])

func _p_souza() -> void:
	## De volta ao dia: um sozinho na praça, de celular na mão.
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o, 15.03)
	_limpar_carros(o, 40.0)
	var j := jogo.jogador
	j.vestir("souza")
	j.rotation.y = PI
	j._anim.parado = "telefone"
	await _espera(0.8)
	await _rodar("souza", 5.0, func(k, _t):
		for g in get_tree().get_nodes_in_group("pedestres"):
			g.visible = false
		_olhar(o + Vector3(0.6, 1.25, lerpf(4.4, 5.6, k)), o + Vector3(0.0, 1.15, 0), 40.0), [0.3])

func _p_galera() -> void:
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o + Vector3(0, 0, -6), 16.9)
	jogo.jogador.visible = false
	for k in 6:
		var a := _ator(["kevin", "negueba", "danilo", "jojo", "enzo", "davi"][k], o + Vector3((k - 2.5) * 0.95, 0, -5.5 - (k % 3) * 1.1), PI)
		a.comando.mover = Vector2(0, 1)
		a.comando.correr = true
	await _espera(0.3)
	await _rodar("galera", 2.8, func(_k, t):
		for a in _elenco:
			a.folego = 100.0
		var z: float = _elenco[1].global_position.z
		_olhar(Vector3(o.x + 0.5, o.y + 0.75, z + 5.2 - t * 0.5), Vector3(o.x, o.y + 1.0, z), 55.0), [0.3, 0.8])
	jogo.jogador.visible = true

# ---------- jogando de verdade: câmera e HUD de quem joga ----------

func _p_perseguicao() -> void:
	## Moto na avenida com duas viaturas atrás.
	var o: Vector3 = jogo.cidade.pontos["fliperama"]
	await _levar(o, 16.4)
	var t := jogo.transito
	var longo := 0
	for k in jogo.cidade.ruas.trechos.size():  # a avenida mais comprida perto daqui
		var x: Dictionary = jogo.cidade.ruas.trechos[k]
		if x.tipo == "avenida" and not x.ponte and x.curva.sample_baked(x.comp / 2).distance_to(o) < 700.0 and x.comp > jogo.cidade.ruas.trechos[longo].comp:
			longo = k
	var s := [longo, 1]
	print("TRAILER: avenida ", jogo.cidade.ruas.trechos[longo].nome, " ", jogo.cidade.ruas.trechos[longo].comp)
	var de := jogo.cidade.ruas.ponto(s, 45.0)
	await _levar(de, 16.4)
	_limpar_carros(de, 60.0)
	var j := jogo.jogador
	j.vestir("kevin")
	var r := jogo.cidade.ruas.direcao(s, 45.0)
	var giro := atan2(-r.x, -r.z)
	var c := t.criar("moto", _chao(de) + Vector3(0, 0.2, 0), giro)
	await _espera(0.3)
	j.entrar(c)
	c.velocidade = 16.0
	Partida.procurado = 3.0
	for k in 2:
		var v := t.criar("viatura", _chao(jogo.cidade.ruas.ponto(s, 36.5 - k * 7.5, k * 2.4 - 1.2)) + Vector3(0, 0.2, 0), giro)
		v.ligado = true
		v.velocidade = 18.0
		t.viaturas.append(v)
	_jogar(true, giro, -0.17)
	await _rodar("perseguicao", 6.0, func(_k, tt):
		var d: float = jogo.cidade.ruas.trechos[longo].curva.get_closest_offset(c.global_position)
		t._mirar(c, jogo.cidade.ruas.ponto(s, d + 16.0, sin(tt * 1.3) * 2.2), 17.5, j.comando)
		Partida.procurado = 3.0
		_seguir_carro(c)
		if tt > 2.4:  # olha para trás, como quem aperta o mouse
			jogo.local._giro = c.rotation.y + lerpf(0.0, 2.6, smoothstep(2.4, 3.2, tt)), [0.1, 0.35, 0.65, 0.95])

func _p_asas() -> void:
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o + Vector3(0, 0, 6), 15.5)
	var j := jogo.jogador
	j.vestir("dias")
	j.comando.olhar = 0.5
	j.rotation.y = 0.5
	_jogar(true, 0.5, -0.1)
	await _espera(0.5)
	jogo.poderes.usar(j, 0)
	j.comando.mover = Vector2(0, 1)
	await _espera(0.5)
	await _rodar("asas", 3.0, func(_k, _t): jogo.local._incl = -0.05, [0.3, 0.8])

func _p_prancha() -> void:
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o + Vector3(-10, 0, 3), 14.5)
	var j := jogo.jogador
	j.vestir("mauro")
	j.comando.olhar = -PI / 2
	j.rotation.y = -PI / 2
	_jogar(true, -PI / 2, -0.14)
	await _espera(0.5)
	jogo.poderes.usar(j, 2)
	j.comando.mover = Vector2(0, 1)
	await _rodar("prancha", 3.0, func(k, _t): j.comando.mover.x = sin(k * 7.0) * 0.5, [0.3, 0.8])

func _p_escola() -> void:
	## De lanterna no corredor do colégio; a cartola passa no fundo.
	var meio := (jogo.cidade.pontos["corredor_a"] as Vector3) * Vector3(0, 1, 1) + Vector3(jogo.cidade.colegio.global_position.x, 0, 0)
	await _levar(meio + Vector3(11, 0.3, 0), 23.4)
	var j := jogo.jogador
	j.vestir("enzo")
	j.comando.olhar = PI / 2
	j.rotation.y = PI / 2
	j.lanterna.visible = true
	var i := jogo.inspetor
	i.acordar()
	i.set_physics_process(false)
	i.global_position = _chao(meio + Vector3(-11, 0.5, 0))
	i.rotation.y = -PI / 2
	i.reset_physics_interpolation()
	_jogar(true, PI / 2, -0.06)
	await _espera(0.5)
	j.comando.mover = Vector2(0, 1)
	await _rodar("escola", 5.0, func(_k, t):
		i._anim.perseguindo = t > 2.0
		i._anim.atualizar(1.0 / 30.0, 0.0 if t < 2.0 else 4.6)
		if t > 2.0:
			j.comando.mover = Vector2(0, -1 if t > 2.5 else 0)
			j.comando.correr = true
			i.global_position.x += 4.6 / 30.0, [0.2, 0.6, 0.95])
	i.set_physics_process(true)
	i.dormir()

# ---------- cinema: rostos de perto, no escuro ----------

func _boneco(id: String, p: Vector3, giro: float, jeito := "parado") -> Dictionary:
	## Figurante, como os das cutscenes: só o modelo e a animação, que o plano comanda.
	var no := Node3D.new()
	jogo.add_child(no)
	_elenco.append(no)
	no.global_position = _chao(p)
	no.rotation.y = giro
	var m: Node3D = (load("res://assets/bonecos/%s.glb" % id) as PackedScene).instantiate()
	m.rotation.y = PI
	if id == "inspetor":
		m.scale = Vector3.ONE * 0.74
	no.add_child(m)
	var a := Animador.new(m)
	a.parado = "zumbi" if id == "inspetor" else jeito
	no.set_physics_process(false)
	return {"no": no, "a": a}

func _mexe(b: Dictionary, vel := 0.0, fala := false) -> void:
	b.a.acao = "fala" if fala else ""
	b.a.acao_k = 0.5
	b.a.atualizar(1.0 / 30.0, vel)

func _luz(p: Vector3, cor: Color, forca: float, alcance := 5.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = forca
	l.omni_range = alcance
	jogo.add_child(l)
	_elenco.append(l)
	l.global_position = p
	return l

func _some_o_jogador() -> void:
	jogo.jogador.visible = false
	jogo.jogador.lanterna.visible = false

const FRIA := Color(0.55, 0.78, 1.0)
const QUENTE := Color(1.0, 0.72, 0.42)

func _rosto(nome: String, id: String, dura: float, de := 0.3, ate := 2.6, jeito := "parado", atras := []) -> void:
	## Um rosto na frente do portão do colégio, à noite, com luz de lado. atras = quem aparece desfocado no fundo.
	var o: Vector3 = jogo.cidade.pontos["portao_colegio"]
	await _levar(o + Vector3(0, 0, 9), 23.0)
	_limpar_carros(o, 60.0)
	_some_o_jogador()
	var x := {"kevin": -1.6, "jojo": 1.4, "enzo": 0.6, "danilo": -0.5, "negueba": 2.2}.get(id, 0.0) as float
	var p := o + Vector3(x, 0, 2.2)
	var b := _boneco(id, p, PI + 0.35 * signf(x + 0.01), jeito)
	var fundo := []
	for k in atras.size():
		fundo.append(_boneco(atras[k], p + Vector3(0.9 - 1.9 * (k % 2), 0, -1.3 - 0.5 * k), PI))
	var q := _chao(p)
	_luz(q + Vector3(1.3, 1.9, 0.9), FRIA, 1.5, 3.5)
	_luz(q + Vector3(-1.2, 1.5, -0.7), QUENTE, 1.2, 2.6)
	await _espera(0.3)
	await _rodar(nome, dura, func(k, t):
		_mexe(b, 0.0, t > de and t < ate)
		for f in fundo:
			_mexe(f)
		_olhar(q + Vector3(0.30 - 0.1 * k, 1.30, 2.25 - 0.25 * k) + _mao(t), q + Vector3(0.12, 1.27, 0), 36.0), [0.4])
	jogo.jogador.visible = true

func _mao(t: float) -> Vector3:
	## Câmera na mão: treme pouco e sem repetir.
	return Vector3(sin(t * 1.9) + sin(t * 3.1) * 0.5, sin(t * 2.3) + sin(t * 4.7) * 0.4, 0) * 0.008

func _p_kevin1() -> void:
	await _rosto("kevin1", "kevin", 3.6, 0.3, 2.9, "parado", ["enzo"])

func _p_jojo1() -> void:
	await _rosto("jojo1", "jojo", 3.0, 0.2, 2.3, "bracos", ["negueba"])

func _p_enzo2() -> void:
	await _rosto("enzo2", "enzo", 2.4, 0.3, 1.5)

func _p_jojo2() -> void:
	await _rosto("jojo2", "jojo", 3.0, 0.2, 2.5, "parado", ["danilo", "kevin"])

func _p_celular() -> void:
	## Um rosto no breu, só com a luz do telefone.
	var o: Vector3 = jogo.cidade.pontos["portao_colegio"]
	await _levar(o + Vector3(0, 0, 9), 23.0)
	_limpar_carros(o, 60.0)
	_some_o_jogador()
	var p := o + Vector3(-4.5, 0, 2.6)
	var b := _boneco("danilo", p, PI)
	b.a.celular = 1.0
	var q := _chao(p)
	var l := _luz(q + Vector3(0.1, 1.05, 0.55), FRIA, 0.0, 1.6)
	await _espera(0.3)
	await _rodar("celular", 6.0, func(k, t):
		b.a.celular = 1.0
		_mexe(b)
		l.light_energy = 0.0 if t < 1.0 else 0.6 + sin(t * 9.0) * 0.03
		_olhar(q + Vector3(0.55 - 0.25 * k, 1.22, 1.9 - 0.45 * k) + _mao(t), q + Vector3(0, 1.22, 0), 38.0), [0.5])
	jogo.jogador.visible = true

func _p_grupo() -> void:
	## Os cinco de costas, e o colégio apagado na frente.
	var o: Vector3 = jogo.cidade.pontos["entrada"]
	await _levar(o + Vector3(0, 0, 16), 23.2)
	_some_o_jogador()
	var g := []
	var id := ["enzo", "kevin", "danilo", "jojo", "negueba"]
	for k in 5:
		g.append(_boneco(id[k], o + Vector3((k - 2) * 0.85, 0, 9.0 + absf(k - 2) * 0.35), 0.0))
	_luz(_chao(o + Vector3(0, 0, 9)) + Vector3(0, 2.6, 2.2), FRIA, 1.3, 6.0)
	await _espera(0.3)
	await _rodar("grupo", 5.0, func(k, t):
		for b in g:
			_mexe(b, 0.9)
			b.no.global_position = _chao(b.no.global_position - Vector3(0, 0, 0.9 / 30.0))
		_olhar(o + Vector3(0.6, 1.0, 14.5 - 2.6 * k) + _mao(t), o + Vector3(0, 2.4, 0), 46.0), [0.2, 0.8])
	jogo.jogador.visible = true

func _meio_do_corredor() -> Vector3:
	return (jogo.cidade.pontos["corredor_a"] as Vector3) * Vector3(0, 1, 1) + Vector3(jogo.cidade.colegio.global_position.x, 0.3, 0)

func _rosto_no_corredor(nome: String, id: String, dura: float, de: float, ate: float, vulto := false, chora := false) -> void:
	var m := _meio_do_corredor()
	await _levar(m + Vector3(-9, 0, 0), 23.4)
	_some_o_jogador()
	var q := _chao(m + Vector3(-4, 0, 0))
	var b := _boneco(id, q, -PI / 2)
	var v := _boneco("inspetor", m + Vector3(-9.5, 0, 0.3), -PI / 2)
	v.no.visible = vulto
	_luz(q + Vector3(1.0, 0.8, 0.7), Color(1.0, 0.94, 0.8), 1.4, 3.2)
	var tras := _luz(q + Vector3(-4.8, 2.6, 0), FRIA, 0.9 if vulto else 0.35, 4.5)
	await _espera(0.3)
	await _rodar(nome, dura, func(k, t):
		_mexe(b, 0.0, t > de and t < ate)
		_mexe(v, 1.1)
		if vulto:
			v.no.global_position.x += 1.15 / 30.0
			tras.light_energy = 0.15 if fmod(t, 0.9) < 0.08 else 0.9
		var treme := 0.02 if chora else 0.0
		_olhar(q + Vector3(1.75 - 0.3 * k, 1.28 + sin(t * 23.0) * treme * 0.3, 0.42) + _mao(t), q + Vector3(0, 1.27, 0.14), 38.0), [0.3, 0.8])
	jogo.jogador.visible = true

func _p_enzo1() -> void:
	await _rosto_no_corredor("enzo1", "enzo", 3.2, 0.2, 2.7)

func _p_negueba1() -> void:
	await _rosto_no_corredor("negueba1", "negueba", 3.2, 0.2, 2.6)

func _p_negueba2() -> void:
	await _rosto_no_corredor("negueba2", "negueba", 4.2, 0.3, 2.6, true, true)

func _p_apaga() -> void:
	## A cartola lá no fundo; a lanterna apaga; quando volta, ela está na cara.
	var m := _meio_do_corredor()
	await _levar(m + Vector3(-11, 0, 0), 23.4)
	_some_o_jogador()
	var q := _chao(m + Vector3(-7, 0, 0))
	var b := _boneco("danilo", q, -PI / 2)
	var v := _boneco("inspetor", m + Vector3(7.5, 0, 0), PI / 2)
	var f := SpotLight3D.new()
	f.light_color = Color(1.0, 0.94, 0.8)
	f.light_energy = 6.0
	f.spot_range = 22.0
	f.spot_angle = 25.0
	jogo.add_child(f)
	_elenco.append(f)
	f.global_position = q + Vector3(0.4, 1.3, 0.3)
	f.rotation.y = -PI / 2
	await _espera(0.3)
	await _rodar("apaga", 6.0, func(_k, t):
		var acesa: bool = t < 2.9 or (t > 4.5 and not (t > 4.62 and t < 4.68))
		f.visible = acesa
		_mexe(b, 0.0, t > 0.6 and t < 2.7)
		if t > 2.9:
			f.global_position = q + Vector3(0.1, 1.6, 0.5)
			f.light_energy = 2.5
			v.no.global_position.x = q.x + 1.55 - maxf(0.0, t - 4.5) * 0.25
			b.no.visible = false
		_mexe(v, 0.0 if t < 4.5 else 0.6)
		var tremor := 0.0 if t < 4.5 else 0.05 * exp(-(t - 4.5) * 3.0)
		if t < 2.9:
			_olhar(q + Vector3(-1.7, 1.5, 0.5) + _mao(t), q + Vector3(8, 1.3, 0), 44.0)
		else:
			_olhar(q + Vector3(0.2, 1.45, 0.1) + _mao(t) + Vector3(0, sin(t * 70.0), cos(t * 61.0)) * tremor, v.no.global_position + Vector3(0, 1.72, 0), 50.0), [0.2, 0.6, 0.8, 0.97])
	jogo.jogador.visible = true

func _p_ceu() -> void:
	## A turma olhando para cima.
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o + Vector3(0, 0, 8), 23.0)
	_some_o_jogador()
	_limpar_carros(o, 60.0)
	for g in get_tree().get_nodes_in_group("pedestres"):
		g.visible = false
	var g := []
	for k in 5:
		g.append(_boneco(["jojo", "enzo", "danilo", "kevin", "negueba"][k], o + Vector3((k - 2) * 0.8, 0, 0.4 * absf(k - 2)), PI + (2 - k) * 0.12))
	_luz(_chao(o) + Vector3(0, 4.2, 2.6), FRIA, 2.2, 7.5)
	await _espera(0.3)
	await _rodar("ceu", 4.4, func(k, t):
		for b in g:
			_mexe(b)
			b.a._j[1].rotation.x += 0.0
			b.no.rotation.x = 0.16 * smoothstep(0.3, 1.1, t)
		_olhar(_chao(o) + Vector3(0.4, lerpf(3.2, 5.6, smoothstep(0.0, 1.0, k)), lerpf(4.0, 4.9, k)), _chao(o) + Vector3(0, 1.1, 0), 46.0), [0.2, 0.8])
	jogo.jogador.visible = true

func _p_kevin2() -> void:
	## "Corre!": vira para a câmera e dispara.
	var e: Dictionary = jogo.cidade.ruas.perto(jogo.cidade.pontos["portao_colegio"])
	var o: Vector3 = e.em
	await _levar(o, 23.3)
	_some_o_jogador()
	_limpar_carros(o, 80.0)
	var r: Vector3 = jogo.cidade.ruas.direcao([e.trecho, 1], e.d)
	var giro := atan2(-r.x, -r.z)
	var b := _boneco("kevin", o, giro)
	var i1 := _boneco("inspetor", o - r * 7.0 + r.cross(Vector3.UP) * 1.2, giro)
	var i2 := _boneco("inspetor", o - r * 9.0 - r.cross(Vector3.UP) * 1.5, giro)
	_luz(_chao(o) + r * 1.6 + Vector3(0, 2.0, 0), FRIA, 1.8, 4.0)
	await _espera(0.3)
	await _rodar("kevin2", 2.4, func(k, t):
		_mexe(b, 0.0 if t < 1.3 else 6.0, t < 1.3)
		i1.a.perseguindo = true
		i2.a.perseguindo = true
		for i in [i1, i2]:
			_mexe(i, 3.4)
			i.no.global_position += r * 3.4 / 30.0
		if t > 1.3:
			b.no.global_position += r * 5.5 / 30.0
		var p: Vector3 = b.no.global_position
		_olhar(p + r * 1.9 + r.cross(Vector3.UP) * 0.45 + Vector3(0, 1.3, 0) + _mao(t * 4.0) * 2.0, p + Vector3(0, 1.25, 0), 44.0), [0.3, 0.8])
	jogo.jogador.visible = true

func _p_danilo2() -> void:
	## Parou para respirar, encostado no escuro.
	await _rosto("danilo2", "danilo", 3.4, 0.2, 2.7, "parado", ["enzo"])

func _p_cerco() -> void:
	## Cartolas em roda, e a câmera gira em volta de quem ficou no meio.
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o + Vector3(0, 0, 11), 23.3)
	_some_o_jogador()
	_limpar_carros(o, 60.0)
	for g in get_tree().get_nodes_in_group("pedestres"):
		g.visible = false
	var b := _boneco("danilo", o, PI)
	var roda := []
	for k in 9:
		var a := TAU * k / 9.0
		roda.append(_boneco("inspetor", o + Vector3(sin(a), 0, cos(a)) * 3.6, a))
	_luz(_chao(o) + Vector3(0, 3.6, 0), FRIA, 2.6, 6.5)
	await _espera(0.3)
	await _rodar("cerco", 4.6, func(k, t):
		_mexe(b)
		b.no.rotation.y = PI + sin(t * 2.2) * 0.9
		for i in roda:
			_mexe(i, 0.5)
			i.no.global_position += (o - i.no.global_position).slide(Vector3.UP).normalized() * 0.28 / 30.0
		var a: float = 0.5 + k * 1.5
		_olhar(_chao(o) + Vector3(sin(a) * 1.9, 1.15, cos(a) * 1.9) + _mao(t), _chao(o) + Vector3(0, 1.35, 0), 58.0), [0.2, 0.7])
	jogo.jogador.visible = true

func _p_estrada() -> void:
	## De carro, à noite, e os faróis acham quem está na pista.
	var longo := 0
	for k in jogo.cidade.ruas.trechos.size():
		var x: Dictionary = jogo.cidade.ruas.trechos[k]
		if x.tipo == "avenida" and not x.ponte and x.comp > jogo.cidade.ruas.trechos[longo].comp:
			longo = k
	var s := [longo, 1]
	var de := jogo.cidade.ruas.ponto(s, 60.0)
	await _levar(de, 23.0)
	_limpar_carros(de, 200.0)
	var r := jogo.cidade.ruas.direcao(s, 60.0)
	var j := jogo.jogador
	j.vestir("kevin")
	var c := jogo.transito.criar("fusca" if Carro.tipos.has("fusca") else "hatch", _chao(de) + Vector3(0, 0.2, 0), atan2(-r.x, -r.z))
	await _espera(0.3)
	j.entrar(c)
	c.acender(true)
	c.velocidade = 15.0
	var turma := []
	for k in 6:
		var q := jogo.cidade.ruas.ponto(s, 99.0 + (k % 2) * 1.5, (k - 2.5) * 1.5)
		turma.append(_boneco("inspetor", q, atan2(r.x, r.z)))
	await _rodar("estrada", 2.8, func(_k, t):
		for i in turma:
			_mexe(i)
		var d: float = jogo.cidade.ruas.trechos[longo].curva.get_closest_offset(c.global_position)
		jogo.transito._mirar(c, jogo.cidade.ruas.ponto(s, d + 14.0), 15.0, j.comando)
		var f := -c.global_basis.z
		_olhar(c.global_position - f * 4.6 + Vector3(0, 1.75, 0) + _mao(t * 5.0) * 2.0, c.global_position + f * 12.0 + Vector3(0, 1.0, 0), 52.0), [0.2, 0.7, 0.95])

func _dentro(nome: String, lugar: String, de: String, para: String, dura: float) -> void:
	## Lanterna na mão por dentro de um lugar do terror, sem ninguém.
	var pt := jogo.cidade.pontos
	jogo.interiores.garantir(lugar)
	var a: Vector3 = pt[de]
	var b: Vector3 = pt[para]
	await _levar(a, 23.4)
	jogo.interiores.garantir(lugar)
	_some_o_jogador()
	var v := (b - a).slide(Vector3.UP).normalized()
	var f := SpotLight3D.new()
	f.light_color = Color(1.0, 0.94, 0.8)
	f.light_energy = 5.0
	f.spot_range = 18.0
	f.spot_angle = 28.0
	cam.add_child(f)
	_elenco.append(f)
	await _espera(0.5)
	await _rodar(nome, dura, func(_k, t):
		_olhar(a + v * t * 0.9 + Vector3(0, 1.45, 0) + _mao(t) * 3.0, a + v * (t * 0.9 + 4.0) + Vector3(sin(t * 1.3) * 0.5, 1.3, cos(t * 1.1) * 0.5), 58.0), [0.2, 0.8])
	jogo.jogador.visible = true

func _p_hospital() -> void:
	await _dentro("hospital", "hospital_velho", "ronda_hospital_1", "ronda_hospital_2", 2.6)

func _p_cripta() -> void:
	await _dentro("cripta", "cripta", "ronda_cemiterio_1", "ronda_cemiterio_2", 2.6)

func _p_silhueta() -> void:
	## Alguém de costas no fim da rua, na contraluz.
	var e: Dictionary = jogo.cidade.ruas.perto(jogo.cidade.pontos["portao_colegio"])
	var o: Vector3 = e.em
	await _levar(o, 23.5)
	_some_o_jogador()
	_limpar_carros(o, 90.0)
	var r: Vector3 = jogo.cidade.ruas.direcao([e.trecho, 1], e.d)
	var b := _boneco("souza", o, atan2(-r.x, -r.z))
	_luz(_chao(o) + r * 2.4 + Vector3(0, 1.6, 0), Color(0.75, 0.9, 1.0), 3.5, 7.0)
	await _espera(0.3)
	await _rodar("silhueta", 5.0, func(k, t):
		_mexe(b)
		_olhar(_chao(o) - r * lerpf(7.5, 4.6, k) + Vector3(0, 0.75, 0) + _mao(t), _chao(o) + Vector3(0, 1.15, 0), 36.0), [0.2, 0.9])
	jogo.jogador.visible = true

func _p_enzo3() -> void:
	## O último susto: só o rosto e a luz do telefone.
	var o: Vector3 = jogo.cidade.pontos["portao_colegio"]
	await _levar(o + Vector3(0, 0, 9), 23.0)
	_some_o_jogador()
	var q := _chao(o + Vector3(-4.5, 0, 2.6))
	var b := _boneco("enzo", q, PI)
	var l := _luz(q + Vector3(0.05, 1.0, 0.55), FRIA, 0.6, 1.7)
	await _espera(0.3)
	await _rodar("enzo3", 6.4, func(k, t):
		b.a.celular = 1.0
		_mexe(b, 0.0, t > 3.6 and t < 5.2)
		l.light_energy = 0.6 if t < 5.7 else 0.0
		_olhar(q + Vector3(0.1, 1.22, 1.55 - 0.3 * k) + _mao(t), q + Vector3(0, 1.22, 0), 38.0), [0.3])
	jogo.jogador.visible = true
