class_name Atualizador
extends Node
## Mantém o jogo de quem baixou o zip em dia sem baixar o zip de novo: confere versao.json no último release,
## baixa só o .pck e troca pelo da pasta do jogo. O .exe continua o mesmo.
## O pacote novo só entra com o jogo fechando, porque o Godot lê o .pck aberto durante a partida inteira:
##   baixa em AulasDoMDK.pck.baixando, confere e vira .pck.novo; na troca o antigo vira .pck.velho, e o jogo reabre.
## Quem decide a hora de cada coisa é scripts/interface/abertura.gd.

signal terminou(como: String)  ## "igual", "sem_rede", "motor", "pasta", "falhou", "parado" ou "pronto"

const ORIGEM := "https://github.com/DaniloFaarias/aulas-do-mdk/releases/download/windows-ultima/"
const FICHA := "versao.json"
var espera_ficha := 6.0        ## segundos para o GitHub responder antes de abrir o jogo assim mesmo
var espera_pedaco := 20.0      ## segundos sem chegar nada até desistir do pacote

var origem := ORIGEM
var pacote := ""               ## caminho do .pck em uso
var aqui := {}                 ## a ficha de dentro do pacote em uso
var nova := {}                 ## a ficha do release
var baixando := false
var _http: HTTPRequest
var _chegou := 0
var _parado := 0.0

static func ligado() -> bool:
	## Só no jogo exportado para computador (o zip): no editor, no robô e no navegador não há pacote para trocar.
	return OS.has_feature("pc") and OS.has_feature("template") and not ficha_daqui().is_empty() and FileAccess.file_exists(pacote_daqui())

static func pacote_daqui() -> String:
	return OS.get_executable_path().get_basename() + ".pck"

static func ficha_daqui() -> Dictionary:
	return ler_ficha(FileAccess.get_file_as_string("res://dados/" + FICHA)) if FileAccess.file_exists("res://dados/" + FICHA) else {}

static func ler_ficha(texto: String) -> Dictionary:
	## Ficha torta (página de erro, arquivo pela metade) vira vazia.
	var j := JSON.new()
	if j.parse(texto) != OK or not j.data is Dictionary:
		return {}
	var d: Dictionary = j.data
	return d if d.get("numero") is float and d.numero > 0.0 and d.get("texto") is String and d.get("godot") is String else {}

static func motor() -> String:
	var v := Engine.get_version_info()
	return "%d.%d.%d" % [v.major, v.minor, v.patch]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # o mapa pausa o jogo, e o pacote continua chegando
	if pacote == "":
		pacote = pacote_daqui()
	if aqui.is_empty():
		aqui = ficha_daqui()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("atualizar_de=http://127.0.0.1:"):  # teste no próprio computador; nenhum outro endereço vale
			origem = a.trim_prefix("atualizar_de=")
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.download_chunk_size = 1 << 18
	add_child(_http)

func limpar() -> void:
	## O pacote antigo só sai depois que o novo abriu.
	for f in [".velho", ".baixando"]:
		if FileAccess.file_exists(pacote + f):
			DirAccess.remove_absolute(pacote + f)

func guardado() -> bool:
	## Há um pacote já baixado noutra vez, inteiro e mais novo que este? O que não serve é apagado.
	if not FileAccess.file_exists(pacote + ".novo"):
		return false
	var f := ler_ficha(FileAccess.get_file_as_string(pacote + ".novo.json"))
	if serve(f) == "nova" and confere(pacote + ".novo", f):
		nova = f
		return true
	_apagar_novo()
	return false

func serve(f: Dictionary) -> String:
	if f.is_empty() or not f.get("sha256") is String or not f.get("tamanho") is float:
		return "sem_rede"
	if f.numero <= float(aqui.get("numero", 0.0)):
		return "igual"
	return "nova" if f.godot == motor() else "motor"  # o .exe não troca: Godot novo pede o zip novo

func procurar() -> void:
	## Lê a ficha do release e, se houver versão nova, baixa o pacote. Conta o fim em "terminou".
	_http.timeout = espera_ficha
	_http.download_file = ""
	_http.body_size_limit = 1 << 16
	if _http.request(origem + FICHA) != OK:
		terminou.emit.call_deferred("sem_rede")
		return
	var r: Array = await _http.request_completed
	nova = ler_ficha((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else {}
	var s := serve(nova)
	if s != "nova":
		terminou.emit(s)
		return
	var f := FileAccess.open(pacote + ".baixando", FileAccess.WRITE)
	if f == null:  # pasta protegida, como Arquivos de Programas
		terminou.emit("pasta")
		return
	f.close()
	baixando = true
	_chegou = 0
	_parado = 0.0
	_http.timeout = 0.0
	_http.body_size_limit = int(nova.tamanho)
	_http.download_file = pacote + ".baixando"
	if _http.request(origem + str(nova.get("pacote", "AulasDoMDK.pck"))) != OK:
		_acabar("falhou")
		return
	r = await _http.request_completed
	if not baixando:  # parou por falta de sinal
		return
	_http.download_file = ""  # solta o arquivo antes de mudar o nome
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200 or not confere(pacote + ".baixando", nova):
		_acabar("falhou")
		return
	_apagar_novo()
	var ficha := FileAccess.open(pacote + ".novo.json", FileAccess.WRITE)
	if ficha == null or DirAccess.rename_absolute(pacote + ".baixando", pacote + ".novo") != OK:
		_acabar("pasta")
		return
	ficha.store_string(JSON.stringify(nova))
	ficha.close()
	baixando = false
	terminou.emit("pronto")

func _process(dt: float) -> void:
	if not baixando:
		return
	var n := _http.get_downloaded_bytes()
	_parado = 0.0 if n != _chegou else _parado + dt
	_chegou = n
	if _parado > espera_pedaco:
		_http.cancel_request()
		_acabar("parado")

func _acabar(como: String) -> void:
	baixando = false
	if FileAccess.file_exists(pacote + ".baixando"):
		DirAccess.remove_absolute(pacote + ".baixando")
	terminou.emit(como)

func _apagar_novo() -> void:
	for f in [".novo", ".novo.json"]:
		if FileAccess.file_exists(pacote + f):
			DirAccess.remove_absolute(pacote + f)

func progresso() -> float:
	return clampf(_chegou / maxf(1.0, float(nova.get("tamanho", 1.0))), 0.0, 1.0)

static func confere(arquivo: String, f: Dictionary) -> bool:
	## Tamanho e SHA-256 iguais aos da ficha: pacote pela metade nunca entra no lugar do bom.
	var a := FileAccess.open(arquivo, FileAccess.READ)
	if a == null or a.get_length() != int(f.tamanho):
		return false
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	while a.get_position() < a.get_length():
		h.update(a.get_buffer(1 << 20))
	return h.finish().hex_encode() == str(f.sha256).to_lower()

func trocar() -> bool:
	## Põe o .novo no lugar. Se algo falhar no meio, o antigo volta. Depois disto, feche o jogo na hora.
	if DirAccess.rename_absolute(pacote, pacote + ".velho") != OK:
		return false
	if DirAccess.rename_absolute(pacote + ".novo", pacote) != OK:
		DirAccess.rename_absolute(pacote + ".velho", pacote)
		return false
	if FileAccess.file_exists(pacote + ".novo.json"):
		DirAccess.remove_absolute(pacote + ".novo.json")
	return true

func reabrir() -> void:
	var args := OS.get_cmdline_args()
	var meus := OS.get_cmdline_user_args()
	if not meus.is_empty():
		args.append("--")
		args.append_array(meus)
	OS.set_restart_on_exit(true, args)
	get_tree().quit()
