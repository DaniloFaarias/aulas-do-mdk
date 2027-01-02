class_name Ajustes
extends RefCounted
## O que cada um ajusta no seu computador: som, mouse e imagem. Não é estado da partida.

static var arquivo := "user://ajustes.json"
static var volume := 1.0
static var sensibilidade := 1.0     ## multiplica o giro da câmera pelo mouse
static var vibra := true             ## o controle treme no tiro, na pancada e na batida
static var assiste := true           ## no controle, a mira gruda em quem está perto do centro
static var dicas := true             ## a caixinha que ensina os controles, uma vez cada
static var tela_cheia := OS.has_feature("cheia")  ## o jogo do Windows já abre assim (project.godot, mode.cheia); editor, robô e navegador, em janela
static var leve := OS.has_feature("web") or OS.get_environment("MDK_LEVE") == "1"  ## no navegador: metade dos carros e da gente, sem capim, vista mais curta
static var escala := 0.5 if leve else 1.0  ## resolução do 3D; a interface é sempre inteira
static var sombra := 0 if leve else 2      ## 0 sem, 1 média, 2 alta

static var sangue := true            ## falso: nada de sangue nem de pedaço voando, na história

static func carregar() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(arquivo)) if FileAccess.file_exists(arquivo) else null
	if d is Dictionary:
		volume = clampf(float(d.get("volume", volume)), 0.0, 1.0)
		sensibilidade = clampf(float(d.get("sensibilidade", sensibilidade)), 0.2, 3.0)
		vibra = bool(d.get("vibra", vibra))
		assiste = bool(d.get("assiste", assiste))
		dicas = bool(d.get("dicas", dicas))
		tela_cheia = bool(d.get("cheia", tela_cheia))  # "tela_cheia", de antes, gravava "não" até para quem nunca escolheu
		escala = clampf(float(d.get("escala", escala)), 0.5, 1.0)
		sombra = clampi(int(d.get("sombra", sombra)), 0, 2)
		sangue = bool(d.get("sangue", sangue))

static func guardar() -> void:
	var f := FileAccess.open(arquivo, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"volume": volume, "sensibilidade": sensibilidade, "vibra": vibra, "assiste": assiste, "dicas": dicas, "cheia": tela_cheia, "escala": escala, "sombra": sombra, "sangue": sangue}))

static func aplicar(jogo: Jogo) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	jogo.get_viewport().scaling_3d_scale = escala
	jogo.get_viewport().msaa_3d = Viewport.MSAA_4X if escala >= 1.0 else (Viewport.MSAA_2X if escala > 0.6 else Viewport.MSAA_DISABLED)
	jogo.ceu._sol.shadow_enabled = sombra > 0
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][sombra], true)
	for n in jogo.get_tree().get_nodes_in_group("sangue"):
		n.visible = sangue
	por_tela()

static func por_tela() -> void:
	## Tela cheia sem borda, para o Alt+Tab ser rápido, ou janela. Só mexe quando muda.
	if DisplayServer.get_name() == "headless" or not Partida.salvar:  # o robô e as fotos ficam como abriram
		return
	var cheia := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if cheia == tela_cheia:
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
	if not tela_cheia:  # quem abriu cheio nunca teve janela: dá um tamanho a ela, no meio
		var area := DisplayServer.screen_get_usable_rect()
		var tam := Vector2i(Vector2(area.size) * 0.8)
		DisplayServer.window_set_size(tam)
		DisplayServer.window_set_position(area.position + (area.size - tam) / 2)

static func tecla_da_tela(e: InputEvent) -> bool:
	## F11 ou Alt+Enter.
	return e is InputEventKey and (e.physical_keycode == KEY_F11 or e.alt_pressed and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])

static func alternar_tela() -> void:
	tela_cheia = not tela_cheia
	por_tela()
	guardar()
