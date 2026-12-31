extends Lugar
## A casa da turma: garagem na esquerda, sala na direita, cozinha e quarto nos fundos. Dormir passa a noite e
## grava; o carro que ficar na garagem continua lá na próxima partida.

const X := -1.15      ## divisa da garagem
const Z := 0.0        ## divisa da frente com os fundos

var portao: PortaLugar
var guardado: Carro             ## o carro que está na garagem
var _de_volta := false          ## já devolveu o carro do arquivo

func montar() -> void:
	passos.append_array([_garagem, _sala, _cozinha, _quarto, _trastes, _luz, _devolver])

func _garagem() -> void:
	var o := obra(0)
	comodo(o, -w, X, Z + 0.1, d, 0.0, alto, {"piso": o.foto("garagem", 2.6, Color(0.80, 0.80, 0.80), 0.7), "teto": o.foto("cimento", 2.0, Color(0.8, 0.8, 0.78)), "parede": o.foto("tijolo", 1.8, Color(0.92, 0.88, 0.86))}, {"s": da_frente(-INF, X), "l": [[3.0, 1.0, 0.0, 2.1]]})
	frente(o, 0, Color(0.50, 0.26, 0.42), o.foto("madeira", 1.2, Color(0.56, 0.38, 0.28)))
	portao = portas[0]
	portao.sai_a_pe = false  # de fora, a pé, entra-se pela porta da casa
	o.peca("steel_frame_shelves_01", Vector3(-2.7, 0, 0.42), 0.0, 0.9, true)
	o.peca("metal_toolbox", Vector3(-2.9, 0.93, 0.42), 0.3, 1.0)
	o.peca("old_tyre", Vector3(-4.0, 0.1, 0.6), 0.0)
	o.peca("old_tyre", Vector3(-4.0, 0.28, 0.6), 1.0)
	o.placa("p_mdk2", Vector3(-w + 0.02, 1.7, 3.2), Vector3.RIGHT, 2.0)
	letra("GARAGEM DA TURMA\nquem arranhar, lava", Vector3(-2.7, 2.55, 0.13), 0.17, 0.0, Color(0.95, 0.80, 0.40), 0)
	o.terminar(self, 80.0)

func _sala() -> void:
	var o := obra(1)
	var m := {"piso": o.foto("tabua_velha", 1.7, Color(0.88, 0.72, 0.60), 0.6), "teto": o.foto("reboco", 3.0, Color(1, 0.98, 0.93)), "parede": o.foto("reboco", 2.4, Color(0.98, 0.78, 0.52)), "rodape": o.foto("madeira", 1.2, Color(0.60, 0.42, 0.30))}
	comodo(o, X + 0.2, w, Z + 0.1, d, 0.0, alto, m, {"s": da_frente(X, INF), "o": [[3.0, 1.0, 0.0, 2.1]], "n": [[-0.2, 1.1, 0.0, 2.2], [3.4, 0.95, 0.0, 2.1]]})
	var mold := o.foto("madeira", 1.2, Color(0.60, 0.42, 0.30))
	porta(o, 1, Vector3(X + 0.1, 0, 3.0), PI / 2, 1.0, 2.1, "madeira", Color(0.70, 0.52, 0.38), mold)
	batente(o, Vector3(-0.2, 0, Z), 0.0, 1.1, 2.2, mold, 0.22)
	porta(o, 1, Vector3(3.4, 0, Z), 0.0, 0.95, 2.1, "madeira", Color(0.62, 0.42, 0.62), mold)
	o.camada = 16
	# tapete, sofá, tevê
	var t_ := Vector3(2.5, 0, 2.9)
	o.caixa(Vector3(2.5, 0.015, 1.7), t_ + Vector3(0, 0.008, 0), o.foto("tapete", 1.4, Color(0.95, 0.72, 0.62)), false)
	o.peca("sofa_03", Vector3(2.5, 0, 4.35), PI, 0.92, true)
	o.peca("ArmChair_01", Vector3(3.95, 0, 2.4), -PI / 2 - 0.3, 0.85, true)
	o.peca("CoffeeTable_01", t_ + Vector3(0, 0.015, 0), 0.0, 0.8, true)
	o.peca("painted_wooden_cabinet", Vector3(1.5, 0, 0.42), 0.0, 0.62)
	o.peca("Television_01", Vector3(1.5, o.medida("painted_wooden_cabinet").end.y * 0.62, 0.45), 0.0, 1.0)
	o.colisor(Vector3(1.1, 1.2, 0.5), Vector3(1.5, 0.6, 0.4))
	o.peca("Ukulele_01", Vector3(4.2, 0.9, 1.15), -1.2, 1.0, false, Vector3(0, 0, 0.15))
	o.caixa(Vector3(0.05, 0.5, 0.7), Vector3(w - 0.02, 1.8, 3.6), mold, false)
	letra("A TURMA\nDO MDK", Vector3(w - 0.05, 1.8, 3.6), 0.16, -PI / 2, Color(1.0, 0.86, 0.5), 1)
	o.placa("p_67", Vector3(-0.4, 1.85, d - 0.02), Vector3.FORWARD, 0.55)
	letra("REGRA DA CASA: 67", Vector3(2.4, 2.5, 0.12), 0.18, 0.0, Color(0.52, 0.20, 0.42), 1)
	o.terminar(self, 60.0)

func _cozinha() -> void:
	var o := obra(2)
	var m := {"piso": o.foto("xadrez", 1.3, Color(0.92, 0.90, 0.82), 0.4), "teto": o.foto("reboco", 3.0, Color(1, 0.99, 0.95)), "parede": o.foto("reboco", 2.4, Color(0.78, 0.90, 0.82)), "barra": 1.4, "mat_barra": o.foto("azulejo_branco", 0.8, Color(0.98, 0.97, 0.92), 0.3), "rodape": o.cor(Color(0.36, 0.52, 0.44))}
	comodo(o, -w, 0.75, -d, Z - 0.1, 0.0, alto, m, {"s": [[-0.2, 1.1, 0.0, 2.2]]})
	var mad := o.foto("madeira", 1.2, Color(0.90, 0.80, 0.62))
	o.camada = 16
	o.balcao(Vector3(-1.5, 0, -d + 0.36), 2.8, mad, o.foto("granilite", 1.0, Color(0.92, 0.90, 0.88), 0.3), 0.0, 0.92, 0.6)
	o.caixa(Vector3(0.6, 0.015, 0.4), Vector3(-1.5, 0.945, -d + 0.36), o.cor(Color(0.45, 0.46, 0.48), 0.2), false)
	o.tubo(Vector3(-1.5, 0.93, -d + 0.12), Vector3(-1.5, 1.2, -d + 0.14), 0.015, o.cor(Color(0.8, 0.8, 0.8), 0.2), 6)
	o.tubo(Vector3(-1.5, 1.2, -d + 0.14), Vector3(-1.5, 1.17, -d + 0.34), 0.015, o.cor(Color(0.8, 0.8, 0.8), 0.2), 6)
	o.peca("electric_stove", Vector3(-3.35, 0, -d + 0.4), 0.0, 1.0, true)
	o.peca("vintage_microwave", Vector3(-0.5, 0.94, -d + 0.34), 0.0, 1.0)
	_geladeira(o, Vector3(0.36, 0, -4.7))
	for k in 3:  # armário de parede
		o.caixa(Vector3(0.88, 0.66, 0.34), Vector3(-2.4 + k * 0.92, 2.05, -d + 0.18), mad, false)
		o.caixa(Vector3(0.74, 0.52, 0.02), Vector3(-2.4 + k * 0.92, 2.05, -d + 0.36), o.foto("madeira", 1.2, Color(0.80, 0.68, 0.50)), false)
	var p := Vector3(-2.4, 0, -2.4)
	o.peca("WoodenTable_01", p, 0.0, 0.95, true)
	for s: float in [-1.0, 1.0]:
		o.peca("painted_wooden_chair_01", p + Vector3(s * 0.35, 0, s * 0.85), PI if s > 0.0 else 0.0, 1.0, true)
	var h := o.medida("WoodenTable_01").end.y * 0.95
	for k in 4:
		o.peca("yellow_onion", p + Vector3(-0.12 + k * 0.09, h, 0.05 * (k % 2)), k * 1.4, 1.0)
	o.terminar(self, 50.0)
	letra("Quem comeu a última\ncebola, a gente sabe.", Vector3(0.0, 1.55, -4.7), 0.07, -PI / 2, Color(0.25, 0.20, 0.45), 2)

func _geladeira(o: ObraLugar, p: Vector3) -> void:
	## Redonda nas quinas, com ímã, virada para a esquerda.
	var c := o.cor(Color(0.72, 0.84, 0.80), 0.3)
	o.caixa(Vector3(0.68, 1.7, 0.7), p + Vector3(0, 0.87, 0), c)
	o.caixa(Vector3(0.05, 1.05, 0.66), p + Vector3(-0.36, 0.58, 0), c, false)
	o.caixa(Vector3(0.05, 0.52, 0.66), p + Vector3(-0.36, 1.42, 0), c, false)
	for y in [0.95, 1.3]:
		o.caixa(Vector3(0.04, 0.24, 0.03), p + Vector3(-0.41, y, 0.24), o.cor(Color(0.85, 0.85, 0.85), 0.2), false)
	for k in 5:
		o.caixa(Vector3(0.012, 0.05, 0.05), p + Vector3(-0.392, 1.3 + 0.07 * (k % 3), -0.2 + k * 0.07), o.cor([Color(0.8, 0.2, 0.15), Color(0.9, 0.75, 0.2), Color(0.2, 0.4, 0.75)][k % 3], 0.4), false)

func _quarto() -> void:
	var o := obra(3)
	comodo(o, 0.95, w, -d, Z - 0.1, 0.0, alto, {"piso": o.foto("tabua_velha", 1.7, Color(0.80, 0.64, 0.54), 0.6), "teto": o.foto("reboco", 3.0, Color(0.98, 0.96, 0.95)), "parede": o.foto("reboco", 2.4, Color(0.66, 0.66, 0.86)), "rodape": o.foto("madeira", 1.2, Color(0.60, 0.42, 0.30))}, {"s": [[3.4, 0.95, 0.0, 2.1]]})
	o.camada = 16
	# cama de casal, onde cabem três
	var p := Vector3(2.7, 0, -4.9)
	var mad := o.foto("madeira", 1.1, Color(0.62, 0.42, 0.30))
	o.caixa(Vector3(1.7, 0.95, 0.09), p + Vector3(0, 0.55, -1.05), mad, false)
	o.caixa(Vector3(1.64, 0.3, 2.05), p + Vector3(0, 0.22, 0), mad, false)
	o.caixa(Vector3(1.58, 0.24, 1.98), p + Vector3(0, 0.46, 0), o.cor(Color(0.92, 0.90, 0.84)), false)
	o.caixa(Vector3(1.66, 0.08, 1.35), p + Vector3(0, 0.58, 0.34), o.foto("tapete", 1.1, Color(0.62, 0.66, 0.98)), false)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.05, 0.32, 1.35), p + Vector3(s * 0.82, 0.42, 0.34), o.foto("tapete", 1.1, Color(0.62, 0.66, 0.98)), false)
		o.caixa(Vector3(0.62, 0.16, 0.38), p + Vector3(s * 0.38, 0.64, -0.72), o.cor(Color(0.95, 0.94, 0.90)), false)
	o.colisor(Vector3(1.7, 0.62, 2.1), p + Vector3(0, 0.31, 0))
	o.peca("ClassicNightstand_01", Vector3(1.4, 0, -5.8), 0.0, 0.9, true)
	o.peca("wooden_bookshelf_worn", Vector3(w - 0.25, 0, -1.7), -PI / 2, 0.85, true)
	o.peca("boombox", Vector3(1.35, 0, -0.55), 2.6, 1.0)
	o.placa("p_mdk3", Vector3(0.97, 1.8, -2.6), Vector3.RIGHT, 1.5)
	letra("DORMIR É PARA\nQUEM SOBREVIVE", Vector3(2.7, 2.1, -d + 0.03), 0.2, 0.0, Color(0.96, 0.90, 0.70), 3)
	o.terminar(self, 50.0)
	ponto(p + Vector3(0, 0.7, 0.9), 1.9, "dormir até de manhã", func(q):
		var erro := inter.dormir(q)
		if erro != "":
			avisar(q, erro))

func _trastes() -> void:
	## Colchão da turma no chão da sala e mochilas: aqui mora gente demais.
	var o := obra(1)
	o.camada = 16
	o.peca("vintage_suitcase", Vector3(-0.55, 0, 1.0), 0.4, 1.0)
	o.peca("plastic_crate_02", Vector3(-0.6, 0, 5.4), 0.2, 1.0)
	o.peca("wall_clock", Vector3(w - 0.03, 2.2, 1.6), -PI / 2, 1.3)
	o.terminar(self, 45.0)

func _luz() -> void:
	var q := [[0, Vector3(-2.75, alto, 3.2), 1.2, "tubo", Color(1.0, 0.95, 0.85)], [1, Vector3(2.2, alto, 2.9), 1.35, "globo", Color(1.0, 0.80, 0.52)], [2, Vector3(-1.9, alto, -3.0), 1.25, "globo", Color(1.0, 0.88, 0.66)], [3, Vector3(2.7, alto, -2.8), 1.1, "globo", Color(1.0, 0.78, 0.52)]]
	for l in q:
		var o := obra(l[0])
		lampada(o, l[0], l[1], l[2], 6.5, l[3], false, l[4], PI / 2)
		o.terminar(self, 50.0)

# ---------- garagem ----------

func na_garagem(p: Vector3) -> bool:
	var q := to_local(p)
	return q.x > -w and q.x < X and q.z > Z and q.z < d - 0.6 and absf(q.y) < 1.5

func _devolver() -> void:
	## O carro do arquivo volta para o lugar, na cor em que ficou.
	if _de_volta or Partida.garagem.is_empty():
		return
	_de_volta = true
	Carro.carregar()
	var g := Partida.garagem
	if not Carro.tipos.has(g.get("tipo", "")):
		Partida.garagem = {}
		return
	for c: Carro in get_tree().get_nodes_in_group("carros"):
		if na_garagem(c.global_position):
			guardado = c
			return
	var c := jogo.transito.criar(g.tipo, to_global(Vector3(-2.75, 0.1, 3.3)), global_rotation.y)
	c.pintar(Color(g.get("cor", "#ffffff")))
	if g.get("radio", "") != "":
		c.set_meta("radio", g.radio)
	guardado = c

func atualizar(dt: float, gente: Array) -> void:
	super(dt, gente)
	var agora: Carro = null
	for c in gente:
		if c is Carro and na_garagem(c.global_position):
			agora = c
	if agora == guardado and (not agora or Partida.garagem.get("cor", "") == "#" + agora.cor.to_html(false)):
		return
	if agora and agora.motorista:  # ainda dirigindo: só guarda quando descer
		return
	var saiu := guardado != null and not agora
	guardado = agora
	if agora:
		jogo.transito.largar(agora)
		Partida.garagem = {"tipo": agora.tipo, "cor": "#" + agora.cor.to_html(false), "radio": agora.get_meta("radio", "")}
		avisar(jogo.jogador, "%s guardado. Amanhã ele ainda vai estar aqui. Provavelmente." % agora.dados.nome)
	elif saiu:
		Partida.garagem = {}
	Partida._guardar()

func _exit_tree() -> void:
	## A casa se desmonta de longe; o carro volta com ela.
	if is_instance_valid(guardado) and not guardado.motorista and not Partida.garagem.is_empty():
		guardado.queue_free()
