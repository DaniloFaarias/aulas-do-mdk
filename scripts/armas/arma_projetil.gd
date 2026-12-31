class_name ArmaProjetil
extends Node3D
## O que voa em arco: pedrinha, ovo, bombinha, garrafa de fedor e bolinhas de gude.

var armas: Armas
var dono: Personagem
var id := ""
var dados: Dictionary
var velocidade := Vector3.ZERO
var _t := 0.0
var _parou := false
var _fora: Array[RID] = []
var _peca: MeshInstance3D

func _ready() -> void:
	_fora = Armas.amigos(dono)
	if dados.projetil == "pedra":
		_peca = ArmaModelo.no("gude_chao")
		_peca.scale = Vector3(0.75, 0.6, 0.7)
		_peca.material_override = Texturas.liso(Color(0.42, 0.41, 0.39))
	else:
		_peca = ArmaModelo.no(id)
	add_child(_peca)

func _physics_process(dt: float) -> void:
	_t += dt
	if dados.projetil == "bombinha" and _t >= float(dados.pavio):
		ArmaSujeira.estourar(armas, global_position, dados, dono if is_instance_valid(dono) else null)
		queue_free()
		return
	if _t > 7.0:
		queue_free()
		return
	if _parou:
		return
	velocidade.y -= Armas.PESO * dt
	var vai := velocidade * dt
	var h := Armas.raio(self, global_position, global_position + vai, _fora)
	_peca.rotation += Vector3(9, 4, 6) * dt
	if not h.quem:
		global_position += vai
		return
	global_position = h.em + h.normal * 0.05
	if dados.projetil == "bombinha":  # quica e fica chiando
		velocidade = velocidade.bounce(h.normal) * 0.38
		_parou = velocidade.length() < 1.1 and h.normal.y > 0.7
		return
	queue_free()
	var quem: Personagem = dono if is_instance_valid(dono) else null
	match dados.projetil:
		"pedra":
			if quem:
				armas.atingir(quem, h, velocidade.normalized(), dados)
			armas._som_em(h.em, "ricochete", 0.18, 1.5)
			armas.barulho(h.em, 9.0)
		"ovo": ArmaSujeira.ovo(armas, h, dados, quem)
		"fedor": ArmaSujeira.fedor(armas, h.em, dados)
		"gude": ArmaSujeira.gude(armas, h.em, velocidade, dados)
