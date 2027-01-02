class_name Temas
extends Node
## A música da história: escolhe o tema pela situação e passa de um para o outro aos poucos.
## As regras e os volumes estão em dados/temas.json. Dentro do carro com o rádio ligado, o rádio manda,
## menos na cena e na perseguição.

const TROCA := 1.6          ## segundos para um tema sumir e o outro chegar

static var dados := {}

var jogo: Jogo
var tema := ""              ## o que está tocando; vazio é silêncio
var _sons := {}             ## nome -> AudioStreamPlayer
var _era_noite := false
var _passada := ""          ## anoiteceu ou amanheceu: este tema toca uma vez, sem missão
var _calma := 0.0           ## segundos que a perseguição ainda dura depois de despistar

static func carregar() -> Dictionary:
	if dados.is_empty():
		dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/temas.json"))
	return dados

func _ready() -> void:
	carregar()
	for nome: String in dados.temas:
		var t := AudioStreamPlayer.new()
		t.stream = load("res://assets/musicas/tema_%s.ogg" % nome)
		t.stream.loop = true
		t.volume_db = -80.0
		add_child(t)
		_sons[nome] = t
	_era_noite = jogo.ceu.noite > 0.5

static func de_noite(hora: float) -> bool:
	return hora >= 19.0 or hora < 5.5

func _pedido() -> Variant:
	## O "musica" que a história escreveu, do mais perto para o mais longe; nulo se ninguém pediu.
	if Partida.cena != "":
		var c: Dictionary = Partida.cenas.get(Partida.cena, {"planos": []})
		if jogo.cena.plano >= 0 and jogo.cena.plano < c.planos.size() and c.planos[jogo.cena.plano].has("musica"):
			return c.planos[jogo.cena.plano].musica
		if c.has("musica"):
			return c.musica
	if Partida.missao != "":
		return Partida.passo_atual().get("musica", Partida.missoes[Partida.missao].get("musica"))
	return null

func quer() -> String:
	## O tema que a situação pede agora.
	var pede: Variant = _pedido()
	if pede != null:
		return pede
	if Partida.cena == "" and _calma > 0.0:
		return "perseguicao"
	if Partida.cena != "" or Partida.missao != "":
		return "tensao" if de_noite(jogo.ceu.hora) else "dia"
	return _passada

func _process(dt: float) -> void:
	_calma = 6.0 if Partida.procurado >= float(dados.estrelas) or jogo.medo > 0.45 else maxf(0.0, _calma - dt)
	var noite := jogo.ceu.noite > 0.5
	if noite != _era_noite:
		_era_noite = noite
		_passada = "noite" if noite else "dia"
	if _passada != "" and tema == _passada and _sons[tema].playing and _sons[tema].get_playback_position() > _sons[tema].stream.get_length() - TROCA * 2.0:
		_passada = ""  # já tocou inteiro: volta o silêncio
	var novo := quer()
	if novo != tema and (novo == "" or _sons.has(novo)):
		tema = novo
		if tema != "" and not _sons[tema].playing:
			_sons[tema].play()
	for nome: String in _sons:
		var t: AudioStreamPlayer = _sons[nome]
		var alvo := volume_de(nome) if nome == tema else 0.0
		var v := move_toward(db_to_linear(t.volume_db), alvo, dt * 0.3 / TROCA)
		t.volume_db = linear_to_db(maxf(v, 0.0001))
		if v <= 0.0001 and nome != tema and t.playing:
			t.stop()

func volume_de(nome: String) -> float:
	var v: float = dados.temas[nome].volume
	if jogo.sons.falando():
		v *= 0.5  # a voz primeiro
	if Partida.cena == "" and nome != "perseguicao" and jogo.radio != null and jogo.jogador.carro and jogo.radio.estacao != "":
		return 0.0
	return v
