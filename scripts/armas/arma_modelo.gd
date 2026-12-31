class_name ArmaModelo
extends RefCounted
## As malhas de assets/armas, com material nosso. Cano para +X, alto para +Y, mão na origem.
## Quem refaz os arquivos é assets/armas/fazer_modelos.py.

const COM_FOTO := ["taco", "extintor", "maleta"]   ## os outros trazem a cor no vértice

static var _cache := {}

static func malha(nome: String) -> Mesh:
	if not _cache.has(nome):
		var cena: Node = (load("res://assets/armas/modelos/%s.glb" % nome) as PackedScene).instantiate()
		var m: Mesh = (cena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.duplicate()
		cena.free()
		m.surface_set_material(0, _material(nome))
		_cache[nome] = m
	return _cache[nome]

static func _material(nome: String) -> StandardMaterial3D:
	var chave := "material " + (nome if nome in COM_FOTO else "tinta")
	if not _cache.has(chave):
		var m := StandardMaterial3D.new()
		m.roughness = 0.42
		m.metallic_specular = 0.6
		if nome in COM_FOTO:
			m.albedo_texture = load("res://assets/armas/modelos/%s.jpg" % nome)
			m.roughness = {"taco": 0.6, "extintor": 0.35}.get(nome, 0.7)
			if nome == "maleta":
				m.normal_enabled = true
				m.normal_texture = load("res://assets/armas/modelos/maleta_n.jpg")
		else:
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = false
		_cache[chave] = m
	return _cache[chave]

static func no(nome: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malha(nome)
	return n

static func peca(nome: String) -> Node3D:
	## Peça inteira do Poly Haven, como veio.
	return (load("res://assets/armas/pecas/%s/%s.gltf" % [nome, nome]) as PackedScene).instantiate()

static func icone(id: String) -> Texture2D:
	return load("res://assets/armas/icones/%s.png" % id)
