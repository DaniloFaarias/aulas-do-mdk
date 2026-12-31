class_name LojaArmas
extends Node3D
## A loja de armas por fora e por dentro, num lote de 17 x 13 m. A origem é o meio do lote, no chão, e a
## frente olha para +z. Comprar é no balcão. O desenho saiu de docs/conceito/loja.jpg.

const NOME := "ARMAS E PESCA DO MANDRAKE"
const PISO := 0.06
const L := 8.25          ## metade da largura, por dentro
const FUNDO := -6.1
const FRENTE := 4.5
const ALTO := 3.4        ## até o forro
const PORTA := 1.15      ## metade do vão

var armas: Armas
var balcao := Balcao.new()
var dados: Dictionary
var _folhas: Array[Node3D] = []
var _trava := CollisionShape3D.new()
var _abre := 0.0
var _vendedor: Node3D
var _anim: Animador
var _luzes: Array[Light3D] = []
var _tubo := StandardMaterial3D.new()
var c: Construtor        ## paredes e móveis grandes
var m: Construtor        ## miudeza, que some de longe

class Balcao extends Node3D:
	var alcance := 2.6
	var loja: LojaArmas
	func dica(quem: Node3D) -> String:
		return "ver as armas" if loja.to_local(quem.global_position).z > -2.7 else ""
	func usar(quem: Node3D) -> void:
		loja.armas.painel.abrir(quem)

func instalar(cidade: Cidade, d: Dictionary) -> void:
	dados = d
	var giro := Basis(Vector3.UP, deg_to_rad(d.giro))
	rotation.y = deg_to_rad(d.giro)
	position = Vector3(d.em[0], 0.07, d.em[1])
	var rua := INF        ## altura da calçada, medida do chão da loja; na grade os dois são iguais
	if cidade.has_method("chao"):  # o piso fica acima do ponto mais alto do lote
		var alto := -INF
		for x in range(-8, 9, 4):
			for z in range(-6, 7, 3):
				var q := position + giro * Vector3(x, 0, z)
				alto = maxf(alto, cidade.chao(q.x, q.z))
		var f := position + giro * Vector3(0, 0, 7.4)
		position.y = alto
		rua = cidade.chao(f.x, f.z) - alto
	_montar(rua)
	cidade.lugares.append({"nome": d.nome, "em": to_global(Vector3(0, 0, 5.5)), "tipo": "armas"})
	var a := giro.x.abs() * float(d.lote[0]) + giro.z.abs() * 11.0
	cidade.plantas.append([Rect2(position.x - a.x / 2, position.z - a.z / 2, a.x, a.z), Color(0.62, 0.36, 0.22)])

func _montar(entrada: float) -> void:
	c = Construtor.new()
	m = Construtor.new()
	m.camada = 16
	_tubo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tubo.albedo_color = Color(1.0, 0.96, 0.86)
	_casca(entrada)
	_porta()
	_fachada()
	_painel_de_armas()
	_balcao()
	_prateleiras()
	_canto_da_pesca()
	_mesas()
	_luz()
	c.terminar(self, 220.0)
	m.terminar(self, 45.0)
	_gente()

# ---------- obra ----------

func _casca(entrada: float) -> void:
	var tijolo := Texturas.material("tijolo", 0.45, Color(1.0, 0.92, 0.85))
	var fora := Texturas.material("reboco", 0.45, Color(1.12, 0.80, 0.42))
	var dentro := Texturas.material("reboco", 0.5, Color(0.80, 0.88, 0.74))
	var mad := Texturas.material("madeira", 0.8, Color(0.60, 0.50, 0.40))
	var forro := Texturas.material("reboco", 0.4, Color(1.15, 1.13, 1.05))
	var laje := Texturas.material("cimento", 0.5)
	c.caixa(Vector3(17.0, 1.6, 11.5), Vector3(0, PISO - 0.81, -0.75), laje)
	if entrada != INF:  # terreno torto: um pano de calçada liga a porta à rua, subindo ou descendo
		var h := PISO - entrada
		var l := maxf(2.4, absf(h) * 3.2)
		var e := entrada + 0.01
		c.quad(laje, Vector3(-3.0, e, 5.0 + l), Vector3(-3.0, PISO, 5.0), Vector3(3.0, PISO, 5.0), Vector3(3.0, e, 5.0 + l))
		c.colisor(Vector3(6.0, 0.3, Vector2(l, h).length()), Vector3(0, (PISO + e) / 2 - 0.15, 5.0 + l / 2), 0.0, atan2(h, l))
	# piso xadrez
	var claro := Texturas.material("cimento", 0.7, Color(1.12, 1.08, 0.98))
	var escuro := Texturas.material("cimento", 0.7, Color(0.44, 0.40, 0.38))
	for i in 17:
		for j in 11:
			var x := -8.25 + i * 0.9706
			var z := FUNDO + j * 0.9636
			c.quad(claro if (i + j) % 2 else escuro, Vector3(x, PISO, z + 0.9636), Vector3(x, PISO, z), Vector3(x + 0.9706, PISO, z), Vector3(x + 0.9706, PISO, z + 0.9636))
	# paredes: por fora uma cor, por dentro outra
	var t := 0.24
	for p in [[Vector3(17.0, 4.5, t), Vector3(0, 2.2, FUNDO - t / 2)], [Vector3(t, 4.5, 10.8), Vector3(-L - t / 2, 2.2, -0.8)], [Vector3(t, 4.5, 10.8), Vector3(L + t / 2, 2.2, -0.8)]]:
		c.caixa(p[0], p[1], fora)
	c.face(Vector3(0, ALTO / 2 + 0.45, FUNDO + 0.01), Vector3.BACK, L * 2, ALTO - 0.9, dentro)
	c.face(Vector3(-L + 0.01, ALTO / 2 + 0.45, (FUNDO + FRENTE) / 2), Vector3.RIGHT, FRENTE - FUNDO, ALTO - 0.9, dentro)
	c.face(Vector3(L - 0.01, ALTO / 2 + 0.45, (FUNDO + FRENTE) / 2), Vector3.LEFT, FRENTE - FUNDO, ALTO - 0.9, dentro)
	for w in [[Vector3(L * 2, 0.92, 0.05), Vector3(0, 0.5, FUNDO + 0.03)], [Vector3(0.05, 0.92, 10.5), Vector3(-L + 0.03, 0.5, -0.8)], [Vector3(0.05, 0.92, 10.5), Vector3(L - 0.03, 0.5, -0.8)]]:
		c.caixa(w[0], w[1], mad, false)
		c.caixa(w[0] * Vector3(1, 0, 1) + Vector3(0.05, 0.07, 0.05), w[1] + Vector3(0, 0.48, 0), Texturas.material("madeira", 0.8, Color(0.42, 0.34, 0.27)), false)
	c.caixa(Vector3(17.0, 0.3, 11.1), Vector3(0, ALTO + 0.15, -0.8), forro)
	c.caixa(Vector3(17.2, 0.22, 0.4), Vector3(0, 4.5, FUNDO - 0.1), laje, false)
	for x in [-1.0, 1.0]:
		c.caixa(Vector3(0.4, 0.22, 11.2), Vector3(x * 8.4, 4.5, -0.8), laje, false)
	# a frente: tijolo embaixo, vitrine e o vão da porta
	var z := FRENTE + t / 2
	for s in [-1.0, 1.0]:
		c.caixa(Vector3(7.35, 0.75, t), Vector3(s * 4.83, 0.36, z), tijolo)
		c.caixa(Vector3(1.0, 2.1, t), Vector3(s * 1.66, 1.75, z), tijolo)
		c.caixa(Vector3(0.95, 2.1, t), Vector3(s * 8.02, 1.75, z), tijolo)
		c.caixa(Vector3(5.6, 0.1, 0.42), Vector3(s * 4.85, 0.77, z), laje, false)
	c.caixa(Vector3(17.0, 1.75, t), Vector3(0, 3.65, z), fora)
	c.face(Vector3(0, 3.1, FRENTE - 0.01), Vector3.FORWARD, L * 2, 0.62, dentro)
	c.caixa(Vector3(17.3, 0.24, 0.5), Vector3(0, 4.58, z), laje, false)
	var vidro := vidraca()
	var ferro := Texturas.liso(Color(0.12, 0.12, 0.13), 0.45)
	for s in [-1.0, 1.0]:
		c.colisor(Vector3(5.4, 2.0, 0.08), Vector3(s * 4.85, 1.75, z))
		c.face(Vector3(s * 4.85, 1.78, z), Vector3.BACK, 5.38, 1.96, vidro)
		c.face(Vector3(s * 4.85, 1.78, z - 0.01), Vector3.FORWARD, 5.38, 1.96, vidro)
		for k in 4:
			c.caixa(Vector3(0.06, 1.98, 0.09), Vector3(s * 4.85 + (k - 1.5) * 1.78, 1.79, z), ferro, false)
		for y in [0.83, 2.75]:
			c.caixa(Vector3(5.42, 0.06, 0.09), Vector3(s * 4.85, y, z), ferro, false)

static func vidraca() -> StandardMaterial3D:
	var v := StandardMaterial3D.new()
	v.albedo_color = Color(0.72, 0.86, 0.88, 0.13)
	v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	v.roughness = 0.06
	v.metallic_specular = 0.9
	return v

func _porta() -> void:
	## Duas folhas de vidro que abrem para quem chega.
	var corpo := StaticBody3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(PORTA * 2, 2.6, 0.1)
	_trava.shape = forma
	_trava.position = Vector3(0, 1.35, FRENTE + 0.12)
	corpo.add_child(_trava)
	add_child(corpo)
	var moldura := Texturas.material("madeira", 1.0, Color(0.55, 0.22, 0.14))
	for s in [-1.0, 1.0]:
		var o := Construtor.new()
		var w := PORTA - 0.02
		for x in [0.05, w - 0.05]:
			o.caixa(Vector3(0.1, 2.6, 0.07), Vector3(-s * x, 1.36, 0), moldura, false)
		for y in [0.18, 1.0, 2.58]:
			o.caixa(Vector3(w, 0.22 if y < 0.5 else 0.1, 0.07), Vector3(-s * w / 2, y, 0), moldura, false)
		o.caixa(Vector3(0.05, 0.5, 0.12), Vector3(-s * (w - 0.14), 1.2, 0), Texturas.liso(Color(0.75, 0.6, 0.25), 0.35), false)
		for f in [Vector3.BACK, Vector3.FORWARD]:
			o.face(Vector3(-s * w / 2, 1.8, 0) + f * 0.01, f, w - 0.2, 1.5, vidraca())
			o.face(Vector3(-s * w / 2, 0.62, 0) + f * 0.01, f, w - 0.2, 0.7, moldura)
		var folha := Node3D.new()
		folha.position = Vector3(s * PORTA, 0, FRENTE + 0.12)
		o.terminar(folha, 120.0)
		add_child(folha)
		_folhas.append(folha)

func _fachada() -> void:
	var ferro := Texturas.liso(Color(0.12, 0.12, 0.13), 0.45)
	var z := FRENTE + 0.24
	c.caixa(Vector3(12.6, 1.05, 0.16), Vector3(0, 3.86, z + 0.1), Texturas.material("madeira", 0.7, Color(0.36, 0.22, 0.15)), false)
	for y in [3.36, 4.36]:
		c.caixa(Vector3(12.8, 0.08, 0.22), Vector3(0, y, z + 0.12), Texturas.liso(Color(0.85, 0.58, 0.16), 0.5), false)
	letra(self, NOME, Vector3(0, 3.95, z + 0.2), 0.58, Color(1.0, 0.76, 0.24), 0.0, 180.0)
	letra(self, "anzol, minhoca e conversa fiada", Vector3(0, 3.53, z + 0.2), 0.22, Color(0.96, 0.92, 0.80), 0.0, 90.0)
	# toldo listrado sobre a porta e as vitrines
	for k in 28:
		var x := -7.7 + k * 0.55
		var pano := Texturas.material("reboco", 1.5, Color(1.25, 0.28, 0.20) if k % 2 else Color(1.45, 1.42, 1.30))
		var a := Vector3(x, 3.22, z)
		var b := Vector3(x, 2.80, z + 1.15)
		var d := Vector3(0.55, 0, 0)
		c.quad(pano, b, a, a + d, b + d)
		c.quad(pano, b + d - Vector3(0, 0.01, 0), a + d - Vector3(0, 0.01, 0), a - Vector3(0, 0.01, 0), b - Vector3(0, 0.01, 0))
		c.quad(pano, b + Vector3(0, -0.2, 0), b, b + d, b + d + Vector3(0, -0.2, 0))
		c.quad(pano, b + d + Vector3(0, -0.2, 0), b + d, b, b + Vector3(0, -0.2, 0))
	for x in [-7.6, -2.6, 2.6, 7.6]:
		m.fio(Vector3(x, 3.3, z), Vector3(x, 2.82, z + 1.1), 0.0, ferro)
	# por cima de tudo, uma escopeta do tamanho de um poste e um peixe que não gostou
	var g := ArmaModelo.no("escopeta")
	g.transform = Transform3D(Basis(Vector3.BACK, 0.10).scaled(Vector3(4.6, 4.6, 4.6)), Vector3(-1.4, 5.05, z - 0.1))
	g.visibility_range_end = 180.0
	add_child(g)
	c.caixa(Vector3(0.1, 0.6, 0.1), Vector3(-1.2, 4.85, z - 0.1), ferro, false)
	c.caixa(Vector3(0.1, 0.7, 0.1), Vector3(1.4, 4.95, z - 0.1), ferro, false)
	# ar-condicionado, caixas de luz e cartazes
	c.caixa(Vector3(0.9, 0.62, 0.42), Vector3(-L - 0.46, 2.6, -2.5), Texturas.liso(Color(0.80, 0.80, 0.77)), false, PI / 2)
	m.cilindro(0.2, 0.2, 0.05, Vector3(-L - 0.70, 2.6, -2.5), ferro)
	letra(self, "NÃO VENDEMOS\nPARA INSPETOR", Vector3(-6.6, 1.55, z - 0.07), 0.2, Color(0.95, 0.90, 0.75), 0.0, 45.0)
	letra(self, "MINHOCA\nFRESCA", Vector3(6.6, 1.55, z - 0.07), 0.24, Color(1.0, 0.82, 0.35), 0.0, 45.0)
	for s in [-1.0, 1.0]:  # degrau da vitrine, com o que está em oferta
		c.caixa(Vector3(5.3, 0.62, 0.7), Vector3(s * 4.85, 0.36, FRENTE - 0.38), Texturas.material("madeira", 0.8, Color(0.75, 0.62, 0.50)))
		for k in 2:
			_maleta(Vector3(s * 4.85 - 1.3 + k * 2.6, 0.67, FRENTE - 0.42), 0.15 - k * 0.3, 0.8)
	_pendurar(["escopeta", "extintor", "taco"], [Transform3D(Basis(Vector3.UP, 0.1).rotated(Vector3.BACK, 0.2).scaled(Vector3.ONE * 1.3), Vector3(-5.1, 1.25, FRENTE - 0.42)), Transform3D(Basis().scaled(Vector3.ONE * 1.2), Vector3(4.85, 1.18, FRENTE - 0.42)), Transform3D(Basis(Vector3.BACK, 1.2).scaled(Vector3.ONE * 1.1), Vector3(5.6, 0.86, FRENTE - 0.42))])

static func letra(pai: Node3D, t: String, p: Vector3, tam: float, cor: Color, giro := 0.0, longe := 40.0, sombreada := false) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Estilo.forte
	l.font_size = 96
	l.pixel_size = tam / 96.0
	l.modulate = cor
	l.outline_modulate = Color(0.08, 0.05, 0.03)
	l.outline_size = 14 if not sombreada else 0
	l.shaded = sombreada
	l.position = p
	l.rotation.y = giro
	l.visibility_range_end = longe
	pai.add_child(l)
	return l

# ---------- por dentro ----------

func _pendurar(nomes: Array, onde: Array) -> void:
	## Várias armas de enfeite: as de tinta no vértice viram uma malha só.
	var st := SurfaceTool.new()
	var tem := false
	for k in nomes.size():
		if nomes[k] in ArmaModelo.COM_FOTO:
			var n := ArmaModelo.no(nomes[k])
			n.transform = onde[k]
			n.visibility_range_end = 45.0
			add_child(n)
		else:
			st.append_from(ArmaModelo.malha(nomes[k]), 0, onde[k])
			tem = true
	if tem:
		var n := MeshInstance3D.new()
		n.mesh = st.commit()
		n.material_override = ArmaModelo.malha("fuzil").surface_get_material(0)
		n.visibility_range_end = 45.0
		add_child(n)

func _maleta(p: Vector3, giro: float, e := 1.0) -> void:
	var n := ArmaModelo.no("maleta")
	n.transform = Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * e), p)
	n.visibility_range_end = 45.0
	add_child(n)

func _peca(nome: String, p: Vector3, giro := 0.0, e := 1.0) -> void:
	var n := ArmaModelo.peca(nome)
	n.transform = Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * e), p)
	for i: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		i.visibility_range_end = 35.0
	add_child(n)

func _painel_de_armas() -> void:
	var z := FUNDO + 0.08
	c.caixa(Vector3(11.4, 1.95, 0.08), Vector3(0, 1.98, z), Texturas.material("madeira", 0.55, Color(1.30, 1.28, 1.15)), false)
	for y in [0.98, 2.98]:
		c.caixa(Vector3(11.6, 0.09, 0.13), Vector3(0, y, z), Texturas.material("madeira", 0.8, Color(0.42, 0.34, 0.27)), false)
	var nomes := []
	var onde := []
	var linhas := [["parede_1", "fuzil", "parede_2", "escopeta", "parede_6"], ["escopeta", "parede_4", "parede_5", "parede_1", "fuzil"], ["submetralhadora", "parede_3", "parede_6", "submetralhadora", "parede_3"]]
	var gancho := Texturas.liso(Color(0.62, 0.62, 0.64), 0.3)
	var preco := Texturas.liso(Color(0.93, 0.88, 0.68))
	for j in 3:
		for i in 5:
			var nome: String = linhas[j][i]
			var e := 1.55
			var cx := ArmaModelo.malha(nome).get_aabb().get_center() * e
			var p := Vector3(-4.5 + i * 2.25, 2.68 - j * 0.6, z + 0.13)
			nomes.append(nome)
			onde.append(Transform3D(Basis.from_scale(Vector3.ONE * e), p - cx))
			for s in [-0.33, 0.33]:
				m.caixa(Vector3(0.025, 0.035, 0.12), p + Vector3(s, -0.07, -0.05), gancho, false)
			m.caixa(Vector3(0.36, 0.12, 0.015), p + Vector3(0, -0.27, -0.07), preco, false)
	for k in 4:
		nomes.append("taco")
		onde.append(Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3.ONE * 1.35), Vector3(-7.4 + k * 0.32, 1.45, z + 0.1)))
	c.caixa(Vector3(1.5, 0.1, 0.16), Vector3(-6.92, 1.95, z + 0.02), Texturas.material("madeira", 0.8, Color(0.60, 0.50, 0.40)), false)
	for k in 3:
		nomes.append("extintor")
		onde.append(Transform3D(Basis(Vector3.UP, 0.4 * k), Vector3(6.35 + k * 0.55, 1.75, z + 0.16)))
	c.caixa(Vector3(1.9, 0.07, 0.36), Vector3(6.9, 1.33, z + 0.14), Texturas.material("madeira", 0.8, Color(0.60, 0.50, 0.40)), false)
	_pendurar(nomes, onde)
	var l := letra(self, NOME, Vector3(0, 3.17, z + 0.06), 0.30, Color(1.0, 0.80, 0.36))
	l.outline_size = 8

func _balcao() -> void:
	var mad := Texturas.material("madeira", 0.8, Color(0.92, 0.78, 0.62))
	var ferro := Texturas.liso(Color(0.14, 0.14, 0.15), 0.4)
	var vidro := vidraca()
	var o := Vector3(0.3, PISO, -2.7)
	c.colisor(Vector3(8.4, 1.1, 0.85), o + Vector3(0, 0.55, 0))
	c.caixa(Vector3(8.4, 0.52, 0.85), o + Vector3(0, 0.26, 0), mad, false)
	for k in 5:  # almofadas da frente
		c.caixa(Vector3(1.4, 0.3, 0.04), o + Vector3(-3.32 + k * 1.66, 0.27, 0.435), Texturas.material("madeira", 0.8, Color(0.62, 0.50, 0.40)), false)
	c.caixa(Vector3(8.3, 0.03, 0.8), o + Vector3(0, 0.535, 0), Texturas.liso(Color(0.36, 0.05, 0.07), 1.0), false)
	for f in [Vector3.BACK, Vector3.FORWARD]:
		c.face(o + Vector3(0, 0.81, 0) + f * 0.41, f, 8.36, 0.5, vidro)
	c.quad(vidro, o + Vector3(-4.18, 1.07, 0.41), o + Vector3(-4.18, 1.07, -0.41), o + Vector3(4.18, 1.07, -0.41), o + Vector3(4.18, 1.07, 0.41))
	for x in [-4.18, -2.09, 0.0, 2.09, 4.18]:
		c.caixa(Vector3(0.045, 0.55, 0.82), o + Vector3(x, 0.81, 0), ferro if absf(x) > 4.0 else vidro, false)
	for z in [-0.41, 0.41]:
		c.caixa(Vector3(8.4, 0.045, 0.045), o + Vector3(0, 1.07, z), ferro, false)
	var nomes := []
	var onde := []
	var l := ["pistola", "balcao_1", "balcao_4", "balcao_2", "balcao_3", "balcao_1", "pistola", "balcao_2", "balcao_4", "balcao_3"]
	for k in l.size():
		nomes.append(l[k])  # deitadas no feltro
		onde.append(Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3.ONE * 1.25), o + Vector3(-3.95 + k * 0.84, 0.60, 0.1)))
		m.caixa(Vector3(0.2, 0.012, 0.09), o + Vector3(-3.78 + k * 0.84, 0.558, 0.3), Texturas.liso(Color(0.93, 0.88, 0.68)), false)
	_pendurar(nomes, onde)
	_peca("CashRegister_01", o + Vector3(3.2, 1.08, -0.02), PI, 0.75)
	_peca("metal_stool_01", Vector3(-2.6, PISO, -1.5), 0.6)
	_peca("metal_stool_01", Vector3(-5.6, PISO, -4.4), 0.2)
	balcao.loja = self
	balcao.position = o + Vector3(0, 0.95, 0.9)
	balcao.alcance = 3.4
	balcao.add_to_group("usaveis")
	add_child(balcao)

func _prateleiras() -> void:
	## Caixas de cartucho na parede da direita.
	var mad := Texturas.material("madeira", 0.8, Color(0.80, 0.68, 0.54))
	var r := RandomNumberGenerator.new()
	r.seed = 67
	var x := L - 0.3
	c.colisor(Vector3(0.55, 2.4, 5.6), Vector3(x, 1.2, -1.6))
	for y in [0.35, 0.92, 1.49, 2.06]:
		c.caixa(Vector3(0.5, 0.05, 5.6), Vector3(x, y, -1.6), mad, false)
	for z in [-4.38, -2.52, -0.66, 1.18]:
		c.caixa(Vector3(0.52, 2.35, 0.07), Vector3(x, 1.2, z), mad, false)
	var cores := [Color(0.70, 0.14, 0.10), Color(0.13, 0.32, 0.56), Color(0.78, 0.58, 0.14), Color(0.16, 0.44, 0.22), Color(0.56, 0.40, 0.25), Color(0.72, 0.70, 0.62)]
	for y in [0.375, 0.945, 1.515, 2.085]:
		var z := -4.28
		while z < 0.95:
			var w := r.randf_range(0.2, 0.42)
			var h := r.randf_range(0.17, 0.36)
			if r.randf() < 0.9 and [-2.52, -0.66].all(func(q): return absf(q - z - w / 2) > w / 2 + 0.05):
				var cor: Color = cores[r.randi() % cores.size()]
				var p := Vector3(x - 0.02, y + h / 2, z + w / 2)
				m.caixa(Vector3(0.32, h, w), p, Texturas.liso(cor, 0.75), false)
				m.caixa(Vector3(0.01, h * 0.4, w * 0.8), p - Vector3(0.163, 0, 0), Texturas.liso(cor.lerp(Color(1, 0.95, 0.8), 0.72), 0.75), false)
			z += w + r.randf_range(0.03, 0.12)
	letra(self, "MUNIÇÃO", Vector3(L - 0.03, 2.72, -1.6), 0.3, Color(0.70, 0.12, 0.08), -PI / 2, 30.0, true)

func _canto_da_pesca() -> void:
	## A parede da esquerda: alvo, cartaz, varas, maletas empilhadas.
	var x := -L + 0.03
	_peca("dartboard", Vector3(x, 1.95, -0.6), PI / 2, 1.9)
	_peca("wall_clock", Vector3(x, 2.75, -2.2), PI / 2, 1.5)
	c.caixa(Vector3(0.03, 0.95, 1.5), Vector3(x + 0.02, 2.0, 1.35), Texturas.liso(Color(0.92, 0.86, 0.68)), false)
	letra(self, "FIADO SÓ\nAMANHÃ", Vector3(x + 0.045, 2.0, 1.35), 0.27, Color(0.70, 0.10, 0.06), PI / 2, 30.0, true)
	for k in 5:
		var cor: Color = [Color(0.62, 0.42, 0.18), Color(0.20, 0.34, 0.24), Color(0.55, 0.16, 0.10), Color(0.62, 0.42, 0.18), Color(0.16, 0.22, 0.40)][k]
		var z := 2.6 + k * 0.28
		var mat := Texturas.liso(cor, 0.4)
		for j in 6:  # vara que afina e verga
			var a := Vector3(x + 0.12 + j * j * 0.008, PISO + 0.2 + j * 0.45, z)
			var b := Vector3(x + 0.12 + (j + 1) * (j + 1) * 0.008, PISO + 0.2 + (j + 1) * 0.45, z)
			_vareta(a, b, 0.017 - j * 0.0022, mat)
		_vareta(Vector3(x + 0.11, PISO + 0.05, z), Vector3(x + 0.12, PISO + 0.5, z), 0.026, Texturas.liso(Color(0.12, 0.09, 0.07)))
	c.caixa(Vector3(0.3, 0.12, 1.6), Vector3(x + 0.14, PISO + 0.06, 3.15), Texturas.material("madeira", 0.8, Color(0.60, 0.50, 0.40)), false)
	for q in [[Vector3(-7.45, 0, -3.3), 1.45, 1.15], [Vector3(-7.5, 0.43, -3.35), 1.65, 1.15], [Vector3(-7.42, 0.86, -3.3), 1.5, 1.15], [Vector3(-7.4, 0, -1.7), 1.8, 1.15]]:
		_maleta(q[0] + Vector3(0, PISO, 0), q[1], q[2])
	c.colisor(Vector3(0.8, 1.3, 1.5), Vector3(-7.45, 0.65, -3.3))
	c.colisor(Vector3(0.8, 0.5, 1.5), Vector3(-7.4, 0.25, -1.7))

func _vareta(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var u := (b - a).normalized().cross(Vector3.BACK).normalized() * r
	var w := (b - a).normalized().cross(u).normalized() * r
	for k in 6:
		var p := u * cos(TAU * k / 6) + w * sin(TAU * k / 6)
		var q := u * cos(TAU * (k + 1) / 6) + w * sin(TAU * (k + 1) / 6)
		m.quad(mat, a + p, b + p, b + q, a + q)

func _mesas() -> void:
	## Duas ilhas com a parte de zoeira: ovo, gude, bombinha, garrafa e baladeira.
	var mad := Texturas.material("madeira", 0.8, Color(0.92, 0.78, 0.62))
	var pano := Texturas.liso(Color(0.16, 0.30, 0.22), 1.0)
	var nomes := []
	var onde := []
	for s in [-1.0, 1.0]:
		var o := Vector3(s * 4.6, PISO, 1.0)
		c.caixa(Vector3(2.7, 0.78, 1.15), o + Vector3(0, 0.39, 0), mad)
		c.caixa(Vector3(2.82, 0.07, 1.27), o + Vector3(0, 0.81, 0), Texturas.material("madeira", 0.8, Color(0.55, 0.44, 0.35)), false)
		c.caixa(Vector3(2.5, 0.02, 0.95), o + Vector3(0, 0.852, 0), pano, false)
		c.caixa(Vector3(0.05, 0.7, 0.05), o + Vector3(0, 1.2, -0.45), Texturas.liso(Color(0.12, 0.12, 0.13), 0.45), false)
		c.caixa(Vector3(1.5, 0.36, 0.04), o + Vector3(0, 1.6, -0.45), Texturas.liso(Color(0.86, 0.58, 0.16), 0.7), false)
		for f in [1.0, -1.0]:
			letra(self, "PARA QUEM TEM MIRA" if s < 0.0 else "PARA QUEM TEM VIZINHO", o + Vector3(0, 1.6, -0.45 + f * 0.025), 0.1, Color(0.16, 0.08, 0.04), 0.0 if f > 0.0 else PI, 25.0, true)
	for k in 12:  # ovos na bandeja
		nomes.append("ovo")
		onde.append(Transform3D(Basis(Vector3.UP, k * 1.3).scaled(Vector3.ONE * 1.1), Vector3(-5.55 + k % 4 * 0.15, PISO + 0.965, 0.85 + k / 4 * 0.16)))
	m.caixa(Vector3(0.68, 0.07, 0.56), Vector3(-5.33, PISO + 0.9, 1.01), Texturas.liso(Color(0.52, 0.46, 0.40)), false)
	for k in 4:
		nomes.append("estilingue")
		onde.append(Transform3D(Basis(Vector3.UP, 0.3).rotated(Vector3.RIGHT, -PI / 2 + 0.05).scaled(Vector3.ONE * 1.25), Vector3(-4.55 + k * 0.36, PISO + 0.90, 1.2)))
	for k in 6:
		nomes.append("gude")
		onde.append(Transform3D(Basis(Vector3.UP, k * 0.9).scaled(Vector3.ONE * 1.5), Vector3(-4.6 + k * 0.24, PISO + 0.90, 0.72)))
	for k in 8:
		nomes.append("bombinha")
		onde.append(Transform3D(Basis(Vector3.UP, k * 0.7).scaled(Vector3.ONE * 1.3), Vector3(3.6 + k % 4 * 0.26, PISO + 0.97, 0.75 + k / 4 * 0.36)))
	for k in 6:
		nomes.append("fedor")
		onde.append(Transform3D(Basis(Vector3.UP, -PI / 2 + 0.2 * (k - 2)).scaled(Vector3.ONE * 1.3), Vector3(4.9 + k % 3 * 0.32, PISO + 1.02, 0.75 + k / 3 * 0.36)))
	_pendurar(nomes, onde)

func _luz() -> void:
	for x in [-4.8, 0.0, 4.8]:
		c.caixa(Vector3(2.0, 0.07, 0.34), Vector3(x, ALTO - 0.05, -0.4), Texturas.liso(Color(0.82, 0.82, 0.80)), false)
		c.caixa(Vector3(1.9, 0.06, 0.09), Vector3(x, ALTO - 0.11, -0.4), _tubo, false)
		_lampada(Vector3(x, ALTO - 0.7, -0.4), Color(1.0, 0.93, 0.80), 1.5, 7.5)
	for x in [-3.4, 3.4]:  # quentes, no painel
		_lampada(Vector3(x, 3.0, FUNDO + 1.3), Color(1.0, 0.76, 0.45), 0.9, 4.2)

func _lampada(p: Vector3, cor: Color, forca: float, longe: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.light_energy = forca
	l.omni_range = longe
	l.omni_attenuation = 1.1
	l.distance_fade_enabled = true
	l.distance_fade_begin = 38.0
	l.distance_fade_length = 10.0
	add_child(l)
	_luzes.append(l)

func _gente() -> void:
	_vendedor = (load("res://assets/bonecos/gente_9.glb") as PackedScene).instantiate()
	_vendedor.position = Vector3(0.9, PISO, -3.75)
	add_child(_vendedor)
	_anim = Animador.new(_vendedor)
	_anim.parado = "bracos"

# ---------- a cada passo ----------

func _physics_process(dt: float) -> void:
	var perto := false
	var longe := true
	var fregues: Node3D = null
	for p: Node3D in get_tree().get_nodes_in_group("personagens"):
		var q := to_local(p.global_position)
		longe = longe and q.length() > 45.0
		perto = perto or (absf(q.x) < 2.0 and absf(q.z - FRENTE) < 2.3 and not p.carro)
		if absf(q.x) < L and q.z > -2.5 and q.z < FRENTE:
			fregues = p
	_vendedor.visible = not longe
	if longe:
		return
	if perto and _abre == 0.0:
		armas._som_em(to_global(Vector3(0, 1, FRENTE)), "sininho", 0.35)
	_trava.disabled = perto or _abre > 0.0
	_abre = move_toward(_abre, 1.0 if perto else 0.0, dt * 3.0)
	var a := smoothstep(0.0, 1.0, _abre) * deg_to_rad(86.0)
	_folhas[0].rotation.y = -a
	_folhas[1].rotation.y = a
	if fregues:
		var d := to_local(fregues.global_position) - _vendedor.position
		_vendedor.rotation.y = lerp_angle(_vendedor.rotation.y, clampf(atan2(d.x, d.z), -1.0, 1.0), 1.0 - exp(-dt * 5.0))
	_anim.acao = "fala" if armas.painel.aberto() else ""
	_anim.atualizar(dt, 0.0)
