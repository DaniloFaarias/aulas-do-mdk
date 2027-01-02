extends ParteRobo
## A Loucura do Souza: 67 pela tela, a pichação, os decretos, vultos sem corpo que somem quando olhados
## e a piscada, que só leva para lugar livre com chão e nunca acontece no carro, na água, em lugar
## fechado ou em cena. E quando passa, nada fica na tela.

func _init() -> void:
	ordem = 7

var _arena := Vector3.ZERO
var p: Personagem
var souza: Object
var louco: LoucuraTela
var d: Dictionary

func jogar() -> void:
	if not _nova():
		return
	p = jogo.jogador
	souza = jogo.poderes._gente["souza"]
	d = Poderes.lista("souza")[0]
	for c in jogo.tela.get_children():
		if c is LoucuraTela:
			louco = c
	_confere(louco != null, "a tela da loucura existe")
	if not louco:
		return
	jogo.local.set_physics_process(false)
	if not jogo.turma.is_empty():
		jogo.chamar_turma()
	if p.carro:
		p.sair()
	jogo.ceu.hora = 10.0
	jogo.inspetor.dormir()
	if not "palanque" in Partida.feitas:
		Partida.personagens.souza.sumido = true
		_confere(not Jogo.liberado("souza"), "com o sumiço ligado, o Souza começa preso")
		Partida.feitas.append("palanque")
	_confere(Jogo.liberado("souza"), "depois do palanque o Souza joga")
	Partida.personagens.souza.sumido = false
	jogo.trocar("souza")
	_confere(p.id == "souza", "troca para o Souza")
	_arena = jogo.cidade.pontos["campo"]
	await _palco()
	await _tela_louca()
	await _piscadas()
	await _parede()
	await _nao_pisca()

func _palco(onde := Vector3.INF) -> void:
	jogo.poderes.encerrar_tudo()
	jogo.poderes._recarga.clear()
	jogo.poderes._loucura_t = 0.0
	if p.carro:
		var velho := p.carro
		p.sair()
		jogo.transito.largar(velho)
		velho.free()
	for i in get_tree().get_nodes_in_group("inimigos"):
		if i != jogo.inspetor:
			i.free()
	var q := _arena if onde == Vector3.INF else onde
	_limpar_rua(q, 40.0)
	p.comando = Comando.new()
	p.vida = 100.0
	p.folego = 100.0
	_por(q)
	await _espera(0.6)
	while jogo.poderes.loucura > 0.01:  # espera a anterior passar de vez
		await _espera(0.2)

func _usar() -> void:
	p.comando.poder = 0
	await _espera(0.1)

func _tela_louca() -> void:
	p.comando.olhar = 0.0
	jogo.local.virar_para(0.0, -0.12)
	await _usar()
	_confere(jogo.poderes.durando(p, 0) > 0.0, "a Loucura pega no Souza")
	await _espera(1.2)
	_confere(louco.ativa() and louco.numeros() >= 8, "aparecem vários 67 na tela", louco.numeros())
	await _foto("loucura_67", 0.0, -0.12)
	# vultos: aparecem no canto do olho, sem corpo, e somem quando olhados
	var t := 0.0
	while louco.vultos.is_empty() and t < 3.0:
		await _espera(0.1)
		t += 0.1
	var v: Node3D = louco.vultos[0] if not louco.vultos.is_empty() else null
	_confere(v != null, "aparece vulto", louco.vultos_feitos)
	if v:
		var cam := get_viewport().get_camera_3d()
		var para := v.global_position - cam.global_position
		var fora := (para * Vector3(1, 0, 1)).normalized().angle_to((-cam.global_basis.z * Vector3(1, 0, 1)).normalized())
		_confere(v.find_children("*", "CollisionObject3D", true, false).all(func(c): return c.is_queued_for_deletion()) and fora > LoucuraTela.OLHOU, "vulto sem corpo, no canto do olho", "%.2f rad" % fora)
		await _foto("loucura_vulto")
		var vistos := louco.vultos_vistos
		jogo.local.virar_para(atan2(-para.x, -para.z), -0.08)
		await _espera(0.5)
		_confere(louco.vultos_vistos > vistos and (not is_instance_valid(v) or v.is_queued_for_deletion()), "o vulto some quando olhado")
	while not louco.nofap() and louco.ativa():
		await _espera(0.1)
	_confere(louco.nofap(), "a pichação NOFAP aparece")
	_confere(louco.decretos() >= 1, "decreto carimbado na tela", louco.decretos())
	if fotos:
		await _espera(0.6)  # deixa terminar de pichar
	await _foto("loucura_nofap", 0.6, -0.12)
	_confere(p.vida == 100.0, "ninguém se machuca com os vultos", p.vida)
	while louco.ativa():
		await _espera(0.2)
	await _espera(0.3)
	_confere(not louco.ativa() and louco.numeros() == 0 and louco.decretos() == 0 and get_tree().get_nodes_in_group("vultos").filter(func(x): return not x.is_queued_for_deletion()).is_empty() and jogo.poderes.loucura < 0.02, "quando passa, nada fica na tela", louco.vultos.size())
	await _foto("loucura_passou", 0.0)

func _chao_livre(q: Vector3) -> bool:
	var b := jogo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.0, 0), q - Vector3(0, 1.5, 0), 1))
	return not b.is_empty() and _livre_em(q + Vector3(0, 0.05, 0))

func _piscadas() -> void:
	await _palco()
	await _usar()
	await _espera(0.2)
	var n: int = souza.piscadas
	var de := p.global_position
	await _usar()  # Q de novo: pisca na hora
	var foi := Vector2(p.global_position.x - de.x, p.global_position.z - de.z).length()
	_confere(souza.piscadas == n + 1 and foi > 3.5 and foi < 7.5 and _chao_livre(p.global_position), "Q de novo pisca para a frente, num lugar livre com chão", "%.1f m" % foi)
	await _foto("loucura_piscou", p.rotation.y)
	# andando, pisca sozinho
	n = souza.piscadas
	p.comando.olhar = p.rotation.y
	p.comando.mover = Vector2(0, 1)
	await _espera(3.0)
	p.comando.mover = Vector2.ZERO
	_confere(souza.piscadas > n and _chao_livre(p.global_position), "andando, o Souza pisca sozinho", souza.piscadas - n)

func _parede() -> void:
	## Uma parede de teste colada na frente: nada de atravessar.
	await _palco()
	p.rotation.y = 0.0
	var muro := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(12, 6, 1)
	muro.add_child(forma)
	jogo.add_child(muro)
	muro.global_position = p.global_position + Vector3(0, 3, -2.5)
	await _espera(0.2)
	await _usar()
	await _espera(0.2)
	var de := p.global_position
	var n: int = souza.piscadas
	await _usar()
	_confere(souza.piscadas == n and p.global_position.distance_to(de) < 0.5, "não pisca para dentro da parede", p.global_position - de)
	muro.free()

func _nao_pisca() -> void:
	# no carro
	await _palco()
	var car := jogo.transito.criar("hatch", _arena + Vector3(0, 0.3, 0), 0.0)
	p.entrar(car)
	await _espera(0.5)
	_confere(souza.destino(p, d) == Vector3.INF, "no carro não pisca")
	p.comando.poder = 0
	await _espera(0.1)
	_confere(jogo.poderes.durando(p, 0) == 0.0, "no carro nem usa a Loucura")
	# em cena
	await _palco()
	p.em_cena = true
	_confere(souza.destino(p, d) == Vector3.INF, "em cena não pisca")
	p.em_cena = false
	await _espera(0.3)
	# em lugar fechado
	var it := jogo.interiores
	var nome: String = "padaria" if jogo.cidade.interiores.has("padaria") else jogo.cidade.interiores.keys()[0]
	var dentro: Vector3 = (jogo.cidade.interiores[nome].onde as Transform3D).origin
	_limpar_rua(dentro, 30.0)
	_por(dentro)
	it.garantir(nome)
	await _espera(1.0)
	_confere(it.dentro(dentro + Vector3(0, 0.5, 0)) and souza._fechado(dentro + Vector3(0, 0.3, 0)), "lugar fechado conta como fechado", nome)
	_por(dentro)
	await _espera(0.6)
	_confere(souza.destino(p, d) == Vector3.INF and p.is_on_floor(), "dentro da %s não pisca" % nome, p.global_position)
	# na água
	await _palco()
	var mar := Vector3(300, 0, 660)
	jogo.cidade.pedacos.garantir(mar, 60.0)
	await _espera(0.3)
	mar.y = Agua.nivel(mar) - 0.9
	_por(mar)
	await _espera(1.6)
	_confere(p.nadando, "o Souza nada no mar")
	await _usar()
	var n: int = souza.piscadas
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(0, 1)
	await _espera(2.5)
	await _usar()
	p.comando.mover = Vector2.ZERO
	_confere(souza.piscadas == n and souza.destino(p, d) == Vector3.INF, "na água não pisca", souza.piscadas - n)
	await _palco()
