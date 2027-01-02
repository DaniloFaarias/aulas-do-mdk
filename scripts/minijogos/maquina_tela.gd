class_name MaquinaTela
extends CanvasLayer
## A tela das máquinas do fliperama: cobra a ficha, mostra o jogo em 320 por 200 pontos com cara de tubo, guarda o
## recorde e paga respeito, com limite por dia. Os jogos são os de Minijogo; títulos e prêmios, em dados/servicos.json.
## O mundo de fora fica parado, como nos outros painéis.

static var JOGOS := {"inspetor_67": JogoInspetor67, "pipa_zero": JogoPipaZero, "busao_circular": JogoBusaoCircular, "capela_2": JogoCapela2}
const VEZES := 2.6

var inter: Interiores
var quem: Personagem
var id := ""
var jogo: Minijogo
var recorde := 0
var ganhou := 0
var _hoje := 0                ## respeito já pago neste dia, em todas as máquinas daqui
var _dia := -1.0
var _comeca := 0.0            ## a tela de como se joga, antes de valer
var _segurou := true          ## o botão que pôs a ficha ainda está apertado
var _visor := SubViewport.new()
var _area := Control.new()
var _titulo := Estilo.rotulo("", 26, Estilo.AMARELO, true)
var _placar := Estilo.rotulo("", 20, Estilo.CLARO, true)
var _recado := Estilo.rotulo("", 16)
var _caixa := StyleBoxFlat.new()

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_visor.size = Vector2i(int(Minijogo.LARG), int(Minijogo.ALTO))
	_visor.disable_3d = true
	_visor.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_visor.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_visor)
	_area.size = Vector2(Minijogo.LARG, Minijogo.ALTO)
	_area.draw.connect(_desenhar)
	_visor.add_child(_area)
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.72)
	f.theme = Estilo.tema()
	add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var meio := CenterContainer.new()
	f.add_child(meio)
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	_caixa.bg_color = Color(0.09, 0.08, 0.13, 0.98)
	_caixa.set_corner_radius_all(18)
	_caixa.set_content_margin_all(20)
	_caixa.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", _caixa)
	meio.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_titulo)
	h.add_child(_placar)
	var tela := TextureRect.new()
	tela.texture = _visor.get_texture()
	tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tela.custom_minimum_size = Vector2(Minijogo.LARG, Minijogo.ALTO) * VEZES
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	vec3 c = texture(TEXTURE, UV).rgb;
	c *= 0.86 + 0.14 * sin(UV.y * 200.0 * 6.2832);
	c *= 1.12 - 0.34 * dot(q * q, q * q);
	COLOR = vec4(c * 1.08, 1.0);
}"""
	tela.material = m
	v.add_child(tela)
	_recado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_recado)

static func dados_de(qual: String) -> Dictionary:
	return Servicos.carregar().minijogos.maquinas[qual]

func aberto() -> bool:
	return visible

func abrir(p: Personagem, l: Lugar, qual: String) -> void:
	if visible or Partida.cena != "" or p.vida <= 0.0:
		return
	quem = p
	id = qual
	var erro := _ficha()
	if erro != "":
		l.avisar(p, erro)
		return
	visible = true
	_visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Partida.pausar(true)
	inter.jogo.tela._hud.visible = false

func _ficha() -> String:
	var erro := inter.servicos.cobrar(int(Servicos.carregar().minijogos.preco))
	if erro != "":
		return erro
	var d := dados_de(id)
	jogo = JOGOS[id].new()
	recorde = int(Partida.recordes.get(id, 0))
	ganhou = 0
	_comeca = 2.2
	_segurou = true
	_titulo.text = d.titulo
	_caixa.border_color = Color(d.cor)
	_recado.text = Controles.texto(d.como + " {voltar} sai.")
	return ""

func fechar() -> void:
	if jogo and not jogo.acabou:
		jogo.acabou = true
		_acabar()
	visible = false
	_visor.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Partida.pausar(false)
	inter.jogo.tela._hud.visible = true

func _input(e: InputEvent) -> void:
	var quer := Controles.menu(e) if visible else ""
	if quer == "":
		return
	get_viewport().set_input_as_handled()
	if quer == "voltar":
		fechar()
	elif quer == "ok" and jogo.acabou and not _segurou:
		var erro := _ficha()
		if erro != "":
			_recado.text = erro

func _process(dt: float) -> void:
	if not visible or not jogo:
		return
	# a máquina lê direto: o personagem está parado na frente dela
	var d := Input.get_vector("esquerda", "direita", "frente", "tras") + Input.get_vector("dpad_esquerda", "dpad_direita", "dpad_cima", "dpad_baixo")
	var botao := Input.is_action_pressed("pular_cena") or Input.is_action_pressed("pular")
	if _segurou and not botao:
		_segurou = false
	_comeca = maxf(0.0, _comeca - dt)
	if botao and not _segurou and _comeca < 1.8:
		_comeca = 0.0
	if _comeca <= 0.0 and not jogo.acabou:
		jogar(minf(dt, 0.05), d, botao and not _segurou, Input.is_action_just_pressed("pular_cena"))
	_placar.text = "%d    recorde %d" % [jogo.pontos, maxi(recorde, jogo.pontos)]
	_area.queue_redraw()

func jogar(dt: float, d: Vector2, botao: bool, apertou := false) -> void:
	jogo.passo(dt, d, botao, apertou)
	for s in jogo.sons:
		inter.jogo.sons.tocar(s[0], s[1], s[2])
	jogo.sons.clear()
	if jogo.acabou:
		_segurou = true  # quem ainda aperta o botão não gasta outra ficha sem querer
		_acabar()

static func premio(qual: String, pontos: int) -> int:
	var r := 0
	for q in dados_de(qual).respeito:
		if pontos >= int(q[0]):
			r = int(q[1])
	return r

func _acabar() -> void:
	if inter.jogo.ceu.hora < _dia:  # virou o dia
		_hoje = 0
	_dia = inter.jogo.ceu.hora
	ganhou = mini(premio(id, jogo.pontos), maxi(0, int(Servicos.carregar().minijogos.por_dia) - _hoje))
	_hoje += ganhou
	var novo := jogo.pontos > recorde
	if novo:
		recorde = jogo.pontos
		Partida.recordes[id] = recorde
	Partida.respeito += ganhou
	if ganhou > 0 or novo:
		Partida._guardar()
		inter.jogo.sons.tocar("ponto", 0.5)
	_recado.text = Controles.texto("%d pontos, +%d de respeito%s. {cortar} põe outra ficha, {voltar} sai." % [jogo.pontos, ganhou, ", recorde novo" if novo else ""])

func _desenhar() -> void:
	if not jogo:
		return
	jogo.desenhar(_area)
	if id != "capela_2":
		for k in jogo.vidas:
			HudBarras._coracao(_area, Vector2(310 - k * 13, 9), 5.0, Color8(240, 90, 110))
	if _comeca > 0.0 or jogo.acabou:
		_area.draw_rect(Rect2(0, 72, 320, 52), Color(0.03, 0.02, 0.07, 0.86))
		Estilo.escrever(_area, Vector2(160, 90), dados_de(id).titulo.to_upper() if not jogo.acabou else "FIM DE JOGO", 18, Estilo.AMARELO)
		Estilo.escrever(_area, Vector2(160, 110), dados_de(id).fala if not jogo.acabou else "%d pontos" % jogo.pontos, 9, Estilo.CLARO)
