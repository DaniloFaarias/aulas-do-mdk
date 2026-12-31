extends Node
## Registra os controles por código, para ficar tudo legível num lugar só.

const TECLAS := {
	"frente": [KEY_W, KEY_UP], "tras": [KEY_S, KEY_DOWN],
	"esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"correr": [KEY_SHIFT], "agachar": [KEY_CTRL, KEY_C], "usar": [KEY_E], "freio_mao": [KEY_SPACE],
	"lanterna": [KEY_F], "mapa": [KEY_M, KEY_TAB], "turma": [KEY_G], "buzina": [KEY_H],
	"dormir": [KEY_T], "soltar_mouse": [KEY_ESCAPE], "recomecar": [KEY_F5],
}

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
