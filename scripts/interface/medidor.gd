class_name Medidor
extends CanvasLayer
## F3 mostra a fluidez: quadros por segundo, o pior quadro e o que está pesando.
## Os números são dos últimos 5 segundos. "Pior 1%" é o que se sente como engasgo.

const JANELA := 5.0

var cidade: Cidade
var _txt := Label.new()
var _quadros: Array[float] = []    ## duração de cada um, em segundos
var _soma := 0.0
var _antes := 0
var _conta := 0.0

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var fundo := PanelContainer.new()
	var cor := StyleBoxFlat.new()
	cor.bg_color = Color(0.02, 0.03, 0.04, 0.82)
	cor.set_content_margin_all(10)
	cor.set_corner_radius_all(6)
	fundo.add_theme_stylebox_override("panel", cor)
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	fundo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fundo.position.y = 12
	_txt.add_theme_font_size_override("font_size", 17)
	fundo.add_child(_txt)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("fluidez"):
		visible = not visible

func _process(_dt: float) -> void:
	var agora := Time.get_ticks_usec()  # o relógio de verdade; o do jogo pode estar parado no mapa
	if _antes > 0:
		_quadros.append((agora - _antes) / 1e6)
		_soma += _quadros[-1]
		while _soma > JANELA and _quadros.size() > 1:
			_soma -= _quadros.pop_front()
	_antes = agora
	_conta -= _quadros[-1] if not _quadros.is_empty() else 0.0
	if visible and _conta <= 0.0:
		_conta = 0.4
		_txt.text = texto()

func numeros() -> Dictionary:
	if _quadros.is_empty():
		return {"media": 0.0, "pior": 0.0}
	var l := _quadros.duplicate()
	l.sort()
	return {"media": _quadros.size() / maxf(_soma, 0.0001), "pior": 1.0 / maxf(l[int(l.size() * 0.99)], 0.0001)}

func texto() -> String:
	var n := numeros()
	return "%d quadros por segundo   pior 1%%: %d\n%d desenhos   %d mil triângulos   %d MB de vídeo\npedaços do mundo: %d de %d   %s" % [
		n.media, n.pior,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576,
		cidade.pedacos.quantos(), cidade.pedacos.total(), RenderingServer.get_video_adapter_name()]
