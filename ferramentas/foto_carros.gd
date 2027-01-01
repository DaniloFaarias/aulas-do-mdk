extends Node
## Fotos rápidas de alguns veículos num chão vazio, sem abrir a cidade:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 res://ferramentas/foto_carros.tscn -- escolar resgate
## Salva testes/fotos/frota_<tipo>_1.png (frente), _2.png (traseira), _3.png (lado) e _noite.png.

func _ready() -> void:
	_fotos.call_deferred()

func _fotos() -> void:
	Carro.carregar()
	var quais := Array(OS.get_cmdline_user_args())
	if quais.is_empty():
		quais = Carro.tipos.keys()
	var raiz := Node3D.new()
	add_child(raiz)
	var olho := Camera3D.new()
	raiz.add_child(olho)
	olho.make_current()
	var ceu := Ceu.new()
	raiz.add_child(ceu)
	ceu.hora = 9.5
	ceu.atualizar(0.0)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(400, 400)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.17, 0.175)
	chao.material_override = m
	raiz.add_child(chao)
	var piso := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(400, 1, 400)
	forma.position.y = -0.5
	piso.add_child(forma)
	raiz.add_child(piso)
	DirAccess.make_dir_recursive_absolute("res://testes/fotos")
	for t in quais:
		var c := Carro.new()
		c.tipo = t
		c.cor = Color(Carro.tipos[t].cores[0])
		c.rotation.y = PI
		c.position.y = 0.05
		raiz.add_child(c)
		var l: float = maxf(Carro.tipos[t].L, 2.6)
		var alto: float = Carro.tipos[t].get("teto", 1.2)
		for k in 4:
			await get_tree().process_frame
		var poses := [[Vector3(2.6, 1.7, 4.0) * (l / 4.2), "1"], [Vector3(-2.9, 1.6, -3.6) * (l / 4.2), "2"], [Vector3(5.2, 1.0, 0.3) * (l / 4.2), "3"]]
		for q in poses:
			olho.fov = 42.0
			olho.global_position = q[0] + Vector3(0, alto * 0.25, 0)
			olho.look_at(Vector3(0, alto * 0.45, 0))
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://testes/fotos/frota_%s_%s.png" % [t, q[1]])
		# de noite, andando e freando: farol, lanterna e giroflex
		ceu.hora = 21.0
		ceu.atualizar(0.0)
		Carro.noite = 1.0
		c.ligado = true
		c.comando.mover.y = -0.3
		for k in 4:
			CarroMalha.piscar(k * 0.1)
			await get_tree().physics_frame
		olho.global_position = Vector3(-3.4, 1.5, -4.6) * (l / 4.2) + Vector3(0, alto * 0.2, 0)
		olho.look_at(Vector3(0, alto * 0.4, 0))
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://testes/fotos/frota_%s_noite.png" % t)
		ceu.hora = 9.5
		ceu.atualizar(0.0)
		Carro.noite = 0.0
		c.free()
	get_tree().quit()
