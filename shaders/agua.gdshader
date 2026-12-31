shader_type spatial;
// Mar, represa, rio e canal. No mar, a altura do fundo diz onde a água é rasa e onde quebra a espuma.

uniform sampler2D onda : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D altura : filter_linear, repeat_disable;
uniform vec2 origem;
uniform vec2 tamanho;
uniform bool tem_fundo = false;
uniform vec3 rasa : source_color = vec3(0.30, 0.62, 0.60);
uniform vec3 funda : source_color = vec3(0.05, 0.24, 0.33);
uniform float corre = 0.0;       // correnteza, em m/s, no sentido do UV
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = corre > 0.0 ? UV - vec2(0.0, TIME * corre) : mundo.xz;
	float longe = length(VERTEX);
	vec2 a = texture(onda, p * 0.045 + TIME * vec2(0.012, 0.007)).xy * 2.0 - 1.0;
	vec2 b = texture(onda, p * 0.17 + TIME * vec2(-0.021, 0.026)).xy * 2.0 - 1.0;
	vec2 c = texture(onda, p * 0.0091 + TIME * vec2(0.0022, -0.0016)).xy * 2.0 - 1.0;
	float calmo = 1.0 - smoothstep(60.0, 900.0, longe) * 0.75;
	vec2 inc = (a * 0.55 + b * 0.35 * (1.0 - smoothstep(10.0, 120.0, longe)) + c * 0.5) * 0.42 * calmo;
	float prof = 6.0;
	float espuma = 0.0;
	if (tem_fundo) {
		vec2 uv = (mundo.xz + origem) / tamanho;
		vec2 dentro = step(vec2(0.0), uv) * step(uv, vec2(1.0));
		prof = mix(9.0, mundo.y - texture(altura, uv).r, dentro.x * dentro.y);
		float n = texture(ruido, mundo.xz * 0.06 + TIME * 0.01).r;
		float n2 = texture(ruido, mundo.xz * 0.33 - TIME * 0.03).r;
		// três ondas que vêm quebrar na areia
		float f = fract(prof * 0.42 + TIME * 0.10 + n * 0.9);
		float crista = smoothstep(0.80, 0.97, f) * (1.0 - smoothstep(0.97, 1.0, f));
		espuma = crista * smoothstep(3.4, 0.4, prof) * smoothstep(0.30, 0.62, n2 + 0.12);
		espuma = max(espuma, smoothstep(0.55 + 0.25 * sin(TIME * 0.6 + n * 9.0), 0.05, prof) * smoothstep(0.18, 0.55, n2 + 0.18));
	}
	vec3 cor = mix(rasa, funda, smoothstep(0.2, 5.5, prof));
	cor *= 0.90 + 0.35 * (a.x + c.y);
	ALBEDO = mix(cor, vec3(0.86, 0.88, 0.86), espuma * 0.92);
	ROUGHNESS = mix(0.10 + 0.18 * smoothstep(80.0, 700.0, longe), 0.9, espuma);
	SPECULAR = 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(inc.x, 1.0, inc.y)), 0.0)).xyz);
}
