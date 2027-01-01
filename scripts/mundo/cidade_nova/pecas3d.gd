class_name Pecas3D
extends RefCounted
## O que se repete pela cidade: janela, grade, caixa d'água, poste, semáforo, planta. Cada peça é um molde
## feito uma vez só. Nome que não está aqui vem de Texturas.objeto. Só na linha principal.

const BRANCO := Color(0.74, 0.73, 0.69)
const FERRO := Color(0.17, 0.17, 0.18)
const CONCRETO := Color(0.60, 0.58, 0.54)
const VIDRO := Color(0.09, 0.13, 0.16)

static var _cache := {}

static func malha(nome: String) -> Mesh:
	if not _cache.has(nome):
		if nome.begins_with("carga_"):
			_cache[nome] = Texturas.objeto(nome.trim_prefix("carga_"))
		else:
			var o := Obra.new()
			o.pe = -50.0  # molde não suja no pé
			var f := Callable(Pecas3D, "_" + nome)
			f.call(o)
			_cache[nome] = o.malha()
	return _cache[nome]

static func alcance(nome: String) -> float:
	if nome.begins_with("longe_"):
		return 700.0
	if nome.begins_with("carga_"):
		var n := nome.trim_prefix("carga_")
		if n.begins_with("arvore") or n.begins_with("palmeira"):
			return 230.0
		return 200.0 if n.begins_with("conteiner") else (75.0 if n in ["trashbag", "old_tyre", "plastic_monobloc_chair_01", "cardboard_box_01", "covered_car", "planter_box_01"] else 130.0)
	return {"poste": 420.0, "poste_ponte": 700.0, "semaforo": 260.0, "caixa_dagua": 420.0, "bananeira": 200.0, "moita": 170.0, "ponto": 260.0, "guarda_sol": 300.0, "janela": 280.0, "janela_acesa": 280.0, "janelao": 280.0, "janelao_aceso": 280.0, "vergalhao": 260.0}.get(nome, 150.0)

static func faz_sombra(nome: String) -> bool:
	if nome.begins_with("carga_"):
		return nome.contains("arvore") or nome.contains("palmeira") or nome.contains("cacamba") or nome.contains("conteiner")
	return nome in ["poste", "caixa_dagua", "ponto", "guarda_sol", "bananeira", "orelhao"]

# ---------- fachada: origem na parede, +z para fora ----------

static func _quadro(o: Obra, l: float, h: float, mat: String, folhas: int) -> void:
	## Batente saliente (o vidro fica 10 cm para dentro), folha de correr com caixilho próprio, vidro no fundo
	## (shaders/janela.gdshader) e peitoril com pingadeira. A cor da peça tinge o caixilho.
	var e := 0.09
	for s: float in [-1.0, 1.0]:
		o.caixa("tinta", Vector3(e, h + e * 2, 0.12), Vector3(s * (l + e) / 2, 0, 0.04), BRANCO, 0.0, 13)
		o.caixa("tinta", Vector3(l, e, 0.12), Vector3(0, s * (h + e) / 2, 0.04), BRANCO, 0.0, 49)
	var vm := "jluz" if mat == "acesa" else "jvidro"
	o.face(vm, Vector3(-l / 2, -h / 2, 0.0), Vector3(l, 0, 0), Vector3(0, h, 0), Color.WHITE)
	var g: Obra.Grupo = o._grupo(vm)
	var k := g.u.size() - 4
	for q in 4:
		g.u[k + q] = [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)][q]
	var lf := l / folhas
	for f in folhas:  # caixilho de cada folha, uma na frente da outra
		var x := -l / 2 + lf * (f + 0.5)
		var z := 0.035 if f % 2 == 0 else 0.065
		for s: float in [-1.0, 1.0]:
			o.caixa("tinta", Vector3(0.035, h, 0.03), Vector3(x + s * (lf / 2 - 0.018), 0, z), BRANCO.darkened(0.08), 0.0, 13)
			o.caixa("tinta", Vector3(lf, 0.035, 0.03), Vector3(x, s * (h / 2 - 0.018), z), BRANCO.darkened(0.08), 0.0, 17 if s > 0 else 33)
		o.caixa("ferro", Vector3(0.02, 0.08, 0.015), Vector3(x + (lf / 2 - 0.06) * (1 if f % 2 == 0 else -1), 0, z + 0.02), FERRO, 0.0, 1)  # puxador
	o.caixa("cimento", Vector3(l + 0.32, 0.07, 0.22), Vector3(0, -h / 2 - 0.12, 0.10), CONCRETO)
	o.caixa("cimento", Vector3(l + 0.32, 0.03, 0.02), Vector3(0, -h / 2 - 0.165, 0.2), CONCRETO.darkened(0.2), 0.0, 1)  # pingadeira

static func _janela(o: Obra) -> void:
	_quadro(o, 1.25, 1.15, "vidro", 2)

static func _janela_acesa(o: Obra) -> void:
	_quadro(o, 1.25, 1.15, "acesa", 2)

static func _janelao(o: Obra) -> void:
	_quadro(o, 1.9, 1.5, "vidro", 3)

static func _janelao_aceso(o: Obra) -> void:
	_quadro(o, 1.9, 1.5, "acesa", 3)

static func _grade(o: Obra) -> void:
	for k in 7:
		o.caixa("ferro", Vector3(0.025, 1.25, 0.025), Vector3(-0.6 + k * 0.2, 0, 0.19), FERRO, 0.0, 13)
	for y: float in [-0.55, 0.0, 0.55]:
		o.caixa("ferro", Vector3(1.35, 0.03, 0.03), Vector3(0, y, 0.19), FERRO, 0.0, 49)
	for x: float in [-0.66, 0.66]:
		o.caixa("ferro", Vector3(0.03, 1.25, 0.2), Vector3(x, 0, 0.10), FERRO, 0.0, 13)

static func _porta(o: Obra) -> void:
	## Origem no chão. A cor de cada uma vem na peça.
	var c := Color(0.95, 0.95, 0.95)
	o.caixa("tinta", Vector3(0.96, 2.1, 0.06), Vector3(0, 1.05, 0.03), c, 0.0, 1)
	for y: float in [0.55, 1.5]:
		o.caixa("tinta", Vector3(0.66, 0.72, 0.03), Vector3(0, y, 0.07), Color(0.75, 0.75, 0.75))
	for s: float in [-1.0, 1.0]:
		o.caixa("tinta", Vector3(0.10, 2.2, 0.13), Vector3(s * 0.53, 1.1, 0.04), Color(1.0, 1.0, 1.0), 0.0, 13)
	o.caixa("tinta", Vector3(1.16, 0.10, 0.13), Vector3(0, 2.17, 0.04), Color(1.0, 1.0, 1.0))
	o.caixa("ferro", Vector3(0.04, 0.16, 0.05), Vector3(0.38, 1.02, 0.10), Color(0.7, 0.65, 0.4))

static func _portao(o: Obra) -> void:
	## Um metro de portão de ferro; a peça estica na largura.
	for k in 8:
		o.caixa("ferro", Vector3(0.03, 1.8, 0.03), Vector3(-0.4375 + k * 0.125, 0.98, 0), Color(0.8, 0.8, 0.8), 0.0, 15)
	for y: float in [0.12, 0.62, 1.80]:
		o.caixa("ferro", Vector3(1.0, 0.05, 0.04), Vector3(0, y, 0), Color(0.8, 0.8, 0.8))
	o.caixa("ferro", Vector3(1.0, 0.5, 0.02), Vector3(0, 0.37, 0), Color(0.7, 0.7, 0.7))

static func _ar(o: Obra) -> void:
	o.caixa("tinta", Vector3(0.72, 0.48, 0.34), Vector3(0, 0, 0.22), Color(0.80, 0.79, 0.75))
	o.caixa("ferro", Vector3(0.40, 0.36, 0.01), Vector3(-0.1, 0, 0.395), FERRO, 0.0, 1)
	for x: float in [-0.25, 0.25]:
		o.caixa("ferro", Vector3(0.04, 0.04, 0.4), Vector3(x, -0.26, 0.2), FERRO)

static func _medidor(o: Obra) -> void:
	o.caixa("tinta", Vector3(0.34, 0.46, 0.16), Vector3(0, 1.45, 0.08), Color(0.62, 0.62, 0.58))
	o.caixa("vidro", Vector3(0.20, 0.16, 0.01), Vector3(0, 1.52, 0.165), VIDRO, 0.0, 1)
	o.caixa("tinta", Vector3(0.05, 2.4, 0.05), Vector3(0, 2.8, 0.05), Color(0.5, 0.5, 0.48))

static func _calha(o: Obra) -> void:
	## Um metro de cano, em pé.
	o.cilindro("tinta", 0.045, 0.045, 1.0, Vector3(0, 0, 0.06), Color(0.85, 0.84, 0.80), 6, false)

# ---------- laje ----------

static func _caixa_dagua(o: Obra) -> void:
	var azul := Color(0.10, 0.36, 0.66)
	o.caixa("cimento", Vector3(1.5, 0.35, 1.5), Vector3(0, 0.17, 0), CONCRETO)
	o.cilindro("tinta", 0.56, 0.70, 0.95, Vector3(0, 0.35, 0), azul, 14, false)
	o.cilindro("tinta", 0.76, 0.76, 0.07, Vector3(0, 1.28, 0), azul.lightened(0.12), 14, false)
	o.cilindro("tinta", 0.76, 0.22, 0.17, Vector3(0, 1.35, 0), azul.lightened(0.08), 14)
	o.vara("tinta", Vector3(0.6, 0.45, 0), Vector3(1.1, 0.02, 0.2), 0.05, Color(0.85, 0.85, 0.80))

static func _parabolica(o: Obra) -> void:
	o.vara("ferro", Vector3.ZERO, Vector3(0, 1.0, 0), 0.06, FERRO)
	o.t = Transform3D(Basis(Vector3(1, 0, 0), 0.95), Vector3(0, 1.05, 0))
	var c := Color(0.72, 0.72, 0.70)
	for q in [[0.05, 0.42, 0.0, 0.07], [0.42, 0.70, 0.07, 0.20]]:
		for j in 14:
			var a := TAU * j / 14
			var b := TAU * (j + 1) / 14
			var p := [Vector3(cos(a) * q[0], q[2], sin(a) * q[0]), Vector3(cos(a) * q[1], q[3], sin(a) * q[1]), Vector3(cos(b) * q[1], q[3], sin(b) * q[1]), Vector3(cos(b) * q[0], q[2], sin(b) * q[0])]
			o.quad("tinta", p[0], p[1], p[2], p[3], c)
			o.quad("tinta", p[3], p[2], p[1], p[0], c.darkened(0.3))
	o.vara("ferro", Vector3.ZERO, Vector3(0, 0.6, 0), 0.03, FERRO)

static func _antena(o: Obra) -> void:
	o.vara("ferro", Vector3.ZERO, Vector3(0, 2.6, 0), 0.035, FERRO)
	o.vara("ferro", Vector3(-0.7, 2.5, 0), Vector3(0.7, 2.5, 0), 0.025, FERRO)
	for k in 7:
		var l := 0.22 + k * 0.045
		o.vara("ferro", Vector3(-0.66 + k * 0.22, 2.5, -l), Vector3(-0.66 + k * 0.22, 2.5, l), 0.018, FERRO)

static func _vergalhao(o: Obra) -> void:
	## Espera de coluna: toco de concreto e ferro torto.
	o.caixa("cimento", Vector3(0.22, 0.8, 0.22), Vector3(0, 0.4, 0), CONCRETO, 0.0, 31)
	for k in 4:
		var p := Vector3(-0.07 + (k % 2) * 0.14, 0.8, -0.07 + (k / 2) * 0.14)
		o.vara("ferro", p, p + Vector3(0.05 * (k - 1.5), 0.62 + 0.07 * k, 0.04 * (1 - k % 3)), 0.022, Color(0.42, 0.20, 0.11))

static func _varal(o: Obra) -> void:
	for x: float in [-1.7, 1.7]:
		o.vara("madeira", Vector3(x, 0, 0), Vector3(x, 1.9, 0), 0.07, Color(0.42, 0.30, 0.2))
	o.vara("ferro", Vector3(-1.7, 1.82, 0), Vector3(1.7, 1.82, 0), 0.012, Color(0.8, 0.8, 0.8))
	var roupa := [Color(0.80, 0.80, 0.76), Color(0.64, 0.13, 0.12), Color(0.14, 0.27, 0.55), Color(0.86, 0.66, 0.20), Color(0.25, 0.48, 0.36)]
	var x := -1.45
	for k in 5:
		var l := 0.38 + 0.12 * (k % 3)
		var h := 0.55 + 0.25 * ((k * 2) % 3)
		for f: float in [1.0, -1.0]:
			o.face("tinta", Vector3(x if f > 0 else x + l, 1.82 - h, 0.02 * f), Vector3(l * f, 0, 0), Vector3(0, h, -0.02 * f), roupa[k])
		x += l + 0.13

static func _guarda_sol(o: Obra) -> void:
	## Lona de duas cores; a cor da peça tinge.
	o.vara("tinta", Vector3.ZERO, Vector3(0, 2.3, 0), 0.05, Color(0.9, 0.9, 0.9))
	for j in 8:
		var a := TAU * j / 8
		var b := TAU * (j + 1) / 8
		var p := Vector3(cos(a) * 1.35, 1.95, sin(a) * 1.35)
		var q := Vector3(cos(b) * 1.35, 1.95, sin(b) * 1.35)
		var c := Color(1, 1, 1) if j % 2 else Color(0.80, 0.80, 0.80)
		o.quad("tinta", p, Vector3(0, 2.4, 0), q, q, c)
		o.quad("tinta", q, Vector3(0, 2.4, 0), p, p, c.darkened(0.3))

static func _mesa(o: Obra) -> void:
	## Mesa de boteco com quatro banquinhos; a cor vem na peça.
	var c := Color(0.95, 0.95, 0.95)
	o.caixa("tinta", Vector3(0.8, 0.04, 0.8), Vector3(0, 0.74, 0), c)
	for k in 4:
		var d := Vector3(0.34 if k % 2 else -0.34, 0, 0.34 if k / 2 else -0.34)
		o.vara("tinta", d + Vector3(0, 0.74, 0), d * 1.1, 0.04, c)
		var g := Vector3(0, 0, 0.72).rotated(Vector3.UP, k * PI / 2)
		o.caixa("tinta", Vector3(0.36, 0.05, 0.36), g + Vector3(0, 0.45, 0), c.darkened(0.08))
		for q: Vector3 in [Vector3(0.13, 0, 0.13), Vector3(-0.13, 0, 0.13), Vector3(0.13, 0, -0.13), Vector3(-0.13, 0, -0.13)]:
			o.vara("tinta", g + q + Vector3(0, 0.45, 0), g + q * 1.25, 0.035, c.darkened(0.15))

# ---------- rua: +z aponta para o asfalto ----------

static func _poste(o: Obra) -> void:
	o.cilindro("cimento", 0.16, 0.11, 8.6, Vector3(0, -0.2, 0), CONCRETO, 9)
	o.caixa("madeira", Vector3(0.10, 0.12, 2.0), Vector3(0.10, 8.05, 0), Color(0.36, 0.27, 0.19))
	o.caixa("madeira", Vector3(0.10, 0.12, 1.3), Vector3(0.10, 7.25, 0), Color(0.36, 0.27, 0.19))
	for z: float in [-0.85, -0.3, 0.3, 0.85]:
		o.cilindro("tinta", 0.045, 0.035, 0.14, Vector3(0.10, 8.11, z), Color(0.55, 0.35, 0.22), 6)
	o.vara("ferro", Vector3(0, 5.9, 0.08), Vector3(0, 6.55, 1.5), 0.07, Color(0.55, 0.56, 0.56))
	o.vara("ferro", Vector3(0, 6.55, 1.5), Vector3(0, 6.62, 2.1), 0.07, Color(0.55, 0.56, 0.56))
	o.caixa("tinta", Vector3(0.26, 0.13, 0.62), Vector3(0, 6.64, 2.15), Color(0.62, 0.63, 0.62))
	o.caixa("bulbo", Vector3(0.20, 0.05, 0.46), Vector3(0, 6.56, 2.15), Color.WHITE, 0.0, 47)

static func _trafo(o: Obra) -> void:
	o.cilindro("tinta", 0.27, 0.27, 0.85, Vector3(0, 6.7, -0.42), Color(0.48, 0.50, 0.50), 12)
	o.cilindro("tinta", 0.30, 0.30, 0.06, Vector3(0, 7.55, -0.42), Color(0.40, 0.42, 0.42), 12)
	for x: float in [-0.12, 0.12]:
		o.cilindro("tinta", 0.04, 0.03, 0.2, Vector3(x, 7.6, -0.42), Color(0.55, 0.35, 0.22), 6)

static func _poste_ponte(o: Obra) -> void:
	o.cilindro("ferro", 0.13, 0.08, 9.0, Vector3.ZERO, Color(0.62, 0.64, 0.64), 8)
	o.vara("ferro", Vector3(0, 8.8, 0), Vector3(0, 9.3, 2.4), 0.10, Color(0.62, 0.64, 0.64))
	o.caixa("tinta", Vector3(0.3, 0.12, 0.8), Vector3(0, 9.28, 2.6), Color(0.62, 0.63, 0.62))
	o.caixa("bulbo", Vector3(0.24, 0.05, 0.6), Vector3(0, 9.2, 2.6), Color.WHITE, 0.0, 47)

static func _semaforo(o: Obra) -> void:
	## Poste na calçada, braço sobre a rua e a caixa preta. As luzes ficam por conta de vias.gd.
	var c := Color(0.42, 0.44, 0.44)
	o.cilindro("ferro", 0.09, 0.07, 5.3, Vector3.ZERO, c, 8)
	o.vara("ferro", Vector3(0, 5.1, 0), Vector3(0, 5.35, 2.6), 0.09, c)
	for q: Vector3 in [Vector3(0.12, 4.75, 2.5), Vector3(0.18, 2.75, 0)]:
		o.caixa("tinta", Vector3(0.24, 0.98, 0.34), q, Color(0.05, 0.05, 0.05))
		for k in 3:  # pala
			o.caixa("tinta", Vector3(0.16, 0.03, 0.26), q + Vector3(0.19, 0.42 - k * 0.3, 0), Color(0.05, 0.05, 0.05))

static func _lixeira(o: Obra) -> void:
	o.vara("ferro", Vector3.ZERO, Vector3(0, 1.0, 0), 0.07, FERRO)
	o.cilindro("tinta", 0.17, 0.23, 0.58, Vector3(0, 0.45, 0.2), Color(0.16, 0.42, 0.25), 12, false)
	o.cilindro("tinta", 0.25, 0.25, 0.05, Vector3(0, 1.0, 0.2), Color(0.12, 0.34, 0.2), 12)

static func _orelhao(o: Obra) -> void:
	var casca := Color(0.10, 0.34, 0.66)
	o.cilindro("ferro", 0.06, 0.06, 1.6, Vector3(0, 0, -0.12), FERRO, 8)
	o.caixa("tinta", Vector3(0.32, 0.5, 0.16), Vector3(0, 1.42, 0.0), Color(0.74, 0.74, 0.70))
	o.caixa("tinta", Vector3(0.08, 0.24, 0.06), Vector3(-0.1, 1.45, 0.11), Color(0.07, 0.07, 0.07))
	var perfil := [[0.95, 0.34, 0.0], [1.25, 0.44, 0.05], [1.65, 0.46, 0.08], [1.95, 0.36, 0.08], [2.12, 0.16, 0.05], [2.16, 0.0, 0.0]]
	for i in perfil.size() - 1:
		for j in 9:
			var a := -PI * 0.68 + j * PI * 1.36 / 9
			var b := -PI * 0.68 + (j + 1) * PI * 1.36 / 9
			var p := func(q: Array, x: float) -> Vector3: return Vector3(sin(x) * q[1], q[0], -cos(x) * q[1] + q[2])
			var k := [p.call(perfil[i], a), p.call(perfil[i + 1], a), p.call(perfil[i + 1], b), p.call(perfil[i], b)]
			o.quad("ferro", k[3], k[2], k[1], k[0], casca)
			o.quad("ferro", k[0], k[1], k[2], k[3], casca.lightened(0.25))

static func _ponto(o: Obra) -> void:
	## Ponto de ônibus: cobertura, banco e painel.
	var c := Color(0.30, 0.42, 0.50)
	for x: float in [-1.6, 1.6]:
		for z: float in [-0.6]:
			o.vara("ferro", Vector3(x, 0, z), Vector3(x, 2.4, z), 0.09, c)
	o.caixa("tinta", Vector3(3.8, 0.10, 1.7), Vector3(0, 2.45, -0.05), c)
	o.caixa("tinta", Vector3(3.9, 0.22, 0.05), Vector3(0, 2.45, 0.82), Color(0.86, 0.58, 0.16))
	o.caixa("madeira", Vector3(2.4, 0.07, 0.42), Vector3(-0.3, 0.48, -0.45), Color(0.44, 0.30, 0.2))
	for x: float in [-1.3, 0.7]:
		o.caixa("ferro", Vector3(0.06, 0.46, 0.36), Vector3(x, 0.23, -0.45), FERRO)
	o.caixa("vidro", Vector3(3.2, 1.3, 0.03), Vector3(0, 1.45, -0.62), Color(0.32, 0.42, 0.44))
	o.caixa("tinta", Vector3(0.9, 1.5, 0.08), Vector3(1.25, 1.35, -0.55), Color(0.85, 0.84, 0.80))
	o.placa("show", Vector3(1.25, 1.4, -0.50), Vector3.BACK, 0.8)

static func _saco(o: Obra) -> void:
	## Saco de lixo amarrado, meio murcho.
	var c := Color(0.07, 0.07, 0.08)
	var perfil := [[0.20, 0.0], [0.29, 0.08], [0.30, 0.20], [0.22, 0.36], [0.07, 0.46], [0.05, 0.50], [0.12, 0.58]]
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var torto := []
	for j in 9:
		torto.append(r.randf_range(0.82, 1.15))
	for i in perfil.size() - 1:
		for j in 9:
			var a := TAU * j / 9
			var b := TAU * (j + 1) / 9
			var p := func(q: Array, x: float, k: int) -> Vector3: return Vector3(cos(x), 0, sin(x)) * q[0] * torto[k % 9] + Vector3(0, q[1], 0)
			o.quad("ferro", p.call(perfil[i], b, j + 1), p.call(perfil[i + 1], b, j + 1), p.call(perfil[i + 1], a, j), p.call(perfil[i], a, j), c)

static func _caixa_luz(o: Obra) -> void:
	o.caixa("cimento", Vector3(0.75, 0.15, 0.42), Vector3(0, 0.07, -0.1), CONCRETO)
	o.caixa("tinta", Vector3(0.66, 1.05, 0.34), Vector3(0, 0.67, -0.1), Color(0.55, 0.58, 0.55))
	o.caixa("tinta", Vector3(0.72, 0.05, 0.42), Vector3(0, 1.21, -0.1), Color(0.48, 0.51, 0.48))
	o.caixa("ferro", Vector3(0.02, 0.9, 0.01), Vector3(0, 0.68, 0.075), FERRO)
	o.placa("p_67c", Vector3(0.0, 0.75, 0.085), Vector3.BACK, 0.5)

static func _placa_rua(o: Obra) -> void:
	o.vara("ferro", Vector3.ZERO, Vector3(0, 2.9, 0), 0.06, Color(0.5, 0.52, 0.52))

static func _bueiro(o: Obra) -> void:
	o.cilindro("ferro", 0.42, 0.42, 0.02, Vector3.ZERO, Color(0.22, 0.21, 0.21), 16)
	for k in 5:
		o.caixa("ferro", Vector3(0.62 - absf(k - 2) * 0.13, 0.01, 0.05), Vector3(0, 0.024, -0.24 + k * 0.12), Color(0.12, 0.12, 0.12), 0.0, 16)

static func _botijao(o: Obra) -> void:
	var c := Color(0.35, 0.46, 0.60)
	o.cilindro("tinta", 0.17, 0.17, 0.42, Vector3(0, 0.03, 0), c, 10, false)
	o.cilindro("tinta", 0.17, 0.08, 0.10, Vector3(0, 0.45, 0), c, 10)

# ---------- plantas ----------

static func _folha(o: Obra, de: Vector3, lado: float, comp: float, larg: float, sobe: float, cai: float, cor: Color, n := 4) -> void:
	## Folha comprida em arco, com as duas faces.
	var d := Vector3(cos(lado), 0, sin(lado))
	var w := Vector3(-d.z, 0, d.x)
	var ant := de
	var la := larg * 0.35
	for i in range(1, n + 1):
		var k := float(i) / n
		var p := de + d * comp * k + Vector3(0, sobe * sin(k * PI * 0.6) - cai * k * k, 0)
		var l := larg * (0.5 + 0.5 * sin(minf(k * 1.5, 1.0) * PI)) * (1.0 - 0.85 * smoothstep(0.55, 1.0, k))
		var c := cor.darkened(0.25 * (1.0 - k))
		o.quad("tinta", ant - w * la, p - w * l, p + w * l, ant + w * la, c)
		o.quad("tinta", ant + w * la, p + w * l, p - w * l, ant - w * la, c.darkened(0.2))
		ant = p
		la = l

static func _bananeira(o: Obra) -> void:
	## Um metro de altura; a peça estica.
	o.cilindro("tinta", 0.055, 0.032, 0.5, Vector3.ZERO, Color(0.42, 0.44, 0.22), 7, false)
	for k in 9:
		_folha(o, Vector3(0, 0.46 + 0.012 * k, 0), k * 2.4, 0.42 + 0.02 * (k % 4), 0.075, 0.42 - 0.03 * k, 0.34 + 0.02 * k, Color(0.24 + 0.02 * (k % 3), 0.42 + 0.03 * (k % 2), 0.14), 5)
	_folha(o, Vector3(0.12, 0.02, 0.08), 0.6, 0.2, 0.05, 0.35, 0.05, Color(0.32, 0.50, 0.18), 3)
	_folha(o, Vector3(0.12, 0.02, 0.08), 3.1, 0.2, 0.05, 0.32, 0.05, Color(0.30, 0.48, 0.18), 3)

static func _moita(o: Obra) -> void:
	for k in 16:
		_folha(o, Vector3(cos(k * 1.7) * 0.12, 0, sin(k * 1.7) * 0.12), k * 2.4, 0.42 + 0.05 * (k % 4), 0.055, 0.62 - 0.02 * k, 0.12, Color(0.22 + 0.03 * (k % 4), 0.34 + 0.03 * (k % 3), 0.12), 3)

static func _longe_arvore(o: Obra) -> void:
	## Copa de longe: uma bola torta de poucas faces, com a luz de uma bola.
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var a := 5
	var l := 8
	var p := []
	for i in a + 1:
		for j in l:
			var d := Vector3(sin(PI * i / a) * cos(TAU * j / l), cos(PI * i / a), sin(PI * i / a) * sin(TAU * j / l))
			p.append(d * Vector3(0.36, 0.40, 0.36) * r.randf_range(0.82, 1.16) + Vector3(0, 0.62, 0))
	for i in a:
		for j in l:
			o.quad("longe", p[(i + 1) * l + (j + 1) % l], p[i * l + (j + 1) % l], p[i * l + j], p[(i + 1) * l + j], Color(1, 1, 1).darkened(0.32 * i / a))
	var g: Obra.Grupo = o._grupo("longe")
	for k in g.v.size():
		g.n[k] = ((g.v[k] - Vector3(0, 0.5, 0)) * Vector3(1, 1.2, 1)).normalized()
	o.vara("longe", Vector3(0, -0.02, 0), Vector3(0, 0.35, 0), 0.04, Color(0.7, 0.5, 0.4))

static func _longe_palmeira(o: Obra) -> void:
	o.vara("longe", Vector3.ZERO, Vector3(0, 0.80, 0), 0.028, Color(0.44, 0.35, 0.26))
	for k in 11:
		_folha_longe(o, k * 2.4, 0.30, 0.20 - 0.035 * (k % 4), Color(0.27, 0.33, 0.14).darkened(0.05 * (k % 4)))

static func _folha_longe(o: Obra, a: float, comp: float, sobe: float, c: Color) -> void:
	var d := Vector3(cos(a), 0, sin(a))
	var w := Vector3(-d.z, 0, d.x) * 0.035
	var m := Vector3(0, 0.80 + sobe * 0.7, 0) + d * comp * 0.5
	var f := Vector3(0, 0.80 + sobe - 0.17, 0) + d * comp
	for s: float in [1.0, -1.0]:
		o.quad("longe", Vector3(0, 0.80, 0) - w * s, m - w * s * 1.6, m + w * s * 1.6, Vector3(0, 0.80, 0) + w * s, c)
		o.quad("longe", m - w * s * 1.6, f - w * s * 0.4, f + w * s * 0.4, m + w * s * 1.6, c)
