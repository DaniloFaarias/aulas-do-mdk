class_name ParteRobo
extends Node
## Base das partes do robô. Cada parte é um arquivo em testes/partes/ e roda sozinha com "-- nome".
## Para criar uma: estenda ParteRobo, escreva jogar() e use _confere(). O robô acha o arquivo sozinho.

var robo: Node                  ## quem conta as falhas
var ordem := 50                 ## quando roda tudo junto, da menor para a maior
var precisa_da_cidade := true
var na_grade := false           ## só faz sentido na cidade antiga, em grade; o robô abre ela
var jogo: Jogo:
	get: return robo.jogo
var fotos: bool:
	get: return robo.fotos
var _tempo: float:
	get: return robo._tempo
	set(v): robo._tempo = v

func jogar() -> void:
	pass

func _confere(ok: bool, nome: String, detalhe = "") -> void:
	robo._confere(ok, nome, detalhe)

func _foto(nome: String, giro := INF, incl := -0.15) -> void:
	await robo._foto(nome, giro, incl)

func _espera(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame
		_tempo += 1.0 / 60.0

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

func _nova() -> bool:
	return jogo.cidade is CidadeNova

func _cruzamento(i: int, j: int) -> Vector3:
	## O cruzamento (i, j) da grade; na região, o mais perto de onde ele ficava.
	var p := jogo.cidade.no(i, j)
	if not _nova():
		return p
	var perto := Vector3.INF
	for n in jogo.cidade.ruas.nos:
		if perto == Vector3.INF or _reto(n, p) < _reto(perto, p):
			perto = n
	return perto

static func _reto(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _usa() -> void:
	jogo.jogador.comando.usar = true
	await _espera(0.1)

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

func _fatia() -> Array:
	## "2de3" faz só a segunda terça parte; sem isso, faz tudo.
	for a in OS.get_cmdline_user_args():
		if a.length() == 4 and a.substr(1, 2) == "de":
			return [int(a[0]), int(a[3])]
	return [1, 1]

func _livre_em(q: Vector3) -> bool:
	## Cabe uma pessoa em pé ali.
	var f := PhysicsShapeQueryParameters3D.new()
	f.shape = SphereShape3D.new()
	f.shape.radius = 0.3
	f.collision_mask = 1 | 16
	f.transform.origin = q + Vector3(0, 0.9, 0)
	return jogo.get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty()
