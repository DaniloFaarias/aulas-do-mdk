class_name Historia
extends Node3D
## O que a história em capítulos põe no mundo: quem é quem na missão, conversas, a sede, a regra da noite,
## as rajadas da fábrica, a banca do Seu Osvaldo, a aula da Raíssa e a risada que se ouve quando alguém morre.
## O texto e as regras estão em dados/capitulos.json. O que vale para todos (capítulo, mortes, sede, regra)
## mora em Partida; quem hospeda faz a conta e manda para a turma (pacote e receber).

const SONS := ["risada", "palmas", "galho", "rajada", "teclado", "areia"]  ## ogg de assets/sons, feitos por ferramentas/sons_historia.py
const AVISO := 1.6            ## segundos do ronco antes de a rajada soprar
const SOPRO := 1.8
const ENTRE := 5.5            ## de uma rajada até o ronco da outra
const DANO_RAJADA := 16.0
const PO := Color(0.50, 0.47, 0.42)  ## o que sobra de quem secou
const CEBOLA_MATA := 0.85     ## quanto de sede uma cebola tira

var jogo: Jogo
var tela: HistoriaTela
var treinadora: Treinadora
var rajada := -1.0            ## tempo da rajada: -1 parada; até AVISO ronca, depois sopra
var da_regra: Array[Inspetor] = []   ## os que a regra quebrada chamou
var risadas := 0              ## para o robô
var ditas: Array = []         ## chaves das falas já ditas na missão; para o robô e para não repetir
var _fila: Array = []         ## falas esperando a vez: [quem, texto, chave, id em dados/falas.json]
var _fala_t := 0.0
var _era := ""                ## com quem jogava antes de a história tirar o personagem dele
var _banca: Node3D
var _osvaldo: Node3D
var _osvaldo_anim: Animador
var _papo := 0
var _monte: Array[Node3D] = []  ## as cebolas da banca
var _paredes: Node3D          ## os 67 do corredor
var _espera := 0.0            ## até a próxima rajada
var _levou := false           ## esta rajada já pegou quem joga aqui
var _vida := 100.0
var _palmas := 0.0
var _confere := 0.0

func _ready() -> void:
	for nome in SONS:
		var t := AudioStreamPlayer.new()
		t.stream = load("res://assets/sons/%s.ogg" % nome)
		t.volume_db = -80.0
		jogo.sons.add_child(t)
		jogo.sons._tocadores[nome] = t
	Partida.missao_comecou.connect(_comecou)
	Partida.missao_acabou.connect(_acabou)
	Partida.objetivo_mudou.connect(func(_t): _passo_novo())
	Partida.avancou.connect(func(_t, _a, de): _passo_feito(de))
	Partida.cena_acabou.connect(_cena_acabou)
	Partida.houve.connect(_houve)
	Partida.pediu_hora.connect(func(h): jogo.ceu.hora = h)
	if jogo.cidade is CidadeNova:
		_montar_banca()
		_montar_bebedouro()

func ligar_tela() -> void:
	tela = HistoriaTela.new()
	tela.jogo = jogo
	jogo.tela.add_child(tela)

# ---------- gente da história ----------

static func pessoa(id: String, vazia := false) -> Node3D:
	## O boneco de alguém de dados/capitulos.json, de frente para +z, como os outros modelos.
	var d: Dictionary = Partida.historia.pessoas.get(id, {})
	if not d.has("semente"):
		return (load("res://assets/bonecos/%s.glb" % d.get("modelo", "gente_1")) as PackedScene).instantiate()
	var s := int(d.semente)
	var v := GenteVisual.sortear(s, {"idade": d.idade})
	while v.sexo != d.sexo:
		s += 1000
		v = GenteVisual.sortear(s, {"idade": d.idade})
	for k in d.visual:
		var x = d.visual[k]
		v[k] = Color(x) if x is String and x.begins_with("#") else (int(x) if k == "forma" else x)
	if vazia:  # o que aparece nas mangas é pó
		v.pele = PO
	var n := GenteVisual.montar(v)
	if d.get("rosto", "") == "desenhado":
		SemRosto.desenhar(n)
	return n

static func objeto(nome: String) -> Node3D:
	## Coisas que só aparecem em cutscene.
	var n := Node3D.new()
	var pele := Enfeite.cor(Color(0.86, 0.68, 0.55), false)
	match nome:
		"luva":  # a pele da mão, inteira e vazia
			Enfeite.peca(n, Enfeite.bola(0.06), pele, Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1.0, 0.22, 1.1))
			for k in 4:
				Enfeite.peca(n, Enfeite.caixa(Vector3(0.022, 0.011, 0.085)), pele, Vector3(-0.042 + k * 0.028, 0.008, 0.088 - absf(k - 1.4) * 0.009), Vector3(0.12 * (k % 2), (k - 1.5) * 0.12, 0))
			Enfeite.peca(n, Enfeite.caixa(Vector3(0.02, 0.011, 0.065)), pele, Vector3(0.07, 0.008, 0.02), Vector3(0, 0.9, 0))
			Enfeite.peca(n, Enfeite.caixa(Vector3(0.075, 0.008, 0.07)), pele, Vector3(0, 0.006, -0.08), Vector3(0.1, 0, 0))
		"cebola":
			Enfeite.peca(n, Enfeite.bola(0.07), Enfeite.cor(Color(0.72, 0.42, 0.56), false))
	return n

static func esvaziar(m: Node3D) -> void:
	## Só a roupa em pé, cheia de pó.
	var c := m.find_child("cabeca", true, false) as Node3D
	if c:
		c.visible = false
	var corpo := m.find_child("corpo", true, false) as Node3D
	var po := Enfeite.cor(PO, false)
	if corpo:
		Enfeite.peca(corpo, Enfeite.bola(0.2), po, Vector3(0, 2.27, 0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
	for k in 9:
		var a := k * 2.4
		Enfeite.peca(m, Enfeite.bola(0.2), po, Vector3(cos(a) * 0.1 * k * 0.55, 0.01, sin(a) * 0.1 * k * 0.55), Vector3.ZERO, Vector3(1.3, 0.28, 1.3))

func ocupado(id: String) -> bool:
	## Alguém da partida já é este personagem.
	if jogo.jogador.id == id:
		return true
	return jogo.rede != null and jogo.rede.bonecos.values().any(func(b): return is_instance_valid(b) and b.id == id)

func livre(id: String) -> String:
	## Quem faz o papel de id numa missão: ele mesmo ou, se alguém da partida já for ele, outro da turma.
	if not ocupado(id):
		return id
	for outro in ["jojo", "davi", "mauro", "alizum", "negueba", "danilo", "enzo", "kevin", "dias"]:
		if not ocupado(outro) and Partida.passo_atual().get("quem", "") != outro:
			return outro
	return id

func _papeis(id: String) -> void:
	## Nas missões dos capítulos, quem está sumido sai de cena e quem puxou vira o protagonista.
	var c := Partida.capitulo_de(id)
	if c == "":
		return
	var cap: Dictionary = Partida.historia.capitulos[c]
	var quer := ""
	if Partida.puxou == jogo.jogador and Partida.missoes[id].get("vira_protagonista", false) and not ocupado(cap.protagonista):
		quer = cap.protagonista
	elif jogo.jogador.id in cap.sumidos:
		for outro in [cap.protagonista] + Jogo.TURMA:
			if not outro in cap.sumidos and not ocupado(outro):
				quer = outro
				break
	_era = jogo.jogador.id if jogo.jogador.id in cap.sumidos else ""
	for a in jogo.turma:  # e da turma que segue também
		if a.id in cap.sumidos:
			for outro in Jogo.TURMA:
				if not outro in cap.sumidos and outro != quer and not ocupado(outro) and not jogo.turma.any(func(b): return b.id == outro):
					a.vestir(outro)
					break
	if quer != "":
		jogo.trocar(quer)

# ---------- a missão ----------

func _comecou(id: String) -> void:
	_fila.clear()
	ditas.clear()
	_fala_t = 0.0
	rajada = -1.0
	_espera = 3.0
	_papeis(id)
	if Partida.missoes[id].has("sede"):
		Partida.sede = 0.2

# ---------- a ordem da história ----------

const RESPIRO := 4.0          ## segundos entre o fim de uma missão e o começo da que ela puxa
var _puxa := ""               ## a que vem sozinha a seguir
var _puxa_t := 0.0

func proxima() -> String:
	## A próxima missão dos capítulos que dá para fazer; vazio quando acabaram.
	for c in Partida.historia.ordem:
		for m in Partida.historia.capitulos[c].missoes:
			if not m in Partida.feitas and Partida.falta_antes(m) == "":
				return m
	return ""

func jogo_novo() -> bool:
	## Ninguém fez nada ainda: o jogo abre direto no prólogo. O robô e o trailer, que não salvam, ficam de fora.
	return Partida.salvar and Partida.feitas.is_empty() and Partida.missao == "" and Rede.modo == "" and jogo.cidade is CidadeNova

func preparar() -> void:
	## Ainda atrás da abertura: já põe quem joga no lugar da primeira cena, para o chão estar montado.
	if jogo_novo():
		_ir_para(proxima())

func abrir() -> void:
	## A abertura saiu da frente.
	if jogo_novo():
		_comecar_sozinha(proxima())
	else:
		_apontar("A história segue no ponto marcado no mapa: %s.")

func _ir_para(id: String) -> void:
	var o: Vector3 = jogo.cidade.pontos[Partida.missoes[id].inicio]
	var p := jogo.jogador
	if p.carro:
		p.sair()
	jogo.cidade.pedacos.garantir(o, 60.0)
	p.global_position = o + Vector3(0, 0.2, 0)
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()

func _comecar_sozinha(id: String) -> void:
	_ir_para(id)
	Partida.procurado = 0.0
	Partida.comecar(id, jogo.jogador)

func _apontar(texto: String) -> void:
	## Traça no radar o caminho até a próxima da história.
	var id := proxima()
	if id == "" or Partida.em_rede or Partida.missao != "" or not jogo.cidade is CidadeNova:
		return
	jogo.tela.ponto = jogo.cidade.pontos[Partida.missoes[id].inicio]
	jogo.tela.falar(texto % Partida.missoes[id].titulo, 9.0)

func _seguir_a_historia(dt: float) -> void:
	if _puxa == "" or Partida.cena != "":
		return
	if Partida.missao != "" or Partida.em_rede or jogo.jogador.vida <= 0.0:
		_puxa = ""
		return
	_puxa_t -= dt
	if _puxa_t > 0.0:
		return
	var id := _puxa
	_puxa = ""
	var e: Dictionary = {}
	for k in Partida.historia.emenda:
		if Partida.historia.emenda[k] is Dictionary and Partida.historia.emenda[k].para == id:
			e = Partida.historia.emenda[k]
	if e.has("hora"):
		jogo.ceu.hora = float(e.hora)
	jogo.tela.cortar()
	_comecar_sozinha(id)

func _acabou(id: String, ok: bool) -> void:
	if Partida.capitulo_de(id) != "" and not Partida.em_rede and manda():
		var e: Dictionary = Partida.historia.emenda.get(id, {})
		if ok and e.has("para") and not e.para in Partida.feitas and Partida.falta_antes(e.para) == "":
			_puxa = e.para
			_puxa_t = RESPIRO
		else:  # cumpriu a última da fila, ou falhou e pode tentar de novo
			(func(): _apontar("A história segue no ponto marcado: %s." if ok else "Para tentar de novo, siga até o ponto marcado: %s.")).call_deferred()
	rajada = -1.0
	_dispensar()
	_sem_aula()
	if _era != "":
		jogo.trocar(_era)
		_era = ""

func _cena_acabou(id: String) -> void:
	var m := Partida.missao
	if m == "" or id != m + "_inicio":
		return
	var c := Partida.capitulo_de(m)
	if c != "":
		var cap: Dictionary = Partida.historia.capitulos[c]
		jogo.tela.grande("%s: %s\n%s" % [cap.numero, cap.titulo, Partida.missoes[m].titulo], 4.5)
	_ler_regra()

func _ler_regra() -> void:
	## Vinte e duas horas: o alto-falante lê a regra da noite.
	var n: String = Partida.missoes[Partida.missao].get("regra", "")
	if n == "" or Partida.regra == n:
		return
	Partida.regra = n
	var r: Dictionary = Partida.historia.regras[n]
	jogo.tela.grande("REGRA %d\n%s" % [int(r.numero), r.texto], 9.0)
	jogo.sons.tocar("sino", 0.5, 0.6)
	conversar("regra_" + n)

func _passo_novo() -> void:
	var p := Partida.passo_atual()
	if p.has("ao_entrar"):
		conversar(p.ao_entrar)
	if p.get("tipo", "") == "apanhar":
		_dar_aula(p)
	elif treinadora:
		_sem_aula()
	if Partida.missao != "" and Partida.passo > 0:  # quem entrou no meio não viu o começo
		var n: String = Partida.missoes[Partida.missao].get("regra", "")
		if n != "":
			Partida.regra = n
	if not p.get("rajada", false):
		rajada = -1.0

func _passo_feito(de: int) -> void:
	var p: Dictionary = Partida.missoes[Partida.missao].passos[de]
	if p.has("ao_cumprir"):
		conversar(p.ao_cumprir)
	if p.get("aplauso", false):
		Partida.sede = minf(0.9, Partida.sede + 0.12)
		aplaudir(4.0)

# ---------- conversas ----------

func conversar(id: String) -> void:
	## Põe uma conversa na fila. Cada fala sai com o nome de quem diz e a chave do áudio.
	if Partida._sem_cena or not Partida.historia.conversas.has(id):
		return
	var l: Array = Partida.historia.conversas[id]
	for i in l.size():
		_fila.append([l[i].quem, l[i].fala, "%s/%d" % [id, i], l[i].get("fala_id", "")])

static func dura(texto: String) -> float:
	return 1.6 + texto.length() / 16.0

func _falar(dt: float) -> void:
	_fala_t -= dt
	if _fala_t > 0.0 or _fila.is_empty():
		return
	var f: Array = _fila.pop_front()
	_fala_t = maxf(dura(f[1]), Falas.duracao(f[3], f[0]) + 0.4)  # a voz acaba antes de a próxima começar
	ditas.append(f[2])
	Partida.disse.emit(f[3], f[0])
	jogo.tela.falar("%s: %s" % [Partida.nome_de(f[0]), f[1]], _fala_t + 0.4)

# ---------- o que vale para todos ----------

func _houve(fato: String, dado: int) -> void:
	var r: Dictionary = Partida.historia.regras.get(Partida.regra, {})
	match fato:
		"morreu":
			rir()
		"cebola":
			if Partida.sede >= 0.0:
				Partida.sede = maxf(0.0, Partida.sede - CEBOLA_MATA)
			var f := fabrica()
			if f:
				f.comeram(dado)
		"beber":
			if Partida.sede >= 0.0:
				Partida.sede = minf(1.0, Partida.sede + 0.15)  # água agora é areia
			jogo.sons.tocar("areia", 0.5)
		"machucou":
			aplaudir(2.2)
		"mordida":
			var p := Partida.passo_atual()
			var conta := str(Partida.conta + 1)
			if p.get("no_meio", {}).has(conta):
				conversar(p.no_meio[conta])
	if r.is_empty():
		return
	if fato == r.gatilho:
		var ja := Partida.regra_t > 0.0
		Partida.regra_t = float(r.dura)
		if not ja:
			conversar(r.quebrou)
			jogo.sons.tocar("sino", 0.6, 0.45)
			_chamar(r)
	elif fato == r.brecha and Partida.regra_t > 0.0:
		Partida.regra_t = 0.0
		conversar(r.livrou)
		_dispensar()

func rir() -> void:
	risadas += 1
	jogo.sons.tocar("risada", 0.3, randf_range(0.94, 1.03))

func manda() -> bool:
	## Este computador faz a conta do que é de todos: joga sozinho ou hospeda.
	return not jogo.gente.espelho

func pacote() -> Array:
	return [Partida.sede, Partida.regra_t, rajada]

func receber(d: Array) -> void:
	Partida.sede = d[0]
	Partida.regra_t = d[1]
	if d[2] < 0.0 or rajada < 0.0 or absf(d[2] - rajada) > 0.4:
		if d[2] >= 0.0 and rajada < 0.0:
			_roncar()
		rajada = d[2]

func atualizar(dt: float) -> void:
	_falar(dt)
	_seguir_a_historia(dt)
	_da_banca(dt)
	_dos_67()
	_do_casal(dt)
	var m := Partida.missao
	if tela:
		tela.atualizar(dt)
	if m == "" or Partida.cena != "":
		return
	if Partida.missoes[m].get("segura_noite", false) and manda() and jogo.ceu.hora > 4.5 and jogo.ceu.hora < 12.0:
		jogo.ceu.hora = 4.5
	if Partida.missoes[m].has("regra") and Partida.regra == "":
		_ler_regra()
	_da_sede(dt)
	_da_regra(dt)
	_da_rajada(dt)
	if treinadora and treinadora.global_position.distance_to(jogo.jogador.global_position) < 40.0:
		treinadora.atualizar(dt)
	var j := jogo.jogador
	if fabrica() and Partida.regra != "" and j.vida < _vida - 3.0 and j.vida > 0.0:
		Partida.fato("machucou")
	_vida = j.vida
	_palmas = maxf(0.0, _palmas - dt)

func _da_sede(dt: float) -> void:
	if Partida.sede < 0.0:
		return
	var m: Dictionary = Partida.missoes[Partida.missao]
	if manda():
		var ate := float(m.get("sede_ate", 1.0))
		if Partida.sede < ate:
			Partida.sede = minf(ate, Partida.sede + float(Partida.passo_atual().get("sede", m.get("sede", 0.0))) * dt)
	if Partida.sede >= 1.0 and jogo.jogador.vida > 0.0:
		jogo.jogador.levar_dano(5.0 * dt)
		_vida = jogo.jogador.vida  # secar por dentro não é golpe: ninguém bate palma

# ---------- a regra da noite ----------

func _chamar(r: Dictionary) -> void:
	## Os inspetores vêm dos cantos da ronda mais longe de todo mundo.
	if not manda():
		return
	jogo.interiores.garantir(r.ronda)
	var l := jogo.interiores.ronda(r.ronda)
	var longe := func(p: Vector3) -> float:
		var d := INF
		for j in Partida.todos():
			d = minf(d, j.global_position.distance_to(p))
		return d
	var cantos := l.duplicate()
	cantos.sort_custom(func(a, b): return longe.call(a) > longe.call(b))
	for k in int(r.inspetores):
		var i := Inspetor.new()
		i.rota = l
		i._i = k % l.size()
		jogo.gente.add_child(i)
		i.global_position = cantos[k % cantos.size()] + Vector3(0, 0.15, 0)
		i.reset_physics_interpolation()
		i.acordar()
		jogo.gente.inspetores.append(i)
		da_regra.append(i)
	_confere = 0.0

func _da_regra(dt: float) -> void:
	if Partida.regra_t <= 0.0 or not manda():
		return
	Partida.regra_t -= dt
	if Partida.regra_t <= 0.0:
		_dispensar()
		return
	_confere -= dt
	if _confere <= 0.0:  # eles sabem onde está quem quebrou a regra
		_confere = 1.5
		var js := Partida.todos().filter(func(j): return j.vida > 0.0)
		for i in da_regra:
			if is_instance_valid(i) and not js.is_empty():
				js.sort_custom(func(a, b): return a.global_position.distance_squared_to(i.global_position) < b.global_position.distance_squared_to(i.global_position))
				i.ouvir(js[0].global_position)

func _dispensar() -> void:
	for i in da_regra:
		if is_instance_valid(i):
			Enfeite.onda(jogo, i.global_position, 1.5, Color(0.56, 0.57, 0.58), 0.4)
			jogo.gente.inspetores.erase(i)
			i.queue_free()
	da_regra.clear()

# ---------- a fábrica ----------

func fabrica() -> Node3D:
	## A fábrica montada, se é nela que a missão se passa.
	return jogo.interiores.lugares.get("fabrica") if Partida.missao != "" and Partida.missoes[Partida.missao].get("regra", "") == "9" else null

func aplaudir(t: float) -> void:
	var f := fabrica()
	if not f or not f.passos.is_empty() or f.calada():
		return
	if _palmas <= 0.0:
		jogo.sons.tocar("palmas", 0.5, randf_range(0.95, 1.05))
	_palmas = maxf(_palmas, t)
	f.palmas(t)

func _roncar() -> void:
	_levou = false
	jogo.sons.tocar("rajada", 0.6)

func _da_rajada(dt: float) -> void:
	if not Partida.passo_atual().get("rajada", false):
		return
	if rajada < 0.0:
		if manda():
			_espera -= dt
			if _espera <= 0.0 and Partida.todos().any(func(j): return jogo.interiores.lugar_em(j.global_position) == "fabrica"):
				rajada = 0.0
				_roncar()
		return
	rajada += dt
	var f := fabrica()
	if f and f.passos.is_empty():
		f.soprar(rajada)
		var j := jogo.jogador
		if rajada > AVISO and rajada < AVISO + SOPRO and j.vida > 0.0 and f.no_vento(j.global_position + Vector3(0, 0.9, 0)):
			if not _levou:
				_levou = true
				j.levar_dano(DANO_RAJADA)
				j._balancar(-f.global_basis.x * 4.0)
				f.arrancar(j)
				if manda():
					Partida.sede = minf(1.0, Partida.sede + 0.06)
	if rajada >= AVISO + SOPRO:
		rajada = -1.0
		_espera = ENTRE

# ---------- a aula da Raíssa ----------

func _dar_aula(p: Dictionary) -> void:
	_sem_aula()
	treinadora = Treinadora.new()
	treinadora.esquivas = int(p.esquivas)
	treinadora.golpes = int(p.golpes)
	treinadora.presa = jogo.jogador
	add_child(treinadora)
	treinadora.global_position = jogo.cidade.pontos[p.alvo]
	treinadora.esquivou.connect(func(n):
		jogo.sons.tocar("zunido", 0.4, 0.9)
		if n == 1:
			conversar("luta_esquivou")
		if treinadora.virada():
			conversar("luta_virada"))
	treinadora.acertou.connect(func(virada):
		jogo.sons.tocar("soco_forte" if virada else "soco", 0.5)
		if not virada and not "luta_apanhou/0" in ditas:
			conversar("luta_apanhou"))
	treinadora.acabou.connect(func(): Partida.aconteceu("apanhar", p.alvo))

func _sem_aula() -> void:
	if is_instance_valid(treinadora):
		treinadora.queue_free()
	treinadora = null

var _casal: Array = []        ## [nó, animador] dos dois que brigam lá embaixo

func _do_casal(dt: float) -> void:
	var quer := Partida.missao == "enzo_camarote" and Partida.passo < 2 and Partida.cena == ""
	if quer and _casal.is_empty():
		var o: Vector3 = jogo.cidade.pontos["camarote_vista"]
		for k in 2:
			var n := Node3D.new()
			add_child(n)
			var p := o + Vector3(8.5 + k * 1.5, 0, 0.5)
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 3, 0), p - Vector3(0, 20, 0), 1))
			n.global_position = h.position if h else p
			n.rotation.y = PI / 2 - PI * k
			var m := pessoa(["marido", "mulher"][k])
			n.add_child(m)
			_casal.append([n, Animador.new(m)])
	elif not quer and not _casal.is_empty():
		for c in _casal:
			c[0].queue_free()
		_casal.clear()
	for k in _casal.size():
		var vez := int(Time.get_ticks_msec() / 1700) % 2 == k
		_casal[k][1].acao = "aponta" if vez else "recuo"
		_casal[k][1].acao_k = 0.5
		_casal[k][1].atualizar(dt, 0.0)

# ---------- a banca do Seu Osvaldo ----------

func _montar_banca() -> void:
	var m: Transform3D = (jogo.cidade as CidadeNova).interiores.mercado.onde
	_banca = Node3D.new()
	add_child(_banca)
	_banca.transform = m * Transform3D(Basis.IDENTITY, Vector3(6.6, 0, 10.6))
	var mad := Enfeite.cor(Color(0.50, 0.34, 0.20), false)
	var pe := Enfeite.cor(Color(0.36, 0.24, 0.15), false)
	Enfeite.peca(_banca, Enfeite.caixa(Vector3(2.6, 0.08, 1.0)), mad, Vector3(0, 0.86, 0), Vector3(0.16, 0, 0))
	for x: float in [-1.2, 1.2]:
		for z: float in [-0.42, 0.42]:
			Enfeite.peca(_banca, Enfeite.caixa(Vector3(0.09, 0.84, 0.09)), pe, Vector3(x, 0.42, z))
		Enfeite.peca(_banca, Enfeite.caixa(Vector3(0.07, 2.3, 0.07)), pe, Vector3(x * 1.06, 1.15, -0.6))
		Enfeite.peca(_banca, Enfeite.caixa(Vector3(0.07, 2.0, 0.07)), pe, Vector3(x * 1.06, 1.0, 0.62))
	for k in 9:  # toldo listrado
		Enfeite.peca(_banca, Enfeite.caixa(Vector3(0.325, 0.035, 1.75)), Enfeite.cor([Color(0.86, 0.84, 0.78), Color(0.52, 0.26, 0.50)][k % 2], false), Vector3(-1.3 + k * 0.325, 2.2, 0.06), Vector3(0.22, 0, 0))
	var cebola := Enfeite.cor(Color(0.72, 0.42, 0.56), false)
	var clara := Enfeite.cor(Color(0.86, 0.70, 0.42), false)
	for c in 3:
		for k in 12:
			var q := Vector3(-0.98 + c * 0.84 + (k % 4) * 0.14, 1.0 - (k / 4) * 0.028, -0.18 + (k / 4) * 0.17)
			_monte.append(Enfeite.peca(_banca, Enfeite.bola(0.078), cebola if c != 1 else clara, q, Vector3.ZERO, Vector3(1, 0.92, 1)))
	for x: float in [-0.75, 0.55]:  # caixotes do lado do chão
		Enfeite.peca(_banca, Enfeite.caixa(Vector3(0.7, 0.36, 0.44)), mad, Vector3(x, 0.18, 0.62))
	var placa := Label3D.new()
	placa.name = "placa"
	placa.font = Estilo.forte
	placa.font_size = 64
	placa.pixel_size = 0.0034
	placa.modulate = Color(0.95, 0.90, 0.78)
	placa.outline_size = 14
	placa.outline_modulate = Color(0.20, 0.10, 0.18)
	placa.position = Vector3(0, 1.92, 0.98)
	placa.visibility_range_end = 60.0
	_banca.add_child(placa)
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = Vector3(2.7, 1.2, 1.3)
	f.position = Vector3(0, 0.6, 0.1)
	corpo.add_child(f)
	_banca.add_child(corpo)
	_osvaldo = pessoa("osvaldo")
	_osvaldo.position = Vector3(0, 0, -0.95)
	_banca.add_child(_osvaldo)
	_osvaldo_anim = Animador.new(_osvaldo)
	_osvaldo_anim.parado = "bracos"
	var papo := PontoLugar.new()
	papo.name = "papo"
	papo.position = Vector3(0, 0.9, 0.9)
	papo.alcance = 2.2
	papo.dica_ = func(_q): return "falar com o Seu Osvaldo" if osvaldo_aqui() else ""
	papo.faz = func(_q):
		_papo += 1
		_fila.clear()
		_fala_t = 0.0
		conversar("osvaldo_%d" % ((_papo - 1) % 4 + 1))
	_banca.add_child(papo)

func osvaldo_aqui() -> bool:
	## De dia, na banca. Depois do preço do capítulo, nunca mais.
	return _osvaldo != null and not Partida.sumiu("osvaldo") and jogo.ceu.hora > 5.5 and jogo.ceu.hora < 21.0

func _da_banca(dt: float) -> void:
	if not _banca:
		return
	var perto := jogo.jogador.global_position.distance_to(_banca.global_position)
	var em_cena: bool = Partida.cena != "" and Partida.cenas.get(Partida.cena, {}).get("atores", {}).values().any(func(a): return a.get("pessoa", "") == "osvaldo")
	_osvaldo.visible = osvaldo_aqui() and not em_cena
	var vendeu := Partida.cena == "cebola_osvaldo" or Partida.missao == "cebola"  # naquela tarde só sobrou uma
	if _monte[0].visible == vendeu:
		for i in _monte.size():
			_monte[i].visible = not vendeu or i == 17
	(_banca.get_node("placa") as Label3D).text = "VOLTO JÁ" if Partida.sumiu("osvaldo") else "CEBOLA DO SEU OSVALDO"
	if perto > 30.0 or not _osvaldo.visible:
		return
	var falando: bool = _fala_t > 0.0 and not ditas.is_empty() and str(ditas[-1]).begins_with("osvaldo")
	_osvaldo_anim.acao = "fala" if falando else ""
	_osvaldo_anim.atualizar(dt, 0.0)

func _montar_bebedouro() -> void:
	## O bebedouro da praça, de concreto, com a torneira que pinga.
	var o: Vector3 = jogo.cidade.pontos["sede_bebedouro"] + Vector3(0, 0, -1.1)
	var n := Node3D.new()
	add_child(n)
	n.position = o
	var pedra := Enfeite.cor(Color(0.62, 0.61, 0.57), false)
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.5, 0.95, 0.42)), pedra, Vector3(0, 0.47, 0))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.72, 0.12, 0.6)), pedra, Vector3(0, 0.98, 0.04))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.52, 0.03, 0.4)), Enfeite.cor(Color(0.30, 0.42, 0.46), false), Vector3(0, 1.035, 0.04))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.05, 0.2, 0.05)), Enfeite.cor(Color(0.72, 0.62, 0.30), false), Vector3(0, 1.13, -0.14))
	Enfeite.peca(n, Enfeite.caixa(Vector3(0.05, 0.05, 0.16)), Enfeite.cor(Color(0.72, 0.62, 0.30), false), Vector3(0, 1.22, -0.08))
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = Vector3(0.6, 1.0, 0.55)
	f.position.y = 0.5
	corpo.add_child(f)
	n.add_child(corpo)

# ---------- o corredor escrito ----------

func _dos_67() -> void:
	## Da hora em que a luz acende até o fim da missão, o corredor do colégio fica escrito do chão ao teto.
	var quer := Partida.cena == "primeira_noite_luz" or Partida.missao == "primeira_noite" and Partida.energia
	if quer == (_paredes != null) or not jogo.cidade is CidadeNova:
		return
	if not quer:
		_paredes.queue_free()
		_paredes = null
		return
	_paredes = Node3D.new()
	add_child(_paredes)
	var o := ObraLugar.new()
	o.luz = 0xFFFFF
	o.interior = true
	var r := RandomNumberGenerator.new()
	r.seed = 67
	var a: Vector3 = jogo.cidade.pontos["ronda_1"]
	var b: Vector3 = jogo.cidade.pontos["ronda_3"]
	var mundo := get_world_3d().direct_space_state
	for k in 24:
		for y: float in [0.45, 1.15, 1.85, 2.55]:
			for lado: float in [-1.0, 1.0]:
				var de := a.lerp(b, (k + r.randf()) / 24.0) + Vector3(0, y + r.randf_range(-0.2, 0.2), 0)
				var h := mundo.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + Vector3(0, 0, lado * 5.0), 1))
				if h and absf(h.normal.z) > 0.9:
					o.placa(["p_67", "p_67b", "p_67c"][r.randi() % 3], h.position + h.normal * 0.02, h.normal, r.randf_range(0.5, 1.1), Color(0.95, 0.16, 0.12))
	o.terminar(_paredes, 60.0)
