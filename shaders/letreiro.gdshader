shader_type spatial;
render_mode cull_disabled;
// Letreiros, placas, cartazes e pichações: tudo numa folha só (assets/predios/letreiros.png).
// A cor vem no vértice. O alfa dela diz quanto a placa acende à noite: 1 = não acende (papel, tinta),
// 0 = acende inteira (caixa de luz, neon). "noite" a cidade muda a cada quadro.

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float noite = 0.0;
uniform float claro = 1.0;        // quanto da luz do céu chega (dentro dos lugares é menos)
uniform float aspero = 0.8;

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * pow(COLOR.rgb, vec3(2.2));  // a cor do vértice vem em sRGB
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = aspero;
	SPECULAR = 0.3;
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
	float acende = (1.0 - COLOR.a) * noite;
	// o neon tem fundo escuro: só o tubo, que é claro, brilha
	float claro_ = max(max(c.r, c.g), c.b);
	EMISSION = c.rgb * acende * (0.35 + 1.6 * smoothstep(0.35, 0.8, claro_));
}
