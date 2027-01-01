class_name Casas
extends RefCounted
## O que se constrói em cada lote, por bairro. planejar() roda uma vez, na linha principal. montar() roda
## fora dela, com os lotes de um ladrilho. Cada lote sorteia sempre igual, pelo número dele.
## No lote, x vai para a direita de quem olha da rua para a esquerda dele, e +z é a frente.

const LONGE := 270.0      ## daqui para lá, a casa é só a caixa com a cor e as janelas

const REBOCO := [Color(0.84, 0.52, 0.44), Color(0.80, 0.60, 0.34), Color(0.52, 0.68, 0.66), Color(0.86, 0.76, 0.52), Color(0.66, 0.36, 0.30), Color(0.58, 0.68, 0.48), Color(0.88, 0.85, 0.77), Color(0.50, 0.58, 0.74), Color(0.87, 0.65, 0.60), Color(0.74, 0.72, 0.68), Color(0.90, 0.70, 0.40), Color(0.62, 0.76, 0.80)]
const PREDIO := [Color(0.78, 0.70, 0.56), Color(0.56, 0.34, 0.30), Color(0.72, 0.72, 0.68), Color(0.82, 0.76, 0.62), Color(0.52, 0.58, 0.60), Color(0.70, 0.52, 0.42), Color(0.62, 0.66, 0.58), Color(0.44, 0.40, 0.46), Color(0.86, 0.80, 0.70), Color(0.60, 0.48, 0.36)]
const LIMPO := [Color(0.88, 0.88, 0.86), Color(0.80, 0.84, 0.88), Color(0.86, 0.80, 0.72), Color(0.66, 0.74, 0.82), Color(0.78, 0.72, 0.68), Color(0.56, 0.62, 0.70)]
const PORTA := [Color(0.44, 0.24, 0.15), Color(0.22, 0.38, 0.46), Color(0.56, 0.55, 0.52), Color(0.50, 0.18, 0.15), Color(0.25, 0.40, 0.28), Color(0.84, 0.82, 0.76)]
const TIJOLO := Color(0.90, 0.88, 0.88)
const TIJOLO_LONGE := Color(0.58, 0.34, 0.25)
const LAJE := Color(0.50, 0.48, 0.45)
const TELHA_LONGE := Color(0.52, 0.29, 0.19)
const LOJAS_VILA := ["BOTECO DO JOJO", "MERCEARIA", "SALÃO DA CREUZA", "BAR DO NEGUEBA", "BICICLETARIA", "BORRACHARIA", "AÇAÍ DO MORRO", "BARBEARIA 67", "DEPÓSITO DE GÁS", "MERCADINHO", "PASTEL E CALDO", "FRUTARIA", "CONSERTA-SE TV"]
const LOJAS_CENTRO := ["MERCADO", "LOTÉRICA", "FARMÁCIA", "FITAS E DISCOS", "PADARIA", "PASTELARIA", "CÓPIAS", "CHAVEIRO", "BAZAR", "AÇOUGUE", "ADEGA", "SAPATARIA", "ÓTICA AURORA", "MODAS MANDRAKE", "LANCHES", "RELOJOARIA", "MÓVEIS", "BANCO MANDRAKE", "HOTEL AURORA", "PAPELARIA", "LIVRARIA"]
const CAIXILHO := [Color.WHITE, Color.WHITE, Color(0.96, 0.94, 0.88), Color(1.02, 1.04, 1.08), Color(0.62, 0.47, 0.36), Color(0.95, 0.95, 0.95), Color(0.58, 0.70, 0.62), Color(0.40, 0.40, 0.42), Color(1.02, 1.04, 1.08)]  ## branco, alumínio, madeira, verde e ferro escuro
const CARTAZ := ["c_baile", "c_ouro", "c_cachorro", "c_curso", "c_frete", "c_vote", "c_circo", "c_desentope", "c_aluga", "c_lambe", "c_lambe2", "c_torneio"]
const PICHO := ["p_mdk", "p_cebola", "p_67", "p_mdk2", "p_67b", "p_vila", "p_cebola2", "p_mdk3", "p_67c", "p_souza"]

var cid: CidadeNova
var o: Obra                     ## de perto
var f: Obra                     ## de longe
var s := RandomNumberGenerator.new()
var w := 0.0
var d := 0.0
var l: Dictionary

func _init(cidade: CidadeNova) -> void:
	cid = cidade

func planejar() -> void:
	for x in cid.regiao.lotes:
		var cor: Color = {"Centro": Color(0.62, 0.50, 0.44), "Conjunto": Color(0.74, 0.66, 0.50), "Nova": Color(0.58, 0.60, 0.70), "Porto": Color(0.50, 0.54, 0.56), "Interior": Color(0.70, 0.46, 0.34)}.get(x.bairro, Color(0.72, 0.44, 0.32))
		cid.formas.append([canto(x, 0.0), cor, "predio"])

static func canto(x: Dictionary, folga: float) -> PackedVector2Array:
	## Os quatro cantos do lote, no mapa.
	var b := Basis(Vector3.UP, x.giro)
	var r := PackedVector2Array()
	for q: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		var p: Vector3 = x.em + b * (q * Vector3(x.frente / 2 + folga, 0, x.fundo / 2 + folga))
		r.append(Vector2(p.x, p.z))
	return r

func montar(perto: Obra, longe: Obra, lotes: Array) -> void:
	## Outra Casas por ladrilho: dois ladrilhos se montam ao mesmo tempo.
	var x := Casas.new(cid)
	x.o = perto
	x.f = longe
	for q in lotes:
		x._lote(q)

func _lote(q: Dictionary) -> void:
	l = q
	s.seed = q.n * 7919 + 67
	w = q.frente - 0.06
	d = q.fundo
	o.em(q.em, q.giro)
	f.em(q.em, q.giro)
	if q.has("lugar"):
		_casa_oca(cid.interiores[q.lugar], q.lugar)
		return
	match q.bairro:
		"Vila", "Baixada", "Morro": _quebrada()
		"Centro": _centro()
		"Conjunto": _conjunto()
		"Interior": _interior()
		"Nova": _nova()
		_: _galpao()

# ---------- peças comuns ----------

func _um(lista: Array) -> Variant:
	return lista[s.randi() % lista.size()]

func _tom(cor: Color) -> Color:
	return Color.from_hsv(cor.h, cor.s * s.randf_range(0.62, 0.90), cor.v * s.randf_range(0.68, 0.84))  # tinta tomou sol

func _janela(p: Vector3, n: Vector3, larga := false, grade := false) -> void:
	## n = para onde ela olha, no lote.
	var acesa := s.randf() < 0.32
	var g := atan2(n.x, n.z)
	var e := Vector3(s.randf_range(0.92, 1.08), s.randf_range(0.95, 1.1), 1)
	var cx: Color = CAIXILHO[(int(l.n) * 7 + int(p.y)) % CAIXILHO.size()]  # a casa toda com o mesmo caixilho, quase sempre
	o.peca(("janelao_aceso" if larga else "janela_acesa") if acesa else ("janelao" if larga else "janela"), p, g, e, cx)
	if grade:
		o.peca("grade", p, g, e)
	_janela_longe(p, n, 1.9 if larga else 1.25, 1.5 if larga else 1.15, acesa)

func _janela_longe(p: Vector3, n: Vector3, larg: float, alto: float, acesa: bool) -> void:
	var x := Vector3.UP.cross(n) * larg
	f.face("acesa" if acesa else "longe", p + n * 0.05 - x / 2 - Vector3(0, alto / 2, 0), x, Vector3(0, alto, 0), Color.WHITE if acesa else Color(0.15, 0.18, 0.20))

func _fila(y: float, z: float, n: Vector3, larg: float, passo: float, meio := 0.0, larga := false, grade := false, pula := -1) -> void:
	## Uma fileira de janelas numa parede. z = distância da parede ao meio do lote.
	var q := maxi(1, int(larg / passo))
	var u := Vector3.UP.cross(n)
	for k in q:
		if k != pula:
			_janela(n * z + u * ((k + 0.5) * larg / q - larg / 2 + meio) + Vector3(0, y, 0), n, larga, grade)

func _corpo(mat: String, tam: Vector3, base: Vector3, cor: Color, topo := false) -> void:
	o.bloco(mat, tam, base, cor, topo)
	var c := cor
	if mat == "tijolo":
		c = TIJOLO_LONGE
	f.caixa("longe", tam, base + Vector3(0, tam.y / 2, 0), c, 0.0, 31)

func _oca(mat: String, h: float, x: Dictionary, cor: Color) -> void:
	## Corpo de prédio em que se entra: a parede da frente tem os vãos de dados/interiores.json, e o oco vai
	## até o forro dele. Por dentro quem monta é scripts/mundo/interiores.
	var g := Lugar.PAREDE
	var y1: float = x.alto + x.piso
	var vaos: Array = x.vaos.map(func(v): return [v[0], v[1], v[2] + x.piso, v[3] + x.piso])
	var fundo: float = maxf(0.6, l.em.y - l.baixo + 0.6)
	for k in 3:  # trás e lados
		var de: Vector3 = [Vector3(w / 2, 0, -d / 2), Vector3(w / 2, 0, d / 2), Vector3(-w / 2, 0, -d / 2)][k]
		var vai: Vector3 = [Vector3(-w, 0, 0), Vector3(0, 0, -d), Vector3(0, 0, d)][k]
		o.face(mat, de, vai, Vector3(0, h, 0), cor)
	for r in Lugar.furada(-w / 2, w / 2, 0.0, h, vaos):
		o.face(mat, Vector3(r.position.x, r.position.y, d / 2), Vector3(r.size.x, 0, 0), Vector3(0, r.size.y, 0), cor, r.position + Vector2(w, 0))
		if r.position.y < y1:
			var t := minf(r.end.y, y1) - r.position.y
			o.colide(Vector3(r.size.x, t, g), Vector3(r.get_center().x, r.position.y + t / 2, d / 2 - g / 2))
	o.colide(Vector3(w, y1 + fundo, g), Vector3(0, (y1 - fundo) / 2, -d / 2 + g / 2))
	for e: float in [-1.0, 1.0]:
		o.colide(Vector3(g, y1 + fundo, d), Vector3(e * (w / 2 - g / 2), (y1 - fundo) / 2, 0))
	o.colide(Vector3(w, fundo + x.piso, d), Vector3(0, (x.piso - fundo) / 2 - 0.02, 0))
	o.colide(Vector3(w, h - y1, d), Vector3(0, (h + y1) / 2, 0))
	if not cid.planta.pisos.has(x.get("reserva", "")) and x.has("reserva"):
		_rampa(x)
	f.caixa("longe", Vector3(w, h, d), Vector3(0, h / 2, 0), TIJOLO_LONGE if mat == "tijolo" else cor, 0.0, 31)
	for v in vaos:
		f.face("longe", Vector3(v[0] - v[1] / 2.0, v[2], d / 2 + 0.04), Vector3(v[1], 0, 0), Vector3(0, v[3] - v[2], 0), Color(0.13, 0.15, 0.17))

func _rampa(x: Dictionary) -> void:
	## Terreno torto na frente: um pano de cimento liga a porta à terra, subindo ou descendo.
	for v in x.vaos:
		if v[2] > 0.0:
			continue
		var comp := 2.2
		var baixo := 0.0
		for k in 4:
			var q: Vector3 = o.t * Vector3(v[0], 0, d / 2 + comp)
			baixo = cid.regiao.altura(q.x, q.z) - l.em.y + 0.02
			comp = maxf(2.2, absf(baixo - x.piso) * 2.6)
		var m: float = v[1] / 2.0 + 0.5
		var cor := LAJE.darkened(0.1)
		var a := [Vector3(v[0] - m, baixo, d / 2 + comp), Vector3(v[0] - m, x.piso, d / 2 - 0.05), Vector3(v[0] + m, x.piso, d / 2 - 0.05), Vector3(v[0] + m, baixo, d / 2 + comp)]
		o.quad("cimento", a[0], a[1], a[2], a[3], cor)
		for e in [[a[0], a[1], -1.0], [a[3], a[2], 1.0]]:
			var saia := Vector3(0, -1.6, 0)
			if e[2] < 0.0:
				o.quad("cimento", e[1] + saia, e[1], e[0], e[0] + saia, cor.darkened(0.2))
			else:
				o.quad("cimento", e[0] + saia, e[0], e[1], e[1] + saia, cor.darkened(0.2))
		var desce: float = x.piso - baixo
		var inc := atan2(desce, comp + 0.05)
		o.colide(Vector3(m * 2, 0.3, Vector2(desce, comp + 0.05).length() + 0.1), Vector3(v[0], (x.piso + baixo) / 2, d / 2 + comp / 2) - Vector3(0, cos(inc), sin(inc)) * 0.15, 0.0, inc)

func _casa_oca(x: Dictionary, nome: String) -> void:
	## Os lugares que tomaram o lote de uma casa: padaria, boteco e a casa da turma.
	var cor: Color = {"padaria": Color(0.72, 0.62, 0.46), "boteco": Color(0.42, 0.52, 0.46), "casa": Color(0.58, 0.64, 0.62)}.get(nome, Color(0.7, 0.6, 0.5))
	if x.has("cor"):  # loja nova escolhe a cor da fachada e do toldo nos dados
		cor = Color(x.cor)
	var z := d / 2
	_sapata(Vector2(w, d), 0.0)
	_chao_da_frente(0.0)
	var h: float = x.alto + x.piso + 0.35
	_oca("pintura", h, x, cor)
	for r in Lugar.furada(-w / 2, w / 2, 0.0, 0.95, x.vaos):  # barra pintada
		o.caixa("pintura", Vector3(r.size.x, r.size.y, 0.03), Vector3(r.get_center().x, r.get_center().y, z + 0.012), cor.darkened(0.42), 0.0, 17)
	o.caixa("cimento", Vector3(w + 0.02, 0.16, d + 0.5), Vector3(0, h + 0.08, 0.2), LAJE)
	h += 0.16
	if nome == "casa":  # guia rebaixada: sem ela o carro devagar para no meio-fio
		var v: Array = x.vaos[0]
		var guia: float = z + l.recuo + Vias.CALCADA + 0.12
		var q := [Vector3(v[0] - 1.6, -0.17, guia + 1.2), Vector3(v[0] - 1.6, 0.012, guia), Vector3(v[0] + 1.6, 0.012, guia), Vector3(v[0] + 1.6, -0.17, guia + 1.2)]
		o.quad("cimento", q[0], q[1], q[2], q[3], LAJE.darkened(0.08))
		var inc := atan2(0.182, 1.2)
		o.colide(Vector3(3.2, 0.3, 1.24), Vector3(v[0], -0.079, guia + 0.6) - Vector3(0, cos(inc), sin(inc)) * 0.15, 0.0, inc)
	if nome == "casa":  # sobradinho: quarto de cima com varanda, e a laje da turma
		o.peca("carga_planter_box_01", Vector3(1.85, 0.02, d / 2 + 0.35), 0.0, Vector3.ONE * 0.8)
		var fr := z - 2.4
		_corpo("tijolo", Vector3(w, 2.8, d - 2.4), Vector3(0, h, -1.2), TIJOLO)
		o.colide(Vector3(w, 2.8, d - 2.4), Vector3(0, h + 1.4, -1.2))
		_guarda_corpo(h, z, fr, cor)
		_janela(Vector3(-2.4, h + 1.5, fr), Vector3.BACK, true)
		o.peca("porta", Vector3(0.4, h, fr), 0.0, Vector3.ONE, PORTA[1])
		_janela(Vector3(2.7, h + 1.5, fr), Vector3.BACK, false, true)
		h += 2.8
		o.caixa("cimento", Vector3(w + 0.02, 0.16, d - 2.0), Vector3(0, h + 0.08, -1.1), LAJE)
		h += 0.16
		_laje(h, w, d - 2.4, -1.2, "pintura", cor, true)
		o.placa("p_mdk", Vector3(-1.0, h - 1.1, fr + 0.02), Vector3.BACK, 1.5)
	else:
		_letreiro(x.letreiro, 0.0 if nome == "padaria" else -0.4, x.alto + x.piso + 0.12, z + 0.02, 4.4)
		_toldo(0.0, z + 0.02, 2.95, w - 0.3, Color(x.toldo) if x.has("toldo") else Color(0.74, 0.30, 0.16) if nome == "padaria" else Color(0.16, 0.42, 0.28), 1.25)
		_guarda_corpo(h, z, -z, cor)
		_coisas_da_laje(h, w, d, 0.0)
		if nome == "boteco":
			o.placa("gelada", Vector3(-4.25, 1.5, z + 0.03), Vector3.BACK, 0.8)
		else:
			o.placa("fiado", Vector3(-0.45, 1.6, z + 0.03), Vector3.BACK, 0.55)
	o.peca("medidor", Vector3(w / 2 - 0.3, 0, z), 0.0)
	_quintal()

func _sapata(tam: Vector2, z: float) -> void:
	## A base desce até a terra: na ladeira ninguém fica no ar.
	var fundo: float = maxf(0.5, l.em.y - l.baixo + 0.7)
	o.caixa("cimento", Vector3(tam.x + 0.10, fundo + 0.12, tam.y + 0.10), Vector3(0, 0.12 - (fundo + 0.12) / 2, z), LAJE, 0.0, 31)
	if fundo > 1.2:
		f.caixa("longe", Vector3(tam.x, fundo, tam.y), Vector3(0, -fundo / 2, z), LAJE, 0.0, 15)

func _solido(tam: Vector3, base: Vector3) -> void:
	## Vai até embaixo da terra, para ninguém entrar por baixo na ladeira.
	var fundo: float = maxf(0.6, l.em.y - l.baixo + 0.6)
	o.colide(tam + Vector3(0, fundo, 0), base + Vector3(0, (tam.y - fundo) / 2, 0))

func _enrolar(x: float, z: float, larg: float, alto := 2.5, cor := Color(0.62, 0.63, 0.62)) -> void:
	o.caixa("tinta", Vector3(larg + 0.24, alto + 0.14, 0.05), Vector3(x, (alto + 0.14) / 2, z + 0.015), cor.darkened(0.35), 0.0, 29)
	o.face("enrolar", Vector3(x - larg / 2, 0.02, z + 0.05), Vector3(larg, 0, 0), Vector3(0, alto, 0), cor)
	o.caixa("tinta", Vector3(larg + 0.2, 0.30, 0.26), Vector3(x, alto + 0.02, z + 0.12), cor.darkened(0.25))
	f.face("longe", Vector3(x - larg / 2, 0, z + 0.06), Vector3(larg, 0, 0), Vector3(0, alto, 0), cor.darkened(0.2))

func _vitrine(x: float, z: float, larg: float, cor: Color) -> void:
	## Porta de vidro e vitrine, com o interior escuro ou aceso.
	var acesa := s.randf() < 0.55
	o.caixa("tinta", Vector3(larg + 0.2, 2.75, 0.06), Vector3(x, 1.37, z + 0.02), cor.darkened(0.45), 0.0, 29)
	for k in 2:
		var lk := larg * (0.62 if k == 0 else 0.34)
		var xk := x + (-larg * 0.19 if k == 0 else larg * 0.32)
		var y0 := 0.55 if k == 0 else 0.08
		var mat := "acesa" if acesa else "vidro"
		o.face(mat, Vector3(xk - lk / 2, y0, z + 0.07), Vector3(lk, 0, 0), Vector3(0, 2.5 - y0, 0), Color.WHITE if acesa else Color(0.12, 0.16, 0.18))
		for b: float in [-1.0, 1.0]:
			o.caixa("ferro", Vector3(0.06, 2.5 - y0, 0.08), Vector3(xk + b * lk / 2, (2.5 + y0) / 2, z + 0.08), Color(0.70, 0.70, 0.68), 0.0, 13)
	f.face("acesa" if acesa else "longe", Vector3(x - larg / 2, 0.3, z + 0.08), Vector3(larg, 0, 0), Vector3(0, 2.2, 0), Color.WHITE if acesa else Color(0.12, 0.15, 0.17))

func _toldo(x: float, z: float, y: float, larg: float, cor: Color, sai := 1.35) -> void:
	## Listrado, com a saia ondulada.
	var q := maxi(4, int(larg / 0.55))
	for k in q:
		var a := x - larg / 2 + larg * k / q
		var c := cor if k % 2 else Color(0.92, 0.90, 0.84)
		var lk := larg / q
		o.quad("tinta", Vector3(a, y - 0.42, z + sai), Vector3(a, y, z), Vector3(a + lk, y, z), Vector3(a + lk, y - 0.42, z + sai), c)
		o.quad("tinta", Vector3(a + lk, y - 0.44, z + sai), Vector3(a + lk, y - 0.02, z), Vector3(a, y - 0.02, z), Vector3(a, y - 0.44, z + sai), c.darkened(0.35))
		o.face("tinta", Vector3(a, y - 0.66, z + sai), Vector3(lk, 0, 0), Vector3(0, 0.24, 0), c)
	f.quad("longe", Vector3(x - larg / 2, y - 0.5, z + sai), Vector3(x - larg / 2, y, z), Vector3(x + larg / 2, y, z), Vector3(x + larg / 2, y - 0.5, z + sai), cor.lightened(0.2))

func _letreiro(nome: String, x: float, y: float, z: float, larg: float, topo := 0.0) -> void:
	## Cada jeito de placa tem o seu suporte (o sexto campo da folha diz qual): caixa de luz funda com
	## conduíte, neon solto da parede em espaçadores, lona amarrada pelos ilhós, acrílico de moldura fina,
	## chapa em duas barras e letra pintada direto na parede. topo > 0: a placa fica pendurada abaixo dele.
	var r: float = Obra.letreiros[nome][4]
	var q := RandomNumberGenerator.new()  # sorteio à parte: GenteLojas refaz a fachada sem passar por aqui
	q.seed = hash(nome) + int(l.n) * 31
	larg = minf(larg * q.randf_range(0.86, 1.0), 0.86 * r)  # nunca mais alta que 86 cm
	var alto: float = larg / r
	if topo > 0.0:
		y = topo - alto / 2 - q.randf_range(0.0, 0.1)
	else:
		y += q.randf_range(-0.05, 0.05)
	var c := Vector3(x, y, z)
	var aluminio := Color(0.58, 0.58, 0.56)
	var escuro := Color(0.12, 0.12, 0.13)
	var hx := larg / 2
	var hy := alto / 2
	match Obra.jeito(nome):
		"pintada":
			o.placa(nome, c + Vector3(0, 0, 0.012), Vector3.BACK, larg)
		"lona":
			o.placa(nome, c + Vector3(0, 0, 0.05), Vector3.BACK, larg)
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:  # corda do ilhós até o gancho na parede
					var p := c + Vector3(sx * (hx - 0.05), sy * (hy - 0.05), 0.05)
					o.vara("ferro", p, p + Vector3(sx * 0.16, sy * 0.05, -0.05), 0.012, Color(0.78, 0.74, 0.62))
		"caixa":
			o.caixa("ferro", Vector3(larg + 0.04, alto + 0.04, 0.24), c + Vector3(0, 0, 0.12), aluminio, 0.0, 61)
			o.placa(nome, c + Vector3(0, 0, 0.245), Vector3.BACK, larg)
			var p := c + Vector3(hx - 0.2, -hy, 0.08)  # conduíte da luz descendo pela parede
			o.vara("ferro", p, p + Vector3(0, -0.35, -0.05), 0.035, Color(0.7, 0.7, 0.68))
			o.vara("ferro", p + Vector3(0, -0.35, -0.05), p + Vector3(0.55, -0.35, -0.05), 0.035, Color(0.7, 0.7, 0.68))
		"neon":
			o.caixa("ferro", Vector3(larg, alto, 0.03), c + Vector3(0, 0, 0.11), escuro, 0.0, 63)
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:  # espaçador
					o.caixa("ferro", Vector3(0.04, 0.04, 0.1), c + Vector3(sx * (hx - 0.12), sy * (hy - 0.1), 0.05), aluminio)
			o.placa(nome, c + Vector3(0, 0, 0.127), Vector3.BACK, larg)
			o.caixa("tinta", Vector3(0.26, 0.18, 0.12), c + Vector3(hx + 0.25, hy - 0.1, 0.06), Color(0.42, 0.44, 0.42))  # transformador
			o.vara("ferro", c + Vector3(hx - 0.05, hy - 0.2, 0.1), c + Vector3(hx + 0.13, hy - 0.12, 0.08), 0.015, escuro)
		"acrilico":
			o.caixa("ferro", Vector3(larg + 0.05, alto + 0.05, 0.05), c + Vector3(0, 0, 0.025), aluminio, 0.0, 61)
			o.placa(nome, c + Vector3(0, 0, 0.053), Vector3.BACK, larg)
		"chapa":
			for sx: float in [-0.33, 0.33]:  # as duas barras chumbadas
				o.caixa("ferro", Vector3(0.05, alto + 0.3, 0.05), c + Vector3(sx * larg, 0, 0.03), Color(0.30, 0.22, 0.18))
			o.caixa("ferro", Vector3(larg, alto, 0.02), c + Vector3(0, 0, 0.065), escuro, 0.0, 63)
			o.placa(nome, c + Vector3(0, 0, 0.078), Vector3.BACK, larg)
		_:
			o.caixa("ferro", Vector3(larg + 0.1, alto + 0.1, 0.12), c + Vector3(0, 0, 0.06), Color(0.25, 0.25, 0.26), 0.0, 61)
			o.placa(nome, c + Vector3(0, 0, 0.125), Vector3.BACK, larg)
	f.face("longe", Vector3(x - hx, y - hy, z + 0.12), Vector3(larg, 0, 0), Vector3(0, alto, 0), Color(0.70, 0.42, 0.26))

func _cartaz(x: float, y: float, z: float, n: Vector3, larg := 0.0) -> void:
	## Papel colado na parede: cartaz de poste ou lambe-lambe já rasgado.
	var nome: String = _um(CARTAZ)
	var r: float = Obra.letreiros[nome][4]
	var a := larg if larg > 0.0 else (s.randf_range(1.1, 1.6) if nome.begins_with("c_lambe") else s.randf_range(0.42, 0.58))
	o.placa(nome, Vector3(x, y, z) + n * 0.012, n, a, Color(0.86, 0.84, 0.80))
	if s.randf() < 0.35 and not nome.begins_with("c_lambe"):  # outro do lado, colado torto por cima
		var u := Vector3.UP.cross(n)
		o.placa(_um(CARTAZ), Vector3(x, y + s.randf_range(-0.1, 0.1), z) + n * 0.016 + u * a * 0.8, n, a * s.randf_range(0.9, 1.1), Color(0.80, 0.78, 0.74))

func _picho(x: float, y: float, z: float, n: Vector3, larg: float) -> void:
	var nome: String = _um(PICHO)
	var r: float = Obra.letreiros[nome][4]
	var a := minf(larg, 1.7 * r)
	o.placa(nome, Vector3(x, y, z) + n * 0.015, n, a, Color(0.78, 0.77, 0.74))

func _muro(a: Vector3, b: Vector3, alto: float, mat: String, cor: Color, picho := false) -> void:
	## Muro entre dois pontos, com rufo em cima.
	var v := b - a
	var comp := v.length()
	if comp < 0.4:
		return
	var g := atan2(-v.z, v.x)
	var m := (a + b) / 2
	var fundo: float = maxf(0.5, l.em.y - l.baixo + 0.5)
	o.caixa(mat, Vector3(comp, alto + fundo, 0.16), m + Vector3(0, (alto - fundo) / 2, 0), cor, g, 15)
	o.caixa("cimento", Vector3(comp + 0.04, 0.09, 0.26), m + Vector3(0, alto + 0.04, 0), LAJE, g)
	o.colide(Vector3(comp, alto + fundo, 0.16), m + Vector3(0, (alto - fundo) / 2, 0), g)
	f.caixa("longe", Vector3(comp, alto, 0.16), m + Vector3(0, alto / 2, 0), TIJOLO_LONGE if mat == "tijolo" else cor, g, 31)
	if picho:
		var n := Vector3(sin(g), 0, cos(g))
		if s.randf() < 0.3 and alto > 1.6:
			_cartaz(m.x + n.x * 0.08, alto * 0.55, m.z + n.z * 0.08, n)
		else:
			_picho(m.x + n.x * 0.08, alto * 0.5, m.z + n.z * 0.08, n, minf(comp * 0.8, 3.6))

func _coisas_da_laje(h: float, lw: float, ld: float, z: float, cheia := true) -> void:
	## Caixa d'água, antena, varal e ferro de espera: laje nunca está pronta.
	o.peca("caixa_dagua", Vector3(s.randf_range(-lw * 0.28, lw * 0.28), h, z - ld * 0.22), s.randf() * TAU, Vector3.ONE * s.randf_range(0.9, 1.15))
	if s.randf() < 0.6:
		o.peca("parabolica", Vector3(s.randf_range(-lw * 0.36, lw * 0.36), h, z + ld * 0.22), s.randf_range(-0.6, 0.6))
	if s.randf() < 0.45:
		o.peca("antena", Vector3(lw * 0.36 * _um([-1.0, 1.0]), h, z), s.randf() * TAU)
	if cheia and lw > 5.0 and s.randf() < 0.5:
		o.peca("varal", Vector3(0, h, z + s.randf_range(0.0, ld * 0.12)), s.randf_range(-0.2, 0.2))

# ---------- quebrada ----------

func _quebrada() -> void:
	var morro: bool = l.bairro == "Morro"
	var loja: bool = not morro and s.randf() < (0.34 if l.rua_e or l.rua_d else 0.17) and w > 5.6
	var igreja: bool = not morro and not loja and w > 7.0 and s.randf() < 0.025
	if igreja:
		_igreja()
		return
	var patio := 0.0
	if not morro and not loja and d > 9.6 and s.randf() < 0.42:
		patio = s.randf_range(2.4, 3.0)
	var ld := d - patio
	var z := -patio / 2
	var andares := 1 + int(s.randf() < 0.68) + int(s.randf() < (0.30 if morro else 0.16))
	var pinta: Color = _tom(_um(REBOCO))
	var pele: String = _um(["pintura", "pintura", "gasto"])
	var cru := s.randf() < (0.55 if morro else 0.24)
	var h := 0.12
	_sapata(Vector2(w, ld), z)
	_chao_da_frente(patio)
	var recua := 0.0
	var topo_w := w
	for a in andares:
		var pe_ := s.randf_range(2.75, 3.0) if a or not loja else 3.15
		if a > 0 and s.randf() < 0.30:
			recua = s.randf_range(0.6, 2.2)   # varanda na laje de baixo
		var mat := "tijolo" if cru or (a > 0 and s.randf() < 0.45) else pele
		var cor := TIJOLO if mat == "tijolo" else pinta
		var frente := z + ld / 2 - recua
		var prof := ld - recua
		_corpo(mat, Vector3(w, pe_, prof), Vector3(0, h, z - recua / 2), cor)
		if mat != "tijolo" and a == 0 and s.randf() < 0.5:  # barra pintada
			o.caixa("pintura", Vector3(w + 0.03, 0.9, 0.03), Vector3(0, h + 0.45, frente + 0.01), pinta.darkened(0.35), 0.0, 17)
		if a == 0:
			if loja:
				_loja_da_vila(frente, pinta)
			else:
				_terreo(frente)
		else:
			_fila(h + 1.55, frente, Vector3.BACK, w, 2.9, 0.0, false, false)
			if recua > 1.0:
				_guarda_corpo(h, z + ld / 2, frente, pinta if not cru else Color(0.75, 0.75, 0.72))
			elif s.randf() < 0.18:
				_sacada(Vector3(0, h, frente), w * 0.55, pinta)
		if l.tras > 1.0:
			_fila(h + 1.55, d / 2, Vector3.FORWARD, w, 3.4)
		if l.vao_d > 0.9 or l.rua_d:
			_fila(h + 1.55, w / 2, Vector3.RIGHT, ld * 0.8, 3.6, -z, false, a == 0)
		if l.vao_e > 0.9 or l.rua_e:
			_fila(h + 1.55, w / 2, Vector3.LEFT, ld * 0.8, 3.6, z, false, a == 0)
		h += pe_
		# laje com beiral
		var bx := 0.34 if minf(l.vao_e, l.vao_d) > 0.9 else 0.02
		o.caixa("cimento", Vector3(w + bx, 0.16, prof + 0.55), Vector3(0, h + 0.08, z - recua / 2 + 0.2), LAJE)
		f.caixa("longe", Vector3(w + bx, 0.16, prof + 0.55), Vector3(0, h + 0.08, z - recua / 2 + 0.2), LAJE, 0.0, 31)
		h += 0.16
	topo_w = w
	var td := ld - recua
	var tz := z - recua / 2
	_solido(Vector3(w, h, ld), Vector3(0, 0, z))
	var r := s.randf()
	if r < 0.17:
		_agua_furtada(h, topo_w, td, tz, _um(["telha", "zinco", "zinco"]))
	else:
		_laje(h, topo_w, td, tz, pele, pinta, cru)
	if s.randf() < 0.85:
		o.peca("medidor", Vector3(w / 2 - 0.35, 0, z + ld / 2), 0.0)
	if not morro and l.vao_d >= 1.0 and andares > 1 and s.randf() < 0.75:
		_escada_de_fora(1.0, z, ld)
	elif not morro and l.vao_e >= 1.0 and andares > 1 and s.randf() < 0.75:
		_escada_de_fora(-1.0, z, ld)
	if patio > 0.0:
		_patio(patio, pinta)
	_quintal()
	if (l.vao_d > 2.0 or l.rua_d) and s.randf() < 0.4:
		_picho(w / 2, 1.3, z, Vector3.RIGHT, minf(ld * 0.5, 3.0))
	elif (l.vao_e > 2.0 or l.rua_e) and s.randf() < 0.4:
		_picho(-w / 2, 1.3, z, Vector3.LEFT, minf(ld * 0.5, 3.0))
	elif (l.vao_d > 1.0 or l.rua_d) and s.randf() < 0.3:
		_cartaz(w / 2, s.randf_range(1.4, 1.8), z + s.randf_range(-ld * 0.3, ld * 0.3), Vector3.RIGHT)

func _chao_da_frente(patio: float) -> void:
	## O recuo entre a casa e a calçada é cimentado, no nível dela.
	if l.bairro == "Morro":  # soleira
		o.caixa("cimento", Vector3(1.6, 1.2, 1.0), Vector3(-w * 0.08, -0.56, d / 2 + 0.45), LAJE.lightened(0.05), 0.0, 29)
		o.colide(Vector3(1.6, 1.2, 1.0), Vector3(-w * 0.08, -0.56, d / 2 + 0.45))
		return
	var r: float = l.recuo + patio + 0.25
	var g := _grosso()
	o.caixa("cimento", Vector3(w, g, r), Vector3(0, 0.01 - g / 2, d / 2 - patio + r / 2 - 0.05), LAJE.lightened(0.05), 0.0, 29)
	o.colide(Vector3(w, g, r), Vector3(0, 0.01 - g / 2, d / 2 - patio + r / 2 - 0.05))

func _grosso() -> float:
	## Quanto o chão da frente desce: na ladeira, a ponta de baixo tem de chegar à calçada.
	return clampf(l.em.y - l.baixo + 0.6, 0.9, 5.0)

func _terreo(z: float) -> void:
	## Porta, janela com grade e, na casa larga, garagem.
	var porta := -w * 0.05
	if w > 7.2 and s.randf() < 0.45:
		_enrolar(w * 0.24, z, 2.5, 2.3, _um([Color(0.62, 0.63, 0.62), Color(0.42, 0.52, 0.60), Color(0.58, 0.40, 0.34)]))
		porta = -w * 0.12
	elif w > 5.0:
		_janela(Vector3(w * 0.27, 1.65, z), Vector3.BACK, false, s.randf() < 0.75)
	o.peca("porta", Vector3(porta, 0.12, z), 0.0, Vector3.ONE, _um(PORTA))
	f.face("longe", Vector3(porta - 0.5, 0.1, z + 0.05), Vector3(1, 0, 0), Vector3(0, 2.1, 0), Color(0.34, 0.24, 0.18))
	if w > 4.4:
		_janela(Vector3(-w * 0.33, 1.65, z), Vector3.BACK, false, s.randf() < 0.75)
	if s.randf() < 0.45:  # pingadeira de telha em cima da porta
		o.quad("telha", Vector3(porta - 0.9, 2.42, z + 0.85), Vector3(porta - 0.9, 2.75, z), Vector3(porta + 0.9, 2.75, z), Vector3(porta + 0.9, 2.42, z + 0.85))
		o.quad("madeira", Vector3(porta + 0.9, 2.40, z + 0.85), Vector3(porta + 0.9, 2.73, z), Vector3(porta - 0.9, 2.73, z), Vector3(porta - 0.9, 2.40, z + 0.85))

func _loja_da_vila(z: float, pinta: Color) -> void:
	var nome: String = LOJAS_VILA[(l.n * 5) % LOJAS_VILA.size()]
	var boteco := nome.begins_with("BOTECO") or nome.begins_with("BAR DO")
	var alto := 2.45
	if boteco or s.randf() < 0.4:  # porta aberta: fundo escuro, balcão e prateleira
		var lb := w * 0.60
		var x := -w * 0.12
		o.caixa("tinta", Vector3(lb + 0.2, alto + 0.1, 0.05), Vector3(x, alto / 2, z + 0.015), pinta.darkened(0.4), 0.0, 29)
		o.face("acesa" if s.randf() < 0.7 else "tinta", Vector3(x - lb / 2, 0.1, z + 0.045), Vector3(lb, 0, 0), Vector3(0, alto - 0.1, 0), Color(0.42, 0.36, 0.30))
		o.caixa("madeira", Vector3(lb * 0.86, 1.0, 0.45), Vector3(x, 0.6, z + 0.25), Color(0.44, 0.27, 0.17))
		o.caixa("cimento", Vector3(lb * 0.9, 0.06, 0.6), Vector3(x, 1.12, z + 0.28), Color(0.72, 0.70, 0.66))
		o.colide(Vector3(lb * 0.86, 1.1, 0.5), Vector3(x, 0.55, z + 0.25))
		for k in 5:
			o.cilindro("vidro", 0.05, 0.03, 0.26, Vector3(x - lb * 0.3 + k * 0.22, 1.15, z + 0.25), [Color(0.35, 0.20, 0.08), Color(0.12, 0.32, 0.14)][k % 2], 6)
		o.placa(_um(["fiado", "gelada"]), Vector3(w * 0.36, 1.55, z + 0.03), Vector3.BACK, minf(0.95, w * 0.17))
		f.face("longe", Vector3(x - lb / 2, 0.1, z + 0.05), Vector3(lb, 0, 0), Vector3(0, alto, 0), Color(0.12, 0.10, 0.09))
	else:
		_enrolar(-w * 0.22, z, w * 0.40, alto, Color(0.60, 0.62, 0.62))
		_vitrine(w * 0.24, z, w * 0.34, pinta)
	_letreiro(nome, 0.0, 0.0, z, minf(w * 0.72, 4.6), 3.2)
	if s.randf() < 0.45:
		_cartaz(-w * 0.43, s.randf_range(1.3, 1.7), z, Vector3.BACK)
	if s.randf() < 0.55 and w > 6.0:
		_toldo(0.0, z, 2.62, w * 0.9, _um([Color(0.70, 0.18, 0.14), Color(0.14, 0.38, 0.55), Color(0.16, 0.44, 0.28), Color(0.82, 0.52, 0.12)]), 1.2)

func _guarda_corpo(h: float, z1: float, z0: float, cor: Color) -> void:
	## Mureta da varanda feita em cima da laje.
	o.caixa("pintura", Vector3(w - 0.1, 0.95, 0.12), Vector3(0, h + 0.47, z1 - 0.1), cor)
	for x: float in [-1.0, 1.0]:
		o.caixa("pintura", Vector3(0.12, 0.95, z1 - z0), Vector3(x * (w / 2 - 0.08), h + 0.47, (z0 + z1) / 2), cor)

func _sacada(p: Vector3, larg: float, cor: Color) -> void:
	o.caixa("cimento", Vector3(larg, 0.14, 0.95), p + Vector3(0, 0.02, 0.47), LAJE)
	if s.randf() < 0.5:
		o.caixa("pintura", Vector3(larg, 0.9, 0.09), p + Vector3(0, 0.5, 0.9), cor.lightened(0.1))
	else:
		o.peca("portao", p + Vector3(0, 0.05, 0.9), 0.0, Vector3(larg, 0.52, 1), Color(0.3, 0.3, 0.32))
	for x: float in [-1.0, 1.0]:
		o.caixa("pintura", Vector3(0.08, 0.9, 0.9), p + Vector3(x * larg / 2, 0.5, 0.47), cor.lightened(0.1))

func _laje(h: float, lw: float, ld: float, z: float, pele: String, pinta: Color, cru: bool) -> void:
	for x: float in [-1.0, 1.0]:
		for k in 3:
			if s.randf() < 0.8:
				o.peca("vergalhao", Vector3(x * (lw / 2 - 0.18), h, z + ld / 2 - 0.2 - k * (ld - 0.4) / 2), s.randf_range(-0.2, 0.2), Vector3(1, s.randf_range(0.7, 1.2), 1))
	var r := s.randf()
	if r < 0.42:  # mureta
		var mat := "tijolo" if cru or s.randf() < 0.5 else pele
		var cor := TIJOLO if mat == "tijolo" else pinta
		var hm := s.randf_range(0.55, 1.0)
		o.caixa(mat, Vector3(lw - 0.3, hm, 0.13), Vector3(0, h + hm / 2, z + ld / 2 - 0.12), cor, 0.0, 31)
		for x: float in [-1.0, 1.0]:
			o.caixa(mat, Vector3(0.13, hm, ld - 0.3), Vector3(x * (lw / 2 - 0.12), h + hm / 2, z), cor, 0.0, 31)
		f.caixa("longe", Vector3(lw, hm, ld), Vector3(0, h + hm / 2, z), TIJOLO_LONGE if mat == "tijolo" else cor, 0.0, 15)
	elif r < 0.72 and lw > 4.6:  # puxadinho
		var pw := lw * s.randf_range(0.42, 0.62)
		var pd := ld * s.randf_range(0.36, 0.5)
		var px: float = (lw - pw) / 2 * _um([-1.0, 1.0])
		var pz := z - (ld - pd) / 2
		_corpo("tijolo", Vector3(pw, 2.3, pd), Vector3(px, h, pz), TIJOLO)
		o.quad("zinco", Vector3(px - pw / 2 - 0.2, h + 2.25, pz + pd / 2 + 0.5), Vector3(px - pw / 2 - 0.2, h + 2.75, pz - pd / 2 - 0.1), Vector3(px + pw / 2 + 0.2, h + 2.75, pz - pd / 2 - 0.1), Vector3(px + pw / 2 + 0.2, h + 2.25, pz + pd / 2 + 0.5), Color(0.62, 0.62, 0.60))
		o.quad("zinco", Vector3(px + pw / 2 + 0.2, h + 2.2, pz + pd / 2 + 0.5), Vector3(px + pw / 2 + 0.2, h + 2.7, pz - pd / 2 - 0.1), Vector3(px - pw / 2 - 0.2, h + 2.7, pz - pd / 2 - 0.1), Vector3(px - pw / 2 - 0.2, h + 2.2, pz + pd / 2 + 0.5), Color(0.40, 0.40, 0.40))
		_janela(Vector3(px + pw * 0.2, h + 1.35, pz + pd / 2), Vector3.BACK)
		o.peca("porta", Vector3(px - pw * 0.22, h, pz + pd / 2), 0.0, Vector3(0.85, 0.95, 1), _um(PORTA))
		o.peca("varal", Vector3(-px * 0.4, h, z + ld * 0.24), 0.1)
		if s.randf() < 0.5:
			o.peca("parabolica", Vector3(-px * 1.2, h, z + ld * 0.36), s.randf_range(-0.5, 0.5))
		o.peca("caixa_dagua", Vector3(-signf(px) * (lw / 2 - 1.0), h, pz), s.randf() * TAU)
		return
	_coisas_da_laje(h, lw, ld, z)

func _agua_furtada(h: float, lw: float, ld: float, z: float, mat: String) -> void:
	## Telhado de duas águas, com a empena de tijolo.
	var alto := lw * 0.17 if mat == "telha" else lw * 0.11
	var cor: Color = Color.WHITE if mat == "telha" else _um([Color(0.46, 0.46, 0.44), Color(0.42, 0.34, 0.29), Color(0.38, 0.42, 0.45)])
	_duas_aguas(Vector3(0, h, z), lw + 0.5, ld + 0.7, alto, mat, cor)
	for e: float in [1.0, -1.0]:
		var zz := z + e * ld / 2
		var a := Vector3(-lw / 2 * e, h, zz)
		var b := Vector3(lw / 2 * e, h, zz)
		o.quad("tijolo", a, Vector3(0, h + alto * 0.94, zz), b, b, TIJOLO)

func _duas_aguas(p: Vector3, lw: float, ld: float, alto: float, mat: String, cor: Color) -> void:
	## Cumeeira de frente para trás. Grosso, para não parecer papel.
	var longe_ := TELHA_LONGE if mat == "telha" else cor
	for e: float in [-1.0, 1.0]:
		var a := p + Vector3(e * lw / 2, -0.05, e * ld / 2)
		var b := p + Vector3(0, alto, e * ld / 2)
		var c := p + Vector3(0, alto, -e * ld / 2)
		var q := p + Vector3(e * lw / 2, -0.05, -e * ld / 2)
		var n := Vector2(a.distance_to(b), ld)
		o.quad(mat, a, b, c, q, cor, [Vector2(0, 0), Vector2(0, -n.x), Vector2(n.y, -n.x), Vector2(n.y, 0)])
		f.quad("longe", a, b, c, q, longe_)
		var baixo := Vector3(0, -0.12, 0)
		o.quad("madeira", q + baixo, c + baixo, b + baixo, a + baixo, Color(0.40, 0.28, 0.18))
		o.quad("madeira", a + baixo, a, q, q + baixo, Color(0.50, 0.38, 0.26))
		o.quad("madeira", (b + baixo) if e > 0 else (a + baixo), b if e > 0 else a, a if e > 0 else b, (a + baixo) if e > 0 else (b + baixo), Color(0.50, 0.38, 0.26))
		o.quad("madeira", (q + baixo) if e > 0 else (c + baixo), q if e > 0 else c, c if e > 0 else q, (c + baixo) if e > 0 else (q + baixo), Color(0.50, 0.38, 0.26))
	if mat == "telha":
		o.vara("telha", p + Vector3(0, alto + 0.02, ld / 2), p + Vector3(0, alto + 0.02, -ld / 2), 0.22)

func _quatro_aguas(p: Vector3, lw: float, ld: float, alto: float) -> void:
	var k := minf(lw, ld) * 0.5
	var a := p + Vector3(-lw / 2, 0, ld / 2)
	var b := p + Vector3(lw / 2, 0, ld / 2)
	var c := p + Vector3(lw / 2, 0, -ld / 2)
	var q := p + Vector3(-lw / 2, 0, -ld / 2)
	var e := p + (Vector3(-lw / 2 + k, alto, 0) if lw > ld else Vector3(0, alto, ld / 2 - k))
	var g := p + (Vector3(lw / 2 - k, alto, 0) if lw > ld else Vector3(0, alto, -ld / 2 + k))
	for x: Obra in [o, f]:
		var m := "telha" if x == o else "longe"
		var cor := Color.WHITE if x == o else TELHA_LONGE
		if lw > ld:
			x.quad(m, a, e, g, b, cor)
			x.quad(m, c, g, e, q, cor)
			x.quad(m, b, g, c, c, cor)
			x.quad(m, q, e, a, a, cor)
		else:
			x.quad(m, b, e, g, c, cor)
			x.quad(m, q, g, e, a, cor)
			x.quad(m, a, e, b, b, cor)
			x.quad(m, c, g, q, q, cor)
	o.face("madeira", q + Vector3(0, -0.02, 0), Vector3(lw, 0, 0), Vector3(0, 0, ld), Color(0.46, 0.34, 0.23))
	o.caixa("madeira", Vector3(lw + 0.04, 0.16, ld + 0.04), p + Vector3(0, -0.08, 0), Color(0.56, 0.44, 0.32), 0.0, 15)
	o.vara("telha", e, g, 0.24)

func _escada_de_fora(lado: float, z: float, ld: float) -> void:
	## Sobe encostada na parede do lado, da frente para trás.
	var x := lado * (w / 2 + 0.48)
	var alto := 3.1
	var comp := minf(ld * 0.8, 4.4)
	var z0 := z + ld / 2 - 0.4
	for k in 13:
		o.caixa("cimento", Vector3(0.85, 0.26, comp / 13 + 0.04), Vector3(x, (k + 0.5) * alto / 13, z0 - (k + 0.5) * comp / 13), LAJE.lightened(0.06))
	o.colide(Vector3(0.9, 0.2, sqrt(comp * comp + alto * alto)), Vector3(x, alto / 2 - 0.02, z0 - comp / 2), 0.0, atan2(alto, comp))
	o.vara("ferro", Vector3(x + lado * 0.4, 0.95, z0), Vector3(x + lado * 0.4, alto + 0.95, z0 - comp), 0.05, Pecas3D.FERRO)
	for k in 4:
		var q := (k + 0.3) / 4.0
		o.vara("ferro", Vector3(x + lado * 0.4, alto * q, z0 - comp * q), Vector3(x + lado * 0.4, alto * q + 0.95, z0 - comp * q), 0.035, Pecas3D.FERRO)

func _patio(fundo: float, pinta: Color) -> void:
	## Muro na frente, portão, e o que cabe no pátio.
	var z := d / 2 - 0.12
	var vao := minf(2.6, w * 0.36)
	var x: float = _um([-1.0, 1.0]) * (w / 2 - vao / 2 - 0.25)
	var mat: String = _um(["tijolo", "pintura", "gasto", "gasto"])
	var cor: Color = TIJOLO if mat == "tijolo" else (_um([pinta, Color(0.72, 0.68, 0.62), _tom(_um(REBOCO))]))
	var alto := s.randf_range(1.5, 2.1)
	_muro(Vector3(-w / 2, 0, z), Vector3(x - vao / 2, 0, z), alto, mat, cor, x > 0.0 and s.randf() < 0.55)
	_muro(Vector3(x + vao / 2, 0, z), Vector3(w / 2, 0, z), alto, mat, cor, x < 0.0 and s.randf() < 0.55)
	o.peca("portao", Vector3(x, 0, z), 0.0, Vector3(vao, 1, 1), _um([Color(0.30, 0.32, 0.36), Color(0.42, 0.44, 0.44), Color(0.22, 0.34, 0.46), Color(0.46, 0.26, 0.20)]))
	o.colide(Vector3(vao, 1.9, 0.08), Vector3(x, 0.95, z))
	for e: float in [-1.0, 1.0]:
		o.caixa(mat, Vector3(0.12, alto, fundo - 0.2), Vector3(e * (w / 2 - 0.06), alto / 2, z - fundo / 2), cor, 0.0, 31)
	if s.randf() < 0.5:
		o.peca("carga_plastic_monobloc_chair_01", Vector3(-x * 0.8, 0.02, z - fundo * 0.6), s.randf() * TAU)
	elif s.randf() < 0.5:
		o.peca("moita", Vector3(-x, 0, z - 0.6), 0.0, Vector3.ONE * 1.3)

func _quintal() -> void:
	## Atrás da casa: muro do fundo, roupa no varal e tralha.
	if l.tras < 2.0 or l.bairro == "Morro" and s.randf() < 0.75:
		return
	var t: float = l.tras - 0.15
	var z0 := -d / 2
	var y: float = l.alto_tras - l.em.y
	if absf(y) > 1.6:
		return
	var mat: String = _um(["tijolo", "tijolo", "gasto", "cimento"])
	var cor: Color = TIJOLO if mat == "tijolo" else Color(0.68, 0.65, 0.60)
	var hm := s.randf_range(1.5, 2.0) + y
	_muro(Vector3(w / 2, 0, z0 - t), Vector3(-w / 2, 0, z0 - t), hm, mat, cor)
	if s.randf() < 0.75:
		_muro(Vector3(-w / 2 + 0.05, 0, z0 - t), Vector3(-w / 2 + 0.05, 0, z0), hm, mat, cor)
	if s.randf() < 0.35:
		_muro(Vector3(w / 2 - 0.05, 0, z0), Vector3(w / 2 - 0.05, 0, z0 - t), hm, mat, cor)
	var chao := y - 0.02
	var r := s.randf()
	if t > 3.4 and r < 0.35:  # edícula
		var pw := w * 0.5
		_corpo("tijolo", Vector3(pw, 2.4, 2.2), Vector3(-w / 4, chao, z0 - t + 1.25), TIJOLO)
		o.caixa("zinco", Vector3(pw + 0.4, 0.07, 2.9), Vector3(-w / 4, chao + 2.45, z0 - t + 1.45), Color(0.58, 0.58, 0.56))
		o.colide(Vector3(pw, 2.5, 2.2), Vector3(-w / 4, chao + 1.2, z0 - t + 1.25))
		o.peca("porta", Vector3(-w / 4, chao, z0 - t + 2.35), 0.0, Vector3(0.85, 0.95, 1), _um(PORTA))
	elif r < 0.75 and w > 4.0:
		o.peca("varal", Vector3(0, chao, z0 - t * 0.5), s.randf_range(-0.2, 0.2))
	if s.randf() < 0.5:
		o.peca("carga_" + ("blocos" if s.randf() < 0.5 else "tabuas"), Vector3(w * 0.3, chao, z0 - t * 0.7), s.randf() * TAU, Vector3.ONE * 1.6)
	if s.randf() < 0.35:
		o.peca("carga_old_tyre", Vector3(-w * 0.3, chao + 0.10, z0 - 0.9), 0.0, Vector3(1, 1, 1))

func _igreja() -> void:
	var cor := Color(0.72, 0.70, 0.64)
	_sapata(Vector2(w, d), 0.0)
	_chao_da_frente(0.0)
	_corpo("pintura", Vector3(w, 4.4, d), Vector3(0, 0.12, 0), cor)
	_solido(Vector3(w, 4.5, d), Vector3.ZERO)
	var alto := w * 0.34
	_duas_aguas(Vector3(0, 4.52, -0.15), w + 0.4, d + 0.1, alto, "telha", Color.WHITE)
	var z := d / 2
	o.quad("pintura", Vector3(-w / 2, 4.5, z), Vector3(0, 4.7 + alto, z), Vector3(w / 2, 4.5, z), Vector3(w / 2, 4.5, z), cor)
	f.quad("longe", Vector3(-w / 2, 4.5, z), Vector3(0, 4.7 + alto, z), Vector3(w / 2, 4.5, z), Vector3(w / 2, 4.5, z), cor)
	o.caixa("tinta", Vector3(0.12, 1.3, 0.12), Vector3(0, 5.5 + alto, z - 0.1), Color(0.3, 0.3, 0.32))
	o.caixa("tinta", Vector3(0.7, 0.12, 0.12), Vector3(0, 5.75 + alto, z - 0.1), Color(0.3, 0.3, 0.32))
	o.caixa("madeira", Vector3(1.7, 2.5, 0.10), Vector3(0, 1.37, z + 0.03), Color(0.46, 0.28, 0.17))
	o.caixa("tinta", Vector3(0.04, 2.4, 0.02), Vector3(0, 1.37, z + 0.09), Color(0.15, 0.1, 0.08))
	_letreiro("IGREJA DA PAZ", 0.0, 3.25, z, minf(w * 0.7, 4.0))
	for x in [-w * 0.34, w * 0.34]:
		_janela(Vector3(x, 1.9, z), Vector3.BACK)
	_quintal()

# ---------- centro ----------

func _centro() -> void:
	var cor: Color = _tom(_um(PREDIO))
	var mat: String = _um(["pintura", "pintura", "gasto", "pastilha", "tijolo"])
	if mat == "tijolo":
		cor = Color(0.95, 0.88, 0.84)
	var a := s.randi_range(2, 5)
	if w < 9.0:
		a = s.randi_range(2, 3)
	elif s.randf() < 0.14:
		a = s.randi_range(6, 8)
	var claro := Color(0.68, 0.65, 0.59)
	var h0 := 3.7
	var h := h0 + a * 3.05
	if not l.has("oca"):  # quem se entra já está no piso do largo, e a base taparia o chão de dentro
		_sapata(Vector2(w, d), 0.0)
	_chao_da_frente(0.0)
	if l.has("oca"):
		_oca(mat, h, cid.interiores[l.oca], cor)
		_loja_oca(h0, cor)
	else:
		_corpo(mat, Vector3(w, h, d), Vector3.ZERO, cor)
		_solido(Vector3(w, h, d), Vector3.ZERO)
		_lojas(LOJAS_CENTRO, h0, cor)
	var z := d / 2
	var tipo := s.randi() % 4
	if w < 9.0:
		tipo = [0, 3][s.randi() % 2]
	for k in a:
		var y := h0 + k * 3.05
		match tipo:
			0:  # moldura e peitoril, um por um
				_fila(y + 1.55, z, Vector3.BACK, w - 0.8, 2.7, 0.0, w > 12.0)
			1:  # janela corrida, moderna de setenta
				_corrida(y + 1.55, z, w - 1.0, claro)
			2:  # sacada em metade dos vãos
				var q := maxi(2, int((w - 0.8) / 3.6))
				for i in q:
					var x := (i + 0.5) * (w - 0.8) / q - (w - 0.8) / 2
					if (i + k) % 2 == 0 or q == 2:
						_sacada(Vector3(x, y, z), 2.7, cor)
						o.peca("porta", Vector3(x - 0.6, y + 0.05, z), 0.0, Vector3(1.1, 1, 1), Color(0.86, 0.84, 0.78))
						_janela(Vector3(x + 0.62, y + 1.6, z), Vector3.BACK)
					else:
						_janela(Vector3(x, y + 1.55, z), Vector3.BACK, true)
			_:  # janela alta com friso
				_fila(y + 1.6, z, Vector3.BACK, w - 0.8, 2.2)
				o.caixa("pintura", Vector3(w + 0.16, 0.20, 0.16), Vector3(0, y + 0.02, z + 0.02), claro)
		if s.randf() < 0.5:
			o.peca("ar", Vector3(s.randf_range(-w * 0.4, w * 0.4), y + 0.55, z), 0.0)
		if l.tras > 1.0:
			_fila(y + 1.55, z, Vector3.FORWARD, w, 4.2)
			if s.randf() < 0.6:
				o.peca("ar", Vector3(s.randf_range(-w * 0.4, w * 0.4), y + 0.6, -z), PI)
		if l.vao_d >= 2.0 or l.rua_d:
			_fila(y + 1.55, w / 2, Vector3.RIGHT, d, 3.3)
		if l.vao_e >= 2.0 or l.rua_e:
			_fila(y + 1.55, w / 2, Vector3.LEFT, d, 3.3)
	for x in ([-1.0, 1.0] if tipo != 1 else []):  # pilastra
		o.caixa("pintura", Vector3(0.45, h - h0, 0.14), Vector3(x * (w / 2 - 0.22), h0 + (h - h0) / 2, z + 0.05), claro, 0.0, 13)
	# cornija e platibanda
	o.caixa("pintura", Vector3(w + 0.10, 0.28, d + 0.5), Vector3(0, h + 0.05, 0.12), claro)
	f.caixa("longe", Vector3(w + 0.10, 0.28, d + 0.5), Vector3(0, h + 0.05, 0.12), claro, 0.0, 31)
	_topo_de_predio(h + 0.19, cor, mat, a > 4)
	if a >= 2 and (l.vao_d >= 1.0 or l.vao_e >= 1.0) and s.randf() < 0.5:  # propaganda desbotada na empena
		var e := 1.0 if l.vao_d >= l.vao_e else -1.0
		if not (l.rua_d if e > 0 else l.rua_e) and (l.vao_d if e > 0 else l.vao_e) < 2.0:
			o.placa(_um(["show", "horta", "PROMOÇÃO FINAL: SOBREVIVA"]), Vector3(e * (w / 2 + 0.02), h - 2.6, 0), Vector3(e, 0, 0), d * 0.55, Color(0.78, 0.74, 0.68))
	_quintal()

func _corrida(y: float, z: float, larg: float, claro: Color) -> void:
	## Faixa de vidro de ponta a ponta, com montantes.
	var q := int(larg / 1.3)
	o.caixa("pintura", Vector3(larg + 0.3, 0.16, 0.34), Vector3(0, y - 0.86, z + 0.12), claro)
	o.caixa("pintura", Vector3(larg + 0.3, 0.12, 0.34), Vector3(0, y + 0.80, z + 0.12), claro)
	for k in q:
		var acesa := s.randf() < 0.28
		var lk := larg / q
		o.face("acesa" if acesa else "vidro", Vector3(-larg / 2 + k * lk, y - 0.78, z + 0.03), Vector3(lk, 0, 0), Vector3(0, 1.52, 0), Color.WHITE if acesa else Color(0.12, 0.17, 0.20))
		o.caixa("ferro", Vector3(0.06, 1.52, 0.07), Vector3(-larg / 2 + k * lk, y - 0.02, z + 0.05), Color(0.62, 0.62, 0.60), 0.0, 13)
	f.face("longe", Vector3(-larg / 2, y - 0.78, z + 0.05), Vector3(larg, 0, 0), Vector3(0, 1.52, 0), Color(0.16, 0.20, 0.23))
	if s.randf() < 0.5:
		f.face("acesa", Vector3(-larg / 2 + s.randf() * larg * 0.6, y - 0.78, z + 0.08), Vector3(larg * 0.2, 0, 0), Vector3(0, 1.52, 0))

func _lojas(nomes: Array, h0: float, cor: Color) -> void:
	## O térreo inteiro de lojas: portas de enrolar, vitrine, marquise ou toldo, e letreiro.
	var z := d / 2
	var q := maxi(1, roundi(w / 6.2))
	var marquise := s.randf() < 0.42
	var faixa := Color(0.32, 0.29, 0.28)
	o.caixa("pastilha", Vector3(w + 0.03, h0 - 0.1, 0.04), Vector3(0, (h0 - 0.1) / 2, z + 0.01), _um([faixa, cor.darkened(0.4), Color(0.50, 0.40, 0.34), Color(0.40, 0.44, 0.46)]), 0.0, 1)
	for k in q:
		var lk := w / q
		var x := (k + 0.5) * lk - w / 2
		var nome: String = l.get("nome", nomes[(l.n * 7 + k * 5) % nomes.size()])
		var pano: Color = _um([Color(0.68, 0.16, 0.13), Color(0.13, 0.36, 0.54), Color(0.12, 0.42, 0.28), Color(0.80, 0.48, 0.12), Color(0.40, 0.22, 0.46)])
		var vaos := maxi(1, int(lk / 2.9))
		for i in vaos:
			var xi := x + ((i + 0.5) / vaos - 0.5) * (lk - 0.5)
			if s.randf() < 0.34:
				_enrolar(xi, z + 0.03, (lk - 0.5) / vaos - 0.35, 2.55)
			else:
				_vitrine(xi, z + 0.03, (lk - 0.5) / vaos - 0.35, pano)
		_letreiro(nome, x, 3.28 if not marquise else 3.95, z + (0.03 if not marquise else 0.1), minf(lk * 0.86, 4.3))
		if not marquise:
			_toldo(x, z + 0.03, 2.86, lk - 0.4, pano)
	if marquise:
		o.caixa("cimento", Vector3(w - 0.1, 0.24, 1.7), Vector3(0, 3.18, z + 0.85), LAJE.lightened(0.08))
		o.caixa("tinta", Vector3(w - 0.08, 0.10, 0.03), Vector3(0, 3.18, z + 1.715), Color(0.70, 0.30, 0.18), 0.0, 1)
		f.caixa("longe", Vector3(w - 0.1, 0.24, 1.7), Vector3(0, 3.18, z + 0.85), LAJE)

func _loja_oca(h0: float, cor: Color) -> void:
	## O térreo de quem se entra: revestimento em volta dos vãos, marquise e o letreiro.
	var z := d / 2
	var x: Dictionary = cid.interiores[l.oca]
	var barra := cor.darkened(0.45)
	for r in Lugar.furada(-w / 2, w / 2, 0.0, h0 - 0.1, x.vaos.map(func(v): return [v[0], v[1] + 0.12, v[2], v[3] + 0.1])):
		o.face("pastilha", Vector3(r.position.x, r.position.y, z + 0.02), Vector3(r.size.x, 0, 0), Vector3(0, r.size.y, 0), barra)
	o.caixa("cimento", Vector3(w - 0.1, 0.24, 1.7), Vector3(0, 3.18, z + 0.85), LAJE.lightened(0.08))
	o.caixa("tinta", Vector3(w - 0.08, 0.10, 0.03), Vector3(0, 3.18, z + 1.715), Color(0.70, 0.30, 0.18), 0.0, 1)
	f.caixa("longe", Vector3(w - 0.1, 0.24, 1.7), Vector3(0, 3.18, z + 0.85), LAJE)
	_letreiro(l.nome, 0.0, 3.95, z + 0.1, 5.4)

func _topo_de_predio(h: float, cor: Color, mat: String, alto: bool) -> void:
	for e: float in [1.0, -1.0]:
		o.caixa(mat, Vector3(w, 0.8, 0.16), Vector3(0, h + 0.4, e * (d / 2 - 0.08)), cor, 0.0, 19)
		o.caixa(mat, Vector3(0.16, 0.8, d - 0.3), Vector3(e * (w / 2 - 0.08), h + 0.4, 0), cor, 0.0, 28)
	f.caixa("longe", Vector3(w, 0.8, d), Vector3(0, h + 0.4, 0), cor if mat != "tijolo" else TIJOLO_LONGE, 0.0, 15)
	o.caixa("cimento", Vector3(w - 0.3, 0.05, d - 0.3), Vector3(0, h + 0.02, 0), Color(0.44, 0.43, 0.41), 0.0, 16)
	if alto:  # casa de máquinas e caixa grande
		_corpo("pintura", Vector3(3.6, 2.6, 3.2), Vector3(-w * 0.12, h, -d * 0.18), Color(0.70, 0.68, 0.62), true)
		o.peca("antena", Vector3(-w * 0.12, h + 2.6, -d * 0.18))
		_corpo("cimento", Vector3(2.6, 2.0, 2.4), Vector3(w * 0.24, h, -d * 0.22), LAJE, true)
	else:
		_coisas_da_laje(h, w, d, 0.0)
	if s.randf() < 0.5:
		o.caixa("tinta", Vector3(1.0, 0.8, 0.8), Vector3(w * 0.3, h + 0.42, d * 0.2), Color(0.70, 0.70, 0.67))

# ---------- conjunto ----------

func _conjunto() -> void:
	## Bloco de quatro andares com a escada no meio, igual ao do lado, e cada janela de um jeito.
	var cor: Color = [Color(0.62, 0.54, 0.42), Color(0.48, 0.57, 0.59), Color(0.68, 0.65, 0.57), Color(0.66, 0.50, 0.42)][(l.n / 3) % 4]
	var forte := cor.darkened(0.42)
	var a := 4 if w > 12.0 else 3
	var h := a * 2.85 + 0.3
	_sapata(Vector2(w, d), 0.0)
	_corpo("pintura", Vector3(w, h, d), Vector3.ZERO, cor)
	_solido(Vector3(w, h, d), Vector3.ZERO)
	var z := d / 2
	o.caixa("pintura", Vector3(3.0, h + 0.9, 0.5), Vector3(0, (h + 0.9) / 2, z + 0.2), forte, 0.0, 29)
	f.caixa("longe", Vector3(3.0, h + 0.9, 0.5), Vector3(0, (h + 0.9) / 2, z + 0.2), forte, 0.0, 29)
	o.caixa("tinta", Vector3(1.7, 2.3, 0.05), Vector3(0, 1.2, z + 0.46), Color(0.16, 0.16, 0.17), 0.0, 1)
	o.caixa("cimento", Vector3(2.8, 0.14, 1.3), Vector3(0, 2.55, z + 1.0), LAJE)
	for k in a:
		var y := k * 2.85 + 1.65
		var ala := (w - 3.4) / 2
		for e: float in [-1.0, 1.0]:
			_fila(y, z, Vector3.BACK, ala, 2.6, e * (ala / 2 + 1.7), false, k == 0)
			if s.randf() < 0.35:
				o.peca("ar", Vector3(e * s.randf_range(2.4, w * 0.42), y - 1.0, z), 0.0)
			if k > 0 and s.randf() < 0.3:  # roupa na janela
				o.caixa("tinta", Vector3(0.8, 0.6, 0.02), Vector3(e * (ala / 2 + 1.7), y - 0.98, z + 0.24), _um([Color(0.8, 0.8, 0.76), Color(0.62, 0.14, 0.12), Color(0.16, 0.30, 0.55)]), 0.0, 3)
		if k > 0:
			o.caixa("tinta", Vector3(1.5, 1.2, 0.03), Vector3(0, y - 0.9, z + 0.455), Color(0.10, 0.12, 0.13), 0.0, 1)
			for i in 5:
				o.caixa("cimento", Vector3(1.6, 0.07, 0.07), Vector3(0, y - 1.4 + i * 0.26, z + 0.48), LAJE, 0.0, 49)
		if l.tras > 1.0:
			_fila(y, z, Vector3.FORWARD, w, 3.2)
		for e in [[l.vao_d, l.rua_d, Vector3.RIGHT], [l.vao_e, l.rua_e, Vector3.LEFT]]:
			if e[0] >= 1.0 or e[1]:
				_fila(y, w / 2, e[2], d, 4.6)
		o.caixa("pintura", Vector3(w + 0.06, 0.14, d + 0.06), Vector3(0, k * 2.85 + 0.12, 0), forte, 0.0, 15)
	_topo_de_predio(h, cor, "pintura", false)
	# frente: gradil, jardim e lugar de carro
	var r: float = l.recuo
	var g := _grosso()
	o.caixa("cimento", Vector3(2.4, g, r + 0.3), Vector3(0, 0.02 - g / 2, z + r / 2), LAJE.lightened(0.05), 0.0, 29)
	o.colide(Vector3(w, g, r + 0.3), Vector3(0, -g / 2, z + r / 2))
	o.caixa("cimento", Vector3(w, g, r + 0.2), Vector3(0, -g / 2, z + r / 2), LAJE, 0.0, 13)
	o.caixa("terreno", Vector3(w, g, r + 0.2), Vector3(0, -g / 2, z + r / 2), Color.WHITE, 0.0, 16)
	if r > 1.8:
		for e: float in [-1.0, 1.0]:
			_muro(Vector3(e * w / 2 if e < 0 else 1.6, 0, z + r - 0.2), Vector3(-1.6 if e < 0 else w / 2, 0, z + r - 0.2), 0.75, "pintura", cor.lightened(0.1), s.randf() < 0.35)
			for k in 2:
				o.peca("moita" if s.randf() < 0.7 else "bananeira", Vector3(e * s.randf_range(2.2, w * 0.42), 0, z + r * 0.45), s.randf() * TAU, Vector3.ONE * s.randf_range(0.8, 1.6))
	_quintal()

# ---------- interior ----------

func _interior() -> void:
	## Casa de telha com varanda, e de vez em quando um sobrado de esquina com venda.
	var cor: Color = _tom(_um([Color(0.90, 0.88, 0.80), Color(0.86, 0.76, 0.52), Color(0.62, 0.74, 0.80), Color(0.84, 0.62, 0.52), Color(0.70, 0.80, 0.66), Color(0.92, 0.84, 0.66)]))
	var madeira: Color = _tom(_um([Color(0.20, 0.36, 0.50), Color(0.24, 0.42, 0.28), Color(0.46, 0.26, 0.16), Color(0.52, 0.18, 0.16)]))
	var varanda := s.randf() < 0.62 and d > 8.0
	var andares := 2 if s.randf() < 0.16 else 1
	var ld := d - (1.9 if varanda else 0.0)
	var z := -(1.9 if varanda else 0.0) / 2
	var h := andares * 3.0 + 0.15
	_sapata(Vector2(w, d), 0.0)
	_chao_da_frente(0.0)
	_corpo("gasto" if s.randf() < 0.35 else "pintura", Vector3(w, h, ld), Vector3(0, 0.12, z), cor)
	_solido(Vector3(w, h, ld), Vector3(0, 0, z))
	var fr := z + ld / 2
	o.caixa("pintura", Vector3(w + 0.04, 0.75, ld + 0.04), Vector3(0, 0.5, z), madeira.lightened(0.15), 0.0, 31)
	if s.randf() < 0.14 and not varanda:
		_loja_da_vila(fr, cor)
	else:
		o.peca("porta", Vector3(0, 0.12, fr), 0.0, Vector3.ONE, madeira)
		f.face("longe", Vector3(-0.5, 0.1, fr + 0.05), Vector3(1, 0, 0), Vector3(0, 2.1, 0), madeira)
		for x in [-w * 0.31, w * 0.31]:
			_janela(Vector3(x, 1.7, fr), Vector3.BACK)
			for e: float in [-1.0, 1.0]:  # folha de madeira aberta
				o.caixa("tinta", Vector3(0.5, 1.2, 0.05), Vector3(x + e * 0.98, 1.7, fr + 0.05), madeira)
	if andares == 2:
		_fila(4.6, fr, Vector3.BACK, w, 2.8)
	for e in [[l.vao_d, l.rua_d, Vector3.RIGHT], [l.vao_e, l.rua_e, Vector3.LEFT]]:
		if e[0] >= 1.0 or e[1]:
			_fila(1.7, w / 2, e[2], ld * 0.8, 3.6, -z * e[2].x)
	if l.tras > 1.0:
		_fila(1.7, d / 2, Vector3.FORWARD, w, 3.4)
	h += 0.12
	_quatro_aguas(Vector3(0, h, z), w + (0.9 if minf(l.vao_e, l.vao_d) >= 1.0 else 0.06), ld + 1.0, minf(w, ld) * 0.26)
	if varanda:
		var vz := d / 2
		o.quad("telha", Vector3(-w / 2 - 0.1, 2.5, vz + 0.25), Vector3(-w / 2 - 0.1, 3.0, fr), Vector3(w / 2 + 0.1, 3.0, fr), Vector3(w / 2 + 0.1, 2.5, vz + 0.25))
		o.quad("madeira", Vector3(w / 2 + 0.1, 2.44, vz + 0.25), Vector3(w / 2 + 0.1, 2.94, fr), Vector3(-w / 2 - 0.1, 2.94, fr), Vector3(-w / 2 - 0.1, 2.44, vz + 0.25), Color(0.46, 0.34, 0.23))
		f.quad("longe", Vector3(-w / 2 - 0.1, 2.5, vz + 0.25), Vector3(-w / 2 - 0.1, 3.0, fr), Vector3(w / 2 + 0.1, 3.0, fr), Vector3(w / 2 + 0.1, 2.5, vz + 0.25), TELHA_LONGE)
		var q := maxi(2, int(w / 2.6))
		for k in q + 1:
			var x := -w / 2 + 0.15 + (w - 0.3) * k / q
			o.caixa("madeira", Vector3(0.16, 2.45, 0.16), Vector3(x, 1.3, vz - 0.1), madeira.lightened(0.1))
			o.colide(Vector3(0.2, 2.4, 0.2), Vector3(x, 1.3, vz - 0.1))
		o.peca("carga_plastic_monobloc_chair_01", Vector3(w * 0.3, 0.12, fr + 0.7), 2.8)
		if s.randf() < 0.5:
			o.peca("carga_planter_box_01", Vector3(-w * 0.32, 0.12, fr + 1.4), 0.0)
	_quintal()

# ---------- cidade nova ----------

func _nova() -> void:
	## Prédio limpo, com térreo recuado e sacada de vidro.
	var cor: Color = _tom(_um(LIMPO))
	var forte: Color = _um([Color(0.24, 0.36, 0.50), Color(0.46, 0.30, 0.24), Color(0.30, 0.34, 0.36), Color(0.62, 0.50, 0.34), Color(0.20, 0.42, 0.42)])
	var a := s.randi_range(5, 11) if minf(w, d) > 12.5 else s.randi_range(3, 5)
	var h0 := 4.0
	var h := h0 + a * 3.0
	var mat: String = _um(["pastilha", "pintura", "pastilha"])
	_sapata(Vector2(w, d), 0.0)
	_chao_da_frente(0.0)
	_corpo(mat, Vector3(w, h, d), Vector3.ZERO, cor)
	_solido(Vector3(w, h, d), Vector3.ZERO)
	var z := d / 2
	if s.randf() < 0.45:
		_lojas(LOJAS_CENTRO, h0, forte)
	else:  # saguão
		o.caixa("pastilha", Vector3(w + 0.03, h0 - 0.2, 0.05), Vector3(0, (h0 - 0.2) / 2, z + 0.01), forte, 0.0, 1)
		_vitrine(0, z + 0.04, minf(w * 0.5, 7.0), forte)
		o.caixa("cimento", Vector3(w * 0.4, 0.2, 2.0), Vector3(0, 3.0, z + 1.0), Color(0.85, 0.84, 0.80))
		for x in [-w * 0.38, w * 0.38]:
			o.peca("carga_planter_box_01", Vector3(x, 0.02, z + 0.5), 0.0, Vector3.ONE * 1.4)
	var tipo := s.randi() % 3
	var claro := Color(0.72, 0.71, 0.69)
	for k in a:
		var y := h0 + k * 3.0
		if tipo == 0:
			_corrida(y + 1.55, z, w - 0.8, claro)
		else:
			var q := maxi(2, int(w / 4.0))
			for i in q:
				var x := (i + 0.5) * w / q - w / 2
				if tipo == 1 or i % 2 == 0:  # sacada de vidro
					o.caixa("cimento", Vector3(w / q - 0.7, 0.16, 1.2), Vector3(x, y, z + 0.6), claro)
					o.caixa("vidro", Vector3(w / q - 0.7, 0.85, 0.04), Vector3(x, y + 0.52, z + 1.17), Color(0.20, 0.28, 0.31), 0.0, 3)
					f.caixa("longe", Vector3(w / q - 0.7, 0.9, 1.2), Vector3(x, y + 0.35, z + 0.6), Color(0.62, 0.70, 0.72), 0.0, 29)
				_janela(Vector3(x, y + 1.6, z), Vector3.BACK, true)
		if l.tras > 1.0:
			_fila(y + 1.6, z, Vector3.FORWARD, w, 4.4, 0.0, true)
		if l.vao_d >= 1.0 or l.rua_d:
			_fila(y + 1.6, w / 2, Vector3.RIGHT, d, 4.4, 0.0, true)
		if l.vao_e >= 1.0 or l.rua_e:
			_fila(y + 1.6, w / 2, Vector3.LEFT, d, 4.4, 0.0, true)
	for x: float in [-1.0, 1.0]:  # moldura de cor de cima a baixo
		o.caixa("pastilha", Vector3(0.7, h - h0 + 1.2, 0.35), Vector3(x * (w / 2 - 0.3), h0 + (h - h0 + 1.2) / 2, z + 0.12), forte, 0.0, 29)
		f.caixa("longe", Vector3(0.7, h - h0 + 1.2, 0.35), Vector3(x * (w / 2 - 0.3), h0 + (h - h0 + 1.2) / 2, z + 0.12), forte, 0.0, 29)
	o.caixa("cimento", Vector3(w + 0.1, 0.25, d + 0.3), Vector3(0, h + 0.05, 0.1), claro)
	_topo_de_predio(h + 0.17, cor, mat, true)
	_quintal()

# ---------- porto ----------

func _galpao() -> void:
	var cor: Color = _um([Color(0.38, 0.44, 0.48), Color(0.46, 0.31, 0.24), Color(0.48, 0.47, 0.41), Color(0.30, 0.39, 0.36), Color(0.52, 0.43, 0.27)])
	var h := s.randf_range(6.5, 9.0)
	_sapata(Vector2(w, d), 0.0)
	_chao_da_frente(0.0)
	_corpo("zinco", Vector3(w, h - 1.1, d), Vector3(0, 1.1, 0), cor)
	o.bloco("cimento", Vector3(w + 0.1, 1.1, d + 0.1), Vector3.ZERO, LAJE)
	_solido(Vector3(w, h, d), Vector3.ZERO)
	var z := d / 2
	var vaos := maxi(1, int(w / 12.0))
	for k in vaos:  # um telhado por vão, em fila
		var lv := w / vaos
		var x := (k + 0.5) * lv - w / 2
		_duas_aguas(Vector3(x, h, 0), lv + 0.1, d + 0.8, lv * 0.14, "zinco", cor.lightened(0.05))
		for e: float in [1.0, -1.0]:
			o.quad("zinco", Vector3(x - e * lv / 2, h, e * z), Vector3(x, h + lv * 0.135, e * z), Vector3(x + e * lv / 2, h, e * z), Vector3(x + e * lv / 2, h, e * z), cor)
		_enrolar(x, z + 0.06, 4.6, 4.4, Color(0.55, 0.57, 0.57))
		o.caixa("tinta", Vector3(5.2, 0.10, 1.6), Vector3(x, 4.9, z + 0.8), Color(0.35, 0.38, 0.40))
		for e: float in [-1.0, 1.0]:  # amarelo e preto de para-choque
			o.caixa("tinta", Vector3(0.3, 1.0, 0.3), Vector3(x + e * 2.7, 0.5, z + 0.3), Color(0.86, 0.66, 0.12))
	for e: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
		_fila(h - 1.4, w / 2, e, d, 4.5, 0.0, true)
	var r: float = l.recuo
	for k in 2 + s.randi() % 3:
		var p := Vector3(s.randf_range(-w * 0.42, w * 0.42), 0.0, z + r * 0.4)
		o.peca(_um(["carga_palete", "carga_tabuas", "carga_blocos"]), p, s.randf() * TAU, Vector3.ONE * 1.5)
	if l.tras >= 4.0:
		for k in int(w / 7.0):
			var p := Vector3(-w / 2 + 3.0 + k * 6.6, l.alto_tras - l.em.y, -z - 2.2)
			o.peca("carga_conteiner_verde" if k % 3 == 0 else "carga_conteiner_cinza", p, 0.0, Vector3.ONE * 3.3)
			o.colide(Vector3(2.7, 2.4, 3.8), p + Vector3(0, 1.2, 0))
