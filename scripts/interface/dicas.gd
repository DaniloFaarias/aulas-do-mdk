class_name Dicas
extends PanelContainer
## A caixinha de dicas, em cima, à direita: ensina a tecla na hora em que ela passa a servir, uma vez só.
## Textos em dados/dicas.json; o que já saiu, em Partida.dicas; ligar e desligar, em Ajustes.
## É só de quem joga neste computador: em partida com a turma, cada um vê as suas.

const LARGURA := 320.0
const FOLGA := 1.2            ## segundos entre uma caixinha e outra
const FOLGA_CALMA := 9.0      ## e antes de uma que pode esperar
const JA_JOGOU := 900.0       ## segundos de jogo até a dica do segredo

static var tabela := {}

signal mostrou(id: String)

var jogo: Jogo
var atual := ""
var _t := 0.0                 ## quanto a da tela ainda fica
var _folga := 3.0             ## quanto falta para poder vir outra
var _sem := 0.0               ## há quanto tempo não há nenhuma
var _olha := 0.0
var _jogado := 0.0
var _dentro := VBoxContainer.new()

static func carregar() -> Dictionary:
	if tabela.is_empty():
		tabela = JSON.parse_string(FileAccess.get_file_as_string("res://dados/dicas.json"))
		tabela.erase("_leia")
	return tabela

func _ready() -> void:
	carregar()
	size_flags_horizontal = Control.SIZE_SHRINK_END
	custom_minimum_size.x = LARGURA
	add_theme_stylebox_override("panel", Estilo.caixa(Estilo.PAINEL, 10, 14))
	_dentro.add_theme_constant_override("separation", 7)
	add_child(_dentro)
	visible = false
	Controles.trocou.connect(func():  # largou o teclado e pegou o controle, ou o contrário
		if atual != "":
			_montar())

func pode() -> bool:
	## Cena, mapa, menu, loja aberta ou caído: nada de dica.
	return Partida.cena == "" and not jogo.tela.mapa_aberto and not get_tree().paused and not Partida.parado and jogo.jogador.vida > 0.0

func de_novo() -> void:
	## O botão dos ajustes: esquece o que já saiu.
	Partida.dicas.clear()
	Partida._guardar()
	_fechar()

func atualizar(dt: float) -> void:
	if not pode():
		visible = false  # o tempo de ler não corre
		return
	_jogado += dt
	if atual != "":
		if not Ajustes.dicas:
			_fechar()
			return
		visible = true
		_t -= dt
		modulate.a = clampf(_t * 3.0, 0.0, 1.0)
		if _t <= 0.0:
			_fechar()
		return
	_sem += dt
	_folga -= dt
	_olha -= dt
	if not Ajustes.dicas or _folga > 0.0 or _olha > 0.0 or jogo.tela.falando():
		return
	_olha = 0.25
	for id: String in tabela:
		var d: Dictionary = tabela[id]
		if id in Partida.dicas or not serve(d.quando):
			continue
		if d.get("calma", false) and (_sem < FOLGA_CALMA or jogo.medo > 0.05 or Partida.procurado > 0.0):
			continue
		mostrar(id)
		return

func mostrar(id: String) -> void:
	atual = id
	Partida.dicas.append(id)
	Partida._guardar()
	_montar()
	_t = tempo_de_ler(id)
	modulate.a = 1.0
	visible = true
	jogo.sons.tocar("ponto", 0.16, 1.5)
	mostrou.emit(id)

static func tempo_de_ler(id: String) -> float:
	var d: Dictionary = carregar()[id]
	var letras: int = d.get("texto", "").length()
	for l in d.get("teclas", []):
		letras += l[1].length() + 8
	return clampf(3.5 + letras * 0.055, 6.0, 13.0)

func _fechar() -> void:
	atual = ""
	visible = false
	_folga = FOLGA
	_sem = 0.0

# ---------- o desenho ----------

func _montar() -> void:
	var d: Dictionary = tabela[atual]
	for c in _dentro.get_children():
		_dentro.remove_child(c)
		c.queue_free()
	_dentro.add_child(Estilo.rotulo(d.titulo, 17, Estilo.AMARELO, true))
	if d.has("texto"):
		_dentro.add_child(_frase(d.texto, 15))
	if d.has("teclas"):
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 7)
		_dentro.add_child(g)
		for l in d.teclas:
			var teclas := HBoxContainer.new()
			teclas.add_theme_constant_override("separation", 4)
			teclas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var segura: bool = l.size() > 2
			for acao: String in l[0].split(" "):
				teclas.add_child(_botao(Controles.botao(acao)) if Controles.no_controle else _tecla(Controles.nome(acao)))
				segura = segura or Controles.no_controle and Controles.botao(acao).ends_with("+")
			g.add_child(teclas)
			g.add_child(_frase(l[1] + (" (segure)" if segura else ""), 15))
	for c in _dentro.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reset_size()

func _frase(t: String, tam: int) -> Label:
	var r := Estilo.rotulo(t, tam)
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

func _tecla(nome: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.caixa(Estilo.AMARELO, 5, 2))
	p.custom_minimum_size = Vector2(26, 0)
	var r := Estilo.rotulo(" %s " % nome if nome.length() > 1 else nome, 14, Estilo.ESCURO, true)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(r)
	return p

func _botao(b: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(Glifo.largura(b, 12.0) + 4.0, 28)
	c.draw.connect(func(): Glifo.desenhar(c, c.size / 2.0, b, 12.0))
	return c

func textos() -> String:
	## Tudo que está escrito na caixinha, para o robô ler.
	return "\n".join(_dentro.find_children("*", "Label", true, false).map(func(l): return l.text.strip_edges()))

# ---------- quando cada uma serve ----------

func serve(quando: String) -> bool:
	var j := jogo.jogador
	var c := j.carro
	var guia := c != null and c.motorista == j
	var terra := guia and not c is Barco and not c is Aeronave
	var a_pe := c == null and not j.nadando and not (j.mochila and j.mochila.ligada)
	match quando:
		"sempre": return true
		"a_pe": return a_pe
		"sem_missao": return a_pe and Partida.missao == "" and Partida.procurado <= 0.0
		"ja_jogou": return _jogado > JA_JOGOU
		"tem_poder": return a_pe and not Poderes.lista(j.id).is_empty()
		"inspetor": return c == null and _inspetor_vem()
		"procurado": return Partida.procurado >= 1.0
		"capotou": return c != null and c.capotado
		"jocar": return guia and c.jocar != null
		"moto": return terra and c.dados.has("moto")
		"carro": return terra and not c.dados.has("moto") and not c.capotado
		"dirigindo": return terra and not c.capotado
		"carona": return c != null and not guia
		"helicoptero": return guia and c is Aeronave and c.heli()
		"aviao": return guia and c is Aeronave and not c.heli()
		"barco": return guia and c is Barco
		"jetpack": return j.mochila != null
		"nadando": return j.nadando
		"armado": return a_pe and not Partida.bolsa(j).itens.is_empty()
		"nitro": return terra and c.jocar == null and Partida.nitro > 0
		"bico": return jogo.bicos.oferta() != ""
		"escuro": return a_pe and jogo.ceu.noite > 0.6
		"fliperama": return a_pe and jogo.cidade.pontos.has("fliperama") and jogo._perto(jogo.cidade.pontos["fliperama"], 16.0)
		"loja": return a_pe and jogo.cidade.lugares.any(func(l): return l.tipo in ["loja", "armas", "oficina", "hospital"] and jogo._perto(l.em, 16.0))
		"perto_de_carro": return a_pe and jogo.transito.mais_perto(j.global_position, 4.0) != null
	return false

func _inspetor_vem() -> bool:
	for i: Inspetor in get_tree().get_nodes_in_group("inimigos"):
		if i.estado == Inspetor.Estado.PERSEGUE and i.ameaca() and i.global_position.distance_to(jogo.jogador.global_position) < 16.0:
			return true
	return false
