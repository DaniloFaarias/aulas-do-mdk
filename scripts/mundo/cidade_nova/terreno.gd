class_name Terreno
extends RefCounted
## O chão da região: uma malha de 5 em 5 metros por ladrilho, com o mesmo desenho para pisar; o mar, a
## represa, o rio e o canal; o mato; e o pano de fundo que segura o horizonte além dos ladrilhos.

const PASSO := 5.0
const TROCA := 230.0        ## daqui para lá, a árvore é a de poucas faces
const VERDES := [Color(0.36, 0.50, 0.20), Color(0.28, 0.43, 0.16), Color(0.44, 0.52, 0.20), Color(0.24, 0.38, 0.17), Color(0.40, 0.46, 0.16)]

var cid: CidadeNova
var reg: Regiao
var _campus: Rect2
var _mascara: Image         ## chao.png: diz onde nasce capim

func _init(cidade: CidadeNova) -> void:
	cid = cidade
	reg = cidade.regiao
	_campus = cidade.colegio.terreno

func planejar() -> void:
	var chao: Texture2D = load("res://assets/predios/chao.png")
	_mascara = chao.get_image()
	if _mascara.is_compressed():
		_mascara.decompress()
	_mascara.clear_mipmaps()
	Obra.mats.terreno = _material(chao, 0.0)
	Obra.mats.terreno_fundo = _material(chao, 520.0)
	for n in [["fundo", 520.0]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fundo.gdshader")
		m.set_shader_parameter("some", n[1])
		Obra.mats[n[0]] = m
	var f := FastNoiseLite.new()
	f.seed = 11
	f.frequency = 0.03
	f.fractal_octaves = 3
	var onda := f.get_seamless_image(256, 256)
	onda.convert(Image.FORMAT_RGBA8)
	onda.bump_map_to_normal_map(6.0)
	onda.generate_mipmaps()
	var alt := Image.create_from_data(reg._col, reg._lin, false, Image.FORMAT_RF, reg._alt.to_byte_array())
	for l in [["mar", true, Color(0.27, 0.58, 0.58), Color(0.05, 0.25, 0.35), 0.0], ["doce", false, Color(0.20, 0.34, 0.30), Color(0.14, 0.27, 0.25), 0.0], ["corrente", false, Color(0.24, 0.27, 0.19), Color(0.20, 0.23, 0.17), 0.7]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/agua.gdshader")
		m.set_shader_parameter("onda", ImageTexture.create_from_image(onda))
		m.set_shader_parameter("ruido", Obra.ruido)
		m.set_shader_parameter("tem_fundo", l[1])
		if l[1]:
			m.set_shader_parameter("altura", ImageTexture.create_from_image(alt))
		m.set_shader_parameter("origem", reg.origem)
		m.set_shader_parameter("tamanho", reg.tamanho)
		m.set_shader_parameter("rasa", l[2])
		m.set_shader_parameter("funda", l[3])
		m.set_shader_parameter("corre", l[4])
		Obra.mats[l[0]] = m
	for k in 4:  # os moldes ficam prontos antes de precisar
		Pecas3D.malha("carga_arvore_%d" % k)
	for n in ["carga_palmeira_1", "carga_palmeira_2", "longe_arvore", "longe_palmeira", "bananeira", "moita"]:
		Pecas3D.malha(n)
	Verde.tufo()

func _material(chao: Texture2D, some: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terreno.gdshader")
	for n in ["capim", "seco", "areia", "pedra"]:
		m.set_shader_parameter(n, load("res://assets/predios/%s.jpg" % n))
	m.set_shader_parameter("terra", load("res://assets/texturas/terra.jpg"))
	m.set_shader_parameter("cimento", load("res://assets/texturas/cimento.jpg"))
	m.set_shader_parameter("relevo", load("res://assets/predios/capim_n.jpg"))
	m.set_shader_parameter("ruido", Obra.ruido)
	m.set_shader_parameter("chao", chao)
	m.set_shader_parameter("origem", reg.origem)
	m.set_shader_parameter("tamanho", reg.tamanho)
	m.set_shader_parameter("mar", reg.mar)
	m.set_shader_parameter("some", some)
	return m

func tem_terra(area: Rect2) -> bool:
	for i in 7:
		for j in 7:
			if reg.altura(area.position.x + area.size.x * i / 6.0, area.position.y + area.size.y * j / 6.0) > reg.mar - 3.0:
				return true
	return false

func cobre(x: float, z: float) -> Color:
	## O que cobre o chão ali: vermelho = terra, verde = cimento, azul = areia.
	var e := _mascara.get_width() / reg.tamanho.x
	return _mascara.get_pixel(clampi(int((x + reg.origem.x) * e), 0, _mascara.get_width() - 1), clampi(int((z + reg.origem.y) * e), 0, _mascara.get_height() - 1))

# ---------- água ----------

func agua() -> void:
	var n := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2(20000, 20000)
	n.mesh = m
	n.material_override = Obra.mats.mar
	n.position = Vector3(800, reg.mar, 0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cid.add_child(n)
	var o := Obra.new()
	o.sombra = false
	for p in reg.agua:  # represa
		var c := Vector2.ZERO
		for q in p:
			c += q / p.size()
		var y := reg.altura(c.x, c.y)
		for k in p.size():
			var a: Vector2 = c + (p[k] - c) * 1.12
			var b: Vector2 = c + (p[(k + 1) % p.size()] - c) * 1.12
			o.quad("doce", Vector3(c.x, y + 1.0, c.y), Vector3(a.x, y + 1.0, a.y), Vector3(b.x, y + 1.0, b.y), Vector3(b.x, y + 1.0, b.y))
	_rio(o)
	var depois := []
	o.entrega(cid, depois)
	for f: Callable in depois:
		f.call()

func _rio(o: Obra) -> void:
	var c := reg.rio
	var total := c.get_baked_length()
	var ant := []
	var nivel := INF
	var n := int(total / 6.0)
	for k in n + 1:
		var d := total * k / n
		var p := c.sample_baked(d)
		var v := (c.sample_baked(minf(d + 1, total)) - c.sample_baked(maxf(d - 1, 0))) * Vector3(1, 0, 1)
		var w := v.normalized().cross(Vector3.UP) * 7.5
		nivel = maxf(reg.mar, minf(nivel, reg.altura(p.x, p.z) + 1.1))  # água não sobe
		var x := [Vector3(p.x, nivel, p.z) - w, Vector3(p.x, nivel, p.z) + w, d]
		if not ant.is_empty():
			o.quad("corrente", ant[0], x[0], x[1], ant[1], Color.WHITE, [Vector2(0, ant[2]), Vector2(0, d), Vector2(15, d), Vector2(15, ant[2])])
		ant = x

# ---------- ladrilho ----------

func montar(sempre: Obra, pai: Node3D, area: Rect2) -> void:
	var n := int(area.size.x / PASSO) + 1
	var g := sempre._grupo("terreno")
	var alt := PackedFloat32Array()
	var base := g.v.size()
	for j in n:
		for i in n:
			var x := area.position.x + i * PASSO
			var z := area.position.y + j * PASSO
			var y := reg.altura(x, z)
			if _campus.grow(-0.5).has_point(Vector2(x, z)):
				y -= 3.0  # ali o chão é do colégio
			g.v.append(Vector3(x, y, z))
			alt.append(y)
			g.n.append(Vector3(reg.altura(x - 2, z) - reg.altura(x + 2, z), 4.0, reg.altura(x, z - 2) - reg.altura(x, z + 2)).normalized())
			g.u.append(Vector2(x, z))
			g.c.append(Color.WHITE)
	for j in n - 1:
		for i in n - 1:
			var a := base + j * n + i
			g.i.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var corpo := StaticBody3D.new()
	corpo.set_meta("terreno", true)  # o passo olha isto para saber se pisa em grama, terra ou areia
	var forma := CollisionShape3D.new()
	if cid.planta.ladrilhos.get("%d,%d" % [floori(area.position.x / CidadeNova.LADO), floori(area.position.y / CidadeNova.LADO)], {}).has("piso"):
		# debaixo de rua, o mapa de altura pesaria em todo carro, mesmo sem encostar; em triângulos, não
		var f := ConcavePolygonShape3D.new()
		var t := PackedVector3Array()
		for k in range(0, (n - 1) * (n - 1) * 6):
			t.append(g.v[g.i[g.i.size() - (n - 1) * (n - 1) * 6 + k]])
		f.backface_collision = true
		f.set_faces(t)
		forma.shape = f
	else:
		var h := HeightMapShape3D.new()
		h.map_width = n
		h.map_depth = n
		h.map_data = alt
		forma.shape = h
		forma.scale = Vector3(PASSO, 1, PASSO)
		forma.position = Vector3(area.get_center().x, 0, area.get_center().y)
	corpo.add_child(forma)
	pai.add_child(corpo)

func plantas(perto: Obra, longe: Obra, k: Vector2i) -> void:
	## Árvore, palmeira, mato e móvel de calçada: o lugar de cada um vem da planta.
	var q: Dictionary = cid.planta.ladrilhos.get("%d,%d" % [k.x, k.y], {})
	if not q.has("coisas"):
		return
	var d: PackedFloat32Array = cid.dados.slice(q.coisas[0], q.coisas[0] + q.coisas[1] * 6)
	var tipos: Array = cid.planta.tipos
	for i in range(0, d.size(), 6):
		var tipo: String = tipos[int(d[i])]
		var p := Vector3(d[i + 1], d[i + 2], d[i + 3])
		var e := d[i + 5]
		var x := Transform3D(Basis(Vector3.UP, d[i + 4]).scaled(Vector3.ONE * e), p)
		var qual := int(absf(p.x) * 7.0 + absf(p.z) * 3.0)
		if tipo in ["arvore", "palmeira", "coqueiro", "bananeira", "moita"] and cid.sem_mato(p.x, p.z):
			continue  # a pista de pouso e o heliponto ficam limpos
		match tipo:
			"arvore", "arvore_rua":
				var cor: Color = VERDES[qual % VERDES.size()]
				perto.solta("carga_arvore_%d" % (qual % 4), x, cor.srgb_to_linear() * 1.7)
				longe.solta("longe_arvore", x, cor.darkened(0.42))
				if tipo == "arvore_rua":
					perto.em(p)
					perto.caixa("tinta", Vector3(1.1, 0.03, 1.1), Vector3(0, 0.01, 0), Color(0.34, 0.25, 0.17), d[i + 4], 16)
				perto.em(p)
				perto.colide(Vector3(0.4, 3, 0.4), Vector3(0, 1.5, 0))
			"palmeira", "palmeira_rua", "coqueiro":
				perto.solta("carga_palmeira_%d" % (1 if tipo == "palmeira_rua" else 1 + qual % 2), x)
				longe.solta("longe_palmeira", x)
				perto.em(p)
				perto.colide(Vector3(0.42, 3, 0.42), Vector3(0, 1.5, 0))
			"bananeira", "moita":
				var t := 0.85 + 0.05 * (qual % 7)
				perto.solta(tipo, x, Color(t, t, t))
			"banco", "cacamba", "blocos":
				if cid.portas.any(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < 3.0):
					continue  # ninguém entra numa loja pulando banco
				if tipo == "cacamba" and qual % 2:
					tipo = "cacamba_aberta"
				perto.solta("carga_" + tipo, x)
				perto.em(p, d[i + 4])
				perto.colide({"banco": Vector3(1.8, 0.6, 0.8), "blocos": Vector3(0.9, 0.4, 0.8)}.get(tipo, Vector3(1.6, 1.3, 1.1)), Vector3(0, 0.4, 0))
			_:
				perto.solta(tipo, x)
				perto.em(p, d[i + 4])
				if tipo == "ponto":
					perto.colide(Vector3(3.4, 2.4, 0.12), Vector3(0, 1.2, -0.62))
				elif tipo != "saco":
					perto.colide(Vector3(0.45, 1.3, 0.4), Vector3(0, 0.65, 0), 0.0, 0.0, 16)
	perto.em(Vector3.ZERO)

func capim(pai: Node3D, area: Rect2, depois: Array) -> void:
	## Tufos de capim em volta de quem anda, só onde o chão é mato. Em canteiros de 30 m.
	if Ajustes.leve:  # no navegador o capim pesa mais do que enfeita
		return
	var r := RandomNumberGenerator.new()
	r.seed = int(area.position.x) * 31 + int(area.position.y)
	var e := _mascara.get_width() / reg.tamanho.x
	for cx in 4:
		for cz in 4:
			var b := PackedFloat32Array()
			for k in 210:
				var x := area.position.x + (cx + r.randf()) * 30.0
				var z := area.position.y + (cz + r.randf()) * 30.0
				var u := int((x + reg.origem.x) * e)
				var v := int((z + reg.origem.y) * e)
				if u < 0 or v < 0 or u >= _mascara.get_width() or v >= _mascara.get_height():
					continue
				var c := _mascara.get_pixel(u, v)
				if maxf(c.r * 1.7, maxf(c.g, c.b)) > 0.3 + r.randf() * 0.4 or _campus.has_point(Vector2(x, z)):
					continue
				var y := reg.altura(x, z)
				if y < reg.mar + 0.6 or cid.ocupado(x, z):
					continue
				var a := r.randf() * TAU
				var t := r.randf_range(1.2, 2.6)
				var h := t * r.randf_range(0.8, 1.7)
				b.append_array([cos(a) * t, 0, sin(a) * t, x, 0, h, 0, y - 0.02, -sin(a) * t, 0, cos(a) * t, z])
			if b.size() > 60:
				depois.append(_por_capim.bind(pai, b))

func _por_capim(pai: Node3D, b: PackedFloat32Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Verde.tufo()
	mm.instance_count = b.size() / 12
	mm.buffer = b
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 62.0
	n.add_to_group("gramado")
	pai.add_child(n)

# ---------- o que nunca se solta ----------

func fundo() -> void:
	## O horizonte: terreno de 40 em 40 metros, a cidade em caixas e a mata em bolas. O shader apaga o que
	## está perto, onde os ladrilhos já mostram a coisa de verdade.
	var o := Obra.new()
	o.sombra = false
	var g := o._grupo("terreno_fundo")
	var lim := reg.limites()
	var p := 40.0
	var ni := int(lim.size.x / p) + 1
	var nj := int(lim.size.y / p) + 1
	for j in nj:
		for i in ni:
			var x := lim.position.x + i * p
			var z := lim.position.y + j * p
			g.v.append(Vector3(x, reg.altura(x, z) - 0.6, z))
			g.n.append(Vector3(reg.altura(x - 8, z) - reg.altura(x + 8, z), 16.0, reg.altura(x, z - 8) - reg.altura(x, z + 8)).normalized())
			g.u.append(Vector2(x, z))
			g.c.append(Color.WHITE)
	for j in nj - 1:
		for i in ni - 1:
			var a := j * ni + i
			g.i.append_array([a, a + 1, a + ni, a + 1, a + ni + 1, a + ni])
	for l in reg.lotes:
		var h: float = {"Centro": 14.0, "Conjunto": 12.0, "Nova": 26.0, "Porto": 8.0, "Interior": 4.6}.get(l.bairro, 6.2) * (0.75 + 0.5 * fposmod(l.n * 0.618, 1.0))
		var cor: Color = Casas.PREDIO[l.n % 10] if l.bairro in ["Centro", "Porto"] else (Casas.LIMPO[l.n % 6] if l.bairro == "Nova" else (Casas.TIJOLO_LONGE if l.n % 3 == 0 else Casas.REBOCO[l.n % 12]))
		o.em(l.em, l.giro)
		o.caixa("fundo", Vector3(l.frente, h + 3.0, l.fundo), Vector3(0, h / 2 - 1.5, 0), cor, 0.0, 31)
	for d in Vias.TORRES:
		cid.vias.torre(o, d, "fundo")
	o.em(Vector3.ZERO)
	var ant := Vector3.INF
	for d in range(0, int(cid.ruas.trechos[2].comp), 20):  # o tabuleiro da ponte
		var q := cid.ruas.ponto([2, 1], d)
		if ant != Vector3.INF:
			o.t = Transform3D(Basis.looking_at((q - ant).normalized()), (q + ant) / 2)
			o.caixa("fundo", Vector3(13, 2.2, 20.5), Vector3(0, -0.6, 0), Color(0.60, 0.57, 0.53))
		ant = q
	o.em(Vector3.ZERO)
	var bolas := PackedFloat32Array()
	for k in cid.planta.ladrilhos:
		var q: Dictionary = cid.planta.ladrilhos[k]
		if not q.has("coisas"):
			continue
		var d: PackedFloat32Array = cid.dados.slice(q.coisas[0], q.coisas[0] + q.coisas[1] * 6)
		for i in range(0, d.size(), 18):  # uma em cada três, um pouco maior
			if d[i] == 0.0:
				var e := d[i + 5] * 1.45
				var c: Color = VERDES[i % VERDES.size()].darkened(0.42)
				bolas.append_array([e, 0, 0, d[i + 1], 0, e, 0, d[i + 2], 0, 0, e, d[i + 3], c.r, c.g, c.b, 1.0])
	var depois := []
	o.entrega(cid, depois)
	for f: Callable in depois:
		f.call()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Pecas3D.malha("longe_arvore")
	mm.instance_count = bolas.size() / 16
	mm.buffer = bolas
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Obra.mats.fundo
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cid.add_child(n)
