class_name Cartazes
extends CanvasLayer
## Os quadros pintados da abertura, que passam devagar enquanto o jogo carrega, com a música tema. Fica fora da
## cena, na raiz: a abertura troca pela cidade e ele continua por cima até ela estar pronta. Os quadros são cenas
## do próprio jogo pintadas por ferramentas/cartazes.py.

const PASTA := "res://assets/abertura/"
const MUSICA := "res://assets/musicas/mdk_2.ogg"   ## O Bonde Apareceu, do grupo
const TROCA := 4.2            ## segundos de cada quadro
const MISTURA := 0.9          ## quanto um leva para virar o outro
const MINIMO := 9.0           ## nem num computador rápido passa correndo; qualquer tecla abrevia
const FOCO := Vector2(0.2, 0.45)  ## no quadro da turma, o Danilo está quase na beirada esquerda: corta-se mais do outro lado
const DICAS := [
	"Cebola não perdoa. Inspetor também não.",
	"{usar} entra no carro. Se for de outro da turma, você vai de carona.",
	"Segure {ver_poderes} para ver os poderes de quem você está usando.",
	"De madrugada a cidade muda. Lanterna ajuda, e também entrega onde você está.",
	"O fliperama tem máquina que funciona. As do fundo.",
	"Barulho chama inspetor. Agachado, você quase não faz nenhum.",
	"Caiu sem vida? A turma é de montar. Dá para juntar as peças.",
	"Atrás do hospital tem uma garagem que só abre com código.",
]

var quadros: Array[Texture2D] = []
var qual := -1
var pronto := false            ## a cidade está de pé atrás dele
var acabou := false
var _t := 0.0                  ## desde que abriu
var _q := 0.0                  ## deste quadro
var _telas: Array[TextureRect] = []
var _frente := 0
var _dica := Estilo.rotulo("", 16, Estilo.CLARO, false, 6)
var _entra := Estilo.rotulo("Tudo pronto. Qualquer tecla entra.", 17, Estilo.AMARELO, true, 6)
var _musica := AudioStreamPlayer.new()
var _some := -1.0
var _tecla := false
var _tudo := Control.new()

func _ready() -> void:
	layer = -1                 # atrás da abertura; quando a cidade entra, vai para a frente de tudo
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in ["01_turma", "02_jetpack", "03_cerco", "04_jocar", "05_aviao", "06_passinho", "07_inspetor", "08_galera", "09_salto"]:
		if ResourceLoader.exists(PASTA + f + ".jpg"):
			quadros.append(load(PASTA + f + ".jpg"))
	var primeiro: Texture2D = quadros[0] if not quadros.is_empty() else null
	quadros.shuffle()
	if primeiro:               # a turma toda abre; o resto muda a cada vez
		quadros.erase(primeiro)
		quadros.push_front(primeiro)
	_tudo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tudo.clip_contents = true
	add_child(_tudo)
	var fundo := ColorRect.new()
	fundo.color = Color8(5, 8, 8)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tudo.add_child(fundo)
	for i in 2:
		var r := TextureRect.new()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE  # o tamanho já vem na proporção do quadro, de _enquadrar()
		r.modulate.a = 0.0
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # o padrão do jogo é sem suavizar, e o quadro saía serrilhado
		_tudo.add_child(r)
		_telas.append(r)
	var faixa := TextureRect.new()   # embaixo escurece, para a letra aparecer
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.02, 0.03, 0.05, 0.0))
	g.gradient.set_color(1, Color(0.02, 0.03, 0.05, 0.92))
	g.fill_to = Vector2(0, 1)
	faixa.texture = g
	faixa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	faixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	faixa.anchor_top = 0.55
	_tudo.add_child(faixa)
	_dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dica.offset_left = 56
	_dica.offset_right = -56
	_dica.offset_top = -50
	_dica.offset_bottom = -22
	_dica.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tudo.add_child(_dica)
	var titulo := Estilo.rotulo("AULAS DO MDK", 64, Estilo.AMARELO, true, 16)
	titulo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	titulo.position = Vector2(56, -222)
	titulo.grow_vertical = Control.GROW_DIRECTION_END
	titulo.offset_left = 56
	titulo.offset_top = -222
	titulo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tudo.add_child(titulo)
	_entra.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_entra.offset_left = 56
	_entra.offset_top = -92
	_entra.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_entra.visible = false
	_tudo.add_child(_entra)
	_musica.stream = load(MUSICA)
	_musica.volume_db = -60.0
	add_child(_musica)
	_musica.play()
	_proximo()

func _proximo() -> void:
	_q = 0.0
	if quadros.is_empty():
		return
	qual = (qual + 1) % quadros.size()
	_frente = 1 - _frente
	_telas[_frente].texture = quadros[qual]
	_tudo.move_child(_telas[_frente], 2)
	_telas[_frente].modulate.a = 0.0
	_dica.text = Controles.texto(DICAS[(qual * 3 + int(_t)) % DICAS.size()])

func _enquadrar(r: TextureRect) -> void:
	## Cobre a tela inteira sem esticar; o que sobra é cortado dos lados ou em cima e embaixo.
	if not r.texture:
		return
	var tela := _tudo.size
	var q := r.texture.get_size()
	r.size = q * maxf(tela.x / q.x, tela.y / q.y)
	r.position = (tela - r.size) * (FOCO if r.texture == quadros[0] else Vector2(0.5, 0.5))

func _input(e: InputEvent) -> void:
	if Ajustes.tecla_da_tela(e):
		return
	if _some < 0.0 and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.pressed and _t > 0.5:
		_tecla = true
		if pronto:  # a tecla que dispensa a abertura não pode virar soco no jogo
			get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)         # enquanto a cidade se monta, a tela para; ao voltar, não pula
	_t += dt
	_q += dt
	if _q > TROCA and _some < 0.0:
		_proximo()
	for i in _telas.size() if not quadros.is_empty() else 0:
		var r := _telas[i]
		if i == _frente:
			r.modulate.a = move_toward(r.modulate.a, 1.0, dt / (MISTURA if qual > 0 else 0.5))
		_enquadrar(r)
		r.pivot_offset = r.size * (FOCO if r.texture == quadros[0] else Vector2(0.35, 0.45) if (qual + int(i != _frente)) % 2 else Vector2(0.65, 0.5))
		r.scale = Vector2.ONE * (1.03 + 0.016 * (_q + (0.0 if i == _frente else TROCA)))
	_musica.volume_db = linear_to_db(clampf(_t / 1.2, 0.001, 1.0) * 0.5 * (1.0 if _some < 0.0 else clampf(_some, 0.001, 1.0)))
	if _some < 0.0:
		if pronto and (_t >= MINIMO or _tecla):
			_some = 1.0
			_entregar()
		return
	_some -= dt / 1.1
	_tudo.modulate.a = clampf(_some * 1.3, 0.0, 1.0)
	if _some <= 0.0:
		acabou = true
		queue_free()

# ---------- a cidade por trás ----------

func esperar(jogo: Jogo) -> void:
	## A cidade entrou na árvore: cobre tudo e segura quem joga até os quadros saírem.
	layer = 60
	jogo.local.process_mode = Node.PROCESS_MODE_DISABLED
	jogo.jogador.em_cena = true
	set_meta("jogo", jogo)
	jogo.historia.preparar()
	for i in 30:               # meio segundo para o chão, o trânsito e as sombras aparecerem
		await get_tree().process_frame
	pronto = true
	_entra.visible = true

func _entregar() -> void:
	var jogo: Jogo = get_meta("jogo") if has_meta("jogo") else null
	if not is_instance_valid(jogo):
		return
	if not Partida.parado:
		jogo.local.process_mode = Node.PROCESS_MODE_INHERIT
	if Partida.cena == "":
		jogo.jogador.em_cena = false
	jogo.tela._fala_t = maxf(jogo.tela._fala_t, 9.0)   # o recado de boas-vindas começa a contar agora
	jogo.tela._grande_t = 5.0
	jogo.tela._versao_t = 15.0
	jogo.historia.abrir()
