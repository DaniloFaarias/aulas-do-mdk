class_name ColegioDentro
extends Node3D
## O colégio por dentro: saguão, refeitório, diretoria, sala do inspetor, corredor, biblioteca,
## manutenção, duas salas de aula em cima e o dormitório no prédio dele.
## Cada cômodo é uma obra com a sua camada de luz: lâmpada de um não clareia nem pesa no outro.

const F := ColegioFora.PISO       ## piso do térreo
const CIMA := F + 4.12            ## piso do mezanino
const TETO := F + 8.2             ## teto do saguão
const BAIXO := F + 3.9            ## teto do térreo
const GRUPO := "colegio_nav"
const GRUPO_DORM := "colegio_nav_dorm"
const FORMA := {"saguao": 1, "refeitorio": 2, "diretoria": 3, "inspetor": 4, "corredor": 5, "biblioteca": 6, "manutencao": 7, "sala_1": 8, "sala_2": 9, "dormitorio": 11}  ## bit da camada de luz

var portas: Array[ColegioPorta] = []
var entrada: ColegioPorta         ## a porta da frente
var luzes: Array = []             ## [luz, força, "lampada" ou "dia", falha]
var dormitorio: Node3D            ## nó do prédio do dormitório
var _bulbo := StandardMaterial3D.new()      ## tudo o que brilha quando tem energia
var _ceu_janela: StandardMaterial3D         ## vidro leitoso, com a luz de fora
var _vitral: StandardMaterial3D
var _acaso := RandomNumberGenerator.new()
var _lam: StandardMaterial3D
var _lam2: StandardMaterial3D
var _par: StandardMaterial3D
var _tet: StandardMaterial3D
var _ouro: StandardMaterial3D
var _ferro: StandardMaterial3D
var _pisca := 0.0
var _falha := 1.0
var acesa := false

func montar() -> void:
	_acaso.seed = 76
	_bulbo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lam = ColegioObra.tex("lambri", 1.6, Color(0.80, 0.78, 0.78), true, 0.6)
	_lam2 = ColegioObra.tex("lambri", 1.6, Color.WHITE, true, 0.6)
	_par = ColegioObra.tex("parede", 3.0, Color.WHITE, true)
	_tet = ColegioObra.tex("teto", 4.0, Color(0.95, 0.93, 0.88), true)
	_ouro = ColegioObra.liso(Color(0.78, 0.58, 0.24), true, 0.35)
	_ferro = ColegioObra.liso(Color(0.13, 0.13, 0.14), true, 0.5)
	_ceu_janela = ColegioObra.figura("leitoso").duplicate()
	_ceu_janela.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vitral = ColegioObra.figura("vitral").duplicate()
	_vitral.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_base()
	_saguao()
	_refeitorio()
	_diretoria()
	_sala_do_inspetor()
	_corredor()
	_biblioteca()
	_manutencao()
	_sala_de_aula("sala_1", "SALA 1", -1.0, "lousa_1")
	_sala_de_aula("sala_2", "SALA 2", 1.0, "lousa_2")
	_quartos()
	for p in portas:
		if not p.get_parent():
			add_child(p)

# ---------- ferramentas ----------

func _obra(nome: String, piso := F) -> ColegioObra:
	var o := ColegioObra.new()
	o.luz = 1 << int(FORMA[nome])
	o.interior = true
	o.pe = piso
	o.grupo = GRUPO if nome != "dormitorio" else GRUPO_DORM
	return o

func _pano(o: ColegioObra, x0: float, x1: float, z0: float, z1: float, lado: String, y0: float, y1: float, vaos := [], barra := 1.3, mat: Material = null, mat_barra: Material = null) -> void:
	## Uma parede vista de dentro, com o colisor por fora dela. vaos: [centro, largura, altura].
	var n: Vector3 = {"n": Vector3.BACK, "s": Vector3.FORWARD, "o": Vector3.RIGHT, "l": Vector3.LEFT}[lado]
	var ao_x := lado in ["n", "s"]
	var de := x0 if ao_x else z0
	var ate := x1 if ao_x else z1
	var fixo: float = {"n": z0, "s": z1, "o": x0, "l": x1}[lado]
	var p := mat if mat else _par
	var b := mat_barra if mat_barra else _lam
	var no := func(s: float, y: float) -> Vector3: return Vector3(s, y, fixo) if ao_x else Vector3(fixo, y, s)
	var pedaco := func(s0: float, s1: float, a: float, c: float) -> void:
		if s1 - s0 < 0.01 or c - a < 0.01:
			return
		var m := (s0 + s1) / 2
		var corte := clampf(y0 + barra, a, c)
		if corte > a:
			o.face(no.call(m, (a + corte) / 2), n, s1 - s0, corte - a, b)
			if barra > 0.0 and corte < c:
				var t: Vector3 = no.call(m, corte) + n * 0.03
				o.caixa(Vector3(s1 - s0, 0.09, 0.07) if ao_x else Vector3(0.07, 0.09, s1 - s0), t, _lam2, false)
		if c > corte:
			o.face(no.call(m, (corte + c) / 2), n, s1 - s0, c - corte, p)
		o.colisor(Vector3(s1 - s0, c - a, 0.3) if ao_x else Vector3(0.3, c - a, s1 - s0), no.call(m, (a + c) / 2) - n * 0.15)
		if s1 - s0 > 0.6 and c - a > 1.0:
			o.tapume(Vector3(s1 - s0 + 0.2, c - a + 0.2, 0.05) if ao_x else Vector3(0.05, c - a + 0.2, s1 - s0 + 0.2), no.call(m, (a + c) / 2) - n * 0.06)
	vaos.sort_custom(func(q, r): return q[0] < r[0])
	var s := de
	for v in vaos:
		pedaco.call(s, v[0] - v[1] / 2, y0, y1)
		pedaco.call(v[0] - v[1] / 2, v[0] + v[1] / 2, y0 + v[2], y1)
		s = v[0] + v[1] / 2
	pedaco.call(s, ate, y0, y1)

func _comodo(o: ColegioObra, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, piso: Material, vaos: Dictionary, barra := 1.3, mat: Material = null, mat_barra: Material = null) -> void:
	## Piso, teto e quatro paredes.
	o.quad(piso, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1))
	o.quad(_tet, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0))
	o.colisor(Vector3(x1 - x0, 0.2, z1 - z0), Vector3((x0 + x1) / 2, y1 + 0.1, (z0 + z1) / 2))
	for l in ["n", "s", "l", "o"]:
		_pano(o, x0, x1, z0, z1, l, y0, y1, vaos.get(l, []), barra, mat, mat_barra)

func _vigas(o: ColegioObra, x0: float, x1: float, z0: float, z1: float, y: float, passo: float) -> void:
	var n := maxi(2, roundi((x1 - x0) / passo))
	for i in range(1, n):
		var x := lerpf(x0, x1, float(i) / n)
		o.caixa(Vector3(0.24, 0.26, z1 - z0), Vector3(x, y - 0.13, (z0 + z1) / 2), _lam, false)

func _janela(o: ColegioObra, p: Vector3, n: Vector3, w := 1.5, h := 2.2) -> void:
	o.face(p + n * 0.03, n, w + 0.34, h + 0.34, _lam2)
	o.imagem(_ceu_janela, p + n * 0.05, n, w, h)
	o.caixa(Vector3(w + 0.5, 0.08, 0.26) if absf(n.z) > 0.5 else Vector3(0.26, 0.08, w + 0.5), p + n * 0.1 - Vector3(0, h / 2 + 0.2, 0), _lam2, false)

func _porta(o: ColegioObra, p: Vector3, giro: float, larg: float, alt: float, sala: String, camada_de: Array, prof := 0.42) -> ColegioPorta:
	## Batente na obra e a porta no lugar. p é o meio do vão, no piso. camada_de: os cômodos que a iluminam.
	o.em(p, giro)
	for s in [-1.0, 1.0]:
		o.caixa(Vector3(0.14, alt + 0.02, prof), Vector3(s * (larg / 2 + 0.05), alt / 2, 0), _lam2, false)
		for f in [-1.0, 1.0]:
			o.caixa(Vector3(0.2, alt + 0.1, 0.05), Vector3(s * (larg / 2 + 0.1), alt / 2 + 0.05, f * prof / 2), _lam, false)
	o.caixa(Vector3(larg + 0.24, 0.14, prof), Vector3(0, alt + 0.05, 0), _lam2, false)
	for f in [-1.0, 1.0]:
		o.caixa(Vector3(larg + 0.56, 0.28, 0.06), Vector3(0, alt + 0.2, f * prof / 2), _lam, false)
	o.em(Vector3.ZERO)
	var d := ColegioPorta.new()
	var bits := 0
	for n in camada_de:
		bits |= ColegioObra.FORA if n == "fora" else 1 << int(FORMA[n])
	d.montar(larg, alt, bits, _lam, _lam2, _ouro, sala)
	d.position = p + Vector3(0, 1, 0)
	d.rotation.y = giro
	portas.append(d)
	return d

func _luz(nome: String, p: Vector3, forca: float, alcance: float, tipo := "lampada", cor := Color(1.0, 0.80, 0.55), falha := false, pai: Node3D = self) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.light_energy = 0.0
	l.omni_range = alcance
	l.omni_attenuation = 0.9
	l.light_specular = 0.25
	l.light_cull_mask = ColegioObra.RUA | (1 << int(FORMA[nome]))
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0 if nome != "saguao" else 60.0
	l.distance_fade_length = 8.0
	pai.add_child(l)
	luzes.append([l, forca, tipo, falha])

func _pendente(o: ColegioObra, nome: String, p: Vector3, teto: float, forca := 1.7, alcance := 8.5, falha := false, pai: Node3D = self) -> void:
	## Globo de vidro pendurado, com a luz logo embaixo.
	o.tubo(p + Vector3(0, 0.2, 0), Vector3(p.x, teto, p.z), 0.02, _ferro, 4)
	o.torno([[0.08, 0.2], [0.16, 0.14], [0.08, 0.1]], p, _ouro, 8)
	o.torno([[0.0, -0.22], [0.16, -0.16], [0.23, 0.0], [0.17, 0.12], [0.07, 0.17]], p, _bulbo, 10)
	_luz(nome, p - Vector3(0, 0.35, 0), forca, alcance, "lampada", Color(1.0, 0.80, 0.55), falha, pai)

func _letra(texto: String, p: Vector3, tam: float, giro := 0.0, cor := Color(0.93, 0.76, 0.40), nome := "saguao", pai: Node3D = self) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 72
	l.pixel_size = tam / 72.0
	l.modulate = cor
	l.outline_size = 0
	l.shaded = true
	l.layers = 1 << int(FORMA[nome])
	l.position = p
	l.rotation.y = giro
	l.visibility_range_end = 45.0
	pai.add_child(l)

func _armarios(o: ColegioObra, a: Vector3, d: Vector3, n: Vector3, quantos: int) -> void:
	## Fila de armários de aço: começa em a, segue para d e abre para n.
	var w := 0.58
	var m := a + d * w * quantos / 2 + Vector3(0, 1.0, 0)
	var tam := (d.abs() * w * quantos + n.abs() * 0.5) + Vector3(0, 2.0, 0)
	o.caixa(tam, m, ColegioObra.liso(Color(0.14, 0.27, 0.23), true, 0.5))
	for i in quantos:
		o.imagem(ColegioObra.figura("armario", true), a + d * w * (i + 0.5) + Vector3(0, 1.03, 0) + n * 0.255, n, w - 0.03, 1.9, Rect2(0, 0, 1, 1), [Color(0.31, 0.56, 0.47), Color(0.27, 0.50, 0.43), Color(0.35, 0.60, 0.52)][_acaso.randi() % 3])

func _estante(o: ColegioObra, p: Vector3, comp: float, giro: float, dupla: bool) -> void:
	## Estante de livros; dupla mostra os dois lados.
	var fundo := 0.62 if dupla else 0.36
	o.em(p, giro)
	o.caixa(Vector3(comp, 2.35, fundo), Vector3(0, 1.175, 0), _lam)
	o.caixa(Vector3(comp + 0.12, 0.1, fundo + 0.1), Vector3(0, 2.38, 0), _lam2, false)
	var k := maxi(1, roundi(comp / 2.0))
	for i in k:
		var x := (i + 0.5) * comp / k - comp / 2
		for f in ([-1.0, 1.0] if dupla else [1.0]):
			o.imagem(ColegioObra.figura("livros", true), Vector3(x, 1.2, f * (fundo / 2 + 0.006)), Vector3(0, 0, f), comp / k - 0.08, 2.1)
	o.em(Vector3.ZERO)

func _mesa(o: ColegioObra, p: Vector3, tam: Vector3, mat: Material) -> void:
	o.caixa(Vector3(tam.x, 0.08, tam.z), p + Vector3(0, tam.y - 0.04, 0), mat, false)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			o.caixa(Vector3(0.09, tam.y - 0.08, 0.09), p + Vector3(x * (tam.x / 2 - 0.1), (tam.y - 0.08) / 2, z * (tam.z / 2 - 0.1)), mat, false)
	o.colisor(tam, p + Vector3(0, tam.y / 2, 0))

func _cadeira(o: ColegioObra, p: Vector3, giro: float, mat: Material) -> void:
	o.em(o.t * p, giro)
	o.caixa(Vector3(0.46, 0.06, 0.46), Vector3(0, 0.46, 0), mat, false)
	o.caixa(Vector3(0.46, 0.5, 0.05), Vector3(0, 0.76, -0.22), mat, false)
	for x in [-0.2, 0.2]:
		for z in [-0.2, 0.2]:
			o.caixa(Vector3(0.05, 0.46, 0.05), Vector3(x, 0.23, z), mat, false)
	o.em(Vector3.ZERO)

# ---------- os cômodos ----------

func _base() -> void:
	## O chão que segura tudo, o pórtico e a rampa por cima dos degraus.
	var o := ColegioObra.new()
	o.grupo = GRUPO
	o.barreira(Vector3(-27, F - 0.5, 2), Vector3(27, F, -13))
	o.barreira(Vector3(-14, F - 0.5, -13), Vector3(14, F, -36))
	o.barreira(Vector3(-5.6, F - 0.5, 2), Vector3(5.6, F, 6.3))
	var sobe := atan2(F, 1.9)
	var comp := Vector2(F, 1.9).length()
	o.colisor(Vector3(12.4, 0.3, comp), Vector3(0, F / 2, 7.25) - Vector3(0, cos(sobe), sin(sobe)) * 0.15, 0.0, sobe)
	for s in [-1.0, 1.0]:  # degraus dos lados do pórtico
		o.colisor(Vector3(F * 2.2, 0.3, 4.3), Vector3(s * 6.1, 0.2, 4.15), 0.0, 0.0)
		(o._corpo.get_child(-1) as Node3D).rotation = Vector3(0, 0, -s * atan2(F, 1.9))
	o.terminar(self)
	o = ColegioObra.new()  # um pedaço do terreno, para a navegação sair pela porta
	o.grupo = GRUPO
	o.barreira(Vector3(-8, -0.3, 13.55), Vector3(8, 0.0, 7.0))
	o.terminar(self)

func _saguao() -> void:
	var o := _obra("saguao")
	var x := 9.2
	var fundo := -22.0
	var xa := ColegioObra.tex("xadrez", 2.0, Color.WHITE, true, 0.35)
	o.quad(xa, Vector3(-x, F, fundo), Vector3(x, F, fundo), Vector3(x, F, 0), Vector3(-x, F, 0))
	o.quad(xa, Vector3(-4.7, F, 0), Vector3(4.7, F, 0), Vector3(4.7, F, 1.7), Vector3(-4.7, F, 1.7))
	o.quad(_tet, Vector3(-x, TETO, 0), Vector3(x, TETO, 0), Vector3(x, TETO, fundo), Vector3(-x, TETO, fundo))
	o.colisor(Vector3(x * 2, 0.2, 22), Vector3(0, TETO + 0.1, -11))
	_pano(o, -x, x, fundo, -0.3, "s", F, TETO, [[0.0, 9.4, 4.0]])
	_pano(o, -x, x, fundo, -0.3, "o", F, TETO, [[-10.1, 1.9, 2.6]])
	_pano(o, -x, x, fundo, -0.3, "l", F, TETO, [[-10.1, 1.9, 2.6]])
	_pano(o, -x, x, fundo, -0.3, "n", F, CIMA, [[-5.2, 1.9, 2.6], [5.2, 1.9, 2.6]])
	_pano(o, -x, x, fundo, -0.3, "n", CIMA, TETO, [[-5.2, 1.9, 2.6], [5.2, 1.9, 2.6]], 0.0)
	# vestíbulo
	for l in ["o", "l"]:
		_pano(o, -4.7, 4.7, -0.3, 1.7, l, F, F + 4.0)
	_pano(o, -4.7, 4.7, -0.3, 1.7, "s", F, F + 4.0, [[0.0, 2.8, 3.2]])
	o.quad(_tet, Vector3(-4.7, F + 4, 1.7), Vector3(4.7, F + 4, 1.7), Vector3(4.7, F + 4, -0.3), Vector3(-4.7, F + 4, -0.3))
	o.colisor(Vector3(9.4, 0.2, 1.7), Vector3(0, F + 4.1, 0.85))
	entrada = _porta(o, Vector3(0, F, 1.85), 0.0, 2.8, 3.2, "", ["saguao", "fora"], 0.36)
	entrada.alcance = 2.4
	_porta(o, Vector3(-9.35, F, -10.1), PI / 2, 1.9, 2.6, "REFEITÓRIO", ["saguao", "refeitorio"])
	_porta(o, Vector3(9.35, F, -10.1), PI / 2, 1.9, 2.6, "DIRETORIA", ["saguao", "diretoria"])
	_porta(o, Vector3(-5.2, F, -22.15), 0.0, 1.9, 2.6, "CORREDOR", ["saguao", "corredor"])
	_porta(o, Vector3(5.2, F, -22.15), 0.0, 1.9, 2.6, "CORREDOR", ["saguao", "corredor"])
	_porta(o, Vector3(-5.2, CIMA, -22.15), 0.0, 1.9, 2.6, "SALA 1", ["saguao", "sala_1"])
	_porta(o, Vector3(5.2, CIMA, -22.15), 0.0, 1.9, 2.6, "SALA 2", ["saguao", "sala_2"])
	# vigas do teto
	for k in [-6.0, -2.0, 2.0, 6.0]:
		o.caixa(Vector3(0.35, 0.42, 22), Vector3(k, TETO - 0.21, -11), _lam, false)
	for z in [-2.5, -7.5, -12.5, -17.5]:
		o.caixa(Vector3(x * 2, 0.36, 0.45), Vector3(0, TETO - 0.18, z), _lam, false)
	# janelas altas da frente
	for k in [-6.7, -3.0, 0.0, 3.0, 6.7]:
		_janela(o, Vector3(k, 6.7, -0.3), Vector3.FORWARD)
	# mezanino: dos lados e no fundo, com pilares
	for s in [-1.0, 1.0]:
		o.entre(Vector3(s * 6.4, CIMA - 0.35, 0), Vector3(s * x, CIMA, -19.1), _lam, true)
		for z in [-4.5, -9.5, -14.5, -19.0]:
			o.caixa(Vector3(0.42, 3.77, 0.42), Vector3(s * 6.6, F + 1.88, z), _lam2)
			o.caixa(Vector3(0.62, 0.26, 0.62), Vector3(s * 6.6, F + 3.64, z), _lam, false)
			o.caixa(Vector3(0.62, 0.32, 0.62), Vector3(s * 6.6, F + 0.16, z), _lam, false)
		o.caixa(Vector3(0.14, 0.12, 19.1), Vector3(s * 6.5, CIMA + 1.0, -9.55), _lam2, false)
		o.colisor(Vector3(0.12, 1.06, 19.1), Vector3(s * 6.5, CIMA + 0.53, -9.55))
		o.entre(Vector3(s * 2.0, CIMA + 0.94, -19.03), Vector3(s * 6.5, CIMA + 1.06, -19.17), _lam2)
		o.colisor(Vector3(4.5, 1.06, 0.12), Vector3(s * 4.25, CIMA + 0.53, -19.1))
	o.entre(Vector3(-x, CIMA - 0.35, -19.1), Vector3(x, CIMA, fundo), _lam, true)
	var tb := ColegioObra.tex("assoalho", 2.2, Color.WHITE, true, 0.6)
	for r in [[-x, -6.4, -19.1, 0.0], [6.4, x, -19.1, 0.0], [-x, x, fundo, -19.1]]:
		o.quad(tb, Vector3(r[0], CIMA + 0.005, r[2]), Vector3(r[1], CIMA + 0.005, r[2]), Vector3(r[1], CIMA + 0.005, r[3]), Vector3(r[0], CIMA + 0.005, r[3]))
	# escadaria com tapete; quem sobe pisa numa rampa por cima dos degraus
	var ta := ColegioObra.tex("tapete", 1.5, Color.WHITE, true, 1.0)
	var ouro2 := ColegioObra.tex("tapete", 1.5, Color(1.0, 0.95, 0.9), true, 1.0)
	var n := 20
	var alto := 4.12 / n
	for i in n:
		var z := -12.6 - i * 0.33
		o.caixa(Vector3(3.9, alto * (i + 1), 0.335), Vector3(0, F + alto * (i + 1) / 2, z - 0.165), _lam2, false)
		o.caixa(Vector3(2.2, 0.02, 0.345), Vector3(0, F + alto * (i + 1) + 0.01, z - 0.165), ta, false)
		o.face(Vector3(0, F + alto * (i + 0.5), z + 0.012), Vector3.BACK, 2.2, alto, ta)
	var inc := atan2(4.12, 6.6)
	o.colisor(Vector3(3.9, 0.3, Vector2(4.12, 6.6).length()), Vector3(0, F + 2.06, -15.74) - Vector3(0, cos(inc), sin(inc)) * 0.15, 0.0, inc)
	for k in [1, 2, 3]:  # cheio por baixo
		o.barreira(Vector3(-1.95, F, -12.6 - 1.65 * k), Vector3(1.95, F + 1.03 * k - 0.25, -19.1))
	o.entre(Vector3(-2.1, F, -19.1), Vector3(2.1, CIMA - 0.35, fundo), _lam2)
	for s in [-1.0, 1.0]:
		o.caixa(Vector3(0.34, 1.5, 0.34), Vector3(s * 2.04, F + 0.75, -12.42), _lam)
		o.torno([[0.0, 0.0], [0.22, 0.02], [0.22, 0.10], [0.12, 0.16], [0.20, 0.30], [0.0, 0.48]], Vector3(s * 2.04, F + 1.5, -12.42), _ouro, 12)
		o.tubo(Vector3(s * 2.04, F + 1.2, -12.42), Vector3(s * 2.04, F + 5.16, -19.1), 0.075, _lam, 8)
		o.colisor(Vector3(0.14, 1.1, Vector2(4.12, 6.6).length()), Vector3(s * 2.0, F + 2.06 + 0.5, -15.74), 0.0, inc)
	o.quad(ta, Vector3(-1.1, F + 0.012, -12.6), Vector3(1.1, F + 0.012, -12.6), Vector3(1.1, F + 0.012, 1.2), Vector3(-1.1, F + 0.012, 1.2))
	o.quad(ouro2, Vector3(-1.1, CIMA + 0.012, -21.6), Vector3(1.1, CIMA + 0.012, -21.6), Vector3(1.1, CIMA + 0.012, -19.1), Vector3(-1.1, CIMA + 0.012, -19.1))
	# vitral, faixas, armários
	o.caixa(Vector3(3.7, 3.5, 0.12), Vector3(0, 6.95, fundo + 0.06), _lam, false)
	o.imagem(_vitral, Vector3(0, 6.95, fundo + 0.13), Vector3.BACK, 3.35, 3.15)
	for s in [-1.0, 1.0]:
		var q := Vector3(s * 4.3, F + 2.72, -18.95)
		o.caixa(Vector3(1.5, 2.3, 0.04), q, ColegioObra.tex("tapete", 1.5, Color(0.9, 0.9, 0.95), true, 1.0), false)
		o.caixa(Vector3(1.52, 0.1, 0.05), q - Vector3(0, 1.0, 0), _ouro, false)
		_letra("MDK" if s < 0.0 else "67", q + Vector3(0, 0.12, 0.03), 0.62 if s < 0.0 else 0.85)
		_armarios(o, Vector3(s * 8.94, F, -2.6), Vector3.FORWARD, Vector3(-s, 0, 0), 10)
		_armarios(o, Vector3(s * 8.94, F, -11.6), Vector3.FORWARD, Vector3(-s, 0, 0), 9)
	# quadro de avisos
	o.em(Vector3(-6.0, F, -12.0), 0.35)
	o.caixa(Vector3(2.4, 1.5, 0.1), Vector3(0, 1.75, 0), _lam, false)
	for f in [-1.0, 1.0]:
		o.imagem(ColegioObra.figura("mural", true), Vector3(0, 1.75, f * 0.056), Vector3(0, 0, f), 2.2, 1.3)
	for k in [-1.0, 1.0]:
		o.caixa(Vector3(0.1, 1.1, 0.1), Vector3(k * 1.0, 0.55, 0), _lam, false)
		o.caixa(Vector3(0.1, 0.08, 0.6), Vector3(k * 1.0, 0.04, 0), _lam, false)
	o.colisor(Vector3(2.4, 2.4, 0.25), Vector3(0, 1.25, 0))
	# vitrine de troféus
	o.em(Vector3(5.5, F, -12.6), -0.45)
	o.caixa(Vector3(2.5, 0.6, 0.6), Vector3(0, 0.3, 0), _lam, false)
	o.caixa(Vector3(2.5, 0.12, 0.6), Vector3(0, 2.35, 0), _lam, false)
	o.caixa(Vector3(2.5, 1.75, 0.04), Vector3(0, 1.45, -0.28), _lam2, false)
	o.caixa(Vector3(2.4, 0.04, 0.5), Vector3(0, 1.45, 0), _lam2, false)
	for k in [-1.22, 1.22]:
		o.caixa(Vector3(0.06, 1.75, 0.6), Vector3(k, 1.45, 0), _lam, false)
	for y in [0.6, 1.47]:
		for i in 5:
			var h := _acaso.randf_range(0.0, 0.16)
			o.torno([[0.10, 0.0], [0.10, 0.06], [0.03, 0.10], [0.03, 0.24 + h], [0.10, 0.32 + h], [0.14, 0.50 + h], [0.12, 0.50 + h], [0.02, 0.34 + h]], Vector3(-0.95 + i * 0.47, y, 0), _ouro, 10)
	o.colisor(Vector3(2.5, 2.4, 0.6), Vector3(0, 1.2, 0))
	o.em(Vector3.ZERO)
	# lustres
	for z in [-7.5, -14.6]:
		o.tubo(Vector3(0, TETO, z), Vector3(0, TETO - 1.9, z), 0.03, _ferro, 5)
		o.torno([[0.86, 0.0], [0.98, 0.03], [0.98, 0.11], [0.86, 0.11]], Vector3(0, TETO - 2.0, z), _ouro, 24)
		o.torno([[0.0, -0.22], [0.5, -0.14], [0.84, 0.02]], Vector3(0, TETO - 1.96, z), _bulbo, 20)
		for a in 8:
			var g := a * TAU / 8
			var q := Vector3(cos(g) * 0.92, TETO - 1.89, z + sin(g) * 0.92)
			o.caixa(Vector3(0.09, 0.24, 0.09), q + Vector3(0, 0.12, 0), _bulbo, false)
			if a % 2 == 0:
				o.tubo(Vector3(0, TETO - 1.0, z), q, 0.012, _ferro, 3)
		_luz("saguao", Vector3(0, TETO - 2.7, z), 2.7, 15.0, "lampada", Color(1.0, 0.79, 0.52))
	for s in [-1.0, 1.0]:
		for z in [-5.0, -15.5]:
			o.torno([[0.0, -0.12], [0.14, -0.08], [0.18, 0.0]], Vector3(s * 7.9, CIMA - 0.36, z), _bulbo, 10)
			_luz("saguao", Vector3(s * 7.8, F + 3.1, z), 1.0, 7.0)
	_luz("saguao", Vector3(0, 6.4, -2.4), 1.5, 15.0, "dia", Color(1.0, 0.94, 0.82))
	_luz("saguao", Vector3(0, 6.6, -19.6), 1.1, 11.0, "dia", Color(1.0, 0.80, 0.62))
	_luz("saguao", Vector3(0, 2.6, 0.6), 0.8, 7.0, "dia", Color(1.0, 0.94, 0.82))
	o.terminar(self)
	# balaústres
	var b := _obra("saguao", CIMA)
	b.grupo = ""
	b.caixa(Vector3(0.055, 0.95, 0.055), Vector3(0, 0.475, 0), _lam2, false)
	var onde: Array[Transform3D] = []
	for s in [-1.0, 1.0]:
		for k in 63:
			onde.append(Transform3D(Basis.IDENTITY, Vector3(s * 6.5, CIMA, -0.2 - k * 0.3)))
		for k in 15:
			onde.append(Transform3D(Basis.IDENTITY, Vector3(s * (2.2 + k * 0.3), CIMA, -19.1)))
		for i in n:
			onde.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.95, 1)), Vector3(s * 2.04, F + alto * (i + 1), -12.75 - i * 0.33)))
	b.sombra = false
	b.repetir(self, onde, 45.0)

func _refeitorio() -> void:
	var o := _obra("refeitorio")
	var az := ColegioObra.tex("azulejo", 1.0, Color(0.72, 0.88, 0.82), true, 0.4)
	_comodo(o, -26.7, -9.5, -12.7, -0.3, F, BAIXO, ColegioObra.tex("xadrez", 1.6, Color(1.0, 0.94, 0.88), true, 0.4), {"l": [[-10.1, 1.9, 2.6]]}, 1.5, null, az)
	_vigas(o, -26.7, -9.5, -12.7, -0.3, BAIXO, 3.4)
	for i in range(2, 7):
		_janela(o, Vector3(-(6.7 + i * 3.1), 2.7, -0.3), Vector3.FORWARD)
	for z in [-3.3, -6.5, -9.7]:
		_janela(o, Vector3(-26.7, 2.7, z), Vector3.RIGHT)
	var md := ColegioObra.tex("madeira", 1.5, Color.WHITE, true, 0.6)
	var prato := ColegioObra.liso(Color(0.90, 0.89, 0.84), true, 0.4)
	for x in [-22.4, -15.0]:
		for z in [-2.5, -5.3, -8.1]:
			_mesa(o, Vector3(x, F, z), Vector3(5.2, 0.78, 0.95), md)
			for s in [-0.85, 0.85]:
				o.caixa(Vector3(5.0, 0.07, 0.34), Vector3(x, F + 0.45, z + s), md, false)
				for k in [-2.2, 2.2]:
					o.caixa(Vector3(0.08, 0.42, 0.3), Vector3(x + k, F + 0.21, z + s), md, false)
				o.colisor(Vector3(5.0, 0.48, 0.34), Vector3(x, F + 0.24, z + s))
			for k in 4:
				if _acaso.randf() < 0.6:
					var q := Vector3(x - 1.9 + k * 1.25, F + 0.785, z + _acaso.randf_range(-0.2, 0.2))
					o.torno([[0.0, 0.0], [0.1, 0.0], [0.17, 0.03], [0.15, 0.03], [0.0, 0.015]], q, prato, 10)
					o.torno([[0.04, 0.0], [0.05, 0.13], [0.035, 0.13]], q + Vector3(0.28, 0, 0.1), ColegioObra.liso(Color(0.55, 0.72, 0.76), true, 0.2), 7)
	# balcão e cozinha
	var inox := ColegioObra.tex("metal", 1.5, Color(1.3, 1.3, 1.3).clamp(), true, 0.35)
	o.caixa(Vector3(9.0, 1.0, 0.75), Vector3(-19.5, F + 0.5, -11.3), az)
	o.caixa(Vector3(9.2, 0.07, 0.95), Vector3(-19.5, F + 1.03, -11.3), inox, false)
	for i in 4:
		var q := Vector3(-22.6 + i * 2.05, F + 1.07, -11.3)
		o.caixa(Vector3(1.3, 0.08, 0.6), q, _ferro, false)
		o.caixa(Vector3(1.15, 0.05, 0.48), q + Vector3(0, 0.03, 0), ColegioObra.liso([Color(0.72, 0.52, 0.22), Color(0.82, 0.62, 0.70), Color(0.62, 0.24, 0.16), Color(0.86, 0.84, 0.74)][i], true), false)
	o.torno([[0.0, 0.0], [0.3, 0.0], [0.33, 0.46], [0.28, 0.46]], Vector3(-15.6, F + 1.06, -11.35), inox, 12)
	o.caixa(Vector3(4.6, 1.3, 0.06), Vector3(-19.5, F + 2.45, -12.66), ColegioObra.tex("lousa", 2.0, Color.WHITE, true), false)
	_letra("HOJE: SOPA DE CEBOLA\nAMANHÃ: BOLO DE CEBOLA\nSEXTA: SÓ CEBOLA", Vector3(-19.5, F + 2.45, -12.6), 0.27, 0.0, Color(0.92, 0.94, 0.86), "refeitorio")
	for x in [-22.4, -15.0]:
		_pendente(o, "refeitorio", Vector3(x, F + 2.95, -6.0), BAIXO, 1.9, 10.5)
	_luz("refeitorio", Vector3(-18.5, 2.9, -1.6), 1.1, 11.0, "dia", Color(1.0, 0.94, 0.82))
	_luz("refeitorio", Vector3(-25.0, 2.9, -6.5), 0.9, 9.0, "dia", Color(1.0, 0.94, 0.82))
	o.terminar(self, 70.0)

func _diretoria() -> void:
	var o := _obra("diretoria")
	_comodo(o, 9.5, 18.0, -12.7, -0.3, F, BAIXO, ColegioObra.tex("assoalho", 2.2, Color.WHITE, true, 0.5), {"o": [[-10.1, 1.9, 2.6]], "l": [[-9.6, 1.9, 2.6]]}, 1.5)
	_vigas(o, 9.5, 18.0, -12.7, -0.3, BAIXO, 2.8)
	_janela(o, Vector3(12.9, 2.7, -0.3), Vector3.FORWARD)
	_janela(o, Vector3(16.0, 2.7, -0.3), Vector3.FORWARD)
	o.quad(ColegioObra.tex("tapete", 1.5, Color(0.55, 0.95, 0.8), true, 1.0), Vector3(11.4, F + 0.012, -6.8), Vector3(16.6, F + 0.012, -6.8), Vector3(16.6, F + 0.012, -1.6), Vector3(11.4, F + 0.012, -1.6))
	_mesa(o, Vector3(14.0, F, -3.4), Vector3(2.6, 0.82, 1.1), _lam2)
	o.caixa(Vector3(2.4, 0.6, 0.05), Vector3(14.0, F + 0.48, -3.85), _lam, false)
	o.em(Vector3(0, F, 0))
	_cadeira(o, Vector3(14.0, 0, -2.2), PI, _lam)
	o.em(Vector3(0, F, 0))
	_cadeira(o, Vector3(13.2, 0, -5.1), 0.15, _lam2)
	o.em(Vector3(0, F, 0))
	_cadeira(o, Vector3(14.9, 0, -5.1), -0.2, _lam2)
	o.torno([[0.12, 0.0], [0.12, 0.03], [0.02, 0.06], [0.02, 0.32]], Vector3(13.1, F + 0.82, -3.3), _ouro, 8)
	o.torno([[0.2, 0.30], [0.1, 0.46], [0.0, 0.46]], Vector3(13.1, F + 0.82, -3.3), ColegioObra.liso(Color(0.12, 0.36, 0.25), true, 0.4), 10)
	for k in 3:
		o.caixa(Vector3(0.34, 0.05, 0.46), Vector3(14.8, F + 0.85 + k * 0.05, -3.4), ColegioObra.liso([Color(0.62, 0.22, 0.18), Color(0.86, 0.82, 0.70), Color(0.24, 0.36, 0.48)][k], true), false, 0.1 * k)
	_letra("67 ADVERTÊNCIAS", Vector3(14.0, F + 0.52, -3.88), 0.16, PI, Color(0.93, 0.76, 0.40), "diretoria")
	_estante(o, Vector3(17.8, F, -4.6), 4.0, -PI / 2, false)
	_estante(o, Vector3(13.8, F, -12.5), 4.0, 0.0, false)
	o.caixa(Vector3(0.05, 1.35, 1.05), Vector3(9.54, F + 2.35, -3.6), _ouro, false)
	o.caixa(Vector3(0.06, 1.2, 0.9), Vector3(9.55, F + 2.35, -3.6), ColegioObra.liso(Color(0.20, 0.23, 0.20), true), false)
	o.torno([[0.0, 0.0], [0.05, 0.02], [0.15, 0.05]], Vector3(9.6, F + 2.1, -3.6), _ouro, 4)
	_letra("O DIRETOR\n(saiu faz 67 anos)", Vector3(9.6, F + 2.35, -3.6), 0.11, PI / 2, Color(0.85, 0.78, 0.60), "diretoria")
	o.caixa(Vector3(0.5, 0.46, 2.6), Vector3(9.85, F + 0.23, -6.6), _lam2)  # banco de quem espera a bronca
	_pendente(o, "diretoria", Vector3(13.7, F + 2.95, -6.6), BAIXO, 1.9, 9.5)
	_porta(o, Vector3(18.2, F, -9.6), PI / 2, 1.9, 2.6, "INSPETORIA", ["diretoria", "inspetor"], 0.44)
	_luz("diretoria", Vector3(14.4, 2.9, -1.6), 1.1, 10.0, "dia", Color(1.0, 0.94, 0.82))
	o.terminar(self, 60.0)

func _sala_do_inspetor() -> void:
	## Aqui ele dorme em pé. As coisas da turma estão na prateleira de confiscados.
	var o := _obra("inspetor")
	var par := ColegioObra.tex("parede", 3.0, Color(0.66, 0.70, 0.62), true)
	_comodo(o, 18.4, 26.7, -12.7, -0.3, F, BAIXO, ColegioObra.tex("assoalho", 2.2, Color(0.60, 0.58, 0.58), true, 0.7), {"o": [[-9.6, 1.9, 2.6]]}, 1.5, par)
	_janela(o, Vector3(26.7, 2.7, -6.5), Vector3.LEFT)
	o.caixa(Vector3(0.5, 2.0, 0.5), Vector3(19.0, F + 1.0, -1.0), _ferro)
	_mesa(o, Vector3(25.7, F, -3.2), Vector3(1.0, 0.8, 2.2), _lam)
	o.em(Vector3(0, F, 0))
	_cadeira(o, Vector3(24.6, 0, -3.2), PI / 2, _lam2)
	o.em(Vector3(0, F, 0))
	_cadeira(o, Vector3(22.6, 0, -6.0), 0.3, _lam)  # uma cadeira só, bem debaixo da luz
	o.quad(ColegioObra.tex("tapete", 1.5, Color(0.55, 0.45, 0.5), true, 1.0), Vector3(20.9, F + 0.012, -7.9), Vector3(24.3, F + 0.012, -7.9), Vector3(24.3, F + 0.012, -4.6), Vector3(20.9, F + 0.012, -4.6))
	_armarios(o, Vector3(26.44, F, -9.2), Vector3.FORWARD, Vector3.LEFT, 5)
	# cabideiro com as cartolas
	o.torno([[0.3, 0.0], [0.3, 0.05], [0.04, 0.12], [0.03, 1.9]], Vector3(20.4, F, -1.2), _lam, 8)
	for a in 4:
		var g := a * PI / 2 + 0.4
		var q := Vector3(20.4 + cos(g) * 0.34, F + 1.7 - (a % 2) * 0.3, -1.2 + sin(g) * 0.34)
		o.tubo(Vector3(20.4, q.y - 0.1, -1.2), q, 0.02, _lam, 4)
		o.torno([[0.24, 0.0], [0.24, 0.03], [0.15, 0.04], [0.17, 0.30], [0.0, 0.30]], q, ColegioObra.liso(Color(0.05, 0.05, 0.06), true), 12)
		o.torno([[0.155, 0.045], [0.16, 0.10]], q, ColegioObra.liso(Color(0.62, 0.10, 0.12), true), 12)
	# confiscados
	for y in [0.5, 1.2, 1.9]:
		o.caixa(Vector3(4.6, 0.06, 0.5), Vector3(23.0, F + y, -12.4), _lam2, false)
	for x in [-2.3, 0.0, 2.3]:
		o.caixa(Vector3(0.08, 2.4, 0.5), Vector3(23.0 + x, F + 1.2, -12.4), _lam, false)
	o.colisor(Vector3(4.7, 2.4, 0.5), Vector3(23.0, F + 1.2, -12.4))
	for k in 9:
		var q := Vector3(21.2 + (k % 3) * 1.55, F + 0.53 + (k / 3) * 0.7, -12.35)
		var cor: Color = [Color(0.85, 0.30, 0.20), Color(0.20, 0.50, 0.75), Color(0.92, 0.75, 0.25), Color(0.30, 0.60, 0.35)][k % 4]
		match k % 3:
			0: o.torno([[0.0, 0.0], [0.11, 0.05], [0.15, 0.15], [0.11, 0.25], [0.0, 0.30]], q, ColegioObra.liso(cor, true), 10)
			1: o.caixa(Vector3(0.62, 0.05, 0.2), q + Vector3(0, 0.1, 0), ColegioObra.liso(cor, true), false, 0.15)
			2: o.caixa(Vector3(0.34, 0.24, 0.12), q + Vector3(0, 0.12, 0), ColegioObra.liso(cor, true), false, 0.3)
	_letra("CONFISCADOS", Vector3(23.0, F + 2.62, -12.62), 0.24, 0.0, Color(0.86, 0.80, 0.62), "inspetor")
	for k in 14:  # ele conta
		_letra("67", Vector3(26.66, F + _acaso.randf_range(1.7, 3.6), -8.2 - (k % 7) * 0.62 - _acaso.randf() * 0.2), _acaso.randf_range(0.18, 0.5), -PI / 2, Color(0.42, 0.08, 0.07), "inspetor")
	_pendente(o, "inspetor", Vector3(22.6, F + 2.7, -6.4), BAIXO, 1.3, 8.0, true)
	_luz("inspetor", Vector3(25.2, 2.8, -6.5), 0.7, 8.0, "dia", Color(0.92, 0.95, 0.88))
	o.terminar(self, 50.0)

func _corredor() -> void:
	var o := _obra("corredor")
	_comodo(o, -13.7, 13.7, -26.0, -22.3, F, BAIXO, ColegioObra.tex("xadrez", 2.0, Color.WHITE, true, 0.35), {"s": [[-5.2, 1.9, 2.6], [5.2, 1.9, 2.6]], "n": [[-5.6, 1.9, 2.6], [8.0, 1.9, 2.6]]})
	_janela(o, Vector3(-13.7, 2.7, -24.2), Vector3.RIGHT)
	_janela(o, Vector3(13.7, 2.7, -24.2), Vector3.LEFT)
	for x in [-10.0, -6.8, 6.8, 10.0]:
		o.caixa(Vector3(0.2, 0.24, 3.7), Vector3(x, BAIXO - 0.12, -24.15), _lam, false)
	_armarios(o, Vector3(-12.6, F, -22.57), Vector3.RIGHT, Vector3.FORWARD, 10)
	_armarios(o, Vector3(7.0, F, -22.57), Vector3.RIGHT, Vector3.FORWARD, 10)
	o.imagem(ColegioObra.figura("mural", true), Vector3(0, F + 1.95, -22.33), Vector3.FORWARD, 2.4, 1.2)
	o.torno([[0.2, 0.0], [0.24, 0.7], [0.2, 0.7]], Vector3(-2.6, F, -22.75), _ferro, 10)
	_letra("BIBLIOTECA  ←            →  MANUTENÇÃO", Vector3(1.2, F + 3.1, -25.96), 0.2, 0.0, Color(0.24, 0.10, 0.05), "corredor")
	for x in [-9.0, 0.0, 9.0]:
		_pendente(o, "corredor", Vector3(x, F + 3.15, -24.15), BAIXO, 1.4, 8.0, x == 0.0)
	_porta(o, Vector3(-5.6, F, -26.15), 0.0, 1.9, 2.6, "BIBLIOTECA", ["corredor", "biblioteca"])
	_porta(o, Vector3(8.0, F, -26.15), 0.0, 1.9, 2.6, "MANUTENÇÃO", ["corredor", "manutencao"])
	for s in [-1.0, 1.0]:
		_luz("corredor", Vector3(s * 12.0, 2.8, -24.2), 0.9, 9.0, "dia", Color(1.0, 0.94, 0.82))
	o.terminar(self, 50.0)

func _biblioteca() -> void:
	var o := _obra("biblioteca")
	_comodo(o, -13.7, 2.6, -35.7, -26.3, F, BAIXO, ColegioObra.tex("assoalho", 2.2, Color(0.92, 0.9, 0.9), true, 0.5), {"s": [[-5.6, 1.9, 2.6]]}, 1.5)
	_vigas(o, -13.7, 2.6, -35.7, -26.3, BAIXO, 3.2)
	for z in [-28.0, -32.4]:
		_janela(o, Vector3(-13.7, 2.7, z), Vector3.RIGHT)
	for x in [-11.0, -7.0, -2.4]:
		_janela(o, Vector3(x, 2.7, -35.7), Vector3.BACK)
	for x in [-3.0, -0.4]:
		_estante(o, Vector3(x, F, -31.6), 5.0, PI / 2, true)
	_estante(o, Vector3(2.38, F, -31.0), 8.0, -PI / 2, false)
	_estante(o, Vector3(-10.4, F, -26.52), 5.6, PI, false)
	var md := ColegioObra.tex("madeira", 1.5, Color(0.86, 0.80, 0.78), true, 0.5)
	for q in [Vector3(-10.0, F, -30.0), Vector3(-10.0, F, -34.6)]:
		_mesa(o, q, Vector3(2.8, 0.8, 1.1), md)
		o.torno([[0.12, 0.0], [0.12, 0.03], [0.02, 0.06], [0.02, 0.32]], q + Vector3(0.9, 0.8, 0), _ouro, 8)
		o.torno([[0.2, 0.30], [0.1, 0.46], [0.0, 0.46]], q + Vector3(0.9, 0.8, 0), ColegioObra.liso(Color(0.12, 0.36, 0.25), true, 0.4), 10)
	o.em(Vector3(0, F, 0))
	_cadeira(o, Vector3(-10.6, 0, -29.0), PI, _lam2)
	o.em(Vector3(0, F, 0))
	_cadeira(o, Vector3(-9.2, 0, -31.0), 0.0, _lam2)
	# o caderno do Souza, aberto
	o.caixa(Vector3(0.52, 0.03, 0.36), Vector3(-10.0, F + 0.815, -34.4), ColegioObra.liso(Color(0.66, 0.12, 0.10), true), false, 0.12)
	o.caixa(Vector3(0.48, 0.02, 0.32), Vector3(-10.0, F + 0.835, -34.4), ColegioObra.liso(Color(0.93, 0.91, 0.82), true), false, 0.12)
	var l := Label3D.new()
	l.text = "67 67 67\n67 67 67\n67 67 67"
	l.font_size = 40
	l.pixel_size = 0.0021
	l.modulate = Color(0.12, 0.10, 0.25)
	l.outline_size = 0
	l.shaded = true
	l.layers = o.luz
	l.position = Vector3(-10.0, F + 0.85, -34.4)
	l.rotation = Vector3(-PI / 2, 0.12, 0)
	l.visibility_range_end = 12.0
	add_child(l)
	for k in 7:
		o.caixa(Vector3(0.24, 0.06, 0.34), Vector3(-9.3 + (k % 2) * 0.05, F + 0.83 + k * 0.06, -34.8), ColegioObra.liso([Color(0.5, 0.17, 0.15), Color(0.19, 0.33, 0.38), Color(0.6, 0.5, 0.26)][k % 3], true), false, k * 0.4)
	o.torno([[0.02, 0.0], [0.16, 0.01], [0.03, 0.05], [0.03, 0.75], [0.02, 0.75]], Vector3(-6.0, F, -34.4), _ouro, 8)  # globo terrestre
	o.torno([[0.0, 0.0], [0.24, 0.09], [0.34, 0.34], [0.24, 0.59], [0.0, 0.68]], Vector3(-6.0, F + 0.7, -34.4), ColegioObra.liso(Color(0.28, 0.48, 0.58), true, 0.4), 14)
	o.colisor(Vector3(0.6, 1.3, 0.6), Vector3(-6.0, F + 0.65, -34.4))
	_letra("SILÊNCIO", Vector3(-5.6, F + 3.25, -26.33), 0.26, PI, Color(0.93, 0.80, 0.48), "biblioteca")
	_pendente(o, "biblioteca", Vector3(-9.6, F + 2.95, -31.0), BAIXO, 1.8, 10.0)
	_pendente(o, "biblioteca", Vector3(-1.7, F + 3.1, -31.0), BAIXO, 1.3, 8.0, true)
	_luz("biblioteca", Vector3(-12.0, 2.8, -30.2), 0.9, 9.0, "dia", Color(1.0, 0.94, 0.82))
	_luz("biblioteca", Vector3(-6.0, 2.8, -34.2), 1.0, 10.0, "dia", Color(1.0, 0.94, 0.82))
	o.terminar(self, 50.0)

func _manutencao() -> void:
	var o := _obra("manutencao")
	var par := ColegioObra.tex("tijolo", 1.7, Color(0.74, 0.74, 0.72), true)
	_comodo(o, 2.9, 13.7, -35.7, -26.3, F, BAIXO, ColegioObra.tex("teto", 3.0, Color(0.46, 0.46, 0.45), true, 0.8), {"s": [[8.0, 1.9, 2.6]]}, 0.0, par)
	_janela(o, Vector3(13.7, 2.7, -28.0), Vector3.LEFT)
	_janela(o, Vector3(7.0, 2.7, -35.7), Vector3.BACK)
	# quadro de força, com a alavanca
	var cinza := ColegioObra.tex("metal", 1.2, Color.WHITE, true, 0.5)
	o.caixa(Vector3(1.1, 1.5, 0.2), Vector3(12.0, F + 1.6, -35.6), cinza)
	o.caixa(Vector3(0.9, 1.3, 0.03), Vector3(12.0, F + 1.6, -35.49), ColegioObra.liso(Color(0.20, 0.23, 0.24), true), false)
	for k in 6:
		o.caixa(Vector3(0.16, 0.1, 0.05), Vector3(11.72 + (k % 3) * 0.28, F + 1.95 - (k / 3) * 0.2, -35.46), ColegioObra.liso(Color(0.82, 0.80, 0.72), true), false)
	o.caixa(Vector3(0.08, 0.4, 0.08), Vector3(12.0, F + 1.35, -35.42), ColegioObra.liso(Color(0.80, 0.14, 0.10), true, 0.4), false)
	for k in [-0.35, 0.0, 0.35]:
		o.tubo(Vector3(12.0 + k, F + 2.35, -35.62), Vector3(12.0 + k, BAIXO, -35.62), 0.04, _ferro, 5)
	o.caixa(Vector3(0.62, 0.3, 0.02), Vector3(12.0, F + 2.55, -35.55), ColegioObra.liso(Color(0.92, 0.76, 0.18), true), false)
	_letra("PERIGO", Vector3(12.0, F + 2.55, -35.53), 0.16, 0.0, Color(0.08, 0.07, 0.05), "manutencao")
	# caldeira e canos
	o.torno([[0.95, 0.0], [0.95, 2.1], [0.7, 2.5], [0.18, 2.62], [0.18, 3.9]], Vector3(4.4, F, -34.2), ColegioObra.tex("metal", 2.0, Color(0.75, 0.50, 0.40), true, 0.5), 16)
	o.colisor(Vector3(1.8, 3.0, 1.8), Vector3(4.4, F + 1.5, -34.2))
	o.torno([[0.0, 0.0], [0.24, 0.0], [0.26, 0.05], [0.0, 0.05]], Vector3(4.4, F + 0.3, -33.22), _ferro, 10)
	for k in 3:
		o.tubo(Vector3(2.95, F + 2.9 + k * 0.2, -26.6 - k * 0.1), Vector3(2.95 + 0.1, F + 2.9 + k * 0.2, -35.5), 0.06, ColegioObra.liso([Color(0.60, 0.28, 0.20), Color(0.36, 0.44, 0.46), Color(0.62, 0.58, 0.40)][k], true, 0.4), 6)
	# bancada e prateleira
	_mesa(o, Vector3(4.0, F, -29.6), Vector3(1.0, 0.9, 3.4), ColegioObra.tex("madeira", 1.5, Color(0.62, 0.58, 0.54), true))
	for k in 5:
		o.caixa(Vector3(0.1, 0.05, 0.5), Vector3(3.8 + (k % 2) * 0.3, F + 0.93, -28.4 - k * 0.5), _ferro, false, k * 0.9)
	for y in [0.3, 1.1, 1.9]:
		o.caixa(Vector3(0.55, 0.05, 4.0), Vector3(13.35, F + y, -31.9), cinza, false)
	for z in [-29.95, -33.85]:
		o.caixa(Vector3(0.5, 2.4, 0.06), Vector3(13.35, F + 1.2, z), cinza, false)
	o.colisor(Vector3(0.6, 2.4, 4.0), Vector3(13.35, F + 1.2, -31.9))
	for k in 11:
		o.caixa(Vector3(0.42, 0.3 + (k % 3) * 0.1, 0.5), Vector3(13.35, F + 0.35 + (k % 3) * 0.8 + 0.15 + (k % 3) * 0.05, -30.4 - k * 0.3), ColegioObra.tex("madeira", 1.0, [Color(0.86, 0.72, 0.52), Color(0.70, 0.60, 0.48)][k % 2], true), false, _acaso.randf_range(-0.2, 0.2))
	for q in [Vector3(6.6, F + 0.45, -27.2), Vector3(5.6, F + 0.45, -27.0), Vector3(6.0, F + 1.32, -27.1)]:
		o.caixa(Vector3(0.9, 0.88, 0.9), q, ColegioObra.tex("madeira", 1.0, Color(0.9, 0.78, 0.6), true), true, q.x)
	_pendente(o, "manutencao", Vector3(8.6, F + 2.9, -31.0), BAIXO, 1.8, 10.0, true)
	_luz("manutencao", Vector3(12.0, 2.8, -28.6), 0.8, 9.0, "dia", Color(1.0, 0.94, 0.82))
	o.terminar(self, 50.0)

func _sala_de_aula(nome: String, titulo: String, s: float, lousa: String) -> void:
	var o := _obra(nome, CIMA)
	var x0 := minf(s * 2.2, s * 13.7)
	var x1 := maxf(s * 2.2, s * 13.7)
	_comodo(o, x0, x1, -31.9, -22.3, CIMA, TETO, ColegioObra.tex("assoalho", 2.2, Color.WHITE, true, 0.6), {"s": [[s * 5.2, 1.9, 2.6]]})
	o.colisor(Vector3(x1 - x0, 0.3, 9.6), Vector3((x0 + x1) / 2, CIMA - 0.15, -27.1))
	_vigas(o, x0, x1, -31.9, -22.3, TETO, 2.9)
	for z in [-24.2, -28.0]:
		_janela(o, Vector3(s * 13.7, 6.6, z), Vector3(-s, 0, 0))
	# lousa e mesa do professor, do lado de dentro do prédio
	var n := Vector3(s, 0, 0)
	o.caixa(Vector3(0.05, 1.75, 4.5), Vector3(s * 2.24, CIMA + 1.85, -28.0), _lam2, false)
	o.imagem(ColegioObra.figura(lousa, true), Vector3(s * 2.28, CIMA + 1.85, -28.0), n, 4.25, 1.5)
	o.caixa(Vector3(0.16, 0.05, 4.2), Vector3(s * 2.34, CIMA + 0.98, -28.0), _lam2, false)
	_mesa(o, Vector3(s * 3.9, CIMA, -29.6), Vector3(0.9, 0.8, 1.8), _lam2)
	o.caixa(Vector3(0.3, 0.12, 0.4), Vector3(s * 3.9, CIMA + 0.86, -29.9), ColegioObra.liso(Color(0.62, 0.20, 0.16), true), false, 0.2)
	o.torno([[0.0, 0.0], [0.09, 0.03], [0.10, 0.10], [0.04, 0.17], [0.0, 0.15]], Vector3(s * 3.9, CIMA + 0.8, -29.1), ColegioObra.liso(Color(0.76, 0.14, 0.10), true, 0.3), 9)
	_letra(titulo, Vector3(s * 2.3, CIMA + 3.0, -28.0), 0.26, PI / 2 * s, Color(0.42, 0.30, 0.18), nome)
	_estante(o, Vector3(s * 8.4, CIMA, -31.7), 4.0, 0.0, false)
	o.imagem(ColegioObra.figura("mural", true), Vector3(s * 9.4, CIMA + 2.0, -22.33), Vector3.FORWARD, 3.2, 1.6)
	for z in [-26.0]:
		for x in [s * 6.0, s * 10.6]:
			_pendente(o, nome, Vector3(x, CIMA + 2.95, z), TETO, 1.6, 9.0)
	_luz(nome, Vector3(s * 12.0, 6.8, -26.1), 1.3, 11.0, "dia", Color(1.0, 0.94, 0.82))
	o.terminar(self, 50.0)
	# carteiras viradas para a lousa
	var c := _obra(nome, 0.0)
	c.grupo = ""
	var md := ColegioObra.tex("madeira", 1.0, Color.WHITE, true, 0.6)
	c.caixa(Vector3(0.68, 0.05, 0.48), Vector3(0, 0.74, 0), md, false)
	c.caixa(Vector3(0.6, 0.12, 0.4), Vector3(0, 0.66, 0), _ferro, false)
	c.caixa(Vector3(0.44, 0.05, 0.42), Vector3(0, 0.45, 0.62), md, false)
	c.caixa(Vector3(0.44, 0.34, 0.04), Vector3(0, 0.78, 0.83), md, false)
	for x in [-0.29, 0.29]:
		c.caixa(Vector3(0.04, 0.72, 0.04), Vector3(x, 0.36, -0.18), _ferro, false)
		c.caixa(Vector3(0.04, 0.04, 1.0), Vector3(x * 0.75, 0.05, 0.32), _ferro, false)
		c.caixa(Vector3(0.04, 0.9, 0.04), Vector3(x * 0.7, 0.45, 0.82), _ferro, false)
	var onde: Array[Transform3D] = []
	var chao := StaticBody3D.new()
	chao.add_to_group(GRUPO)
	add_child(chao)
	for i in 4:
		for k in 4:
			if (i * 4 + k + int(s)) % 7 == 3:
				continue
			var t := Transform3D(Basis(Vector3.UP, s * PI / 2 + _acaso.randf_range(-0.1, 0.1)), Vector3(s * (6.6 + i * 1.75), CIMA, -30.2 + k * 1.75))
			onde.append(t)
			var f := CollisionShape3D.new()
			f.shape = BoxShape3D.new()
			f.shape.size = Vector3(0.68, 0.8, 1.2)
			f.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0.3))
			chao.add_child(f)
	c.repetir(self, onde, 40.0)

func _quartos() -> void:
	## Dormitório, com a cama do Souza arrumada do jeito que ele deixou.
	dormitorio = Node3D.new()
	dormitorio.position = ColegioFora.DORM - Vector3(0, 0, ColegioFora.PRINCIPAL)
	dormitorio.rotation.y = ColegioFora.DORM_GIRO
	add_child(dormitorio)
	var f := 0.05
	var o := _obra("dormitorio", f)
	_comodo(o, -12.2, 12.2, -10.7, -0.3, f, 3.75, ColegioObra.tex("assoalho", 2.2, Color.WHITE, true, 0.6), {"s": [[0.0, 2.1, 3.0]]})
	o.colisor(Vector3(24.4, 0.4, 10.4), Vector3(0, f - 0.2, -5.5))
	o.colisor(Vector3(2.4, 0.4, 0.7), Vector3(0, f - 0.2, -0.1))
	_vigas(o, -12.2, 12.2, -10.7, -0.3, 3.75, 3.4)
	for i in 7:
		var x := (i - 3.0) * 3.2
		if absf(x) > 2.2:
			_janela(o, Vector3(x, 2.15, -0.3), Vector3.FORWARD, 1.5, 1.9)
		_janela(o, Vector3(x, 2.15, -10.7), Vector3.BACK, 1.5, 1.9)
	var lencol := ColegioObra.liso(Color(0.90, 0.88, 0.82), true)
	for i in 7:
		for s in [-1.0, 1.0]:
			var x: float = (i - 3.0) * 3.2 + 1.35
			if i == 6 or (s > 0.0 and absf(x) < 3.0):
				continue
			var souza: bool = i == 5 and s < 0.0
			var z := -9.55 if s < 0.0 else -1.45
			o.em(Vector3(x, f, z), 0.0 if s < 0.0 else PI)
			o.caixa(Vector3(1.05, 0.28, 2.05), Vector3(0, 0.34, 0), _lam2, false)
			o.caixa(Vector3(0.98, 0.18, 1.98), Vector3(0, 0.56, 0), lencol, false)
			o.caixa(Vector3(1.02, 0.12, 1.3), Vector3(0, 0.62, 0.34), ColegioObra.liso([Color(0.52, 0.14, 0.14), Color(0.16, 0.34, 0.27), Color(0.20, 0.28, 0.44)][(i + int(s)) % 3] if not souza else Color(0.36, 0.20, 0.48), true), false)
			o.caixa(Vector3(0.7, 0.14, 0.4), Vector3(0, 0.70, -0.72), lencol, false)
			o.caixa(Vector3(1.09, 1.1, 0.08), Vector3(0, 0.55, -1.04), _lam, false)
			o.caixa(Vector3(1.09, 0.7, 0.08), Vector3(0, 0.35, 1.04), _lam, false)
			o.colisor(Vector3(1.05, 0.7, 2.1), Vector3(0, 0.35, 0))
			o.caixa(Vector3(0.5, 0.55, 0.45), Vector3(0.95, 0.275, -0.8), _lam2)  # criado-mudo
			if souza:
				o.caixa(Vector3(0.12, 0.2, 0.02), Vector3(0.95, 0.66, -0.8), _ouro, false)
			o.em(Vector3.ZERO)
	_letra("SOUZA\nvolto já", Vector3(8.0, 3.1, -10.62), 0.2, 0.0, Color(0.42, 0.16, 0.14), "dormitorio", dormitorio)
	_armarios(o, Vector3(-11.94, f, -2.6), Vector3.FORWARD, Vector3.RIGHT, 9)
	_armarios(o, Vector3(11.94, f, -2.6), Vector3.FORWARD, Vector3.LEFT, 9)
	o.quad(ColegioObra.tex("tapete", 1.5, Color(0.7, 0.85, 1.0), true, 1.0), Vector3(-10.6, f + 0.012, -6.3), Vector3(10.6, f + 0.012, -6.3), Vector3(10.6, f + 0.012, -4.7), Vector3(-10.6, f + 0.012, -4.7))
	for x in [-6.8, 0.0, 6.8]:
		_pendente(o, "dormitorio", Vector3(x, 2.95, -5.5), 3.75, 1.5, 9.0, x > 1.0, dormitorio)
	for x in [-7.0, 7.0]:
		_luz("dormitorio", Vector3(x, 2.5, -2.4), 0.9, 10.0, "dia", Color(1.0, 0.94, 0.82), false, dormitorio)
	var p := _porta(o, Vector3(0, f, -0.15), 0.0, 2.1, 3.0, "", ["dormitorio", "fora"], 0.4)
	p.alcance = 2.2
	dormitorio.add_child(p)
	o.terminar(dormitorio, 60.0)
	o = ColegioObra.new()
	o.grupo = GRUPO_DORM
	var s := ColegioFora.SOLEIRA
	o.barreira(s.position - Vector3(0, 0, ColegioFora.PRINCIPAL), s.end - Vector3(0, 0, ColegioFora.PRINCIPAL))
	o.terminar(self)

# ---------- o tempo passa ----------

func atualizar(dt: float, noite: float, tarde: float, ligada: bool, terror: bool) -> void:
	## Lâmpada com energia, sol pelas janelas de dia. Sem nenhum dos dois, só a lanterna.
	acesa = ligada
	_pisca -= dt
	if _pisca <= 0.0:
		_pisca = randf_range(0.04, 0.7)
		_falha = 0.12 if randf() < 0.35 else 1.0
	var dia := 1.0 - noite
	for l in luzes:
		var e: float
		if l[2] == "dia":
			e = l[1] * dia
		else:
			e = l[1] * lerpf(0.62, 1.0, noite) if ligada else 0.0
			if l[3] and terror:
				e *= _falha
		l[0].light_energy = e
		l[0].visible = e > 0.01
	_bulbo.albedo_color = Color(1.0, 0.90, 0.68) if ligada else Color(0.34, 0.33, 0.30).lerp(Color(0.05, 0.06, 0.07), noite)
	var fora := Color(1.0, 0.98, 0.92).lerp(Color(1.0, 0.72, 0.44), tarde).lerp(Color(0.05, 0.075, 0.10), noite)
	_ceu_janela.albedo_color = fora
	_vitral.albedo_color = Color(1.0, 0.97, 0.92).lerp(Color(0.10, 0.12, 0.16), noite) + (Color(0.22, 0.17, 0.12) * noite if ligada else Color.BLACK)
	ColegioObra.clarear(lerpf(1.0, 0.62 if ligada else (0.16 if terror else 0.3), noite))
