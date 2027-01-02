extends ParteRobo
## A música da história: cada situação puxa o seu tema, a troca é aos poucos, e passeando há silêncio.

func _init() -> void:
	ordem = 9

func _sozinho(nome: String) -> bool:
	## Só este tema se ouve.
	return jogo.temas._sons.keys().all(func(n): return (jogo.temas._sons[n].volume_db > -40.0) == (n == nome))

func _resumo() -> Dictionary:
	var r := {}
	for n in jogo.temas._sons:
		r[n] = roundi(jogo.temas._sons[n].volume_db)
	return r

func jogar() -> void:
	var t := jogo.temas
	var p := jogo.jogador
	var creditos := FileAccess.get_file_as_string("res://assets/musicas/CREDITOS.md")
	_confere(["dia", "noite", "tensao", "perseguicao", "triste"].all(func(n): return t._sons.has(n) and t._sons[n].stream.loop and t._sons[n].stream.get_length() > 40.0 and creditos.contains("tema_" + n)), "os cinco temas existem, em laço e com crédito")
	if p.carro:
		p.sair()
	jogo.inspetor.dormir()
	Partida.missao = ""
	Partida.procurado = 0.0
	jogo.medo = 0.0
	jogo.ceu.hora = 12.0
	await _espera(1.0)
	t._passada = ""
	t._calma = 0.0
	await _espera(4.0)
	_confere(t.tema == "" and _sozinho(""), "passeando de dia, silêncio", _resumo())
	jogo.ceu.hora = 21.0
	await _espera(3.0)
	_confere(t.tema == "noite" and _sozinho("noite"), "anoiteceu: o tema da noite passa uma vez", _resumo())
	t._sons.noite.seek(t._sons.noite.stream.get_length() - 2.0)
	await _espera(4.0)
	_confere(t.tema == "" and _sozinho(""), "e depois volta o silêncio", _resumo())
	# missão: de noite tensão, de dia leve; a missão pode pedir outra coisa
	Partida.missao = "capacete"
	Partida.passo = 0
	await _espera(3.0)
	_confere(t.tema == "tensao" and _sozinho("tensao"), "missão de noite: tensão", _resumo())
	Partida.missoes.capacete.musica = "triste"
	await _espera(0.4)
	_confere(t.tema == "triste" and t._sons.tensao.volume_db > -40.0, "a troca é aos poucos, não de uma vez", _resumo())
	await _espera(3.0)
	_confere(_sozinho("triste"), "a missão pode pedir o seu tema", _resumo())
	Partida.missoes.capacete.musica = ""
	await _espera(3.0)
	_confere(t.tema == "" and _sozinho(""), "ou pedir silêncio", _resumo())
	Partida.missoes.capacete.erase("musica")
	Partida.missao = ""
	Partida.cena = "cena_que_nao_existe"
	_confere(t.quer() in ["dia", "tensao"], "cena fora da lista não quebra a música", t.quer())
	Partida.cena = ""
	Partida.missao = "capacete"
	# polícia
	Partida.procurado = 3.0
	await _espera(3.0)
	_confere(t.tema == "perseguicao" and _sozinho("perseguicao"), "com a polícia atrás: perseguição", _resumo())
	Partida.procurado = 0.0
	await _espera(3.0)
	_confere(t.tema == "perseguicao", "despistou: ela ainda segura uns segundos")
	await _espera(7.0)
	_confere(t.tema != "perseguicao", "e acaba", t.tema)
	# no carro, o rádio manda
	jogo.ceu.hora = 12.0
	_limpar_rua(p.global_position, 12.0)
	var c := jogo.transito.criar("hatch", p.global_position + Vector3(3, 0.3, 0), 0.0)
	if c:
		p.entrar(c)
		await _espera(0.3)  # o rádio nota o carro
		jogo.radio._escolher("beco")
		await _espera(3.0)
		_confere(jogo.radio.estacao == "beco" and _sozinho(""), "com o rádio ligado, o tema se cala", _resumo())
		_confere(jogo.radio.tocando()[0][0].begins_with("beco_"), "a estação nova toca", jogo.radio.tocando())
		p.sair()
		jogo.transito.largar(c)
		c.free()
	# a voz abaixa a música
	Partida.missao = "capacete"
	await _espera(3.0)
	var cheio := t.volume_de("dia")
	jogo.sons.voz.stream = load("res://assets/sons/trovao.ogg")
	jogo.sons.voz.play()
	_confere(t.volume_de("dia") < cheio * 0.6, "a música abaixa para a voz")
	jogo.sons.calar()
	Partida.missao = ""
