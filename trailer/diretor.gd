extends Node
## Diretor do trailer: abre o jogo de verdade, arruma uma cena e move a câmera sempre do mesmo jeito.
## Fotos:  xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 res://trailer/diretor.tscn -- fotos turma jetpack
## Filme:  o mesmo, com --write-movie <arquivo>.avi antes da cena e um plano só, sem "fotos". Veja trailer/LEIA.md.
## Cada plano é uma função _p_<nome>() aqui embaixo.

const SAIDA := "res://testes/fotos/trailer_%s.png"   ## pasta fora do Git

var jogo: Jogo
var cam := Camera3D.new()
var fotos := false
var _semente := 67

func _ready() -> void:
	var pede := Array(OS.get_cmdline_user_args())
	fotos = "fotos" in pede
	pede.erase("fotos")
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
	jogo.tela._hud.visible = false
	for c in jogo.radio.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	for m in jogo._marcas.values():
		m.visible = false
	cam.make_current()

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
	print("TRAILER: %s começa no quadro %d" % [nome, Engine.get_process_frames()])
	RenderingServer.render_loop_enabled = not fotos
	var t := 0.0
	var fila := em.duplicate()
	while t < dura:
		camera.call(clampf(t / dura, 0.0, 1.0), t)
		if fotos and not fila.is_empty() and t >= float(fila[0]) * dura:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SAIDA % ("%s_%d" % [nome, int(fila.pop_front() * 100)]))
			RenderingServer.render_loop_enabled = false
		await get_tree().process_frame
		t += get_process_delta_time()
	print("TRAILER: %s acaba no quadro %d" % [nome, Engine.get_process_frames()])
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
	## A praça vazia e o Souza no microfone, de noite.
	var o: Vector3 = jogo.cidade.pontos["praca"]
	await _levar(o, 22.1)
	jogo.jogador.visible = false
	var m := o + Vector3(0, 1.1, -13.9)
	var a := _ator("souza", m + Vector3(0, 0.1, 0), PI)
	a.global_position.y = o.y + 1.15
	await _espera(0.6)
	await _rodar("palanque", 6.0, func(k, _t): _olhar(_suave(m + Vector3(2.2, 0.0, 9.5), m + Vector3(1.1, 0.9, 4.2), k), m + Vector3(0, 1.5, 0), 42.0), [0.1, 0.9])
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
