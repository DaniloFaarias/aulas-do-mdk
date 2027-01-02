class_name Interiores
extends Node3D
## Os lugares em que se entra na região grande: serviços, a casa da turma e os do terror.
## dados/interiores.json diz onde ficam e que buracos a parede tem; cada um tem o seu arquivo nesta pasta.
## O prédio por fora é do ladrilho. Por dentro, só existe perto de alguém: monta um passo por quadro
## quando um jogador chega a PERTO metros e some a LONGE.
## O resto do jogo usa lugar_em(), as âncoras em cidade.pontos, trancadas (grupo) e dormir().

const PERTO := 130.0
const LONGE := 210.0
const JA := 34.0             ## mais perto que isto, monta tudo de uma vez

static var dados := {}       ## nome -> o que está no json, mais w, d, piso e onde (Transform3D)

var jogo: Jogo
var lugares := {}            ## nome -> Lugar montado ou montando
var servicos := Servicos.new()
var jogo_da_cebola := JogoCebola.new()
var maquina := MaquinaTela.new()   ## as outras máquinas do fliperama
var _cortina := ColorRect.new()
var _na_cortina := Estilo.rotulo("", 26, Estilo.CLARO, true)
var _ocupada := false
var _tampas := {}            ## nome -> o que se vê pelos vidros antes de montar

static func ler() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://dados/interiores.json")).lugares

func _ready() -> void:
	servicos.inter = self
	jogo_da_cebola.inter = self
	maquina.inter = self
	add_child(servicos)
	add_child(jogo_da_cebola)
	add_child(maquina)
	var c := CanvasLayer.new()
	c.layer = 4
	add_child(c)
	_cortina.color = Color(0, 0, 0, 0)
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cortina.theme = Estilo.tema()
	_cortina.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.add_child(_cortina)
	_cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cortina.add_child(_na_cortina)
	_na_cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_na_cortina.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_na_cortina.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var cid := jogo.cidade as CidadeNova
	if not cid:
		return
	for nome in cid.interiores:
		var d: Dictionary = cid.interiores[nome]
		_por_tampa(nome, d)

func _por_tampa(nome: String, d: Dictionary) -> void:
	## De longe, vidro escuro no lugar do interior que não existe. Some quando ele chega.
	var o := Obra.new()
	for v in d.vaos:
		o.face("vidro" if v[4] in ["vidro", "porta"] else "tinta", Vector3(v[0] - v[1] / 2.0, v[2], d.d / 2 - 0.2), Vector3(v[1], 0, 0), Vector3(0, v[3] - v[2], 0), Color(0.10, 0.13, 0.15) if v[4] != "enrolar" else Color(0.50, 0.52, 0.53))
	var n := MeshInstance3D.new()
	n.mesh = o.malha()
	n.transform = d.onde
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 700.0
	add_child(n)
	_tampas[nome] = n

# ---------- perguntas ----------

func lugar_em(p: Vector3) -> String:
	## O lugar que contém o ponto; vazio se for a rua. Vale também para os do terror: inspetor da rua não entra.
	for nome in jogo.cidade.interiores if jogo.cidade is CidadeNova else {}:
		var d: Dictionary = jogo.cidade.interiores[nome]
		var q: Vector3 = d.onde.affine_inverse() * p
		if absf(q.x) < d.w / 2 and absf(q.z) < d.d / 2 and q.y > -1.0 and q.y < d.alto + 0.3 or q.y < -4.0 and q.y > float(d.get("fundo", 0.0)) and absf(q.x) < 30.0 and absf(q.z) < 30.0:
			return nome
	return ""

func dentro(p: Vector3) -> bool:
	return lugar_em(p) != ""

func ronda(nome: String) -> Array[Vector3]:
	## Por onde um inspetor passa: ronda("hospital") dá ronda_hospital_1, _2...
	var r: Array[Vector3] = []
	while jogo.cidade.pontos.has("ronda_%s_%d" % [nome, r.size() + 1]):
		r.append(jogo.cidade.pontos["ronda_%s_%d" % [nome, r.size() + 1]])
	return r

# ---------- montar e soltar ----------

func garantir(nome: String) -> Lugar:
	## O lugar inteiro, já.
	if not lugares.has(nome):
		_nascer(nome)
	var l: Lugar = lugares[nome]
	while not l.passos.is_empty():
		(l.passos.pop_front() as Callable).call()
	_pronto(nome)
	return l

func _nascer(nome: String) -> void:
	var d: Dictionary = jogo.cidade.interiores[nome]
	var l: Lugar = (load("res://scripts/mundo/interiores/%s.gd" % d.get("script", nome)) as GDScript).new()
	l.inter = self
	l.nome = nome
	l.dados = d
	l.transform = d.onde
	l.preparar()
	lugares[nome] = l
	add_child(l)
	l.montar()

func _pronto(nome: String) -> void:
	if _tampas[nome].visible:
		_tampas[nome].visible = false

func _physics_process(dt: float) -> void:
	if not jogo.cidade is CidadeNova or not jogo.transito:
		return
	var js := Partida.todos()  # com a turma: quem hospeda monta também em volta dos outros, para os inspetores terem chão
	var gente := []
	for nome in jogo.cidade.interiores:
		var perto := INF
		for p: Node3D in js:
			perto = minf(perto, p.global_position.distance_to(jogo.cidade.interiores[nome].onde.origin))
		if not lugares.has(nome):
			if perto < PERTO:
				_nascer(nome)
			continue
		var l: Lugar = lugares[nome]
		if perto > LONGE:
			l.queue_free()
			lugares.erase(nome)
			_tampas[nome].visible = true
			continue
		if not l.passos.is_empty():
			if perto < JA:
				garantir(nome)
			else:
				(l.passos.pop_front() as Callable).call()
				if l.passos.is_empty():
					_pronto(nome)
			continue
		if perto < 70.0:
			if gente.is_empty():
				gente = _gente()
			l.atualizar(dt, gente)

func _gente() -> Array:
	var r := get_tree().get_nodes_in_group("personagens").filter(func(p): return not p.carro)
	r.append_array(get_tree().get_nodes_in_group("carros"))
	for i: Inspetor in get_tree().get_nodes_in_group("inimigos"):
		if i.estado != Inspetor.Estado.DORMINDO and not i.efeitos.tem("banido"):
			r.append(i)
	return r

# ---------- o que os lugares pedem ----------

static func destrancar_perto(arvore: SceneTree, p: Vector3, raio: float, como: String) -> int:
	## Os poderes chamam: abre o que estiver trancado no raio. Devolve quantas portas abriu.
	var n := 0
	for x: PortaLugar in arvore.get_nodes_in_group("trancadas"):
		if x.global_position.distance_to(p) < raio and x.destrancar(como, p):
			n += 1
	return n

func escurecer(texto: String, faz: Callable) -> void:
	## Fecha a cortina, faz, e abre. Um pedido por vez.
	if _ocupada:
		return
	_ocupada = true
	_na_cortina.text = texto
	_na_cortina.visible = true
	var t := create_tween()
	t.tween_property(_cortina, "color:a", 1.0, 0.45)
	t.tween_interval(0.25)
	t.tween_callback(faz)
	t.tween_interval(0.9 if texto != "" else 0.15)
	t.tween_callback(func(): _na_cortina.visible = false)
	t.tween_property(_cortina, "color:a", 0.0, 0.5)
	t.tween_callback(func(): _ocupada = false)

func levar(quem: Node3D, para: Vector3, texto := "") -> void:
	## Escada para baixo da terra: a turma vai junto.
	escurecer(texto, func():
		var i := 0
		for p: Personagem in get_tree().get_nodes_in_group("personagens"):
			if p == quem or p.amigo_de == quem:
				p.global_position = para + Vector3(0.5 * (i % 2) * (1 if p != quem else 0), 0.15, 0.55 * i if p != quem else 0.0)
				p.velocity = Vector3.ZERO
				p.reset_physics_interpolation()
				i += 1)

func dormir(quem: Personagem) -> String:
	## Passa a noite na cama da turma e grava. Devolve por que não dá, ou vazio.
	if Partida.missao != "":
		return "Com missão pela metade ninguém prega o olho."
	if Partida.procurado > 0.0:
		return "Com a inspetoria atrás? Nem de olho aberto."
	escurecer("Sete da manhã. Alguém fez café.", func():
		jogo.ceu.hora = 7.0
		Rotina.passar(7.0)
		for p: Personagem in get_tree().get_nodes_in_group("personagens"):
			if p.vida > 0.0 and p.global_position.distance_to(quem.global_position) < 40.0:
				p.vida = 100.0
				p.folego = 100.0
		Partida.hora = 7.0
		Partida._guardar())
	return ""
