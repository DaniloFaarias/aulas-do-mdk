class_name CurativoGigante
extends Node3D
## O band-aid do canhão do Jocar. Em carro, gruda e trava as rodas; em inspetor, prende; no muro, fica grudado um tempo.

const RAPIDO := 46.0
const PESO := 5.0
const TRAVA := 6.0      ## segundos que o carro fica parado
const PRENDE := 5.0     ## e o inspetor

static var _malha: ArrayMesh

var de_quem: Carro
var velocidade := Vector3.ZERO
var enfeite := false    ## veio de outro computador: voa e gruda, mas não trava nada aqui
var acertou: Node3D
var _t := 0.0
var _parou := false

static func malha() -> ArrayMesh:
	## Fita bege de pontas redondas, a almofada branca no meio e os furinhos.
	if _malha:
		return _malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fita := Color(0.84, 0.66, 0.52)
	_placa(st, 0.72, 0.24, 0.022, fita)
	_placa(st, 0.25, 0.20, 0.032, Color(0.97, 0.95, 0.90), 4)
	for l: float in [-1.0, 1.0]:
		for x in 3:
			for z in 2:
				_disco(st, Vector3(l * (0.38 + x * 0.11), 0.025, (z - 0.5) * 0.18), 0.018, Color(0.62, 0.40, 0.27))
	st.generate_normals()
	_malha = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malha.surface_set_material(0, m)
	return _malha

static func _disco(st: SurfaceTool, c: Vector3, r: float, cor: Color) -> void:
	st.set_color(cor.srgb_to_linear())
	for k in 6:
		for v in [c, c + Vector3(cos(TAU * k / 6), 0, sin(TAU * k / 6)) * r, c + Vector3(cos(TAU * (k + 1) / 6), 0, sin(TAU * (k + 1) / 6)) * r]:
			st.add_vertex(v)

static func _placa(st: SurfaceTool, comp: float, larg: float, alto: float, cor: Color, lados := 20) -> void:
	## Retângulo de cantos redondos, com espessura, dos dois lados.
	var borda := PackedVector2Array()
	if lados <= 4:
		borda = PackedVector2Array([Vector2(comp, larg), Vector2(-comp, larg), Vector2(-comp, -larg), Vector2(comp, -larg)])
	else:
		for k in lados:
			var a := TAU * (k + 0.5) / lados
			borda.append(Vector2(signf(cos(a)) * (comp - larg) + cos(a) * larg, sin(a) * larg))
	st.set_color(cor.srgb_to_linear())
	for k in borda.size():
		var p := borda[k]
		var q := borda[(k + 1) % borda.size()]
		for s: float in [1.0, -1.0]:
			for v: Vector2 in [Vector2.ZERO, p, q]:
				st.add_vertex(Vector3(v.x, alto * s, v.y))
		var a := Vector3(p.x, alto, p.y)
		var b := Vector3(q.x, alto, q.y)
		var baixo := Vector3(0, -alto * 2.0, 0)
		for v: Vector3 in [a, a + baixo, b, b, a + baixo, b + baixo]:
			st.add_vertex(v)

func _ready() -> void:
	var m := MeshInstance3D.new()
	m.name = "fita"
	m.mesh = malha()
	add_child(m)

func _physics_process(dt: float) -> void:
	_t += dt
	if _parou:
		return
	if _t > 3.0:
		queue_free()
		return
	velocidade.y -= PESO * dt
	$fita.rotation += Vector3(0, 9.0, 3.0) * dt
	var fora: Array[RID] = []
	if is_instance_valid(de_quem):
		fora.append(de_quem.get_rid())
		for p in de_quem.quem_esta():
			fora.append(p.get_rid())
	var vai := velocidade * dt
	var h := Armas.raio(self, global_position, global_position + vai, fora)
	if not h.quem:
		global_position += vai
		return
	_grudar(h)

func _grudar(h: Dictionary) -> void:
	_parou = true
	acertou = h.quem
	var o: Node3D = h.quem
	var dono: Personagem = de_quem.motorista if is_instance_valid(de_quem) else null
	var fica := 6.0
	if o is Carro:
		fica = TRAVA
		if not enfeite:
			o.prender(TRAVA)
			o.empurrar(Vector3(velocidade.x, 0, velocidade.z).normalized() * 2.0 / maxf(0.6, o.dados.peso))
			if o.do_transito and dono in Partida.jogadores:
				Partida.aprontou(0.5)
		# atravessado por cima do capô, como um curativo de verdade
		reparent(o._casco)
		transform = Transform3D(Basis.from_euler(Vector3(0, 0.55, 0)).scaled(Vector3.ONE * (o.dados.W / 1.3)), Vector3(0, o.dados.teto + 0.03, o.dados.meio + 0.25))
	elif o is Inspetor:
		fica = PRENDE
		if not enfeite:
			o.enfeiticar("preso", PRENDE, dono)
		reparent(o)
		transform = Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0.5)), Vector3(0, 0.95, -0.34))
	else:
		if not enfeite:
			if o.has_method("levar_golpe"):
				o.levar_golpe(velocidade.normalized() * Vector3(1, 0, 1), true, dono)
			elif o.get_parent() is Gente:
				o.get_parent().levar_golpe(o, (velocidade * Vector3(1, 0, 1)).normalized(), dono)
		var n: Vector3 = h.normal
		var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		global_transform = Transform3D(Basis(x, n, x.cross(n)).rotated(n, 0.5), h.em + n * 0.05)
	$fita.rotation = Vector3.ZERO
	reset_physics_interpolation()
	get_tree().create_timer(fica, false).timeout.connect(func():
		if is_instance_valid(self):
			queue_free())
