shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A superfície vista por quem mergulhou: clara em cima da cabeça, escura para longe.
uniform sampler2D onda : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(0.35, 0.62, 0.62);
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = texture(onda, mundo.xz * 0.05 + TIME * vec2(0.013, 0.009)).r;
	float b = texture(onda, mundo.xz * 0.13 - TIME * vec2(0.017, 0.022)).r;
	float brilho = smoothstep(0.30, 0.78, a * 0.45 + b * 0.40 + 0.22 * texture(onda, mundo.xz * 0.41 + TIME * vec2(0.03, -0.02)).r);
	float perto = 1.0 - smoothstep(2.0, 26.0, length(VERTEX));
	ALBEDO = cor * (0.45 + 0.7 * brilho * perto + 0.35 * perto);
	ALPHA = 0.92;
}
