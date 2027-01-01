class_name Janelas
extends RefCounted
## O vidro das janelas da cidade nova (shaders/janela.gdshader): cortina, persiana ou quarto escuro atrás,
## o céu refletido e, nas acesas, a luz de dentro à noite. Dois materiais para a cidade toda.

static var vidro: ShaderMaterial
static var acesa: ShaderMaterial

static func preparar() -> void:
	if vidro:
		return
	var sh: Shader = load("res://shaders/janela.gdshader")
	vidro = ShaderMaterial.new()
	vidro.shader = sh
	acesa = ShaderMaterial.new()
	acesa.shader = sh
	acesa.set_shader_parameter("acesa", true)

static func noite(k: float) -> void:
	if vidro:
		vidro.set_shader_parameter("noite", k)
		acesa.set_shader_parameter("noite", k)
