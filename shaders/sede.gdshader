shader_type canvas_item;
// A sede: a beirada da tela seca, racha e fica cor de barro. "sede" vai de 0 a 1.
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float sede = 0.0;

vec2 acaso2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }

float racha(vec2 p) {
	vec2 c = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float d = length(o + acaso2(c + o) - f);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return 1.0 - smoothstep(0.015, 0.075, b - a);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(tela, uv).rgb;
	float d = distance(uv, vec2(0.5)) * 1.35;
	float beira = smoothstep(1.02 - sede * 0.55, 1.05, d);
	float cinza = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(cinza) * vec3(1.16, 0.98, 0.74), sede * 0.55);
	float r = racha(uv * vec2(16.0, 9.0)) * beira;
	c = mix(c, c * vec3(0.80, 0.62, 0.42) + vec3(0.05, 0.03, 0.01), beira * 0.75);
	c *= 1.0 - r * 0.75 * smoothstep(0.35, 0.9, sede);
	COLOR = vec4(c, 1.0);
}
