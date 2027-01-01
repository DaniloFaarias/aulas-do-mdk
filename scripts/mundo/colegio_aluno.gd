class_name ColegioAluno
extends Node3D
## Aluno no pátio: anda por um caminho, conversa parado ou senta no banco. Leva soco e a inspetoria sabe.

var rota: Array[Vector3] = []   ## no espaço do colégio; com mais de um ponto, vai e volta
var sentado := false
var _anim: Animador
var _modelo: Node3D
var _i := 1
var _v := randf_range(1.1, 1.6)
var _espera := 0.0
var _caido := 0.0
var _medo := 0.0
var _fuga := Vector3.ZERO

func montar(qual: int, pontos: Array[Vector3], giro: float, jeito: String) -> void:
	rota = pontos
	position = rota[0]
	rotation.y = giro
	_modelo = GenteVisual.montar(GenteVisual.sortear(qual * 7907 + int(absf(rota[0].x * 13.0 + rota[0].z * 7.0)), {"aluno": true}))  # de uniforme, cada um de um jeito
	add_child(_modelo)
	_anim = Animador.new(_modelo)
	sentado = jeito == "senta"
	if not sentado:
		_anim.parado = jeito
	add_to_group("pedestres")

func levar_golpe(d: Vector3, _forte: bool, quem: Node3D) -> void:
	if _caido > 0.0:
		return
	_caido = 3.5
	_medo = 6.0
	sentado = false
	_fuga = Vector3(d.x, 0, d.z).normalized()
	rotation.y = atan2(-d.x, -d.z) - (get_parent() as Node3D).global_rotation.y
	if quem in Partida.jogadores:
		Partida.aprontou(0.5)

func atualizar(dt: float, olho: Vector3) -> void:
	var longe := global_position.distance_squared_to(olho)
	_anim.suave = longe < 900.0
	if _caido > 0.0:
		_caido -= dt
		_anim.atualizar(dt, 0.0, Animador.CAIDO)
		return
	if sentado:
		_anim.atualizar(dt, 0.0, Animador.SENTADO)
		return
	var alvo := position
	var v := 0.0
	if _medo > 0.0 and rota.size() > 1:
		_medo -= dt
		v = 4.6
	elif rota.size() > 1:
		v = _v
	_espera -= dt
	if rota.size() > 1 and _espera <= 0.0:
		alvo = rota[_i]
		if position.distance_to(alvo) < 0.3:
			_i = (_i + 1) % rota.size()
			_espera = randf_range(0.0, 4.0) if _medo <= 0.0 else 0.0
	var d := alvo - position
	if d.length() < 0.05 or _espera > 0.0:
		v = 0.0
	else:
		position = position.move_toward(alvo, v * dt)
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 7.0))
	_anim.atualizar(dt, v)
