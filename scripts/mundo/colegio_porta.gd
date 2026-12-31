class_name ColegioPorta
extends Node3D
## Porta de duas folhas que abre e fecha com E, para o lado contrário de quem abriu.
## Quem chega correndo, a turma e o inspetor abrem sozinhos. Fechada, ela segura gente, câmera e olhar;
## aberta ou em movimento, não segura nada: assim ninguém fica preso nela.

signal fez_som(nome: String, forca: float, tom: float)

const RITMO := 3.2         ## aberturas por segundo

var alcance := 1.9
var aberta := false
var larg := 1.9
var _alt := 2.6
var _k := 0.0              ## 0 fechada, 1 aberta
var _lado := 1.0           ## para que lado as folhas vão
var _fecha_em := -1.0      ## o inspetor fecha atrás de si
var _folhas: Array[Node3D] = []
var _trava := CollisionShape3D.new()

func montar(largura: float, altura: float, luz: int, mat: Material, claro: Material, metal: Material, sala: String) -> void:
	## A origem fica no meio do vão, a 1 m do piso: é dali que se mede a distância de quem usa.
	larg = largura
	_alt = altura
	var corpo := StaticBody3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(larg, altura, 0.12)
	_trava.shape = forma
	_trava.position.y = altura / 2 - 1.0
	corpo.add_child(_trava)
	add_child(corpo)
	for s in [-1.0, 1.0]:
		var o := ColegioObra.new()
		o.luz = luz
		o.interior = true
		o.pe = -1.0
		var w := larg / 2 - 0.01
		o.caixa(Vector3(w, altura - 0.02, 0.07), Vector3(-s * w / 2, altura / 2 - 1.0, 0), mat, false)
		for f in [-1.0, 1.0]:
			for q in [[0.30, 0.34], [0.72, 0.42]]:  # almofadas da folha
				o.caixa(Vector3(w * 0.68, altura * q[1], 0.025), Vector3(-s * w / 2, altura * q[0] - 1.0, f * 0.045), claro, false)
			o.caixa(Vector3(0.05, 0.22, 0.06), Vector3(-s * (w - 0.09), 0.05, f * 0.065), metal, false)
		var folha := Node3D.new()
		folha.position.x = s * larg / 2
		o.terminar(folha, 60.0)
		add_child(folha)
		_folhas.append(folha)
	if sala != "":
		for f in [-1.0, 1.0]:
			var l := Label3D.new()
			l.text = sala
			l.font_size = 64
			l.pixel_size = 0.0042
			l.modulate = Color(0.93, 0.80, 0.48)
			l.outline_modulate = Color(0.10, 0.06, 0.03)
			l.outline_size = 14
			l.shaded = true
			l.layers = luz
			l.position = Vector3(0, altura - 1.0 + 0.22, f * 0.27)
			l.rotation.y = 0.0 if f > 0.0 else PI
			l.visibility_range_end = 40.0
			add_child(l)
	add_to_group("usaveis")

func dica(_quem: Node) -> String:
	return "fechar a porta" if aberta else "abrir a porta"

func usar(quem: Node3D) -> void:
	if aberta:
		fechar()
	else:
		abrir(quem.global_position)

func abrir(de: Vector3, fecha_em := -1.0) -> void:
	_fecha_em = fecha_em
	if aberta:
		return
	aberta = true
	_trava.disabled = true
	if _k <= 0.01:
		_lado = 1.0 if to_local(de).z > 0.0 else -1.0
	fez_som.emit("passo", 0.55, 0.5)

func fechar() -> void:
	aberta = false
	_fecha_em = -1.0

func escancarar(lado := 1.0) -> void:
	## Já aberta, sem animação nem som.
	aberta = true
	_trava.disabled = true
	_lado = lado
	_k = 1.0
	_girar()

func _no_vao(p: Vector3) -> bool:
	return absf(p.x) < larg / 2 + 0.45 and absf(p.z) < 0.62 and p.y > -1.7 and p.y < _alt

func atualizar(dt: float, gente: Array) -> void:
	var ocupado := false
	for q: Node3D in gente:
		var p := to_local(q.global_position)
		if absf(p.x) > larg / 2 + 0.6 or absf(p.z) > 1.8 or p.y < -1.7 or p.y > _alt:
			continue
		ocupado = ocupado or _no_vao(p)
		if q is Inspetor:
			if absf(p.z) < 1.5:
				abrir(q.global_position, 2.2)
		elif q is Personagem and not aberta and _k < 0.5 and absf(p.z) < 1.5:
			var c: Comando = q.comando
			var vai := Vector3(c.mover.x, 0, -c.mover.y).rotated(Vector3.UP, c.olhar)
			if q.amigo_de or (c.correr and vai.length() > 0.1 and (global_basis.inverse() * vai).z * p.z < 0.0):
				abrir(q.global_position)
	if _fecha_em >= 0.0 and aberta:
		_fecha_em -= dt
		if _fecha_em < 0.0 and not ocupado:
			fechar()
		elif _fecha_em < 0.0:
			_fecha_em = 0.6
	if not aberta and ocupado and _k > 0.0:  # tem alguém no meio: espera sair
		return
	var antes := _k
	_k = move_toward(_k, 1.0 if aberta else 0.0, dt * RITMO)
	if _k == antes:
		return
	_girar()
	if _k == 0.0:
		_trava.disabled = false
		fez_som.emit("batida", 0.22, 0.6)

func _girar() -> void:
	var a := smoothstep(0.0, 1.0, _k) * deg_to_rad(98.0) * _lado
	_folhas[0].rotation.y = a
	_folhas[1].rotation.y = -a
