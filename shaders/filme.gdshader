shader_type canvas_item;
// Acabamento da tela. De dia quase não aparece; "terror" (madrugada) e "medo" (inspetor perto) vão de 0 a 1.
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float medo = 0.0;
uniform float terror = 0.0;

float acaso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	float d = distance(uv, vec2(0.5));
	vec2 sai = (uv - 0.5) * medo * 0.012;
	vec3 c = vec3(texture(tela, uv + sai).r, texture(tela, uv).g, texture(tela, uv - sai).b);
	float cinza = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(cinza), c, 1.06 - terror * 0.35 - medo * 0.25);
	c = mix(c, c * vec3(0.86, 1.0, 0.95), terror * 0.8);
	c += (acaso(floor(FRAGCOORD.xy / 2.0) + fract(TIME) * 91.0) - 0.5) * (0.012 + terror * 0.045 + medo * 0.05);
	c *= 1.0 - smoothstep(0.38 - terror * 0.08 - medo * 0.1, 0.9, d) * (0.18 + terror * 0.4 + medo * 0.3);
	COLOR = vec4(c, 1.0);
}
