class_name Enfeite
extends RefCounted
## O que se vê dos poderes: ondas, brilho no corpo, bloco de gelo, teia, letras e peças pequenas. Tudo por código.

static var _mats := {}

static func cor(c: Color, brilha := true) -> StandardMaterial3D:
	## Material liso; com cor transparente, vira vidro. Um só para cada cor.
	var chave := c.to_html() + str(brilha)
	if not _mats.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		if brilha:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[chave] = m
	return _mats[chave]

static func cobrir(raiz: Node, m: Material) -> void:
	## Põe uma camada de cor por cima do boneco, sem mexer no modelo.
	for n: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if not n.has_meta("enfeite"):
			n.material_overlay = m

static func descobrir(raiz: Node, m: Material) -> void:
	for n: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if n.material_overlay == m:
			n.material_overlay = null

static func vulto(raiz: Node, sim: bool) -> void:
	## Invisível: o boneco vira só um contorno.
	for n: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if not n.has_meta("enfeite"):
			n.material_override = cor(Color(0.65, 0.9, 1.0, 0.13)) if sim else null
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if sim else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func peca(pai: Node, malha: Mesh, m: Material, p := Vector3.ZERO, giro := Vector3.ZERO, escala := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malha
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = p
	n.rotation = giro
	n.scale = escala
	n.set_meta("enfeite", true)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if pai is Jogo else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	pai.add_child(n)
	return n

static func caixa(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b

static func bola(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s

static func roda(dentro: float, fora: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = dentro
	t.outer_radius = fora
	t.rings = 24
	t.ring_segments = 6
	return t

static func onda(mundo: Node, p: Vector3, raio: float, c: Color, dura := 0.55) -> void:
	## Anel que abre no chão até o alcance do poder.
	var malha := CylinderMesh.new()
	malha.top_radius = 1.0
	malha.bottom_radius = 1.0
	malha.height = 1.7
	malha.cap_top = false
	malha.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/marcador.gdshader")
	m.set_shader_parameter("cor", c)
	var n := peca(mundo, malha, m, p + Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(0.3, 0.6, 0.3))
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(raio, 0.6, raio), dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(n, "scale", Vector3(raio, 0.01, raio), 0.25)
	t.tween_callback(n.queue_free)

static func letra(alvo: Node3D, texto: String, c: Color, dura := 1.2, alto := 2.15) -> void:
	## Coração, cifrão ou "+" que sobe da cabeça.
	var l := Label3D.new()
	l.text = texto
	l.font_size = 72
	l.pixel_size = 0.006
	l.modulate = c
	l.outline_modulate = Color(0.02, 0.03, 0.04)
	l.outline_size = 16
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = alto
	l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	alvo.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", alto + 0.6, dura)
	t.tween_callback(l.queue_free)

static func gelo(raiz: Node3D, alto := 2.0, largo := 0.95) -> Node3D:
	cobrir(raiz, cor(Color(0.62, 0.86, 1.0, 0.45)))
	return peca(raiz, caixa(Vector3(largo, alto, largo)), cor(Color(0.72, 0.92, 1.0, 0.28)), Vector3(0, alto / 2, 0), Vector3(0, 0.4, 0))

static func degelo(raiz: Node3D, bloco: Node) -> void:
	descobrir(raiz, cor(Color(0.62, 0.86, 1.0, 0.45)))
	if is_instance_valid(bloco):
		bloco.queue_free()

static func teia(raiz: Node3D) -> Node3D:
	## Fios em volta do corpo e presos no chão.
	var n := Node3D.new()
	var m := cor(Color(0.95, 0.96, 1.0))
	for k in 6:
		peca(n, roda(0.42, 0.45), m, Vector3(0, 0.35 + k * 0.28, 0), Vector3(sin(k * 2.3) * 0.35, 0, cos(k * 1.7) * 0.35))
		var a := TAU * k / 6
		var fio := peca(n, caixa(Vector3(0.025, 1.9, 0.025)), m, Vector3(cos(a) * 0.8, 0.62, sin(a) * 0.8))
		fio.basis = Basis(Vector3(-sin(a), 0, cos(a)), 0.85)
	raiz.add_child(n)
	return n
