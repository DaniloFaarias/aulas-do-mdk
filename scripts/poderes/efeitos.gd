class_name Efeitos
extends RefCounted
## Efeitos com hora para acabar. Personagem e inspetor têm o seu; ninguém depende de quem usou o poder.

signal acabou(nome: String)

var _tempos := {}

func por(nome: String, dura: float) -> void:
	## Dois poderes iguais não se somam: vale o que durar mais.
	_tempos[nome] = maxf(dura, _tempos.get(nome, 0.0))

func tem(nome: String) -> bool:
	return _tempos.has(nome)

func falta(nome: String) -> float:
	return _tempos.get(nome, 0.0)

func tirar(nome: String) -> void:
	if _tempos.erase(nome):
		acabou.emit(nome)

func limpar() -> void:
	for nome in _tempos.keys():
		tirar(nome)

func passar(dt: float) -> void:
	for nome in _tempos.keys():
		_tempos[nome] -= dt
		if _tempos[nome] <= 0.0:
			tirar(nome)
