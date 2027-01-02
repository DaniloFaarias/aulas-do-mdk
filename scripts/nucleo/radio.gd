class_name Radio
extends Node
## O rádio dos carros. Cada carro sorteia a sua estação e lembra dela; a última que alguém escolheu fica
## em Partida.radio. As estações tocam "ao vivo": mudar e voltar cai mais adiante na mesma programação.
## Fora do carro o som sai abafado de onde ele ficou, e some com a distância. As teclas não são daqui:
## quem lê o teclado chama Radio.proxima().

signal mudou(estacao: String)

const CANAL := "Radio"
const NO_CARRO := 0.5           ## volume dentro do carro
const LONGE := 16.0             ## metros até não se ouvir mais de fora

static var dados := {}
static var aqui: Radio

var jogo: Jogo
var estacao := ""               ## a que toca agora; vazio é desligado
var volume := 0.0
var _som := AudioStreamPlayer.new()
var _carro: Carro
var _faixa := ""                ## arquivo tocando
var _t := 0.0                   ## relógio da programação, comum a todas
var _filtro := AudioEffectLowPassFilter.new()
var _tela := CanvasLayer.new()
var _painel := PanelContainer.new()
var _roda := Control.new()        ## a roda de estações, aberta com B dirigindo
var _nome := Estilo.rotulo("", 18, Estilo.CLARO, true)
var _musica := Estilo.rotulo("", 14, Estilo.CINZA)
var _vinheta := Estilo.rotulo("", 14)
var _mostra := 0.0
var _primeiro := true
var _ensinou := false      ## a dica de como trocar já apareceu

static func carregar() -> Dictionary:
	if dados.is_empty():
		dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/radio.json"))
	return dados

static func proxima(passo := 1) -> void:
	## Próxima estação; depois da última vem o silêncio. Só vale para quem está num carro.
	if aqui and is_instance_valid(aqui):
		aqui.trocar(passo)

static func na_roda(dir: Vector2) -> String:
	## A fatia da roda para onde o mouse aponta: em cima fica o rádio desligado, as estações seguem no sentido do relógio.
	var l: Array = [""] + carregar().ordem
	return l[posmod(roundi((dir.angle() + PI / 2) / TAU * l.size()), l.size())]

static func escolher(nova: String) -> void:
	## Sintoniza direto uma estação, como na roda. Só vale para quem está dirigindo.
	if aqui and is_instance_valid(aqui):
		aqui._escolher(nova)

func _escolher(nova: String) -> void:
	if not is_instance_valid(_carro) or not _dirige(_carro) or nova == estacao:
		return
	_carro.set_meta("radio", nova)
	Partida.radio = nova
	_sintonizar(nova)
	jogo.sons.tocar("vazio", 0.18, 1.6)

func _ready() -> void:
	aqui = self
	carregar()
	_t = randf() * 900.0
	if AudioServer.get_bus_index(CANAL) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, CANAL)
	var i := AudioServer.get_bus_index(CANAL)
	while AudioServer.get_bus_effect_count(i) > 0:
		AudioServer.remove_bus_effect(i, 0)
	_filtro.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(i, _filtro)
	_som.bus = CANAL
	_som.volume_db = -80.0
	add_child(_som)
	_montar_tela()

func _montar_tela() -> void:
	_tela.layer = 2
	add_child(_tela)
	_painel.theme = Estilo.tema()
	_painel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_painel.add_child(v)
	for l in [_nome, _musica, _vinheta]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	for c in _painel.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_painel)
	_painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_painel.offset_top = 92
	_painel.visible = false
	_roda.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_roda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roda.draw.connect(_desenha_roda)
	_tela.add_child(_roda)

func _desenha_roda() -> void:
	## A roda de estações, como nos jogos de 2004: segure B dirigindo e aponte com o mouse.
	var local: JogadorLocal = jogo.local
	if not local.roda_radio:
		return
	var l: Array = [""] + dados.ordem
	var c := _roda.size / 2.0
	var mira := local.roda_mira
	var qual: String = na_roda(mira) if mira.length() > 20.0 else estacao
	var fora := 205.0
	_roda.draw_circle(c, fora, Color(Estilo.PAINEL, 0.82), true, -1.0, true)
	_roda.draw_arc(c, fora, 0, TAU, 72, Color(1, 1, 1, 0.25), 2.0, true)
	var fatia := TAU / l.size()
	for k in l.size():
		var a := -PI / 2 + k * fatia
		var em := c + Vector2.from_angle(a) * 148.0
		var cor: Color = Color(dados.estacoes[l[k]].cor) if l[k] != "" else Estilo.CINZA
		if l[k] == qual:
			_roda.draw_arc(c, 148.0, a - fatia * 0.47, a + fatia * 0.47, 24, Color(cor, 0.35), 108.0, true)
			_roda.draw_arc(c, fora - 3.0, a - fatia * 0.47, a + fatia * 0.47, 24, cor.lightened(0.3), 6.0, true)
		# o "disco" da estação: círculo na cor dela com as iniciais, como um adesivo
		_roda.draw_circle(em - Vector2(0, 8), 27.0, Color(cor, 0.95) if l[k] != "" else Color(0.2, 0.2, 0.22), true, -1.0, true)
		_roda.draw_arc(em - Vector2(0, 8), 27.0, 0, TAU, 32, Color(1, 1, 1, 0.55), 2.0, true)
		if l[k] == "":
			Estilo.escrever(_roda, em - Vector2(0, 8), "OFF", 15, Estilo.CLARO, 5)
			Estilo.escrever(_roda, em + Vector2(0, 32), "Desligado", 12, Estilo.CINZA, 4)
		else:
			var e: Dictionary = dados.estacoes[l[k]]
			Estilo.escrever(_roda, em - Vector2(0, 8), e.freq, 14, Estilo.CLARO, 5)
			Estilo.escrever(_roda, em + Vector2(0, 32), e.nome, 12, Estilo.CLARO, 4)
	_roda.draw_circle(c, 88.0, Color(Estilo.ESCURO, 0.9), true, -1.0, true)
	if qual == "":
		Estilo.escrever(_roda, c, "Rádio desligado", 16, Estilo.AMARELO)
	else:
		var e: Dictionary = dados.estacoes[qual]
		Estilo.escrever(_roda, c - Vector2(0, 11), e.nome, 16, Color(e.cor).lightened(0.35))
		Estilo.escrever(_roda, c + Vector2(0, 12), e.freq + " FM", 13, Estilo.CINZA)

static func sortear(c: Carro) -> String:
	## A estação deste carro, sempre a mesma até alguém mexer.
	if not c.has_meta("radio"):
		c.set_meta("radio", carregar().ordem.pick_random())
	return c.get_meta("radio")

func trocar(passo := 1) -> void:
	if not is_instance_valid(_carro) or not _dirige(_carro):
		return
	var l: Array = dados.ordem + [""]
	var nova: String = l[posmod(l.find(estacao) + passo, l.size())]
	_carro.set_meta("radio", nova)
	Partida.radio = nova
	_sintonizar(nova)
	jogo.sons.tocar("vazio", 0.18, 1.6)

func _dirige(c: Carro) -> bool:
	return Partida.jogadores.any(func(p): return p.carro == c)

func _sintonizar(nova: String) -> void:
	estacao = nova
	_faixa = ""
	mudou.emit(nova)
	_mostrar()

func _mostrar() -> void:
	_mostra = 4.5
	if estacao == "":
		_nome.text = "Rádio desligado"
		_musica.text = "só o motor e a consciência"
		_vinheta.text = ""
	else:
		var e: Dictionary = dados.estacoes[estacao]
		_nome.text = "%s  %s" % [e.nome, e.freq]
		var m := tocando()
		_musica.text = "%s, de %s" % [m[0][1], m[0][2]]
		_vinheta.text = e.vinhetas.pick_random()
	if not _ensinou:  # a primeira vez que aparece, diz como trocar
		_ensinou = true
		_vinheta.text = Controles.texto("{radio_proxima} troca. Segure {arma_roda} para escolher na roda." if not Controles.no_controle else "{radio_proxima} troca. Segure para escolher na roda.")
	_nome.add_theme_color_override("font_color", Color(dados.estacoes[estacao].cor).lightened(0.35) if estacao != "" else Estilo.CINZA)
	_vinheta.visible = _vinheta.text != ""

func tocando() -> Array:
	## [música, segundos já passados] da estação de agora.
	var l: Array = dados.estacoes[estacao].musicas
	var duram := l.map(func(m): return _arquivo(m[0]).get_length())
	var t := fposmod(_t, duram.reduce(func(a, b): return a + b, 0.0))
	for i in l.size():
		if t < duram[i]:
			return [l[i], t]
		t -= duram[i]
	return [l[0], 0.0]

static func _arquivo(nome: String) -> AudioStream:
	return load("res://assets/musicas/%s.ogg" % nome)

func _process(dt: float) -> void:
	_t += dt
	_roda.visible = jogo.local != null and jogo.local.roda_radio
	if _roda.visible:
		_roda.queue_redraw()
	var dentro := false
	for p: Personagem in Partida.jogadores:
		if is_instance_valid(p) and p.carro and p == jogo.jogador:
			dentro = true
			if p.carro != _carro:
				_carro = p.carro
				if _primeiro and Partida.radio in dados.ordem and not _carro.has_meta("radio"):
					_carro.set_meta("radio", Partida.radio)  # o primeiro carro do dia abre na última escolhida
				_primeiro = false
				_sintonizar(sortear(_carro))
	_mostra = maxf(0.0, _mostra - dt)
	_painel.visible = _mostra > 0.0 and dentro and Partida.cena == ""
	_painel.modulate.a = clampf(_mostra * 2.0, 0.0, 1.0)
	var quer := 0.0
	var corte := 20000.0
	if is_instance_valid(_carro) and estacao != "" and not _carro.capotado:
		if dentro:
			quer = NO_CARRO
		else:  # porta fechada: só o grave escapa
			var ouve := get_viewport().get_camera_3d()
			var d := ouve.global_position.distance_to(_carro.global_position) if ouve else INF
			quer = NO_CARRO * 0.55 * clampf(1.0 - d / LONGE, 0.0, 1.0)
			corte = 520.0
	if Partida.cena != "":
		quer *= 0.15
		corte = minf(corte, 900.0)
	elif jogo.sons.falando():
		quer *= 0.35  # a música abre espaço para a voz
	volume = move_toward(volume, quer, dt * 0.9)
	_filtro.cutoff_hz = lerpf(_filtro.cutoff_hz, corte, 1.0 - exp(-dt * 7.0))
	_som.volume_db = linear_to_db(maxf(volume, 0.0001))
	if estacao == "" or (volume <= 0.001 and quer <= 0.0):
		if _som.playing:
			_som.stop()
			_faixa = ""
		return
	var m := tocando()
	if m[0][0] != _faixa or not _som.playing:
		var nova: bool = m[0][0] != _faixa
		_faixa = m[0][0]
		if nova or _som.stream != _arquivo(_faixa):
			_som.stream = _arquivo(_faixa)
		_som.play(m[1])

func _exit_tree() -> void:
	if aqui == self:
		aqui = null
