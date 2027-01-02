class_name CarroMalha
extends RefCounted
## Desenha os veículos com os modelos de assets/carros (feitos por assets/carros/fonte/gera.py).
## Malha, textura e material são divididos por todos os carros iguais: cada um custa a lataria, as luzes e as rodas.

const PINTURA := preload("res://assets/carros/rodas.png")

static var _malhas := {}        ## modelo -> {casco, luz, roda}
static var _prontos := {}       ## materiais, pelo nome; a tinta, por modelo e cor
static var _giroflex: Array[StandardMaterial3D] = []
static var _servico := {}       ## giro_l (laranja) e giro_b (branco): luzes da ambulância, do lixo e do gás
const SERVICO := {"giro_l": [Color(1.0, 0.55, 0.05), 0.25], "giro_b": [Color(1.0, 1.0, 0.95), 0.5]}  ## cor e quando acende na volta
static var _bonecos: Array[ArrayMesh] = []

static func piscar(t: float) -> void:
	## Giroflex das viaturas: vermelho e azul se alternam.
	for i in _giroflex.size():
		var aceso := fposmod(t * 2.5 + i * 0.5, 1.0) < 0.5
		_giroflex[i].albedo_color = [Color(1.0, 0.10, 0.10), Color(0.15, 0.35, 1.0)][i] * (1.0 if aceso else 0.25)
	for nome in _servico:
		var aceso := fposmod(t * 2.5 + SERVICO[nome][1], 1.0) < 0.5
		_servico[nome].albedo_color = SERVICO[nome][0] * (1.0 if aceso else 0.2)

static func montar(pai: Node3D, d: Dictionary, cor: Color) -> Array[Node3D]:
	## Devolve as rodas: [frente esq, frente dir, trás esq, trás dir] ou, na moto, [frente, trás].
	var malhas := _modelo(d.modelo)
	var casco := MeshInstance3D.new()
	casco.name = "lataria"
	casco.mesh = malhas.casco
	for i in casco.mesh.get_surface_count():
		casco.set_surface_override_material(i, _material(malhas.nomes[i], d.modelo, cor))
	pai.add_child(casco)
	if malhas.has("luz"):
		var luz := MeshInstance3D.new()
		luz.name = "luz"
		luz.mesh = malhas.luz
		luz.visible = false
		luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(luz)
	var rodas: Array[Node3D] = []
	for k in 2:
		for lado in ([0.0] if d.has("moto") else [-1.0, 1.0]):
			var r := MeshInstance3D.new()
			r.mesh = malhas.roda
			r.material_override = _material("rodas", d.modelo, cor)
			r.position = Vector3(lado * (0.0 if d.has("moto") else d.pista[k]), d.roda, [-d.eixo, d.eixo][k])
			r.visibility_range_end = 150.0
			pai.add_child(r)
			rodas.append(r)
	return rodas

static func _modelo(nome: String) -> Dictionary:
	if not _malhas.has(nome):
		var cena: Node = (load("res://assets/carros/%s.glb" % nome) as PackedScene).instantiate()
		var r := {"nomes": []}
		for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D"):
			r[String(m.name)] = m.mesh
		for i in (r.casco as Mesh).get_surface_count():
			r.nomes.append((r.casco as Mesh).surface_get_material(i).resource_name)
		cena.free()
		_malhas[nome] = r
	return _malhas[nome]

static func _material(nome: String, modelo: String, cor: Color) -> Material:
	if SERVICO.has(nome):
		if not _servico.has(nome):
			_servico[nome] = _mat(SERVICO[nome][0])
			_servico[nome].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			piscar(0.0)
		return _servico[nome]
	if nome.begins_with("giro"):
		if _giroflex.is_empty():
			_giroflex = [_mat(Color.RED), _mat(Color.BLUE)]
			for g in _giroflex:
				g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			piscar(0.0)
		return _giroflex[0 if nome == "giro_v" else 1]
	var chave := nome
	if nome in ["tinta", "vidro"]:
		chave += modelo + (cor.to_html() if nome == "tinta" else "")
	if not _prontos.has(chave):
		var m := _mat(cor if nome == "tinta" else Color.WHITE, 0.85)
		match nome:
			"vidro":
				_prontos[chave] = _vidro(modelo)
				return _prontos[chave]
			"tinta":  # a textura cinza multiplica a cor e o desenho (grade, frisos, faróis) vai por cima, sem se pintar
				m.roughness = 0.34
				m.metallic_specular = 0.6
				if modelo == "jocar":  # preto fosco
					m.roughness = 0.92
					m.metallic_specular = 0.25
				m.albedo_texture = load("res://assets/carros/%s_tinta.png" % modelo)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR  # as janelas são furos
				m.alpha_scissor_threshold = 0.5
				m.detail_enabled = true
				m.detail_albedo = load("res://assets/carros/%s_desenho.png" % modelo)
				m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			"interior":
				m.vertex_color_use_as_albedo = true
			"rodas":
				m.albedo_texture = PINTURA
				m.roughness = 0.6
		_prontos[chave] = m
	return _prontos[chave]

static func _mat(cor: Color, rug := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rug
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _vidro(modelo: String) -> ShaderMaterial:
	## O vidro é a própria lataria de novo, visível só onde a tinta tem furo.
	var m := ShaderMaterial.new()
	if not _prontos.has("_vidro"):
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform sampler2D tinta : filter_linear_mipmap;
void fragment() {
	float furo = 1.0 - texture(tinta, UV).a;
	if (furo < 0.4) discard;
	ALBEDO = vec3(0.045, 0.075, 0.085);
	float raso = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALPHA = mix(0.40, 0.85, raso);
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
}"""
		_prontos["_vidro"] = s
	m.shader = _prontos["_vidro"]
	m.set_shader_parameter("tinta", load("res://assets/carros/%s_tinta.png" % modelo))
	return m

static func luz(farol: float, lanterna: float, re: float) -> ShaderMaterial:
	## Um material para cada jeito de as lâmpadas estarem acesas, dividido por todos os carros.
	var chave := "luz%.1f%.1f%.1f" % [farol, lanterna, re]
	if not _prontos.has(chave):
		if not _prontos.has("_luz"):
			var s := Shader.new()
			s.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 forca;
void fragment() {
	vec3 q = COLOR.rgb * forca;
	ALBEDO = COLOR.r > 0.5 ? vec3(1.0, 0.95, 0.78) : (COLOR.g > 0.5 ? vec3(1.0, 0.05, 0.03) : vec3(1.0));
	ALPHA = q.r + q.g + q.b;
}"""
			_prontos["_luz"] = s
		var m := ShaderMaterial.new()
		m.shader = _prontos["_luz"]
		m.set_shader_parameter("forca", Vector3(farol, lanterna, re))
		_prontos[chave] = m
	return _prontos[chave]

# ---------- gente de mentira ----------

static func boneco(inspetor: bool) -> MeshInstance3D:
	## Quem dirige no trânsito: cabeça e tronco simples, que só se veem pelo vidro.
	if _bonecos.is_empty():
		for k in [[Color("#c98d63"), Color("#2a1c14"), Color("#3f6c8f")], [Color("#8a5a3a"), Color("#15110f"), Color("#b5532f")], [Color("#e0ab86"), Color("#7a4a22"), Color("#5a7a45")], [Color("#d9a27c"), Color("#1c1c22"), Color("#1c1f26")]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_bola(st, Vector3(0, 1.0, 0.02), Vector3(0.21, 0.24, 0.21), k[0])
			_bola(st, Vector3(0, 1.08, 0.07), Vector3(0.24, 0.23, 0.23), k[1])
			_bola(st, Vector3(0, 0.58, 0.04), Vector3(0.22, 0.32, 0.16), k[2])
			for x in [-0.22, 0.22]:
				_bola(st, Vector3(x, 0.64, -0.14), Vector3(0.07, 0.07, 0.24), k[2])
			_bonecos.append(st.commit())
	var m := MeshInstance3D.new()
	m.mesh = _bonecos[3 if inspetor else randi() % 3]
	m.material_override = _material("interior", "", Color.WHITE)
	m.visibility_range_end = 70.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func _bola(st: SurfaceTool, p: Vector3, r: Vector3, cor: Color) -> void:
	var q := func(i: int, j: int) -> Vector3:
		var a := PI * i / 5.0
		var b := TAU * j / 8.0
		return Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
	for i in 5:
		for j in 8:
			for v in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var n: Vector3 = q.call(i + v[0], j + v[1])
				st.set_color(cor.srgb_to_linear())
				st.set_normal(n)
				st.add_vertex(p + n * r)

# ---------- lataria amassada ----------

static func amassar(pai: Node3D, onde: Vector3, para: Vector3, fundo: float) -> void:
	## Empurra para dentro as pontas da malha perto da batida. O carro passa a ter malha só dele.
	for nome in ["lataria", "luz"]:
		var m := pai.get_node_or_null(nome) as MeshInstance3D
		if not m:
			continue
		var nova := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for k in v.size():
				var perto := 1.0 - v[k].distance_to(onde) / 1.1
				if perto > 0.0:
					var torto := 0.75 + 0.5 * absf(sin(v[k].x * 9.0 + v[k].y * 13.0 + v[k].z * 7.0))
					v[k] += para * fundo * perto * torto
			a[Mesh.ARRAY_VERTEX] = v
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mats := range(m.mesh.get_surface_count()).map(func(i): return m.get_surface_override_material(i))
		m.mesh = nova
		for i in mats.size():
			m.set_surface_override_material(i, mats[i])

static func desamassar(pai: Node3D, modelo: String) -> void:
	## Volta para a malha de fábrica, com os materiais que o carro tem.
	var malhas := _modelo(modelo)
	for q in [["lataria", "casco"], ["luz", "luz"]]:
		var m := pai.get_node_or_null(q[0]) as MeshInstance3D
		if not m or not malhas.has(q[1]) or m.mesh == malhas[q[1]]:
			continue
		var mats := range(m.mesh.get_surface_count()).map(func(i): return m.get_surface_override_material(i))
		m.mesh = malhas[q[1]]
		for i in mats.size():
			m.set_surface_override_material(i, mats[i])

static func pintar(pai: Node3D, modelo: String, cor: Color) -> void:
	## Só a tinta muda; grade, friso e farol vêm no desenho por cima.
	var m := pai.get_node_or_null("lataria") as MeshInstance3D
	var nomes: Array = _modelo(modelo).nomes
	for i in nomes.size():
		if m and nomes[i] == "tinta":
			m.set_surface_override_material(i, _material("tinta", modelo, cor))
