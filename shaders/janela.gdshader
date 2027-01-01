shader_type spatial;
// Vidro das janelas da cidade nova. Cada janela sorteia (pelo número dela na malha múltipla) o que tem atrás:
// cortina de pano, persiana, quarto escuro ou papelão. Por cima vai o reflexo do céu, mais forte de lado.
// "acesa": a janela tem luz dentro; à noite ela brilha, com a cor da lâmpada de cada casa (e a TV piscando).
// O UV vai de 0 a 1 no vidro todo, com v = 0 em cima.

uniform float noite = 0.0;
uniform bool acesa = false;

varying float qual;
varying float qual2;

float h1(float x) { return fract(sin(x * 91.3458) * 47453.5453); }

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = float(INSTANCE_ID) * 1.618 + dot(floor(o.xz), vec2(0.1371, 0.2917));
	qual = h1(s);
	qual2 = h1(s + 17.0);
}

vec3 atras(vec2 uv, out float pano) {
	// o que se vê dentro, sem luz: cor e quanto é pano (que deixa a luz passar tingida)
	pano = 0.0;
	vec3 fundo = vec3(0.035, 0.04, 0.045) * (1.0 - uv.y * 0.4);
	if (qual < 0.38) {  // cortina de pano, aberta no meio
		float abre = 0.18 + qual2 * 0.3;
		float x = abs(uv.x - 0.5) * 2.0;
		if (x > abre) {
			vec3 c = mix(vec3(0.78, 0.70, 0.55), vec3(0.62, 0.68, 0.78), step(0.5, qual2));
			c = mix(c, vec3(0.80, 0.52, 0.56), step(0.8, qual2));
			float dobra = 0.72 + 0.28 * sin(uv.x * 70.0 + qual * 10.0);
			pano = 1.0;
			return c * dobra * 0.32;
		}
	} else if (qual < 0.62) {  // persiana, meio levantada
		float ate = 0.35 + qual2 * 0.65;
		if (uv.y < ate) {
			float r = 0.75 + 0.25 * smoothstep(0.3, 0.7, fract(uv.y * 22.0));
			pano = 0.7;
			return vec3(0.62, 0.61, 0.56) * r * 0.36;
		}
	} else if (qual < 0.70) {  // papelão e jornal colado por dentro
		pano = 0.25;
		return vec3(0.40, 0.31, 0.20) * (0.8 + 0.2 * sin(uv.x * 9.0 + uv.y * 4.0)) * 0.35;
	}
	// quarto sem cortina: um móvel escuro embaixo, o forro um tico mais claro
	fundo += vec3(0.02) * step(uv.y, 0.15);
	return fundo * (uv.y > 0.7 ? 0.6 : 1.0);
}

void fragment() {
	vec2 uv = UV;
	float pano;
	vec3 dentro = atras(uv, pano) * (1.0 - 0.6 * noite);  // de noite, sem luz dentro, quase nada se vê
	// reflexo: céu de mentira visto pelo vidro
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 ceu_dia = mix(vec3(0.42, 0.44, 0.44), vec3(0.58, 0.70, 0.84), clamp(r.y * 2.5, 0.0, 1.0));
	ceu_dia = mix(vec3(0.16, 0.15, 0.13), ceu_dia, smoothstep(-0.12, 0.05, r.y));  // embaixo, a rua
	vec3 ceu = mix(ceu_dia, vec3(0.03, 0.04, 0.07), noite);
	float risco = smoothstep(0.02, 0.0, abs(uv.x + uv.y * 0.6 - 0.55 - qual2 * 0.3)) * 0.5;  // listra de brilho
	vec3 refl = ceu * (0.22 + 0.7 * fres + risco * (1.0 - noite));
	float poeira = smoothstep(0.55, 1.0, uv.y) * 0.08 + smoothstep(0.35, 0.5, abs(uv.x - 0.5)) * 0.04;
	ALBEDO = dentro + vec3(0.30, 0.28, 0.24) * poeira;
	ROUGHNESS = 0.06 + poeira;
	SPECULAR = 0.9;
	METALLIC = 0.0;
	vec3 luz = vec3(0.0);
	if (acesa) {
		vec3 lamp = vec3(1.0, 0.72, 0.38);                                   // amarela
		lamp = mix(lamp, vec3(0.92, 0.95, 1.0), step(0.55, qual2));          // branca
		lamp = mix(lamp, vec3(0.75, 1.0, 0.85), step(0.85, qual2));          // fluorescente velha
		float forca = 0.8 + 0.4 * h1(qual * 7.0);
		if (qual2 > 0.93) {  // só a TV ligada
			lamp = vec3(0.45, 0.6, 1.0);
			forca = 0.5 + 0.35 * sin(TIME * 7.0 + qual * 30.0) * sin(TIME * 2.3);
		}
		vec3 sala = lamp * (0.55 + 0.45 * (1.0 - uv.y)) * forca;            // mais claro perto do forro
		vec3 por_pano = lamp * forca * (atras(uv, pano) * 2.2 + 0.18);
		luz = mix(sala, por_pano, pano) * noite * 1.4;
	}
	EMISSION = refl + luz;
}
