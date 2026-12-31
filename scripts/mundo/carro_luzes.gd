class_name CarroLuzes
extends RefCounted
## Farol, lanterna, freio e ré. Fora o carro do jogador, que tem luz de verdade, tudo é material aceso
## e um facho pintado no chão: vinte carros à noite custam quase nada.

static var _chao: ShaderMaterial
static var _fachos := {}        ## modelo -> malha

var farol := false
var freio := false
var re := false
var facho: MeshInstance3D
var _luz: MeshInstance3D
var _carro: Carro
var _estado := -1

func _init(c: Carro, casco: Node3D) -> void:
	_carro = c
	_luz = casco.get_node_or_null("luz")

func atualizar(c: Comando, spot: bool) -> void:
	var liga := _carro.ligado
	farol = liga and (Carro.noite > 0.4 or spot)
	re = liga and _carro.velocidade < -0.3
	# no semáforo o trânsito fica com o pé no freio
	freio = liga and (c.freio_mao or c.mover.y < -0.15 and _carro.velocidade > 0.5 or not _carro.motorista and absf(_carro.velocidade) < 0.4 and c.mover.y <= 0.0)
	var agora := int(farol) + 2 * int(freio) + 4 * int(re) + 8 * int(spot)
	if agora == _estado:
		return
	_estado = agora
	if _luz:
		_luz.visible = farol or freio or re
		_luz.material_override = CarroMalha.luz(1.0 if farol else 0.0, 1.0 if freio else (0.5 if farol else 0.0), 1.0 if re else 0.0)
	var quer := farol and not spot and Carro.noite > 0.4
	if quer and not facho:
		facho = _novo_facho()
	if facho:
		facho.visible = quer

func _novo_facho() -> MeshInstance3D:
	## Mancha clara no chão à frente, vermelha atrás, e um clarão em volta de cada farol.
	var d := _carro.dados
	if not _chao:
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float k = clamp(1.0 - dot(p, p), 0.0, 1.0);
	float longe = clamp(1.0 - length(VERTEX) / 90.0, 0.0, 1.0);
	ALBEDO = COLOR.rgb * k * k * longe;
}"""
		_chao = ShaderMaterial.new()
		_chao.shader = s
	if not _fachos.has(d.modelo):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var folha := func(p: Vector3, x: Vector3, y: Vector3, cor: Color) -> void:
			for v in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				st.set_color(cor)
				st.set_uv(Vector2(v[0], v[1]) * 0.5 + Vector2(0.5, 0.5))
				st.add_vertex(p + x * v[0] + y * v[1])
		var f: Array = d.farol
		folha.call(Vector3(0, 0.05, f[2] - 5.2), Vector3(1.0 + f[0] * 1.6, 0, 0), Vector3(0, 0, 5.4), Color(0.34, 0.31, 0.22))
		folha.call(Vector3(0, 0.05, d.get("meio", 0.0) + d.L / 2 + 0.9), Vector3(1.1, 0, 0), Vector3(0, 0, 1.1), Color(0.16, 0.012, 0.008))
		for x in ([0.0] if d.has("moto") else [-f[0], f[0]]):
			folha.call(Vector3(x, f[1], f[2] - 0.06), Vector3(0.42, 0, 0), Vector3(0, 0.42, 0), Color(0.55, 0.50, 0.38))
		_fachos[d.modelo] = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _fachos[d.modelo]
	m.material_override = _chao
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 95.0
	_carro.add_child(m)
	return m
