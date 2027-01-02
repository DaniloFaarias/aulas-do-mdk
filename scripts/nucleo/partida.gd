extends Node
## Estado da partida. Tudo que precisa ser igual para todos os jogadores mora aqui.

signal objetivo_mudou(texto: String)
signal falou(texto: String)
signal disse(id: String, quem: String)  ## uma fala de dados/falas.json; quem toca a voz é Sons
signal energia_mudou(ligada: bool)
signal missao_comecou(id: String)
signal missao_acabou(id: String, cumpriu: bool)
signal cena_comecou(id: String)
signal cena_acabou(id: String)
signal avancou(tipo: String, alvo: String, de: int)  ## a missão passou do passo "de"; a Rede conta para a turma
signal pegou_item(onde: Vector3)
signal houve(fato: String, dado: int)  ## algo que vale para a partida inteira: beber, cebola, morreu, mordida... A Rede conta para a turma
signal pediu_hora(h: float)            ## a missão mudou a hora do dia

const ARQUIVO := "user://progresso.json"   ## o de antes dos jogos salvos; vira o jogo 1
const VAGAS := 4                           ## quantos jogos salvos cabem, como no GTA
const QUAL_VAGA := "user://vaga.txt"       ## qual jogo salvo estava em uso

var personagens: Dictionary = {}
var missoes: Dictionary = {}
var cenas: Dictionary = {}
var historia: Dictionary = {}     ## dados/capitulos.json
var capitulo: String:             ## o capítulo em que a partida está: o primeiro que ainda tem missão por fazer; vazio = acabou
	get:
		for c in historia.ordem:
			if not historia.capitulos[c].missoes.all(func(m): return m in feitas):
				return c
		return ""
var mortes := {}                  ## capítulo -> quantas vezes alguém da partida morreu nele
var sede := -1.0                  ## de 0 (bem) a 1 (seco), a mesma para todos; -1 = ninguém está com sede
var regra := ""                   ## a regra da noite que já foi lida
var regra_t := 0.0                ## quebraram: por quantos segundos os inspetores ainda vêm
var visita := {}                  ## na partida de outro: o progresso de quem joga aqui, guardado até ele sair
var _sem_cena := false            ## alcançando quem já está no meio da missão: nada de filme nem conversa
var jogadores: Array[Node] = []
var convidados: Array[Node] = []  ## só em quem hospeda: o boneco de quem joga noutro computador; o mundo existe em volta dele também
var em_rede := false         ## há uma partida com a turma aberta: menu não para o mundo
var parado := false          ## em rede, com um menu aberto: só quem joga aqui fica parado
var missao := ""
var puxou: Node = null       ## o jogador que começou a missão
var cena := ""               ## cutscene passando agora; a partida espera por ela
var passo := 0
var tempo := 0.0             ## tempo que falta, quando o passo tem relógio
var itens: Array[Vector3] = []  ## o que falta coletar
var conta := 0               ## quantos já caíram, no passo de derrubar
var danca := {}              ## a roda de break: seta pedida, tempo dela, quantas foram e acertos
var energia := false
var dinheiro := 0
var respeito := 0
var feitas: Array = []
var procurado := 0.0         ## 0 a 5 estrelas
var bolsas := {}             ## quem -> {itens: {arma: {pente, reserva}}, mao: arma ou "", guardadas: o que ficou no portão}
var _bolsas_lidas: Array = []  ## as do arquivo, na ordem dos jogadores
var radio := ""              ## última estação que alguém escolheu num carro
var garagem := {}            ## o carro guardado na casa da turma: {tipo, cor}; vazio se não tem
var abertas: Array = []      ## portas trancadas que alguém já abriu
var saltos: Array = []       ## saltos da cidade que já pagaram o prêmio
var treino := {"corrida": 0, "forca": 0}  ## níveis da academia, de 0 a 3, para a turma toda
var nitro := 0               ## cargas de nitro da autopeças; valem em qualquer carro que a turma dirigir
var pecas := {"pneu": false, "suspensao": false}  ## peças da autopeças, também para qualquer carro da turma
var codigos: Array = []      ## o que os códigos liberaram de vez, como a garagem do Jocar
var dicas: Array = []        ## as dicas de controle que já apareceram; veja Dicas
var recordes := {}           ## máquina do fliperama -> mais pontos
var visual := {}             ## o que cada um comprou na Boné e Cia: id -> {lugar: peça}; veja Roupas
var hora := -1.0             ## a hora em que dormiram; -1 = começa na de sempre
var _calmo := 0.0
var salvar := true
var arquivo := ARQUIVO       ## o robô usa outro, para não mexer no de quem joga
var prefixo := "user://jogo_"  ## jogo salvo n mora em prefixo + n + ".json"; o robô troca
var vaga := 1                ## o jogo salvo em uso: o progresso vai para ele sozinho
var quem := ""               ## com quem estava jogando quando salvou
var onde := Vector3.INF      ## onde estava; INF = começa na casa da turma

func _ready() -> void:
	if FileAccess.file_exists(ARQUIVO) and not FileAccess.file_exists(caminho(1)):  # o progresso de antes vira o jogo 1
		DirAccess.copy_absolute(ARQUIVO, caminho(1))
	if FileAccess.file_exists(QUAL_VAGA):
		vaga = clampi(int(FileAccess.get_file_as_string(QUAL_VAGA)), 1, VAGAS)
	arquivo = caminho(vaga)
	personagens = _ler("res://dados/personagens.json")
	missoes = _ler("res://dados/missoes.json")
	cenas = _ler("res://dados/cutscenes.json")
	cenas.erase("_leia")
	historia = _ler("res://dados/capitulos.json")
	Falas.resolver(missoes)
	Falas.resolver(cenas)
	Falas.resolver(historia)

func _ler(caminho: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	assert(d is Dictionary, "Arquivo de dados inválido: " + caminho)
	return d

func todos() -> Array:
	## Quem joga neste computador e, em quem hospeda, também quem joga nos outros.
	return (jogadores + convidados).filter(func(j): return is_instance_valid(j) and j.is_inside_tree())

func pausar(sim: bool) -> void:
	## Abriu um menu. Sozinho, o jogo inteiro para; com a turma, o mundo é de todos e só quem abriu espera.
	parado = sim and em_rede
	get_tree().paused = sim and not em_rede
	for j in jogadores:
		if is_instance_valid(j) and j is Personagem:
			j.comando.parar()
			j.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
			j.process_mode = Node.PROCESS_MODE_DISABLED if parado and not j.carro else Node.PROCESS_MODE_INHERIT
	for l in get_tree().get_nodes_in_group("leitores"):
		l.process_mode = Node.PROCESS_MODE_DISABLED if parado else Node.PROCESS_MODE_INHERIT

func zerar() -> void:
	jogadores.clear()
	convidados.clear()
	parado = false
	puxou = null
	cena = ""
	missao = ""
	passo = 0
	energia = false
	procurado = 0.0
	itens.clear()
	bolsas.clear()
	_bolsas_lidas = []
	radio = ""
	garagem = {}
	abertas = []
	saltos = []
	treino = {"corrida": 0, "forca": 0}
	nitro = 0
	pecas = {"pneu": false, "suspensao": false}
	visual = {}
	codigos = []
	recordes = {}
	dicas = []
	hora = -1.0
	quem = ""
	onde = Vector3.INF
	mortes = {}
	visita = {}
	_sem_noite()
	if salvar and FileAccess.file_exists(arquivo):
		var d = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
		if d is Dictionary:
			dinheiro = int(d.get("dinheiro", 0))
			respeito = int(d.get("respeito", 0))
			feitas = d.get("feitas", [])
			var mo = d.get("mortes", {})
			if mo is Dictionary:
				for c in mo:
					mortes[c] = int(mo[c])
			var l = d.get("bolsas", [])
			_bolsas_lidas = l if l is Array else []
			radio = str(d.get("radio", ""))
			var g = d.get("garagem", {})
			garagem = g if g is Dictionary else {}
			var a = d.get("abertas", [])
			abertas = a if a is Array else []
			var sl = d.get("saltos", [])
			saltos = sl if sl is Array else []
			var cg = d.get("codigos", [])
			codigos = cg if cg is Array else []
			var dc = d.get("dicas", [])  # jogo salvo de antes não tem: vê todas uma vez
			dicas = dc if dc is Array else []
			var rc = d.get("recordes", {})
			if rc is Dictionary:
				for k in rc:
					recordes[k] = int(rc[k])
			var tr = d.get("treino", {})
			if tr is Dictionary:
				for k in treino:
					treino[k] = clampi(int(tr.get(k, 0)), 0, 3)
			nitro = maxi(0, int(d.get("nitro", 0)))
			var pc = d.get("pecas", {})
			if pc is Dictionary:
				for k in pecas:
					pecas[k] = bool(pc.get(k, false))
			var vi = d.get("visual", {})
			if vi is Dictionary:
				for k in vi:
					if vi[k] is Dictionary:
						visual[k] = vi[k]
			hora = float(d.get("hora", -1.0))
			quem = str(d.get("quem", ""))
			var o = d.get("onde", [])
			if o is Array and o.size() == 3:
				onde = Vector3(float(o[0]), float(o[1]), float(o[2]))

func _guardar() -> void:
	if salvar:
		var d := {"dinheiro": dinheiro, "respeito": respeito, "feitas": visita.get("feitas", feitas), "mortes": visita.get("mortes", mortes), "bolsas": jogadores.map(bolsa),
			"radio": radio, "garagem": garagem, "abertas": abertas, "saltos": saltos, "treino": treino, "nitro": nitro, "pecas": pecas, "visual": visual, "codigos": codigos, "recordes": recordes, "dicas": dicas, "hora": hora,
			"data": Time.get_datetime_string_from_system(false, true)}
		if not jogadores.is_empty() and is_instance_valid(jogadores[0]):
			var j = jogadores[0]
			d["quem"] = j.id
			if not j.carro and j.is_on_floor() and missao == "":  # no meio de missão ou de carro, volta para casa
				d["onde"] = [j.global_position.x, j.global_position.y, j.global_position.z]
		var f := FileAccess.open(arquivo, FileAccess.WRITE)
		f.store_string(JSON.stringify(d))

# ---------- jogos salvos, como no GTA ----------

func caminho(n: int) -> String:
	return prefixo + str(n) + ".json"

func resumo(n: int) -> Dictionary:
	## O que a tela de jogos salvos mostra de um jogo: vazio, ou missões feitas, dinheiro, quem e quando.
	if not FileAccess.file_exists(caminho(n)):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(caminho(n)))
	if not d is Dictionary:
		return {}
	var f = d.get("feitas", [])
	return {"feitas": f.size() if f is Array else 0, "total": missoes.size(), "dinheiro": int(d.get("dinheiro", 0)),
		"quem": str(d.get("quem", "")), "data": str(d.get("data", ""))}

func salvar_em(n: int) -> void:
	## Grava o jogo de agora no jogo salvo n, que passa a ser o que está em uso.
	var era := salvar
	salvar = true
	arquivo = caminho(n)
	_guardar()
	salvar = era
	_usar(n)

func carregar(n: int) -> void:
	## Passa a usar o jogo salvo n. Quem chama recarrega a cena; vazio começa do zero.
	_usar(n)
	zerar()
	if resumo(n).is_empty():
		dinheiro = 0
		respeito = 0
		feitas = []
		mortes = {}

func recomecar() -> void:
	## Apaga o jogo salvo em uso e começa a história de novo nele.
	DirAccess.remove_absolute(arquivo)
	zerar()
	dinheiro = 0
	respeito = 0
	feitas = []
	mortes = {}

func apagar(n: int) -> void:
	DirAccess.remove_absolute(caminho(n))

func _usar(n: int) -> void:
	vaga = n
	arquivo = caminho(n)
	if salvar and prefixo == "user://jogo_":
		var f := FileAccess.open(QUAL_VAGA, FileAccess.WRITE)
		f.store_string(str(n))

func bolsa(p: Node) -> Dictionary:
	## As armas de cada um. A do jogador vem do arquivo; a dos outros nasce vazia.
	if not bolsas.has(p):
		var b := {"itens": {}, "mao": "", "guardadas": {}}
		var i := jogadores.find(p)
		if i >= 0 and i < _bolsas_lidas.size() and _bolsas_lidas[i] is Dictionary:
			for onde in ["itens", "guardadas"]:
				var l = _bolsas_lidas[i].get(onde, {})
				for id in l if l is Dictionary else {}:
					if l[id] is Dictionary:
						b[onde][id] = {"pente": int(l[id].get("pente", 0)), "reserva": int(l[id].get("reserva", 0))}
		bolsas[p] = b
	return bolsas[p]

# ---------- a história em capítulos ----------

func capitulo_de(id: String) -> String:
	## Em que capítulo está a missão; vazio se ela é solta.
	for c in historia.ordem:
		if id in historia.capitulos[c].missoes:
			return c
	return ""

func falta_antes(id: String) -> String:
	## A missão que precisa vir antes desta e ainda não foi feita; vazio se já pode. "depois" é uma ou uma lista.
	var antes = missoes[id].get("depois", "")
	for m in antes if antes is Array else [antes]:
		if m != "" and missoes.has(m) and not m in feitas:
			return m
	return ""

func fora_da_historia(id: String) -> bool:
	## Quem está sumido no capítulo não aparece durante as missões dele. Na cidade livre, aparece.
	return missao != "" and id in historia.capitulos.get(capitulo_de(missao), {}).get("sumidos", [])

func sumiu(quem_: String) -> bool:
	## O substituto que já não está mais no mundo.
	return historia.substitutos.has(quem_) and historia.substitutos[quem_].depois_de in feitas

func nome_de(id: String) -> String:
	## O nome de quem fala: da turma ou das pessoas da história.
	return personagens[id].nome if personagens.has(id) else historia.pessoas.get(id, {}).get("nome", id)

func fato(nome: String, dado := 0) -> void:
	## Aconteceu algo que vale para todos. Quem reage é Historia; aqui ficam só as contas.
	if nome == "morreu":
		var c := capitulo
		if c != "":
			mortes[c] = int(mortes.get(c, 0)) + 1
	houve.emit(nome, dado)
	if nome == "mordida" and passo_atual().get("tipo", "") == "comer" and contar(int(passo_atual().quantos)):
		aconteceu("comer", passo_atual().alvo)

func visitar(h: Dictionary) -> void:
	## Entrou na partida de outro: o progresso da história passa a ser o de quem hospeda.
	if visita.is_empty():
		visita = {"feitas": feitas, "mortes": mortes}
	feitas = h.get("feitas", []).duplicate()
	mortes = h.get("mortes", {}).duplicate()

func voltar_da_visita() -> void:
	if not visita.is_empty():
		feitas = visita.feitas
		mortes = visita.mortes
		visita = {}

func _sem_noite() -> void:
	sede = -1.0
	regra = ""
	regra_t = 0.0

func abrir_cena(id: String) -> void:
	if cena == "" and cenas.has(id) and not _sem_cena:
		cena = id
		cena_comecou.emit(id)

func fechar_cena() -> void:
	var id := cena
	cena = ""
	cena_acabou.emit(id)

func comecar(id: String, quem: Node = null) -> void:
	missao = id
	puxou = quem
	passo = 0
	_sem_noite()
	if missoes[id].has("hora"):
		pediu_hora.emit(float(missoes[id].hora))
	missao_comecou.emit(id)
	falou.emit(missoes[id].convite)
	_entrar_no_passo()
	abrir_cena(id + "_inicio")

func passo_atual() -> Dictionary:
	return {} if missao == "" else missoes[missao].passos[passo]

func _entrar_no_passo() -> void:
	var p := passo_atual()
	conta = 0
	if not p.get("mesmo_tempo", false):  # senão o relógio do passo anterior continua
		tempo = float(p.get("tempo", 0))
	objetivo_mudou.emit(p.texto)

## Chamado pelo jogo quando algo acontece: ("chegar", "entrada"), ("usar", "disjuntor")...
func aconteceu(tipo: String, alvo: String) -> bool:
	var p := passo_atual()
	if p.is_empty() or p.tipo != tipo or (p.alvo != alvo and p.alvo != "qualquer"):
		return false
	if alvo == "disjuntor":
		energia = true
		energia_mudou.emit(true)
	if p.has("fala"):
		dizer(p)
	passo += 1
	avancou.emit(tipo, alvo, passo - 1)
	if p.has("cena"):
		abrir_cena(p.cena)
	if passo >= missoes[missao].passos.size():
		terminar(true)
	else:
		_entrar_no_passo()
	return true

func dizer(p: Dictionary) -> void:
	## A fala de um passo: legenda com quem fala e a voz, se houver.
	if not p.has("fala_id"):
		var de: String = p.get("quem_fala", "")
		falou.emit(p.fala if de == "" else "%s: %s" % [personagens.get(de, {"nome": de}).nome, p.fala])
		return
	var quem: String = p.fala_de
	if quem == "jogador":
		quem = puxou.id if is_instance_valid(puxou) else "danilo"
	falou.emit(Falas.legenda(p.fala_id, quem))
	disse.emit(p.fala_id, quem)

func contar(quantos: int) -> bool:
	## Mais um. Verdadeiro quando chegou no que o passo pede.
	conta += 1
	return conta >= quantos

func pegou(i: int) -> void:
	pegou_item.emit(itens[i])
	itens.remove_at(i)
	if itens.is_empty():
		aconteceu("coletar", passo_atual().alvo)

func terminar(cumpriu: bool) -> void:
	if missao == "":
		return
	var id := missao
	missao = ""
	passo = 0
	tempo = 0.0
	itens.clear()
	danca.clear()
	_sem_noite()
	if cumpriu:
		if missoes[id].has("hora_fim"):
			pediu_hora.emit(float(missoes[id].hora_fim))
		if not visita.is_empty() and capitulo_de(id) == "" and not id in visita.feitas:
			visita.feitas.append(id)  # missão solta feita em grupo vale também para quem veio jogar
		var repetida := id in feitas
		dinheiro += int(missoes[id].recompensa * (0.4 if repetida else 1.0))
		respeito += 2 if repetida else 10
		if not repetida:
			feitas.append(id)
		_guardar()
	objetivo_mudou.emit("")
	missao_acabou.emit(id, cumpriu)
	if cumpriu:
		abrir_cena(id + "_fim")

func aprontou(q: float) -> void:
	procurado = clampf(procurado + q, 0.0, 5.0)
	_calmo = 0.0

func atualizar(dt: float, a_vista: bool) -> void:
	if cena != "":
		return
	if tempo > 0.0:
		tempo -= dt
		if tempo <= 0.0:
			terminar(false)
	_calmo = 0.0 if a_vista else _calmo + dt
	if procurado > 0.0 and _calmo > 10.0:
		_calmo = 4.0
		procurado = maxf(0.0, ceilf(procurado) - 1.0)
