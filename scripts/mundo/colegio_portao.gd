class_name ColegioPortao
extends Node3D
## O portão da rua: aberto das 5h às 22h. Fechado, abre com E por dentro; por fora, dá a dica do muro.
## Na primeira noite ele fica aberto.

signal fez_som(nome: String, forca: float, tom: float)

const VAO := 8.6
const RITMO := 0.45

var aberto := true
var _k := 1.0
var _segura := 0.0          ## quem abriu por dentro tem este tempo para sair
var _folhas: Array[Node3D] = []
var _trava := CollisionShape3D.new()

class Trinco extends Node3D:
	## Um em cada folha, para o E pegar no portão inteiro.
	var alcance := 2.7
	var portao: ColegioPortao
	func dica(quem: Node3D) -> String:
		if portao.aberto:
			return ""
		return "abrir o portão" if portao.por_dentro(quem) else "mexer no portão"
	func usar(quem: Node3D) -> void:
		if portao.por_dentro(quem):
			portao.segurar(9.0)
		else:
			portao.fez_som.emit("batida", 0.2, 1.5)
			Partida.falou.emit("Trancado até as 5h. Mais para a esquerda, um pedaço do muro caiu.")

func _ready() -> void:
	var forma := BoxShape3D.new()
	forma.size = Vector3(VAO, 4.0, 0.2)
	_trava.shape = forma
	_trava.position.y = 2.0
	_trava.disabled = true
	var corpo := StaticBody3D.new()
	corpo.add_child(_trava)
	add_child(corpo)
	var ferro := ColegioObra.liso(Color(0.10, 0.10, 0.115), false, 0.55)
	var ouro := ColegioObra.liso(Color(0.62, 0.46, 0.20), false, 0.45)
	for s in [-1.0, 1.0]:
		var o := ColegioObra.new()
		var w := VAO / 2 - 0.03
		for i in 14:
			var x: float = -s * (0.06 + i * (w - 0.1) / 13.0)
			var h := 3.0 + 0.75 * sin(PI * 0.5 * i / 13.0)
			o.caixa(Vector3(0.05, h, 0.05), Vector3(x, h / 2 + 0.08, 0), ferro, false)
			o.torno([[0.0, 0.0], [0.05, 0.05], [0.0, 0.22]], Vector3(x, h + 0.08, 0), ouro, 4)
		for y in [0.25, 1.35, 2.9]:
			o.caixa(Vector3(w, 0.09, 0.07), Vector3(-s * w / 2, y, 0), ferro, false)
		o.caixa(Vector3(0.7, 0.7, 0.05), Vector3(-s * w * 0.5, 2.1, 0), ferro, false)
		for f in [-1.0, 1.0]:
			o.torno([[0.0, -0.2], [0.17, -0.08], [0.15, 0.06], [0.0, 0.27]], Vector3(-s * w * 0.5, 2.08, f * 0.02), ouro, 8)
		var folha := Node3D.new()
		folha.position.x = s * VAO / 2
		o.terminar(folha, 260.0)
		add_child(folha)
		_folhas.append(folha)
		var t := Trinco.new()
		t.portao = self
		t.position = Vector3(s * 2.0, 1.0, 0)
		t.add_to_group("usaveis")
		add_child(t)
	_girar()

func por_dentro(quem: Node3D) -> bool:
	return to_local(quem.global_position).z < 0.0

func segurar(s: float) -> void:
	_segura = maxf(_segura, s)

static func da_hora(hora: float) -> bool:
	return hora >= 5.0 and hora < 22.0

static func da_historia() -> bool:
	## Na primeira noite, e na cena que abre ela, alguém deixou o portão aberto.
	return Partida.missao == "primeira_noite" or Partida.cena == "primeira_noite_inicio"

func ja(hora: float) -> void:
	## No estado certo, sem esperar a animação.
	aberto = da_hora(hora) or da_historia()
	_k = 1.0 if aberto else 0.0
	_trava.disabled = aberto
	_girar()

func atualizar(dt: float, hora: float, gente: Array) -> void:
	_segura = maxf(0.0, _segura - dt)
	var no_meio := false
	for q: Node3D in gente:
		var p := to_local(q.global_position)
		if absf(p.x) < VAO / 2 + 0.5:
			var de_carro: bool = q is Personagem and q.carro != null
			no_meio = no_meio or absf(p.z) < (4.5 if de_carro else 1.0)
			if de_carro and p.z < 0.0 and p.z > -11.0:  # carro que ficou lá dentro sai quando quiser
				segurar(4.0)
	for c: Node3D in get_tree().get_nodes_in_group("carros"):
		var p := to_local(c.global_position)
		no_meio = no_meio or (absf(p.x) < VAO / 2 + 2.0 and absf(p.z) < 3.2)
	var quer := da_hora(hora) or da_historia() or _segura > 0.0
	if quer != aberto:
		aberto = quer
		fez_som.emit("batida", 0.3, 0.45)
	if aberto:
		_trava.disabled = true
	elif no_meio and _k > 0.0:
		return
	var antes := _k
	_k = move_toward(_k, 1.0 if aberto else 0.0, dt * RITMO)
	if _k == antes:
		return
	_girar()
	if _k == 0.0:
		_trava.disabled = false
		fez_som.emit("batida", 0.5, 0.5)

func _girar() -> void:
	var a := smoothstep(0.0, 1.0, _k) * deg_to_rad(92.0)
	_folhas[0].rotation.y = a
	_folhas[1].rotation.y = -a
