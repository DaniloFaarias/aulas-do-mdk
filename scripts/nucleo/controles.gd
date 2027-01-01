extends Node
## Registra os controles por código, para ficar tudo legível num lugar só.

const TECLAS := {
	"frente": [KEY_W, KEY_UP], "tras": [KEY_S, KEY_DOWN],
	"esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"correr": [KEY_SHIFT], "agachar": [KEY_CTRL, KEY_C], "usar": [KEY_E], "freio_mao": [KEY_SPACE],
	"pular": [KEY_SPACE], "golpear": [KEY_J], "esquivar": [KEY_X],
	"pular_cena": [KEY_SPACE, KEY_ENTER],
	"lanterna": [KEY_F], "mapa": [KEY_M, KEY_TAB], "turma": [KEY_G], "buzina": [KEY_H],
	"poder_1": [KEY_Q], "poder_2": [KEY_R], "poder_3": [KEY_V],
	"dormir": [KEY_T], "soltar_mouse": [KEY_ESCAPE], "recomecar": [KEY_F5], "fluidez": [KEY_F3],
	"recarregar": [KEY_N], "arma_guardar": [KEY_Z], "arma_roda": [KEY_B],
	"nitro": [KEY_SHIFT],  # só dirigindo; a pé o Shift continua sendo correr
}

const MOUSE := {"golpear": MOUSE_BUTTON_LEFT, "esquivar": MOUSE_BUTTON_RIGHT,
	"atirar": MOUSE_BUTTON_LEFT, "mirar": MOUSE_BUTTON_RIGHT, "arma_proxima": MOUSE_BUTTON_WHEEL_DOWN, "arma_anterior": MOUSE_BUTTON_WHEEL_UP}

func _enter_tree() -> void:
	for acao in TECLAS:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao, 0.2)
		for t in TECLAS[acao]:
			if t == KEY_CTRL and OS.has_feature("web"):
				continue  # Ctrl+W fecharia a aba do navegador; lá se agacha com o C
			var e := InputEventKey.new()
			e.physical_keycode = t
			InputMap.action_add_event(acao, e)
	for acao in MOUSE:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao, 0.2)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE[acao]
		InputMap.action_add_event(acao, e)
