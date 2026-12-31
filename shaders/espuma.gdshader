shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Rastro do barco e roda de respingo. UV.x atravessa a faixa, UV.y é a idade (0 = agora, 1 = sumiu).
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float claro = 1.0;
uniform bool roda = false;
instance uniform float some = 0.0;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(ruido, mundo.xz * 0.35).r * 0.6 + texture(ruido, mundo.xz * 1.1 + TIME * 0.02).r * 0.55;
	float forma;
	if (roda) {
		float d = length(UV - 0.5) * 2.0;
		forma = (smoothstep(0.55, 0.88, d) * (1.0 - smoothstep(0.88, 1.0, d)) + 0.5 * smoothstep(0.30, 0.48, d) * (1.0 - smoothstep(0.48, 0.60, d))) * (1.0 - some) * 0.75;
	} else {
		float x = abs(UV.x - 0.5) * 2.0;
		float borda = smoothstep(0.45, 0.85, x) * (1.0 - smoothstep(0.9, 1.0, x));
		float meio = (1.0 - smoothstep(0.0, 0.5, x)) * (1.0 - smoothstep(0.0, 0.45, UV.y));
		forma = max(borda, meio) * (1.0 - UV.y) * COLOR.a;
	}
	ALBEDO = vec3(0.86, 0.90, 0.90) * claro;
	ALPHA = clamp(forma * smoothstep(roda ? 0.42 : 0.32, roda ? 0.80 : 0.72, n + forma * 0.25), 0.0, 0.85);
}
