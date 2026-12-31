class_name CarroMalha
extends RefCounted
## Desenha os veículos. Quem tem "modelo" em dados/carros.json usa assets/carros (CC0, ver assets/CREDITOS.md);
## o Besouro e a moto são montados aqui, a partir das medidas.

static var _prontos := {}       ## materiais que não mudam de cor, divididos por todos os carros
static var _giroflex: Array[StandardMaterial3D] = []

static func piscar(t: float) -> void:
	## Giroflex das viaturas: vermelho e azul se alternam.
	for i in _giroflex.size():
		var aceso := fposmod(t * 2.5 + i * 0.5, 1.0) < 0.5
		_giroflex[i].albedo_color = [Color(1.0, 0.10, 0.10), Color(0.15, 0.35, 1.0)][i] * (1.0 if aceso else 0.25)

static func _material(nome: String, original: Color) -> StandardMaterial3D:
	if _giroflex.is_empty():
		_giroflex = [_mat(Color.RED, 0.3, 0.0, true), _mat(Color.BLUE, 0.3, 0.0, true)]
		piscar(0.0)
	if nome.begins_with("flashers"):
		return _giroflex[0 if nome.ends_with("red") else 1]
	if not _prontos.has(nome):
		var m := _mat(original, 0.6)
		match nome:
			"windows":
				m = _mat(Color(0.10, 0.17, 0.20, 0.62), 0.08, 0.2)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			"headlights": m = _mat(Color(1.0, 0.96, 0.80), 0.3, 0.0, true)
			"rear lights": m = _mat(Color(0.75, 0.05, 0.05), 0.4, 0.0, true)
			"wheels": m = _mat(Color(0.68, 0.70, 0.72), 0.35, 0.4)
			"tires": m = _mat(Color(0.05, 0.05, 0.055), 0.9)
			"body black": m = _mat(Color(0.06, 0.06, 0.07), 0.6)
		_prontos[nome] = m
	return _prontos[nome]

static func _modelo(pai: Node3D, d: Dictionary, cor: Color) -> Array[Node3D]:
	## O modelo olha para +z; aqui ele vira, encolhe até o comprimento dos dados e solta as rodas.
	var cena: Node3D = (load("res://assets/carros/%s.fbx" % d.modelo) as PackedScene).instantiate()
	var pecas := {}
	for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D"):
		var t := m.transform
		var no := m.get_parent()
		while no is Node3D and no != cena:
			t = (no as Node3D).transform * t
			no = no.get_parent()
		var nome := String(m.name).to_lower()
		var qual := "lataria"
		if "wheel" in nome:
			qual = ("frente" if "front" in nome else "tras") + (" esq" if "left" in nome else " dir")
		pecas[qual] = [m.mesh, t]
	cena.free()
	var corpo: AABB = pecas["lataria"][1] * (pecas["lataria"][0] as Mesh).get_aabb()
	var k: float = d.L / corpo.size.z
	var vira := Basis(Vector3.UP, PI).scaled(Vector3.ONE * k)
	var meio := func(q: String) -> Vector3: return (pecas[q][1] * (pecas[q][0] as Mesh).get_aabb()).get_center()
	var centro: float = (meio.call("frente esq").z + meio.call("tras esq").z) / 2.0
	var peca := func(q: String, onde: Node3D, origem: Vector3) -> void:
		var m := MeshInstance3D.new()
		m.mesh = pecas[q][0]
		m.transform = Transform3D(vira, vira * -origem) * pecas[q][1]
		for i in m.mesh.get_surface_count():
			var o := m.mesh.surface_get_material(i) as StandardMaterial3D
			m.set_surface_override_material(i, _mat(cor, 0.35, 0.1) if q == "lataria" and i == 0 else _material(o.resource_name, o.albedo_color))
		onde.add_child(m)
	peca.call("lataria", pai, Vector3(0, 0, centro))
	var rodas: Array[Node3D] = []
	for q in ["frente esq", "frente dir", "tras esq", "tras dir"]:
		var c: Vector3 = meio.call(q)
		var eixo := Node3D.new()
		eixo.position = Vector3(-c.x * k, d.roda, -(c.z - centro) * k)
		pai.add_child(eixo)
		peca.call(q, eixo, c)
		rodas.append(eixo)
	return rodas

static func _mat(cor: Color, rug := 0.5, metal := 0.0, aceso := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rug
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if aceso:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func _aneis(st: SurfaceTool, aneis: Array, tampa := true) -> void:
	for i in aneis.size() - 1:
		var n: int = aneis[i].size()
		for j in n:
			var a: Vector3 = aneis[i][j]
			var b: Vector3 = aneis[i + 1][j]
			var c: Vector3 = aneis[i + 1][(j + 1) % n]
			var d: Vector3 = aneis[i][(j + 1) % n]
			for p in [a, b, c, a, c, d]:
				st.add_vertex(p)
	if tampa:
		for a in [aneis[0], aneis[-1]]:
			for j in range(1, a.size() - 1):
				for p in [a[0], a[j], a[j + 1]]:
					st.add_vertex(p)

static func _caixa(st: SurfaceTool, t: Vector3, p: Vector3, b := Basis()) -> void:
	var h := t / 2
	var q := func(x: float, y: float, z: float) -> Vector3: return p + b * Vector3(x * h.x, y * h.y, z * h.z)
	for f in [[1, 2, 0], [0, 2, 1], [0, 1, 2]]:
		for s in [-1.0, 1.0]:
			var v := []
			for uv in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var k := [0.0, 0.0, 0.0]
				k[f[0]] = uv[0]
				k[f[1]] = uv[1]
				k[f[2]] = s
				v.append(q.call(k[0], k[1], k[2]))
			var ordem := [0, 2, 1, 0, 3, 2]
			if (s > 0) == (f[2] == 1):
				ordem = [0, 1, 2, 0, 2, 3]
			for i in ordem:
				st.add_vertex(v[i])

static func _tubo(st: SurfaceTool, r: float, larg: float, p: Vector3, lados := 12) -> void:
	for i in lados:
		var a := Vector3(0, cos(TAU * i / lados), sin(TAU * i / lados)) * r
		var b := Vector3(0, cos(TAU * (i + 1) / lados), sin(TAU * (i + 1) / lados)) * r
		var w := Vector3(larg / 2, 0, 0)
		for v in [a - w, b - w, b + w, a - w, b + w, a + w, a + w, b + w, w, a - w, -w, b - w]:
			st.add_vertex(p + v)

static func montar(pai: Node3D, d: Dictionary, cor: Color) -> Array[Node3D]:
	## Devolve as rodas: [frente esq, frente dir, trás esq, trás dir] ou [frente, trás].
	if d.has("modelo"):
		return _modelo(pai, d, cor)
	var partes := {}
	var st := func(nome: String) -> SurfaceTool:
		if not partes.has(nome):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			s.set_smooth_group(-1)
			partes[nome] = s
		return partes[nome]
	var rodas: Array[Node3D] = []
	if d.has("moto"):
		_moto(st)
	else:
		_carro(st, d)
	var mats := {"tinta": _mat(cor, 0.30, 0.15), "preto": _mat(Color(0.04, 0.045, 0.05), 0.8), "vidro": _mat(Color(0.10, 0.17, 0.20, 0.72), 0.08, 0.2), "cromo": _mat(Color(0.68, 0.70, 0.72), 0.3, 0.5), "farol": _mat(Color(1.0, 0.96, 0.80), 0.3, 0.0, true), "lanterna": _mat(Color(0.75, 0.05, 0.05), 0.4, 0.0, true), "seta": _mat(Color(0.95, 0.50, 0.10), 0.4), "placa": _mat(Color(0.85, 0.85, 0.82))}
	mats.vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for nome in partes:
		partes[nome].generate_normals()
		var m := MeshInstance3D.new()
		m.mesh = partes[nome].commit()
		m.material_override = mats[nome]
		m.name = nome
		pai.add_child(m)
	var lados := [0.0] if d.has("moto") else [-(d.W / 2 - 0.08), d.W / 2 - 0.08]
	for z in [-d.eixo, d.eixo]:
		for x in lados:
			var eixo := Node3D.new()
			eixo.position = Vector3(x, d.roda, z)
			pai.add_child(eixo)
			for q in [["preto", d.roda, 0.11 if d.has("moto") else 0.20], ["cromo", d.roda * 0.62, 0.12 if d.has("moto") else 0.215]]:
				var s := SurfaceTool.new()
				s.begin(Mesh.PRIMITIVE_TRIANGLES)
				s.set_smooth_group(-1)
				_tubo(s, q[1], q[2], Vector3.ZERO)
				if q[0] == "preto":
					for k in 4:
						_caixa(s, Vector3(q[2] + 0.03, d.roda * 0.16, d.roda * 1.1), Vector3.ZERO, Basis(Vector3.RIGHT, k * PI / 4))
				s.generate_normals()
				var m := MeshInstance3D.new()
				m.mesh = s.commit()
				m.material_override = mats[q[0]]
				eixo.add_child(m)
			rodas.append(eixo)
	return rodas

static func _carro(st: Callable, d: Dictionary) -> void:
	var w: float = d.W / 2
	var l: float = d.L / 2
	var r: float = d.get("redondo", 0.0)
	var fundo: float = d.roda * 0.72
	var c: Array = d.cab
	# casco: seções da frente (z negativo) para trás; "redondo" abaula capô e traseira
	var alt := func(z: float) -> float:
		if z < c[0]:
			var k: float = (c[0] - z) / (l + c[0]) if l + c[0] > 0.05 else 0.0
			return lerpf(d.cintura, d.capo, minf(1.0, k * 2.0)) - r * 0.34 * k * k - (0.10 * k * k)
		if z > c[3]:
			var k: float = (z - c[3]) / maxf(0.05, l - c[3])
			return d.cintura - r * 0.36 * k * k - 0.05 * k
		return d.cintura
	var aneis := []
	for i in 15:
		var z := lerpf(-l, l, i / 14.0)
		var ponta := pow(absf(z) / l, 5.0)
		var h: float = alt.call(z)
		var b := fundo + ponta * 0.14
		var ww := w * (1.0 - ponta * (0.08 + r * 0.14))
		aneis.append([Vector3(-ww * 0.92, b, z), Vector3(-ww, b + 0.14, z), Vector3(-ww, lerpf(b, h, 0.70), z), Vector3(-ww * 0.92, h, z), Vector3(-ww * 0.45, h + 0.025, z), Vector3(ww * 0.45, h + 0.025, z), Vector3(ww * 0.92, h, z), Vector3(ww, lerpf(b, h, 0.70), z), Vector3(ww, b + 0.14, z), Vector3(ww * 0.92, b, z)])
	_aneis(st.call("tinta"), aneis)
	# cabine
	var wt := w * lerpf(0.76, 0.90, clampf((d.teto - 1.6) / 1.0, 0.0, 1.0))
	var wb := w * 0.91
	var y0: float = d.cintura - 0.02
	var y1: float = d.teto
	var vd := []
	for k in [[c[0], y0], [c[1], y1 - 0.03], [c[2], y1 - 0.03], [c[3], y0]]:
		var ww: float = wt if k[1] > y0 else wb
		vd.append([Vector3(-wb, y0, k[0]), Vector3(-ww * 0.99, k[1], k[0]), Vector3(ww * 0.99, k[1], k[0]), Vector3(wb, y0, k[0])])
	_aneis(st.call("vidro"), vd, false)
	var tt := []
	for k in [[c[1] - 0.04, 0.05], [c[1] + 0.18, 0.0], [(c[1] + c[2]) / 2, -0.03 - r * 0.03], [c[2] - 0.1, 0.0], [c[2] + 0.05, 0.06]]:
		tt.append([Vector3(-wt * 1.01, y1 - 0.07, k[0]), Vector3(-wt * 0.90, y1 - k[1], k[0]), Vector3(wt * 0.90, y1 - k[1], k[0]), Vector3(wt * 1.01, y1 - 0.07, k[0])])
	_aneis(st.call("tinta"), tt)
	var colunas := [[c[0], c[1]], [c[3], c[2]]]
	var comp: float = c[2] - c[1]
	var meio := maxi(1, int(comp / 1.25))
	for k in range(1, meio + 1):
		var z: float = c[1] + comp * k / (meio + 1.0)
		if comp > 0.9:
			colunas.append([z + 0.02, z])
	for x in [-1.0, 1.0]:
		for q in colunas:
			var a := Vector3(wb * x, y0, q[0])
			var b := Vector3(wt * x, y1 - 0.05, q[1])
			_caixa(st.call("tinta"), Vector3(0.05, 0.09, a.distance_to(b)), (a + b) / 2, Basis.looking_at(b - a, Vector3.RIGHT))
		_caixa(st.call("preto"), Vector3(0.03, 0.07, d.L * 0.8), Vector3(w * 1.0 * x, fundo + 0.24, 0))
		_caixa(st.call("preto"), Vector3(0.16, 0.12, 0.09), Vector3((w + 0.07) * x, y0 + 0.08, c[0] + 0.24))
		_caixa(st.call("cromo"), Vector3(0.04, 0.035, 0.17), Vector3(w * 0.99 * x, y0 - 0.14, c[1] + 0.62))
		var hf: float = lerpf(fundo, alt.call(-l), 0.62)
		var ht: float = lerpf(fundo, alt.call(l), 0.66)
		if r > 0.7:
			_tubo_z(st.call("farol"), 0.13, Vector3(w * 0.66 * x, hf + 0.02, -l + 0.02))
		else:
			_caixa(st.call("farol"), Vector3(w * 0.42, 0.15, 0.06), Vector3(w * 0.62 * x, hf, -l - 0.01))
			_caixa(st.call("seta"), Vector3(w * 0.12, 0.13, 0.06), Vector3(w * 0.88 * x, hf, -l + 0.02))
		_caixa(st.call("lanterna"), Vector3(w * 0.36, 0.16, 0.06), Vector3(w * 0.68 * x, ht, l + 0.01))
		_caixa(st.call("preto"), Vector3(w * 0.5, 0.5, 0.12), Vector3(w * 0.42 * x, y0 - 0.02, clampf(0.45, c[1], c[2])), Basis(Vector3.RIGHT, 0.2))
		for z in [-d.eixo, d.eixo]:
			for k in 7:  # caixa de roda
				var g := PI * k / 6.0
				if d.roda + sin(g) * (d.roda + 0.08) > alt.call(z + cos(g) * (d.roda + 0.08)) - 0.06 or absf(z + cos(g) * d.roda) > l * 0.9:
					continue  # carro baixo: não deixa peça solta acima da lataria
				_caixa(st.call("preto"), Vector3(0.05, 0.07, 0.24), Vector3((w - 0.005) * x, d.roda + sin(g) * (d.roda + 0.08), z + cos(g) * (d.roda + 0.08)), Basis(Vector3.RIGHT, g + PI / 2))
	_caixa(st.call("preto"), Vector3(w * 0.75, 0.13, 0.05), Vector3(0, lerpf(fundo, alt.call(-l), 0.62), -l - 0.005))
	for z in [-l - 0.03, l + 0.03]:
		_caixa(st.call("cromo" if r > 0.7 else "preto"), Vector3(d.W * 0.98, 0.17, 0.14), Vector3(0, fundo + 0.16, z))
		_caixa(st.call("placa"), Vector3(0.42, 0.14, 0.02), Vector3(0, fundo + 0.18, z + signf(z) * 0.08))

static func _tubo_z(st: SurfaceTool, r: float, p: Vector3) -> void:
	for i in 12:
		var a := Vector3(cos(TAU * i / 12), sin(TAU * i / 12), 0) * r
		var b := Vector3(cos(TAU * (i + 1) / 12), sin(TAU * (i + 1) / 12), 0) * r
		for v in [a + Vector3(0, 0, 0.12), b + Vector3(0, 0, 0.12), b, a + Vector3(0, 0, 0.12), b, a, a, b, Vector3(0, 0, -0.03)]:
			st.add_vertex(p + v)

static func _moto(st: Callable) -> void:
	var t: SurfaceTool = st.call("tinta")
	_aneis(t, [[Vector3(-0.10, 0.70, -0.32), Vector3(0, 0.80, -0.34), Vector3(0.10, 0.70, -0.32)], [Vector3(-0.17, 0.72, -0.12), Vector3(0, 0.92, -0.12), Vector3(0.17, 0.72, -0.12)], [Vector3(-0.10, 0.70, 0.16), Vector3(0, 0.80, 0.18), Vector3(0.10, 0.70, 0.16)]])
	_caixa(t, Vector3(0.18, 0.08, 0.44), Vector3(0, 0.72, 0.72), Basis(Vector3.RIGHT, 0.25))
	_caixa(t, Vector3(0.14, 0.03, 0.42), Vector3(0, 0.66, -0.70))
	var p: SurfaceTool = st.call("preto")
	_caixa(p, Vector3(0.26, 0.10, 0.62), Vector3(0, 0.76, 0.40))
	_caixa(p, Vector3(0.24, 0.32, 0.42), Vector3(0, 0.42, 0.0))
	_caixa(p, Vector3(0.70, 0.04, 0.04), Vector3(0, 1.02, -0.36))
	var c: SurfaceTool = st.call("cromo")
	for x in [-0.09, 0.09]:
		_caixa(c, Vector3(0.04, 0.80, 0.05), Vector3(x, 0.66, -0.54), Basis(Vector3.RIGHT, 0.42))
		_caixa(c, Vector3(0.04, 0.05, 0.66), Vector3(x, 0.40, 0.42), Basis(Vector3.RIGHT, 0.1))
	_caixa(c, Vector3(0.08, 0.08, 0.80), Vector3(0.16, 0.30, 0.44))
	_tubo_z(st.call("farol"), 0.10, Vector3(0, 0.88, -0.56))
	_caixa(st.call("lanterna"), Vector3(0.12, 0.07, 0.04), Vector3(0, 0.72, 0.96))
