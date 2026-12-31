class_name PainelArmas
extends CanvasLayer
## O que o vendedor mostra: a lista à esquerda, a arma escolhida à direita. Mouse, ou setas e Enter.

var armas: Armas
var fregues: Personagem
var escolhida := ""
var _fundo := ColorRect.new()
var _lista := VBoxContainer.new()
var _linhas := {}            ## arma -> botão
var _tem := {}               ## arma -> rótulo do preço
var _grana: Label
var _nome: Label
var _jeito: Label
var _tipo: Label
var _bolso: Label
var _recado: Label
var _figura := TextureRect.new()
var _medidas := Control.new()
var _compra: Button
var _municao: Button

const MEDIDAS := ["Estrago", "Alcance", "Pressa", "Barulho"]

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fundo.color = Color(0, 0, 0, 0.55)
	_fundo.theme = Estilo.tema()
	_fundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_fundo)
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var meio := CenterContainer.new()
	_fundo.add_child(meio)
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.caixa(Color(Estilo.PAINEL, 0.97), 14, 22))
	meio.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	painel.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := Estilo.rotulo("Armas e Pesca do Mandrake", 24, Estilo.AMARELO, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	_grana = Estilo.rotulo("", 22, Estilo.VERDE, true)
	topo.add_child(_grana)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	_lista.add_theme_constant_override("separation", 4)
	_lista.custom_minimum_size.x = 400
	h.add_child(_lista)
	for id in Armas.ordem:
		_linha(id)
	h.add_child(_detalhe())
	_recado = Estilo.rotulo("", 15, Estilo.CINZA)
	v.add_child(_recado)

func _linha(id: String) -> void:
	var d: Dictionary = Armas.tabela[id]
	var b := Button.new()
	b.custom_minimum_size.y = 40
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(escolher.bind(id))
	_lista.add_child(b)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	var f := TextureRect.new()
	f.texture = ArmaModelo.icone(id)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.custom_minimum_size = Vector2(64, 30)
	h.add_child(f)
	var n := Estilo.rotulo(d.nome, 16)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	var p := Estilo.rotulo("", 15, Estilo.CLARO, true)
	h.add_child(p)
	for q in h.get_children():
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linhas[id] = b
	_tem[id] = p

func _detalhe() -> Control:
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", Estilo.caixa(Color(1, 1, 1, 0.05), 10, 18))
	caixa.custom_minimum_size = Vector2(400, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	caixa.add_child(v)
	_figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figura.custom_minimum_size = Vector2(364, 150)
	v.add_child(_figura)
	_nome = Estilo.rotulo("", 22, Estilo.CLARO, true)
	v.add_child(_nome)
	_tipo = Estilo.rotulo("", 13, Estilo.AMARELO)
	v.add_child(_tipo)
	_jeito = Estilo.rotulo("", 15, Estilo.CINZA)
	_jeito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_jeito.custom_minimum_size = Vector2(364, 42)
	v.add_child(_jeito)
	_medidas.custom_minimum_size = Vector2(364, 84)
	_medidas.draw.connect(_desenha_medidas)
	v.add_child(_medidas)
	_bolso = Estilo.rotulo("", 15)
	v.add_child(_bolso)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	v.add_child(h)
	_compra = _botao(h, comprar)
	_municao = _botao(h, comprar_municao)
	return caixa

func _botao(pai: Node, faz: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(177, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(faz)
	pai.add_child(b)
	return b

func aberto() -> bool:
	return visible

func abrir(p: Personagem) -> void:
	if not Partida.cena == "" or visible:
		return
	fregues = p
	visible = true
	get_tree().paused = true
	armas.jogo.tela._hud.visible = false
	_recado.text = "Setas escolhem, Enter compra, M leva munição, Esc sai."
	_recado.modulate = Color.WHITE
	escolher(escolhida if escolhida != "" else Armas.ordem[0])
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func fechar() -> void:
	visible = false
	get_tree().paused = false
	armas.jogo.tela._hud.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(e: InputEvent) -> void:
	if not visible or not e is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # com a loja aberta, nenhuma tecla chega ao jogo
	if not e.pressed:
		return
	var i: int = Armas.ordem.find(escolhida)
	if e.is_action("frente"):
		escolher(Armas.ordem[posmod(i - 1, Armas.ordem.size())])
	elif e.is_action("tras"):
		escolher(Armas.ordem[posmod(i + 1, Armas.ordem.size())])
	elif e.echo:
		return
	elif e.is_action("soltar_mouse") or e.is_action("usar"):
		fechar()
	elif e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		comprar()
	elif e.physical_keycode == KEY_M:
		comprar_municao()

func escolher(id: String) -> void:
	escolhida = id
	_atualizar()

func comprar() -> void:
	_responder(armas.comprar(fregues, escolhida), "Negócio fechado. Roda do mouse troca de arma, botão direito mira, esquerdo usa.")

func comprar_municao() -> void:
	_responder(armas.comprar_municao(fregues, escolhida), "Mais %s no bolso." % Armas.tabela[escolhida].municao.trim_prefix("% de "))

func _responder(erro: String, certo: String) -> void:
	_recado.text = erro if erro != "" else certo
	_recado.modulate = Color(1.0, 0.62, 0.52) if erro != "" else Color(0.72, 1.0, 0.76)
	if erro != "":
		armas.jogo.sons.tocar("vazio", 0.4, 0.7)
	_atualizar()

static func quanto_tem(d: Dictionary, i: Dictionary) -> String:
	if not Armas.tem_municao(d):
		return "não gasta"
	return "%d + %d" % [i.pente, i.reserva] if int(d.pente) > 0 else "%d" % i.reserva

func _atualizar() -> void:
	var b := Partida.bolsa(fregues)
	_grana.text = Estilo.dinheiro(Partida.dinheiro)
	for id in Armas.ordem:
		var dele: Dictionary = Armas.tabela[id]
		var tem: bool = b.itens.has(id)
		_tem[id].text = quanto_tem(dele, b.itens[id]) if tem else Estilo.dinheiro(int(dele.preco))
		_tem[id].add_theme_color_override("font_color", Estilo.VERDE if tem else (Estilo.CLARO if Partida.dinheiro >= int(dele.preco) else Estilo.CINZA))
		for e in ["normal", "hover"]:
			_linhas[id].add_theme_stylebox_override(e, Estilo.caixa(Color(Estilo.AMARELO, 0.2) if id == escolhida else Color(1, 1, 1, 0.16 if e == "hover" else 0.06), 7, 8, Estilo.AMARELO if id == escolhida else Color.TRANSPARENT))
	var d: Dictionary = Armas.tabela[escolhida]
	_figura.texture = ArmaModelo.icone(escolhida)
	_nome.text = d.nome
	_tipo.text = "De fogo. Não entra no colégio." if d.tipo == "fogo" else "De zoeira. Entra em qualquer lugar."
	_tipo.add_theme_color_override("font_color", Estilo.VERMELHO if d.tipo == "fogo" else Estilo.VERDE)
	_jeito.text = d.jeito
	var tem: bool = b.itens.has(escolhida)
	_bolso.text = "Você tem: %s%s" % [quanto_tem(d, b.itens[escolhida]), " " + d.municao if Armas.tem_municao(d) else ""] if tem else "Você ainda não tem."
	_compra.text = "Já é sua" if tem else "Comprar  %s" % Estilo.dinheiro(int(d.preco))
	_compra.disabled = tem
	_municao.visible = Armas.tem_municao(d)
	_municao.text = "+%d  %s" % [d.pacote, Estilo.dinheiro(int(d.preco_pacote))]
	_municao.disabled = not tem or int(b.itens[escolhida].reserva) >= int(d.reserva)
	for q in [[_compra, Partida.dinheiro >= int(d.preco)], [_municao, Partida.dinheiro >= int(d.preco_pacote)]]:
		q[0].add_theme_color_override("font_color", Estilo.CLARO if q[1] else Color(1.0, 0.62, 0.52))
		q[0].add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	_medidas.queue_redraw()

func _desenha_medidas() -> void:
	if escolhida == "":
		return
	var d: Dictionary = Armas.tabela[escolhida]
	var v := [d.dano * d.get("chumbos", 1) / 8.0, d.alcance / 95.0, clampf(0.16 / d.cadencia, 0.08, 1.0), d.barulho / 70.0]
	for k in 4:
		var y := k * 21.0 + 8.0
		_medidas.draw_string(Estilo.letra, Vector2(0, y + 5), MEDIDAS[k], HORIZONTAL_ALIGNMENT_LEFT, 90, 14, Estilo.CINZA)
		var larg := _medidas.size.x - 90.0
		_medidas.draw_style_box(Estilo.caixa(Color(1, 1, 1, 0.12), 4, 0), Rect2(90, y - 4, larg, 8))
		_medidas.draw_style_box(Estilo.caixa(Estilo.AMARELO if k < 3 else Estilo.VERMELHO, 4, 0), Rect2(90, y - 4, maxf(8.0, larg * clampf(v[k], 0.03, 1.0)), 8))
