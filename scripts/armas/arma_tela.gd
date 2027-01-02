class_name ArmaTela
extends Control
## O que as armas põem na tela: o cantinho com munição, a mira que abre e a roda de escolha.
## E, no mundo, o arco do que se vai arremessar.

const PONTOS := 26
const LADO := 84.0              ## do quadrado do símbolo da arma

var tela: Tela
var caixa := Control.new()      ## o símbolo da arma, no canto de cima à esquerda
var _arco: MultiMeshInstance3D
var _queda: MeshInstance3D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.draw.connect(_desenha_caixa)
	draw.connect(_desenha)
	_arco = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Enfeite.bola(0.05)
	mm.instance_count = PONTOS
	_arco.multimesh = mm
	_arco.material_override = Enfeite.cor(Color(1.0, 0.80, 0.25, 0.95))
	_queda = MeshInstance3D.new()
	_queda.mesh = Enfeite.roda(0.16, 0.22)
	_queda.material_override = Enfeite.cor(Color(Estilo.AMARELO, 0.85))
	for n: GeometryInstance3D in [_arco, _queda]:
		n.visible = false
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		tela.jogo.armas.add_child(n)
	(_arco as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-4000, -200, -4000), Vector3(8000, 600, 8000))

func _process(_dt: float) -> void:
	if not tela.jogo.armas:
		return
	var p := tela.jogo.jogador
	var id := na_mao()
	caixa.custom_minimum_size = Vector2(LADO, LADO + 20.0)
	caixa.queue_redraw()
	queue_redraw()
	var d: Dictionary = Armas.tabela.get(id, {})
	var mostra: bool = d.get("uso", "") == "arremesso" and p.mirando and p.comando.mirar and visible
	_arco.visible = mostra
	_queda.visible = mostra
	if mostra:
		_traca(p, d)

func na_mao() -> String:
	var p := tela.jogo.jogador
	return Partida.bolsa(p).mao if tela.jogo.armas.pode(p) else ""

func _traca(p: Personagem, d: Dictionary) -> void:
	## O mesmo cálculo de quem voa, um passo por ponto, até bater em alguma coisa.
	var a := tela.jogo.armas
	var o := a.sai_da_mao(p)
	var v := Armas.arco(o, a.alvo(p), d.forca)
	var fora := Armas.amigos(p)
	var mm := _arco.multimesh
	var passo := 0.03
	var n := 0
	var fim := o
	var normal := Vector3.UP
	for k in 150:
		v.y -= Armas.PESO * passo
		var h := Armas.raio(a, fim, fim + v * passo, fora)
		fim = h.em
		normal = h.normal
		if n < PONTOS and k % 2 == 1 and k > 2:
			mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.55, n / float(PONTOS))), fim))
			n += 1
		if h.quem:
			break
	mm.visible_instance_count = n
	_queda.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)) if normal.dot(Vector3.UP) > -0.99 else Basis(), fim + normal * 0.03)

func _desenha_caixa() -> void:
	## O símbolo do que está na mão (o punho, sem arma) e, embaixo, pente e reserva.
	var id := na_mao()
	var r := Rect2(0, 0, LADO, LADO)
	caixa.draw_style_box(Estilo.caixa(Color(0.03, 0.035, 0.045, 0.62), 12, 0), r)
	if id == "":
		_punho(caixa, r.get_center())
		return
	var p := tela.jogo.jogador
	var d: Dictionary = Armas.tabela[id]
	var i: Dictionary = Partida.bolsa(p).itens[id]
	var e := tela.jogo.armas._estado(p)
	_figura(caixa, id, r.grow(-6.0))
	if e.recarga > 0.0:
		caixa.draw_rect(Rect2(8, LADO - 8, LADO - 16, 3), Color(1, 1, 1, 0.2))
		caixa.draw_rect(Rect2(8, LADO - 8, (LADO - 16) * (1.0 - e.recarga / d.recarga), 3), Estilo.AMARELO)
	if Armas.tem_municao(d):
		var agora := int(i.pente) if int(d.pente) > 0 else int(i.reserva)
		var t := "%d-%d" % [agora, i.reserva] if int(d.pente) > 0 else str(agora)
		Estilo.escrever(caixa, Vector2(LADO / 2, LADO + 11), t, 15, Estilo.VERMELHO if agora == 0 else Estilo.CLARO, 6)

func _punho(c: Control, o: Vector2) -> void:
	## Mãos vazias: um punho fechado de frente, quatro dedos e o polegar por cima.
	var pele := Estilo.caixa(Color8(238, 190, 146), 6, 0, Estilo.ESCURO)
	c.draw_style_box(pele, Rect2(o + Vector2(-14, 8), Vector2(30, 24)))
	c.draw_style_box(pele, Rect2(o + Vector2(-25, -18), Vector2(50, 36)))
	for k in 4:
		c.draw_style_box(pele, Rect2(o + Vector2(-26 + k * 13, -24), Vector2(14, 28)))
	c.draw_style_box(pele, Rect2(o + Vector2(-27, 1), Vector2(35, 14)))

func _figura(c: Control, id: String, r: Rect2) -> void:
	var f := ArmaModelo.icone(id)
	var t := f.get_size() * minf(r.size.x / f.get_width(), r.size.y / f.get_height()) * 0.92
	c.draw_style_box(Estilo.caixa(Color(1, 1, 1, 0.16), 7, 0), r)  # arma preta em painel preto some
	c.draw_texture_rect(f, Rect2(r.get_center() - t / 2, t), false)

func _desenha() -> void:
	var p := tela.jogo.jogador
	var id := na_mao()
	if p.carro and p.carro.jocar and p.carro.motorista == p:  # o canhão do Jocar: um círculo que fecha quando recarrega
		var c := size / 2.0
		draw_circle(c, 3.0, Estilo.ESCURO, true, -1.0, true)
		draw_circle(c, 2.0, Estilo.CLARO, true, -1.0, true)
		draw_arc(c, 17.0, 0, TAU, 32, Color(Estilo.ESCURO, 0.5), 4.0, true)
		draw_arc(c, 17.0, -PI / 2, -PI / 2 + TAU * (1.0 - p.carro.jocar.espera / Jocar.RECARGA), 32, Color(1.0, 0.62, 0.22), 2.2, true)
	if tela.jogo.local.roda:
		_desenha_roda()
	elif id != "" and Armas.tabela[id].uso != "pancada" and p.mirando:
		_desenha_mira(p, Armas.tabela[id])

func abertura(p: Personagem) -> float:
	## Do meio até o traço, em pixels: o cone do tiro visto pela câmera.
	var cam := tela.jogo.local.camera
	return tan(deg_to_rad(tela.jogo.armas.espalha(p))) / tan(deg_to_rad(cam.fov / 2.0)) * size.y / 2.0 + 4.0

func _desenha_mira(p: Personagem, d: Dictionary) -> void:
	var c := size / 2.0
	var acerto: float = tela.jogo.armas._estado(p).acerto
	if d.uso == "arremesso":
		draw_circle(c, 4.0, Estilo.ESCURO, true, -1.0, true)
		draw_circle(c, 2.6, Estilo.CLARO, true, -1.0, true)
	else:
		var a := abertura(p)
		for k in 4:
			var n := Vector2.RIGHT.rotated(k * PI / 2)
			draw_line(c + n * (a - 1.0), c + n * (a + 11.0), Color(Estilo.ESCURO, 0.85), 5.0, true)
			draw_line(c + n * a, c + n * (a + 10.0), Estilo.CLARO, 2.2, true)
		draw_circle(c, 1.6, Estilo.CLARO, true, -1.0, true)
	if acerto > 0.0:
		for k in 4:
			var n := Vector2.RIGHT.rotated(k * PI / 2 + PI / 4)
			draw_line(c + n * 7.0, c + n * 15.0, Color(Estilo.VERMELHO, clampf(acerto * 5.0, 0.0, 1.0)), 3.0, true)

func _desenha_roda() -> void:
	var p := tela.jogo.jogador
	var b := Partida.bolsa(p)
	var l := ["mao"] + Armas.lista(b)
	var c := size / 2.0
	var mira := tela.jogo.local.roda_mira
	var qual: String = Armas.na_roda(b, mira) if mira.length() > 20.0 else (b.mao if b.mao != "" else "mao")
	var fora := 205.0
	draw_circle(c, fora, Color(Estilo.PAINEL, 0.82), true, -1.0, true)
	draw_arc(c, fora, 0, TAU, 72, Color(1, 1, 1, 0.25), 2.0, true)
	var fatia := TAU / l.size()
	for k in l.size():
		var a := -PI / 2 + k * fatia
		var em := c + Vector2.from_angle(a) * 148.0
		if l[k] == qual:
			draw_arc(c, 148.0, a - fatia * 0.47, a + fatia * 0.47, 24, Color(Estilo.AMARELO, 0.28), 108.0, true)
			draw_arc(c, fora - 3.0, a - fatia * 0.47, a + fatia * 0.47, 24, Estilo.AMARELO, 6.0, true)
		if l[k] == "mao":
			Estilo.escrever(self, em, "mãos", 17, Estilo.CLARO, 6)
			continue
		_figura(self, l[k], Rect2(em - Vector2(41, 26), Vector2(82, 42)))
		var d: Dictionary = Armas.tabela[l[k]]
		if Armas.tem_municao(d):
			Estilo.escrever(self, em + Vector2(0, 26), PainelArmas.quanto_tem(d, b.itens[l[k]]), 12, Estilo.CINZA, 5)
	draw_circle(c, 88.0, Color(Estilo.ESCURO, 0.9), true, -1.0, true)
	var nome: String = "Mãos vazias" if qual == "mao" else Armas.tabela[qual].nome
	var linhas := nome.split(" ")
	var meio := ceili(linhas.size() / 2.0)
	if linhas.size() < 3:
		Estilo.escrever(self, c, nome, 16, Estilo.AMARELO)
	else:
		Estilo.escrever(self, c - Vector2(0, 11), " ".join(linhas.slice(0, meio)), 16, Estilo.AMARELO)
		Estilo.escrever(self, c + Vector2(0, 11), " ".join(linhas.slice(meio)), 16, Estilo.AMARELO)
