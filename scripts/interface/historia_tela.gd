class_name HistoriaTela
extends Control
## O que a história desenha na tela: a sede (beirada rachada e uma barra) e as conversas de celular das
## cutscenes, sobre fundo preto. O desenho do celular é nosso, sem imitar aplicativo nenhum.

const LARG := 460.0

var jogo: Jogo
var _sede := ColorRect.new()
var _barra := Control.new()
var _viu := 0.0

func _ready() -> void:
	name = "HistoriaTela"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	draw.connect(_celular)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sede.gdshader")
	_sede.material = m
	_sede.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sede.visible = false
	_sede.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	jogo.tela.add_child(_sede)
	jogo.tela.move_child(_sede, 1)  # por baixo dos textos
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_barra.draw.connect(_medidor)
	jogo.tela._hud.add_child(_barra)

func atualizar(dt: float) -> void:
	var s := Partida.sede if Partida.missao != "" else -1.0
	_viu = move_toward(_viu, maxf(0.0, s), dt * 0.9)
	_sede.visible = _viu > 0.02
	(_sede.material as ShaderMaterial).set_shader_parameter("sede", _viu)
	_barra.visible = s >= 0.0 and Partida.cena == ""
	if _barra.visible:
		_barra.queue_redraw()
	queue_redraw()

func _medidor() -> void:
	## A barra enche e esquenta conforme a boca seca.
	var larg := 190.0
	var p := Vector2(_barra.size.x - larg - 24.0, 30.0)
	var s := clampf(Partida.sede, 0.0, 1.0)
	var cor := Estilo.AMARELO.lerp(Estilo.VERMELHO, smoothstep(0.5, 1.0, s))
	HudBarras.barra(_barra, Rect2(p, Vector2(larg, 9)), s, cor)
	Estilo.escrever(_barra, p + Vector2(-32, 4), "SEDE", 14, cor, 5)

func _celular() -> void:
	## As mensagens do plano que está passando, uma embaixo da outra.
	if Partida.cena == "" or jogo.cena.chat.is_empty() or jogo.cena.plano < 0 or not jogo.cena.no_celular():
		return
	var alto := size.y
	var x := (size.x - LARG) / 2.0
	draw_style_box(Estilo.caixa(Color(0.10, 0.11, 0.13), 22, 0, Color(0.24, 0.25, 0.29)), Rect2(x - 18, alto * 0.05, LARG + 36, alto * 0.78))
	draw_string(Estilo.forte, Vector2(x + 4, alto * 0.05 + 34), jogo.cena.nome_do_chat(), HORIZONTAL_ALIGNMENT_LEFT, LARG, 18, Estilo.AMARELO)
	draw_line(Vector2(x - 6, alto * 0.05 + 48), Vector2(x + LARG + 6, alto * 0.05 + 48), Color(1, 1, 1, 0.12), 1.0)
	var y := alto * 0.05 + 62
	var l: Array = jogo.cena.chat
	var cabem := int((alto * 0.78 - 74) / 54.0)
	for m in l.slice(maxi(0, l.size() - cabem)):
		var texto: String = m.get("fala", m.get("texto", ""))
		var larg := clampf(Estilo.letra.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 24.0, 90.0, LARG * 0.86)
		var meu: bool = m.quem == jogo.cena.dono_do_chat()
		var bx := x + LARG - larg if meu else x
		draw_style_box(Estilo.caixa(Color(0.33, 0.24, 0.50) if meu else Color(0.19, 0.20, 0.24), 10, 0), Rect2(bx, y, larg, 46))
		draw_string(Estilo.forte, Vector2(bx + 12, y + 16), Partida.nome_de(m.quem), HORIZONTAL_ALIGNMENT_LEFT, larg, 11, Estilo.AMARELO if m.quem != "souza" else Color(0.95, 0.55, 0.45))
		draw_string(Estilo.letra, Vector2(bx + 12, y + 36), texto, HORIZONTAL_ALIGNMENT_LEFT, larg - 16, 17, Estilo.CLARO)
		if m.get("hora", "") != "":
			draw_string(Estilo.letra, Vector2(bx, y + 16), m.hora, HORIZONTAL_ALIGNMENT_RIGHT, larg - 12, 11, Estilo.CINZA)
		y += 54.0
