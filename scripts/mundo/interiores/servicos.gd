class_name Servicos
extends CanvasLayer
## O painel dos balcões e o que cada compra faz. Os preços estão em dados/servicos.json e o dinheiro, em
## Partida. Com o painel aberto o jogo inteiro para, como no mapa: missão com relógio não perde nem ganha.
## Mouse, ou setas e Enter; E e Esc saem.

static var dados := {}

var inter: Interiores
var fregues: Personagem
var lugar: Lugar
var qual := ""                 ## a chave em dados/servicos.json
var escolhido := 0
var _ao_escolher: Callable     ## só na oficina: o que fazer com a cor
var _opcoes: Array = []
var _fundo := ColorRect.new()
var _titulo := Estilo.rotulo("", 24, Estilo.AMARELO, true)
var _grana := Estilo.rotulo("", 22, Estilo.VERDE, true)
var _fala := Estilo.rotulo("", 15, Estilo.CINZA)
var _lista := VBoxContainer.new()
var _nome := Estilo.rotulo("", 22, Estilo.CLARO, true)
var _jeito := Estilo.rotulo("", 16, Estilo.CINZA)
var _amostra := Panel.new()
var _compra := Button.new()
var _recado := Estilo.rotulo("", 15, Estilo.CINZA)

static func carregar() -> Dictionary:
	if dados.is_empty():
		dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/servicos.json"))
	return dados

func _ready() -> void:
	carregar()
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fundo.color = Color(0, 0, 0, 0.5)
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
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_titulo)
	topo.add_child(_grana)
	v.add_child(_fala)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	_lista.add_theme_constant_override("separation", 5)
	_lista.custom_minimum_size.x = 360
	h.add_child(_lista)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", Estilo.caixa(Color(1, 1, 1, 0.05), 10, 18))
	caixa.custom_minimum_size = Vector2(340, 190)
	h.add_child(caixa)
	var q := VBoxContainer.new()
	q.add_theme_constant_override("separation", 10)
	caixa.add_child(q)
	_amostra.custom_minimum_size = Vector2(300, 90)
	q.add_child(_amostra)
	q.add_child(_nome)
	_jeito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_jeito.custom_minimum_size = Vector2(300, 66)
	q.add_child(_jeito)
	_compra.custom_minimum_size = Vector2(300, 46)
	_compra.focus_mode = Control.FOCUS_NONE
	_compra.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_compra.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_compra.pressed.connect(comprar)
	q.add_child(_compra)
	v.add_child(_recado)

func aberto() -> bool:
	return visible

func abrir(p: Personagem, l: Lugar, chave: String, ao_escolher := Callable()) -> void:
	if Partida.cena != "" or visible or p.vida <= 0.0:
		return
	fregues = p
	lugar = l
	qual = chave
	_ao_escolher = ao_escolher
	var d: Dictionary = dados[chave]
	_opcoes = d.itens if d.has("itens") else d.cores.map(func(c): return {"nome": c[0], "preco": d.preco, "cor": c[1], "jeito": "Pintura nova, lataria desamassada, pneu cheio e a inspetoria sem saber de nada."})
	_titulo.text = d.titulo
	_fala.text = d.fala
	_recado.text = "Setas escolhem, Enter paga, Esc sai."
	_recado.modulate = Color.WHITE
	for b in _lista.get_children():
		_lista.remove_child(b)
		b.queue_free()
	for i in _opcoes.size():
		_linha(i)
	_amostra.visible = not d.has("itens")
	visible = true
	get_tree().paused = true
	inter.jogo.tela._hud.visible = false
	escolher(clampi(escolhido, 0, _opcoes.size() - 1) if d.has("cores") else 0)
	_atendente(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _atendente(sim: bool) -> void:
	for a in lugar.find_children("*", "AtendenteLugar", false, false):
		a.falando = sim

func _linha(i: int) -> void:
	var o: Dictionary = _opcoes[i]
	var b := Button.new()
	b.custom_minimum_size.y = 34 if o.has("cor") else 44
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(escolher.bind(i))
	_lista.add_child(b)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	if o.has("cor"):
		var c := Panel.new()
		c.custom_minimum_size = Vector2(34, 18)
		c.add_theme_stylebox_override("panel", Estilo.caixa(Color(o.cor), 5, 0, Color(1, 1, 1, 0.35)))
		h.add_child(c)
	var n := Estilo.rotulo(o.nome + (" (%d de 3)" % Partida.treino[o.tipo] if o.get("faz", "") == "treino" else "") + _guardado(o), 16)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	if not o.has("cor") or o.has("faz"):  # a cor da oficina não tem preço por linha; o boné tem
		h.add_child(Estilo.rotulo(Estilo.dinheiro(preco(o)) if preco(o) > 0 else ("instalado" if o.faz == "peca" else "grátis" if o.faz == "visual" else "no máximo"), 15, Estilo.CLARO, true))
	for q in h.get_children() + [h]:
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE

func fechar() -> void:
	visible = false
	get_tree().paused = false
	_atendente(false)
	inter.jogo.tela._hud.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(e: InputEvent) -> void:
	if not visible or not e is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # com o painel aberto, nenhuma tecla chega ao jogo
	if not e.pressed:
		return
	if e.is_action("frente"):
		escolher(posmod(escolhido - 1, _opcoes.size()))
	elif e.is_action("tras"):
		escolher(posmod(escolhido + 1, _opcoes.size()))
	elif e.echo:
		return
	elif e.is_action("soltar_mouse") or e.is_action("usar"):
		fechar()
	elif e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		comprar()

func escolher(i: int) -> void:
	escolhido = i
	var o: Dictionary = _opcoes[i]
	_grana.text = Estilo.dinheiro(Partida.dinheiro)
	_nome.text = o.nome
	_jeito.text = o.jeito
	_compra.text = "Pagar  %s" % Estilo.dinheiro(preco(o)) if preco(o) > 0 or o.has("cor") and not o.has("faz") else ("Tirar" if o.get("faz", "") == "visual" else "Já tem")
	_compra.add_theme_color_override("font_color", Estilo.CLARO if Partida.dinheiro >= preco(o) else Color(1.0, 0.62, 0.52))
	if o.has("cor"):
		_amostra.add_theme_stylebox_override("panel", Estilo.caixa(Color(o.cor), 10, 0, Color(1, 1, 1, 0.25)))
	for k in _lista.get_child_count():
		for e in ["normal", "hover"]:
			(_lista.get_child(k) as Button).add_theme_stylebox_override(e, Estilo.caixa(Color(Estilo.AMARELO, 0.2) if k == i else Color(1, 1, 1, 0.16 if e == "hover" else 0.06), 7, 8, Estilo.AMARELO if k == i else Color.TRANSPARENT))

func comprar() -> void:
	var o: Dictionary = _opcoes[escolhido]
	var erro := ""
	if _ao_escolher.is_valid():
		erro = _ao_escolher.call(o)
		if erro == "":
			fechar()
			return
	else:
		erro = vender(fregues, o)
		if erro == "":  # o que já se tem aparece do lado do nome (nível, cargas, instalado)
			for b in _lista.get_children():
				_lista.remove_child(b)
				b.queue_free()
			for i in _opcoes.size():
				_linha(i)
	_recado.text = erro if erro != "" else "Negócio fechado. " + _efeito(o)
	_recado.modulate = Color(1.0, 0.62, 0.52) if erro != "" else Color(0.72, 1.0, 0.76)
	if erro != "":
		inter.jogo.sons.tocar("vazio", 0.4, 0.7)
	escolher(escolhido)

static func _efeito(o: Dictionary) -> String:
	match o.faz:
		"curar": return "Todo mundo de pé." if o.get("turma", false) else "Já dá para correr de novo."
		"folego": return "%d segundos sem cansar." % int(o.dura)
		"arma": return "Está no bolso. Roda do mouse troca."
		"ficha": return "A inspetoria acha que você é outra pessoa."
		"hora": return "Já são %02dh." % int(Rotina.hora)
		"treino": return "Nível %d de 3 para a turma toda." % Partida.treino[o.tipo]
		"visual": return "Ficou no jeito. O espelho está ali." if o.get("peca", "") != "tirar" else "De volta ao de sempre."
		"nitro": return "%d cargas guardadas. Shift dirigindo." % Partida.nitro
		"peca": return "Instalado. Vale em qualquer carro que a turma pegar."
	return ""

static func _guardado(o: Dictionary) -> String:
	## O que a turma já tem da autopeças, do lado do nome.
	if o.get("faz", "") == "nitro":
		return " (%d de %d)" % [Partida.nitro, int(o.maximo)]
	return ""

static func preco(o: Dictionary) -> int:
	## Treino dobra de preço a cada nível; no terceiro acabou. O resto tem preço fixo.
	if o.get("faz", "") == "treino":
		var n: int = Partida.treino[o.tipo]
		return 0 if n >= 3 else int(o.preco) * (1 << n)
	if o.get("faz", "") == "peca" and Partida.pecas.get(o.peca, false):
		return 0
	return int(o.preco)

# ---------- o que se paga ----------

func cobrar(preco: int) -> String:
	## Tira o dinheiro e guarda. Devolve o que deu errado, ou vazio.
	if Partida.dinheiro < preco:
		return "Faltam %s. Fiado só amanhã." % Estilo.dinheiro(preco - Partida.dinheiro)
	Partida.dinheiro -= preco
	Partida._guardar()
	inter.jogo.sons.tocar("compra", 0.5)
	return ""

func turma_de(p: Personagem) -> Array:
	## Quem come junto: os jogadores e os amigos por perto.
	return p.get_tree().get_nodes_in_group("personagens").filter(func(x): return x == p or x.global_position.distance_to(p.global_position) < 30.0)

func vender(p: Personagem, o: Dictionary) -> String:
	## Confere antes se adianta alguma coisa: ninguém paga à toa.
	var jogo := inter.jogo
	match o.faz:
		"curar":
			var quem := turma_de(p) if o.get("turma", false) else [p]
			if quem.all(func(x): return x.vida >= 100.0 or x.vida <= 0.0):
				return "Ninguém aqui está machucado. Volte com fome." if quem.size() > 1 else "Você está inteiro. Volte com fome."
			var erro := cobrar(int(o.preco))
			if erro == "":
				for x: Personagem in quem:
					if x.vida > 0.0:
						x.vida = minf(100.0, x.vida + float(o.vida))
						x.folego = 100.0
			return erro
		"folego":
			var erro := cobrar(int(o.preco))
			if erro == "":
				p.folego = 100.0
				p.efeitos.por("folego", float(o.dura))
			return erro
		"arma":
			var d: Dictionary = Armas.tabela[o.arma]
			if jogo.armas.tem(p, o.arma) and int(Partida.bolsa(p).itens[o.arma].reserva) >= int(d.reserva):
				return "Não cabe mais no bolso."
			var erro := cobrar(int(o.preco))
			if erro == "":
				jogo.armas.dar(p, o.arma)
				Partida._guardar()
			return erro
		"ficha":
			if Partida.procurado <= 0.0:
				return "Sua ficha está limpa. Estranho."
			var erro := cobrar(int(o.preco))
			if erro == "":
				Partida.procurado = maxf(0.0, ceilf(Partida.procurado) - float(o.estrelas))
			return erro
		"treino":
			if Partida.treino[o.tipo] >= 3:
				return "Esse treino já está no máximo. Mais que isso, só atleta."
			var erro := cobrar(preco(o))
			if erro == "":
				Partida.treino[o.tipo] += 1
				Partida._guardar()
			return erro
		"nitro":
			if Partida.nitro + int(o.cargas) > int(o.maximo):
				return "Cabem só %d garrafinhas no porta-malas. Gasta umas primeiro." % int(o.maximo)
			var erro := cobrar(int(o.preco))
			if erro == "":
				Partida.nitro += int(o.cargas)
				Partida._guardar()
			return erro
		"peca":
			if Partida.pecas.get(o.peca, false):
				return "Já está instalado. Dois não cabem."
			var erro := cobrar(int(o.preco))
			if erro == "":
				Partida.pecas[o.peca] = true
				Partida._guardar()
			return erro
		"visual":
			return _visual(p, o)
		"hora":
			if Partida.missao != "":
				return "No meio da missão? Termina primeiro."
			var erro := cobrar(int(o.preco))
			if erro == "":
				jogo.ceu.hora = fposmod(jogo.ceu.hora + float(o.horas), 24.0)
				Rotina.passar(jogo.ceu.hora)
			return erro
	return "Isso acabou."

# ---------- Boné e Cia ----------

func _visual(p: Personagem, o: Dictionary) -> String:
	## Veste quem está jogando. A peça fica em Partida.visual e volta toda vez que o boneco nasce.
	var veste: Dictionary = Partida.visual.get(p.id, {})
	if o.peca == "tirar":
		if veste.is_empty():
			return "Você já está do jeito de sempre."
		var erro := cobrar(int(o.preco))
		if erro == "":
			Partida.visual.erase(p.id)
			Partida._guardar()
			Roupas.aplicar(p)
		return erro
	var peca := {}
	for k in ["peca", "estilo", "cor", "cor2"]:
		if o.has(k):
			peca[k] = o[k]
	var lugar: String = Roupas.LUGAR[o.peca]
	if veste.get(lugar, {}) == peca:
		return "Já está com esse. Olha no espelho."
	var erro := cobrar(int(o.preco))
	if erro == "":
		veste[lugar] = peca
		Partida.visual[p.id] = veste
		Partida._guardar()
		Roupas.aplicar(p)
	return erro
