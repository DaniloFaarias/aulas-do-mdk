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
	"ver_poderes": [KEY_ALT],  # segurando, os poderes aparecem na tela
	"dormir": [KEY_T], "soltar_mouse": [KEY_ESCAPE], "recomecar": [KEY_F5], "fluidez": [KEY_F3],
	"recarregar": [KEY_N], "arma_guardar": [KEY_Z], "arma_roda": [KEY_B],
	"nitro": [KEY_SHIFT],  # só dirigindo; a pé o Shift continua sendo correr
	# voando (helicóptero, avião e mochila a jato): Espaço sobe ou acelera, Ctrl, C ou Shift desce ou freia
	"subir": [KEY_SPACE], "descer": [KEY_CTRL, KEY_C, KEY_SHIFT], "jato": [KEY_K],
}

## Controle de videogame, no jeito do Xbox (no de PlayStation: A = X, B = bola, X = quadrado, Y = triângulo).
const BOTOES := {
	"pular": [JOY_BUTTON_A], "freio_mao": [JOY_BUTTON_A], "pular_cena": [JOY_BUTTON_A],
	"esquivar": [JOY_BUTTON_B], "golpear": [JOY_BUTTON_X], "atirar": [JOY_BUTTON_X], "usar": [JOY_BUTTON_Y],
	"correr": [JOY_BUTTON_RIGHT_SHOULDER], "nitro": [JOY_BUTTON_RIGHT_SHOULDER], "arma_roda": [JOY_BUTTON_LEFT_SHOULDER],
	"agachar": [JOY_BUTTON_LEFT_STICK], "buzina": [JOY_BUTTON_RIGHT_STICK], "recarregar": [JOY_BUTTON_RIGHT_STICK],
	"poder_1": [JOY_BUTTON_DPAD_UP], "poder_2": [JOY_BUTTON_DPAD_LEFT], "poder_3": [JOY_BUTTON_DPAD_RIGHT], "lanterna": [JOY_BUTTON_DPAD_DOWN],
	"mapa": [JOY_BUTTON_START], "turma": [JOY_BUTTON_BACK],
	"aba_anterior": [JOY_BUTTON_LEFT_SHOULDER], "aba_proxima": [JOY_BUTTON_RIGHT_SHOULDER], "voltar": [JOY_BUTTON_B],
}
## Alavancas e gatilhos: ação -> [eixo, lado]. O gatilho direito acelera e atira, o esquerdo freia e mira.
const EIXOS := {
	"esquerda": [JOY_AXIS_LEFT_X, -1.0], "direita": [JOY_AXIS_LEFT_X, 1.0], "frente": [JOY_AXIS_LEFT_Y, -1.0], "tras": [JOY_AXIS_LEFT_Y, 1.0],
	"olhar_esquerda": [JOY_AXIS_RIGHT_X, -1.0], "olhar_direita": [JOY_AXIS_RIGHT_X, 1.0], "olhar_cima": [JOY_AXIS_RIGHT_Y, -1.0], "olhar_baixo": [JOY_AXIS_RIGHT_Y, 1.0],
	"acelerar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "atirar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "re": [JOY_AXIS_TRIGGER_LEFT, 1.0], "mirar": [JOY_AXIS_TRIGGER_LEFT, 1.0], "ver_poderes": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"subir": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "descer": [JOY_AXIS_TRIGGER_LEFT, 1.0],  # voando: gatilho direito sobe, esquerdo desce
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
	for acao in BOTOES:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao, 0.2)
		for b in BOTOES[acao]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.device = -1  # qualquer controle
			InputMap.action_add_event(acao, e)
	for acao in EIXOS:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao, 0.2)
		var e := InputEventJoypadMotion.new()
		e.axis = EIXOS[acao][0]
		e.axis_value = EIXOS[acao][1]
		e.device = -1
		InputMap.action_add_event(acao, e)

static func com_controle() -> bool:
	return not Input.get_connected_joypads().is_empty()
