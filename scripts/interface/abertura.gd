class_name Abertura
extends Control
## Primeira tela do jogo. No zip do Windows, confere se saiu versão nova antes de abrir a cidade.
## "Jogar agora" não espera: o pacote termina de chegar durante a partida e entra na próxima vez que abrir.

const JOGO := "res://cenas/jogo.tscn"
const AVISOS := {
	"motor": "Saiu uma versão que precisa do zip novo. Baixe o zip de novo na página de Releases.",
	"pasta": "Saiu versão nova, mas esta pasta não deixa gravar. Ponha o jogo noutra pasta, como Documentos.",
	"falhou": "Não deu para baixar a versão nova. O jogo tenta de novo na próxima vez.",
	"parado": "A internet parou no meio da atualização. O jogo tenta de novo na próxima vez.",
}

static var aviso := ""          ## o que a tela do jogo conta quando a cidade abre
var atualizador: Atualizador
var _texto: Label
var _barra: ProgressBar
var _pular: Button
var _foi := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Estilo.tema()
	_montar()
	if not Atualizador.ligado():
		_abrir()
		return
	atualizador = Atualizador.new()
	get_tree().root.add_child.call_deferred(atualizador)  # fora da cena, para continuar baixando com o jogo aberto
	await atualizador.ready
	atualizador.limpar()
	if atualizador.guardado():
		if await _trocar():
			return
		aviso = AVISOS.pasta
		_abrir()
		return
	atualizador.terminou.connect(_terminou)
	atualizador.procurar()

func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color8(5, 8, 8)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var meio := CenterContainer.new()
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(meio)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	meio.add_child(v)
	var t := Estilo.rotulo("AULAS DO MDK", 44, Estilo.AMARELO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var idade := Estilo.rotulo("18+   Tem terror, violência e palavrão. Dá para diminuir o sangue em Ajustes, no mapa.", 15, Estilo.CINZA)
	idade.name = "idade"
	idade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(idade)
	_texto = Estilo.rotulo("Abrindo a cidade...", 17)
	_texto.name = "texto"
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_texto)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(420, 16)
	_barra.show_percentage = false
	_barra.add_theme_stylebox_override("background", Estilo.caixa(Color(1, 1, 1, 0.12), 8, 0))
	_barra.add_theme_stylebox_override("fill", Estilo.caixa(Estilo.AMARELO, 8, 0))
	_barra.visible = false
	v.add_child(_barra)
	_pular = Button.new()
	_pular.text = "Jogar agora"
	_pular.tooltip_text = "A atualização termina de baixar durante o jogo e entra na próxima vez que você abrir."
	_pular.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pular.visible = false
	_pular.pressed.connect(_abrir)
	v.add_child(_pular)

func _process(_dt: float) -> void:
	if _foi or atualizador == null or not atualizador.baixando:
		return
	if not _pular.visible:
		_pular.visible = true
		_barra.visible = true
		_pular.grab_focus()
	_barra.value = atualizador.progresso() * 100.0
	_texto.text = "Baixando a versão de %s: %d de %d MB" % [atualizador.nova.texto, int(atualizador.progresso() * atualizador.nova.tamanho / 1e6), ceili(atualizador.nova.tamanho / 1e6)]

func _terminou(como: String) -> void:
	if como == "pronto":
		if await _trocar():
			return
		como = "pasta"
	aviso = AVISOS.get(como, "")
	_abrir()

func _trocar() -> bool:
	_texto.text = "Instalando a versão de %s..." % atualizador.nova.texto
	_barra.visible = false
	_pular.visible = false
	await get_tree().create_timer(0.3).timeout  # dá tempo de ler e de o arquivo ser solto
	if not atualizador.trocar():
		return false
	atualizador.reabrir()
	return true

func _abrir() -> void:
	if _foi:
		return
	_foi = true
	if atualizador and atualizador.terminou.is_connected(_terminou):
		atualizador.terminou.disconnect(_terminou)
	_texto.text = "Abrindo a cidade..."
	_barra.visible = false
	_pular.visible = false
	for i in 2:  # o texto aparece antes de a cidade travar a tela carregando
		await get_tree().process_frame
	get_tree().change_scene_to_file(JOGO)
