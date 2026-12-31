class_name PontoLugar
extends Node3D
## Balcão, cama, alçapão: o que se usa com E dentro de um lugar.

var alcance := 2.0
var dica_: Variant = ""
var faz: Callable

func _ready() -> void:
	add_to_group("usaveis")

func dica(quem: Node3D) -> String:
	return dica_.call(quem) if dica_ is Callable else dica_

func usar(quem: Node3D) -> void:
	faz.call(quem)
