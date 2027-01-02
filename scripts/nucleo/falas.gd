class_name Falas
extends RefCounted
## As falas do jogo, em dados/falas.json: quem, texto e áudio. Cenas, missões e poderes guardam só o id.
## A legenda vem primeiro; a voz toca quando o arquivo existe, e nada depende dela.

const PASTA := "res://assets/vozes/"

static var tabela := {}

static func carregar() -> void:
	if tabela.is_empty():
		tabela = JSON.parse_string(FileAccess.get_file_as_string("res://dados/falas.json"))
		tabela.erase("_leia")

static func resolver(d: Variant) -> void:
	## Troca os ids pelo texto, em tudo que houver dentro de d. O id fica em "fala_id", e quem fala, em "fala_de".
	## Fala ainda escrita por dentro do arquivo continua valendo, só que sem voz.
	carregar()
	if d is Array:
		for x in d:
			resolver(x)
	elif d is Dictionary:
		for k in d.keys():
			resolver(d[k])
		for campo in ["fala", "fala_falha"]:
			if d.get(campo) is String and tabela.has(d[campo]):
				d[campo + "_id"] = d[campo]
				d[campo] = tabela[d[campo]].texto
		if d.has("fala") and not d.has("fala_id") and not d.has("mira") and not d.has("tipo") and d.has("quem"):
			d.quem_fala = d.quem  # linha de conversa ainda sem id
		if d.has("fala_id"):
			d.fala_de = tabela[d.fala_id].quem
			if d.has("mira"):  # plano de cena: quem fala também move a boca
				d.quem = d.fala_de

static func legenda(id: String, quem := "") -> String:
	## "Nome: texto", ou só o texto quando é a narração. quem: o papel de "jogador", já resolvido.
	var f: Dictionary = tabela[id]
	var n: String = f.get("nome", "")
	var de: String = quem if quem != "" else f.quem
	if n == "" and Partida.personagens.has(de):
		n = Partida.personagens[de].nome
	return f.texto if n == "" else "%s: %s" % [n, f.texto]

static func voz(id: String, quem := "") -> AudioStream:
	## O áudio da fala, ou nulo. {quem} no caminho é quem está falando: a mesma fala na voz de cada um.
	var f: Dictionary = tabela.get(id, {})
	var arq: String = f.get("audio", "")
	if arq == "":
		return null
	arq = PASTA + arq.replace("{quem}", quem if quem != "" else str(f.quem))
	return load(arq) if ResourceLoader.exists(arq) else null

static func duracao(id: String, quem := "") -> float:
	var s := voz(id, quem)
	return s.get_length() if s else 0.0
