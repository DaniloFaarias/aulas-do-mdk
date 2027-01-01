class_name GenteVisual
extends RefCounted
## O visual de cada pessoa da rua: idade, corpo, pele, cabelo, rosto, roupa, calçado e o que leva.
## Os bonecos gente_N.glb (assets/bonecos, aprovados, não mudam) dão as juntas e o formato do cabelo, que
## vem em quatro jeitos: (N - 1) % 4. As malhas deles pintam pela cor de cada vértice, então aqui se
## repinta cada vértice pela parte do corpo (camisa, pele, calça, cabelo, tênis) e se soma, na mesma malha
## da junta, o que a pessoa usa: boné, chapéu, cabelo comprido, saia, mochila, sacola, celular...
## Cada pessoa continua com as mesmas 11 malhas de antes, e as malhas iguais são repartidas entre todos.
## Os rostos são desenhados por assets/gente/fazer_rostos.py. Quanto de cada idade aparece a cada hora
## está em dados/rotina.json ("tipos").

const CONTORNO := Color("081f25")
const BORDA := 0.024                 ## grossura do contorno escuro das peças novas, como a dos bonecos
enum { LINHA, CIMA, PELE, BAIXO, CABELO, PE }
const _CORES_BASE := {"e0ab84": PELE, "36505a": BAIXO, "f4fbe9": PE, "081f25": LINHA}
const CABECA := Vector3(0.0, 0.254, 0.015)   ## meio da cabeça, no espaço da junta cabeca
const ROSTO := "res://assets/gente/rostos/rosto_%s_%d.png"

const PELES := [Color(0.98, 0.84, 0.74), Color(0.95, 0.77, 0.63), Color(0.88, 0.67, 0.52), Color(0.80, 0.58, 0.42),
	Color(0.70, 0.48, 0.33), Color(0.58, 0.38, 0.25), Color(0.46, 0.30, 0.20), Color(0.36, 0.23, 0.15)]
const PESO_PELE := [1.0, 2.0, 3.0, 3.0, 3.0, 2.0, 2.0, 1.2]
const CABELOS := {"preto": Color(0.07, 0.055, 0.05), "castanho_escuro": Color(0.17, 0.11, 0.10), "castanho": Color(0.29, 0.17, 0.12),
	"castanho_claro": Color(0.54, 0.35, 0.17), "loiro": Color(0.80, 0.64, 0.36), "ruivo": Color(0.60, 0.26, 0.12), "luzes": Color(0.86, 0.74, 0.50),
	"grisalho": Color(0.58, 0.57, 0.56), "branco": Color(0.88, 0.87, 0.85), "vinho": Color(0.42, 0.10, 0.16), "azul": Color(0.15, 0.25, 0.55)}
const SOBRANCELHA := {"preto": "escuro", "castanho_escuro": "escuro", "vinho": "escuro", "azul": "escuro", "castanho": "castanho",
	"castanho_claro": "claro", "loiro": "claro", "ruivo": "claro", "luzes": "claro", "grisalho": "grisalho", "branco": "grisalho"}
const CAMISETAS := [Color(0.93, 0.93, 0.90), Color(0.12, 0.12, 0.13), Color(0.55, 0.56, 0.58), Color(0.16, 0.30, 0.66), Color(0.75, 0.13, 0.12),
	Color(0.10, 0.45, 0.22), Color(0.95, 0.80, 0.15), Color(0.93, 0.48, 0.12), Color(0.45, 0.10, 0.16), Color(0.11, 0.15, 0.30),
	Color(0.92, 0.55, 0.65), Color(0.62, 0.50, 0.78), Color(0.60, 0.80, 0.25), Color(0.55, 0.75, 0.90), Color(0.82, 0.74, 0.58),
	Color(0.20, 0.62, 0.62), Color(0.88, 0.30, 0.42), Color(0.35, 0.24, 0.16)]
const CALCAS := [Color(0.16, 0.24, 0.40), Color(0.28, 0.40, 0.58), Color(0.50, 0.62, 0.76), Color(0.10, 0.10, 0.11), Color(0.66, 0.58, 0.42),
	Color(0.42, 0.43, 0.45), Color(0.36, 0.26, 0.18), Color(0.33, 0.36, 0.22), Color(0.12, 0.15, 0.28)]
const TACTEL := [Color(0.80, 0.15, 0.12), Color(0.15, 0.32, 0.72), Color(0.12, 0.50, 0.25), Color(0.95, 0.78, 0.12), Color(0.12, 0.12, 0.13), Color(0.92, 0.45, 0.10)]
const VESTIDOS := [Color(0.82, 0.16, 0.18), Color(0.95, 0.80, 0.25), Color(0.92, 0.55, 0.68), Color(0.55, 0.78, 0.92), Color(0.35, 0.72, 0.62),
	Color(0.12, 0.12, 0.14), Color(0.55, 0.22, 0.50), Color(0.95, 0.94, 0.90), Color(0.20, 0.35, 0.70)]
const TIMES := [[Color(0.10, 0.10, 0.11), Color(0.93, 0.93, 0.92)], [Color(0.78, 0.10, 0.12), Color(0.10, 0.10, 0.11)], [Color(0.10, 0.45, 0.22), Color(0.93, 0.93, 0.92)],
	[Color(0.15, 0.30, 0.68), Color(0.93, 0.93, 0.92)], [Color(0.95, 0.82, 0.12), Color(0.10, 0.45, 0.22)], [Color(0.78, 0.10, 0.12), Color(0.93, 0.93, 0.92)],
	[Color(0.45, 0.10, 0.16), Color(0.93, 0.93, 0.92)], [Color(0.12, 0.15, 0.32), Color(0.78, 0.10, 0.12)]]
const UNIFORME := {"branca": Color(0.94, 0.94, 0.92), "azul": Color(0.14, 0.22, 0.48), "marinho": Color(0.11, 0.13, 0.24)}
const SACOLAS := [Color(0.93, 0.93, 0.90), Color(0.95, 0.88, 0.55), Color(0.85, 0.90, 0.95)]

static var _base := {}      ## forma -> malha -> {a: arrays, k: classe de cada vértice, d: dono de cada vértice do contorno}
static var _feitas := {}    ## chave -> ArrayMesh
static var _mat: StandardMaterial3D
static var _desenhos: Array = []
static var montadas := 0     ## para o robô: quantas malhas novas já foram feitas

# ---------- sortear ----------

static func chance(quem: String, hora: float) -> float:
	## Quanto da gente da rua é criança ou idoso nessa hora (dados/rotina.json).
	var t: Dictionary = Rotina.dados().get("tipos", {})
	return Rotina.curva(t[quem], hora) if t.has(quem) else 0.0

static func sortear(semente: int, pede := {}) -> Dictionary:
	## Uma pessoa inteira. pede: idade ("crianca", "jovem", "adulto", "idoso"), escola (uniforme e mochila),
	## aluno (jovem de uniforme, no pátio) e evitar (visuais dos vizinhos, para não repetir cor).
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var v := {}
	var idade: String = pede.get("idade", "")
	if pede.get("escola", false):
		idade = "crianca" if idade == "" else idade
	elif pede.get("aluno", false):
		idade = "jovem"
	if idade == "":
		idade = ["jovem", "jovem", "adulto", "adulto", "adulto"][r.randi() % 5]
	v.idade = idade
	v.sexo = "f" if r.randf() < 0.5 else "m"
	v.forma = r.randi() % 4   # 0 e 1 de lado, 2 espetado, 3 coque
	match idade:
		"crianca":
			v.altura = r.randf_range(0.70, 0.82)
			v.largura = r.randf_range(0.88, 1.0)
			v.barriga = r.randf_range(0.0, 0.12)
		"jovem":
			v.altura = r.randf_range(0.92, 1.0)
			v.largura = r.randf_range(0.9, 1.05)
			v.barriga = r.randf_range(0.0, 0.1)
		"adulto":
			v.altura = r.randf_range(0.94, 1.07)
			v.largura = r.randf_range(0.92, 1.14)
			v.barriga = r.randf_range(0.0, 0.34) if r.randf() < 0.55 else 0.0
		_:
			v.altura = r.randf_range(0.88, 0.98)
			v.largura = r.randf_range(0.95, 1.12)
			v.barriga = r.randf_range(0.05, 0.3)
	if v.sexo == "f":
		v.largura *= 0.94
	v.pele = _peso(r, PELES, PESO_PELE)
	_cabelo(r, v)
	_roupa(r, v, pede)
	for i in 8:  # roupa da cor da pele parece gente pelada
		if _perto(v.cima_cor, v.pele):
			v.cima_cor = CAMISETAS[(CAMISETAS.find(v.cima_cor) + 3 + i) % CAMISETAS.size()] if v.cima_cor in CAMISETAS else CAMISETAS[i]
			if v.baixo == "vestido":
				v.baixo_cor = v.cima_cor
		if v.baixo in ["bermuda", "saia"] and _perto(v.baixo_cor, v.pele):
			v.baixo_cor = CALCAS[(i * 2) % CALCAS.size()]
	_leva(r, v, pede)
	v.rosto = _rosto(r, v)
	var evitar: Array = pede.get("evitar", [])
	for x in evitar:  # vizinho com a mesma camisa: troca a cor, mantendo o resto
		if x.get("cima_cor") == v.cima_cor:
			v.cima_cor = CAMISETAS[(CAMISETAS.find(v.cima_cor) + 5 + r.randi() % 7) % CAMISETAS.size()] if v.cima_cor in CAMISETAS else CAMISETAS[r.randi() % CAMISETAS.size()]
	return v

static func _perto(a: Color, b: Color) -> bool:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.2

static func _peso(r: RandomNumberGenerator, l: Array, pesos: Array):
	var soma := 0.0
	for p in pesos:
		soma += p
	var x := r.randf() * soma
	for i in l.size():
		x -= pesos[i]
		if x <= 0.0:
			return l[i]
	return l[-1]

static func _um(r: RandomNumberGenerator, l: Array):
	return l[r.randi() % l.size()]

static func _cabelo(r: RandomNumberGenerator, v: Dictionary) -> void:
	var cor := "preto"
	var x := r.randf()
	if v.idade == "idoso":
		cor = "branco" if x < 0.4 else ("grisalho" if x < 0.85 else "castanho")
	elif v.idade == "adulto" and x < 0.12:
		cor = "grisalho"
	else:
		cor = _peso(r, ["preto", "castanho_escuro", "castanho", "castanho_claro", "loiro", "ruivo", "luzes", "vinho", "azul"], [4.0, 4.0, 3.0, 1.5, 0.9, 0.5, 0.6 if v.sexo == "f" else 0.15, 0.3 if v.idade == "jovem" else 0.0, 0.2 if v.idade == "jovem" else 0.0])
	v.cabelo = cor
	# o corte: parte vem do formato do boneco, parte é peça somada
	v.corte = ""
	var y := r.randf()
	if v.sexo == "f":
		if v.idade == "idoso":
			v.forma = 3 if y < 0.6 else 0
		elif v.idade == "crianca":
			v.corte = "chiquinha" if y < 0.35 else ("rabo" if y < 0.6 else "longo")
			v.forma = [0, 1][r.randi() % 2]
		else:
			v.corte = "longo" if y < 0.45 else ("rabo" if y < 0.62 else ("black" if y < 0.74 and v.pele.r < 0.75 else ""))
			if v.corte == "" and v.forma == 2:
				v.forma = 3
	else:
		if v.idade == "idoso" and y < 0.45:
			v.corte = "careca"
		elif v.idade == "adulto" and y < 0.16:
			v.corte = "careca"
		elif y > 0.9 and v.pele.r < 0.75 and v.idade != "idoso":
			v.corte = "black"
		if v.forma == 3:
			v.forma = r.randi() % 3
	if v.corte == "black":
		v.forma = 0

static func _roupa(r: RandomNumberGenerator, v: Dictionary, pede: Dictionary) -> void:
	v.cima = "camiseta"
	v.estampa = "liso"
	v.cima_cor = _um(r, CAMISETAS)
	v.cima_cor2 = _um(r, CAMISETAS)
	v.manga = "curta"
	v.baixo = "calca"
	v.baixo_cor = _um(r, CALCAS)
	v.pe = "tenis"
	v.pe_cor = _um(r, [Color(0.95, 0.95, 0.93), Color(0.12, 0.12, 0.13), Color(0.85, 0.20, 0.15), Color(0.20, 0.35, 0.70), Color(0.55, 0.56, 0.58)])
	v.meia = false
	v.chapeu = ""
	v.chapeu_cor = _um(r, CAMISETAS)
	v.chapeu_cor2 = _um(r, CAMISETAS)
	if pede.get("escola", false) or pede.get("aluno", false):  # uniforme: camiseta branca de gola azul
		v.cima = "uniforme"
		v.estampa = "gola"
		v.cima_cor = UNIFORME.branca
		v.cima_cor2 = UNIFORME.azul
		v.baixo = "bermuda" if v.idade == "crianca" and r.randf() < 0.6 else ("saia" if v.sexo == "f" and r.randf() < 0.4 else "calca")
		v.baixo_cor = UNIFORME.marinho
		v.meia = v.baixo != "calca"
		v.pe_cor = _um(r, [Color(0.12, 0.12, 0.13), Color(0.95, 0.95, 0.93)])
		return
	var x := r.randf()
	var adulto: bool = v.idade in ["adulto", "idoso"]
	if v.idade == "adulto" and x < 0.16:
		_trabalho(r, v)
		return
	if v.sexo == "f" and v.idade != "crianca" and x < 0.24:
		v.cima = "vestido"
		v.cima_cor = _um(r, VESTIDOS)
		v.cima_cor2 = _um(r, VESTIDOS)
		v.estampa = "poa" if r.randf() < 0.25 else "liso"
		v.manga = "alca" if r.randf() < 0.6 else "curta"
		v.baixo = "vestido"
		v.baixo_cor = v.cima_cor
	else:
		var tipo: String = _peso(r, ["camiseta", "regata", "time", "listrada", "polo", "moletom", "social", "xadrez"],
			[5.0, 1.5 if v.idade != "idoso" else 0.3, 2.0 if v.sexo == "m" else 0.6, 1.2, 1.2 if adulto else 0.4, 1.0, 1.2 if adulto else 0.2, 0.8])
		v.cima = tipo
		match tipo:
			"regata":
				v.manga = "regata"
			"time":
				var t: Array = _um(r, TIMES)
				v.cima_cor = t[0]
				v.cima_cor2 = t[1]
				v.estampa = "listra_v" if r.randf() < 0.45 else "faixa_peito"
			"listrada":
				v.estampa = "listra"
			"polo":
				v.estampa = "gola"
			"moletom":
				v.manga = "longa"
				v.cima_cor = _um(r, [Color(0.55, 0.56, 0.58), Color(0.12, 0.12, 0.13), Color(0.11, 0.15, 0.30), Color(0.45, 0.10, 0.16), Color(0.10, 0.45, 0.22), Color(0.75, 0.13, 0.12)])
			"social":
				v.manga = "longa" if r.randf() < 0.5 else "curta"
				v.cima_cor = _um(r, [Color(0.93, 0.93, 0.90), Color(0.70, 0.82, 0.93), Color(0.85, 0.80, 0.70), Color(0.92, 0.85, 0.88)])
				v.estampa = "gola"
				v.cima_cor2 = v.cima_cor.darkened(0.1)
			"xadrez":
				v.estampa = "xadrez"
				v.manga = "longa" if r.randf() < 0.4 else "curta"
		if v.sexo == "f" and r.randf() < 0.35 and v.idade != "idoso":
			v.baixo = "saia"
			v.baixo_cor = _um(r, VESTIDOS + [Color(0.16, 0.24, 0.40)])
		elif v.sexo == "f" and r.randf() < 0.25:
			v.baixo = "legging"
			v.baixo_cor = Color(0.10, 0.10, 0.11)
		elif r.randf() < (0.62 if v.idade == "crianca" else 0.38):
			v.baixo = "bermuda"
			v.baixo_cor = _um(r, TACTEL) if r.randf() < 0.45 else _um(r, CALCAS)
	# calçado: chinelo é de bermuda e calor; sapato, de quem está arrumado
	var y := r.randf()
	if v.baixo in ["bermuda", "saia", "vestido"] and y < 0.42:
		v.pe = "chinelo"
		v.pe_cor = _um(r, [Color(0.15, 0.35, 0.75), Color(0.95, 0.80, 0.15), Color(0.10, 0.45, 0.22), Color(0.95, 0.95, 0.93), Color(0.90, 0.40, 0.55)])
	elif v.cima == "social" or (adulto and y > 0.75):
		v.pe = "sapato"
		v.pe_cor = _um(r, [Color(0.12, 0.09, 0.07), Color(0.32, 0.19, 0.10)])
	# na cabeça
	var z := r.randf()
	if v.corte in ["black", "rabo", "chiquinha"] or v.forma >= 2:
		return
	if z < (0.26 if v.sexo == "m" else 0.08):
		v.chapeu = "bone_tras" if v.idade == "jovem" and r.randf() < 0.35 else "bone"
	elif z < 0.32 and v.idade in ["adulto", "idoso"]:
		v.chapeu = "palha"
		v.chapeu_cor = Color(0.86, 0.74, 0.48)
		v.chapeu_cor2 = Color(0.30, 0.20, 0.12)
	elif z < 0.35 and v.cima == "moletom":
		v.chapeu = "touca"

static func _trabalho(r: RandomNumberGenerator, v: Dictionary) -> void:
	## Uniformes de quem trabalha no bairro. Nenhum é de empresa de verdade.
	match r.randi() % 4:
		0:  # gari: laranja com faixa que brilha
			v.cima = "gari"
			v.estampa = "faixa"
			v.manga = "longa"
			v.cima_cor = Color(0.95, 0.45, 0.10)
			v.cima_cor2 = Color(0.86, 0.88, 0.84)
			v.baixo_cor = Color(0.95, 0.45, 0.10)
			v.pe = "bota"
			v.pe_cor = Color(0.12, 0.10, 0.09)
			v.chapeu = "bone"
			v.chapeu_cor = Color(0.95, 0.45, 0.10)
			v.chapeu_cor2 = Color(0.95, 0.45, 0.10)
		1:  # obra: camiseta cinza, calça e capacete
			v.cima = "obra"
			v.cima_cor = _um(r, [Color(0.55, 0.56, 0.58), Color(0.16, 0.30, 0.66), Color(0.93, 0.93, 0.90)])
			v.baixo_cor = _um(r, [Color(0.28, 0.40, 0.58), Color(0.42, 0.43, 0.45)])
			v.pe = "bota"
			v.pe_cor = Color(0.40, 0.27, 0.15)
			v.chapeu = "capacete"
			v.chapeu_cor = _um(r, [Color(0.98, 0.80, 0.12), Color(0.95, 0.95, 0.93), Color(0.95, 0.45, 0.10)])
		2:  # saúde: tudo branco
			v.cima = "branco"
			v.estampa = "gola"
			v.cima_cor = Color(0.95, 0.96, 0.95)
			v.cima_cor2 = Color(0.55, 0.78, 0.80)
			v.baixo_cor = Color(0.95, 0.96, 0.95)
			v.pe = "tenis"
			v.pe_cor = Color(0.95, 0.95, 0.93)
		_:  # segurança ou porteiro: camisa azul-escura de manga e calça preta
			v.cima = "seguranca"
			v.estampa = "gola"
			v.manga = "longa" if r.randf() < 0.5 else "curta"
			v.cima_cor = Color(0.13, 0.18, 0.32)
			v.cima_cor2 = Color(0.08, 0.10, 0.18)
			v.baixo_cor = Color(0.10, 0.10, 0.11)
			v.pe = "sapato"
			v.pe_cor = Color(0.08, 0.07, 0.06)
	v.trabalho = true

static func _leva(r: RandomNumberGenerator, v: Dictionary, pede: Dictionary) -> void:
	var l := []
	if pede.get("escola", false) or pede.get("aluno", false) or (v.idade == "jovem" and r.randf() < 0.3) or (v.idade == "crianca" and r.randf() < 0.3):
		l.append("mochila")
	elif v.idade in ["adulto", "idoso"] and r.randf() < 0.16:
		l.append("sacola")
	elif v.sexo == "f" and v.idade != "crianca" and r.randf() < 0.35:
		l.append("bolsa")
	elif v.idade != "crianca" and r.randf() < 0.07:
		l.append("pochete")
	if v.idade == "idoso" and r.randf() < 0.3:
		l.append("bengala")
	elif r.randf() < 0.06:
		l.append("guarda_chuva")
	elif v.idade in ["jovem", "adulto"] and r.randf() < 0.3:
		l.append("celular")
	if v.cima == "moletom":
		l.append("capuz")
	v.leva = l
	v.sacola_cor = _um(r, SACOLAS)
	v.bolsa_cor = _um(r, [Color(0.12, 0.10, 0.09), Color(0.45, 0.28, 0.15), Color(0.75, 0.15, 0.20), Color(0.85, 0.78, 0.62), Color(0.15, 0.25, 0.55)])
	v.mochila_cor = _um(r, [Color(0.13, 0.25, 0.50), Color(0.62, 0.14, 0.13), Color(0.16, 0.38, 0.22), Color(0.35, 0.18, 0.42), Color(0.12, 0.12, 0.13), Color(0.92, 0.55, 0.65)])

static func _rosto(r: RandomNumberGenerator, v: Dictionary) -> String:
	if _desenhos.is_empty():
		for linha in FileAccess.get_file_as_string("res://assets/gente/rostos/desenhos.txt").split("\n"):
			if linha.length() > 2 and not linha.begins_with("#"):
				_desenhos.append(linha.split(" ")[1])
	var quer: String = "c" if v.idade == "crianca" else ("i" if v.idade == "idoso" else v.sexo)
	var ok := []
	for i in _desenhos.size():
		var m: String = _desenhos[i]
		if m == quer or (m == "n" and v.idade in ["jovem", "adulto"]) or (m == "i" and v.idade == "adulto" and r.randf() < 0.15):
			ok.append(i)
	var grupo: String = SOBRANCELHA[v.cabelo]
	if v.corte == "careca" and v.idade != "idoso":
		grupo = "escuro"
	return ROSTO % [grupo, ok[r.randi() % ok.size()]]

static func assinatura(v: Dictionary) -> String:
	## Tudo o que se vê, numa linha: duas pessoas com a mesma são iguais na rua.
	return "%s|%s|%d|%.2f|%.2f|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [v.idade, v.sexo, v.forma, v.altura, v.largura, v.pele.to_html(false), v.cabelo, v.corte,
		v.cima, v.estampa, v.cima_cor.to_html(false), v.baixo, v.baixo_cor.to_html(false), v.pe, v.chapeu, v.rosto.get_file(), ",".join(v.leva), v.pe_cor.to_html(false)]

# ---------- montar ----------

static func montar(v: Dictionary) -> Node3D:
	var n: Node3D = (load("res://assets/bonecos/gente_%d.glb" % (v.forma + 1)) as PackedScene).instantiate()
	vestir(n, v)
	return n

static func vestir(n: Node3D, v: Dictionary) -> void:
	## Troca as malhas do boneco pelas desta pessoa. Serve também para quem já está na rua.
	if _mat == null:
		_aquecer()
	var forma: int = v.forma
	n.set_meta("visual", v)
	n.set_meta("assinatura", assinatura(v))
	var corpo := n.find_child("corpo", true, false) as Node3D
	var cab := n.find_child("cabeca", true, false) as Node3D
	n.scale = Vector3.ONE * v.altura
	cab.scale = Vector3.ONE * (1.1 if v.idade == "crianca" else 1.0)
	for lado in ["braco_R", "braco_L"]:
		var b := n.find_child(lado, true, false) as Node3D
		b.position.x = signf(b.position.x) * 0.300905 * v.largura
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var nome := String(m.name)
		var chave := _chave(nome, v)
		if not _feitas.has(chave):
			if _feitas.size() > 500:  # quem está na rua segura as suas; o resto se refaz se voltar
				_feitas.clear()
			_feitas[chave] = _rosto_malha(v.rosto) if nome == "rosto" else _fazer(nome, forma, v)
			montadas += 1
		m.mesh = _feitas[chave]
	if corpo:
		corpo.set_meta("largura", v.largura)

static func _chave(nome: String, v: Dictionary) -> String:
	var pele: String = v.pele.to_html(false)
	match nome:
		"rosto":
			return "rosto|" + v.rosto
		"malha1":
			return "t|%s|%s|%s|%s|%s|%s|%s|%.2f|%.2f|%s|%s|%s|%s" % [pele, v.cima, v.estampa, v.cima_cor.to_html(false), v.cima_cor2.to_html(false), v.baixo, v.baixo_cor.to_html(false),
				v.largura, v.barriga, ",".join(v.leva.filter(func(x): return x in ["mochila", "bolsa", "pochete", "capuz"])), v.mochila_cor.to_html(false), v.bolsa_cor.to_html(false), v.manga]
		"malha2":
			return "c|%d|%s|%s|%s|%s|%s|%s" % [v.forma, pele, v.cabelo, v.corte, v.chapeu, v.chapeu_cor.to_html(false), v.chapeu_cor2.to_html(false)]
		"malha3", "malha5":
			return "b|%s|%s|%s|%s|%s" % [pele, v.manga, v.estampa, v.cima_cor.to_html(false), v.cima_cor2.to_html(false)]  # os dois braços são a mesma malha
		"malha4", "malha6":
			var leva := ""
			for x in v.leva:
				if x in (["celular", "bengala", "guarda_chuva"] if nome == "malha4" else ["sacola"]):
					leva += x
			return "a|%s|%s|%s|%s|%s|%s" % [nome if leva != "" else "", pele, v.manga, v.cima_cor.to_html(false) if v.manga == "longa" else "", leva, v.sacola_cor.to_html(false) if leva == "sacola" else ""]
		"malha7", "malha9":
			return "p|%s|%s|%s" % [pele, v.baixo, v.baixo_cor.to_html(false)]
	return "n|%s|%s|%s|%s|%s|%s" % [pele, v.baixo, v.baixo_cor.to_html(false), v.pe, v.pe_cor.to_html(false), str(v.meia)]

static func _aquecer() -> void:
	## Lê as malhas dos quatro formatos uma vez e guarda de que parte é cada vértice.
	var m0: StandardMaterial3D
	for forma in 4:
		var n: Node3D = (load("res://assets/bonecos/gente_%d.glb" % (forma + 1)) as PackedScene).instantiate()
		var d := {}
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var a := m.mesh.surface_get_arrays(0)
			if m.name == "rosto":
				d.rosto = {"a": a, "mat": m.mesh.surface_get_material(0)}
				continue
			m0 = m.mesh.surface_get_material(0)
			var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var k := PackedByteArray()
			k.resize(cs.size())
			for i in cs.size():
				var h: String = cs[i].to_html(false)
				k[i] = _CORES_BASE.get(h, CABELO if m.name == "malha2" else CIMA)
			d[String(m.name)] = {"a": a, "k": k, "d": _donos(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], k)}
		_base[forma] = d
		n.free()
	_mat = m0.duplicate()
	_mat.vertex_color_use_as_albedo = true
	_mat.albedo_color = Color.WHITE

static func _donos(vs: PackedVector3Array, ns: PackedVector3Array, k: PackedByteArray) -> PackedByteArray:
	## De que parte é cada vértice do contorno: a do vértice pintado mais perto dele, um pouco para dentro.
	var grade := {}
	for i in vs.size():
		if k[i] != LINHA:
			var c := Vector3i((vs[i] / 0.06).floor())
			if not grade.has(c):
				grade[c] = []
			grade[c].append(i)
	var d := k.duplicate()
	for i in vs.size():
		if k[i] != LINHA:
			continue
		var p := vs[i] - ns[i] * 0.026
		var c := Vector3i((p / 0.06).floor())
		var melhor := INF
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for j in grade.get(c + Vector3i(x, y, z), []):
						var e := vs[j].distance_squared_to(p)
						if e < melhor:
							melhor = e
							d[i] = k[j]
	return d

static func _rosto_malha(caminho: String) -> ArrayMesh:
	var b: Dictionary = _base[0].rosto
	var mat: StandardMaterial3D = b.mat.duplicate()
	mat.albedo_texture = load(caminho)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.a)
	m.surface_set_material(0, mat)
	return m

# ---------- pintar ----------

static func _estampa(v: Dictionary, p: Vector3, onde: String) -> Color:
	## A cor da roupa de cima num ponto (no espaço da junta).
	var c1: Color = v.cima_cor
	var c2: Color = v.cima_cor2
	match v.estampa:
		"listra":
			return c2 if int(floorf(p.y * 18.0)) % 2 == 0 else c1
		"listra_v":
			if onde == "tronco":
				return c2 if int(floorf((p.x + 1.0) * 13.0)) % 2 == 0 else c1
			return c1
		"xadrez":
			var a := int(floorf((p.x + p.z + 2.0) * 11.0)) % 2
			var b := int(floorf((p.y + 2.0) * 11.0)) % 2
			return c2 if a + b == 2 else (c1.lerp(c2, 0.5) if a + b == 1 else c1)
		"poa":
			var q := Vector2(fposmod((p.x + p.z * 0.7) * 9.0, 1.0), fposmod(p.y * 9.0, 1.0))
			return Color(0.96, 0.95, 0.92) if q.distance_to(Vector2(0.5, 0.5)) < 0.22 else c1
		"gola":
			if onde == "tronco" and p.y > 1.04:
				return c2
			if onde == "braco" and p.y < -0.2:
				return c2
		"faixa_peito":
			if onde == "tronco" and (p.y > 1.05 or (p.y > 0.84 and p.y < 0.91)):
				return c2
			if onde == "braco" and p.y < -0.2:
				return c2
		"faixa":
			if (onde == "tronco" and absf(p.y - 0.74) < 0.035) or (onde == "braco" and absf(p.y + 0.12) < 0.03) or (onde == "ante" and absf(p.y + 0.05) < 0.03):
				return c2
	return c1

static func _fazer(nome: String, forma: int, v: Dictionary) -> ArrayMesh:
	var b: Dictionary = _base[forma][nome]
	var a: Array = b.a
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var k: PackedByteArray = b.k
	var dono: PackedByteArray = b.d
	var pele: Color = v.pele
	var novo := vs
	var cs := PackedColorArray()
	cs.resize(vs.size())
	var m := Peca.new()
	var detalhe := 0   # a estampa precisa de triângulos menores
	var onde := ""
	match nome:
		"malha1":
			onde = "tronco"
			detalhe = 2 if v.estampa in ["xadrez", "poa"] else (1 if v.estampa in ["listra", "listra_v", "faixa", "faixa_peito"] else 0)
			novo = PackedVector3Array()
			novo.resize(vs.size())
			for i in vs.size():
				var p := vs[i]
				p.x *= v.largura
				if p.z > 0.0 and p.y > 0.5 and p.y < 0.98:  # barriga
					p.z += v.barriga * 0.16 * sin(PI * (p.y - 0.5) / 0.48) * clampf(p.z / 0.18, 0.0, 1.0)
				novo[i] = p
		"malha3", "malha5":
			onde = "braco"
			detalhe = 1 if v.estampa in ["listra", "xadrez", "poa", "faixa"] else 0
		"malha4", "malha6":
			onde = "ante"
	# a cor de cada parte; só as que mudam conforme o ponto (manga, barra da bermuda, sola) passam por _cor
	var tabela := [CONTORNO, v.cima_cor, pele, v.baixo_cor, pele if v.corte == "careca" else CABELOS[v.cabelo], v.pe_cor]
	var muda := PackedByteArray([0, 0, 0, 0, 0, 0])
	muda[CIMA] = int(v.estampa != "liso" or v.manga in ["regata", "alca"])
	muda[PELE] = int(nome in ["malha4", "malha6"] and v.manga == "longa")
	muda[BAIXO] = int(v.baixo in ["saia", "vestido", "bermuda"])
	muda[PE] = int(v.pe in ["chinelo", "tenis"])
	for i in vs.size():
		cs[i] = _cor(nome, k[i], vs[i], v, pele) if muda[k[i]] else tabela[k[i]]
	if detalhe > 0:
		_picotar(m, novo, ns, cs, a[Mesh.ARRAY_INDEX], k, detalhe, func(p): return _estampa(v, p, onde))
	else:
		# vértice do contorno que é de uma parte que some (cabelo raspado, careca) encolhe junto
		# e o cabelo que ficaria para fora do chapéu se achata embaixo dele
		var limite: float = {"": INF, "bone": 0.33, "bone_tras": 0.33, "touca": 0.31, "capacete": 0.33, "palha": 0.45}[v.chapeu]
		if nome == "malha2" and (v.corte == "careca" or limite < INF):
			novo = vs.duplicate()
			for i in vs.size():
				if dono[i] == CABELO and (v.corte == "careca" or vs[i].y > limite):
					var q := (vs[i] - CABECA).normalized()
					var pele_ := CABECA + q / (q / Vector3(0.341, 0.317, 0.312)).length()  # o ponto da cabeça bem embaixo
					novo[i] = pele_ + q * (0.004 if k[i] == CABELO else 0.03)
		m.v = novo.duplicate()
		m.n = ns.duplicate()
		m.c = cs
		m.i = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	match nome:
		"malha1":
			_tronco(m, v)
		"malha2":
			_cabeca(m, v)
		"malha4":
			_mao_direita(m, v)
		"malha6":
			_mao_esquerda(m, v)
	return m.malha(_mat)

static func _cor(nome: String, k: int, p: Vector3, v: Dictionary, pele: Color) -> Color:
	match k:
		LINHA:
			return CONTORNO
		PELE:
			if nome in ["malha4", "malha6"] and v.manga == "longa" and p.y > -0.19:
				return _estampa(v, p, "ante")
			return pele
		CABELO:
			return pele if v.corte == "careca" else CABELOS[v.cabelo]
		CIMA:
			if nome in ["malha3", "malha5"]:
				if v.manga in ["regata", "alca"]:
					return pele
				return _estampa(v, p, "braco")
			if nome == "malha1" and v.manga in ["regata", "alca"] and p.y > 1.0 and absf(p.x) > 0.17:
				return pele
			return _estampa(v, p, "tronco")
		BAIXO:
			match v.baixo:
				"saia":
					if nome in ["malha7", "malha9"]:
						return pele
					if nome in ["malha8", "malha10"]:
						return Color(0.95, 0.95, 0.93) if v.meia and p.y < -0.1 else pele
				"vestido":
					if nome == "malha1":
						return v.cima_cor if v.estampa != "poa" else _estampa(v, p, "tronco")
					return pele
				"bermuda":
					if nome in ["malha8", "malha10"]:
						if p.y > 0.02:
							return v.baixo_cor
						return Color(0.95, 0.95, 0.93) if v.meia and p.y < -0.1 else pele
			return v.baixo_cor
		PE:
			match v.pe:
				"chinelo":  # a sola colorida e a tira; o resto é o pé
					if p.y < -0.29:
						return v.pe_cor
					return v.pe_cor.lightened(0.2) if absf(p.x) < 0.02 and p.z > 0.05 else pele
				"tenis":
					return Color(0.95, 0.95, 0.93) if p.y < -0.295 else v.pe_cor
			return v.pe_cor
	return Color.MAGENTA

static func _picotar(m: Peca, vs: PackedVector3Array, ns: PackedVector3Array, cs: PackedColorArray, ii: PackedInt32Array, k: PackedByteArray, niveis: int, estampa: Callable) -> void:
	## Sem índice: triângulo da roupa de cima vira 4 ou 16 menores, cada um com a cor da estampa no meio dele.
	for t in range(0, ii.size(), 3):
		var a := ii[t]
		var b := ii[t + 1]
		var c := ii[t + 2]
		if k[a] != CIMA or k[b] != CIMA or k[c] != CIMA:
			m.i.append(m.ponto(vs[a], ns[a], cs[a]))
			m.i.append(m.ponto(vs[b], ns[b], cs[b]))
			m.i.append(m.ponto(vs[c], ns[c], cs[c]))
		else:
			_quatro(m, vs[a], vs[b], vs[c], ns[a], ns[b], ns[c], niveis, estampa)

static func _quatro(m: Peca, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nivel: int, estampa: Callable) -> void:
	if nivel == 0:
		var cor: Color = estampa.call((a + b + c) / 3.0)
		m.i.append(m.ponto(a, na, cor))
		m.i.append(m.ponto(b, nb, cor))
		m.i.append(m.ponto(c, nc, cor))
		return
	var ab := (a + b) * 0.5
	var bc := (b + c) * 0.5
	var ca := (c + a) * 0.5
	var nab := (na + nb).normalized()
	var nbc := (nb + nc).normalized()
	var nca := (nc + na).normalized()
	_quatro(m, a, ab, ca, na, nab, nca, nivel - 1, estampa)
	_quatro(m, ab, b, bc, nab, nb, nbc, nivel - 1, estampa)
	_quatro(m, ca, bc, c, nca, nbc, nc, nivel - 1, estampa)
	_quatro(m, ab, bc, ca, nab, nbc, nca, nivel - 1, estampa)

# ---------- peças somadas ----------

static func _tronco(m: Peca, v: Dictionary) -> void:
	var w: float = v.largura
	var frente: float = 0.19 + v.barriga * 0.1
	if v.baixo in ["saia", "vestido"]:  # roda de pano do quadril até o joelho
		var cor: Color = v.baixo_cor if v.baixo == "saia" else v.cima_cor
		var fim := 0.34 if v.baixo == "vestido" or v.idade == "crianca" else 0.38
		m.tronco(Vector3(0, 0.66, 0), Vector3(0, fim, 0), Vector2(0.2 * w, 0.15), Vector2(0.30 * w, 0.24), cor, 12)
	if "mochila" in v.leva:
		var c: Color = v.mochila_cor
		m.caixa(Vector3(0, 0.80, -0.285), Vector3(0.40 * w, 0.44, 0.17), c)
		m.caixa(Vector3(0, 0.70, -0.38), Vector3(0.28 * w, 0.18, 0.06), c.darkened(0.2), 0.016)
		for x in [-0.13, 0.13]:  # alças por cima do ombro
			m.caixa(Vector3(x * w, 0.93, frente - 0.005), Vector3(0.05, 0.28, 0.02), c.darkened(0.3), 0.012)
			m.caixa(Vector3(x * w, 1.06, 0.0), Vector3(0.05, 0.02, 0.36), c.darkened(0.3), 0.012)
	if "bolsa" in v.leva:  # a tiracolo: tira do ombro direito ao quadril esquerdo
		var c: Color = v.bolsa_cor
		m.caixa(Vector3(0.30 * w, 0.60, 0.03), Vector3(0.08, 0.2, 0.26), c)
		var de := Vector3(-0.2 * w, 1.07, 0)
		var ate := Vector3(0.29 * w, 0.68, 0)
		for z in [frente - 0.005, -0.195]:
			var meio := (de + ate) / 2.0 + Vector3(0, 0, z)
			m.caixa(meio, Vector3(0.035, (ate - de).length(), 0.02), c.darkened(0.2), 0.01, Basis(Vector3.BACK, atan2(ate.x - de.x, de.y - ate.y)))
	if "pochete" in v.leva:
		m.caixa(Vector3(0, 0.62, frente - 0.005), Vector3(0.24, 0.09, 0.07), v.bolsa_cor, 0.014)
	if "capuz" in v.leva:
		m.elipsoide(Vector3(0, 1.05, -0.17), Vector3(0.2 * w, 0.09, 0.08), v.cima_cor.darkened(0.08))

static func _cabeca(m: Peca, v: Dictionary) -> void:
	var cab: Color = CABELOS[v.cabelo]
	match v.corte:
		"longo":
			m.elipsoide(Vector3(0, 0.10, -0.16), Vector3(0.335, 0.34, 0.2), cab)
		"rabo":
			m.elipsoide(Vector3(0, 0.38, -0.36), Vector3(0.07, 0.06, 0.06), cab.darkened(0.2), 0.012)
			m.elipsoide(Vector3(0, 0.22, -0.43), Vector3(0.09, 0.17, 0.08), cab, BORDA, Basis(Vector3.RIGHT, 0.35))
		"chiquinha":
			for x in [-0.34, 0.34]:
				m.elipsoide(Vector3(x, 0.40, -0.06), Vector3(0.1, 0.13, 0.1), cab)
		"black":
			m.elipsoide(Vector3(0, 0.40, -0.07), Vector3(0.43, 0.37, 0.40), cab, BORDA, Basis(), -0.15)
	var c1: Color = v.chapeu_cor
	var c2: Color = v.chapeu_cor2
	match v.chapeu:
		"bone", "bone_tras":
			var s := 1.0 if v.chapeu == "bone" else -1.0
			m.elipsoide(Vector3(0, 0.30, -0.01), Vector3(0.37, 0.37, 0.375), c1, BORDA, Basis(), 0.12)
			m.elipsoide(Vector3(0, 0.36, 0.33 * s), Vector3(0.24, 0.022, 0.2), c2, 0.014, Basis(Vector3.RIGHT, 0.12 * s))
			m.elipsoide(Vector3(0, 0.675, -0.01), Vector3(0.03, 0.015, 0.03), c2, 0.0)
		"palha":
			m.tronco(Vector3(0, 0.46, -0.01), Vector3(0, 0.78, -0.01), Vector2(0.36, 0.36), Vector2(0.30, 0.30), c1, 12, true)
			m.tronco(Vector3(0, 0.46, -0.01), Vector3(0, 0.53, -0.01), Vector2(0.365, 0.365), Vector2(0.35, 0.35), c2, 12, false, 0.008)
			m.tronco(Vector3(0, 0.43, -0.01), Vector3(0, 0.465, -0.01), Vector2(0.66, 0.66), Vector2(0.62, 0.62), c1.darkened(0.05), 14, true, 0.014)
		"touca":
			m.elipsoide(Vector3(0, 0.33, -0.02), Vector3(0.365, 0.35, 0.37), c1, BORDA, Basis(), 0.0)
			m.tronco(Vector3(0, 0.31, -0.02), Vector3(0, 0.42, -0.02), Vector2(0.375, 0.38), Vector2(0.37, 0.375), c1.darkened(0.15), 14, false, 0.012)
		"capacete":
			m.elipsoide(Vector3(0, 0.33, -0.01), Vector3(0.38, 0.39, 0.39), c1, BORDA, Basis(), 0.05)
			m.tronco(Vector3(0, 0.33, -0.01), Vector3(0, 0.36, -0.01), Vector2(0.46, 0.48), Vector2(0.44, 0.46), c1.darkened(0.08), 14, true, 0.012)
			m.caixa(Vector3(0, 0.70, -0.01), Vector3(0.08, 0.05, 0.62), c1.darkened(0.1), 0.01)

static func _mao_direita(m: Peca, v: Dictionary) -> void:
	## A mão fica na ponta do antebraço, em y -0.3 no espaço dele.
	if "celular" in v.leva:
		m.caixa(Vector3(0, -0.33, 0.075), Vector3(0.06, 0.11, 0.018), Color(0.10, 0.10, 0.12), 0.008)
		m.caixa(Vector3(0, -0.33, 0.085), Vector3(0.048, 0.09, 0.004), Color(0.35, 0.55, 0.70), 0.0)
	if "bengala" in v.leva:
		m.tronco(Vector3(0, -0.28, 0.04), Vector3(0, -0.74, 0.04), Vector2(0.018, 0.018), Vector2(0.018, 0.018), Color(0.36, 0.24, 0.14), 6, true, 0.01)
		m.caixa(Vector3(0, -0.28, 0.08), Vector3(0.03, 0.03, 0.1), Color(0.30, 0.20, 0.12), 0.01)
	if "guarda_chuva" in v.leva:
		m.tronco(Vector3(0, -0.36, 0.04), Vector3(0, -0.70, 0.04), Vector2(0.05, 0.05), Vector2(0.015, 0.015), Color(0.10, 0.12, 0.25), 8, true, 0.012)
		m.tronco(Vector3(0, -0.26, 0.04), Vector3(0, -0.36, 0.04), Vector2(0.012, 0.012), Vector2(0.012, 0.012), Color(0.15, 0.12, 0.10), 6, true, 0.006)

static func _mao_esquerda(m: Peca, v: Dictionary) -> void:
	if "sacola" in v.leva:  # sacola de mercado, pendurada pela alça
		var c: Color = v.sacola_cor
		m.caixa(Vector3(0, -0.50, 0), Vector3(0.22, 0.24, 0.11), c, 0.016)
		m.caixa(Vector3(0, -0.47, 0.057), Vector3(0.16, 0.04, 0.004), Color(0.80, 0.15, 0.12), 0.0)
		for x in [-0.05, 0.05]:
			m.caixa(Vector3(x, -0.35, 0), Vector3(0.015, 0.1, 0.012), c.darkened(0.1), 0.006)

class Peca:
	## Malha que junta o que veio do boneco com as peças novas, tudo pintado pela cor do vértice.
	## Cada peça nova ganha a sua casca do contorno: a mesma forma, um pouco maior e virada do avesso.
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func ponto(p: Vector3, nn: Vector3, cor: Color) -> int:
		v.append(p)
		n.append(nn)
		c.append(cor)
		return v.size() - 1

	func tri(a: int, b: int, d: int, fora: Vector3, frente: bool) -> void:
		## Nos bonecos, a face da frente gira no sentido do relógio vista de fora; a do contorno, ao contrário.
		var g := (v[b] - v[a]).cross(v[d] - v[a])
		if (g.dot(fora) < 0.0) == frente:
			i.append_array([a, b, d])
		else:
			i.append_array([a, d, b])

	func malha(mat: Material) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mat)
		return m

	func elipsoide(centro: Vector3, r: Vector3, cor: Color, borda := BORDA, giro := Basis(), de := -1.0, seg := 12, aneis := 8) -> void:
		## de: de onde começa, em seno da latitude (-1 é a bola inteira; 0 é meia bola, de cima).
		for casca in ([false, true] if borda > 0.0 else [false]):
			var rr := r + Vector3.ONE * (borda if casca else 0.0)
			var lat0 := asin(clampf(de, -1.0, 1.0))
			var base := v.size()
			for a in aneis + 1:
				var lat := lerpf(lat0, PI / 2, float(a) / aneis)
				for s in seg:
					var lon := TAU * s / seg
					var q := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
					ponto(centro + giro * (q * rr), (giro * (q / rr)).normalized(), CONTORNO if casca else cor)
			for a in aneis:
				for s in seg:
					var p0 := base + a * seg + s
					var p1 := base + a * seg + (s + 1) % seg
					var p2 := p0 + seg
					var p3 := p1 + seg
					var fora := (v[p0] + v[p3]) * 0.5 - centro
					tri(p0, p1, p3, fora, not casca)
					tri(p0, p3, p2, fora, not casca)

	func tronco(de: Vector3, ate: Vector3, r0: Vector2, r1: Vector2, cor: Color, seg := 10, tampa := false, borda := BORDA) -> void:
		## Tronco de cone com boca oval (raio em x e em z), de "de" até "ate".
		var eixo := (ate - de).normalized()
		var x := Vector3.RIGHT if absf(eixo.dot(Vector3.RIGHT)) < 0.9 else Vector3.BACK
		var z := x.cross(eixo).normalized()
		x = eixo.cross(z).normalized()
		for casca in ([false, true] if borda > 0.0 else [false]):
			var e := borda if casca else 0.0
			var a0 := de - eixo * (e if tampa else 0.0)
			var a1 := ate + eixo * (e if tampa else 0.0)
			var base := v.size()
			for s in seg:
				var t := TAU * s / seg
				var d0 := x * cos(t) * (r0.x + e) + z * sin(t) * (r0.y + e)
				var d1 := x * cos(t) * (r1.x + e) + z * sin(t) * (r1.y + e)
				var nn := (x * cos(t) / maxf(r0.x, 0.01) + z * sin(t) / maxf(r0.y, 0.01)).normalized()
				ponto(a0 + d0, nn, CONTORNO if casca else cor)
				ponto(a1 + d1, nn, CONTORNO if casca else cor)
			var meio := (a0 + a1) * 0.5
			for s in seg:
				var p0 := base + s * 2
				var p1 := base + ((s + 1) % seg) * 2
				var fora := v[p0] + v[p1 + 1] - meio * 2.0
				tri(p0, p1, p1 + 1, fora, not casca)
				tri(p0, p1 + 1, p0 + 1, fora, not casca)
			if tampa:
				for lado in 2:
					var o := ponto(a0 if lado == 0 else a1, -eixo if lado == 0 else eixo, CONTORNO if casca else cor)
					var primeiro := v.size()
					for s in seg:
						ponto(v[base + s * 2 + lado], -eixo if lado == 0 else eixo, CONTORNO if casca else cor)
					for s in seg:
						tri(o, primeiro + s, primeiro + (s + 1) % seg, -eixo if lado == 0 else eixo, not casca)

	func caixa(centro: Vector3, t: Vector3, cor: Color, borda := BORDA, giro := Basis()) -> void:
		for casca in ([false, true] if borda > 0.0 else [false]):
			var h := (t + Vector3.ONE * (borda * 2.0 if casca else 0.0)) * 0.5
			for f in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
				var u: Vector3 = Vector3.UP if absf(f.y) < 0.5 else Vector3.RIGHT
				var w: Vector3 = f.cross(u)
				var nn: Vector3 = giro * f
				var q := []
				for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					q.append(ponto(centro + giro * ((f + u * k.x + w * k.y) * h), nn, CONTORNO if casca else cor))
				tri(q[0], q[1], q[2], nn, not casca)
				tri(q[0], q[2], q[3], nn, not casca)
