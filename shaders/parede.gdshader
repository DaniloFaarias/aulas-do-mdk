shader_type spatial;
// Parede, piso e telhado da cidade nova. A cor vem no vértice (em sRGB); o alfa dela é a altura do chão,
// de 0 a 1, que é por onde a parede suja. O UV vem em metros.

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float escala = 0.4;
uniform vec3 media = vec3(1.0);   // cor média da textura: com ela, a tinta do vértice sai exata
uniform float fundo = 0.8;        // força do relevo
uniform float aspero = 0.94;
uniform float suja = 1.0;
uniform float viva = 1.0;         // saturação
uniform float molhado = 0.0;      // chuva no chão: 0 seco, 1 encharcado
varying vec3 tinta;

void vertex() {
	tinta = pow(COLOR.rgb, vec3(2.2)) / pow(media, vec3(2.2));
}

void fragment() {
	vec2 uv = UV * escala;
	vec3 c = texture(tex, uv).rgb * tinta;
	float n = texture(ruido, UV * 0.11).r;
	float risco = texture(ruido, UV * vec2(0.55, 0.05)).r;
	float pe = 1.0 - smoothstep(0.0, 0.30, COLOR.a + (n - 0.5) * 0.22);
	c *= mix(vec3(1.0), vec3(0.58, 0.50, 0.42), pe * 0.85 * suja);
	c *= mix(1.0, 0.70 + 0.55 * mix(n, risco, 0.6), suja);
	ALBEDO = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, viva);
	float poca = molhado * smoothstep(0.35, 0.65, texture(ruido, UV * 0.035).r);  // empoça em manchas
	ALBEDO *= 1.0 - 0.38 * molhado - 0.12 * poca;
	ROUGHNESS = mix(mix(aspero, 0.42, molhado), 0.08, poca);
	SPECULAR = mix(0.25, 0.6, molhado);
	// base do relevo tirada do próprio UV: assim a malha não precisa guardar tangente
	vec3 a = dFdx(VERTEX), b = dFdy(VERTEX);
	vec2 p = dFdx(UV), q = dFdy(UV);
	vec3 t = a * q.y - b * p.y;
	vec3 s = b * p.x - a * q.x;
	float m = inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-12));
	float lado = sign(p.x * q.y - p.y * q.x);
	vec3 r = texture(relevo, uv).xyz * 2.0 - 1.0;
	r.z = sqrt(max(0.0, 1.0 - dot(r.xy, r.xy)));
	NORMAL = normalize(t * m * lado * r.x * fundo * (1.0 - poca * 0.9) - s * m * lado * r.y * fundo * (1.0 - poca * 0.9) + NORMAL * r.z);
}
