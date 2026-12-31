class_name AtendenteLugar
extends Node3D
## Quem trabalha no lugar: fica no posto, vira para quem chega e fala quando o painel abre.
## Fora de hora vai embora.

var lugar: Lugar
var falando := false
var _giro := 0.0
var _anim: Animador

func montar(modelo: String, parado: String) -> void:
	var v: Node3D = (load("res://assets/bonecos/%s.glb" % modelo) as PackedScene).instantiate()
	add_child(v)
	_giro = rotation.y
	_anim = Animador.new(v)
	_anim.parado = parado

func _physics_process(dt: float) -> void:
	var perto: Node3D = null
	var d := 7.0
	for p: Node3D in Partida.jogadores:
		if p.global_position.distance_to(global_position) < d:
			d = p.global_position.distance_to(global_position)
			perto = p
	visible = lugar.aberto()
	if not perto or not visible:
		return
	var q: Vector3 = get_parent().to_local(perto.global_position) - position
	rotation.y = lerp_angle(rotation.y, _giro + clampf(angle_difference(_giro, atan2(q.x, q.z)), -1.0, 1.0), 1.0 - exp(-dt * 5.0))
	_anim.acao = "fala" if falando else ""
	_anim.atualizar(dt, 0.0)
