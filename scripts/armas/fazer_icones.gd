extends Node3D
## Tira a foto de lado de cada arma e guarda em assets/armas/icones. Só para refazer as figuras:
## xvfb-run -a godot --path . --rendering-driver opengl3 res://scripts/armas/fazer_icones.tscn

func _ready() -> void:
	Armas.carregar()
	DirAccess.make_dir_recursive_absolute("res://assets/armas/icones")
	var v := SubViewport.new()
	v.size = Vector2i(512, 280)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color(0, 0, 0, 0)
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color(0.9, 0.95, 1.0)
	w.environment.ambient_light_energy = 1.1
	v.add_child(w)
	for g in [[Vector3(-0.7, 0.4, 0), 2.6], [Vector3(-0.2, -0.9, 0), 1.2]]:
		var l := DirectionalLight3D.new()
		l.rotation = g[0]
		l.light_energy = g[1]
		v.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for id in Armas.ordem:
		var n := ArmaModelo.no(id)
		v.add_child(n)
		n.rotation.y = {"estilingue": 0.9, "extintor": -0.5, "fedor": -PI / 2, "taco": 0.0}.get(id, 0.0)
		if id == "taco":
			n.rotation.z = 0.35
		var cx: AABB = n.transform * n.mesh.get_aabb()
		cam.position = cx.get_center() + Vector3(0, 0, 3)
		cam.size = maxf(cx.size.y, cx.size.x * 280.0 / 512.0) * 1.08
		for k in 4:
			await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		im.resize(256, 140, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://assets/armas/icones/%s.png" % id)
		n.free()
	get_tree().quit()
