class_name Codigos
extends Node
## Códigos como nos jogos de 2004: digite a palavra no meio do jogo, sem abrir nada, e ela vale na hora.
## No controle, ou para quem prefere, o mesmo se escreve no menu, em Ajustes. As palavras estão em dados/codigos.json.
## Em partida com a turma valem só para quem digitou; a hora e a câmera lenta mexem no mundo de todos e ali não valem.

const ESPERA := 4.0          ## segundos entre uma letra e outra

static var tabela := {}

signal valeu(codigo: String)

var jogo: Jogo
var ligados := {}            ## código de liga e desliga -> true
var _letras := ""
var _t := 0.0

static func carregar() -> Dictionary:
	if tabela.is_empty():
		tabela = JSON.parse_string(FileAccess.get_file_as_string("res://dados/codigos.json"))
		tabela.erase("_leia")
	return tabela

func _ready() -> void:
	carregar()

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or Partida.parado or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var n: int = e.keycode if e.keycode != 0 else e.physical_keycode
	if n < KEY_A or n > KEY_Z:
		return
	_t = ESPERA
	_letras = (_letras + char(n)).right(24)
	for c: String in tabela:
		if _letras.ends_with(c):
			_letras = ""
			tentar(c)
			return

func _exit_tree() -> void:
	if "SONECA" in ligados:
		Engine.time_scale = 1.0

func tentar(c: String) -> bool:
	## Devolve se o código existe e valeu.
	c = c.strip_edges().to_upper().replace(" ", "").replace("Ç", "C").replace("Ã", "A").replace("Ê", "E")
	if not tabela.has(c) or Partida.cena != "" or jogo.jogador.vida <= 0.0:
		return false
	var d: Dictionary = tabela[c]
	if d.faz in ["hora", "lenta", "tempo"] and Partida.em_rede:
		jogo.tela.falar("Esse mexe no mundo de todos: numa partida com a turma não vale.", 3.5)
		return false
	var liga := false
	if d.get("liga", false):
		liga = not ligados.has(c)
		if liga:
			ligados[c] = true
		else:
			ligados.erase(c)
	call("_" + d.faz, d, liga)
	jogo.tela.grande("CÓDIGO ATIVADO" if liga or not d.get("liga", false) else "CÓDIGO DESLIGADO", 2.5)
	jogo.tela.falar(d.diz + ".", 3.5)
	jogo.sons.tocar("ponto", 0.5, 1.2)
	valeu.emit(c)
	return true

func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_letras = ""
	var p := jogo.jogador
	if ligados.has("CASCADURA") and p.vida > 0.0:
		p.vida = 100.0
		p.efeitos.por("protegido", 0.3)
	p.mola = 2.1 if ligados.has("SAPOLOUCO") else 1.0
	if ligados.has("CABECAO"):
		_cabecas(1.9)

func _cabecas(t: float) -> void:
	var bonecos := get_tree().get_nodes_in_group("personagens") + get_tree().get_nodes_in_group("pedestres") + get_tree().get_nodes_in_group("inimigos")
	for b: Node in bonecos:
		if not b.has_meta("cabeca") or not is_instance_valid(b.get_meta("cabeca")):
			var c := b.find_child("cabeca", true, false)
			if not c:
				continue
			b.set_meta("cabeca", c)
			if not c.has_meta("era"):
				c.set_meta("era", c.scale)
		var c: Node3D = b.get_meta("cabeca")
		c.scale = (c.get_meta("era") as Vector3) * t

# ---------- o que cada um faz ----------

func _curar(_d: Dictionary, _l: bool) -> void:
	for p in [jogo.jogador] + jogo.turma:
		p.vida = 100.0
		p.folego = 100.0
	if jogo.jogador.carro:
		jogo.jogador.carro.consertar()

func _armas(_d: Dictionary, _l: bool) -> void:
	var b := Partida.bolsa(jogo.jogador)
	for id in Armas.ordem:
		jogo.armas.dar(jogo.jogador, id)
		b.itens[id].reserva = int(Armas.tabela[id].get("reserva", 0))

func _dinheiro(d: Dictionary, _l: bool) -> void:
	Partida.dinheiro += int(d.quanto)
	Partida._guardar()

func _procurado(d: Dictionary, _l: bool) -> void:
	Partida.aprontou(float(d.quanto))

func _limpar(_d: Dictionary, _l: bool) -> void:
	Partida.procurado = 0.0

func _casca(_d: Dictionary, _l: bool) -> void:
	pass  # quem faz é o _process, enquanto estiver ligado

func _sapo(_d: Dictionary, _l: bool) -> void:
	pass

func _cabecao(_d: Dictionary, l: bool) -> void:
	if not l:
		_cabecas(1.0)

func _jetpack(_d: Dictionary, _l: bool) -> void:
	if not jogo.jogador.carro:
		jogo.jogador.pegar_mochila()

func _nitro(_d: Dictionary, _l: bool) -> void:
	Partida.nitro = 9
	if jogo.jogador.carro and jogo.jogador.carro.jocar:
		jogo.jogador.carro.jocar.oxigenio = 1.0
	Partida._guardar()

func _baile(_d: Dictionary, _l: bool) -> void:
	for g in jogo.gente.perto(jogo.jogador.global_position, 60.0):
		jogo.gente.enfeiticar(g, "dancando", 20.0)

func _hora(d: Dictionary, _l: bool) -> void:
	jogo.ceu.hora = float(d.quanto)

func _tempo(d: Dictionary, _l: bool) -> void:
	jogo.ceu.virar(float(d.quanto))

func _delirio(_d: Dictionary, _l: bool) -> void:
	jogo.tela.delirio = 30.0

func _lenta(_d: Dictionary, l: bool) -> void:
	Engine.time_scale = 0.4 if l else 1.0

func _carro(d: Dictionary, _l: bool) -> void:
	## Na rua mais perto, com lugar livre; senão, na frente de quem digitou.
	var p := jogo.jogador.global_position
	var r := jogo.cidade.ruas.perto(p, 60.0)
	var em := p - jogo.jogador.global_basis.z * 5.0 + Vector3(0, 0.4, 0)
	var giro := jogo.jogador.rotation.y
	if not r.is_empty():
		var s := [r.trecho, 1]
		var lado: float = jogo.cidade.ruas.trechos[r.trecho].faixa
		em = jogo.cidade.ruas.ponto(s, r.d, lado) + Vector3(0, 0.3, 0)
		var v := jogo.cidade.ruas.direcao(s, r.d)
		giro = atan2(-v.x, -v.z)
		for c: Carro in get_tree().get_nodes_in_group("carros"):
			if c.global_position.distance_to(em) < 7.0 and not c.motorista and c.do_transito:
				jogo.transito.largar(c)
				c.queue_free()
	jogo.transito.criar(d.tipo, em, giro)

func _jocar(_d: Dictionary, _l: bool) -> void:
	if not "jocar" in Partida.codigos:
		Partida.codigos.append("jocar")
		Partida._guardar()
	if jogo.cidade is CidadeNova:
		jogo.tela.ponto = Vector3(GaragemJojo.EM.x, 0, GaragemJojo.EM.y)
