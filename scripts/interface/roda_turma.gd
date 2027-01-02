class_name RodaTurma
extends Control
## A roda de trocar de personagem: no controle, segurar para baixo e apontar com a alavanca direita.

var tela: Tela

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	visible = tela.jogo.local != null and tela.jogo.local.roda_turma
	if visible:
		queue_redraw()

func _draw() -> void:
	var l := Jogo.TURMA
	var mira := tela.jogo.local.roda_mira
	var eu: String = tela.jogo.jogador.id
	var qual: String = JogadorLocal.na_roda_turma(mira) if mira.length() > 20.0 else eu
	var c := size / 2.0
	draw_circle(c, 215.0, Color(Estilo.PAINEL, 0.82), true, -1.0, true)
	draw_arc(c, 215.0, 0, TAU, 72, Color(1, 1, 1, 0.25), 2.0, true)
	var fatia := TAU / l.size()
	for k in l.size():
		var a := -PI / 2 + k * fatia
		var em := c + Vector2.from_angle(a) * 156.0
		var livre := Jogo.liberado(l[k])
		if l[k] == qual and livre:
			draw_arc(c, 156.0, a - fatia * 0.47, a + fatia * 0.47, 24, Color(Estilo.AMARELO, 0.28), 112.0, true)
			draw_arc(c, 212.0, a - fatia * 0.47, a + fatia * 0.47, 24, Estilo.AMARELO, 6.0, true)
		Estilo.escrever(self, em, Partida.personagens[l[k]].nome, 16, (Estilo.VERDE if l[k] == eu else Estilo.CLARO) if livre else Estilo.CINZA, 6)
	draw_circle(c, 92.0, Color(Estilo.ESCURO, 0.9), true, -1.0, true)
	var d: Dictionary = Partida.personagens[qual]
	Estilo.escrever(self, c - Vector2(0, 11), d.nome, 18, Estilo.AMARELO)
	Estilo.escrever(self, c + Vector2(0, 13), d.papel if Jogo.liberado(qual) else "Sumiu", 12, Estilo.CINZA)
