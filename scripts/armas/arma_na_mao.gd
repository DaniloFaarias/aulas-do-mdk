class_name ArmaNaMao
extends Node3D
## A arma pendurada na junta da mão direita. Apontando, o cano vai para o alvo, e não para onde o braço
## ficou. É filha da junta: roda depois do animador, já com o braço no lugar.

const PALMA := Vector3(0, -0.27, 0.02)

var aponta := false
var para := Vector3.FORWARD     ## do ombro até o alvo, no mundo
var _k := 0.0
var _pose := ""
var _solta := Basis.IDENTITY

func vestir(id: String, pose: String) -> void:
	_pose = pose
	var n := ArmaModelo.no(id)
	add_child(n)
	position = PALMA
	if pose == "joga":  # coisa pequena vai na ponta dos dedos, senão some na mão
		position += Vector3(0, -0.13, 0.03)
		n.scale = Vector3.ONE * (1.6 if id in ["ovo", "gude"] else 1.3)
	elif pose == "estilingue":
		n.position.y = 0.09
		n.scale = Vector3.ONE * 1.25
	match pose:  # como ela fica no antebraço, que aponta para -Y e tem a frente em +Z
		"curta": _solta = _eixos(Vector3(0, -1, 0.35), Vector3(0, 0, 1))
		"longa": _solta = _eixos(Vector3(0.5, -0.8, -0.05), Vector3(0, 0.1, 1))
		"taco": _solta = _eixos(Vector3(-0.1, 0.35, 1), Vector3(0, 1, 0))
		_: _solta = _eixos(Vector3(0, 0, 1), Vector3(0, 1, 0))
	basis = _solta

static func _eixos(cano: Vector3, alto: Vector3) -> Basis:
	var x := cano.normalized()
	var z := x.cross(alto).normalized()
	return Basis(x, z.cross(x), z)

func _physics_process(dt: float) -> void:
	_k = move_toward(_k, 1.0 if aponta else 0.0, dt * 9.0)
	basis = _solta
	if _pose == "taco":  # na tacada ele vira continuação do braço
		var p := _dono()
		if p and p.acao == "tacada":
			basis = _eixos(Vector3(0, -1, 0.1), Vector3(0, 0, 1))
		return
	if _k > 0.0 and para.length() > 0.1:
		var pai := (get_parent() as Node3D).global_basis.orthonormalized()
		var quer := pai.inverse() * _eixos(para, Vector3.UP)
		basis = Basis(_solta.get_rotation_quaternion().slerp(quer.get_rotation_quaternion(), _k))

func _dono() -> Personagem:
	var n := get_parent()
	while n and not n is Personagem:
		n = n.get_parent()
	return n
