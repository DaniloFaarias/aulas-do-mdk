class_name LoucuraTela
extends Control
## O que a Loucura do Souza faz aparecer por cima do jogo: "67" pulsando pela tela, a pichação, os
## decretos do presidente de mentira com carimbo, o eco do discurso, o clarão da piscada e os vultos,
## que surgem no canto do olho e somem quando alguém olha. Nada disso tem corpo nem machuca.
## Os textos estão em dados/loucura.json. Só desenha enquanto poderes.loucura > 0.

const VULTOS := 3             ## no máximo ao mesmo tempo
const OLHOU := 0.3            ## radianos: o vulto no meio da visão some
static var _inspetor: PackedScene

var jogo: Jogo
var dados := {}
var vultos: Array[Node3D] = []
var vultos_vistos := 0        ## quantos sumiram por terem sido olhados (para o robô)
var vultos_feitos := 0
var _t := 0.0                 ## segundos desde que a loucura começou
var _forca := 0.0
var _numeros: Array[Dictionary] = []
var _decretos: Array[Dictionary] = []
var _prox_decreto := 0.6
var _prox_vulto := 0.8
var _baralho: Array = []
var _clarao := 0.0
var _picha := Vector2.ZERO    ## onde a pichação aparece, em fração da tela
var _vida_vulto := {}         ## vulto -> [segundos que faltam, sumindo]
var _lado := false

func _ready() -> void:
	dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/loucura.json"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	var souza: Object = jogo.poderes._gente.get("souza")
	if souza and souza.has_signal("piscou"):
		souza.piscou.connect(func(p: Personagem, _de: Vector3):
			if p == jogo.jogador:
				_clarao = 1.0)

func ativa() -> bool:
	return visible

func numeros() -> int:
	## Quantos "67" estão à vista agora.
	return _numeros.size() if visible and _forca > 0.2 else 0

func nofap() -> bool:
	var p: Dictionary = dados.pichacao
	return visible and _t >= p.depois and _t < p.depois + p.dura

func decretos() -> int:
	return _decretos.size() if visible else 0

func _process(dt: float) -> void:
	var f: float = jogo.poderes.loucura
	if f <= 0.01:
		if visible:
			_limpar()
		return
	if not visible:
		_comecar()
	_forca = f
	_t += dt
	_clarao = maxf(0.0, _clarao - dt * 3.0)
	for n in _numeros:
		n.vida -= dt
		if n.vida <= 0.0:
			_sortear(n)
	_prox_decreto -= dt
	if _prox_decreto <= 0.0 and f > 0.5:
		_prox_decreto = dados.cada_decreto
		if _baralho.is_empty():
			_baralho = dados.decretos.duplicate()
			_baralho.shuffle()
		_decretos.append({"texto": _baralho.pop_back(), "t": 0.0, "giro": randf_range(-0.16, 0.16),
			"em": Vector2(randf_range(0.18, 0.24) if _lado else randf_range(0.76, 0.82), randf_range(0.36, 0.52)), "eco": dados.eco.pick_random()})
		_lado = not _lado  # um de cada lado, longe do meio, onde está quem joga
		if _decretos.size() > 2:
			_decretos.pop_front()
	for d in _decretos:
		d.t += dt
	_decretos = _decretos.filter(func(d): return d.t < 2.9)
	_vultos(dt)
	queue_redraw()

func _comecar() -> void:
	visible = true
	_t = 0.0
	_prox_decreto = 0.6
	_prox_vulto = 0.8
	_picha = Vector2(randf_range(0.42, 0.58), randf_range(0.2, 0.28))
	_numeros.clear()
	for i in int(dados.seis_sete.quantos):
		var n := {}
		_sortear(n)
		n.vida = randf_range(0.2, n.vida)  # não trocam todos juntos
		_numeros.append(n)

func _limpar() -> void:
	## Acabou: nada fica na tela nem no mundo.
	visible = false
	_forca = 0.0
	_decretos.clear()
	_numeros.clear()
	_clarao = 0.0
	for v: Node3D in vultos:
		if is_instance_valid(v):
			v.queue_free()
	vultos.clear()
	_vida_vulto.clear()
	queue_redraw()

func _sortear(n: Dictionary) -> void:
	var s: Dictionary = dados.seis_sete
	# longe do meio, onde a pessoa está olhando, para não tapar o caminho
	var a := randf() * TAU
	var r := randf_range(0.32, 0.62)
	n.em = Vector2(0.5 + cos(a) * r, 0.5 + sin(a) * r * 0.85).clamp(Vector2(0.04, 0.08), Vector2(0.96, 0.92))
	n.tam = int(lerpf(s.menor, s.maior, pow(randf(), 2.2)))
	n.giro = randf_range(-0.6, 0.6)
	n.gira = randf_range(-1.6, 1.6)
	n.fase = randf() * TAU
	n.cor = Color.html(s.cores.pick_random())
	n.vida = randf_range(1.4, 3.2)

# ---------- desenho ----------

func _draw() -> void:
	var tam := size
	if not visible or tam.x < 64.0 or tam.y < 64.0:
		return  # sem janela (robô sem tela): nada a desenhar
	var fonte := Estilo.forte
	for n in _numeros:
		var pulso := 1.0 + 0.22 * sin(_t * 6.0 + n.fase)
		var c: Color = n.cor
		c.a = _forca * 0.78 * clampf(n.vida * 2.0, 0.0, 1.0)
		var t: int = n.tam
		draw_set_transform(n.em * tam, n.giro + _t * n.gira, Vector2.ONE * pulso)
		var larg := fonte.get_string_size("67", HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		var q := Vector2(-larg / 2, t * 0.36)
		draw_string_outline(fonte, q, "67", HORIZONTAL_ALIGNMENT_LEFT, -1, t, maxi(4, t / 10), Color(0.05, 0.0, 0.08, c.a))
		draw_string(fonte, q, "67", HORIZONTAL_ALIGNMENT_LEFT, -1, t, c)
	draw_set_transform(Vector2.ZERO)
	for d in _decretos:
		_decreto(d, tam)
	if nofap():
		_pichacao(tam)
	if _clarao > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0.75, 0.3, 1.0, 0.5 * _clarao))
		for i in 8:  # riscos de fita velha
			var y := fmod(i * 97.0 + _t * 900.0, tam.y)
			draw_rect(Rect2(0, y, tam.x, 3), Color(1, 1, 1, 0.35 * _clarao))

func _pichacao(tam: Vector2) -> void:
	## "NOFAP" de spray, tremendo, com a tinta escorrendo.
	var p: Dictionary = dados.pichacao
	var k := clampf((_t - p.depois) / 0.35, 0.0, 1.0)  # vai sendo escrito
	var some := clampf((p.depois + p.dura - _t) / 0.5, 0.0, 1.0)
	var texto: String = p.texto
	var mostra := texto.left(maxi(1, ceili(texto.length() * k)))
	var t := int(tam.y * 0.16)
	var cor := Color.html(p.cor)
	cor.a = 0.92 * some * _forca
	var base := _picha * tam
	var treme := Vector2(randf_range(-3, 3), randf_range(-2, 2))
	draw_set_transform(base + treme, -0.13, Vector2(1.0, 1.08))
	var fonte := Estilo.forte
	var q := Vector2(-fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x / 2, t * 0.36)
	draw_string_outline(fonte, q + Vector2(6, 6), mostra, HORIZONTAL_ALIGNMENT_LEFT, -1, t, 18, Color(0, 0, 0, 0.45 * cor.a))
	draw_string_outline(fonte, q, mostra, HORIZONTAL_ALIGNMENT_LEFT, -1, t, 10, Color(0.1, 0.0, 0.15, cor.a))
	draw_string(fonte, q, mostra, HORIZONTAL_ALIGNMENT_LEFT, -1, t, cor)
	# a tinta escorre de baixo das letras
	var larg := fonte.get_string_size(mostra, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
	for i in 7:
		var x := q.x + larg * (0.08 + i * 0.13)
		var cai := minf(1.0, (_t - p.depois) * (0.5 + 0.13 * i)) * t * (0.25 + 0.5 * fmod(i * 0.37, 1.0))
		draw_line(Vector2(x, q.y + 4), Vector2(x, q.y + 4 + cai), cor, 4.0)
		draw_circle(Vector2(x, q.y + 4 + cai), 3.5, cor)
	draw_set_transform(Vector2.ZERO)

func _decreto(d: Dictionary, tam: Vector2) -> void:
	## Papel do caderno com a faixa presidencial em cima, o decreto e o carimbo vermelho.
	var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - d.t / 0.14)  # bate na tela como carimbo
	var a := clampf((2.9 - d.t) / 0.4, 0.0, 1.0) * clampf(_forca * 1.4, 0.0, 1.0)
	var fonte := Estilo.forte
	var letra := Estilo.letra
	var w := minf(tam.x * 0.3, 380.0)
	var h := w * 0.36
	draw_set_transform(d.em * tam, d.giro, Vector2.ONE * pop)
	var r := Rect2(-w / 2, -h / 2, w, h)
	draw_rect(Rect2(r.position + Vector2(7, 8), r.size), Color(0, 0, 0, 0.35 * a))
	draw_rect(r, Color(0.96, 0.93, 0.82, 0.96 * a))
	for i in 4:  # pauta do caderno
		var y := r.position.y + h * (0.42 + i * 0.15)
		draw_line(Vector2(r.position.x + 10, y), Vector2(r.end.x - 10, y), Color(0.45, 0.6, 0.85, 0.35 * a), 1.0)
	draw_line(Vector2(r.position.x + 26, r.position.y + 14), Vector2(r.position.x + 26, r.end.y), Color(0.85, 0.3, 0.3, 0.4 * a), 1.5)
	# faixa presidencial
	var cores: Array = dados.faixa.cores
	var fh := h * 0.2
	for i in cores.size():
		var c := Color.html(cores[i])
		c.a = a
		draw_rect(Rect2(r.position.x, r.position.y + fh * i / cores.size(), w, fh / cores.size() + 1), c)
	var selo := Vector2(r.end.x - fh * 0.9, r.position.y + fh * 0.5)
	var roxo := Color.html(dados.faixa.cebola)
	roxo.a = a
	draw_circle(selo, fh * 0.75, roxo)
	draw_circle(selo, fh * 0.55, Color(0.96, 0.93, 0.82, a), false, 2.0)
	var ft := int(fh * 0.62)
	draw_string(fonte, Vector2(r.position.x + 34, r.position.y + fh * 0.5 + ft * 0.36), dados.faixa.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, ft, Color(0.08, 0.08, 0.1, a))
	# o decreto, em até três linhas
	var tt := int(clampf(w / 25.0, 12.0, 17.0))
	draw_multiline_string(letra, Vector2(r.position.x + 34, r.position.y + fh + tt * 1.35), d.texto, HORIZONTAL_ALIGNMENT_LEFT, w - 64, tt, 3, Color(0.1, 0.1, 0.16, a))
	# carimbo, um pouco depois
	if d.t > 0.35:
		var k := maxf(0.0, 1.0 - (d.t - 0.35) / 0.1)
		var ct := int(h * 0.26)
		var texto: String = dados.carimbo
		var cw := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, ct).x + 24
		draw_set_transform(d.em * tam + Vector2(w * 0.18, h * 0.2).rotated(d.giro) * pop, d.giro - 0.32, Vector2.ONE * pop * (1.0 + 0.8 * k))
		var vermelho := Color(0.82, 0.08, 0.1, 0.85 * a)
		draw_rect(Rect2(-cw / 2, -ct * 0.7, cw, ct * 1.4), vermelho, false, 4.0)
		draw_rect(Rect2(-cw / 2 + 5, -ct * 0.7 + 5, cw - 10, ct * 1.4 - 10), vermelho, false, 1.5)
		draw_string(fonte, Vector2(-cw / 2 + 12, ct * 0.36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, ct, vermelho)
	# eco do discurso, se espalhando em cima do papel
	draw_set_transform(Vector2(d.em.x * tam.x, d.em.y * tam.y - h * 0.9), 0.0, Vector2.ONE)
	for i in 3:
		var e := fmod(d.t * 0.8 + i / 3.0, 1.0)
		var et := int(18 + e * 30)
		var ec := Color(0.95, 0.85, 1.0, (1.0 - e) * 0.55 * a)
		var ew := fonte.get_string_size(d.eco, HORIZONTAL_ALIGNMENT_LEFT, -1, et).x
		draw_string(fonte, Vector2(-ew / 2, -e * 40.0), d.eco, HORIZONTAL_ALIGNMENT_LEFT, -1, et, ec)
	draw_set_transform(Vector2.ZERO)

# ---------- vultos ----------

func _vultos(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var p := jogo.jogador
	_prox_vulto -= dt
	if _prox_vulto <= 0.0 and cam and _forca > 0.6:
		_prox_vulto = randf_range(0.7, 1.4)
		if vultos.size() < VULTOS:
			_novo_vulto(cam, p)
	for v: Node3D in vultos.duplicate():
		if not is_instance_valid(v):
			vultos.erase(v)
			continue
		var vida: Array = _vida_vulto[v]
		vida[0] -= dt
		if cam and not vida[1]:
			var para := v.global_position + Vector3(0, 1.2, 0) - cam.global_position
			var frente := -cam.global_basis.z
			if para.normalized().angle_to(frente) < OLHOU:  # olhou: some
				vida[1] = true
				vida[0] = minf(vida[0], 0.18)
				vultos_vistos += 1
		var a := clampf(vida[0] / 0.18, 0.0, 1.0) if vida[1] else clampf(minf(2.6 - vida[0], vida[0]) / 0.3, 0.0, 1.0)
		v.get_meta("mat").albedo_color.a = 0.82 * a
		if p:
			v.rotation.y = atan2(p.global_position.x - v.global_position.x, p.global_position.z - v.global_position.z)
		if vida[0] <= 0.0:
			vultos.erase(v)
			_vida_vulto.erase(v)
			v.queue_free()

func _novo_vulto(cam: Camera3D, p: Personagem) -> void:
	## Um inspetor escuro no canto do olho, em pé no chão.
	var frente := -cam.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var lado := 1.0 if randf() < 0.5 else -1.0
	var dir := frente.rotated(Vector3.UP, lado * randf_range(0.6, 0.85))
	var q := p.global_position + dir * randf_range(6.0, 12.0)
	var ss := jogo.get_world_3d().direct_space_state
	var chao := ss.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 2.5, 0), q - Vector3(0, 4.0, 0), 1))
	if chao.is_empty():
		return
	if not _inspetor:
		_inspetor = load("res://assets/bonecos/inspetor.glb")
	var v: Node3D = _inspetor.instantiate()
	for c in v.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()  # vulto não tem corpo
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.03, 0.0, 0.05, 0.0)
	for n: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: AnimationPlayer in v.find_children("*", "AnimationPlayer", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED  # parado, em pé: só a silhueta
	v.set_meta("mat", m)
	v.set_meta("vulto", true)
	v.scale = Vector3.ONE * 0.78
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	jogo.add_child(v)
	v.global_position = chao.position
	v.add_to_group("vultos")
	_vida_vulto[v] = [2.6, false]
	vultos.append(v)
	vultos_feitos += 1
