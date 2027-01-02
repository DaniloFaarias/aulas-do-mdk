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
var cartazes: Cartazes         ## os quadros e a música, que continuam por cima até a cidade estar pronta

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Estilo.tema()
	Ajustes.carregar()
	Ajustes.por_tela()   # quem escolheu janela sai da tela cheia já aqui
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Ajustes.volume, 0.0001)))
	cartazes = Cartazes.new()
	get_tree().root.add_child.call_deferred(cartazes)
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

func _exit_tree() -> void:
	if is_instance_valid(cartazes):
		cartazes.queue_free()

func _montar() -> void:
	var v := VBoxContainer.new()   # embaixo, à esquerda, por cima dos quadros
	v.add_theme_constant_override("separation", 6)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	v.offset_left = 56
	v.offset_right = -56
	v.offset_top = -62
	v.offset_bottom = -62
	var idade := Estilo.rotulo("18+   Tem terror, violência e palavrão. Dá para diminuir o sangue em Ajustes, no mapa.", 15, Estilo.CLARO, false, 6)
	idade.name = "idade"
	v.add_child(idade)
	_texto = Estilo.rotulo("Abrindo a cidade...", 17, Estilo.CLARO, false, 6)
	_texto.name = "texto"
	v.add_child(_texto)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(420, 10)
	_barra.show_percentage = false
	_barra.add_theme_stylebox_override("background", Estilo.caixa(Color(1, 1, 1, 0.12), 8, 0))
	_barra.add_theme_stylebox_override("fill", Estilo.caixa(Estilo.AMARELO, 8, 0))
	_barra.visible = false
	v.add_child(_barra)
	_pular = Button.new()
	_pular.text = "Jogar agora"
	_pular.tooltip_text = "A atualização termina de baixar durante o jogo e entra na próxima vez que você abrir."
	_pular.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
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
	_barra.visible = true
	_pular.visible = false
	ResourceLoader.load_threaded_request(JOGO)   # os arquivos vêm por trás, e os quadros continuam andando
	var quanto := []
	while ResourceLoader.load_threaded_get_status(JOGO, quanto) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_barra.value = quanto[0] * 90.0
		await get_tree().process_frame
	_barra.value = 92.0
	_texto.text = "Montando as ruas..."
	while is_instance_valid(cartazes) and cartazes._t < 3.0:   # a montagem para a tela um instante: antes, um quadro inteiro já entrou
		await get_tree().process_frame
	var cena := (ResourceLoader.load_threaded_get(JOGO) as PackedScene).instantiate()
	var raiz := get_tree().root
	var c := cartazes
	raiz.add_child(cena)
	get_tree().current_scene = cena
	if is_instance_valid(c):
		c.esperar(cena)
	cartazes = null  # daqui em diante ele se cuida
	queue_free()
