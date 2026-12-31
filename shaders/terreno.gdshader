shader_type spatial;
// O chão da região: capim verde e seco, terra batida, cimento, areia e pedra. O que cobre cada lugar vem de
// chao.png (vermelho = terra, verde = cimento, azul = areia); a pedra aparece onde é íngreme.

uniform sampler2D chao : filter_linear_mipmap;
uniform sampler2D capim : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D seco : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D areia : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimento : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec2 origem;
uniform vec2 tamanho;
uniform float mar = -7.0;
uniform float some = 0.0;    // no pano de fundo: apaga o que está mais perto que isto
varying vec3 mundo;
varying vec3 vira;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vira = NORMAL;
}

void fragment() {
	if (some > 0.0 && distance(mundo.xz, CAMERA_POSITION_WORLD.xz) < some) {
		discard;
	}
	vec2 p = mundo.xz;
	vec3 m = texture(chao, (p + origem) / tamanho).rgb;
	float g = texture(ruido, p * 0.006).r;
	float f = texture(ruido, p * 0.045).r;
	float d = texture(ruido, p * 0.31).r;
	vec3 mato = mix(texture(capim, p * 0.23).rgb, texture(seco, p * 0.19).rgb * vec3(0.92, 0.98, 0.80), smoothstep(0.42, 0.68, g * 0.65 + f * 0.35));
	mato *= mix(1.0, 0.72, smoothstep(6.0, 22.0, mundo.y));       // mata fechada: chão escuro
	float t = smoothstep(0.30, 0.62, m.r + (f - 0.5) * 0.45 + (d - 0.5) * 0.35);
	vec3 c = mix(mato, texture(terra, p * 0.22).rgb * (0.80 + 0.45 * f), t);
	c = mix(c, texture(cimento, p * 0.28).rgb * vec3(0.92, 0.89, 0.83) * (0.75 + 0.4 * f), smoothstep(0.42, 0.52, m.g + (d - 0.5) * 0.25));
	float ar = smoothstep(0.35, 0.60, m.b + (f - 0.5) * 0.30);
	c = mix(c, texture(areia, p * 0.17).rgb * (0.90 + 0.22 * g), ar);
	vec3 n = normalize(vira);
	vec2 lado = abs(n.x) > abs(n.z) ? mundo.zy : mundo.xy;
	c = mix(c, texture(pedra, lado * 0.11).rgb * (0.75 + 0.5 * f), smoothstep(0.80, 0.68, n.y + (f - 0.5) * 0.14) * (1.0 - ar));
	c *= mix(0.58, 1.0, smoothstep(mar + 0.1, mar + 0.9, mundo.y + (f - 0.5) * 0.5));   // areia molhada
	c *= 0.86 + 0.28 * g;
	ALBEDO = c;
	ROUGHNESS = mix(0.45, 0.97, smoothstep(mar, mar + 0.8, mundo.y));
	SPECULAR = 0.2;
	vec3 r = texture(relevo, p * 0.22).xyz * 2.0 - 1.0;
	float perto = 1.0 - smoothstep(20.0, 90.0, length(VERTEX));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + vec3(r.x, 0.0, -r.y) * 0.8 * perto), 0.0)).xyz);
}
