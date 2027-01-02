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
	"recarregar": [KEY_N], "arma_guardar": [KEY_Z], "arma_roda": [KEY_B], "roda_radio": [KEY_B],
	"nitro": [KEY_SHIFT],  # só dirigindo; a pé o Shift continua sendo correr
	# voando (helicóptero, avião e mochila a jato): Espaço sobe ou acelera, Ctrl, C ou Shift desce ou freia
	"subir": [KEY_SPACE], "descer": [KEY_CTRL, KEY_C, KEY_SHIFT], "jato": [KEY_K],
	"canhao": [KEY_J], "jato_sobe": [KEY_SPACE], "jato_desce": [KEY_CTRL, KEY_C, KEY_SHIFT],
}

## Controle de videogame, com os botões onde o GTA 5 põe (nomes do Xbox; no de PlayStation mudam só os desenhos).
## Alguns botões servem a duas ações: quem decide é onde se está (a pé, no carro, voando), em jogador_local.gd.
const BOTOES := {
	"esquivar": [JOY_BUTTON_A], "mergulhar": [JOY_BUTTON_A], "nitro": [JOY_BUTTON_A], "jato_desce": [JOY_BUTTON_A], "pular_cena": [JOY_BUTTON_A], "menu_ok": [JOY_BUTTON_A],
	"pular": [JOY_BUTTON_X], "jato_sobe": [JOY_BUTTON_X], "menu_extra": [JOY_BUTTON_X],
	"golpear": [JOY_BUTTON_B], "recarregar": [JOY_BUTTON_B], "voltar": [JOY_BUTTON_B], "usar": [JOY_BUTTON_Y],
	"correr": [JOY_BUTTON_RIGHT_SHOULDER], "freio_mao": [JOY_BUTTON_RIGHT_SHOULDER],  # correr no RB e rolar no A: pedido do Danilo
	"arma_roda": [JOY_BUTTON_LEFT_SHOULDER], "canhao": [JOY_BUTTON_LEFT_SHOULDER], "aba_anterior": [JOY_BUTTON_LEFT_SHOULDER], "aba_proxima": [JOY_BUTTON_RIGHT_SHOULDER],
	"agachar_troca": [JOY_BUTTON_LEFT_STICK], "buzina": [JOY_BUTTON_LEFT_STICK], "olhar_tras": [JOY_BUTTON_RIGHT_STICK],
	"poder_1": [JOY_BUTTON_DPAD_UP], "poder_2": [JOY_BUTTON_DPAD_LEFT], "poder_3": [JOY_BUTTON_DPAD_RIGHT],
	"mapa": [JOY_BUTTON_START],
	"dpad_cima": [JOY_BUTTON_DPAD_UP], "dpad_baixo": [JOY_BUTTON_DPAD_DOWN], "dpad_esquerda": [JOY_BUTTON_DPAD_LEFT], "dpad_direita": [JOY_BUTTON_DPAD_RIGHT],
}
## Botão que faz uma coisa no toque e outra segurando: [no toque, segurando, segundos]
const SEGURA := {
	JOY_BUTTON_DPAD_DOWN: ["lanterna", "roda_turma", 0.25],
	JOY_BUTTON_DPAD_LEFT: ["radio_proxima", "roda_radio", 0.25],
	JOY_BUTTON_BACK: ["turma", "dormir", 0.6],
}
## Alavancas e gatilhos: ação -> [eixo, lado]. O gatilho direito acelera e atira, o esquerdo freia e mira.
const EIXOS := {
	"esquerda": [JOY_AXIS_LEFT_X, -1.0], "direita": [JOY_AXIS_LEFT_X, 1.0], "frente": [JOY_AXIS_LEFT_Y, -1.0], "tras": [JOY_AXIS_LEFT_Y, 1.0],
	"olhar_esquerda": [JOY_AXIS_RIGHT_X, -1.0], "olhar_direita": [JOY_AXIS_RIGHT_X, 1.0], "olhar_cima": [JOY_AXIS_RIGHT_Y, -1.0], "olhar_baixo": [JOY_AXIS_RIGHT_Y, 1.0],
	"acelerar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "atirar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "re": [JOY_AXIS_TRIGGER_LEFT, 1.0], "mirar": [JOY_AXIS_TRIGGER_LEFT, 1.0], "ver_poderes": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"subir": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "descer": [JOY_AXIS_TRIGGER_LEFT, 1.0],  # no helicóptero e no avião; o jetpack usa X e A
}

## Como cada ação se chama na tela: [no teclado, no controle]. Os textos do jogo citam a ação entre chaves,
## "{usar} entra nos carros", e texto() troca pelo nome certo para quem está jogando agora.
const NOMES := {
	"andar": ["W A S D", "LS"], "olhar": ["Mouse", "RS"], "correr": ["Shift", "RB"], "pular": ["Espaço", "X"], "usar": ["E", "Y"],
	"golpear": ["clique", "B"], "esquivar": ["botão direito", "A"], "mirar": ["botão direito", "LT"], "atirar": ["clique", "RT"],
	"recarregar": ["N", "B"], "arma_troca": ["roda do mouse", "LB"], "arma_roda": ["B", "LB"], "arma_guardar": ["Z", "LB"],
	"agachar": ["Ctrl", "L3"], "mergulhar": ["Ctrl", "A"], "olhar_tras": ["botão do meio", "R3"], "ver_poderes": ["Alt", "LT"],
	"poder_1": ["Q", "CIMA"], "poder_2": ["R", "ESQ"], "poder_3": ["V", "DIR"], "bico": ["V", "DIR"],
	"lanterna": ["F", "BAIXO"], "roda_turma": ["números", "BAIXO+"], "turma": ["G", "VIEW"], "dormir": ["T", "VIEW+"], "mapa": ["M", "MENU"],
	"acelerar": ["W", "RT"], "re": ["S", "LT"], "freio_mao": ["Espaço", "RB"], "nitro": ["Shift", "A"], "buzina": ["H", "L3"], "canhao": ["clique", "LB"],
	"radio_proxima": ["roda do mouse", "ESQ"], "roda_radio": ["B", "ESQ+"],
	"subir": ["Espaço", "RT"], "descer": ["Ctrl", "LT"], "jato_sobe": ["Espaço", "X"], "jato_desce": ["Ctrl", "A"], "jato": ["K", "L3"],
	"pular_cena": ["Espaço", "A"], "ok": ["Enter", "A"], "cortar": ["Espaço", "A"], "voltar": ["Esc", "B"], "extra": ["M", "X"],
	"aba_anterior": ["Q", "LB"], "aba_proxima": ["E", "RB"], "escolhem": ["Setas", "LS"],
}
## O nome de cada botão por escrito, no Xbox e no PlayStation. Com "+" no fim, é segurando.
const ESCRITO := {
	"A": ["A", "X"], "B": ["B", "bola"], "X": ["X", "quadrado"], "Y": ["Y", "triângulo"],
	"LB": ["LB", "L1"], "RB": ["RB", "R1"], "LT": ["LT", "L2"], "RT": ["RT", "R2"], "L3": ["L3", "L3"], "R3": ["R3", "R3"],
	"LS": ["alavanca esquerda", "alavanca esquerda"], "RS": ["alavanca direita", "alavanca direita"],
	"CIMA": ["seta para cima", "seta para cima"], "BAIXO": ["seta para baixo", "seta para baixo"],
	"ESQ": ["seta para a esquerda", "seta para a esquerda"], "DIR": ["seta para a direita", "seta para a direita"],
	"VIEW": ["View", "Share"], "MENU": ["Menu", "Options"],
}

signal trocou                       ## passou do teclado para o controle, ou o contrário

static var no_controle := false     ## a última coisa mexida foi o controle
static var play := false            ## é um controle de PlayStation: muda o desenho dos botões
static var _falas := {}             ## ação -> nome, pronto para String.format

var _segurando := {}                ## botão -> segundos, ou -1 depois que a ação de segurar começou
var _rumo := ""                     ## para onde a alavanca anda nos menus
var _repete := 0.0

const MOUSE := {"canhao": MOUSE_BUTTON_LEFT, "golpear": MOUSE_BUTTON_LEFT, "esquivar": MOUSE_BUTTON_RIGHT,
	"atirar": MOUSE_BUTTON_LEFT, "mirar": MOUSE_BUTTON_RIGHT, "arma_proxima": MOUSE_BUTTON_WHEEL_DOWN, "arma_anterior": MOUSE_BUTTON_WHEEL_UP,
	"radio_proxima": MOUSE_BUTTON_WHEEL_DOWN, "radio_anterior": MOUSE_BUTTON_WHEEL_UP, "olhar_tras": MOUSE_BUTTON_MIDDLE}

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
	for acao in ["lanterna", "turma", "dormir", "radio_proxima", "roda_radio", "roda_turma", "menu_cima", "menu_baixo", "menu_esquerda", "menu_direita"]:
		if not InputMap.has_action(acao):  # estas nascem aqui, do toque ou de segurar um botão
			InputMap.add_action(acao, 0.2)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().window_input.connect(_quem_mexeu)  # antes de qualquer menu engolir a tecla

func _input(e: InputEvent) -> void:
	if Ajustes.tecla_da_tela(e) and e.pressed:  # em qualquer lugar: abertura, jogo, mapa ou cena
		if not e.echo:
			Ajustes.alternar_tela()
		get_viewport().set_input_as_handled()

func _quem_mexeu(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		_usar_controle(true, e.device)
	elif (e is InputEventKey or e is InputEventMouseButton) and e.pressed or e is InputEventMouseMotion and e.relative.length() > 3.0:
		_usar_controle(false)

func _usar_controle(sim: bool, qual := 0) -> void:
	var nome_dele := Input.get_joy_name(qual).to_lower() if sim else ""
	var ps := ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"].any(func(n): return n in nome_dele) if sim else play
	if sim == no_controle and ps == play:
		return
	no_controle = sim
	play = ps
	_falas.clear()
	trocou.emit()

static func botao(acao: String) -> String:
	## O botão do controle que faz isto: "Y", "CIMA", "VIEW+"...
	return NOMES[acao][1]

static func escrito(b: String) -> String:
	var t: String = ESCRITO[b.trim_suffix("+")][int(play)]
	return "segurar " + t if b.ends_with("+") else t

static func nome(acao: String) -> String:
	return escrito(NOMES[acao][1]) if no_controle else NOMES[acao][0]

static func texto(t: String) -> String:
	## "{usar} entra" vira "E entra" no teclado e "Y entra" no controle.
	if not "{" in t:
		return t
	if _falas.is_empty():
		for a in NOMES:
			_falas[a] = nome(a)
	var frases := t.format(_falas).split(". ")
	for i in frases.size():
		frases[i] = frases[i].left(1).to_upper() + frases[i].substr(1)
	return ". ".join(frases)

static func menu(e: InputEvent) -> String:
	## O que a tecla ou o botão quer num menu: cima, baixo, esquerda, direita, ok, extra, voltar. "outro" é tecla
	## sem uso ali, que o menu engole; vazio não é com o menu (mouse, por exemplo).
	if e is InputEventAction:
		return e.action.trim_prefix("menu_") if e.pressed and e.action.begins_with("menu_") else "outro"
	if e is InputEventJoypadMotion:
		return "outro"
	if e is InputEventJoypadButton:
		return "outro" if not e.pressed else {JOY_BUTTON_A: "ok", JOY_BUTTON_X: "extra", JOY_BUTTON_B: "voltar"}.get(e.button_index, "outro")
	if not e is InputEventKey:
		return ""
	if not e.pressed:
		return "outro"
	for q in [["frente", "cima"], ["tras", "baixo"], ["esquerda", "esquerda"], ["direita", "direita"]]:
		if e.is_action(q[0]):
			return q[1]
	if e.echo:
		return "outro"
	if e.is_action("soltar_mouse") or e.is_action("usar"):
		return "voltar"
	if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		return "ok"
	return "extra" if e.physical_keycode == KEY_M else "outro"

func vibrar(fraco: float, forte: float, dura: float) -> void:
	if no_controle and Ajustes.vibra:
		for c in Input.get_connected_joypads():
			Input.start_joy_vibration(c, fraco, forte, dura)

# ---------- toque, segurar e a alavanca nos menus ----------

static func _fazer(acao: String, sim: bool) -> void:
	var e := InputEventAction.new()
	e.action = acao
	e.pressed = sim
	Input.parse_input_event(e)

func _unhandled_input(e: InputEvent) -> void:
	if not e is InputEventJoypadButton or not SEGURA.has(e.button_index):
		return
	var s: Array = SEGURA[e.button_index]
	if e.pressed:
		_segurando[e.button_index] = 0.0
	elif _segurando.has(e.button_index):
		var ja: bool = _segurando[e.button_index] < 0.0
		_segurando.erase(e.button_index)
		if not ja:
			_fazer(s[0], true)
		_fazer(s[1] if ja else s[0], false)

func _process(dt: float) -> void:
	for b in _segurando.keys():
		if get_tree().paused or Partida.parado:  # abriu um menu com o botão apertado: não vale mais
			if _segurando[b] < 0.0:
				_fazer(SEGURA[b][1], false)
			_segurando.erase(b)
		elif _segurando[b] >= 0.0:
			_segurando[b] += dt
			if _segurando[b] >= SEGURA[b][2]:
				_segurando[b] = -1.0
				_fazer(SEGURA[b][1], true)
	var v := Vector2.ZERO
	if no_controle:
		v = Input.get_vector("dpad_esquerda", "dpad_direita", "dpad_cima", "dpad_baixo")
		if v == Vector2.ZERO:
			v = Input.get_vector("esquerda", "direita", "frente", "tras")
	var rumo := ""
	if v.length() > 0.55:
		rumo = ("menu_direita" if v.x > 0.0 else "menu_esquerda") if absf(v.x) > absf(v.y) else ("menu_baixo" if v.y > 0.0 else "menu_cima")
	_repete -= dt
	if rumo != "" and (rumo != _rumo or _repete <= 0.0):
		_repete = 0.38 if rumo != _rumo else 0.11
		_fazer(rumo, true)
		_fazer(rumo, false)
	_rumo = rumo
