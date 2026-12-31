class_name LugarDoTerror
extends Lugar
## O que os lugares abandonados têm em comum: parede descascada, breu, 67 na parede, lixo no chão, poeira
## parada no ar e o caminho assado para o inspetor.

var nav: NavigationRegion3D
var caixa_nav := AABB()        ## até onde assar, contado do lugar

func parede_velha(o: ObraLugar, tinta := Color(0.62, 0.70, 0.62), sujo := Color(0.52, 0.60, 0.56)) -> Dictionary:
	return {"piso": o.foto("azulejo_sujo", 1.6, Color(0.82, 0.86, 0.80), 0.55), "teto": o.foto("descascada", 3.2, Color(0.66, 0.66, 0.60)), "parede": o.foto("descascada", 2.8, tinta), "barra": 1.35, "mat_barra": o.foto("azulejo_branco", 0.9, sujo, 0.45), "rodape": o.foto("ferrugem", 1.0, Color(0.42, 0.36, 0.32))}

func pichar(texto: String, p: Vector3, giro: float, tam: float, camada: int, c := Color(0.42, 0.03, 0.03)) -> void:
	## Escrito a dedo: letra torta, com escorrido.
	var l := letra(texto, p, tam, giro, c, camada)
	l.rotation.z = acaso.randf_range(-0.09, 0.09)
	l.font = load("res://assets/fontes/Inter-Bold.ttf")

func sessenta_e_sete(o: ObraLugar, p: Vector3, n: Vector3, larg: float, qual := 0) -> void:
	o.placa(["p_67", "p_67b", "p_67c"][qual % 3], p + n * 0.012, n, larg, Color(0.60, 0.10, 0.08))

func entulho(o: ObraLugar, x0: float, x1: float, z0: float, z1: float, y: float, quanto: int) -> void:
	## Reboco caído, papel e caco. Só enfeite: ninguém tropeça.
	for k in quanto:
		var p := Vector3(acaso.randf_range(x0, x1), y + 0.004, acaso.randf_range(z0, z1))
		var g := Basis(Vector3.UP, acaso.randf() * TAU)
		if k % 3 == 0:  # folha de prontuário
			o.quad(o.cor(Color(0.62, 0.59, 0.50).darkened(acaso.randf() * 0.3)), p + g * Vector3(-0.1, 0, 0.14), p + g * Vector3(-0.1, 0.004, -0.14), p + g * Vector3(0.1, 0.01, -0.14), p + g * Vector3(0.1, 0, 0.14))
		else:
			var r := acaso.randf_range(0.03, 0.13)
			var h := r * acaso.randf_range(0.25, 0.6)
			var a := p + g * Vector3(-r, 0, r * 0.8)
			var b := p + g * Vector3(-r * 0.6, 0, -r)
			var c := p + g * Vector3(r, 0, -r * 0.5)
			var e := p + g * Vector3(r * 0.5, 0, r)
			var topo := p + g * Vector3(r * 0.1, h, 0)
			var m := o.foto("descascada", 0.8, Color(0.58, 0.56, 0.50))
			for q in [[a, b], [b, c], [c, e], [e, a]]:
				o.quad(m, q[0], topo, topo, q[1])
				o.quad(m, q[1], topo, topo, q[0])

func mancha(o: ObraLugar, p: Vector3, r: float, c := Color(0.16, 0.04, 0.03)) -> void:
	o.disco(Vector2(r, r * 0.8), p + Vector3(0, 0.005, 0), o.cor(c, 0.35), 18)
	for k in 5:
		var a := acaso.randf() * TAU
		o.disco(Vector2(r * 0.18, r * 0.14), p + Vector3(cos(a) * r * 1.2, 0.005, sin(a) * r), o.cor(c, 0.35), 8)

func folha_caida(o: ObraLugar, p: Vector3, giro: float, larg := 1.0, alto_ := 2.2, tomba := 0.0) -> void:
	## Porta fora do lugar: aberta, torta ou no chão.
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, tomba), p)
	o.caixa(Vector3(larg, alto_, 0.045), Vector3(larg / 2, alto_ / 2, 0), o.foto("tabua_velha", 1.4, Color(0.52, 0.56, 0.48)), false)
	for f: float in [-1.0, 1.0]:
		o.caixa(Vector3(larg * 0.42, 0.36, 0.01), Vector3(larg / 2, alto_ * 0.72, f * 0.026), o.cor(Color(0.05, 0.06, 0.06), 0.2), false)
	o.t = antes

func poeira(p: Vector3, tam: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.position = p
	f.amount = 36
	f.lifetime = 9.0
	f.preprocess = 6.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = tam / 2
	f.gravity = Vector3.ZERO
	f.initial_velocity_max = 0.05
	f.scale_amount_min = 0.4
	f.scale_amount_max = 1.0
	f.visibility_range_end = 18.0
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.7, 0.7, 0.62)
	m.ao_enabled = true
	m.ao_texture = ObraLugar._claridade(true)
	q.material = m
	f.mesh = q
	add_child(f)

func arco(o: ObraLugar, x0: float, x1: float, z0: float, z1: float, y: float, sobe: float, mat: Material, ao_x := true) -> void:
	## Abóbada: o teto curvo de túnel e cripta, de z0 a z1 (ou de x0 a x1, se corre em z).
	var n := 9
	for k in n:
		var a := PI * k / n
		var b := PI * (k + 1) / n
		var pa: Vector2
		var pb: Vector2
		if ao_x:
			pa = Vector2(lerpf(z0, z1, (1.0 - cos(a)) / 2), y + sin(a) * sobe)
			pb = Vector2(lerpf(z0, z1, (1.0 - cos(b)) / 2), y + sin(b) * sobe)
			o.quad(mat, Vector3(x0, pa.y, pa.x), Vector3(x0, pb.y, pb.x), Vector3(x1, pb.y, pb.x), Vector3(x1, pa.y, pa.x))
		else:
			pa = Vector2(lerpf(x1, x0, (1.0 - cos(a)) / 2), y + sin(a) * sobe)
			pb = Vector2(lerpf(x1, x0, (1.0 - cos(b)) / 2), y + sin(b) * sobe)
			o.quad(mat, Vector3(pa.x, pa.y, z0), Vector3(pb.x, pb.y, z0), Vector3(pb.x, pb.y, z1), Vector3(pa.x, pa.y, z1))

func vela(o: ObraLugar, p: Vector3, h := 0.2) -> void:
	o.torno([[0.03, 0.0], [0.028, h], [0.0, h + 0.005]], p, o.cor(Color(0.86, 0.80, 0.64)), 8)
	o.torno([[0.045, 0.0], [0.04, 0.012], [0.0, 0.015]], p, o.cor(Color(0.86, 0.80, 0.64)), 9)

func chama(o: ObraLugar, p: Vector3) -> void:
	o.torno([[0.0, 0.0], [0.011, 0.015], [0.007, 0.04], [0.0, 0.06]], p, ObraLugar.brilho(Color(1.0, 0.72, 0.28)), 6)

func assar() -> void:
	## O caminho sai dos colisores do lugar, numa outra linha de execução.
	nav = NavigationRegion3D.new()
	var n := NavigationMesh.new()
	n.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	n.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	n.geometry_source_group_name = "nav_" + nome
	n.cell_size = 0.15
	n.cell_height = 0.1
	n.agent_radius = 0.45
	n.agent_height = 1.8
	n.agent_max_climb = 0.2
	n.filter_baking_aabb = caixa_nav
	nav.navigation_mesh = n
	add_child(nav)
	nav.bake_navigation_mesh(DisplayServer.get_name() != "headless")
