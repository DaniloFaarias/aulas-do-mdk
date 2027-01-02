class_name Cena
extends Node3D
## Diretor das cutscenes. As cenas estão em dados/cutscenes.json.
## Os atores são figurantes: os personagens de verdade ficam parados, escondidos e a salvo até o fim.
## Qualquer jogador pula a cena com o "pular" do Comando.

const PALCO := 11.0     ## a esta distância da âncora, carro e gente da rua somem durante a cena
const PISCA := 0.3      ## escurece no começo e no fim

var cidade: Cidade
var sons: Sons
var transito: Transito
var camera := Camera3D.new()
var atores := {}        ## nome -> {no, anim, vai, v, olha, faz, so}
var plano := -1
var preto := 0.0        ## 0 a 1; a Tela desenha
var _dados := {}
var _ancora := Vector3.ZERO
var _t := 0.0           ## tempo do plano
var _total := 0.0
var _saindo := -1.0
var _luz := OmniLight3D.new()
var _forca := 0.0
var _sumidos := {}
var _antes: Camera3D
var _mandou := 0        ## quantas do plano já entraram
var _quando := []       ## a que segundo cada uma do plano entra
var _dura := 0.0        ## segundos do plano que está passando
var chat: Array = []    ## mensagens de celular já mostradas nesta cena: {quem, texto, hora}; a HistoriaTela desenha

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.near = 0.08
	camera.far = 900.0
	add_child(camera)
	_luz.omni_range = 9.0
	_luz.light_color = Color(0.80, 0.95, 0.86)
	_luz.visible = false
	add_child(_luz)
	set_process(false)
	Partida.cena_comecou.connect(_comecar)

func nome(quem: String) -> String:
	if _dados.atores.get(quem, {}).has("nome"):
		return _dados.atores[quem].nome
	return Partida.nome_de(_papel(quem))

func no_celular() -> bool:
	## O plano é a tela do celular, sobre preto.
	return plano >= 0 and _dados.planos[plano].has("chat")

func nome_do_chat() -> String:
	return _dados.get("grupo", "MDK")

func dono_do_chat() -> String:
	return _dados.get("dono_do_chat", "danilo")

func _papel(quem: String) -> String:
	## Quem faz o papel "jogador" é quem puxou a missão, a não ser que ele já esteja na cena.
	if quem != "jogador":
		return quem
	var id: String = Partida.puxou.id if is_instance_valid(Partida.puxou) else "danilo"
	if not _dados.atores.has(id):
		return id
	for outro in Jogo.TURMA:
		if not _dados.atores.has(outro):
			return outro
	return id

func fala() -> String:
	if plano < 0 or _saindo >= 0.0:
		return ""
	var p: Dictionary = _dados.planos[plano]
	return "%s: %s" % [nome(p.quem), p.fala] if p.has("fala") else ""

func dura(p: Dictionary) -> float:
	## Segundos do plano: o dos dados, ou mais, se a voz precisar. Ninguém é cortado no meio da frase.
	if p.has("chat"):
		var l: Array = p.chat
		return maxf(float(p.tempo), entradas(p)[-1] + _voz_da_mensagem(l[-1]) + 0.5) if not l.is_empty() else float(p.tempo)
	return maxf(float(p.tempo), Falas.duracao(p.fala_id, _papel(p.quem)) + 0.5) if p.has("fala_id") else float(p.tempo)

static func entradas(p: Dictionary) -> Array:
	## A que segundo cada mensagem do plano entra: espalhadas no primeiro trecho, e nunca por cima da voz da anterior.
	var r := []
	var l: Array = p.chat
	for i in l.size():
		var t := float(p.tempo) * 0.75 * i / l.size()
		if i > 0:
			var voz := _voz_da_mensagem(l[i - 1])
			t = maxf(t, r[-1] + (voz + 0.25 if voz > 0.0 else 0.0))
		r.append(t)
	return r

static func _voz_da_mensagem(m: Dictionary) -> float:
	return Falas.duracao(m.fala_id, m.quem) if m.has("fala_id") else 0.0

func _comecar(id: String) -> void:
	_limpar()
	_dados = Partida.cenas[id]
	_ancora = cidade.pontos[_dados.ancora]
	cidade.pedacos.garantir(_ancora)
	_antes = get_viewport().get_camera_3d()
	_total = 0.0
	_saindo = -1.0
	preto = 1.0
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		p.em_cena = true
		p.visible = false
	for n in _dados.atores:
		_escalar(n, _dados.atores[n])
	_esconder()
	_abrir(0)
	camera.make_current()
	set_process(true)
	_process(0.0)

func _escalar(n: String, d: Dictionary) -> void:
	var no := Node3D.new()
	add_child(no)
	var a := {"no": no, "anim": null, "vai": null, "v": 0.0, "olha": d.get("olha"), "faz": "", "so": d.get("so", [])}
	if d.has("carro"):
		Carro.carregar()
		CarroMalha.montar(no, Carro.tipos[d.carro], Color(0.75, 0.16, 0.13))
	elif d.has("objeto"):  # coisa pequena, na altura de "alto"
		no.add_child(Historia.objeto(d.objeto))
	else:
		var m: Node3D
		if Partida.historia.pessoas.has(d.get("pessoa", n)):
			m = Historia.pessoa(d.get("pessoa", n), d.get("vazia", false))
		else:
			m = (load("res://assets/bonecos/%s.glb" % d.get("modelo", _papel(n))) as PackedScene).instantiate()
		m.rotation.y = PI
		if d.get("modelo", "") == "inspetor":
			m.scale = Vector3.ONE * 0.74
			SemRosto.por(m)
		if d.get("vazia", false):  # só a roupa
			Historia.esvaziar(m)
		no.add_child(m)
		a.anim = Animador.new(m)
		if d.get("modelo", "") == "inspetor":
			a.anim.parado = "zumbi"
	atores[n] = a
	a["alto"] = float(d.get("alto", 0.0))  # quem está suspenso
	no.position = _chao(d.em) + Vector3(0, a.alto, 0)

func _chao(xz: Array) -> Vector3:
	## Ponto do cenário embaixo de [x, z]: calçada, palanque ou piso do colégio.
	var p := _ancora + Vector3(xz[0], 0, xz[1])
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.2, 0), p - Vector3(0, 1, 0), 1))
	return h.position if h else p

func _ponto(q: Variant) -> Vector3:
	## Um lugar para mirar: [x, y, z] ou o rosto de um ator.
	if q is String:
		return atores[q].no.position + Vector3(0, 1.28, 0)
	return _ancora + Vector3(q[0], q[1], q[2])

func _abrir(i: int) -> void:
	plano = i
	_t = 0.0
	_mandou = 0
	var p: Dictionary = _dados.planos[i]
	_dura = dura(p)
	_quando = entradas(p) if p.has("chat") else []
	for n in atores:
		var a: Dictionary = atores[n]
		a.no.visible = a.so.is_empty() or a.so.any(func(k): return int(k) == i)
		a.faz = p.get("faz", {}).get(n, "")
		if p.get("em", {}).has(n):
			a.no.position = _chao(p.em[n]) + Vector3(0, a.alto, 0)
		if p.get("olha", {}).has(n):
			a.olha = p.olha[n]
		a.vai = null
		for modo in ["anda", "corre"]:
			if p.get(modo, {}).has(n):
				a.vai = p[modo][n]
				a.v = 1.5 if modo == "anda" else 4.6
		_virar(a, 1.0)
	sons.calar()
	if p.has("fala_id"):
		sons.dizer(p.fala_id, _papel(p.quem))
	_luz.visible = p.has("luz")
	if p.has("luz"):
		_luz.position = _ponto(p.luz)
		_forca = p.luz[3]
	if p.has("som"):
		sons.tocar(p.som, 0.5)
	if p.get("risada", false):
		sons.tocar("risada", 0.3)

func _virar(a: Dictionary, k: float) -> void:
	var d := Vector3.ZERO
	if a.vai != null:
		d = _ancora + Vector3(a.vai[0], 0, a.vai[1]) - a.no.position
	elif a.olha is String:
		d = atores[a.olha].no.position - a.no.position
	elif a.olha is Array:
		d = _ancora + Vector3(a.olha[0], 0, a.olha[1]) - a.no.position
	if Vector2(d.x, d.z).length() > 0.05:
		a.no.rotation.y = lerp_angle(a.no.rotation.y, atan2(-d.x, -d.z), k)

func _process(dt: float) -> void:
	_t += dt
	_total += dt
	for j: Personagem in Partida.jogadores:
		if j.comando.pular and _total > 0.4 and _saindo < 0.0:
			_saindo = 0.0
		j.comando.pular = false
	var p: Dictionary = _dados.planos[plano]
	if _t >= _dura and _saindo < 0.0:
		if plano + 1 < _dados.planos.size():
			_abrir(plano + 1)
			p = _dados.planos[plano]
		else:
			_saindo = 0.0
	if _saindo >= 0.0:
		_saindo += dt
		preto = clampf(_saindo / PISCA, 0.0, 1.0)
		if _saindo >= PISCA:
			_acabar()
			return
	else:
		preto = clampf(1.0 - _total / PISCA, 0.0, 1.0)
	if p.get("preto", false) or p.has("chat"):
		preto = 1.0
	if p.has("chat"):  # as mensagens entram uma a uma, no primeiro trecho do plano
		var l: Array = p.chat
		while _mandou < l.size() and _t >= _quando[_mandou]:
			chat.append(l[_mandou])
			if l[_mandou].has("fala_id") and _saindo < 0.0:
				sons.dizer(l[_mandou].fala_id, l[_mandou].quem)
			_mandou += 1
			sons.tocar("ponto", 0.16, 1.5)
	_esconder()
	for n in atores:
		_atuar(n, atores[n], p, dt)
	var k := clampf(_t / _dura, 0.0, 1.0)
	var de := _ponto(p.de)
	camera.global_position = de.lerp(_ponto(p.get("ate", p.de)), k)
	var mira := _ponto(p.mira)
	camera.look_at(mira.lerp(_ponto(p.mira_ate), k) if p.has("mira_ate") else mira)
	camera.fov = p.get("fov", 46.0)
	_luz.light_energy = _forca * (0.15 if fmod(_t, 1.7) < 0.12 or fmod(_t, 0.9) < 0.05 else 1.0)

func _atuar(n: String, a: Dictionary, p: Dictionary, dt: float) -> void:
	if not a.anim:
		return
	var v := 0.0
	if a.vai != null:
		var d: Vector3 = _ancora + Vector3(a.vai[0], 0, a.vai[1]) - a.no.position
		d.y = 0.0
		if d.length() > 0.08:
			v = a.v
			var q: Vector3 = a.no.position + d.normalized() * minf(d.length(), v * dt) - _ancora
			a.no.position = _chao([q.x, q.z])
	_virar(a, 1.0 - exp(-dt * 8.0))
	if a.faz == "murcha":  # a roupa vazia desaba no vento
		var k := clampf((_t - 0.9) / 1.1, 0.0, 1.0)
		a.no.scale = Vector3(1.0 + k * 0.35, maxf(0.07, 1.0 - k * k), 1.0 + k * 0.35)
		a.no.rotation.z = sin(_t * 14.0) * 0.05 * (1.0 - k)
		return
	var fala_agora: bool = p.get("quem", "") == n and not p.get("voz", false)
	a.anim.dancando = a.faz == "danca"
	if a.faz in ["bracos", "telefone"]:
		a.anim.parado = a.faz
	a.anim.acao = a.faz if a.faz in ["aponta", "recuo"] else ("fala" if fala_agora else "")
	a.anim.acao_k = clampf(_t / 0.8, 0.0, 0.5)
	a.anim.atualizar(dt, v, Animador.CAIDO if a.faz == "cai" and _t > 0.7 else Animador.DE_PE)

func _esconder() -> void:
	## Ninguém da rua atravessa o quadro. O carro do jogador para e some até a cena acabar.
	for g in ["carros", "pedestres", "inimigos"]:
		for o: Node3D in get_tree().get_nodes_in_group(g):
			var de_alguem := o is Carro and o.motorista != null and o.motorista is Personagem
			var some := de_alguem or Vector2(o.global_position.x - _ancora.x, o.global_position.z - _ancora.z).length() < PALCO
			if some and not _sumidos.has(o) and o.visible:
				_sumidos[o] = true
				o.visible = false
				if de_alguem:
					o.velocidade = 0.0
					o.lateral = 0.0
					o.tranco = 0.0
					o.set_physics_process(false)
			elif not some and _sumidos.has(o):
				_sumidos.erase(o)
				o.visible = true

func _acabar() -> void:
	sons.calar()
	for o in _sumidos:
		if is_instance_valid(o):
			o.visible = true
			o.set_physics_process(true)
	_sumidos.clear()
	_abrir_espaco()
	for p: Personagem in get_tree().get_nodes_in_group("personagens"):
		p.em_cena = false
		p.visible = true
		p.comando.pular = false
		p.comando.golpear = false
		p.comando.esquivar = false
		p.comando.usar = false
	if is_instance_valid(_antes):
		_antes.make_current()
	_limpar()
	set_process(false)
	Partida.fechar_cena()

func _abrir_espaco() -> void:
	## O trânsito não para durante a cena. Carro que acabou em cima de um jogador sai do mapa,
	## senão o empurrava longe na hora em que o controle volta.
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		if c.motorista or not c.passageiros.is_empty():
			continue
		for p: Personagem in Partida.jogadores:
			var l := c.to_local(p.global_position)
			if not p.carro and absf(l.x) < c.dados.W / 2 + 0.4 and absf(l.z) < c.dados.L / 2 + 0.4 and absf(l.y) < 2.5:
				transito.largar(c)
				c.collision_layer = 0
				c.queue_free()
				break

func _limpar() -> void:
	for n in atores:
		atores[n].no.queue_free()
	atores.clear()
	chat.clear()
	plano = -1
	_luz.visible = false
