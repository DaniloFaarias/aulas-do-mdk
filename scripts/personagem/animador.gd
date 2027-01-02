class_name Animador
extends RefCounted
## Anima os bonecos com as poses de assets/animacoes/turma.json (Quaternius, CC0),
## convertidas por ferramentas/assar_animacoes.gd. Os modelos são só juntas:
## corpo, cabeca, braco/antebraco e perna/canela (_L e _R).
## Quem está perto se mexe suave; quem está longe faz 12 poses por segundo, para pesar menos.

enum { DE_PE, SENTADO, NA_MOTO, CAIDO, NADANDO, NO_LEME }

const POSES := 12.0
const QUADRIL := 0.53    ## altura do quadril para a qual as poses foram convertidas
const SOLTO := 0.10      ## braço um pouco aberto, porque o tronco dos bonecos é largo
const BRACADA := 2.6     ## metros por ciclo de nado
const PASSO := {"anda": 1.35, "anda_formal": 1.35, "corre": 2.35, "dispara": 2.9, "agacha_anda": 1.0, "zumbi_anda": 1.3}  ## metros por ciclo

const BATIDA := 0.4      ## segundos por batida da música do Negueba (150 por minuto)
const CONTA := [0.0, 2.0, 4.0, 5.0, 6.0]  ## em que batida, de cada oito, o pé troca de lado: um, dois, um-dois-três

static var _clipes := {}
static var _ordem: Array = []

var tempo := randf() * 10.0
var fase := randf()          ## 0 a 1 dentro do passo
var perseguindo := false
var dancando := false
var passinho := false        ## a dança do Negueba, no compasso da música dele; conta em danca_t
var danca_t := 0.0
var suave := true:           ## perto do jogador; de longe também não faz sombra, que ali ninguém vê
	set(v):
		if v != suave:
			suave = v
			for m: MeshInstance3D in _pecas:
				if is_instance_valid(m):
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if v else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var _pecas: Array[Node] = []
var parado := "parado"       ## como fica quando não anda: parado, bracos, telefone, conversa, zumbi
var andar := "anda"
var acao := ""               ## soco, esquiva, recuo, subir, apanhar, golpe, fala, aponta
var acao_k := 0.0            ## de 0 a 1, quanto da ação já passou
var lado := 1.0              ## alterna o soco e a pancada
var forte := false
var no_ar := 0.0             ## de 0 a 1
var amassa := 0.0            ## pouso
var inclina := Vector2.ZERO  ## x = para a frente (acelera, freia), y = para o lado (curva)
var _j: Array[Node3D] = []
var _asa: Array[Node3D] = []
var magia := 0.0             ## 1 na hora em que o poder sai; vai baixando
var na_prancha := false
var batendo_asas := false
var arma := ""               ## jeito de segurar: curta, longa, joga, estilingue, taco, jato ou nada
var mira := 0.0              ## de 0 a 1, quanto está apontando
var sobe := 0.0              ## para cima ou para baixo, em radianos
var nado := 0.0              ## de 0 a 1: em pé boiando ou deitado nadando
var recarga := 0.0           ## de 0 a 1 enquanto troca o pente
var passada := 1.0           ## tamanho do passo: criança dá passo curto, gente alta dá passo longo
var celular := 0.0           ## de 0 a 1: olhando o celular, com a mão direita na frente e a cabeça baixa
var _centro := QUADRIL   ## altura do quadril deste boneco; o inspetor é mais alto
var _pernas := [Vector3.ZERO, Vector3.ZERO]
var _q: Array[Quaternion] = []       ## pose pedida
var _h := Vector3.ZERO               ## quadril pedido
var _agora: Array[Quaternion] = []   ## pose na tela
var _hagora := Vector3.ZERO
var _conta := 0.0
var _caindo := 0.0
var _estado := DE_PE
var _comecou := false

static func _carregar() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/animacoes/turma.json"))
	_ordem = d.juntas
	for nome in d.poses:
		var c: Dictionary = d.poses[nome]
		c.d = PackedFloat32Array(c.d)
		c.n = int(c.n)
		_clipes[nome] = c

static func impacto(nome: String) -> float:
	if _clipes.is_empty():
		_carregar()
	return _clipes[nome].impacto

func _init(modelo: Node3D) -> void:
	if _clipes.is_empty():
		_carregar()
	_pecas = modelo.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	for nome in _ordem:
		_j.append(modelo.find_child(nome, true, false))
		_q.append(Quaternion.IDENTITY)
		_agora.append(Quaternion.IDENTITY)
	_pernas = [_j[6].position, _j[7].position]
	_centro = _pernas[0].y
	for nome in ["asa_L", "asa_R"]:
		var n := modelo.find_child(nome, true, false)
		if n:
			_asa.append(n)

# ---------- poses ----------

func _clipe(nome: String, k: float, peso := 1.0, de := 0, ate := 10) -> void:
	## Mistura na pose pedida o clipe no ponto k (0 a 1). de e ate escolhem as juntas.
	var c: Dictionary = _clipes[nome]
	var x: float = fposmod(k, 1.0) * c.n if c.laco else clampf(k, 0.0, 1.0) * (c.n - 1)
	var i := int(x)
	var f := x - i
	i = mini(i, c.n - 1)
	var i2: int = (i + 1) % c.n if c.laco else mini(i + 1, c.n - 1)
	var d: PackedFloat32Array = c.d
	var a := i * 43
	var b := i2 * 43
	if de == 0:
		_h = _h.lerp(Vector3(lerpf(d[a], d[b], f), lerpf(d[a + 1], d[b + 1], f), lerpf(d[a + 2], d[b + 2], f)), peso)
	for j in range(de, ate):
		var p := a + 3 + j * 4
		var r := b + 3 + j * 4
		var q := Quaternion(lerpf(d[p], d[r], f), lerpf(d[p + 1], d[r + 1], f), lerpf(d[p + 2], d[r + 2], f), lerpf(d[p + 3], d[r + 3], f)).normalized()
		_q[j] = q if peso >= 1.0 else _q[j].slerp(q, peso)

func _poe(j: int, r: Vector3, peso := 1.0) -> void:
	_q[j] = _q[j].slerp(Quaternion.from_euler(r), peso)

func _soma(j: int, r: Vector3) -> void:
	_q[j] = _q[j] * Quaternion.from_euler(r)

func atualizar(dt: float, vel: float, estado := DE_PE, agachado := 0.0) -> void:
	tempo += dt
	danca_t = danca_t + dt if passinho else 0.0
	magia = maxf(0.0, magia - dt * 1.6)
	_caindo = _caindo + dt if estado == CAIDO else 0.0
	var ciclo := lerpf(PASSO[andar] * passada, PASSO.corre, clampf((vel - 2.0) / 1.6, 0.0, 1.0))
	ciclo = lerpf(ciclo, PASSO.dispara, clampf((vel - 4.4) / 1.6, 0.0, 1.0))
	fase = fposmod(fase + dt * vel / (BRACADA if estado == NADANDO else lerpf(ciclo, PASSO.agacha_anda, agachado)), 1.0)
	if not suave:
		_conta += dt * POSES
		if _conta < 1.0:
			return
		_conta = fmod(_conta, 1.0)
	match estado:
		SENTADO, NA_MOTO:
			_sentar(estado == NA_MOTO)
		CAIDO:
			_clipe("cai", 0.12 + _caindo / 1.5)
		NADANDO:
			_clipe("boia", tempo / _clipes.boia.dura)
			if nado > 0.0:
				_clipe("nada", fase, smoothstep(0.0, 1.0, nado))
			_abrir()
		NO_LEME:  # em pé, com as mãos no volante do barco
			_em_pe(0.0, 0.0)
			for i in 2:
				_poe(2 + i, Vector3(-0.95 + sin(tempo * 1.3 + i) * 0.05, 0, (1.0 - i * 2.0) * 0.05))
				_poe(4 + i, Vector3(-0.5, 0, 0))
		_:
			_em_pe(vel, agachado)
	var ligeiro := acao != "" or _estado != estado
	_estado = estado
	var k := 1.0
	if suave and _comecou:
		k = 1.0 - exp(-dt * (26.0 if ligeiro else 17.0))
	_comecou = true
	_hagora = _hagora.lerp(_h, k)
	for i in _j.size():
		_agora[i] = _agora[i].slerp(_q[i], k)
		_j[i].quaternion = _agora[i]
	# o tronco gira no quadril, mas a junta dele fica no chão
	var meio := Vector3(0, _centro, 0)
	var h := _hagora * (_centro / QUADRIL)
	_j[0].position = meio + h - _agora[0] * meio
	_j[6].position = _pernas[0] + h
	_j[7].position = _pernas[1] + h
	for i in _asa.size():
		var q := 1.0 - i * 2.0
		_asa[i].rotation = Vector3(0, q * (0.45 + sin(tempo * (55.0 if batendo_asas else 4.0)) * (0.6 if batendo_asas else 0.1)), q * 0.42)

func _sentar(moto: bool) -> void:
	_h = Vector3.ZERO
	_poe(0, Vector3(0.22 if moto else -0.08, 0, 0))
	_poe(1, Vector3(-0.1 if moto else 0.0, sin(tempo * 0.6) * 0.15, 0))
	for i in 2:
		var q := 1.0 - i * 2.0
		_poe(2 + i, Vector3(-1.1, 0, q * 0.12))
		_poe(4 + i, Vector3(-0.3, 0, 0))
		_poe(6 + i, Vector3(-1.3, 0, q * (0.30 if moto else 0.08)))
		_poe(8 + i, Vector3(1.35 if moto else 1.0, 0, 0))

func _em_pe(vel: float, agachado: float) -> void:
	if passinho:
		_passinho(danca_t / BATIDA)
		return
	if dancando:
		_clipe("danca", tempo)
		_abrir()
		return
	var fala := acao == "fala"
	var base := "conversa" if fala else parado
	var anda := clampf(vel / 1.1, 0.0, 1.0)
	if anda < 1.0:
		_clipe(base, tempo / _clipes[base].dura)
	if anda > 0.0:
		_clipe(andar, fase, anda)
		if vel > 2.0:
			_clipe("corre", fase, clampf((vel - 2.0) / 1.6, 0.0, 1.0))
		if vel > 4.4:
			_clipe("dispara", fase, clampf((vel - 4.4) / 1.6, 0.0, 1.0))
	if agachado > 0.0:
		_clipe("agacha", tempo / _clipes.agacha.dura, agachado * (1.0 - anda))
		_clipe("agacha_anda", fase, agachado * anda)
	if perseguindo:  # braços de quem quer pegar
		_clipe("zumbi_anda", fase, 0.9, 1, 6)
	if no_ar > 0.0:
		_clipe("no_ar", tempo / _clipes.no_ar.dura, no_ar)
	if amassa > 0.0:
		_clipe("pousa", 0.10 + (1.0 - amassa) * 0.35, minf(1.0, amassa * 1.6))
	if celular > 0.0 and acao == "" and vel < 2.0:
		_poe(3, Vector3(-0.42, 0.0, -0.18), celular)
		_poe(5, Vector3(-1.45, 0.0, 0.0), celular)
		_poe(1, Vector3(0.38, 0.0, 0.0), celular * 0.8)
	_agir(vel)
	_soma(0, Vector3(inclina.x, 0, inclina.y))
	_abrir()

static func lado_do_passinho(b: float) -> float:
	## Para que lado o pé vai na batida b: 1 é esquerda, -1 é direita. São cinco trocas a cada oito batidas,
	## então a volta seguinte começa do outro lado.
	var n := 0
	for c in CONTA:
		n += int(fposmod(b, 8.0) >= c)
	return 1.0 if (int(floorf(b / 8.0)) * CONTA.size() + n) % 2 else -1.0

func _passinho(b: float) -> void:
	## Passinho de brega funk: o pé vai para um lado e para o outro, as mãos acompanham e o quadril balança pouco.
	## Nas quatro primeiras batidas a música chama o nome dele: ele abre os braços, aponta para si e pula no "uuu".
	_h = Vector3.ZERO
	for i in 10:
		_q[i] = Quaternion.IDENTITY
	var quica := absf(sin(b * PI))      # desce na batida e sobe no meio dela
	if b < 8.0:
		var chama := b < 4.0
		for i in 2:
			var q := 1.0 - i * 2.0
			_poe(2 + i, Vector3(-0.5, 0, q * 0.25) if chama else Vector3(-2.75, 0, q * (0.35 + 0.2 * quica)))
			_poe(4 + i, Vector3(-1.9 - 0.25 * quica, 0, 0) if chama else Vector3(-0.25, 0, 0))
			_poe(6 + i, Vector3(-0.28 * quica, 0, q * 0.16))
			_poe(8 + i, Vector3(0.5 * quica, 0, 0))
		_poe(0, Vector3(0, 0, sin(b * PI * 0.5) * (0.06 if chama else 0.14)))
		_poe(1, Vector3(-0.18 if chama else -0.3, 0, 0))
		_h.y = -0.03 * quica
		return
	var s := lado_do_passinho(b - 8.0)
	_h = Vector3(-s * 0.035, -0.035 - 0.02 * quica, 0)
	_poe(0, Vector3(0.10, s * 0.22, s * 0.10))
	_poe(1, Vector3(0.06 * quica, -s * 0.18, -s * 0.10))
	for i in 2:
		var q := 1.0 - i * 2.0
		var fora := q == s                # a perna que vai para o lado estica; a outra segura o peso dobrada
		_poe(6 + i, Vector3(-0.10, 0, s * 0.50) if fora else Vector3(-0.42, 0, -q * 0.04))
		_poe(8 + i, Vector3(0.08, 0, 0) if fora else Vector3(0.72, 0, 0))
		_poe(2 + i, Vector3(-0.75, 0, s * (0.85 if fora else 0.55)))
		_poe(4 + i, Vector3(-0.55 if fora else -1.15, 0, 0))

func _abrir() -> void:
	_q[2] = Quaternion(Vector3.BACK, SOLTO) * _q[2]
	_q[3] = Quaternion(Vector3.BACK, -SOLTO) * _q[3]

func _armar() -> void:
	## Os braços de quem está com alguma coisa na mão direita. O resto do corpo segue a vida.
	var alto := -1.5 - sobe
	match arma:
		"curta", "estilingue", "jato":
			if arma == "jato":  # pesado: o cotovelo fica dobrado até quando aponta
				_poe(3, Vector3(-0.55, 0, 0.1), 0.8)
				_poe(5, Vector3(-0.7, 0, 0), 0.8)
				alto = -1.15 - sobe
			_poe(3, Vector3(alto, 0, 0.12), mira)
			_poe(5, Vector3(-0.05, 0, 0), mira)
			var puxa := arma == "estilingue"
			_poe(2, Vector3(alto + (0.1 if puxa else 0.05), 0, -0.10 if puxa else -0.42), mira)
			_poe(4, Vector3(-1.5 if puxa else -0.12, 0, 0), mira)
		"longa":
			_poe(3, Vector3(lerpf(-0.35, alto + 0.45, mira), 0, lerpf(0.05, 0.10, mira)))
			_poe(5, Vector3(lerpf(-0.95, -0.45, mira), 0, 0))
			_poe(2, Vector3(lerpf(-0.75, alto + 0.05, mira), 0, lerpf(-0.45, -0.50, mira)))
			_poe(4, Vector3(lerpf(-0.75, -0.15, mira), 0, 0))
		"taco":
			_poe(3, Vector3(-0.5, 0, 0.05), 0.85)
			_poe(5, Vector3(-1.5, 0, 0), 0.85)
		"joga":
			_poe(3, Vector3(-2.45 - sobe * 0.3, 0, -0.5), mira)
			_poe(5, Vector3(-0.75, 0, 0), mira)
			_poe(2, Vector3(-1.35 - sobe, 0, 0.1), mira * 0.9)
			_poe(4, Vector3(-0.1, 0, 0), mira * 0.9)
	if recarga > 0.0:  # a mão esquerda vai buscar o pente e volta
		var k := sin(recarga * PI)
		_poe(3, Vector3(-0.75, 0, 0.1), minf(1.0, k * 3.0))
		_poe(5, Vector3(-0.8, 0, 0), minf(1.0, k * 3.0))
		_poe(2, Vector3(lerpf(-0.2, -0.95, absf(cos(recarga * PI * 2.0))), 0, -0.35), minf(1.0, k * 3.0))
		_poe(4, Vector3(-0.9, 0, 0), minf(1.0, k * 3.0))

func _agir(vel: float) -> void:
	if arma != "" and acao in ["", "tacada", "arremessa"]:
		_armar()
	if na_prancha:  # de lado, joelho dobrado e braços abertos
		_clipe("agacha", tempo / _clipes.agacha.dura, 0.4)
		_poe(0, Vector3(0.12, 0.9, sin(tempo * 3.0) * 0.08))
		_poe(1, Vector3(0, -0.8, 0))
		for i in 2:
			_poe(2 + i, Vector3(0, 0, (1.0 - i * 2.0) * (1.35 + sin(tempo * 3.0) * 0.15)))
	if magia > 0.0:  # braços para o alto
		var w := smoothstep(0.0, 0.5, magia)
		for i in 2:
			_poe(2 + i, Vector3(-2.7, 0, (1.0 - i * 2.0) * 0.45), w)
			_poe(4 + i, Vector3(-0.2, 0, 0), w)
	match acao:
		"bundada":
			_clipe("agacha", 0.5, 0.8)
			_soma(0, Vector3(0.5, 0, 0))
			for i in 2:
				_poe(2 + i, Vector3(-1.4, 0, 0))
		"soco":  # o punho chega no fim do clipe exatamente quando o golpe acerta
			var nome := "soco_2" if forte or lado < 0.0 else "soco_1"
			var bate: float = _clipes[nome].impacto
			var k := acao_k / 0.375 * bate if acao_k < 0.375 else lerpf(bate, minf(1.0, bate + 0.35), (acao_k - 0.375) / 0.625)
			_clipe(nome, k, 1.0 if vel < 1.0 else 0.8)
			if forte:  # põe o corpo inteiro
				_soma(0, Vector3(0.28, 0, 0) * sin(minf(acao_k, 1.0) * PI))
		"golpe":  # inspetor: 1 é a hora em que o braço desce
			_clipe("zumbi_golpe", _clipes.zumbi_golpe.impacto * minf(acao_k, 1.6))
		"esquiva":
			_clipe("rola", 0.05 + acao_k * 0.75)
		"subir":
			_clipe("escala", acao_k)
		"apanhar":
			_clipe("apanha" if lado > 0.0 else "apanha_2", acao_k)
		"tacada":  # o corpo gira e os braços vão junto
			var k := smoothstep(0.08, 0.55, acao_k)
			var w := 1.0 - smoothstep(0.7, 1.0, acao_k)
			_soma(0, Vector3(0.08, lerpf(-1.0, 1.15, k) * w, 0))
			for i in 2:
				_poe(2 + i, Vector3(-1.45, 0, (1.0 - i * 2.0) * -0.28), w)
				_poe(4 + i, Vector3(-0.1, 0, 0), w)
		"arremessa":
			var w := 1.0 - smoothstep(0.6, 1.0, acao_k)
			_poe(3, Vector3(lerpf(-2.75, -0.7, smoothstep(0.0, 0.45, acao_k)), 0, 0.1), w)
			_poe(5, Vector3(-0.1, 0, 0), w)
			_soma(0, Vector3(0.18 * w, 0.25 * w, 0))
		"escorrega":
			_clipe("cai", 0.12 + minf(acao_k, 0.6) * 1.4, 1.0 - smoothstep(0.68, 1.0, acao_k))
		"recuo":
			var f := sin(acao_k * PI)
			_soma(0, Vector3(-0.35 * f, 0, 0))
			for i in 2:
				_poe(2 + i, Vector3(-1.0, 0, 0.5 - i), f)
				_soma(8 + i, Vector3(0.7 * f, 0, 0))
		"aponta":
			_poe(3, Vector3(-1.5 + sin(tempo * 4.0) * 0.06, 0, -0.1))
			_poe(5, Vector3(-0.05, 0, 0))
			_soma(1, Vector3(sin(tempo * 7.0) * 0.06, 0, 0))
