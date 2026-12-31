class_name ArmaPortao
extends Node3D
## Regra da casa: arma de fogo não entra no colégio. Quem cruza o terreno deixa as suas na maleta do
## portão, e pega de volta quando sai. As de zoeira passam.

const LUGAR := Vector3(7.4, 0, -1.25)   ## a partir da âncora portao_colegio, do lado de fora do muro

var armas: Armas
var _guarda: Node3D
var _anim: Animador
var _aviso := Label3D.new()
var _fala := 0.0

func _ready() -> void:
	position = armas.jogo.cidade.pontos["portao_colegio"] + LUGAR
	var c := Construtor.new()
	c.camada = 16
	var mad := Texturas.material("madeira", 1.1, Color(0.95, 0.82, 0.62))
	var escura := Texturas.material("madeira", 1.1, Color(0.6, 0.45, 0.32))
	c.caixa(Vector3(1.5, 0.09, 0.66), Vector3(0, 0.52, 0), mad)
	for x in [-0.66, 0.66]:
		for z in [-0.26, 0.26]:
			c.caixa(Vector3(0.09, 0.5, 0.09), Vector3(x, 0.25, z), escura, false)
	c.caixa(Vector3(1.4, 0.07, 0.05), Vector3(0, 0.2, 0.26), escura, false)
	c.caixa(Vector3(0.09, 2.2, 0.09), Vector3(-0.72, 1.1, -0.28), escura, false)
	c.caixa(Vector3(0.09, 2.2, 0.09), Vector3(0.72, 1.1, -0.28), escura, false)
	c.caixa(Vector3(1.72, 0.66, 0.06), Vector3(0, 1.92, -0.24), mad, false)
	c.terminar(self, 90.0)
	var m := ArmaModelo.no("maleta")
	m.position.y = 0.565
	m.visibility_range_end = 60.0
	add_child(m)
	_letra("ARMA DE FOGO FICA AQUI", Vector3(0, 2.05, -0.2), 0.115, Color(1.0, 0.90, 0.66))
	_letra("estilingue pode. ovo também, infelizmente.", Vector3(0, 1.83, -0.2), 0.068, Color(0.95, 0.86, 0.70))
	_aviso.font_size = 48
	_aviso.pixel_size = 0.0034
	_aviso.outline_size = 12
	_aviso.outline_modulate = Estilo.ESCURO
	_aviso.modulate = Estilo.AMARELO
	_aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_aviso.position = Vector3(0, 1.2, 0.1)
	_aviso.visibility_range_end = 30.0
	add_child(_aviso)
	_guarda = (load("res://assets/bonecos/inspetor.glb") as PackedScene).instantiate()
	_guarda.scale = Vector3.ONE * 0.74
	_guarda.position = Vector3(1.55, 0, 0.1)
	_guarda.rotation.y = -0.35
	add_child(_guarda)
	_anim = Animador.new(_guarda)
	_anim.parado = "bracos"

func _letra(t: String, p: Vector3, tam: float, cor: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = Estilo.forte
	l.font_size = 64
	l.pixel_size = tam / 64.0
	l.modulate = cor
	l.outline_size = 0
	l.shaded = true
	l.position = p
	l.visibility_range_end = 40.0
	add_child(l)

static func proibida(id: String, onde: String) -> bool:
	return onde in Armas.tabela[id].proibido

func dentro(p: Vector3, folga: float) -> bool:
	return armas.jogo.cidade.colegio.terreno.grow(folga).has_point(Vector2(p.x, p.z))

func conferir(p: Personagem, b: Dictionary) -> void:
	## Chamado para cada um, em todo passo de física.
	if dentro(p.global_position, -0.4):
		var leva: Array = b.itens.keys().filter(func(id): return proibida(id, "colegio"))
		if leva.is_empty():
			return
		for id in leva:
			b.guardadas[id] = b.itens[id]
			b.itens.erase(id)
			_voa(id, armas.sai_da_mao(p), global_position + Vector3(0, 0.8, 0))
			if b.mao == id:
				b.mao = ""
		_reage(p, "Epa! %s %s na maleta do portão. Aqui dentro só entra o que suja, não o que fura." % [_nomes(leva), "fica" if leva.size() == 1 else "ficam"])
		armas.guardou_no_portao.emit(p)
	elif not b.guardadas.is_empty() and not dentro(p.global_position, 0.3):
		var volta: Array = b.guardadas.keys()
		for id in volta:
			b.itens[id] = b.guardadas[id]
			_voa(id, global_position + Vector3(0, 0.8, 0), p.global_position + Vector3(0, 1.1, 0))
		b.guardadas.clear()
		_reage(p, "Suas coisas de volta: %s. O inspetor contou as balas. Duas vezes." % _nomes(volta))
		armas.devolveu.emit(p)

func _nomes(l: Array) -> String:
	var n := l.map(func(id): return Armas.tabela[id].nome)
	return n[0] if n.size() == 1 else ", ".join(n.slice(0, -1)) + " e " + n[-1]

func _reage(p: Personagem, t: String) -> void:
	_fala = 3.0
	armas._avisar(p, t)
	armas._som_em(p.global_position, "recarrega", 0.45, 0.8)
	Partida._guardar()

func _voa(id: String, de: Vector3, ate: Vector3) -> void:
	## A arma vai pelo ar de um para o outro. Longe do portão, ninguém vê.
	if de.distance_to(ate) > 25.0:
		return
	var n := ArmaModelo.no(id)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)
	var t := n.create_tween()
	t.tween_method(func(k: float):
		n.global_position = de.lerp(ate, k) + Vector3(0, sin(k * PI) * 1.3, 0)
		n.rotation = Vector3(k * 9.0, k * 5.0, 0), 0.0, 1.0, 0.55)
	t.tween_callback(n.queue_free)

func atualizar(dt: float) -> void:
	_fala = maxf(0.0, _fala - dt)
	var perto := Partida.jogadores.any(func(j): return j.global_position.distance_to(global_position) < 60.0)
	_guarda.visible = perto and ColegioPortao.da_hora(armas.jogo.ceu.hora)
	if _guarda.visible:
		_anim.acao = "aponta" if _fala > 0.0 else ""
		_anim.atualizar(dt, 0.0)
	var n := 0
	for j in Partida.jogadores:
		n += Partida.bolsa(j).guardadas.size()
	_aviso.text = "" if n == 0 else ("1 guardada" if n == 1 else "%d guardadas" % n)
