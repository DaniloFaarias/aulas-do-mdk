class_name Paginas
extends Control
## As abas que não são o mapa: missões, turma, poderes e ajustes. Refeitas cada vez que abrem.

const LARGURA := 1040.0
## O que cada poder faz, em ordem de tecla. Alcance, duração e recarga saem de dados/poderes.json.
const FAZ := {
	"danilo": ["Apaga as luzes da cidade. Inspetor e viatura perdem todo mundo de vista.", "Inspetores e gente da rua por perto ficam encantados e param de atacar.", "Some da vista de todos. Falha uma vez em cada cinco."],
	"enzo": ["Enche o fôlego da turma, que não cansa enquanto durar.", "Gira e joga longe os inspetores em volta.", "Corre muito e não leva dano. No fim, fica sem fôlego."],
	"jojo": ["Cura toda a turma que estiver perto.", "Some da vista de todos.", "Não leva dano, e inspetor que encosta voa."],
	"davi": ["Quatro filhos distraem os inspetores, pegam itens e correm até o objetivo.", "Gira de cabeça para baixo e solta ondas que derrubam.", "Zera o procurado na conversa e manda os inspetores embora."],
	"alizum": ["Tira os inspetores de perto da cidade por um bom tempo.", "Some e reaparece lá na frente, para onde a câmera olha.", "Faz no chão um círculo onde inspetor não entra."],
	"kevin": ["Chama o fusca. Cabe a turma.", "Chama a moto.", "A turma fica rápida, não cansa e não leva dano. Derruba quem estiver perto."],
	"dias": ["Voa e leva junto o amigo mais perto.", "A aranha corre até o inspetor mais perto e o prende na teia."],
	"negueba": ["Inspetores e pedestres largam tudo e dançam.", "Avança de costas, derruba inspetor e empurra carro vazio.", "Cada pessoa por perto paga por uma foto, e os inspetores vão embora."],
	"mauro": ["Congela inspetores e gente da rua.", "Joga com o inspetor mais perto. Se você apanhar, a conexão cai.", "Surfa em qualquer chão, depressa e sem cansar."],
	"souza": ["A cidade alucina, e inspetor e viatura se perdem.", "Grita, e todo mundo sai correndo.", "Deixa lento quem persegue e recupera a sua vida e o seu fôlego."],
}

var mapa: TelaMapa
var _rola := ScrollContainer.new()
var _lista: VBoxContainer
var nav := Navegador.new()     ## quem mexe na página pelo controle

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = TelaMapa.ALTO
	offset_bottom = -TelaMapa.BAIXO
	var fundo := ColorRect.new()
	fundo.color = Color8(30, 34, 39)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	add_child(_rola)
	_rola.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rola.offset_top = 14
	_rola.offset_bottom = -10
	_rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nav.rola = _rola
	add_child(nav)

func mostrar(aba: int) -> void:
	visible = aba > 0
	if _lista:
		_rola.remove_child(_lista)
		_lista.queue_free()
		_lista = null
	if aba == 0:
		return
	_lista = VBoxContainer.new()
	_lista.custom_minimum_size.x = LARGURA
	_lista.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_lista.add_theme_constant_override("separation", 5)
	_rola.add_child(_lista)
	_rola.scroll_vertical = 0
	[_missoes, _turma, _poderes, _ajustes, _controles][aba - 1].call()
	nav.nova(_lista)

# ---------- peças ----------

func _linha(ao_clicar := Callable(), alto := 40.0, margem := 6) -> HBoxContainer:
	## Uma faixa arredondada; clicável, se tiver o que fazer.
	var p := PanelContainer.new()
	p.custom_minimum_size.y = alto
	var normal := Estilo.caixa(Color(1, 1, 1, 0.07), 8, margem)
	p.add_theme_stylebox_override("panel", normal)
	if ao_clicar.is_valid():
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.set_meta("clique", ao_clicar)
		p.mouse_entered.connect(func(): p.add_theme_stylebox_override("panel", Estilo.caixa(Color(1, 1, 1, 0.16), 8, margem)))
		p.mouse_exited.connect(func(): p.add_theme_stylebox_override("panel", normal))
		p.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, p.size).has_point(e.position):
				ao_clicar.call())
	p.mouse_filter = Control.MOUSE_FILTER_PASS  # a roda do mouse continua rolando a lista
	_lista.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var folga := MarginContainer.new()
	folga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["left", "right"]:
		folga.add_theme_constant_override("margin_" + lado, 6)
	p.add_child(folga)
	folga.add_child(h)
	return h

func _sinal(h: HBoxContainer, m: Dictionary) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(28, 24)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		if m.has("botao"):
			Glifo.desenhar(c, Vector2(14, 12), m.botao, 12.0)
		else:
			Estilo.icone(c, Vector2(14, 12), m))
	h.add_child(c)

func _coluna(h: HBoxContainer, l: Label, larg := 0.0) -> Label:
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if larg > 0.0:
		l.custom_minimum_size.x = larg
		l.clip_text = true
	else:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return l

func _texto(h: HBoxContainer, titulo: String, lado: String, corpo: String) -> void:
	## Título com um complemento cinza e, embaixo, um texto que quebra linha.
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	h.add_child(v)
	var t := HBoxContainer.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_constant_override("separation", 10)
	t.add_child(Estilo.rotulo(titulo, 17, Estilo.CLARO, true))
	t.add_child(Estilo.rotulo(lado, 13, Estilo.CINZA))
	v.add_child(t)
	var c := Estilo.rotulo(corpo, 14, Color(0.84, 0.85, 0.82))
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(c)

# ---------- missões ----------

static func estado(id: String) -> String:
	if Partida.missao == id:
		return "Em andamento"
	if id in Partida.feitas:
		return "Feita"
	if not Jogo.aberta(id):
		return "Depois de " + Partida.missoes[Partida.falta_antes(id)].titulo
	return "Só de noite" if Partida.missoes[id].get("so_a_noite", false) else "Nova"

func _missoes() -> void:
	var cid := mapa.tela.jogo.cidade
	_lista.add_theme_constant_override("separation", 2)  # vinte e uma missões cabem numa tela só
	var topo := _linha(Callable(), 26.0)
	_coluna(topo, Estilo.rotulo("%d de %d feitas. Escolha uma missão para marcar a rota até ela." % [Partida.feitas.size(), Partida.missoes.size()], 13, Estilo.CINZA))
	for id in Partida.missoes:
		var m: Dictionary = Partida.missoes[id]
		var e := estado(id)
		var h := _linha(marcar_missao.bind(id), 21.0, 1)
		h.get_parent().get_parent().name = "missao_" + id
		var feita := e == "Feita"
		_sinal(h, {"forma": "o", "raio": 9.0, "cor": Estilo.CINZA if feita else (Estilo.ROXO if e == "Em andamento" else Estilo.AMARELO), "letra": Tela.letra_da_missao(m)})
		_coluna(h, Estilo.rotulo(m.titulo, 15, Estilo.CLARO, true))
		_coluna(h, Estilo.rotulo("A turma" if m.dono == "turma" else Partida.personagens[m.dono].nome, 14), 120)
		_coluna(h, Estilo.rotulo(cid.bairro(cid.pontos[m.inicio]), 14, Estilo.CINZA), 200)
		_coluna(h, Estilo.rotulo(e, 14, {"Feita": Estilo.VERDE, "Em andamento": Estilo.ROXO}.get(e, Estilo.AMARELO)), 120)
		_coluna(h, Estilo.rotulo(Estilo.dinheiro(int(m.recompensa * (0.4 if feita else 1.0))), 15, Estilo.CLARO, true), 80).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func marcar_missao(id: String) -> void:
	var t := mapa.tela
	# a que já começou segue o objetivo; as outras, o lugar onde começam
	t.ponto = Vector3.INF if Partida.missao == id else t.jogo.cidade.pontos[Partida.missoes[id].inicio] * Vector3(1, 0, 1)
	mapa.trocar_aba(0)
	var fim := t.rota.destino()
	if fim != Vector3.INF:
		mapa.enquadrar(t.jogo.jogador.global_position, fim)

# ---------- turma e poderes ----------

func _turma() -> void:
	for k in Jogo.TURMA.size():
		var id: String = Jogo.TURMA[k]
		var d: Dictionary = Partida.personagens[id]
		var eu: bool = mapa.tela.jogo.jogador.id == id
		var h := _linha(_trocar.bind(id), 52.0)
		h.get_parent().get_parent().name = "turma_" + id
		_sinal(h, {"forma": "q", "raio": 11.0, "cor": Estilo.AMARELO if eu else Estilo.CLARO, "letra": str((k + 1) % 10)})
		_texto(h, d.nome, d.papel + (", é você agora" if eu else ""), d.jeito if Jogo.liberado(id) else "Sumiu. A última mensagem dele veio do colégio.")

func _trocar(id: String) -> void:
	var j := mapa.tela.jogo
	if j.jogador.vida > 0.0 and j.jogador.id != id and Jogo.liberado(id):
		j.trocar(id)
		mostrar(2)

func _poderes() -> void:
	var j := mapa.tela.jogo.jogador
	var topo := _linha(Callable(), 30.0)
	_coluna(topo, Estilo.rotulo("Poderes de %s. Só funcionam a pé. Troque de personagem na aba Turma ou com %s." % [Partida.personagens[j.id].nome, "os números" if not Controles.no_controle else Controles.nome("roda_turma")], 13, Estilo.CINZA))
	var l := Poderes.lista(j.id)
	for i in l.size():
		var d: Dictionary = l[i]
		var h := _linha(Callable(), 84.0)
		_sinal(h, {"forma": "q", "raio": 12.0, "cor": Estilo.AMARELO, "letra": "QRV"[i]} if not Controles.no_controle else {"botao": Controles.botao("poder_%d" % (i + 1))})
		var n := ["recarga %d s" % int(d.recarga)]
		if d.has("dura"):
			n.append("dura %s s" % str(d.dura).trim_suffix(".0").replace(".", ","))
		if d.has("raio"):
			n.append("alcança %s m" % str(d.raio).trim_suffix(".0").replace(".", ","))
		var falta := mapa.tela.jogo.poderes.falta(j, i)
		_texto(h, d.nome, ", ".join(n), "%s\n“%s”" % [FAZ[j.id][i], Controles.texto(d.fala)])
		var r := _coluna(h, Estilo.rotulo("Pronto" if falta <= 0.0 else "volta em %d s" % ceili(falta), 14, Estilo.VERDE if falta <= 0.0 else Estilo.CINZA), 110)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

# ---------- controles ----------

const LISTA := [["A pé", [["Andar", "andar"], ["Olhar", "olhar"], ["Correr", "correr"], ["Pular e subir", "pular"], ["Entrar no carro e usar", "usar"], ["Soco", "golpear"],
		["Esquivar", "esquivar"], ["Agachar", "agachar"], ["Mirar", "mirar"], ["Atirar", "atirar"], ["Recarregar", "recarregar"], ["Roda de armas", "arma_roda"],
		["Ver os poderes", "ver_poderes"], ["Poder 1", "poder_1"], ["Poder 2", "poder_2"], ["Poder 3", "poder_3"], ["Lanterna", "lanterna"], ["Trocar de personagem", "roda_turma"],
		["Chamar a turma", "turma"], ["Esperar a noite", "dormir"], ["Olhar para trás", "olhar_tras"], ["Mergulhar", "mergulhar"]]],
	["No carro e no barco", [["Acelerar", "acelerar"], ["Frear e ré", "re"], ["Freio de mão", "freio_mao"], ["Nitro", "nitro"], ["Buzina", "buzina"], ["Canhão do Jocar", "canhao"], ["Começar ou largar um bico", "bico"], ["Trocar a estação", "radio_proxima"], ["Roda do rádio", "roda_radio"], ["Sair", "usar"]]],
	["Voando", [["Subir e acelerar", "subir"], ["Descer e frear", "descer"], ["Jetpack sobe", "jato_sobe"], ["Jetpack desce", "jato_desce"], ["Liga e desliga o jetpack", "jato"], ["Mapa e pausa", "mapa"]]]]

func _controles() -> void:
	## Tudo que se faz, com a tecla e com o botão, em duas colunas.
	_lista.add_theme_constant_override("separation", 3)
	for g in LISTA:
		_coluna(_linha(Callable(), 24.0, 2), Estilo.rotulo(g[0], 15, Estilo.AMARELO, true))
		for i in range(0, g[1].size(), 2):
			var h := _linha(Callable(), 26.0, 1)
			for q in g[1].slice(i, i + 2):
				_coluna(h, Estilo.rotulo(q[0], 14))
				_coluna(h, Estilo.rotulo(Controles.NOMES[q[1]][0], 13, Estilo.CINZA if Controles.no_controle else Estilo.CLARO, true), 110)
				var c := Control.new()
				c.custom_minimum_size = Vector2(52, 26)
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				c.draw.connect(func(): Glifo.desenhar(c, Vector2(26, 11), Controles.botao(q[1]), 9.5, not Controles.no_controle))
				h.add_child(c)

# ---------- ajustes ----------

func _ajustes() -> void:
	_salvos()
	_deslizador("Volume", "volume", 0.0, 1.0)
	_deslizador("Sensibilidade da câmera", "sensibilidade", 0.2, 3.0)
	_escolha("Tela cheia (F11 ou Alt+Enter)", "tela_cheia", [["Não", false], ["Sim", true]])
	_escolha("Resolução do 3D", "escala", [["50%", 0.5], ["75%", 0.75], ["100%", 1.0]])
	_escolha("Sombra do sol", "sombra", [["Sem", 0], ["Média", 1], ["Alta", 2]])
	_escolha("Sangue", "sangue", [["Menos", false], ["Normal", true]])
	_escolha("Mira assistida no controle", "assiste", [["Não", false], ["Sim", true]])
	_escolha("Controle vibra", "vibra", [["Não", false], ["Sim", true]])
	_dicas()
	var h := _linha(Callable(), 30.0)
	_coluna(h, Estilo.rotulo("Se o jogo estiver lento, baixe a resolução e a sombra. F3 mostra os quadros por segundo.", 13, Estilo.CINZA))
	_codigos()
	_turma_online()

func _dicas() -> void:
	_escolha("Dicas de controle", "dicas", [["Não", false], ["Sim", true]])
	var h := _linha(Callable(), 52.0)
	_coluna(h, Estilo.rotulo("Cada dica aparece uma vez, na hora em que serve.", 13, Estilo.CINZA))
	var b: Button
	b = _botao("dicas_de_novo", "Ver dicas de novo", 176, func():
		Ajustes.dicas = true
		Ajustes.guardar()
		mapa.tela.dicas.de_novo()
		mostrar(4)
		mapa.tela.falar("As dicas voltam a aparecer.", 3.0))
	h.add_child(b)

func _codigos() -> void:
	## O mesmo que digitar no meio do jogo, para quem está no controle. Os segredos só aparecem depois de usados.
	var h := _linha(Callable(), 52.0)
	_coluna(h, Estilo.rotulo("Códigos", 17, Estilo.CLARO, true))
	_coluna(h, Estilo.rotulo("Digite a palavra no meio do jogo, ou aqui.", 13, Estilo.CINZA))
	var campo := LineEdit.new()
	campo.name = "codigo"
	campo.placeholder_text = "Palavra"
	campo.custom_minimum_size.x = 220
	campo.set_meta("letras", true)
	h.add_child(campo)
	campo.text_submitted.connect(func(t: String):
		if mapa.tela.jogo.codigos.tentar(t):
			mapa.tela.abrir_mapa(false)
		else:
			campo.text = ""
			campo.placeholder_text = "Não é nenhum")

var _certeza := ""   ## botão perigoso que já levou o primeiro clique: o segundo confirma

func _botao(nome: String, texto: String, larg: float, ao: Callable) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.x = larg
	b.pressed.connect(ao)
	return b

func _salvos() -> void:
	## Jogos salvos, como no GTA: cada um guarda a sua história. O que está em uso se salva sozinho.
	var t := _linha(Callable(), 34.0)
	_coluna(t, Estilo.rotulo("Jogos salvos", 17, Estilo.CLARO, true))
	for n in range(1, Partida.VAGAS + 1):
		var r := Partida.resumo(n)
		var h := _linha(Callable(), 48.0)
		h.name = "salvo_%d" % n
		var em_uso := n == Partida.vaga
		var texto := "Jogo %d: vazio" % n
		if not r.is_empty():
			var nome: String = Partida.personagens.get(r.quem, {}).get("nome", "")
			texto = "Jogo %d: %d de %d missões, R$ %d%s%s" % [n, r.feitas, r.total, r.dinheiro, (", " + nome) if nome != "" else "", ("   " + _data(r.data)) if r.data != "" else ""]
		_coluna(h, Estilo.rotulo(texto + ("   (em uso)" if em_uso else ""), 15, Estilo.AMARELO if em_uso else Estilo.CLARO, em_uso))
		h.add_child(_botao("salvar_%d" % n, "Salvar aqui" if _certeza != "salvar_%d" % n else "Por cima?", 118, _salvar.bind(n, r.is_empty() or em_uso)))
		if not em_uso:
			h.add_child(_botao("carregar_%d" % n, "Carregar" if not r.is_empty() else "Começar", 100, _carregar.bind(n)))
	var z := _linha(Callable(), 44.0)
	_coluna(z, Estilo.rotulo("Recomeçar a história no jogo %d apaga o que foi feito nele." % Partida.vaga, 14, Estilo.CINZA))
	z.add_child(_botao("recomecar", "Recomeçar" if _certeza != "recomecar" else "Tem certeza?", 130, func():
		if _certeza != "recomecar":
			_certeza = "recomecar"
			mostrar(4)
			return
		_certeza = ""
		Partida.recomecar()
		_recarregar()))

static func _data(iso: String) -> String:
	## "2027-01-01T12:30:05" vira "01/01 12:30".
	if iso.length() < 16:
		return iso
	return "%s/%s %s" % [iso.substr(8, 2), iso.substr(5, 2), iso.substr(11, 5)]

func _salvar(n: int, livre: bool) -> void:
	if not livre and _certeza != "salvar_%d" % n:  # por cima de outra história: pede o segundo clique
		_certeza = "salvar_%d" % n
		mostrar(4)
		return
	_certeza = ""
	Partida.salvar_em(n)
	mapa.tela.falar("Jogo salvo no espaço %d." % n, 3.0)
	mostrar(4)

func _carregar(n: int) -> void:
	_certeza = ""
	Partida.carregar(n)
	_recarregar()

func _recarregar() -> void:
	## O jogo abre de novo com a história escolhida. No robô não: ele confere sem trocar de cena.
	if mapa.tela.jogo.get_parent() == get_tree().root:
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		mostrar(4)

static func ips() -> String:
	## Os endereços que a turma digita para entrar. Quem está na mesma casa não precisa do Radmin, e quem não o tem
	## não chega no 26.x.x.x; por isso aparecem os dois.
	var e := RedeCasa.enderecos()
	var l := []
	if not e.casa.is_empty():
		l.append("na mesma casa, %s" % " ou ".join(e.casa.slice(0, 2)))
	if not e.radmin.is_empty():
		l.append("pelo Radmin, %s" % e.radmin[0])
	return "; ".join(l) if not l.is_empty() else "este computador está sem rede"

func _turma_online() -> void:
	## Hospedar ou entrar na partida de alguém. Veja Rede.
	var jogo: Jogo = mapa.tela.jogo
	var t := _linha(Callable(), 34.0)
	_coluna(t, Estilo.rotulo("Jogar com a turma", 17, Estilo.CLARO, true))
	var h := _linha(Callable(), 52.0)
	var ligada := jogo.rede != null and Rede.modo != ""
	if ligada:
		var quem := "Você hospeda. IP para a turma: %s." % ips() if Rede.modo == "hospedar" else "Você está na partida de %s." % Rede.ip
		_coluna(h, Estilo.rotulo("%s Em campo: %d." % [quem, jogo.rede.bonecos.size() + 1], 15))
		var sair := Button.new()
		sair.name = "rede_sair"
		sair.text = "Sair da partida"
		sair.focus_mode = Control.FOCUS_NONE
		sair.pressed.connect(func():
			jogo.rede._limpar()
			jogo.rede.queue_free()
			jogo.rede = null
			mostrar(4))
		h.add_child(sair)
		return
	var hospedar := Button.new()
	hospedar.name = "rede_hospedar"
	hospedar.text = "Hospedar"
	hospedar.focus_mode = Control.FOCUS_NONE
	hospedar.custom_minimum_size.x = 120
	hospedar.pressed.connect(func():
		Rede.modo = "hospedar"
		jogo.abrir_rede()
		mostrar(4))
	h.add_child(hospedar)
	var campo := LineEdit.new()
	campo.name = "rede_ip"
	campo.placeholder_text = "IP de quem hospeda"
	campo.text = "" if Rede.ip == "127.0.0.1" else Rede.ip
	campo.custom_minimum_size.x = 220
	h.add_child(campo)
	var entrar := Button.new()
	entrar.name = "rede_entrar"
	entrar.text = "Entrar"
	entrar.focus_mode = Control.FOCUS_NONE
	entrar.custom_minimum_size.x = 100
	entrar.pressed.connect(func():
		if campo.text.strip_edges().count(".") != 3:
			campo.placeholder_text = "Digite o IP, tipo 192.168.0.10"
			return
		Rede.ip = campo.text.strip_edges()
		Rede.modo = "entrar"
		jogo.abrir_rede()
		mostrar(4))
	h.add_child(entrar)
	# quem hospeda na mesma rede aparece sozinho, sem digitar IP
	var acha := _linha(Callable(), 40.0)
	var casa := RedeCasa.new()
	casa.name = "rede_casa"
	acha.add_child(casa)
	var mostra := func():
		for c in acha.get_children():
			if c is Control:
				acha.remove_child(c)
				c.queue_free()
		if casa.partidas.is_empty():
			_coluna(acha, Estilo.rotulo("Procurando partidas nesta rede...", 14, Estilo.CINZA))
		for ip in casa.partidas:
			var b := Button.new()
			b.name = "rede_achou"
			b.text = "Entrar na partida de %s (%d em campo)" % [casa.partidas[ip].nome, casa.partidas[ip].em_campo]
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(func():
				Rede.ip = ip
				Rede.modo = "entrar"
				jogo.abrir_rede()
				mostrar(4))
			acha.add_child(b)
	casa.mudou.connect(mostra)
	mostra.call()
	var d := _linha(Callable(), 48.0)
	var aviso := Estilo.rotulo("Seu IP: %s. Longe um do outro: todos na mesma sala do Radmin VPN. Não conecta? Em quem hospeda: Firewall do Windows, Permitir um aplicativo, marque AulasDoMDK em privada e pública (porta %d UDP)." % [ips(), Rede.PORTA], 13, Estilo.CINZA)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coluna(d, aviso)

static func _valor(campo: String) -> Variant:
	match campo:
		"volume": return Ajustes.volume
		"sensibilidade": return Ajustes.sensibilidade
		"tela_cheia": return Ajustes.tela_cheia
		"vibra": return Ajustes.vibra
		"assiste": return Ajustes.assiste
		"dicas": return Ajustes.dicas
		"escala": return Ajustes.escala
		"sangue": return Ajustes.sangue
	return Ajustes.sombra

func _mudar(campo: String, v: Variant) -> void:
	match campo:
		"volume": Ajustes.volume = v
		"sensibilidade": Ajustes.sensibilidade = v
		"tela_cheia": Ajustes.tela_cheia = v
		"vibra": Ajustes.vibra = v
		"assiste": Ajustes.assiste = v
		"dicas": Ajustes.dicas = v
		"escala": Ajustes.escala = v
		"sangue": Ajustes.sangue = v
		"sombra": Ajustes.sombra = v
	Ajustes.aplicar(mapa.tela.jogo)
	Ajustes.guardar()

func _deslizador(nome: String, campo: String, de: float, ate: float) -> void:
	var h := _linha(Callable(), 52.0)
	_coluna(h, Estilo.rotulo(nome, 16))
	var s := HSlider.new()
	s.name = campo
	s.min_value = de
	s.max_value = ate
	s.step = 0.05
	s.value = _valor(campo)
	s.scrollable = false
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size.x = 340
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(1, 1, 1, 0.18)
	trilho.set_corner_radius_all(4)
	trilho.content_margin_top = 4
	trilho.content_margin_bottom = 4
	var cheio := trilho.duplicate()
	cheio.bg_color = Estilo.AMARELO
	s.add_theme_stylebox_override("slider", trilho)
	s.add_theme_stylebox_override("grabber_area", cheio)
	s.add_theme_stylebox_override("grabber_area_highlight", cheio)
	h.add_child(s)
	var v := _coluna(h, Estilo.rotulo("%d%%" % roundi(s.value * 100), 15, Estilo.CLARO, true), 60)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(x):
		v.text = "%d%%" % roundi(x * 100)
		_mudar(campo, x))

func _escolha(nome: String, campo: String, opcoes: Array) -> void:
	var h := _linha(Callable(), 52.0)
	_coluna(h, Estilo.rotulo(nome, 16))
	var grupo := ButtonGroup.new()
	for o in opcoes:
		var b := Button.new()
		b.name = "%s_%s" % [campo, str(o[1]).replace(".", "_")]
		b.text = o[0]
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = _valor(campo) == o[1]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.x = 84
		b.pressed.connect(_mudar.bind(campo, o[1]))
		h.add_child(b)
