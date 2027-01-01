class_name Saltos
extends Node3D
## As rampas da cidade, como nos jogos de 2004: tome velocidade, voe e pouse de rodas no chão.
## O prêmio de cada salto só paga na primeira vez. Os lugares estão em dados/saltos.json.

const COMP := 6.0        ## comprimento da rampa
const ALTO := 2.2        ## altura da ponta: dá uns 20 graus
const LARGO := 4.2
const ENTERRA := 0.4     ## quanto a base fica abaixo do chão, para o terreno torto não deixar degrau

var jogo: Node
var lista: Array = []    ## {nome, minimo, premio, no, ponta (Vector3), rumo (Vector3)}
var voo := {}            ## o salto em andamento: {i, t, alto, de}
var ultimo := {}         ## o último que acabou, para o robô: {i, metros, pagou, caiu}

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/saltos.json"))
	for x in d.saltos:
		var rumo := Vector3(x.rumo[0], 0, x.rumo[1]).normalized()
		var pe := Vector3(x.em[0], 0, x.em[1])
		pe.y = jogo.cidade.regiao.altura(pe.x, pe.z)
		var no := _rampa()
		add_child(no)
		no.global_transform = Transform3D(Basis.looking_at(-rumo), pe)  # +z local aponta para o rumo
		lista.append({"nome": x.nome, "minimo": float(x.minimo), "premio": int(x.premio), "no": no, "rumo": rumo,
			"ponta": pe + rumo * COMP + Vector3(0, ALTO, 0)})

func _rampa() -> StaticBody3D:
	## Cunha de compensado com estrutura de ferro e a faixa amarela e preta na ponta.
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var w := LARGO / 2
	var pe := -ENTERRA * COMP / ALTO  # a ponta de baixo fica enterrada: roda nenhuma tropeça no começo da rampa
	var pts := PackedVector3Array([Vector3(-w, -ENTERRA, pe), Vector3(w, -ENTERRA, pe), Vector3(-w, -ENTERRA, COMP), Vector3(w, -ENTERRA, COMP), Vector3(-w, ALTO, COMP), Vector3(w, ALTO, COMP)])
	var forma := CollisionShape3D.new()
	forma.shape = ConcavePolygonShape3D.new()
	var faces := PackedVector3Array()
	for tri in [[0, 5, 1], [0, 4, 5], [0, 2, 4], [1, 5, 3], [3, 2, 4], [3, 4, 5], [0, 1, 3], [0, 3, 2]]:
		for k in tri:
			faces.append(pts[k])
	forma.shape.set_faces(faces)
	forma.shape.backface_collision = true
	b.add_child(forma)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, pts[0], pts[1], pts[5], pts[4])   # rampa
	st.generate_normals()
	var topo := MeshInstance3D.new()
	topo.mesh = st.commit()
	topo.material_override = Texturas.material("madeira", 0.5, Color(0.86, 0.74, 0.56))
	b.add_child(topo)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.add_vertex(pts[0]); st.add_vertex(pts[4]); st.add_vertex(pts[2])   # lado esquerdo
	st.add_vertex(pts[1]); st.add_vertex(pts[3]); st.add_vertex(pts[5])   # lado direito
	_quad(st, pts[3], pts[2], pts[4], pts[5])   # fundo
	st.generate_normals()
	var lados := MeshInstance3D.new()
	lados.mesh = st.commit()
	lados.material_override = Texturas.liso(Color(0.30, 0.31, 0.33), 0.6)
	b.add_child(lados)
	for k in 7:  # faixa na ponta
		var f := MeshInstance3D.new()
		f.mesh = BoxMesh.new()
		f.mesh.size = Vector3(LARGO / 7.0, 0.03, 0.35)
		f.material_override = Texturas.liso(Color(0.95, 0.78, 0.12) if k % 2 == 0 else Color(0.08, 0.08, 0.08), 0.7)
		var z := COMP - 0.2
		f.position = Vector3(-w + LARGO / 7.0 * (k + 0.5), ALTO * z / COMP + 0.02, z)
		f.rotation.x = -atan2(ALTO, COMP)
		b.add_child(f)
	for e: float in [-1.0, 1.0]:  # dois postes listrados na ponta: de longe, é por ali
		for k in 6:
			var poste := MeshInstance3D.new()
			poste.mesh = CylinderMesh.new()
			poste.mesh.top_radius = 0.07
			poste.mesh.bottom_radius = 0.07
			poste.mesh.height = 0.5
			poste.material_override = Texturas.liso(Color(0.95, 0.78, 0.12) if k % 2 == 0 else Color(0.08, 0.08, 0.08), 0.7)
			poste.position = Vector3(e * (w + 0.25), -ENTERRA + 0.25 + k * 0.5, COMP)
			b.add_child(poste)
		var bandeira := MeshInstance3D.new()
		bandeira.mesh = BoxMesh.new()
		bandeira.mesh.size = Vector3(0.02, 0.45, 0.7)
		bandeira.material_override = Texturas.liso(Color(0.90, 0.25, 0.15), 0.8)
		bandeira.position = Vector3(e * (w + 0.25), -ENTERRA + 2.8, COMP - 0.35)
		b.add_child(bandeira)
	return b

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, c, b, a, d, c]:
		st.add_vertex(v)

func _physics_process(dt: float) -> void:
	var c: Carro = jogo.jogador.carro if jogo.jogador and is_instance_valid(jogo.jogador) else null
	if c == null or not is_instance_valid(c):
		voo = {}
		return
	if voo.is_empty():
		for i in lista.size():
			var s: Dictionary = lista[i]
			var q: Vector3 = s.no.global_transform.affine_inverse() * c.global_position
			if absf(q.x) < LARGO / 2 + 0.6 and q.z > COMP - 2.0 and q.z < COMP + 1.0 and c.velocity.dot(s.rumo) > 8.0:
				voo = {"i": i, "t": 0.0, "alto": 0.0, "de": c.global_position}
		return
	var s: Dictionary = lista[voo.i]
	if c.capotado:  # bateu no ar ou pousou torto
		_pousou(c, s)
		return
	if c._ar > 0.0:
		voo.t += dt
		voo.alto = maxf(voo.alto, c.global_position.y - s.ponta.y)
		return
	if voo.t < 0.3:  # ainda subindo a rampa, ou mal saiu do chão
		if c.global_position.distance_to(voo.de) > 8.0:
			voo = {}
		return
	_pousou(c, s)

func _pousou(c: Carro, s: Dictionary) -> void:
	var metros := Vector2(c.global_position.x - s.ponta.x, c.global_position.z - s.ponta.z).length()
	var i: int = voo.i
	voo = {}
	ultimo = {"i": i, "metros": metros, "pagou": false, "caiu": c.capotado}
	if c.capotado:
		jogo.tela.falar("%s: capotou no pouso. Não vale." % s.nome, 3.0)
		return
	if metros < s.minimo:
		jogo.tela.falar("%s: %.0f m. Faltou voo, precisa de %.0f." % [s.nome, metros, s.minimo], 3.0)
		return
	if s.nome in Partida.saltos:
		jogo.tela.falar("%s: %.0f m. Esse prêmio já foi." % [s.nome, metros], 3.0)
		return
	Partida.saltos.append(s.nome)
	Partida.dinheiro += s.premio
	Partida._guardar()
	ultimo.pagou = true
	jogo.tela.falar("Salto único! %s, %.0f m de voo. Ganhou %s." % [s.nome, metros, Estilo.dinheiro(s.premio)], 4.0)
	jogo.sons.tocar("ponto", 0.8)
