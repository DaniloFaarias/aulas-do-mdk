shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Cilindro das missões: forte no chão, some para cima.
uniform vec4 cor : source_color = vec4(1.0, 0.85, 0.3, 1.0);
varying float altura;
void vertex() { altura = VERTEX.y / 1.7 + 0.5; }
void fragment() {
	ALBEDO = cor.rgb;
	ALPHA = pow(1.0 - clamp(altura, 0.0, 1.0), 1.7) * (0.55 + 0.12 * sin(TIME * 4.0));
}
