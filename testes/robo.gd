extends Node
## Joga sozinho e confere se o mundo funciona.
## Uso: godot --headless --path . --fixed-fps 60 res://testes/robo.tscn
## Com "-- fotos" (e janela), salva imagens em testes/fotos/
## Sem mais nada, roda tudo. Para ter resposta mais cedo, rode as partes ao mesmo tempo, cada uma num
## processo: "-- pista", "-- rua"... Cada arquivo de testes/partes/ é uma parte, com o nome do arquivo.
## O mundo é a região grande; "-- grade" roda na cidade antiga, e as partes que são só dela abrem ela sozinhas.
## Um "1de3" depois do nome faz só a primeira terça parte, nas partes que se dividem (cenas e missoes).

var jogo: Jogo
var fotos := false
var _tempo := 0.0
var _falhas: Array[String] = []

class Vigia extends Logger:
	## Erro de script também reprova: uma prova que nem rodou não pode contar como passada.
	var erros: Array[String] = []
	func _log_error(_f: String, arquivo: String, linha: int, _c: String, porque: String, _e: bool, tipo: int, _p: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			erros.append("%s:%d %s" % [arquivo, linha, porque])

var _vigia := Vigia.new()


static func partes() -> Array:
	## Os nomes de todas as partes, na pasta delas.
	var r := []
	for f in DirAccess.get_files_at("res://testes/partes"):
		if f.ends_with(".gd"):
			r.append(f.get_basename())
	return r

func _ready() -> void:
	OS.add_logger(_vigia)
	var pede := OS.get_cmdline_user_args()
	fotos = "fotos" in pede
	Partida.salvar = false
	Ceu.sorteia = false  # o tempo só vira quando a prova pede
	var quais := partes()
	for a in pede:
		if not (a in quais or a == "fotos" or a in ["nova", "grade"] or (a.length() == 4 and a.substr(1, 2) == "de")):
			_confere(false, "não existe a parte '%s'" % a, quais)  # erro de digitação não passa por sucesso
	if quais.any(func(q): return q in pede):
		quais = quais.filter(func(q): return q in pede)
	var fila: Array[ParteRobo] = []
	for q in quais:
		var script: GDScript = load("res://testes/partes/%s.gd" % q)
		if not script or not script.can_instantiate():
			_confere(false, "a parte '%s' compila" % q)  # senão o robô ficava pendurado
			continue
		var p: ParteRobo = script.new()
		p.robo = self
		p.name = q
		fila.append(p)
	# as da cidade antiga por último, para trocar de mundo uma vez só
	fila.sort_custom(func(a, b): return a.ordem + 1000 * int(a.na_grade) < b.ordem + 1000 * int(b.na_grade))
	for p in fila:
		if p.precisa_da_cidade:
			await _abrir_cidade(not ("grade" in pede or p.na_grade), p.na_grade)
		add_child(p)
		await p.jogar()
		p.queue_free()
	_confere(_vigia.erros.is_empty(), "nenhum erro de script", ", ".join(_vigia.erros.slice(0, 3)))
	if _falhas.is_empty():
		print("ROBO: passou, %.0f s de jogo" % _tempo)
	for f in _falhas:
		printerr("ROBO: FALHOU ", f)
	get_tree().quit(0 if _falhas.is_empty() else 1)

func _abrir_cidade(nova: bool, do_zero: bool) -> void:
	if jogo:
		if (jogo.cidade is CidadeNova) == nova and not do_zero:
			return
		jogo.queue_free()  # muda de mundo, ou a parte confere o começo da partida
		await get_tree().process_frame
		await get_tree().process_frame
	Jogo.mundo_novo = nova
	jogo = (load("res://cenas/jogo.tscn") as PackedScene).instantiate()
	add_child(jogo)
	jogo.local.set_physics_process(false)
	RenderingServer.render_loop_enabled = not fotos  # sem isso as fotos demoram demais

func _confere(ok: bool, nome: String, detalhe = "") -> void:
	print("  ", "ok   " if ok else "ERRO ", nome, "  ", detalhe)
	if not ok:
		_falhas.append(nome)

func _foto(nome: String, giro := INF, incl := -0.15) -> void:
	if not fotos:
		return
	if giro != INF:
		jogo.local.virar_para(giro, incl)
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	jogo.local._sem_mouse = -99.0
	for i in 3:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://testes/fotos/%s.png" % nome)
	RenderingServer.render_loop_enabled = false
