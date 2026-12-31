class_name Animador
extends RefCounted
## Anima os bonecos por código. Quem está perto se mexe suave; quem está longe faz 12 poses por segundo, para pesar menos.
## Todos os modelos têm as mesmas juntas: corpo, cabeca, braco/antebraco e perna/canela (_L e _R).

enum { DE_PE, SENTADO, NA_MOTO, CAIDO }

const POSES := 12.0
const FIRME := 24.0      ## rapidez com que a junta chega na pose
const CENTRO := 0.85     ## altura em torno da qual o corpo gira na cambalhota

var fase := 0.0
var tempo := randf() * 10.0
var perseguindo := false
var dancando := false
var suave := true
var acao := ""           ## "", soco, esquiva, recuo, subir ou apanhar
var acao_k := 0.0        ## de 0 a 1, quanto da ação já passou
var lado := 1.0          ## braço do soco: 1 direito, -1 esquerdo
var no_ar := 0.0         ## de 0 a 1
var amassa := 0.0        ## pouso: joelhos dobram
var inclina := Vector2.ZERO  ## x = para a frente (acelera, freia), y = para o lado (curva)
var _j := {}
var _alvo := {}
var _alvo_y := 0.0
var _alvo_cai := 0.0
var _cai := 0.0
var _sobe := 0.0
var _quadril := {}       ## altura de descanso das pernas
var _conta := 0.0

func _init(modelo: Node3D) -> void:
	for nome in ["corpo", "cabeca", "braco_L", "braco_R", "antebraco_L", "antebraco_R", "perna_L", "perna_R", "canela_L", "canela_R", "asa_L", "asa_R"]:
		var n := modelo.find_child(nome, true, false)
		if n:
			_j[nome] = n
			if nome.begins_with("perna"):
				_quadril[nome] = n.position.y

func _poe(nome: String, r: Vector3) -> void:
	_alvo[nome] = r

func atualizar(dt: float, vel: float, estado := DE_PE, agachado := 0.0) -> void:
	tempo += dt
	var corre := clampf((vel - 2.4) / 2.6, 0.0, 1.0)
	fase += dt * vel * TAU / lerpf(1.35, 2.5, corre)
	if not suave:
		_conta += dt * POSES
		if _conta < 1.0:
			return
		_conta = fmod(_conta, 1.0)
	_alvo_cai = 0.0
	_posar(vel, corre, estado, agachado)
	if estado == DE_PE and not dancando:
		_agir()
	var k := 1.0 - exp(-dt * (FIRME if acao == "" else 40.0)) if suave else 1.0
	for nome in _alvo:
		if _j.has(nome):
			_j[nome].rotation = _j[nome].rotation.lerp(_alvo[nome], k)
	_sobe = lerpf(_sobe, _alvo_y, k)
	_cai = lerpf(_cai, _alvo_cai, k)
	_j.corpo.position.y = _sobe
	for nome in _quadril:
		_j[nome].position.y = _quadril[nome] + _cai

func _posar(vel: float, corre: float, estado: int, agachado: float) -> void:
	var anda := clampf(vel / 1.4, 0.0, 1.0)
	var s := sin(fase)
	var amp := lerpf(0.60, 1.05, corre) * anda
	var y := absf(s) * lerpf(0.03, 0.08, corre) * anda
	match estado:
		SENTADO, NA_MOTO:
			var m := estado == NA_MOTO
			_poe("corpo", Vector3(0.22 if m else -0.08, 0, 0))
			_poe("cabeca", Vector3(-0.1 if m else 0.0, sin(tempo * 0.6) * 0.15, 0))
			for l in ["L", "R"]:
				var q := 1.0 if l == "L" else -1.0
				_poe("perna_" + l, Vector3(-1.3, 0, q * (0.30 if m else 0.08)))
				_poe("canela_" + l, Vector3(1.35 if m else 1.0, 0, 0))
				_poe("braco_" + l, Vector3(-1.1, 0, q * 0.12))
				_poe("antebraco_" + l, Vector3(-0.3, 0, 0))
			_alvo_y = 0.0
			return
		CAIDO:
			_poe("corpo", Vector3(-1.45, 0, 0))
			for l in ["L", "R"]:
				_poe("perna_" + l, Vector3(-1.45, 0, 0))
				_poe("braco_" + l, Vector3(0, 0, 0.9 if l == "L" else -0.9))
			_alvo_y = 0.17
			_alvo_cai = -0.36  # o tronco gira no chão e as pernas na cintura: acerta os dois para deitar
			return
	if dancando:
		_poe("corpo", Vector3(0, sin(tempo * 5.5) * 0.5, -sin(tempo * 11.0) * 0.16))
		for l in ["L", "R"]:
			var q := 1.0 if l == "L" else -1.0
			_poe("braco_" + l, Vector3(0, 0, q * (2.0 + sin(tempo * 11.0 + q) * 0.4)))
			_poe("antebraco_" + l, Vector3(0, 0, q * 0.8))
			_poe("perna_" + l, Vector3(-0.3 - 0.2 * sin(tempo * 11.0 + q * 2.0), 0, q * 0.15))
			_poe("canela_" + l, Vector3(0.5, 0, 0))
		return
	_alvo_y = y
	_poe("corpo", Vector3(corre * 0.22 + anda * 0.04 + agachado * 0.55, s * 0.12 * anda, 0))
	_poe("cabeca", Vector3(-corre * 0.12 - agachado * 0.45, sin(tempo * 0.8) * 0.28 * (1.0 - anda), sin(tempo * 1.7) * 0.03))
	for l in ["L", "R"]:
		var q := 1.0 if l == "L" else -1.0
		var w := s * q
		_poe("perna_" + l, Vector3(-w * amp - agachado * 0.9, 0, 0))
		_poe("canela_" + l, Vector3(maxf(0.0, cos(fase) * q) * amp * 1.35 + agachado * 1.3, 0, 0))
		if perseguindo:
			_poe("braco_" + l, Vector3(-1.45 + sin(tempo * 9.0 + q) * 0.2, 0, q * 0.25))
			_poe("antebraco_" + l, Vector3(-0.35, 0, 0))
		else:
			_poe("braco_" + l, Vector3(w * amp * 0.9, 0, q * 0.12))
			_poe("antebraco_" + l, Vector3(-lerpf(0.12, 1.3, corre), 0, 0))
		_poe("asa_" + l, Vector3(0, q * (0.45 + sin(tempo * 4.0) * 0.1), q * 0.42))

func _soma(nome: String, r: Vector3) -> void:
	_alvo[nome] = _alvo.get(nome, Vector3.ZERO) + r

func _agir() -> void:
	## Por cima do andar: peso do corpo, pulo, pouso e golpes.
	_soma("corpo", Vector3(inclina.x, 0, inclina.y))
	if no_ar > 0.0:
		for l in ["L", "R"]:
			var q := 1.0 if l == "L" else -1.0
			_alvo["perna_" + l] = _alvo["perna_" + l].lerp(Vector3(-0.75 if l == "L" else 0.15, 0, 0), no_ar)
			_alvo["canela_" + l] = _alvo["canela_" + l].lerp(Vector3(1.0 if l == "L" else 0.55, 0, 0), no_ar)
			_alvo["braco_" + l] = _alvo["braco_" + l].lerp(Vector3(-0.5, 0, q * 0.95), no_ar)
			_alvo["antebraco_" + l] = _alvo["antebraco_" + l].lerp(Vector3(-0.5, 0, 0), no_ar)
	if amassa > 0.0:
		_alvo_y -= 0.16 * amassa
		_soma("corpo", Vector3(0.30 * amassa, 0, 0))
		for l in ["L", "R"]:
			_soma("perna_" + l, Vector3(-0.8 * amassa, 0, 0))
			_soma("canela_" + l, Vector3(1.3 * amassa, 0, 0))
	var a := "R" if lado > 0.0 else "L"
	var b := "L" if lado > 0.0 else "R"
	match acao:
		"soco":  # recolhe, estica e volta
			var vai := smoothstep(0.12, 0.38, acao_k) * (1.0 - smoothstep(0.55, 1.0, acao_k))
			var arma := smoothstep(0.0, 0.14, acao_k) * (1.0 - smoothstep(0.16, 0.36, acao_k))
			_soma("corpo", Vector3(0.18 * vai, lado * (0.55 * vai - 0.35 * arma), 0))
			_alvo["braco_" + a] = Vector3(-1.55 * vai + 0.7 * arma, 0, -lado * 0.12)
			_alvo["antebraco_" + a] = Vector3(-0.08 - 1.9 * arma, 0, 0)
			_alvo["braco_" + b] = Vector3(-0.75, 0, lado * 0.15)  # guarda
			_alvo["antebraco_" + b] = Vector3(-1.75, 0, 0)
			_soma("perna_" + b, Vector3(-0.35 * vai, 0, 0))
			_soma("perna_" + a, Vector3(0.35 * vai, 0, 0))
		"esquiva":  # bolinha: a cambalhota é o personagem que gira
			for l in ["L", "R"]:
				_alvo["perna_" + l] = Vector3(-1.7, 0, 0)
				_alvo["canela_" + l] = Vector3(1.9, 0, 0)
				_alvo["braco_" + l] = Vector3(-1.2, 0, 0)
				_alvo["antebraco_" + l] = Vector3(-1.3, 0, 0)
			_alvo["corpo"] = Vector3(0.5, 0, 0)
			_alvo["cabeca"] = Vector3(0.5, 0, 0)
		"recuo":
			var f := sin(acao_k * PI)
			_soma("corpo", Vector3(-0.35 * f, 0, 0))
			for l in ["L", "R"]:
				_alvo["braco_" + l] = Vector3(-1.0 * f, 0, (0.5 if l == "L" else -0.5) * f)
				_soma("canela_" + l, Vector3(0.7 * f, 0, 0))
		"subir":  # agarra, puxa e passa a perna
			var puxa := smoothstep(0.15, 0.75, acao_k)
			for l in ["L", "R"]:
				_alvo["braco_" + l] = Vector3(lerpf(-2.7, -0.4, puxa), 0, 0)
				_alvo["antebraco_" + l] = Vector3(-0.4, 0, 0)
			_alvo["perna_R"] = Vector3(-1.6 * sin(acao_k * PI), 0, 0)
			_alvo["canela_R"] = Vector3(1.5 * sin(acao_k * PI), 0, 0)
			_soma("corpo", Vector3(0.35 * sin(acao_k * PI), 0, 0))
		"fala":  # gesticula e balança a cabeça
			_soma("cabeca", Vector3(sin(tempo * 7.0) * 0.07, sin(tempo * 2.3) * 0.10, 0))
			_alvo["braco_R"] = Vector3(-0.45 + sin(tempo * 3.1) * 0.15, 0, -0.22)
			_alvo["antebraco_R"] = Vector3(-1.15 + sin(tempo * 5.3) * 0.30, 0, 0)
		"aponta":
			_soma("cabeca", Vector3(sin(tempo * 7.0) * 0.06, 0, 0))
			_alvo["braco_R"] = Vector3(-1.5 + sin(tempo * 4.0) * 0.06, 0, -0.1)
			_alvo["antebraco_R"] = Vector3(-0.05, 0, 0)
		"apanhar":
			var f := 1.0 - acao_k
			_soma("corpo", Vector3(-0.45 * f, lado * 0.4 * f, 0))
			_soma("cabeca", Vector3(-0.4 * f, lado * 0.5 * f, 0))
