class_name GaragemJojo
extends Node3D
## A garagem de plantão do Jojo, atrás do hospital, virada para a rua de trás. Trancada até alguém digitar o
## código (Codigos); daí em diante a porta sobe para quem chega, e o Jocar está lá dentro. Perdeu o carro? Ele volta.

const EM := Vector2(441.0, 477.6)
const GIRO := 82.3            ## graus; a frente (+z daqui) para a rua a leste, alinhada com o hospital
const LARG := 6.4
const FUNDO := 8.4
const ALTO := 3.7
const VAO := Vector2(4.6, 3.0)

static var visita := false    ## em rede, alguém da partida tem o código

var jogo: Jogo
var carro: Carro
var k := 0.0                  ## 0 fechada, 1 aberta
var _porta: StaticBody3D
var _folha := MeshInstance3D.new()
var _trava := CollisionShape3D.new()
var _luz := OmniLight3D.new()
var _conta := 0.0

class Teclado extends Node3D:
	## O teclado do lado da porta: conta que existe um código, sem dizer qual.
	var alcance := 2.4
	var garagem: GaragemJojo
	func dica(_quem: Node3D) -> String:
		return "" if GaragemJojo.liberada() else "mexer no teclado da garagem"
	func usar(_quem: Node3D) -> void:
		garagem.jogo.sons.tocar("vazio", 0.4, 0.8)
		Partida.falou.emit("Só abre com o código do plantão. O Jojo jura que acelera mais que ambulância.")

static func liberada() -> bool:
	return visita or "jocar" in Partida.codigos

func _ready() -> void:
	var b := Basis(Vector3.UP, deg_to_rad(GIRO))
	var y := -INF
	for x: float in [-LARG / 2, 0.0, LARG / 2]:
		for z: float in [-FUNDO / 2, 0.0, FUNDO / 2]:
			var q := Vector3(EM.x, 0, EM.y) + b * Vector3(x, 0, z)
			y = maxf(y, jogo.cidade.regiao.altura(q.x, q.z))
	transform = Transform3D(b, Vector3(EM.x, y + 0.08, EM.y))
	var reboco := Texturas.material("reboco", 0.4, Color(0.66, 0.70, 0.66))
	var escuro := Texturas.liso(Color(0.14, 0.15, 0.16), 0.7)
	var laranja := Texturas.liso(Color(0.90, 0.42, 0.08), 0.6)
	var w := LARG / 2
	var f := FUNDO / 2
	_bloco(Vector3(LARG + 0.5, 1.0, FUNDO + 0.5), Vector3(0, -0.5, 0), Texturas.material("cimento", 0.4, Color(0.62, 0.62, 0.60)))
	for l: float in [-1.0, 1.0]:
		_bloco(Vector3(0.24, ALTO, FUNDO), Vector3(l * (w - 0.12), ALTO / 2, 0), reboco)
		var sobra := (LARG - VAO.x) / 2
		_bloco(Vector3(sobra, ALTO, 0.24), Vector3(l * (w - sobra / 2), ALTO / 2, f - 0.12), reboco)
		_bloco(Vector3(0.10, VAO.y, 0.30), Vector3(l * (VAO.x / 2 + 0.05), VAO.y / 2, f - 0.10), laranja, false)
	_bloco(Vector3(LARG, ALTO, 0.24), Vector3(0, ALTO / 2, -f + 0.12), reboco)
	_bloco(Vector3(LARG, ALTO - VAO.y, 0.24), Vector3(0, VAO.y + (ALTO - VAO.y) / 2, f - 0.12), reboco)
	_bloco(Vector3(LARG + 0.5, 0.16, FUNDO + 0.5), Vector3(0, ALTO + 0.08, 0), Texturas.material("zinco", 0.5, Color(0.5, 0.52, 0.52)))
	_bloco(Vector3(LARG - 0.48, 0.5, 0.03), Vector3(0, 0.9, -f + 0.26), laranja, false)
	# por dentro: bancada, tanques de oxigênio e a maca encostada
	_bloco(Vector3(1.9, 0.9, 0.55), Vector3(-1.9, 0.45, -f + 0.55), escuro)
	for i in 3:
		var t := Jocar._peca(self, Jocar._cilindro(0.13, 0.13, 1.25), Texturas.liso(Color(0.16, 0.42, 0.28), 0.4), Vector3(1.6 + i * 0.36, 0.63, -f + 0.5))
		t.visibility_range_end = 60.0
		Jocar._peca(self, Enfeite.bola(0.13), Texturas.liso(Color(0.92, 0.92, 0.90), 0.5), Vector3(1.6 + i * 0.36, 1.27, -f + 0.5)).visibility_range_end = 60.0
	_letra("PLANTÃO DO JOJO", Vector3(0, ALTO - 0.33, f + 0.02), 0.34, Color(1.0, 0.62, 0.22))
	_letra("+", Vector3(-2.55, 2.05, f + 0.02), 0.9, Color(1.0, 0.52, 0.12))
	_luz.position = Vector3(0, ALTO - 0.5, 0)
	_luz.light_color = Color(1.0, 0.78, 0.52)
	_luz.light_energy = 2.2
	_luz.omni_range = 7.5
	_luz.distance_fade_enabled = true
	_luz.distance_fade_begin = 40.0
	add_child(_luz)
	_porta = StaticBody3D.new()
	_porta.collision_layer = 1
	_trava.shape = BoxShape3D.new()
	_trava.shape.size = Vector3(VAO.x, VAO.y, 0.12)
	_porta.add_child(_trava)
	_folha.mesh = Enfeite.caixa(Vector3(VAO.x, VAO.y, 0.08))
	_folha.material_override = Texturas.material("porta_enrolar", 0.5, Color(0.42, 0.45, 0.47))
	_porta.add_child(_folha)
	add_child(_porta)
	_por_porta()
	var teclado := Teclado.new()
	teclado.garagem = self
	teclado.position = Vector3(w - 0.45, 1.25, f + 0.05)
	teclado.add_to_group("usaveis")
	add_child(teclado)
	Jocar._peca(teclado, Enfeite.caixa(Vector3(0.24, 0.34, 0.08)), escuro)
	for i in 9:
		Jocar._peca(teclado, Enfeite.caixa(Vector3(0.045, 0.045, 0.02)), Enfeite.cor(Color(1.0, 0.62, 0.22)), Vector3((i % 3 - 1) * 0.065, 0.03 - (i / 3 - 1) * 0.065, 0.045))

func _bloco(tam: Vector3, p: Vector3, m: Material, solido := true) -> void:
	var n := MeshInstance3D.new()
	n.mesh = Enfeite.caixa(tam)
	n.material_override = m
	n.position = p
	n.visibility_range_end = 320.0
	add_child(n)
	if solido:
		var c := StaticBody3D.new()
		c.collision_layer = 1
		c.position = p
		var forma := CollisionShape3D.new()
		forma.shape = BoxShape3D.new()
		forma.shape.size = tam
		c.add_child(forma)
		add_child(c)

func _letra(texto: String, p: Vector3, alto: float, cor: Color) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = Estilo.forte
	l.font_size = 64
	l.pixel_size = alto / 48.0
	l.modulate = cor
	l.outline_modulate = Color(0.06, 0.05, 0.05)
	l.position = p
	l.visibility_range_end = 90.0
	add_child(l)

func _por_porta() -> void:
	## Enrola para dentro da verga: a folha encolhe de baixo para cima, e aberta não segura ninguém.
	var sobra := maxf(0.04, 1.0 - smoothstep(0.0, 1.0, k))
	_folha.scale.y = sobra
	_folha.position.y = VAO.y * (1.0 - sobra) / 2.0
	_trava.disabled = sobra < 0.5
	_porta.position = Vector3(0, VAO.y / 2, FUNDO / 2 - 0.32)

func _physics_process(dt: float) -> void:
	var perto := INF
	for p in Partida.todos():
		perto = minf(perto, p.global_position.distance_to(global_position))
	var antes := k
	k = move_toward(k, 1.0 if liberada() and perto < 11.0 else 0.0, dt / 1.3)
	if k != antes:
		_por_porta()
		if antes == 0.0:
			jogo.sons.tocar("porta_abre", 0.6, 0.5)
	_conta -= dt
	if _conta <= 0.0:
		_conta = 0.5
		_cuidar_do_carro(perto)

func _cuidar_do_carro(perto: float) -> void:
	if not liberada() or jogo.transito.espelho or perto > 70.0:
		return
	if not is_instance_valid(carro):  # já existe um, guardado na casa da turma?
		carro = null
		for c: Carro in get_tree().get_nodes_in_group("carros"):
			if c.jocar and not c.is_queued_for_deletion():
				carro = c
	if carro:
		var longe := Partida.todos().all(func(p): return p.global_position.distance_to(carro.global_position) > 130.0)
		if carro.motorista or carro.remoto or not longe or carro.global_position.distance_to(global_position) < 60.0:
			return
		carro.queue_free()  # ficou largado do outro lado da cidade: o Jojo mandou buscar
		carro = null
	if k > 0.0 and perto < 6.0:
		return  # não aparece na cara de quem está dentro
	carro = jogo.transito.criar("jocar", to_global(Vector3(0, 0.1, -0.6)), global_rotation.y + PI)
