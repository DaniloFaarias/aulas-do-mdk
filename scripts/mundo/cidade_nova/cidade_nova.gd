class_name CidadeNova
extends Cidade
## A região grande: terreno, ruas curvas e lotes de dados/regiao.json, em ladrilhos de 120 m que
## carregam em volta de quem joga. Responde às mesmas perguntas que a Cidade em grade.
## O chão está em terreno.gd, as ruas em vias.gd e os prédios em casas.gd.

const LADO := 120.0

var regiao: Regiao
var terreno: Terreno
var vias: Vias
var casas: Casas
var _lotes := {}        ## ladrilho -> lotes

func _ready() -> void:
	_bulbo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_janela_acesa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	regiao = Regiao.new()
	ruas = Ruas.da_regiao(regiao)
	rotas = ruas.rotas()
	colegio = Colegio.new()
	add_child(colegio)
	terreno = Terreno.new(self)
	vias = Vias.new(self)
	casas = Casas.new(self)
	_ancoras()
	for l in regiao.lotes:
		var k := ladrilho(l.em)
		if not _lotes.has(k):
			_lotes[k] = []
		_lotes[k].append(l)
	vias.planejar()
	casas.planejar()
	terreno.agua()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade_nova.json"))
	pedacos.carrega = d.pedacos.carrega
	pedacos.solta = d.pedacos.solta
	pedacos.agora = d.pedacos.agora
	add_child(pedacos)
	var r := regiao.limites()
	for j in range(floori(r.position.y / LADO), ceili(r.end.y / LADO)):
		for i in range(floori(r.position.x / LADO), ceili(r.end.x / LADO)):
			var area := Rect2(i * LADO, j * LADO, LADO, LADO)
			if terreno.tem_terra(area) or vias.tem(Vector2i(i, j)):
				pedacos.registrar("ladrilho_%d_%d" % [i, j], area, _ladrilho.bind(Vector2i(i, j), area))
	pedacos.atualizar([nasce])
	_luzes_da_rua()

static func ladrilho(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / LADO), floori(p.z / LADO))

func _ladrilho(k: Vector2i, area: Rect2) -> Node3D:
	## Roda fora da linha principal: veja pedacos.gd.
	var n := Node3D.new()
	n.name = "ladrilho_%d_%d" % [k.x, k.y]
	var depois := []
	terreno.montar(n, area, depois)
	vias.montar(n, k, depois)
	casas.montar(n, _lotes.get(k, []), k, depois)
	n.set_meta("depois", depois)
	return n

func _ancoras() -> void:
	## Os nomes são os da cidade em grade. O que ainda não tem lugar escolhido cai na calçada mais perto
	## de onde ficava, porque as duas cidades ocupam o mesmo pedaço do mundo.
	var velha: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade.json"))
	var nova: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade_nova.json"))
	for nome in velha.ancoras:
		var l: Array = velha.ancoras[nome]
		pontos[nome] = calcada(Vector3(l[0], 0, l[-1]))
	for nome in nova.ancoras:
		var l: Array = nova.ancoras[nome]
		pontos[nome] = Vector3(l[0], chao(l[0], l[1]), l[1]) if l.size() == 2 else Vector3(l[0], l[1], l[2])
	pontos.merge(colegio.pontos, true)
	nasce = pontos[velha.nasce]
	acorda = pontos[velha.acorda]
	for l in nova.get("lugares", velha.lugares):
		lugares.append({"nome": l.nome, "em": pontos[l.ancora], "tipo": l.tipo})

func calcada(p: Vector3) -> Vector3:
	## O ponto de calçada mais perto.
	var r := ruas.perto(p, 400.0)
	if r.is_empty():
		return Vector3(p.x, regiao.altura(p.x, p.z), p.z)
	var s := [r.trecho, 1]
	var d := clampf(r.d, 9.0, maxf(9.0, ruas.trechos[r.trecho].comp - 9.0))
	var e: Dictionary = ruas.trechos[r.trecho]
	var sem: bool = e.tipo == "estrada" or e.ponte  # estrada não tem calçada: fica na beira do asfalto
	var meio: float = e.largura / 2 + (-0.8 if sem else Vias.CALCADA / 2)
	var dir := ruas.direcao(s, d).cross(Vector3.UP)
	return ruas.ponto(s, d, meio * (1.0 if (p - r.em).dot(dir) >= 0.0 else -1.0)) + Vector3(0, 0.0 if sem else Vias.MEIO_FIO, 0)

func chao(x: float, z: float) -> float:
	## Altura de quem pisa ali: calçada e rua ficam um pouco acima do terreno.
	return vias.altura(x, z)

func limites() -> Rect2:
	return regiao.limites()

func tamanho() -> Vector2:
	return regiao.tamanho

func dentro(p: Vector3, _folga := 0.0) -> bool:
	return regiao.na_terra(p)

func bairro(p: Vector3) -> String:
	if colegio.terreno.has_point(Vector2(p.x, p.z)):
		return "Colégio MDK"
	return regiao.lugar_em(p)

func _sinais_da_rua() -> void:
	ruas.t = _t
	vias.sinais()
