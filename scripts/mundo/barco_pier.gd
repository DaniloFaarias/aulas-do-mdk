class_name BarcoPier
extends Node3D
## Píer de tábua: estaca, corda, pneu de encosto, luz e boia na ponta.

const LARGO := 2.4
const ALTO := 1.05           ## do piso até a água

var de := Vector3.ZERO       ## onde o piso encontra a terra
var rumo := Vector3.FORWARD
var comp := 0.0
var piso := 0.0

func montar(a: Agua, x: Dictionary) -> void:
	var p := Vector3(x.em[0], 0, x.em[1])
	rumo = (Vector3(x.para[0], 0, x.para[1]) - p).normalized()
	var agua: float = a.reg.mar
	for r in a._represas:
		if Geometry2D.is_point_in_polygon(Vector2(x.para[0], x.para[1]), r[0]):
			agua = r[2]
	piso = minf(agua + ALTO, a.reg.altura(p.x, p.z) - 0.02)  # na margem baixa, o píer é baixo
	for k in 400:
		if a.reg.altura(p.x, p.z) <= piso - 0.03:
			break
		p += rumo * 0.25
	de = Vector3(p.x, piso, p.z) - rumo * 0.6
	comp = x.comp
	var c := Construtor.new()
	var tabua := Texturas.material("madeira", 0.55, Color(0.74, 0.80, 0.88))
	var escura := Texturas.material("madeira", 0.5, Color(0.44, 0.47, 0.52))
	var giro := atan2(-rumo.x, -rumo.z)
	var b := Basis(Vector3.UP, giro)
	var lado := b.x
	var s := RandomNumberGenerator.new()
	s.seed = int(x.em[0])
	var d := 0.0
	while d < comp:
		var falta := s.randf()
		c.caixa(Vector3(LARGO + s.randf_range(-0.12, 0.10), 0.07, 0.235), de + rumo * (d + 0.12) + Vector3(0, -0.035 + s.randf_range(-0.008, 0.008), 0) + lado * s.randf_range(-0.03, 0.03), tabua if falta > 0.25 else escura, false, giro + s.randf_range(-0.012, 0.012))
		d += 0.255
	for e: float in [-1.0, 1.0]:  # vigas
		c.caixa(Vector3(0.18, 0.24, comp), de + rumo * comp / 2 + lado * e * (LARGO / 2 - 0.3) + Vector3(0, -0.2, 0), escura, false, giro)
	c.colisor(Vector3(LARGO, 0.3, comp), de + rumo * comp / 2 - Vector3(0, 0.15, 0), giro)
	d = 2.0
	var k := 0
	while d <= comp:
		var larg := LARGO / 2 + 0.02
		for e: float in [-1.0, 1.0]:
			var q := de + rumo * d + lado * e * larg
			var baixo := a.reg.altura(q.x, q.z) - 0.8
			var alto := piso + (0.75 if k % 2 == 0 else 0.16)
			c.cilindro(0.15, 0.13, alto - baixo, Vector3(q.x, baixo, q.z), escura, 9)
			if k % 2 == 0 and d < comp - 1.0:  # corda de estaca a estaca
				var fim := minf(d + 8.0, comp)
				c.fio(q + Vector3(0, 0.6, 0), de + rumo * fim + lado * e * larg + Vector3(0, 0.6 if fim < comp else 0.1, 0), 0.22, Texturas.liso(Color(0.55, 0.47, 0.33)))
		c.caixa(Vector3(larg * 2, 0.16, 0.16), de + rumo * d - Vector3(0, 0.38, 0), escura, false, giro)
		d += 4.0
		k += 1
	c.terminar(self, 260.0)
	for e: float in [-1.0, 1.0]:  # escada para quem vem nadando, e luz
		var q := de + rumo * (comp - 0.3) + lado * e * (LARGO / 2 - 0.12)
		var l := OmniLight3D.new()
		l.position = Vector3(q.x, piso + 2.5, q.z)
		l.light_color = Color(1.0, 0.80, 0.52)
		l.omni_range = 11.0
		l.light_energy = 1.5
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70.0
		l.distance_fade_length = 20.0
		l.visible = false
		l.add_to_group("luz_do_pier")
		add_child(l)
		var o := Construtor.new()
		o.cilindro(0.06, 0.05, 2.5, Vector3(q.x, piso, q.z), Texturas.liso(Color(0.28, 0.30, 0.30), 0.5), 8)
		o.cilindro(0.17, 0.06, 0.18, Vector3(q.x, piso + 2.5, q.z), Texturas.liso(Color(0.20, 0.22, 0.22), 0.5), 10)
		o.cilindro(0.08, 0.08, 0.07, Vector3(q.x, piso + 2.44, q.z), a.cid._bulbo, 10)
		o.terminar(self, 200.0)
	var ao_lado := de + rumo * (comp - 0.42) + lado * (LARGO / 2 - 0.12)
	Molde.por(self, "lifebuoy", Vector3(ao_lado.x, piso + 1.15, ao_lado.z), Vector3(0, giro, 0), 1.0)
	for i in 3:
		var q := de + rumo * (comp - 1.0 - i * 0.62) - lado * (LARGO / 2 - 0.35)
		Molde.por(self, "plastic_crate_02", Vector3(q.x, piso, q.z), Vector3(0, giro + i * 0.4, 0), 1.0)
	for i in 3:  # pneu de encosto
		var n := MeshInstance3D.new()
		n.mesh = Texturas.objeto("old_tyre")
		n.visibility_range_end = 70.0
		add_child(n)
		n.position = de + rumo * (comp * (0.45 + i * 0.13)) + lado * (LARGO / 2 + 0.14) - Vector3(0, 0.45, 0)
		n.rotation = Vector3(0, giro, PI / 2)

static func acender(arvore: SceneTree, sim: bool) -> void:
	for l: OmniLight3D in arvore.get_nodes_in_group("luz_do_pier"):
		l.visible = sim
