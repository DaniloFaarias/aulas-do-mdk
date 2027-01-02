class_name Treinadora
extends Node3D
## A Raíssa dando aula de luta. Cada computador tem a sua, e ela bate em quem joga nele.
## Primeiro é preciso esquivar de "esquivas" golpes; depois ela acerta "golpes" seguidos, e não tem jeito.
## Soco nela não pega. Ninguém morre de aula: a vida para em MINIMO.

signal esquivou(quantas: int)
signal acertou(na_virada: bool)
signal acabou

const V := 4.9
const ARMA := 0.62          ## tempo do braço levantado: dá para ler e esquivar
const ALCANCE := 1.75
const MINIMO := 25.0

var presa: Personagem
var esquivas := 3
var golpes := 4
var fez := 0                ## esquivas feitas
var levou := 0              ## golpes da segunda fase
var _arma := -1.0
var _pausa := 1.6
var _desviou := false
var _anim: Animador
var _visual: Node3D

func _ready() -> void:
	_visual = Historia.pessoa("raissa")
	_visual.rotation.y = PI
	add_child(_visual)
	_anim = Animador.new(_visual)
	_anim.parado = "bracos"

func virada() -> bool:
	return fez >= esquivas

func atualizar(dt: float) -> void:
	var v := 0.0
	if is_instance_valid(presa) and not presa.em_cena:
		var d := presa.global_position - global_position
		d.y = 0.0
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 10.0))
		_pausa -= dt
		if _arma >= 0.0:
			_desviou = _desviou or presa.acao in ["esquiva", "recuo"]
			_arma -= dt
			if _arma < 0.0:
				_bater(d)
		elif d.length() > ALCANCE * 0.72:
			v = V * (1.25 if virada() else 1.0)
			var vai := global_position + d.normalized() * v * dt
			vai.y = _chao(vai)
			if absf(vai.y - global_position.y) < 0.6 and not _parede(d.normalized()):
				global_position = vai
			else:
				v = 0.0
		elif _pausa <= 0.0:
			_arma = ARMA * (0.45 if virada() else 1.0)
			_desviou = false
			_anim.lado = -_anim.lado
			_anim.forte = virada()
	_anim.acao = "soco" if _arma >= 0.0 or _pausa > 0.75 and _pausa < 1.1 else ""
	_anim.acao_k = clampf(0.45 * (1.0 - _arma / ARMA), 0.0, 0.45) if _arma >= 0.0 else clampf(0.45 + (1.1 - _pausa) * 1.5, 0.45, 1.0)
	_anim.atualizar(dt, v)

func _bater(d: Vector3) -> void:
	_pausa = 1.1 if not virada() else 0.55
	if not virada():
		if _desviou or d.length() > ALCANCE:
			if _desviou:  # correr dela não é esquivar
				fez += 1
				esquivou.emit(fez)
			if virada():
				_pausa = 2.6
			return
		_acertar(d, 9.0)
		acertou.emit(false)
		return
	_acertar(d, 12.0)
	levou += 1
	acertou.emit(true)
	if levou >= golpes:
		acabou.emit()

func _acertar(d: Vector3, dano: float) -> void:
	var antes := presa.vida
	presa.levar_dano(minf(dano, maxf(0.0, presa.vida - MINIMO)))
	presa._balancar(d.normalized() * 3.5)
	if antes > presa.vida or antes <= MINIMO:
		presa.barulho = maxf(presa.barulho, 6.0)

func _chao(p: Vector3) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 3, 0), 1))
	return h.position.y if h else global_position.y - 9.0

func _parede(dir: Vector3) -> bool:
	var o := global_position + Vector3(0, 0.9, 0)
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 0.6, 1)).is_empty()
