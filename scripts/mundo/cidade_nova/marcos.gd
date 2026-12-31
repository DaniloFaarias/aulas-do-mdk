class_name Marcos
extends Casas
## Os lugares com nome da região, nas reservas de dados/cidade_nova.json, e o que atravessa a cidade: trem
## com viaduto, canal, vielas do morro, praia e roça. Usa as peças de Casas; +z da reserva é a frente.

const RAMPA := 0.068       ## o trem sobe isto a cada metro para passar por cima da rodovia
const VAO := 8.0           ## altura dos trilhos no viaduto
const AMARELO_ := Color(0.84, 0.66, 0.18)
const FUNDO := 3.6         ## fundura do canal

var _trilho: Array = []    ## [posição do trilho, direção, altura do chão]: de 2 em 2 m
var _viaduto := 0.0
var _canal: Array = []     ## [posição no nível da margem, direção]: de 5 em 5 m
var _pontes: Array = []    ## [posição, direção da rua, meia largura]
var _por_ladrilho := {}    ## ladrilho -> [[função, argumento], ...]

func _init(cidade: CidadeNova) -> void:
	super(cidade)

func _marca(p: Vector3, faz: String, x: Variant) -> void:
	var k := CidadeNova.ladrilho(p)
	if not _por_ladrilho.has(k):
		_por_ladrilho[k] = []
	_por_ladrilho[k].append([faz, x])

func planejar() -> void:
	for nome in cid.reservas:
		var r: Array = cid.reservas[nome]
		_marca(Vector3(r[0], 0, r[1]), "_marco", nome)
	for nome in cid.interiores:  # andar de cima e porão só existem perto de alguém; a âncora tem chão sempre
		for n in cid.interiores[nome].get("ancoras", {}):
			if absf(cid.interiores[nome].ancoras[n][1]) > 0.5:
				_marca(cid.pontos[n], "_apoio", cid.pontos[n])
	_planejar_trem()
	_planejar_canal()
	for v in cid.planta.vielas:
		for i in v.size() - 1:
			var a := Vector3(v[i][0], v[i][1], v[i][2])
			var b := Vector3(v[i + 1][0], v[i + 1][1], v[i + 1][2])
			_marca((a + b) / 2, "_viela", [a, b, i])
	for i in cid.planta.fazenda.size():
		_marca(Vector3(cid.planta.fazenda[i][0], 0, cid.planta.fazenda[i][1]), "_roca", i)
	var r := RandomNumberGenerator.new()
	r.seed = 41
	for faixa in [[215.0, 430.0, 530.0], [1440.0, 1610.0, 515.0]]:  # guarda-sol onde a areia é seca
		var x: float = faixa[0]
		while x < faixa[1]:
			x += r.randf_range(4.0, 9.0)
			var z: float = faixa[2]
			while z < 640.0 and cid.regiao.altura(x, z) > cid.regiao.mar + 1.3 + r.randf() * 1.6:
				z += 2.0
			var y := cid.regiao.altura(x, z)
			if y < cid.regiao.mar + 3.4 and y > cid.regiao.mar + 0.8:
				_marca(Vector3(x, y, z), "_sombrinha", [Vector3(x, y, z), r.randi()])

func montar_ladrilho(perto: Obra, longe: Obra, sempre: Obra, k: Vector2i) -> void:
	var x := Marcos.new(cid)
	x.o = perto
	x.f = longe
	x._trilho = _trilho
	x._viaduto = _viaduto
	x._canal = _canal
	for p in _por_ladrilho.get(k, []):
		if p[0] in ["_trem", "_corte", "_ponte", "_viela"]:
			x.o = sempre
		x.call(p[0], p[1])
		x.o = perto
		perto.em(Vector3.ZERO)
		longe.em(Vector3.ZERO)
		sempre.em(Vector3.ZERO)

func _apoio(p: Vector3) -> void:
	o.em(Vector3.ZERO)
	o.colide(Vector3(1.0, 0.24, 1.0), p - Vector3(0, 0.12, 0))

func _abre(nome: String, frente: float, fundo: float, recuo: float) -> void:
	## Põe o prédio no fundo da reserva; d e w passam a valer para ele. O largo fica na frente.
	var r: Array = cid.reservas[nome]
	var y: float = cid.planta.planos[nome]
	var g := deg_to_rad(r[2])
	var z: float = r[4] / 2.0 - recuo - fundo / 2
	var p := Vector3(r[0], y, r[1]) + Basis(Vector3.UP, g) * Vector3(0, 0, z)
	l = {"n": hash(nome) % 997, "em": p, "giro": g, "frente": frente, "fundo": fundo, "bairro": "Centro", "recuo": 0.0, "vao_e": 3.0, "vao_d": 3.0, "tras": 1.5, "rua_e": 0, "rua_d": 0, "baixo": y - 0.5, "alto_tras": y - 0.2}
	s.seed = l.n
	w = frente
	d = fundo
	o.em(p, g)
	f.em(p, g)

func _marco(nome: String) -> void:
	var sempre := o
	if cid.planta.pisos.has(nome):
		_piso(sempre, nome)
	var faz := "_muro_da_frente" if nome == "muro" else "_" + nome
	if nome != "loja_armas" and has_method(faz):
		call(faz)

func _piso(q: Obra, nome: String) -> void:
	var p: Dictionary = cid.planta.pisos[nome]
	var mat: String = {"pedra": "mosaico"}.get(p.mat, p.mat)
	var g := q._grupo(mat)
	var base := g.v.size()
	var pisar := PackedVector3Array()
	var cor: Color = {"calcada": Color(0.53, 0.51, 0.47), "cimento": Color(0.48, 0.46, 0.43)}.get(p.mat, Color.WHITE)
	for v in p.v:
		g.v.append(Vector3(v[0], p.y, v[1]))
		g.n.append(Vector3.UP)
		g.u.append(Vector2(v[0], v[1]))
		g.c.append(cor)
	for i in p.f:
		g.i.append(base + int(i))
		pisar.append(g.v[base + int(i)])
	q.em(Vector3.ZERO)
	q.pe = p.y - 2.0
	var b: Array = p.borda
	for i in b.size():
		var m: Array = b[i]
		var n: Array = b[(i + 1) % b.size()]
		var a := Vector3(m[0], p.y, m[1])
		var c := Vector3(n[0], p.y, n[1])
		q.quad("cimento", a - Vector3(0, 1.4, 0), a, c, c - Vector3(0, 1.4, 0), Color(0.55, 0.53, 0.50))
		q.quad("cimento", c - Vector3(0, 1.4, 0), c, a, a - Vector3(0, 1.4, 0), Color(0.55, 0.53, 0.50))
	q.pisa(pisar)

# ---------- comércio com nome ----------

func _loja(nome: String, titulo: String, frente: float, fundo: float) -> void:
	_abre(nome, frente, fundo, 7.0)
	l.nome = titulo
	if cid.interiores.has(nome):
		l.oca = nome
	_centro()

func _abre_oca(nome: String, reserva := "") -> Dictionary:
	## O terreno de um lugar em que se entra: as medidas estão em dados/interiores.json.
	var x: Dictionary = cid.interiores[nome]
	_abre(x.reserva if reserva == "" else reserva, x.w, x.d, x.recuo)
	return x

func _mercado() -> void:
	_loja("mercado", "MERCADO", 19.0, 15.0)
	for x: float in [-6.0, -3.6, 6.4]:  # caixote de feira
		o.caixa("madeira", Vector3(1.5, 0.75, 0.9), Vector3(x, 0.4, d / 2 + 0.9), Color(0.58, 0.42, 0.27))
		for k in 5:
			o.cilindro("tinta", 0.13, 0.05, 0.16, Vector3(x - 0.55 + k * 0.27, 0.78, d / 2 + 0.8 + 0.2 * (k % 2)), [Color(0.80, 0.56, 0.24), Color(0.62, 0.22, 0.30), Color(0.34, 0.52, 0.20)][k % 3], 7)
		o.colide(Vector3(1.5, 0.8, 0.9), Vector3(x, 0.4, d / 2 + 0.9))

func _adega() -> void:
	_loja("adega", "ADEGA", 14.0, 12.0)

func _lan() -> void:
	_loja("lan", "LAN HOUSE", 14.0, 12.0)

func _fliperama() -> void:
	var oca := _abre_oca("fliperama")
	var cor := Color(0.34, 0.38, 0.60)
	_oca("pintura", 8.4, oca, cor)
	var z := d / 2
	for r in Lugar.furada(-w / 2, w / 2, 0.0, 3.4, oca.vaos.map(func(v): return [v[0], v[1] + 0.12, v[2], v[3] + 0.1])):
		o.face("pastilha", Vector3(r.position.x, r.position.y, z + 0.03), Vector3(r.size.x, 0, 0), Vector3(0, r.size.y, 0), Color(0.24, 0.16, 0.34))
	_letreiro("FLIPERAMA", 0, 5.6, z, 13.0)
	for e: float in [-1.0, 1.0]:  # moldura de lâmpada
		for k in 22:
			o.caixa("bulbo", Vector3(0.12, 0.12, 0.10), Vector3(-6.3 + k * 0.6, 5.6 + e * 1.25, z + 0.16), Color.WHITE, 0.0, 61)
	o.caixa("cimento", Vector3(w, 0.24, 1.8), Vector3(0, 3.35, z + 0.9), LAJE)
	_fila(6.0, w / 2, Vector3.RIGHT, d, 4.0)
	_fila(6.0, w / 2, Vector3.LEFT, d, 4.0)
	o.placa("show", Vector3(-11.9, 1.7, z + 0.09), Vector3.BACK, 1.5)
	_topo_de_predio(8.4, cor, "pintura", false)

func _dormitorio() -> void:
	_abre("dormitorio", 20.0, 11.0, 9.5)
	var cor := Color(0.58, 0.72, 0.80)
	_corpo("pintura", Vector3(w, 6.4, d), Vector3.ZERO, cor)
	_solido(Vector3(w, 6.4, d), Vector3.ZERO)
	_quatro_aguas(Vector3(0, 6.4, 0), w + 1.0, d + 1.0, 2.6)
	for a in 2:
		_fila(1.75 + a * 3.0, d / 2, Vector3.BACK, w, 3.2, 0.0, false, a == 0, 3 if a == 0 else -1)
		_fila(1.75 + a * 3.0, w / 2, Vector3.RIGHT, d, 3.6)
		_fila(1.75 + a * 3.0, w / 2, Vector3.LEFT, d, 3.6)
		_fila(1.75 + a * 3.0, d / 2, Vector3.FORWARD, w, 3.6)
	o.caixa("pintura", Vector3(w + 0.05, 0.9, d + 0.05), Vector3(0, 0.45, 0), Color(0.30, 0.40, 0.48), 0.0, 15)
	o.peca("porta", Vector3(1.6, 0.0, d / 2), 0.0, Vector3(1.4, 1.05, 1), Color(0.40, 0.24, 0.16))
	_letreiro("DORMITÓRIO", 1.6, 3.15, d / 2, 5.6)
	for x: float in [-8.0, 8.0]:
		o.peca("carga_banco", Vector3(x, 0.0, d / 2 + 1.0), 0.0, Vector3.ONE * 3.0)

func _hospital() -> void:
	var oca := _abre_oca("hospital")
	var cor := Color(0.64, 0.68, 0.62)
	var claro := Color(0.74, 0.74, 0.70)
	_oca("pastilha", 13.0, oca, cor)
	_corpo("pintura", Vector3(12.0, 12.4, 3.0), Vector3(0, 3.6, d / 2 + 0.2), claro, true)  # a torre fica em cima da entrada
	o.colide(Vector3(12, 12.4, 3), Vector3(0, 9.8, d / 2 + 0.2))
	o.caixa("pintura", Vector3(12.0, 0.1, 1.8), Vector3(0, 3.6, d / 2 + 0.85), claro)
	for x: float in [-6.7, 6.7]:
		o.caixa("pintura", Vector3(0.45, 3.6, 0.45), Vector3(x, 1.8, d / 2 + 0.3), claro)
	var z := d / 2
	for a in 4:
		for e: float in [-1.0, 1.0]:
			_fila(1.75 + a * 3.1, z, Vector3.BACK, 16.5, 2.8, e * 14.6, true)
		_fila(1.75 + a * 3.1, z, Vector3.FORWARD, w, 4.0, 0.0, true)
		_fila(1.75 + a * 3.1, w / 2, Vector3.RIGHT, d, 4.0, 0.0, true)
		_fila(1.75 + a * 3.1, w / 2, Vector3.LEFT, d, 4.0, 0.0, true)
		o.caixa("pintura", Vector3(w + 0.1, 0.22, d + 0.1), Vector3(0, 3.1 * a + 3.0, 0), claro, 0.0, 15)
	var zf := z + 1.7
	o.caixa("cimento", Vector3(14, 0.35, 6.4), Vector3(0, 3.7, zf + 3.0), claro)
	for x: float in [-6.2, 6.2]:
		o.caixa("pintura", Vector3(0.4, 3.6, 0.4), Vector3(x, 1.8, zf + 5.6), claro)
		o.colide(Vector3(0.4, 3.6, 0.4), Vector3(x, 1.8, zf + 5.6))
	_letreiro("HOSPITAL SANTA AURORA", 0, 13.6, zf, 11.4)
	o.placa("PRONTO-SOCORRO", Vector3(0, 3.7, zf + 6.24), Vector3.BACK, 4.6)
	for q: Vector3 in [Vector3(0.9, 3.0, 0.1), Vector3(3.0, 0.9, 0.1)]:  # cruz
		o.caixa("tinta", q, Vector3(0, 9.0, zf + 0.06), Color(0.78, 0.18, 0.16))
	_topo_de_predio(13.0, cor, "pastilha", true)

func _oficina() -> void:
	var oca := _abre_oca("oficina")
	var cor := Color(0.62, 0.60, 0.65)
	_oca("pintura", 5.6, oca, cor)
	_duas_aguas(Vector3(0, 5.6, 0), w + 0.6, d + 0.6, 2.0, "zinco", Color(0.58, 0.58, 0.56))
	var z := d / 2
	for e: float in [1.0, -1.0]:
		o.quad("pintura", Vector3(-e * w / 2, 5.6, e * z), Vector3(0, 7.5, e * z), Vector3(e * w / 2, 5.6, e * z), Vector3(e * w / 2, 5.6, e * z), cor)
	for x: float in [-6.6, -0.6]:  # caixa da porta de aço e faixa de para-choque dos lados
		o.caixa("tinta", Vector3(5.0, 0.42, 0.34), Vector3(x, 3.86, z + 0.17), Color(0.40, 0.42, 0.45))
		for e: float in [-1.0, 1.0]:
			o.caixa("tinta", Vector3(0.24, 1.0, 0.24), Vector3(x + e * 2.5, 0.5, z + 0.14), AMARELO_)
			o.caixa("tinta", Vector3(0.25, 0.2, 0.25), Vector3(x + e * 2.5, 0.55, z + 0.14), Color(0.10, 0.10, 0.10))
			o.colide(Vector3(0.24, 1.0, 0.24), Vector3(x + e * 2.5, 0.5, z + 0.14))
	_letreiro("OFICINA DO FUSCA", 0.0, 4.85, z, 9.0)
	for k in 7:
		o.peca("carga_old_tyre", Vector3(-10.2, 0.09 + (k % 4) * 0.17, z + 0.8 + (k / 4) * 0.7), 0.0, Vector3(1, 1, 1))
	_picho(w / 2, 1.8, 0, Vector3.RIGHT, 5.0)
	_picho(-w / 2, 1.8, 0, Vector3.LEFT, 5.0)

func _posto() -> void:
	_abre("posto", 12.0, 7.0, 16.0)   # a conveniência fica no fundo
	var lar := Color(0.80, 0.30, 0.14)
	var branco := Color(0.74, 0.72, 0.67)
	_corpo("pintura", Vector3(w, 3.6, d), Vector3.ZERO, branco)
	_solido(Vector3(w, 3.6, d), Vector3.ZERO)
	_vitrine(0, d / 2 + 0.02, 7.4, lar)
	_letreiro("CONVENIÊNCIA", 0, 3.2, d / 2, 5.0)
	o.caixa("tinta", Vector3(w + 0.3, 0.5, d + 0.3), Vector3(0, 3.7, 0), lar)
	var m := Vector3(0, 0, 12.5)
	o.caixa("tinta", Vector3(18, 0.85, 9.5), m + Vector3(0, 5.6, 0), branco)
	o.caixa("tinta", Vector3(18.1, 0.36, 9.6), m + Vector3(0, 5.5, 0), lar)
	f.caixa("longe", Vector3(18, 0.85, 9.5), m + Vector3(0, 5.6, 0), branco)
	for e: float in [1.0, -1.0]:
		o.placa("POSTO COMETA", m + Vector3(0, 5.66, e * 4.86), Vector3(0, 0, e), 5.2)
		o.placa("POSTO COMETA", m + Vector3(e * 9.11, 5.66, 0), Vector3(e, 0, 0), 5.2)
	for x: float in [-5.0, 5.0]:
		o.caixa("tinta", Vector3(0.45, 5.4, 0.45), m + Vector3(x, 2.7, 0), branco)
		o.colide(Vector3(0.5, 5.4, 0.5), m + Vector3(x, 2.7, 0))
		o.caixa("cimento", Vector3(1.2, 0.22, 5.4), m + Vector3(x, 0.11, 0), LAJE)
		for z: float in [-1.7, 1.7]:  # bomba
			o.caixa("tinta", Vector3(0.62, 1.7, 0.9), m + Vector3(x, 1.05, z), lar)
			o.caixa("vidro", Vector3(0.64, 0.4, 0.6), m + Vector3(x, 1.5, z), Color(0.10, 0.13, 0.12))
			o.caixa("tinta", Vector3(0.68, 0.22, 0.95), m + Vector3(x, 1.95, z), branco)
			for e: float in [-1.0, 1.0]:
				o.vara("ferro", m + Vector3(x + e * 0.34, 1.5, z + 0.3), m + Vector3(x + e * 0.42, 0.6, z + 0.1), 0.05, Color(0.08, 0.08, 0.08))
			o.colide(Vector3(0.7, 2, 1), m + Vector3(x, 1.0, z))
	o.caixa("bulbo", Vector3(14, 0.06, 0.5), m + Vector3(0, 5.15, 0), Color.WHITE, 0.0, 47)
	var t := Vector3(-14.2, 0, 17.0)   # totem na calçada
	o.caixa("cimento", Vector3(0.4, 7.4, 0.4), t + Vector3(0, 3.7, 0), LAJE)
	o.caixa("tinta", Vector3(2.6, 2.1, 0.4), t + Vector3(0, 7.6, 0), lar)
	for e: float in [1.0, -1.0]:
		o.placa("preco", t + Vector3(0, 7.6, e * 0.21), Vector3(0, 0, e), 2.4)
	o.colide(Vector3(0.5, 7, 0.5), t + Vector3(0, 3.5, 0))
	o.peca("carga_cacamba", Vector3(8.6, 0, 0), 0.0, Vector3.ONE * 2.8)

func _atacadao() -> void:
	var oca := _abre_oca("atacadao")
	var cor := Color(0.66, 0.46, 0.22)
	_oca("zinco", 9.0, oca, cor)
	var z := d / 2
	o.caixa("tinta", Vector3(w + 0.6, 1.4, d + 0.6), Vector3(0, 8.6, 0), Color(0.78, 0.30, 0.18))
	f.caixa("longe", Vector3(w + 0.6, 1.4, d + 0.6), Vector3(0, 8.6, 0), Color(0.78, 0.30, 0.18), 0.0, 31)
	_letreiro("ATACADÃO CÓSMICO", 0, 6.2, z, 17.0)
	_letreiro("PROMOÇÃO FINAL: SOBREVIVA", 0, 4.0, z, 8.0)
	for x: float in [-15.0, 15.0]:
		_enrolar(x, z + 0.02, 6.0, 4.2)
	o.caixa("cimento", Vector3(20, 0.25, 2.2), Vector3(0, 3.0, z + 1.1), LAJE)
	for k in 11:  # vagas pintadas
		o.caixa("tinta", Vector3(0.12, 0.01, 4.8), Vector3(-20 + k * 4.0, 0.015, z + 14.5), Color(0.84, 0.83, 0.78), 0.0, 16)
	for k in 6:  # carrinhos
		var p := Vector3(9.0 + (k % 3) * 0.5, 0, z + 1.6)
		o.caixa("ferro", Vector3(0.55, 0.5, 0.42), p + Vector3(0, 0.75, k / 3 * 0.9), Color(0.62, 0.63, 0.64), 0.0, 47)
	_fila(6.5, w / 2, Vector3.RIGHT, d, 5.0, 0.0, true)

func _estacao() -> void:
	## Prédio de tijolo virado para a rua e a plataforma atrás, encostada no trilho.
	_abre("estacao", 24.0, 5.6, 5.6)
	_corpo("tijolo", Vector3(w, 4.6, d), Vector3.ZERO, TIJOLO)
	_solido(Vector3(w, 4.6, d), Vector3.ZERO)
	_quatro_aguas(Vector3(0, 4.6, 0), w + 1.6, d + 1.6, 2.2)
	_fila(1.9, d / 2, Vector3.BACK, w, 3.4, 0.0, true, false, 3)
	o.peca("porta", Vector3(0.0, 0, d / 2), 0.0, Vector3(1.6, 1.15, 1), Color(0.26, 0.40, 0.32))
	_letreiro("ESTAÇÃO MANDRAKE", 0, 3.75, d / 2, 7.0)
	var z := -d / 2 - 2.2
	o.caixa("calcada", Vector3(52, 0.9, 3.2), Vector3(0, 0.25, z), Color(0.48, 0.46, 0.42))
	o.caixa("tinta", Vector3(52, 0.02, 0.25), Vector3(0, 0.71, z - 1.35), AMARELO_, 0.0, 16)
	o.colide(Vector3(52, 0.9, 3.2), Vector3(0, 0.25, z))
	o.colide(Vector3(3.0, 0.2, 2.4), Vector3(-14.5, 0.30, z + 2.4), 0.0, 0.30)
	o.caixa("cimento", Vector3(3.0, 0.35, 1.2), Vector3(-14.5, 0.17, z + 2.0), LAJE)
	o.caixa("zinco", Vector3(44, 0.12, 4.0), Vector3(0, 3.9, z), Color(0.44, 0.50, 0.48))
	f.caixa("longe", Vector3(44, 0.12, 4.0), Vector3(0, 3.9, z), Color(0.44, 0.50, 0.48))
	for k in 6:
		var x := -20.0 + k * 8.0
		o.caixa("ferro", Vector3(0.18, 3.3, 0.18), Vector3(x, 2.3, z + 0.9), Color(0.24, 0.38, 0.32))
		o.vara("ferro", Vector3(x, 3.2, z + 0.9), Vector3(x, 3.85, z - 0.6), 0.10, Color(0.24, 0.38, 0.32))
		o.colide(Vector3(0.2, 3, 0.2), Vector3(x, 2.3, z + 0.9))
		if k % 2:
			o.peca("carga_banco", Vector3(x + 3.0, 0.7, z + 0.6), PI, Vector3.ONE * 3.0)

func _estacao_velha() -> void:
	var oca := _abre_oca("estacao_velha")
	_sapata(Vector2(w, d), 0.0)
	_oca("gasto", 4.4, oca, Color(0.66, 0.56, 0.48))
	_quatro_aguas(Vector3(0, 4.4, 0), w + 1.4, d + 1.4, 2.0)
	for x: float in [-8.6, -5.0, 7.0]:  # janela pregada com tábua
		if x < -8.0:
			o.caixa("tinta", Vector3(1.4, 1.5, 0.03), Vector3(x, 1.9, d / 2 + 0.01), Color(0.07, 0.06, 0.06), 0.0, 1)
		for k in 3:
			o.caixa("madeira", Vector3(1.8, 0.2, 0.05), Vector3(x, 1.4 + k * 0.5, d / 2 + 0.05), Color(0.42, 0.32, 0.23), 0.0)
	_letreiro("ESTAÇÃO DA CEBOLA", 0, 3.6, d / 2, 6.0)
	_picho(-w / 2, 1.8, 0, Vector3.LEFT, 4.0)
	for k in 9:
		o.peca("moita", Vector3(s.randf_range(-12, 12), -0.1, s.randf_range(3.4, 7.0)), s.randf() * TAU, Vector3.ONE * s.randf_range(1.0, 1.9))

func _hospital_velho() -> void:
	## Abandonado: reboco caindo, janela preta, muro e mato.
	var oca := _abre_oca("hospital_velho")
	_sapata(Vector2(w, d), 0.0)
	_oca("gasto", 10.4, oca, Color(0.62, 0.60, 0.54))
	for a in 3:
		for k in 9:
			var x := -14.4 + k * 3.6
			if a == 0 and k == 4 or a == 1 and k == 6:
				continue
			o.caixa("tinta", Vector3(1.3, 1.7, 0.03), Vector3(x, 1.9 + a * 3.45, d / 2 + 0.012), Color(0.04, 0.045, 0.05), 0.0, 1)
			o.caixa("cimento", Vector3(1.6, 0.10, 0.2), Vector3(x, 1.0 + a * 3.45, d / 2 + 0.06), LAJE.darkened(0.2))
			f.face("longe", Vector3(x - 0.65, 1.05 + a * 3.45, d / 2 + 0.03), Vector3(1.3, 0, 0), Vector3(0, 1.7, 0), Color(0.05, 0.05, 0.05))
			if s.randf() < 0.25:
				o.caixa("madeira", Vector3(1.6, 0.18, 0.05), Vector3(x, 1.9 + a * 3.45, d / 2 + 0.05), Color(0.40, 0.31, 0.23), 0.0)
	o.caixa("cimento", Vector3(w + 0.3, 0.4, d + 0.3), Vector3(0, 10.5, 0), LAJE.darkened(0.2))
	o.caixa("cimento", Vector3(6, 0.3, 3.4), Vector3(0, 3.2, d / 2 + 1.7), LAJE.darkened(0.15))
	o.colide(Vector3(6, 0.3, 3.4), Vector3(0, 3.2, d / 2 + 1.7))
	for x: float in [-2.7, 2.7]:
		o.caixa("gasto", Vector3(0.4, 3.1, 0.4), Vector3(x, 1.55, d / 2 + 3.0), Color(0.6, 0.58, 0.52))
		o.colide(Vector3(0.4, 3.1, 0.4), Vector3(x, 1.55, d / 2 + 3.0))
	o.placa("HOSPITAL SANTA AURORA", Vector3(0, 9.7, d / 2 + 0.05), Vector3.BACK, 7.0, Color(0.50, 0.46, 0.40))
	_picho(-10.0, 1.6, d / 2 + 0.05, Vector3.BACK, 4.0)
	for e: float in [-1.0, 1.0]:
		_muro(Vector3(e * 19.6 if e < 0 else 3.5, 0, d / 2 + 7.6), Vector3(-3.5 if e < 0 else 19.6, 0, d / 2 + 7.6), 2.2, "gasto", Color(0.56, 0.52, 0.46), true)
	for k in 26:
		o.peca("moita", Vector3(s.randf_range(-18, 18), -0.1, d / 2 + s.randf_range(0.8, 7.0)), s.randf() * TAU, Vector3.ONE * s.randf_range(1.0, 2.2))

func _cemiterio() -> void:
	_abre("cemiterio", 46.0, 44.0, 0.0)
	var pedra := Color(0.66, 0.66, 0.62)
	for x in 7:
		for z in 5:
			if x == 3 or z == 4 and absi(x - 3) < 2:
				continue
			var p := Vector3(-18.0 + x * 6.0 + s.randf_range(-0.4, 0.4), 0, -13.0 + z * 6.2)
			var t := pedra * s.randf_range(0.75, 1.1)
			o.caixa("cimento", Vector3(1.2, 0.4, 2.3), p + Vector3(0, 0.15, 0), t)
			o.colide(Vector3(1.2, 1.2, 2.3), p + Vector3(0, 0.4, 0))
			if s.randf() < 0.5:
				o.caixa("cimento", Vector3(0.16, 1.5, 0.16), p + Vector3(0, 1.0, -1.0), t)
				o.caixa("cimento", Vector3(0.8, 0.16, 0.16), p + Vector3(0, 1.35, -1.0), t)
			else:
				o.caixa("cimento", Vector3(1.0, 1.2, 0.2), p + Vector3(0, 0.8, -1.0), t, s.randf_range(-0.15, 0.15))
			if s.randf() < 0.35:
				o.peca("carga_flor_" + ("amarela" if s.randf() < 0.5 else "vermelha"), p + Vector3(0, 0.35, 0.3), 0.0, Vector3.ONE * 2.0)
	# capela no fundo
	var c := Vector3(0, 0, -17.0)
	var cal := Color(0.86, 0.84, 0.76)
	_duas_aguas(c + Vector3(0, 4.7, 0), 7.7, 8.6, 2.5, "telha", Color.WHITE)
	for e: float in [1.0, -1.0]:
		o.quad("gasto", c + Vector3(-3.5 * e, 4.7, 4.0 * e), c + Vector3(0, 7.1, 4.0 * e), c + Vector3(3.5 * e, 4.7, 4.0 * e), c + Vector3(3.5 * e, 4.7, 4.0 * e), cal)
	o.caixa("ferro", Vector3(0.12, 1.4, 0.12), c + Vector3(0, 7.8, 3.9), Pecas3D.FERRO)
	o.caixa("ferro", Vector3(0.7, 0.12, 0.12), c + Vector3(0, 8.0, 3.9), Pecas3D.FERRO)
	_abre_oca("cripta")
	_sapata(Vector2(w, d), 0.0)
	_oca("gasto", 4.7, cid.interiores["cripta"], cal)
	_abre("cemiterio", 46.0, 44.0, 0.0)
	# muro e portão
	var m := Color(0.62, 0.58, 0.52)
	_muro(Vector3(-22.6, 0, 21.6), Vector3(-2.4, 0, 21.6), 1.9, "gasto", m, true)
	_muro(Vector3(2.4, 0, 21.6), Vector3(22.6, 0, 21.6), 1.9, "gasto", m)
	_muro(Vector3(-22.6, 0, -21.6), Vector3(-22.6, 0, 21.6), 1.9, "gasto", m)
	_muro(Vector3(22.6, 0, 21.6), Vector3(22.6, 0, -21.6), 1.9, "gasto", m)
	_muro(Vector3(22.6, 0, -21.6), Vector3(-22.6, 0, -21.6), 1.9, "gasto", m)
	for x: float in [-2.6, 2.6]:
		o.caixa("gasto", Vector3(0.7, 3.4, 0.7), Vector3(x, 1.7, 21.6), m)
		o.colide(Vector3(0.7, 3.4, 0.7), Vector3(x, 1.7, 21.6))
	o.placa("CEMITÉRIO", Vector3(0, 3.7, 21.7), Vector3.BACK, 5.0)
	o.caixa("ferro", Vector3(5.2, 0.12, 0.12), Vector3(0, 3.25, 21.6), Pecas3D.FERRO)
	for k in 12:
		var p := Vector3(s.randf_range(-21, 21), -0.1, s.randf_range(-20, 12))
		if absf(p.x) < 5.0 and p.z < -11.5:  # não dentro da capela
			p.x += 8.0
		o.peca("moita", p, s.randf() * TAU, Vector3.ONE * s.randf_range(0.7, 1.4))
	for p: Vector3 in [Vector3(-20, 0, -19), Vector3(20, 0, -18), Vector3(-20.5, 0, 6), Vector3(20.4, 0, 9)]:
		o.peca("carga_arvore_2", p, s.randf() * TAU, Vector3.ONE * 8.0, Color(0.20, 0.30, 0.13).srgb_to_linear() * 1.7)
		f.peca("longe_arvore", p, 0.0, Vector3.ONE * 8.0, Color(0.22, 0.32, 0.14))
		o.colide(Vector3(0.5, 3, 0.5), p + Vector3(0, 1.5, 0))

# ---------- praça, lago, campo e quadra ----------

func _banco(p: Vector3, giro: float) -> void:
	o.peca("carga_banco", p, giro, Vector3.ONE * 3.0)
	o.colide(Vector3(1.8, 0.6, 0.8), p + Vector3(0, 0.3, 0), giro)

func _arvore(p: Vector3, e: float) -> void:
	var c: Color = Terreno.VERDES[s.randi() % 5]
	o.peca("carga_arvore_%d" % (s.randi() % 4), p, s.randf() * TAU, Vector3.ONE * e, c.srgb_to_linear() * 1.7)
	f.peca("longe_arvore", p, 0.0, Vector3.ONE * e, c.darkened(0.42))
	o.colide(Vector3(0.5, 3, 0.5), p + Vector3(0, 1.5, 0))

func _palma(p: Vector3, e: float) -> void:
	o.peca("carga_palmeira_1", p, s.randf() * TAU, Vector3.ONE * e)
	f.peca("longe_palmeira", p, 0.0, Vector3.ONE * e)
	o.colide(Vector3(0.45, 3, 0.45), p + Vector3(0, 1.5, 0))

func _canteiro(p: Vector3, tam: Vector2) -> void:
	o.caixa("cimento", Vector3(tam.x, 0.36, tam.y), p + Vector3(0, 0.15, 0), Color(0.74, 0.70, 0.62), 0.0, 31)
	o.caixa("terreno", Vector3(tam.x - 0.4, 0.38, tam.y - 0.4), p + Vector3(0, 0.16, 0), Color.WHITE, 0.0, 16)
	o.colide(Vector3(tam.x, 0.36, tam.y), p + Vector3(0, 0.15, 0))
	for k in int(tam.x * tam.y / 2.2):
		o.peca(["moita", "carga_flor_amarela", "carga_flor_vermelha"][s.randi() % 3], p + Vector3(s.randf_range(-0.42, 0.42) * tam.x, 0.33, s.randf_range(-0.42, 0.42) * tam.y), s.randf() * TAU, Vector3.ONE * s.randf_range(0.45, 0.8) * (1.0 if s.randf() < 0.4 else 1.6))

func _praca() -> void:
	## O palanque fica ao norte da âncora, como na praça velha: as cenas filmam contando com isso.
	var a: Vector3 = cid.pontos["praca"]
	var y: float = cid.planta.planos["praca"]
	l = {"n": 67, "em": Vector3(a.x, y, a.z), "giro": 0.0, "baixo": y - 0.4}
	s.seed = 67
	o.em(l.em)
	f.em(l.em)
	var p := Vector3(0, 0, -14.5)
	o.caixa("madeira", Vector3(11, 1.1, 5), p + Vector3(0, 0.55, 0), Color(0.52, 0.37, 0.24))
	f.caixa("longe", Vector3(11, 1.1, 5), p + Vector3(0, 0.55, 0), Color(0.42, 0.29, 0.18))
	o.colide(Vector3(11, 1.1, 5), p + Vector3(0, 0.55, 0))
	for x: float in [-5.0, 5.0]:
		o.caixa("madeira", Vector3(0.25, 5.4, 0.25), p + Vector3(x, 2.7, -2.1), Color(0.44, 0.31, 0.2))
		o.colide(Vector3(0.25, 5, 0.25), p + Vector3(x, 2.5, -2.1))
		for k in 4:  # degrau dos lados
			o.caixa("madeira", Vector3(0.32, 0.28, 2.0), p + Vector3(signf(x) * (6.6 - k * 0.32), 0.14 + k * 0.27, 0.6), Color(0.48, 0.34, 0.22))
		o.colide(Vector3(2.0, 0.2, 2.0), p + Vector3(signf(x) * 6.1, 0.48, 0.6), 0.0)
	o.caixa("tinta", Vector3(11, 1.75, 0.15), p + Vector3(0, 4.6, -2.1), Color(0.62, 0.16, 0.13))
	o.placa("PRESIDENTE DE TUDO", p + Vector3(0, 4.6, -2.02), Vector3.BACK, 9.8)
	o.caixa("madeira", Vector3(0.9, 1.15, 0.6), p + Vector3(0, 1.65, 1.5), Color(0.46, 0.32, 0.2))
	o.colide(Vector3(0.9, 1.15, 0.6), p + Vector3(0, 1.65, 1.5))
	o.vara("ferro", p + Vector3(0, 2.2, 1.6), p + Vector3(0, 2.58, 1.62), 0.03, Color(0.3, 0.3, 0.32))
	o.cilindro("ferro", 0.045, 0.055, 0.13, p + Vector3(0, 2.56, 1.62), Color(0.12, 0.12, 0.13), 8)
	for k in 9:  # bandeirinha de poste a poste
		for e: float in [-1.0, 1.0]:
			var q := Vector3(e * (5.0 + k * 1.1), 5.2 - 0.10 * (k * (8 - k)) * 0.5, -16.4 + k * 1.0)
			o.quad("tinta", q + Vector3(-0.2, 0, 0), q + Vector3(0, -0.45, 0), q + Vector3(0.2, 0, 0), q + Vector3(0.2, 0, 0), [Color(0.8, 0.25, 0.2), Color(0.9, 0.72, 0.2), Color(0.2, 0.45, 0.7)][k % 3])
			o.quad("tinta", q + Vector3(0.2, 0, 0), q + Vector3(0, -0.45, 0), q + Vector3(-0.2, 0, 0), q + Vector3(-0.2, 0, 0), [Color(0.8, 0.25, 0.2), Color(0.9, 0.72, 0.2), Color(0.2, 0.45, 0.7)][k % 3])
	for k in 11:  # faixa escura no mosaico
		o.caixa("mosaico", Vector3(0.7, 0.02, 24), Vector3(-25.0 + k * 5.0, 0.008, 0.5), Color(0.86, 0.80, 0.76), 0.0, 16)
	for k in 5:
		o.caixa("mosaico", Vector3(51, 0.02, 0.7), Vector3(0, 0.012, -10.8 + k * 5.6), Color(0.86, 0.80, 0.76), 0.0, 16)
	for q in [[Vector3(11.5, 0, -8.5), Vector2(7, 5)], [Vector3(-13.0, 0, -11.0), Vector2(7, 5)], [Vector3(13.5, 0, 4.5), Vector2(5, 7)], [Vector3(-24.0, 0, -6.0), Vector2(4, 8)]]:
		_canteiro(q[0], q[1])
		_arvore(q[0] + Vector3(0, 0.3, 0), s.randf_range(6.0, 7.5))
	for q: Vector3 in [Vector3(20.0, 0, -12.0), Vector3(-19.5, 0, -14.0), Vector3(19.0, 0, 9.0), Vector3(-27.5, 0, 7.5), Vector3(8.0, 0, 9.5)]:
		_palma(q, s.randf_range(9.0, 12.0))
	for q in [[Vector3(8.6, 0, -2.0), -PI / 2], [Vector3(-9.6, 0, -4.5), PI / 2], [Vector3(6.0, 0, 8.6), PI], [Vector3(-6.4, 0, 8.4), PI]]:
		_banco(q[0], q[1])
	for q: Vector3 in [Vector3(-18, 0, -3), Vector3(16.6, 0, -3)]:  # mesa de dominó
		o.cilindro("cimento", 0.12, 0.12, 0.7, q, LAJE, 8)
		o.cilindro("cimento", 0.5, 0.5, 0.08, q + Vector3(0, 0.7, 0), Color(0.72, 0.70, 0.64), 14)
		for k in 4:
			o.cilindro("cimento", 0.18, 0.2, 0.45, q + Vector3(cos(k * PI / 2), 0, sin(k * PI / 2)) * 0.95, LAJE, 9)
		o.colide(Vector3(1.0, 0.8, 1.0), q + Vector3(0, 0.4, 0))

func _lago() -> void:
	## Lago da avenida: água, beirada de pedra, chorão e banco. A margem de baixo é livre para a foto.
	_abre("lago", 60.0, 34.0, 0.0)
	var m := Vector3(0, 0, -5.0)
	var n := 28
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var p := func(x: float, r: float) -> Vector3:
			var t := 1.0 + 0.10 * sin(x * 3.0) + 0.05 * cos(x * 5.0)
			return m + Vector3(cos(x) * r * 1.7 * t, 0, sin(x) * r * t)
		o.quad("doce", m + Vector3(0, 0.12, 0), p.call(a, 8.6) + Vector3(0, 0.12, 0), p.call(b, 8.6) + Vector3(0, 0.12, 0), p.call(b, 8.6) + Vector3(0, 0.12, 0))
		var u: Vector3 = p.call(a, 8.8)
		var v: Vector3 = p.call(b, 8.8)
		var g := atan2(-(v - u).z, (v - u).x)
		o.caixa("cimento", Vector3(u.distance_to(v) + 0.1, 0.5, 0.55), (u + v) / 2 + Vector3(0, 0.08, 0), Color(0.62, 0.60, 0.55).lightened(0.1 * (k % 2)), g)
		o.colide(Vector3(u.distance_to(v) + 0.1, 0.9, 0.55), (u + v) / 2 + Vector3(0, 0.1, 0), g)
	for q: Vector3 in [Vector3(-24, 0, -11), Vector3(-26, 0, 3), Vector3(24, 0, -10), Vector3(26, 0, 4), Vector3(-9, 0, -15.4), Vector3(10, 0, -15.5)]:
		_arvore(q, s.randf_range(6.5, 9.0))
	for q: Vector3 in [Vector3(-19, 0, 9), Vector3(20, 0, 10), Vector3(-17.5, 0, -14)]:
		_palma(q, s.randf_range(9, 12))
	for x: float in [-11.0, 11.0]:
		_banco(Vector3(x, 0, 8.4), PI)
	for k in 26:
		var a := s.randf() * TAU
		o.peca("moita", m + Vector3(cos(a) * 17.0, -0.05, sin(a) * 9.6 if sin(a) < 0.3 else -9.6), s.randf() * TAU, Vector3.ONE * s.randf_range(0.6, 1.3))
	o.caixa("mosaico", Vector3(26, 0.05, 3.4), Vector3(0, 0.03, 9.6), Color.WHITE, 0.0, 16)

func _campo() -> void:
	## Várzea: terra batida, trave torta, arquibancada de tábua e barraca.
	_abre("campo", 60.0, 41.0, 0.0)
	var cal := Color(0.84, 0.83, 0.78)
	for x: float in [-27.0, 0.0, 27.0]:
		o.caixa("tinta", Vector3(0.14, 0.02, 36), Vector3(x, 0.05, 0), cal, 0.0, 16)
	for z: float in [-18.0, 18.0]:
		o.caixa("tinta", Vector3(54, 0.02, 0.14), Vector3(0, 0.05, z), cal, 0.0, 16)
	for k in 24:
		var a := TAU * k / 24
		o.caixa("tinta", Vector3(1.4, 0.02, 0.12), Vector3(cos(a) * 5.2, 0.05, sin(a) * 5.2), cal, -a + PI / 2, 16)
	for e: float in [-1.0, 1.0]:
		o.caixa("tinta", Vector3(0.12, 0.02, 16), Vector3(e * 19.0, 0.05, 0), cal, 0.0, 16)
		for z: float in [-8.0, 8.0]:
			o.caixa("tinta", Vector3(8.0, 0.02, 0.12), Vector3(e * 23.0, 0.05, z), cal, 0.0, 16)
		var x: float = e * 27.0
		for z: float in [-3.6, 3.6]:
			o.vara("tinta", Vector3(x, -0.2, z), Vector3(x, 2.44, z), 0.13, cal)
			o.colide(Vector3(0.14, 2.4, 0.14), Vector3(x, 1.2, z))
			o.vara("ferro", Vector3(x, 2.4, z), Vector3(x + e * 1.6, 0, z), 0.05, Color(0.6, 0.6, 0.6))
		o.vara("tinta", Vector3(x, 2.44, -3.66), Vector3(x, 2.44, 3.66), 0.13, cal)
		for k in 15:  # rede
			var z := -3.6 + k * 0.514
			o.vara("ferro", Vector3(x, 2.4, z), Vector3(x + e * 1.6, 0.02, z), 0.015, Color(0.75, 0.75, 0.75))
		for y: float in [0.5, 1.0, 1.5, 2.0]:
			o.vara("ferro", Vector3(x + e * 1.6 * (1.0 - y / 2.4), y, -3.6), Vector3(x + e * 1.6 * (1.0 - y / 2.4), y, 3.6), 0.015, Color(0.75, 0.75, 0.75))
	for k in 3:
		o.caixa("madeira", Vector3(24, 0.07, 0.6), Vector3(0, 0.45 + k * 0.42, -19.0 - k * 0.7), Color(0.50, 0.38, 0.26))
		o.colide(Vector3(24, 0.45 + k * 0.42, 0.7), Vector3(0, (0.45 + k * 0.42) / 2, -19.0 - k * 0.7))
		for x in 9:
			o.caixa("ferro", Vector3(0.07, 0.45 + k * 0.42, 0.07), Vector3(-12 + x * 3.0, (0.45 + k * 0.42) / 2, -19.0 - k * 0.7), Pecas3D.FERRO)
	for k in 14:  # pneu enterrado na beira
		o.peca("carga_old_tyre", Vector3(-28.0 + k * 1.3, 0.18, 19.4), 0.0, Vector3.ONE)
	for q: Vector3 in [Vector3(-29, 0, -19.6), Vector3(29, 0, -19.6), Vector3(29, 0, 19.4), Vector3(-15.5, 0, -20.0)]:
		_arvore(q, s.randf_range(7, 9))
	for x: float in [-28.4, 28.4]:
		for z: float in [-10.0, 10.0]:  # refletor
			o.vara("cimento", Vector3(x, 0, z), Vector3(x, 9.0, z), 0.24, LAJE)
			o.caixa("ferro", Vector3(0.3, 0.6, 1.6), Vector3(x, 9.0, z), Color(0.35, 0.36, 0.36))
			o.caixa("bulbo", Vector3(0.06, 0.4, 1.4), Vector3(x - signf(x) * 0.17, 9.0, z), Color.WHITE)
			o.colide(Vector3(0.3, 6, 0.3), Vector3(x, 3, z))

func _quadra() -> void:
	_abre("quadra", 64.0, 30.0, 0.0)
	var m := Vector3(-4.0, 0, 2.6)
	var cal := Color(0.86, 0.85, 0.80)
	o.caixa("pintura", Vector3(38, 0.03, 20), m + Vector3(0, 0.005, 0), Color(0.56, 0.27, 0.20), 0.0, 16)
	o.caixa("pintura", Vector3(32, 0.05, 16), m + Vector3(0, 0.005, 0), Color(0.22, 0.42, 0.50), 0.0, 16)
	for x: float in [-16.0, 0.0, 16.0]:
		o.caixa("tinta", Vector3(0.1, 0.02, 16), m + Vector3(x, 0.04, 0), cal, 0.0, 16)
	for z: float in [-8.0, 8.0]:
		o.caixa("tinta", Vector3(32, 0.02, 0.1), m + Vector3(0, 0.04, z), cal, 0.0, 16)
	for k in 20:
		var a := TAU * k / 20
		o.caixa("tinta", Vector3(0.98, 0.02, 0.1), m + Vector3(cos(a) * 3.0, 0.04, sin(a) * 3.0), cal, -a + PI / 2, 16)
	for e: float in [-1.0, 1.0]:
		var x: float = e * 16.2
		for z: float in [-1.5, 1.5]:
			o.vara("tinta", m + Vector3(x, 0, z), m + Vector3(x, 2.1, z), 0.11, cal)
			o.colide(Vector3(0.12, 2.1, 0.12), m + Vector3(x, 1.05, z))
		o.vara("tinta", m + Vector3(x, 2.1, -1.55), m + Vector3(x, 2.1, 1.55), 0.11, cal)
		o.vara("ferro", m + Vector3(e * 18.0, 0, 0), m + Vector3(e * 18.0, 3.5, 0), 0.16, Pecas3D.FERRO)
		o.vara("ferro", m + Vector3(e * 18.0, 3.5, 0), m + Vector3(e * 16.6, 3.5, 0), 0.10, Pecas3D.FERRO)
		o.caixa("tinta", Vector3(0.06, 1.05, 1.7), m + Vector3(e * 16.5, 3.4, 0), cal)
		o.cilindro("ferro", 0.24, 0.24, 0.04, m + Vector3(e * 16.15, 3.0, 0), Color(0.80, 0.32, 0.12), 12, false)
		o.colide(Vector3(0.2, 3.4, 0.2), m + Vector3(e * 18.0, 1.7, 0))
		for k in 7:  # alambrado
			o.vara("ferro", m + Vector3(e * 19.4, 0, -10 + k * 3.33), m + Vector3(e * 19.4, 3.4, -10 + k * 3.33), 0.07, Color(0.45, 0.47, 0.47))
		for y: float in [0.1, 1.7, 3.4]:
			o.vara("ferro", m + Vector3(e * 19.4, y, -10), m + Vector3(e * 19.4, y, 10), 0.05, Color(0.45, 0.47, 0.47))
		for k in 40:
			o.vara("ferro", m + Vector3(e * 19.4, 0.05, -10 + k * 0.5), m + Vector3(e * 19.4, 3.4, -10 + k * 0.5), 0.012, Color(0.55, 0.57, 0.57))
		o.colide(Vector3(0.12, 3.4, 20), m + Vector3(e * 19.4, 1.7, 0))
	for k in 3:
		o.caixa("cimento", Vector3(26, 0.42 + k * 0.42, 0.9), m + Vector3(0, 0.21 + k * 0.21, -10.6 - k * 0.9), LAJE.lightened(0.05))
		o.colide(Vector3(26, 0.42 + k * 0.42, 0.9), m + Vector3(0, 0.21 + k * 0.21, -10.6 - k * 0.9))
	o.placa("QUADRA DA VILA", Vector3(24.0, 2.6, 13.2), Vector3.BACK, 6.0)
	for x: float in [21.4, 26.6]:
		o.vara("ferro", Vector3(x, 0, 13.1), Vector3(x, 3.2, 13.1), 0.10, Pecas3D.FERRO)
	for q: Vector3 in [Vector3(21, 0, -6), Vector3(27, 0, 1), Vector3(-28, 0, -8), Vector3(-29, 0, 7)]:
		_arvore(q, s.randf_range(6, 7.5))
	for q: Vector3 in [Vector3(22, 0, 6), Vector3(-26, 0, 10)]:
		_banco(q, PI)

func _muro_da_frente() -> void:
	## O muro pichado da entrada, com terreno baldio atrás.
	_abre("muro", 30.0, 16.0, 0.0)
	var z := d / 2 - 0.3
	var cor := Color(0.70, 0.65, 0.57)
	_muro(Vector3(-15, 0, z), Vector3(15, 0, z), 2.75, "gasto", cor)
	_muro(Vector3(-15, 0, z - 14), Vector3(-15, 0, z), 2.4, "tijolo", TIJOLO)
	_muro(Vector3(15, 0, z), Vector3(15, 0, z - 14), 2.4, "tijolo", TIJOLO)
	o.placa("p_mdk", Vector3(9.0, 1.35, z + 0.10), Vector3.BACK, 4.6)
	o.placa("p_cebola", Vector3(1.8, 1.35, z + 0.10), Vector3.BACK, 6.4)
	o.placa("p_67", Vector3(-4.6, 1.4, z + 0.10), Vector3.BACK, 2.3)
	o.placa("p_vila", Vector3(-10.4, 1.3, z + 0.10), Vector3.BACK, 5.0)
	for k in 14:
		o.peca("moita" if k % 3 else "bananeira", Vector3(s.randf_range(-13, 13), -0.1, s.randf_range(-7, 5)), s.randf() * TAU, Vector3.ONE * s.randf_range(1.0, 2.6))
	o.peca("carga_covered_car", Vector3(-9, 0, 1), 0.7)
	o.colide(Vector3(1.8, 1.4, 4.2), Vector3(-9, 0.7, 1), 0.7)

# ---------- trem ----------

func _planejar_trem() -> void:
	var c := cid.regiao.trem
	var total := c.get_baked_length()
	var melhor := INF
	var y := []
	var n := int(total / 2.0)
	for k in n + 1:
		var p := c.sample_baked(k * 2.0)
		var r := cid.ruas.perto(p, 20.0)
		var chao := cid.regiao.altura(p.x, p.z)
		var na_rua := false
		if not r.is_empty():
			var e: Dictionary = cid.ruas.trechos[r.trecho]
			if e.tipo == "rodovia" and k * 2.0 < 700.0 and r.longe < melhor:
				melhor = r.longe
				_viaduto = k * 2.0
			na_rua = r.longe < e.largura / 2 + Vias.CALCADA + 0.6
			if na_rua:
				chao = r.em.y + 0.02
		y.append([p, chao, na_rua])
	for k in n + 1:
		var alto := VAO - maxf(0.0, absf(k * 2.0 - _viaduto) - 14.0) * RAMPA
		var chao := 0.0
		var soma := 0
		for q in range(maxi(0, k - 3), mini(n, k + 3) + 1):
			chao += y[q][1]
			soma += 1
		chao = y[k][1] if y[k][2] else chao / soma + 0.32
		var p: Vector3 = y[k][0]
		var a: Vector3 = y[maxi(0, k - 1)][0]
		var b: Vector3 = y[mini(n, k + 1)][0]
		_trilho.append([Vector3(p.x, maxf(chao, alto), p.z), ((b - a) * Vector3(1, 0, 1)).normalized(), cid.regiao.altura(p.x, p.z), y[k][2] and alto < chao])
	for k in range(0, n - 1, 6):
		_marca(_trilho[k][0], "_trem", [k, mini(k + 6, n)])

func _trem(x: Array) -> void:
	var ferro := Color(0.40, 0.33, 0.28)
	for k in range(x[0], x[1]):
		var a: Array = _trilho[k]
		var b: Array = _trilho[k + 1]
		var wa: Vector3 = a[1].cross(Vector3.UP)
		var wb: Vector3 = b[1].cross(Vector3.UP)
		var pa: Vector3 = a[0]
		var pb: Vector3 = b[0]
		var vao: float = pa.y - a[2]
		var rua: bool = a[3] or b[3]
		for l_: float in [-0.75, 0.75]:
			for q in [[-0.04, 0.04]]:
				var h := Vector3(0, 0.15 if not rua else 0.03, 0)
				o.quad("ferro", pa + wa * (l_ + q[0]) + h, pb + wb * (l_ + q[0]) + h, pb + wb * (l_ + q[1]) + h, pa + wa * (l_ + q[1]) + h, ferro.lightened(0.25))
				if not rua:
					o.quad("ferro", pb + wb * (l_ + 0.04), pb + wb * (l_ + 0.04) + h, pa + wa * (l_ + 0.04) + h, pa + wa * (l_ + 0.04), ferro)
					o.quad("ferro", pa + wa * (l_ - 0.04), pa + wa * (l_ - 0.04) + h, pb + wb * (l_ - 0.04) + h, pb + wb * (l_ - 0.04), ferro)
		if rua:
			continue
		for d_: float in [0.35, 1.05, 1.75]:
			var m := pa.lerp(pb, d_ / 2.0)
			o.em(m, atan2(a[1].x, a[1].z))
			o.caixa("madeira", Vector3(2.5, 0.12, 0.24), Vector3(0, 0.0, 0), Color(0.34, 0.26, 0.2), 0.0, 23)
			o.em(Vector3.ZERO)
		if vao < 1.6:  # lastro de brita
			var baixo := Vector3(0, -0.75 - maxf(0.0, vao), 0)
			o.quad("brita", pa - wa * 1.7, pb - wb * 1.7, pb + wb * 1.7, pa + wa * 1.7)
			for e: float in [1.0, -1.0]:
				var p := [pa + wa * 1.7 * e, pb + wb * 1.7 * e, pb + wb * (2.6 + vao) * e + baixo, pa + wa * (2.6 + vao) * e + baixo]
				if e > 0:
					o.quad("brita", p[0], p[1], p[2], p[3])
				else:
					o.quad("brita", p[3], p[2], p[1], p[0])
				o.pisa(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]))
			o.pisa(PackedVector3Array([pa - wa * 1.7, pb - wb * 1.7, pb + wb * 1.7, pa - wa * 1.7, pb + wb * 1.7, pa + wa * 1.7]))
			continue
		_tabuleiro(k, pa, pb, a, vao)

func _tabuleiro(k: int, pa: Vector3, pb: Vector3, a: Array, vao: float) -> void:
	## O viaduto da entrada da cidade: laje, mureta, viga e pilar aos pares.
	var con := Color(0.50, 0.47, 0.42)
	var v := pb - pa
	o.t = Transform3D(Basis.looking_at(v.normalized()), (pa + pb) / 2)
	o.pe = pa.y - 3.4
	var comp := v.length() + 0.04
	o.caixa("cimento", Vector3(7.4, 0.9, comp), Vector3(0, -0.52, 0), con, 0.0, 60)
	for e: float in [-1.0, 1.0]:
		o.caixa("cimento", Vector3(0.32, 1.9, comp), Vector3(e * 3.7, 0.05, 0), con.lightened(0.05), 0.0, 60)
		o.caixa("cimento", Vector3(0.44, 0.14, comp), Vector3(e * 3.7, 1.02, 0), con.lightened(0.12), 0.0, 60)
	o.colide(Vector3(7.6, 0.9, comp), Vector3(0, -0.52, 0))
	for e: float in [-1.0, 1.0]:
		o.colide(Vector3(0.32, 1.9, comp), Vector3(e * 3.7, 0.05, 0))
	if vao < 3.0:  # encontro: parede cheia até o chão
		o.t = Transform3D(Basis(Vector3.UP, atan2(a[1].x, a[1].z)), Vector3(pa.x, a[2], pa.z).lerp(Vector3(pb.x, a[2], pb.z), 0.5))
		o.caixa("cimento", Vector3(7.0, vao + 1.0, comp), Vector3(0, vao / 2 - 0.6, 0), con.darkened(0.08), 0.0, 15)
		o.colide(Vector3(7.0, vao + 1.0, comp), Vector3(0, vao / 2 - 0.6, 0))
		o.em(Vector3.ZERO)
		return
	var s_ := k * 2.0 - _viaduto
	var perto_da_rua := absf(s_) < 11.0
	if (not perto_da_rua and k % 7 == 0) or absf(absf(s_) - 12.0) <= 1.0 and k % 2 == 0:
		var p := Vector3(pa.x, a[2], pa.z)
		if cid.ruas.perto(p, 30.0).get("longe", 99.0) > 8.6 or absf(s_) < 13.0:
			o.em(p, atan2(a[1].x, a[1].z))
			o.caixa("cimento", Vector3(7.0, 1.0, 1.6), Vector3(0, vao - 1.45, 0), con)
			for e: float in [-2.1, 2.1]:
				o.cilindro("cimento", 0.68, 0.62, vao - 1.5, Vector3(e, -0.4, 0), con, 16, false)
				o.colide(Vector3(1.2, vao, 1.2), Vector3(e, vao / 2 - 0.4, 0))
	if absi(int(s_)) <= 1 and k % 2 == int(_viaduto / 2.0) % 2:  # placa e pichação, nos dois lados
		o.em(Vector3(pa.x, pa.y, pa.z), atan2(a[1].x, a[1].z))
		for e: float in [-1.0, 1.0]:
			var n := Vector3(e, 0, 0)
			var x := 3.70 * e
			o.caixa("ferro", Vector3(0.10, 2.4, 7.6), Vector3(x + e * 0.32, 2.0, e * 2.6), Color(0.34, 0.36, 0.36))
			o.placa("e_centro", Vector3(x + e * 0.39, 2.0, e * 2.6), n, 7.4)
			o.placa("p_mandrake", Vector3(x + e * 0.18, 0.05, -e * 6.4), n, 8.2)
	o.em(Vector3.ZERO)

# ---------- canal ----------

func _planejar_canal() -> void:
	var c := Curve3D.new()
	for p in cid.dados_json.canal:
		c.add_point(Vector3(p[0], 0, p[1]))
	var total := c.get_baked_length()
	var n := int(total / 4.0)
	for k in n + 1:
		var p := c.sample_baked(total * k / n)
		var a := c.sample_baked(maxf(0.0, total * k / n - 2.0))
		var b := c.sample_baked(minf(total, total * k / n + 2.0))
		var v := (b - a).normalized()
		var w_ := v.cross(Vector3.UP)
		# a margem é a do terreno antes do buraco: a de 14 m para o lado
		var y := maxf(cid.regiao.altura(p.x + w_.x * 16, p.z + w_.z * 16), cid.regiao.altura(p.x - w_.x * 16, p.z - w_.z * 16))
		_canal.append([Vector3(p.x, minf(y, 0.3) + 0.02, p.z), v])
		if k > 0:
			_marca(p, "_corte", k)
	for i in cid.ruas.trechos.size():
		var e: Dictionary = cid.ruas.trechos[i]
		for k in range(1, _canal.size()):
			var a: Vector3 = _canal[k - 1][0]
			var b: Vector3 = _canal[k][0]
			var q: Vector3 = e.curva.get_closest_point((a + b) / 2)
			if Vector2(q.x - (a.x + b.x) / 2, q.z - (a.z + b.z) / 2).length() < 2.1:
				var d_: float = e.curva.get_closest_offset(q)
				if _pontes.all(func(x): return x[0].distance_to(q) > 12.0):
					_pontes.append([q, cid.ruas.direcao([i, 1], d_), e.largura / 2 + Vias.CALCADA])
					_marca(q, "_ponte", _pontes[-1])

func _corte(k: int) -> void:
	var a: Array = _canal[k - 1]
	var b: Array = _canal[k]
	var wa: Vector3 = a[1].cross(Vector3.UP)
	var wb: Vector3 = b[1].cross(Vector3.UP)
	var ya := maxf(a[0].y - FUNDO, cid.regiao.mar - 0.9)
	var yb := maxf(b[0].y - FUNDO, cid.regiao.mar - 0.9)
	var con := Color(0.60, 0.57, 0.51)
	var fa := Vector3(a[0].x, ya, a[0].z)
	var fb := Vector3(b[0].x, yb, b[0].z)
	o.em(Vector3.ZERO)
	o.pe = ya - 0.6
	o.quad("cimento", fa - wa * 4.0, fb - wb * 4.0, fb + wb * 4.0, fa + wa * 4.0, con.darkened(0.2))
	var agua := Vector3(0, 0.45, 0)
	if yb + 0.45 > cid.regiao.mar:
		var u := k * 4.0
		o.quad("corrente", fa - wa * 3.99 + agua, fb - wb * 3.99 + agua, fb + wb * 3.99 + agua, fa + wa * 3.99 + agua, Color.WHITE, [Vector2(0, u - 4), Vector2(0, u), Vector2(8, u), Vector2(8, u - 4)])
	o.pisa(PackedVector3Array([fa - wa * 4.0, fb - wb * 4.0, fb + wb * 4.0, fa - wa * 4.0, fb + wb * 4.0, fa + wa * 4.0]))
	var ponte := _pontes_perto((a[0] + b[0]) / 2)
	for e: float in [-1.0, 1.0]:
		var pa: Vector3 = a[0] + wa * 4.0 * e
		var pb: Vector3 = b[0] + wb * 4.0 * e
		var da := Vector3(pa.x, ya - 0.2, pa.z)
		var db := Vector3(pb.x, yb - 0.2, pb.z)
		if e > 0:
			o.quad("cimento", db, pb, pa, da, con)
		else:
			o.quad("cimento", da, pa, pb, db, con)
		o.pisa(PackedVector3Array([da, pa, pb, da, pb, db]))
		if ponte:
			continue
		# mureta e a pichação dela, dos dois lados
		var g := atan2((pb - pa).x, (pb - pa).z)
		var m := (pa + pb) / 2 + (wa + wb) / 2 * e * 0.22
		o.em(m, g)
		var comp := pa.distance_to(pb) + 0.05
		o.caixa("gasto", Vector3(0.24, 1.0, comp), Vector3(0, 0.35, 0), con.lightened(0.18))
		o.caixa("cimento", Vector3(0.34, 0.08, comp), Vector3(0, 0.88, 0), con.lightened(0.05))
		o.colide(Vector3(0.24, 2.0, comp), Vector3(0, 0.5, 0))
		if k % 5 == (1 if e > 0 else 3):  # dentro do canal, para quem olha do outro lado
			var nome: String = PICHO[(k * 3 + int(e)) % PICHO.size()]
			var lado := Vector3(-1, 0, 0) if (Basis(Vector3.UP, g) * Vector3(-1, 0, 0)).dot(wa * e) < 0.0 else Vector3(1, 0, 0)
			o.placa(nome, Vector3(0, -1.5, 0) + lado * 0.26, lado, minf(7.0, 2.1 * Obra.letreiros[nome][4]), Color(0.78, 0.77, 0.74))
		o.em(Vector3.ZERO)
	if k == 1:  # boca da galeria
		o.em(a[0], atan2(a[1].x, a[1].z))
		o.caixa("cimento", Vector3(9.4, FUNDO + 1.6, 0.6), Vector3(0, -FUNDO / 2 + 0.5, -0.25), con)
		o.caixa("tinta", Vector3(5.6, 2.3, 0.05), Vector3(0, -FUNDO + 1.2, 0.08), Color(0.03, 0.03, 0.03), 0.0, 1)
		o.colide(Vector3(9.4, FUNDO + 1.6, 0.6), Vector3(0, -FUNDO / 2 + 0.5, -0.25))
		for x in 6:
			o.vara("ferro", Vector3(-2.5 + x, -FUNDO, 0.14), Vector3(-2.5 + x, -FUNDO + 2.4, 0.14), 0.07, Color(0.36, 0.24, 0.17))
	o.em(Vector3.ZERO)

func no_canal(p: Vector3) -> bool:
	return _canal.any(func(x): return absf(x[0].x - p.x) < 17.0 and absf(x[0].z - p.z) < 4.0)

func _pontes_perto(p: Vector3) -> bool:
	return cid.marcos._pontes.any(func(x): return absf((p - x[0]).dot((x[1] as Vector3).cross(Vector3.UP))) < x[2] + 1.6 and (p - x[0]).length() < 26.0)

func _ponte(x: Array) -> void:
	## Onde a rua cruza o canal: viga embaixo e guarda-corpo nas duas calçadas.
	var g := atan2(x[1].x, x[1].z)
	o.em(x[0], g)
	var con := Color(0.66, 0.63, 0.57)
	var comp := 13.0
	o.caixa("cimento", Vector3(x[2] * 2.0, 0.6, comp), Vector3(0, -0.45, 0), con.darkened(0.15), 0.0, 47)
	for e: float in [-1.0, 1.0]:
		var u: float = e * (x[2] - 0.12)
		o.caixa("cimento", Vector3(0.24, 0.9, comp), Vector3(u, -0.25, 0), con)
		for k in 6:
			o.caixa("cimento", Vector3(0.22, 0.85, 0.22), Vector3(u, 0.6, -comp / 2 + 0.2 + k * (comp - 0.4) / 5), con)
		for y: float in [0.45, 0.98]:
			o.caixa("cimento", Vector3(0.16, 0.13, comp), Vector3(u, y, 0), con.lightened(0.08))
		o.colide(Vector3(0.24, 1.6, comp), Vector3(u, 0.4, 0))

# ---------- morro, praia e roça ----------

func _viela(x: Array) -> void:
	## Escadaria: degrau onde é íngreme, cimento corrido onde não é. Pisa-se numa rampa.
	var a: Vector3 = x[0]
	var b: Vector3 = x[1]
	var v := (b - a) * Vector3(1, 0, 1)
	var comp := v.length()
	if comp < 0.2:
		return
	v = v.normalized()
	var w_ := v.cross(Vector3.UP) * 0.95
	var sobe := b.y - a.y
	o.em(Vector3.ZERO)
	o.pe = minf(a.y, b.y) - 3.0
	var cor := Color(0.66, 0.64, 0.59)
	o.pisa(PackedVector3Array([a - w_, b - w_, b + w_, a - w_, b + w_, a + w_]))
	if absf(sobe) / comp < 0.22:
		o.quad("cimento", a - w_, b - w_, b + w_, a + w_, cor)
	else:
		var n := maxi(2, roundi(absf(sobe) / 0.19))
		o.em((a + b) / 2, atan2(v.x, v.z))
		for k in n:
			var y := (k + (1.0 if sobe > 0 else 0.0)) / n * sobe - sobe / 2
			o.caixa("cimento", Vector3(1.9, 0.34, comp / n + 0.03), Vector3(0, y - 0.17, -comp / 2 + (k + 0.5) * comp / n), cor.darkened(0.06 * (k % 2)), 0.0, 31)
		o.em(Vector3.ZERO)
	for e: float in [-1.0, 1.0]:  # muretinha dos lados
		var p := a + w_ * e
		var q := b + w_ * e
		if e > 0:
			o.quad("cimento", p - Vector3(0, 1.4, 0), p, q, q - Vector3(0, 1.4, 0), cor.darkened(0.15))
		else:
			o.quad("cimento", q - Vector3(0, 1.4, 0), q, p, p - Vector3(0, 1.4, 0), cor.darkened(0.15))
	if x[2] % 5 == 2:  # corrimão num trecho sim, noutro não
		for k in 3:
			var p := a.lerp(b, k / 2.0) + w_ * 0.95
			o.vara("ferro", p, p + Vector3(0, 0.95, 0), 0.05, Color(0.30, 0.42, 0.55))
		o.vara("ferro", a + w_ * 0.95 + Vector3(0, 0.95, 0), b + w_ * 0.95 + Vector3(0, 0.95, 0), 0.05, Color(0.30, 0.42, 0.55))

func _sombrinha(x: Array) -> void:
	var c: Color = [Color(0.86, 0.68, 0.18), Color(0.76, 0.20, 0.20), Color(0.18, 0.46, 0.74), Color(0.90, 0.88, 0.82), Color(0.20, 0.58, 0.44)][x[1] % 5]
	o.em(x[0], (x[1] % 60) * 0.1)
	o.peca("guarda_sol", Vector3.ZERO, 0.0, Vector3.ONE, c)
	for e: float in [-1.0, 1.0]:
		o.caixa("tinta", Vector3(0.55, 0.05, 1.5), Vector3(e * 0.8, 0.28, 0.5), Color(0.88, 0.87, 0.82))
		o.caixa("tinta", Vector3(0.5, 0.24, 0.06), Vector3(e * 0.8, 0.13, 1.1), Color(0.75, 0.74, 0.70))

func _roca(i: int) -> void:
	## Fileiras de milho.
	var q: Array = cid.planta.fazenda[i]
	o.em(Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))
	s.seed = 900 + i
	for a in int(q[3] / 2.6):
		for b in int(q[4] / 1.5):
			var p := Vector3(-q[3] / 2 + a * 2.6 + s.randf_range(-0.2, 0.2), 0, -q[4] / 2 + b * 1.5)
			var m := o.t * p
			var t := s.randf_range(1.0, 1.25)
			o.solta("moita", Transform3D(Basis(Vector3.UP, s.randf() * TAU).scaled(Vector3(1.5, s.randf_range(2.6, 3.4), 1.5)), Vector3(m.x, cid.regiao.altura(m.x, m.z), m.z)), Color(1.0 * t, 0.98, 0.7).lerp(Color.WHITE, 0.3))
