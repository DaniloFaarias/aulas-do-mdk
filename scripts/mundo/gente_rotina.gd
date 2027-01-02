class_name Rotina
extends RefCounted
## O horário da cidade: quanto carro e quanta gente a cada hora, e que loja está aberta.
## Os números estão em dados/rotina.json. Quem constrói loja pergunta aberta() e, se quiser,
## liga em Rotina.avisa.loja_mudou para mexer a porta de enrolar.

signal loja_mudou(tipo: String, abriu: bool)

static var avisa := Rotina.new()
static var hora := 12.0          ## a gente da rua conta que horas são
static var chuva := 0.0          ## na chuva, metade da gente fica em casa
static var _d := {}
static var _abertas := {}

static func dados() -> Dictionary:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://dados/rotina.json"))
	return _d

static func passar(h: float) -> void:
	hora = h
	for tipo in dados().lojas:
		var a := aberta(tipo, h)
		if a != _abertas.get(tipo, not a):
			_abertas[tipo] = a
			avisa.loja_mudou.emit(tipo, a)

static func dentro(faixas: Array, h: float) -> bool:
	## A hora cai em algum dos períodos [abre, fecha]? O que passa da meia-noite é [22, 2].
	return faixas.any(func(f): return h >= f[0] and h < f[1] if f[0] <= f[1] else h >= f[0] or h < f[1])

static func aberta(tipo: String, h: float) -> bool:
	return dentro(dados().lojas.get(tipo, dados().lojas.loja), h)

static func curva(pontos: Array, h: float) -> float:
	## Valor entre os pontos [hora, valor], emendando a meia-noite.
	for i in pontos.size():
		var a: Array = pontos[i]
		var b: Array = pontos[(i + 1) % pontos.size()]
		var fim: float = b[0] + (24.0 if i == pontos.size() - 1 else 0.0)
		for x in [h, h + 24.0]:
			if x >= a[0] and x < fim:
				return lerpf(a[1], b[1], (x - a[0]) / (fim - a[0]))
	return pontos[0][1]

static func quantos(quem: String, h: float, via: String, bairro: String) -> int:
	## Quantos carros ("transito") ou pedestres ("gente") cabem em volta de um jogador agora.
	var d: Dictionary = dados()[quem]
	return roundi(d.pico * curva(d.hora, h) * d.via.get(via, 1.0) * d.bairro.get(bairro, 1.0) * (0.35 if Ajustes.leve else 1.0) * (1.0 - 0.55 * chuva * float(quem == "gente")))
