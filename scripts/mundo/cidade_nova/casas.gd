class_name Casas
extends RefCounted
## O que se constrói em cada lote. planejar() roda uma vez, na linha principal: planta do mapa, vagas e
## materiais. montar() roda fora dela, com os lotes de um ladrilho.

const CORES := {"Centro": Color(0.60, 0.52, 0.47), "Conjunto": Color(0.78, 0.66, 0.50), "Vila": Color(0.80, 0.50, 0.36), "Baixada": Color(0.84, 0.54, 0.30), "Interior": Color(0.80, 0.56, 0.42), "Nova": Color(0.58, 0.60, 0.72), "Porto": Color(0.50, 0.52, 0.55), "Morro": Color(0.80, 0.42, 0.28)}

var cid: CidadeNova

func _init(cidade: CidadeNova) -> void:
	cid = cidade

func planejar() -> void:
	for l in cid.regiao.lotes:
		_parede(l)

func _parede(l: Dictionary) -> Material:
	return Texturas.material("reboco", 0.4, CORES[l.bairro].lightened(0.25))

func montar(pai: Node3D, lotes: Array, _k: Vector2i, depois: Array) -> void:
	var c := Construtor.new()
	c.depois = depois
	for l in lotes:
		var h: float = {"Centro": 13.0, "Nova": 19.0, "Conjunto": 13.0, "Porto": 8.0}.get(l.bairro, 5.6)
		c.caixa(Vector3(l.frente - 0.3, h + 3.0, l.fundo - 0.3), l.em + Vector3(0, h / 2 - 1.5, 0), _parede(l), true, l.giro)
	c.terminar(pai, 700.0)
