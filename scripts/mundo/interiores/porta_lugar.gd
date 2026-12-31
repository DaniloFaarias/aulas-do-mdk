class_name PortaLugar
extends Node3D
## A porta de um lugar. A origem é o meio do vão, no piso, com +z para fora.
## jeito: "vidro" ou "madeira" (folhas que abrem para quem chega), "enrolar" (porta de aço que sobe) ou
## "trancada" (madeira velha, que só abre com jeito: veja destrancar).
## Fora de hora ela não abre para quem está fora; quem ficou dentro sempre sai.

const RITMO := 2.6

var alcance := 2.2
var larg := 1.8
var alto := 2.5
var jeito := "vidro"
var lugar: Lugar
var sai_a_pe := true          ## a de enrolar que é só de carro não abre para quem está a pé
var presa := false            ## segura fechada, haja o que houver (o carro está sendo pintado)
var trancada := false
var caiu := false             ## arrombada: ficou no chão
var k := 0.0                  ## 0 fechada, 1 aberta
var _folhas: Array[Node3D] = []
var _trava := CollisionShape3D.new()
var _lado := -1.0

func montar(l: Lugar, tipo: String, w: float, h: float, camada: int, tinta := Color(0.45, 0.25, 0.16)) -> void:
	lugar = l
	jeito = tipo
	larg = w
	alto = h
	var corpo := StaticBody3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(w, h, 0.12)
	_trava.shape = forma
	_trava.position.y = h / 2
	corpo.add_child(_trava)
	add_child(corpo)
	if tipo == "enrolar":
		_aco(camada)
	else:
		var duas := w > 1.4
		for s: float in ([-1.0, 1.0] if duas else [-1.0]):
			var folha := Node3D.new()
			folha.position = Vector3(s * w / 2, 0, 0)
			_folha(folha, -s, w / (2.0 if duas else 1.0) - 0.015, camada, tinta)
			add_child(folha)
			_folhas.append(folha)
	add_to_group("usaveis")
	if tipo == "trancada":
		trancada = not l.nome in Partida.abertas
		add_to_group("trancadas")

func _nova(camada: int) -> ObraLugar:
	var o := ObraLugar.new()
	o.luz = camada | 1
	o.interior = true
	o.breu = lugar.breu
	o.pe = -4.0
	return o

func _folha(folha: Node3D, s: float, w: float, camada: int, tinta: Color) -> void:
	var o := _nova(camada)
	if jeito == "vidro":
		var perfil := o.cor(tinta, 0.4)
		for x in [0.045, w - 0.045]:
			o.caixa(Vector3(0.09, alto, 0.06), Vector3(s * x, alto / 2, 0), perfil, false)
		for y in [0.13, alto - 0.05]:
			o.caixa(Vector3(w - 0.1, 0.26 if y < 1.0 else 0.1, 0.06), Vector3(s * w / 2, y, 0), perfil, false)
		o.tubo(Vector3(s * (w - 0.16), 0.75, 0.09), Vector3(s * (w - 0.16), 1.55, 0.09), 0.018, o.cor(Color(0.85, 0.85, 0.83), 0.25), 6)
		o.tubo(Vector3(s * (w - 0.16), 0.75, -0.09), Vector3(s * (w - 0.16), 1.55, -0.09), 0.018, o.cor(Color(0.85, 0.85, 0.83), 0.25), 6)
		for f: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			o.face(Vector3(s * w / 2, alto / 2 + 0.08, 0) + f * 0.006, f, w - 0.16, alto - 0.34, ObraLugar.vidro())
	else:
		var velha := jeito == "trancada"
		var mat := o.foto("madeira" if not velha else "tabua_velha", 1.3, tinta)
		o.caixa(Vector3(w, alto - 0.02, 0.055), Vector3(s * w / 2, alto / 2, 0), mat, false)
		for f: float in [-1.0, 1.0]:
			for q in [[0.27, 0.36], [0.72, 0.38]]:
				o.caixa(Vector3(w * 0.68, alto * q[1], 0.02), Vector3(s * w / 2, alto * q[0], f * 0.036), o.foto("madeira" if not velha else "tabua_velha", 1.3, tinta.darkened(0.22)), false)
			o.torno([[0.0, 0.0], [0.035, 0.0], [0.045, 0.03], [0.03, 0.06], [0.0, 0.07]], Vector3(s * (w - 0.1), 1.02, f * 0.06), o.cor(Color(0.72, 0.6, 0.3), 0.3), 8)
			if velha:  # chapa de ferro e o cadeado com luz
				o.caixa(Vector3(w, 0.16, 0.015), Vector3(s * w / 2, 1.28, f * 0.045), o.foto("ferrugem", 0.8, Color(0.6, 0.55, 0.5)), false)
	o.terminar(folha, 60.0)

func _aco(camada: int) -> void:
	var o := _nova(camada)
	for f: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		o.face(Vector3(0, alto / 2, 0) + f * 0.03, f, larg, alto, o.foto("porta_enrolar", 1.4, Color(0.78, 0.80, 0.82), 0.5))
	o.caixa(Vector3(larg, 0.09, 0.08), Vector3(0, 0.05, 0), o.cor(Color(0.28, 0.29, 0.31), 0.4), false)
	var folha := Node3D.new()
	o.terminar(folha, 90.0)
	add_child(folha)
	_folhas.append(folha)

# ---------- usar ----------

func na_hora() -> bool:
	return lugar.aberto()

func dica(quem: Node3D) -> String:
	if k > 0.3:
		return ""
	if trancada:
		return "puxar o trinco" if lugar.dentro(quem.global_position) else "forçar a porta"
	if not na_hora() and not lugar.dentro(quem.global_position):
		return "bater na porta (%s)" % lugar.horario()
	return ""

func usar(quem: Node3D) -> void:
	if trancada:
		if lugar.dentro(quem.global_position):
			destrancar("trinco")
			return
		lugar.som("batida", 0.3, 0.6, global_position)
		lugar.avisar(quem, "Trancada por dentro, e com um cadeado eletrônico que pisca. O Danilo hackearia. A bundada do Negueba também conversa com porta. Lá em cima tem uma janela quebrada.")
	elif not na_hora():
		lugar.som("batida", 0.25, 1.2, global_position)
		lugar.avisar(quem, "Fechado. %s: %s." % [lugar.dados.nome, lugar.horario()])

func destrancar(como: String, de := Vector3.INF) -> bool:
	## "hack" e "trinco" destrancam; "bundada" põe a porta no chão. Verdadeiro se fez diferença.
	if not trancada:
		return false
	trancada = false
	if como == "bundada":
		caiu = true
		_lado = -1.0 if de == Vector3.INF or to_local(de).z > 0.0 else 1.0
	lugar.som("batida" if caiu else "luz", 0.8 if caiu else 0.5, 0.6 if caiu else 1.5, global_position)
	if not lugar.nome in Partida.abertas:
		Partida.abertas.append(lugar.nome)
		Partida._guardar()
	return true

func atualizar(dt: float, gente: Array) -> void:
	var quer := caiu
	var no_vao := false
	var sai := false
	for q: Node3D in gente:
		var p := to_local(q.global_position)
		if absf(p.x) > larg / 2 + 1.2 or absf(p.z) > (7.0 if q is Carro else 2.4) or p.y < -1.5 or p.y > alto:
			continue
		no_vao = no_vao or (absf(p.x) < larg / 2 + 0.3 and absf(p.z) < (3.0 if q is Carro else 0.7))
		if trancada or (jeito == "enrolar" and not sai_a_pe and not q is Carro and p.z > 0.4):
			continue
		sai = sai or p.z < 0.0
		if na_hora() or p.z < 0.0:
			quer = true
			if k == 0.0 and p.z != 0.0:
				_lado = -1.0 if p.z > 0.0 else 1.0
	if jeito == "enrolar" and sai_a_pe and na_hora():
		quer = true  # loja aberta, porta de aço em cima
	if presa:
		quer = false
	var antes := k
	if not quer and no_vao and k > 0.0 and not presa:
		return
	k = move_toward(k, 1.0 if quer else 0.0, dt * (RITMO if jeito != "enrolar" else 0.9))
	if k == antes:
		return
	if antes == 0.0:
		lugar.som({"vidro": "sininho", "enrolar": "batida"}.get(jeito, "passo"), 0.3, {"enrolar": 0.5, "vidro": 1.0}.get(jeito, 0.5), global_position)
	_mexer()

func ja(aberta: bool) -> void:
	k = 1.0 if aberta else 0.0
	_mexer()

func _mexer() -> void:
	_trava.disabled = k > (0.0 if jeito != "enrolar" else 0.55)
	var a := smoothstep(0.0, 1.0, k)
	if jeito == "enrolar":
		var fica := maxf(0.04, 1.0 - a)
		_folhas[0].scale.y = fica
		_folhas[0].position.y = alto * (1.0 - fica)
		return
	for i in _folhas.size():
		var s := -1.0 if i == 0 else 1.0
		if caiu:  # tomba inteira para dentro
			_folhas[i].rotation = Vector3(_lado * a * (PI / 2 - 0.03), 0.12 * s * a, 0)
			_folhas[i].position.y = 0.05 * a
		else:
			_folhas[i].rotation.y = s * _lado * a * deg_to_rad(94.0)
