class_name RotaMapa
extends RefCounted
## A linha roxa: do jogador até a marca do mapa ou, sem marca, até o objetivo da missão.
## Só procura o caminho quando o destino muda ou quando o jogador sai da linha.

const CHEGOU := 8.0

var tela: Tela
var alvo := Vector3.INF
var caminho := PackedVector3Array()   ## vazio quando não há linha na tela
var refeitas := 0                     ## quantas vezes procurou caminho
var borda := DesenhoMapa.nova_malha(0)
var miolo := DesenhoMapa.nova_malha(0)
var _trecho := 0
var _folga := 0.0
var _espera := 0.0
var _item := Vector3.INF

func destino() -> Vector3:
	if tela.ponto != Vector3.INF:
		return tela.ponto
	var p := Partida.passo_atual()
	if p.get("tipo", "") == "coletar":
		if p.get("escondido", false) or Partida.itens.is_empty():
			return Vector3.INF
		if not _item in Partida.itens:  # vai até o mais perto e só troca quando pegar
			var o := tela.jogo.jogador.global_position
			_item = Partida.itens[0]
			for i in Partida.itens:
				if _longe(i, o) < _longe(_item, o):
					_item = i
		return _item
	return tela.jogo.alvo_atual()

func atualizar(dt: float) -> void:
	var quer := destino()
	var de := tela.jogo.jogador.global_position
	de.y = 0.0
	_espera -= dt
	if quer == Vector3.INF or _longe(de, quer) < CHEGOU:
		alvo = Vector3.INF
		_limpar()
		return
	if quer != alvo:
		_procurar(de, quer)
	if caminho.size() < 2:
		if _espera <= 0.0:
			_procurar(de, quer)
		return
	var perto := _mais_perto(de)
	if _longe(perto, de) > _folga and _espera <= 0.0:
		_procurar(de, quer)
		if caminho.size() < 2:
			return
		perto = _mais_perto(de)
	_folga = maxf(14.0, minf(_folga, _longe(perto, de) + 10.0))
	# as malhas estão do fim para o começo: o que já passou é só não mostrar
	var n := caminho.size() - 1 - _trecho
	var sai := de if _longe(perto, de) < 12.0 else perto
	var l := [sai, caminho[_trecho + 1]]
	for m in [[borda, 7.0, 8.5, Estilo.ROXO_ESCURO], [miolo, 4.4, 5.5, Estilo.ROXO]]:
		m[0].visible_instance_count = n
		_por(m[0], n - 1, l[0], l[1], m[1], m[2], m[3])

func resta() -> PackedVector3Array:
	## O pedaço da linha que ainda falta andar.
	if caminho.size() < 2:
		return PackedVector3Array()
	var r := PackedVector3Array([_mais_perto(tela.jogo.jogador.global_position)])
	r.append_array(caminho.slice(_trecho + 1))
	return r

func _procurar(de: Vector3, ate: Vector3) -> void:
	alvo = ate
	refeitas += 1
	_espera = 0.5
	_trecho = 0
	var r := tela.jogo.cidade.rotas.caminho(de, ate)
	caminho = PackedVector3Array()
	for q in r:  # ponto repetido viraria um trecho sem tamanho
		if caminho.is_empty() or caminho[-1].distance_to(q) > 0.05:
			caminho.append(q)
	if caminho.size() < 2:
		_limpar()
		return
	_folga = _longe(_mais_perto(de), de) + 10.0
	var n := caminho.size() - 1
	for m in [[borda, 7.0, 8.5, Estilo.ROXO_ESCURO], [miolo, 4.4, 5.5, Estilo.ROXO]]:
		m[0].instance_count = n
		for k in n:
			_por(m[0], n - 1 - k, caminho[k], caminho[k + 1], m[1], m[2], m[3])

func _por(m: MultiMesh, i: int, a: Vector3, b: Vector3, largura: float, minimo: float, cor: Color) -> void:
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	m.set_instance_transform_2d(i, Transform2D((q - p).angle(), (p + q) / 2))
	m.set_instance_color(i, cor)
	m.set_instance_custom_data(i, Color(p.distance_to(q) / 2 + largura / 2, largura / 2, largura / 2, minimo / 2))

func _limpar() -> void:
	caminho = PackedVector3Array()
	borda.visible_instance_count = 0
	miolo.visible_instance_count = 0

func _mais_perto(de: Vector3) -> Vector3:
	## Anda só para a frente na linha, para uma volta que passa perto dela mesma não pular pedaço.
	var melhor := Vector3.INF
	for k in range(_trecho, mini(_trecho + 4, caminho.size() - 1)):
		var q := Geometry3D.get_closest_point_to_segment(Vector3(de.x, 0, de.z), caminho[k], caminho[k + 1])
		if melhor == Vector3.INF or _longe(q, de) < _longe(melhor, de) - 0.01:
			melhor = q
			_trecho = k
	return melhor

static func _longe(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
