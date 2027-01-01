class_name Pedacos
extends Node3D
## O mundo em pedaços. Os que estão perto de qualquer jogador existem; os de longe são soltos.
## Cada pedaço é montado fora da tela, noutra linha de execução, para o jogo não engasgar.
## Quem registra dá a área e uma função que devolve o Node3D pronto. Essa função roda fora da
## linha principal: ela pode ler o que é dos outros, mas só escreve no que ela mesma criou.
## Malha, malha múltipla e letreiro não podem nascer lá (o Godot cai de vez em quando): o que
## os cria vai em set_meta("depois", [Callable...]) e roda aqui, um pouco por quadro.

signal chegou(nome: String)
signal saiu(nome: String)

const POR_QUADRO := 2500  ## microssegundos por quadro para terminar o que chegou
const JUNTOS := 2         ## quantos se montam ao mesmo tempo

var carrega := 300.0      ## a esta distância, o pedaço começa a ser montado
var solta := 360.0        ## daqui para fora, some
var agora := 200.0        ## mais perto que isto não pode faltar: teleporte espera montar
var _tudo := {}           ## nome -> {area: Rect2, fazer: Callable, no: Node3D, tarefa: int, feito: Array, fica: int, falta: Array}

func registrar(nome: String, area: Rect2, fazer: Callable) -> void:
	_tudo[nome] = {"area": area, "fazer": fazer, "no": null, "tarefa": -1, "feito": [], "fica": 0, "falta": []}

func quantos() -> int:
	return _tudo.values().filter(func(p): return p.no != null).size()

func total() -> int:
	return _tudo.size()

func tem(nome: String) -> bool:
	return _tudo.has(nome) and _tudo[nome].no != null

static func distancia(area: Rect2, p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	return q.distance_to(q.clamp(area.position, area.end))

func atualizar(olhos: Array) -> void:
	## Chamado em todo passo de física, com a posição de cada jogador.
	if olhos.is_empty():
		return
	var fila := []
	var montando := 0
	var chegou_um := false
	for nome in _tudo:
		var p: Dictionary = _tudo[nome]
		var d := INF
		for o: Vector3 in olhos:
			d = minf(d, distancia(p.area, o))
		if p.no == null and p.tarefa < 0:
			if d < agora:
				_por(nome, p, p.fazer.call(), true)
			elif d < carrega:
				fila.append([d, nome])
		elif p.tarefa >= 0:
			if d < agora or (not chegou_um and WorkerThreadPool.is_task_completed(p.tarefa)):
				_colher(nome, p, d < agora)  # um por quadro, para não pesar
				chegou_um = true
			else:
				montando += 1
		elif p.fica > 0:
			p.fica -= 1
		elif d > solta:
			p.no.queue_free()
			p.no = null
			p.falta = []
			saiu.emit(nome)
	_terminar_aos_poucos()
	if montando >= JUNTOS or fila.is_empty():
		return
	fila.sort()
	for k in mini(JUNTOS - montando, fila.size()):
		var p: Dictionary = _tudo[fila[k][1]]
		p.tarefa = WorkerThreadPool.add_task(func(): p.feito.append(p.fazer.call()), false, "pedaço do mundo")

func _terminar_aos_poucos() -> void:
	## O chão que segura já chegou inteiro; aqui aparece o que se vê.
	var de := Time.get_ticks_usec()
	for p in _tudo.values():
		while not p.falta.is_empty():
			(p.falta.pop_back() as Callable).call()
			if Time.get_ticks_usec() - de > (POR_QUADRO * 0.5 if Ajustes.leve else POR_QUADRO):
				return

func inteiro(nome: String) -> bool:
	return tem(nome) and _tudo[nome].falta.is_empty()

func garantir(o: Vector3, raio := 40.0) -> void:
	## Monta já o que estiver em volta de o e segura por 3 s. Serve para quem precisa do chão antes de chegar lá.
	for nome in _tudo:
		var p: Dictionary = _tudo[nome]
		if distancia(p.area, o) >= raio:
			continue
		p.fica = 180
		if p.no == null:
			if p.tarefa >= 0:
				_colher(nome, p, true)
			else:
				_por(nome, p, p.fazer.call(), true)

func _colher(nome: String, p: Dictionary, inteiro: bool) -> void:
	WorkerThreadPool.wait_for_task_completion(p.tarefa)
	p.tarefa = -1
	_por(nome, p, p.feito.pop_back(), inteiro)

func _por(nome: String, p: Dictionary, no: Node3D, inteiro: bool) -> void:
	p.no = no
	add_child(no)
	p.falta = no.get_meta("depois", [])
	no.remove_meta("depois")
	if inteiro:
		for f: Callable in p.falta:
			f.call()
		p.falta = []
	chegou.emit(nome)

func _exit_tree() -> void:
	for p in _tudo.values():
		if p.tarefa >= 0:
			WorkerThreadPool.wait_for_task_completion(p.tarefa)
			p.tarefa = -1
			(p.feito.pop_back() as Node).free()
