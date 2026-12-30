class_name Animador
extends RefCounted
## Anima os bonecos por código, em 12 poses por segundo, como desenho.
## Todos os modelos têm as mesmas juntas: corpo, cabeca, braco/antebraco e perna/canela (_L e _R).

enum { DE_PE, SENTADO, NA_MOTO, CAIDO }

const POSES := 12.0

var fase := 0.0
var tempo := randf() * 10.0
var perseguindo := false
var dancando := false
var _j := {}
var _conta := 0.0

func _init(modelo: Node3D) -> void:
	for nome in ["corpo", "cabeca", "braco_L", "braco_R", "antebraco_L", "antebraco_R", "perna_L", "perna_R", "canela_L", "canela_R", "asa_L", "asa_R"]:
		var n := modelo.find_child(nome, true, false)
		if n:
			_j[nome] = n

func _poe(nome: String, r: Vector3) -> void:
	if _j.has(nome):
		_j[nome].rotation = r

func atualizar(dt: float, vel: float, estado := DE_PE, agachado := 0.0) -> void:
	tempo += dt
	var corre := clampf((vel - 2.4) / 2.6, 0.0, 1.0)
	fase += dt * vel * TAU / lerpf(1.35, 2.5, corre)
	_conta += dt * POSES
	if _conta < 1.0:
		return
	_conta = fmod(_conta, 1.0)
	var anda := clampf(vel / 1.4, 0.0, 1.0)
	var s := sin(fase)
	var amp := lerpf(0.60, 1.05, corre) * anda
	var y := absf(s) * lerpf(0.03, 0.08, corre) * anda
	match estado:
		SENTADO, NA_MOTO:
			var m := estado == NA_MOTO
			_poe("corpo", Vector3(0.22 if m else -0.08, 0, 0))
			_poe("cabeca", Vector3(-0.1 if m else 0.0, sin(tempo * 0.6) * 0.15, 0))
			for l in ["L", "R"]:
				var q := 1.0 if l == "L" else -1.0
				_poe("perna_" + l, Vector3(-1.3, 0, q * (0.30 if m else 0.08)))
				_poe("canela_" + l, Vector3(1.35 if m else 1.0, 0, 0))
				_poe("braco_" + l, Vector3(-1.1, 0, q * 0.12))
				_poe("antebraco_" + l, Vector3(-0.3, 0, 0))
			_j.corpo.position.y = 0.0
			return
		CAIDO:
			_poe("corpo", Vector3(-1.45, 0, 0))
			for l in ["L", "R"]:
				_poe("perna_" + l, Vector3(-1.45, 0, 0))
				_poe("braco_" + l, Vector3(0, 0, 0.9 if l == "L" else -0.9))
			_j.corpo.position.y = 0.0
			return
	if dancando:
		_poe("corpo", Vector3(0, sin(tempo * 5.5) * 0.5, -sin(tempo * 11.0) * 0.16))
		for l in ["L", "R"]:
			var q := 1.0 if l == "L" else -1.0
			_poe("braco_" + l, Vector3(0, 0, q * (2.0 + sin(tempo * 11.0 + q) * 0.4)))
			_poe("antebraco_" + l, Vector3(0, 0, q * 0.8))
			_poe("perna_" + l, Vector3(-0.3 - 0.2 * sin(tempo * 11.0 + q * 2.0), 0, q * 0.15))
			_poe("canela_" + l, Vector3(0.5, 0, 0))
		return
	_j.corpo.position.y = y
	_poe("corpo", Vector3(corre * 0.22 + anda * 0.04 + agachado * 0.55, s * 0.12 * anda, 0))
	_poe("cabeca", Vector3(-corre * 0.12 - agachado * 0.45, sin(tempo * 0.8) * 0.28 * (1.0 - anda), sin(tempo * 1.7) * 0.03))
	for l in ["L", "R"]:
		var q := 1.0 if l == "L" else -1.0
		var w := s * q
		_poe("perna_" + l, Vector3(-w * amp - agachado * 0.9, 0, 0))
		_poe("canela_" + l, Vector3(maxf(0.0, cos(fase) * q) * amp * 1.35 + agachado * 1.3, 0, 0))
		if perseguindo:
			_poe("braco_" + l, Vector3(-1.45 + sin(tempo * 9.0 + q) * 0.2, 0, q * 0.25))
			_poe("antebraco_" + l, Vector3(-0.35, 0, 0))
		else:
			_poe("braco_" + l, Vector3(w * amp * 0.9, 0, q * 0.12))
			_poe("antebraco_" + l, Vector3(-lerpf(0.12, 1.3, corre), 0, 0))
		_poe("asa_" + l, Vector3(0, q * (0.45 + sin(tempo * 4.0) * 0.1), q * 0.42))
