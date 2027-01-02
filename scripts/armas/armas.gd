class_name Armas
extends Node3D
## Quem está com o quê na mão, e o que acontece quando usa. O pedido vem pelo Comando de cada
## Personagem; o que se tem mora em Partida.bolsas; os números estão em dados/armas.json.

signal usou(p: Personagem, id: String)
signal acertou(p: Personagem, em_que: Node3D)
signal guardou_no_portao(p: Personagem)
signal devolveu(p: Personagem)

const TUDO := 1 | 2 | 4 | 8 | 16
const PESO := 15.0          ## gravidade do que se arremessa
const PARA_ABRIR := 0.35    ## quanto do espalhamento sobra para quem mira

static var tabela := {}
static var ordem: Array = []
static var lojas := {}

var jogo: Jogo
var efeitos := ArmaEfeitos.new()
var loja: LojaArmas
var portao: ArmaPortao
var painel: PainelArmas
var _quem := {}             ## Personagem -> o que é só do momento: cadência, recarga, modelo na mão

static func carregar() -> void:
	if tabela.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/armas.json"))
		tabela = d.armas
		ordem = d.ordem
		lojas = d.lojas

func _ready() -> void:
	carregar()
	arrumar()
	add_child(efeitos)
	portao = ArmaPortao.new()
	portao.armas = self
	add_child(portao)
	loja = LojaArmas.new()
	loja.armas = self
	add_child(loja)
	loja.instalar(jogo.cidade, lojas["nova" if jogo.cidade is CidadeNova else "grade"])
	painel = PainelArmas.new()
	painel.armas = self
	add_child(painel)

# ---------- o que cada um tem ----------

static func lista(b: Dictionary) -> Array:
	## As armas da bolsa, sempre na mesma ordem.
	carregar()
	return ordem.filter(func(id): return b.itens.has(id))

static func tem_municao(d: Dictionary) -> bool:
	return d.municao != ""

static func na_roda(b: Dictionary, dir: Vector2) -> String:
	## A fatia para onde se aponta. Em cima fica a mão vazia, e as armas seguem no sentido do relógio.
	var l := ["mao"] + lista(b)
	return l[posmod(roundi((dir.angle() + PI / 2) / TAU * l.size()), l.size())]

func dar(p: Personagem, id: String) -> void:
	## Uma arma nova vem carregada; quem já tem só ganha munição.
	var d: Dictionary = tabela[id]
	var b := Partida.bolsa(p)
	if not b.itens.has(id):
		b.itens[id] = {"pente": int(d.pente), "reserva": 0}
		_por(b.itens[id], d, int(d.vem) - int(d.pente))
	else:
		_por(b.itens[id], d, int(d.vem))

func _por(i: Dictionary, d: Dictionary, quanto: int) -> void:
	i.reserva = clampi(int(i.reserva) + quanto, 0, int(d.reserva))

func comprar(p: Personagem, id: String) -> String:
	## Devolve o que deu errado, ou vazio se levou.
	var d: Dictionary = tabela[id]
	if tem(p, id):
		return "Essa você já tem. Quer é munição."
	if Partida.dinheiro < int(d.preco):
		return "Faltam %s. Fiado só amanhã." % Estilo.dinheiro(int(d.preco) - Partida.dinheiro)
	Partida.dinheiro -= int(d.preco)
	dar(p, id)
	Partida._guardar()
	jogo.sons.tocar("compra", 0.5)
	return ""

func comprar_municao(p: Personagem, id: String) -> String:
	var d: Dictionary = tabela[id]
	if not tem(p, id):
		return "Munição sem arma é enfeite."
	var i: Dictionary = Partida.bolsa(p).itens[id]
	if not tem_municao(d):
		return "Isso aí não gasta."
	if int(i.reserva) >= int(d.reserva):
		return "Não cabe mais no bolso."
	if Partida.dinheiro < int(d.preco_pacote):
		return "Faltam %s. Fiado só amanhã." % Estilo.dinheiro(int(d.preco_pacote) - Partida.dinheiro)
	Partida.dinheiro -= int(d.preco_pacote)
	_por(i, d, int(d.pacote))
	Partida._guardar()
	jogo.sons.tocar("compra", 0.4, 1.2)
	return ""

func arrumar() -> void:
	## O arquivo pode ser de outra versão do jogo: some com arma que não existe e acerta o que passou do limite.
	for p in Partida.jogadores:
		var b := Partida.bolsa(p)
		for l: Dictionary in [b.itens, b.guardadas]:
			for id in l.keys():
				if tabela.has(id):
					l[id].pente = clampi(l[id].pente, 0, int(tabela[id].pente))
					l[id].reserva = clampi(l[id].reserva, 0, int(tabela[id].reserva))
				else:
					l.erase(id)

func tem(p: Personagem, id: String) -> bool:
	return Partida.bolsa(p).itens.has(id)

func escolher(p: Personagem, id: String) -> void:
	## Vazio guarda o que estiver na mão.
	var b := Partida.bolsa(p)
	if id != "" and not b.itens.has(id) or id == b.mao:
		return
	var e := _estado(p)
	if b.mao != "":
		e.ultima = b.mao
	b.mao = id
	e.recarga = 0.0
	e.espera = maxf(e.espera, 0.25)
	e.mostra = 1.6
	if id != "":
		_som(p, "vazio", 0.25, 0.8)

func pode(p: Personagem) -> bool:
	## Dá para ter arma na mão agora? No carro, na cena, caído ou mandando no inspetor, não.
	return Partida.cena == "" and not p.em_cena and p.vida > 0.0 and not p.carro and not p.controla and not is_instance_valid(p.levado_por) and not ["voando", "na_roda", "controlando", "dancando"].any(p.efeitos.tem)

func _estado(p: Personagem) -> Dictionary:
	if not _quem.has(p):
		_quem[p] = {"id": p.id, "visual": null, "na_mao": "", "no": null, "espera": 0.0, "recarga": 0.0, "abre": 0.0, "soma": 0.0, "gatilho": false, "quer": 0.0, "aponta": 0.0, "ultima": "", "mostra": 0.0, "acerto": 0.0, "avisou": 0.0, "bomba": 0.0, "chiando": false}
	return _quem[p]

func espalha(p: Personagem) -> float:
	## Metade da abertura do tiro, em graus. É o que a mira mostra.
	return _estado(p).abre + _estado(p).soma

# ---------- todo passo de física ----------

func atualizar(dt: float) -> void:
	for p in _quem.keys():
		if not is_instance_valid(p):
			_quem.erase(p)
	for p in Partida.bolsas.keys():
		if not is_instance_valid(p):
			Partida.bolsas.erase(p)
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		if p in Partida.jogadores or Partida.bolsas.has(p):
			_cuidar(p, dt)
	portao.atualizar(dt)
	efeitos.atualizar(dt)

func _cuidar(p: Personagem, dt: float) -> void:
	var b := Partida.bolsa(p)
	var e := _estado(p)
	var c := p.comando
	portao.conferir(p, b)
	if p.vida <= 0.0 or e.id != p.id:  # caiu ou virou outro da turma: guarda
		e.id = p.id
		b.mao = ""
	var livre := pode(p)
	if livre and c.arma != 0:
		var l := [""] + lista(b)
		escolher(p, l[posmod(l.find(b.mao) + signi(c.arma), l.size())])
	elif livre and c.sacar != "":
		var l := lista(b)
		escolher(p, {"mao": "", "ultima": e.ultima if e.ultima in l else ("" if l.is_empty() else l[0])}.get(c.sacar, c.sacar))
	c.arma = 0
	c.sacar = ""
	var id: String = b.mao if livre else ""
	if id != "" and p.mochila and p.mochila.ligada and tabela[id].pose != "curta":
		id = ""  # voando, só arma de uma mão
	_vestir(p, e, id)
	e.espera = maxf(0.0, e.espera - dt)
	e.mostra = maxf(0.0, e.mostra - dt)
	e.acerto = maxf(0.0, e.acerto - dt)
	e.avisou = maxf(0.0, e.avisou - dt)
	e.aponta = maxf(0.0, e.aponta - dt)
	e.quer = maxf(0.0, e.quer - dt)
	if e.bomba > 0.0:
		e.bomba -= dt
		if e.bomba <= 0.0:
			_som(p, "bomba_escopeta", 0.4)
	e.soma = move_toward(e.soma, 0.0, dt * (4.0 + e.soma * 3.0))
	if id == "":
		p.mirando = false
		e.gatilho = c.atirar
		e.recarga = 0.0
		c.recarregar = false
		_jato(p, e, {}, dt)
		return
	var d: Dictionary = tabela[id]
	var i: Dictionary = b.itens[id]
	var solto: bool = p.acao in ["", "arremessa"]
	p.mirando = d.uso != "pancada" and (c.mirar or e.aponta > 0.0) and solto
	var anda := Vector2(p.velocity.x, p.velocity.z).length()
	e.abre = lerpf(e.abre, d.abre * (PARA_ABRIR if c.mirar and p.mirando else 1.0) * (1.0 + anda * 0.12) * (0.8 if c.agachar else 1.0), 1.0 - exp(-dt * 12.0))
	_pose(p, e, d, dt)
	if c.atirar and not e.gatilho:
		e.quer = 0.18  # clique um pouco antes da hora também vale
	e.gatilho = c.atirar
	_recarregar(p, e, d, i, dt)
	c.recarregar = false
	var aperta: bool = c.atirar if d.auto else e.quer > 0.0
	if d.uso == "jato":
		_jato(p, e, d if aperta and solto and int(i.reserva) > 0 else {}, dt)
	if aperta and e.espera <= 0.0 and e.recarga <= 0.0 and p.acao == "":
		_usar(p, e, id, d, i)
	if d.tipo == "fogo":
		_na_vista(p, dt)

func _pose(p: Personagem, e: Dictionary, d: Dictionary, dt: float) -> void:
	var a := p._anim
	var para := alvo(p) - _ombro(p)
	a.arma = d.pose
	a.mira = move_toward(a.mira, 1.0 if p.mirando else 0.0, dt * 8.0)
	a.sobe = lerpf(a.sobe, clampf(atan2(para.y, Vector2(para.x, para.z).length()), -0.9, 0.9) if p.mirando else 0.0, 1.0 - exp(-dt * 16.0))
	a.recarga = 1.0 - e.recarga / d.recarga if e.recarga > 0.0 else 0.0
	if e.no:
		e.no.aponta = p.mirando and p.acao == "" and e.recarga <= 0.0
		e.no.para = para

func _vestir(p: Personagem, e: Dictionary, id: String) -> void:
	## A arma pendurada na junta da mão. Trocou de boneco ou de arma: troca a peça.
	if e.na_mao == id and (id == "" or (e.visual == p._visual and is_instance_valid(e.no))):
		return
	if is_instance_valid(e.no):
		e.no.queue_free()
	e.no = null
	e.na_mao = id
	e.visual = p._visual
	p._anim.arma = ""
	p._anim.mira = 0.0
	p._anim.recarga = 0.0
	if id != "":
		e.no = ArmaNaMao.new()
		e.no.vestir(id, tabela[id].pose)
		p._visual.find_child("antebraco_R", true, false).add_child(e.no)
		e.no.reset_physics_interpolation()

func _recarregar(p: Personagem, e: Dictionary, d: Dictionary, i: Dictionary, dt: float) -> void:
	if e.recarga > 0.0:
		e.recarga -= dt
		if e.recarga <= 0.0:
			var vai := mini(int(d.pente) - int(i.pente), int(i.reserva))
			i.pente += vai
			i.reserva -= vai
		return
	var pede: bool = p.comando.recarregar or (int(i.pente) == 0 and e.quer > 0.0)
	if pede and int(d.pente) > 0 and int(i.pente) < int(d.pente) and int(i.reserva) > 0 and p.acao == "":
		e.recarga = d.recarga
		e.quer = 0.0
		_som(p, "recarrega", 0.45, 1.0 / maxf(d.recarga * 0.8, 0.5))

# ---------- usar ----------

func _ombro(p: Personagem) -> Vector3:
	return p.global_position + Vector3(0, 0.95 if p.comando.agachar else 1.25, 0) + Vector3(0.2, 0, 0).rotated(Vector3.UP, p.comando.olhar)

func alvo(p: Personagem) -> Vector3:
	## Para onde ele aponta: o que o Comando disser, se estiver na frente; senão, reto para onde olha.
	var o := _ombro(p)
	var frente := Vector3.FORWARD.rotated(Vector3.UP, p.comando.olhar)
	if p.comando.alvo != Vector3.INF and (p.comando.alvo - o).dot(frente) > 0.5:
		return p.comando.alvo
	return o + frente * 40.0

static func amigos(p: Personagem) -> Array[RID]:
	## Quem o tiro dele atravessa: ele mesmo e a turma que anda junto.
	var r: Array[RID] = [p.get_rid()]
	for a: Personagem in p.get_tree().get_nodes_in_group("personagens"):
		if a != p and (a.amigo_de == p or p.amigo_de == a or (p.amigo_de and a.amigo_de == p.amigo_de)):
			r.append(a.get_rid())
	return r

static func raio(no: Node3D, de: Vector3, ate: Vector3, fora: Array[RID]) -> Dictionary:
	## O primeiro obstáculo do caminho: {em, normal, quem}. quem é nulo se não bateu em nada.
	## Pedestre não tem corpo de física, então a conta dele é feita aqui.
	var r := {"em": ate, "normal": (de - ate).normalized(), "quem": null}
	var q := PhysicsRayQueryParameters3D.create(de, ate, TUDO, fora)
	for tenta in 4:
		var h := no.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			break
		if h.collider is Inspetor and not h.collider.visible:  # dormindo: não está ali
			q.exclude = q.exclude + [h.rid]
			continue
		r = {"em": h.position, "normal": h.normal, "quem": h.collider}
		break
	var dir: Vector3 = r.em - de
	var plano := Vector2(dir.x, dir.z)
	for g: Node3D in no.get_tree().get_nodes_in_group("pedestres"):
		var o := Vector2(g.global_position.x - de.x, g.global_position.z - de.z)
		var k := clampf(o.dot(plano) / maxf(plano.length_squared(), 0.0001), 0.0, 1.0)
		var y := de.y + dir.y * k - g.global_position.y
		if (plano * k).distance_to(o) < 0.36 and y > 0.0 and y < 1.85:
			r = {"em": de + dir * k, "normal": -dir.normalized(), "quem": g}
			dir = r.em - de
			plano = Vector2(dir.x, dir.z)
	return r

static func arco(de: Vector3, ate: Vector3, forca: float) -> Vector3:
	## Velocidade para cair em cima do alvo, pelo caminho mais baixo. Longe demais, vai até onde der.
	var d := ate - de
	var plano := Vector3(d.x, 0, d.z)
	var l := maxf(plano.length(), 0.05)
	var v2 := forca * forca
	var disc := v2 * v2 - PESO * (PESO * l * l + 2.0 * d.y * v2)
	var a := PI / 4 if disc < 0.0 else atan((v2 - sqrt(disc)) / (PESO * l))
	return plano / l * cos(a) * forca + Vector3(0, sin(a) * forca, 0)

func _desviar(dir: Vector3, graus: float) -> Vector3:
	var a := randf() * TAU
	var lado := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	return dir.rotated(lado.rotated(dir, a), deg_to_rad(graus) * sqrt(randf()))

func _usar(p: Personagem, e: Dictionary, id: String, d: Dictionary, i: Dictionary) -> void:
	e.quer = 0.0
	var conta := "pente" if int(d.pente) > 0 else "reserva"
	if tem_municao(d) and int(i[conta]) <= 0:
		e.espera = 0.35
		_som(p, "vazio", 0.4)
		if e.avisou <= 0.0:
			e.avisou = 6.0
			_avisar(p, "Acabou: %s. Na loja de armas tem mais." % d.municao.trim_prefix("% de "))
		return
	if tem_municao(d):
		i[conta] -= 1
	e.espera = d.cadencia
	e.aponta = 0.45
	if d.uso != "pancada":
		p.rotation.y = p.comando.olhar
	match d.uso:
		"tiro": _tiro(p, d)
		"arremesso": _arremesso(p, id, d)
		"pancada": _pancada(p, d)
		"jato": _soprar(p, d)
	e.soma = minf(e.soma + d.soma, d.abre * 2.0)
	if d.recuo > 0.0 and p == jogo.local.alvo:
		jogo.local.tranco(d.recuo * (0.6 if p.comando.agachar else 1.0))
	usou.emit(p, id)

func ponta(p: Personagem) -> Vector3:
	## A boca do cano, ou a mão de quem não tem cano.
	var e := _estado(p)
	var b: Array = tabela.get(e.na_mao, {}).get("boca", [0.0, 0.0])
	return e.no.global_transform * Vector3(b[0], b[1], 0) if is_instance_valid(e.no) else _ombro(p)

func _tiro(p: Personagem, d: Dictionary) -> void:
	var de := _ombro(p)
	var dir := (alvo(p) - de).normalized()
	var boca: Vector3 = de + dir * (d.boca[0] + 0.45)
	var fora := amigos(p)
	if p in Partida.jogadores:  # de três estrelas para cima, só acertando alguém
		Partida.aprontou(1.0 if Partida.procurado <= 0.0 else (d.estrela if Partida.procurado < 3.0 else 0.0))
	var abre := espalha(p)
	for k in int(d.chumbos):
		var vai := _desviar(dir, abre)
		var h := raio(self, de, de + vai * float(d.alcance), fora)
		efeitos.risco(boca, h.em)
		if h.quem:
			atingir(p, h, vai, d)
	efeitos.clarao(boca, dir, 1.0 if d.pose == "curta" else 1.5)
	efeitos.capsula(boca - dir * (d.boca[0] * 0.75), dir.cross(Vector3.UP), Color(0.75, 0.12, 0.08) if d.chumbos > 1 else Color(0.85, 0.62, 0.22), p.global_position.y)
	_som(p, d.som, 0.75, randf_range(0.94, 1.06))
	if d.chumbos > 1:
		p.velocity -= dir * Vector3(1, 0, 1) * 2.5
		_estado(p).bomba = 0.35
	barulho(p.global_position, d.barulho, p)

func atingir(p: Personagem, h: Dictionary, dir: Vector3, d: Dictionary) -> void:
	## Um chumbo, uma pedra ou uma tacada chegou em alguma coisa. Ninguém se machuca feio: cai, levanta e corre.
	var o: Node3D = h.quem
	var plano := Vector3(dir.x, 0, dir.z).normalized()
	if o is Inspetor:
		o.atingir(plano, int(d.dano), d.get("empurra", 2.0 + d.dano), p)
		efeitos.poeira(h.em, -dir, Color(0.75, 0.72, 0.65), 0.6)
	elif o is Personagem:
		if not o.intocavel():
			o.levar_dano(d.vida)
			o._balancar(plano * d.get("empurra", 2.5))
	elif o is Carro:
		_na_lataria(o, h.em, dir, d)
	elif o.has_method("levar_golpe"):
		o.levar_golpe(plano, true, p)
	elif o.get_parent() is Gente:
		o.get_parent().levar_golpe(o, plano, p)
	else:
		efeitos.poeira(h.em, h.normal, Color(0.62, 0.58, 0.52))
		if d.tipo == "fogo":
			efeitos.marca(h.em, h.normal)
			if randf() < 0.15:
				_som_em(h.em, "ricochete", 0.3, randf_range(0.8, 1.2))
		return
	_estado(p).acerto = 0.25
	acertou.emit(p, o)

func _na_lataria(c: Carro, onde: Vector3, dir: Vector3, d: Dictionary) -> void:
	## Tranco, faísca e lataria amassada; juntando muito, o motor fuma. No pneu, ele murcha.
	var forca: float = d.get("lataria", 0.8 if d.uso == "pancada" else 0.0)
	efeitos.faisca(onde, -dir)
	if forca <= 0.0:
		return
	c.empurrar(Vector3(dir.x, 0, dir.z) * forca * 400.0 / (float(c.dados.peso) * Carro.QUILOS), onde)
	c._estragar(dir * forca * 1.5, onde)
	_som_em(onde, "batida", 0.25, 1.8)
	if d.uso == "tiro":
		for k in c._rodas.size():
			if c._rodas[k].global_position.distance_to(onde) < c.dados.roda + 0.12:
				furar(c, k)

func furar(c: Carro, k: int) -> void:
	## Pneu murcho: o carro continua andando, mais lento e escorregando.
	var furados: Array = c.get_meta("furados", [])
	if k in furados:
		return
	furados.append(k)
	c.set_meta("furados", furados)
	c.dados = c.dados.duplicate()  # os números são de todos do mesmo modelo; estes passam a ser só dele
	c.dados.vmax *= 0.78
	c.dados.aderencia *= 0.88
	c._rodas[k].scale = Vector3(1.12, 0.84, 0.84)
	_som_em(c._rodas[k].global_position, "sumir", 0.3, 1.7)
	efeitos.poeira(c._rodas[k].global_position, Vector3.UP, Color(0.8, 0.8, 0.8))

func _arremesso(p: Personagem, id: String, d: Dictionary) -> void:
	var de := sai_da_mao(p)
	var v := arco(de, alvo(p), d.forca)
	p._comecar("arremessa", 0.32 if d.pose == "joga" else 0.15)
	var j := ArmaProjetil.new()
	j.armas = self
	j.dono = p
	j.id = id
	j.dados = d
	j.velocidade = _desviar(v.normalized(), espalha(p)) * v.length()
	add_child(j)
	j.global_position = de
	j.reset_physics_interpolation()
	_som(p, d.som, 0.5, randf_range(0.9, 1.1))
	if d.estrela > 0.0 and p in Partida.jogadores and not jogo.gente.perto(p.global_position, 20.0).is_empty():
		Partida.aprontou(d.estrela)

func sai_da_mao(p: Personagem) -> Vector3:
	return _ombro(p) + Vector3(0.05, 0.3, -0.35).rotated(Vector3.UP, p.comando.olhar)

func _pancada(p: Personagem, d: Dictionary) -> void:
	## O braço leva um tempo para chegar, como no soco.
	var a := p._alvo_do_soco(3.0, 0.0)
	if a:
		var v := a.global_position - p.global_position
		p.rotation.y = atan2(-v.x, -v.z)
	p._comecar("tacada", 0.5)
	_som(p, d.som, 0.5, 0.8)
	await get_tree().create_timer(0.16, false).timeout
	if not is_instance_valid(p) or p.acao != "tacada":
		return
	var frente := -p.global_basis.z
	var pegou := false
	for g in ["inimigos", "pedestres", "personagens", "carros"]:
		for o: Node3D in get_tree().get_nodes_in_group(g):
			if o == p or not o.visible or (o is Personagem and (o.carro or o.vida <= 0.0 or o.get_rid() in amigos(p))):
				continue
			var em := o.global_position + Vector3(0, 0.9, 0)
			if o is Carro:  # vale a lataria mais perto, e não o meio dele
				var l: Vector3 = o.to_local(p.global_position + frente * 0.6)
				em = o.to_global(Vector3(clampf(l.x, -o.dados.W / 2, o.dados.W / 2), 0.7, clampf(l.z, -o.dados.L / 2, o.dados.L / 2)))
			var v := em - p.global_position
			if absf(v.y) > 1.9:
				continue
			v.y = 0.0
			if v.length() < float(d.alcance) and (v.length() < 0.5 or v.normalized().dot(frente) > 0.2):
				var dir := frente if v.length() < 0.1 else v.normalized()
				pegou = true
				atingir(p, {"em": em, "normal": -dir, "quem": o}, dir, d)
	if not pegou:
		var h := raio(self, _ombro(p), _ombro(p) + frente * float(d.alcance), amigos(p))
		if h.quem:
			pegou = true
			efeitos.poeira(h.em, h.normal, Color(0.62, 0.58, 0.52))
	if pegou:
		_som(p, "tacada", 0.6, randf_range(0.9, 1.1))
		barulho(p.global_position, d.barulho, p)

func _soprar(p: Personagem, d: Dictionary) -> void:
	## O pó do extintor: quem está na frente não vê mais nada.
	var o := _ombro(p)
	var dir := (alvo(p) - o).normalized()
	for g in ["inimigos", "pedestres", "personagens"]:
		for a: Node3D in get_tree().get_nodes_in_group(g):
			var v := a.global_position + Vector3(0, 1.1, 0) - o
			if a == p or v.length() > float(d.alcance) or v.normalized().dot(dir) < 0.86:
				continue
			if raio(self, o, o + v * 0.9, amigos(p)).quem is StaticBody3D:
				continue  # atrás da parede não pega
			if a is Inspetor:
				if not a.efeitos.tem("cego"):
					acertou.emit(p, a)
				a.enfeiticar("cego", d.dura, p)
			elif a is Personagem:
				if not a.get_rid() in amigos(p):
					a.folego = maxf(0.0, a.folego - 6.0)
			else:
				assustar(a.global_position, 0.5, 4.0)
	barulho(p.global_position, d.barulho, p)

func _jato(p: Personagem, e: Dictionary, d: Dictionary, _dt: float) -> void:
	## A nuvem branca e o chiado enquanto o gatilho está apertado.
	var ligado := not d.is_empty()
	if ligado:
		e.aponta = 0.3
	efeitos.jato(p, ligado, ponta(p) if ligado else Vector3.ZERO, (alvo(p) - _ombro(p)).normalized())
	if ligado and not e.chiando:
		_som(p, "jato", 0.35)
	elif not ligado and e.chiando:
		jogo.sons.volume("jato", 0.0)
	e.chiando = ligado

# ---------- quem ouve e quem vê ----------

func barulho(o: Vector3, longe: float, _quem_fez: Personagem = null) -> void:
	## Pedestre corre do barulho; inspetor vem ver o que é.
	if longe > 20.0:
		assustar(o, longe * 0.6)
	for i in jogo.poderes.inimigos(o, longe):
		i.ouvir(o)

func assustar(o: Vector3, longe: float, dura := 7.0) -> void:
	jogo.gente.assustar(o, longe, dura)
	for a in jogo.cidade.colegio.alunos:
		if a.global_position.distance_to(o) < longe:
			a._medo = maxf(a._medo, dura)

func _na_vista(p: Personagem, dt: float) -> void:
	## Arma de fogo na mão perto de viatura chama atenção mesmo sem atirar.
	if not p in Partida.jogadores or Partida.procurado >= 2.0 or p.efeitos.tem("invisivel") or jogo.transito.cegas > 0.0:
		return
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		if c.tipo == "viatura" and c.global_position.distance_to(p.global_position) < 22.0:
			var antes := ceili(Partida.procurado)
			Partida.aprontou(0.4 * dt)
			if ceili(Partida.procurado) > antes:
				_avisar(p, "A inspetoria viu o que você tem na mão. Z guarda.")
			return

func _avisar(p: Personagem, t: String) -> void:
	if p == jogo.jogador:
		jogo.tela.falar(t, 4.5)

func _som(p: Personagem, nome: String, v: float, tom := 1.0) -> void:
	_som_em(p.global_position, nome, v, tom)

func _som_em(o: Vector3, nome: String, v: float, tom := 1.0) -> void:
	## Longe se ouve baixo.
	var perto := INF
	for j: Node3D in Partida.jogadores:
		perto = minf(perto, j.global_position.distance_to(o))
	var k := 1.0 - smoothstep(6.0, 70.0, perto)
	if k > 0.03:
		jogo.sons.tocar(nome, v * k, tom)
