class_name Navegador
extends Control
## Mexe nos menus sem mouse: a alavanca ou a cruz do controle anda de botão em botão, com um contorno em volta
## do escolhido, e o A aperta. Serve para qualquer coisa dentro de "raiz": Button, HSlider, LineEdit e
## a linha clicável das páginas, que traz o que faz no meta "clique". No campo de texto, abre um teclado de números.

var raiz: Node
var rola: ScrollContainer
var em: Control
var _ult := Vector2.ZERO      ## onde estava: a página refeita volta para o mesmo lugar
var _teclado: PanelContainer
var _campo: LineEdit

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func nova(r: Node) -> void:
	fechar_teclado()
	raiz = r
	em = null

func paradas() -> Array:
	## Tudo em que dá para parar.
	var de: Node = _teclado if _teclado else raiz
	if not is_instance_valid(de):
		return []
	return de.find_children("*", "Control", true, false).filter(func(c: Control):
		return c.is_visible_in_tree() and not c.is_queued_for_deletion() and (c is Button and not c.disabled or c is HSlider or c is LineEdit or c.has_meta("clique")))

func _meio(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _garantir() -> void:
	if is_instance_valid(em) and not em.is_queued_for_deletion() and em.is_visible_in_tree():
		return
	em = null
	for c: Control in paradas():
		if not em or _meio(c).distance_to(_ult) < _meio(em).distance_to(_ult):
			em = c

func andar(d: Vector2) -> void:
	_garantir()
	if not em:
		if rola:
			rola.scroll_vertical += int(d.y * 70.0)  # página só de ler: rola
		return
	if em is HSlider and d.x != 0.0:
		em.value += em.step * d.x
		return
	var melhor: Control = null
	var nota := INF
	var o := _meio(em)
	for c: Control in paradas():
		var v := _meio(c) - o
		if c == em or v.dot(d) < 6.0 or d.x != 0.0 and absf(v.y) > 16.0:
			continue
		var n := absf(v.dot(d)) * 10.0 + absf(v.dot(d.orthogonal()))  # primeiro a linha mais perto, depois a coluna
		if n < nota:
			nota = n
			melhor = c
	if melhor:
		em = melhor
		_ult = _meio(em)
		if rola and rola.is_ancestor_of(em):
			rola.ensure_control_visible(em)
	elif rola and d.y < 0.0:
		rola.scroll_vertical = 0

func apertar() -> void:
	_garantir()
	if not em:
		return
	_ult = _meio(em)
	if em is LineEdit:
		_abrir_teclado(em)
	elif em is Button:
		if em.toggle_mode:
			em.button_pressed = true
		em.pressed.emit()
	elif em.has_meta("clique"):
		(em.get_meta("clique") as Callable).call()

func _abrir_teclado(campo: LineEdit) -> void:
	_campo = campo
	_teclado = PanelContainer.new()
	var letras := campo.has_meta("letras")
	_teclado.add_theme_stylebox_override("panel", Estilo.caixa(Color(Estilo.ESCURO, 0.98), 12, 14, Estilo.AMARELO))
	add_child(_teclado)
	_teclado.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_teclado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_teclado.grow_vertical = Control.GROW_DIRECTION_BOTH
	var g := GridContainer.new()
	g.columns = 7 if letras else 3
	_teclado.add_child(g)
	for t in (Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")) if letras else ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0"]) + ["Apaga", "Pronto"]:
		var b := Button.new()
		b.text = t
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(76, 44)
		b.pressed.connect(func():
			if t == "Pronto":
				fechar_teclado()
				if letras:
					campo.text_submitted.emit(campo.text)
			else:
				_campo.text = _campo.text.left(-1) if t == "Apaga" else _campo.text + t)
		g.add_child(b)
	em = null
	_ult = get_global_rect().get_center()

func fechar_teclado() -> bool:
	if not _teclado:
		return false
	_teclado.queue_free()
	_teclado = null
	em = _campo if is_instance_valid(_campo) else null
	return true

func _process(_dt: float) -> void:
	if is_visible_in_tree() and Controles.no_controle:
		_garantir()
	queue_redraw()

func _draw() -> void:
	if not Controles.no_controle or not is_instance_valid(em) or not em.is_visible_in_tree():
		return
	var r := get_global_transform().affine_inverse() * em.get_global_rect()
	draw_style_box(Estilo.caixa(Color(Estilo.AMARELO, 0.10), 9, 0, Estilo.AMARELO), r.grow(3.0))
