shader_type canvas_item;
render_mode unshaded;
// Cada peça do mapa é uma caixa de canto redondo desenhada por conta, e não por imagem: a beirada
// sai lisa em qualquer zoom. Linha de rua é uma caixa com o canto do tamanho da meia largura.
// INSTANCE_CUSTOM = metade da largura, metade da altura, raio do canto (metros) e meia largura mínima (pontos).

uniform float pixel = 0.5;              // metros num pixel da tela de verdade
uniform float ponto = 0.5;              // metros num ponto da interface
uniform vec3 circulo = vec3(0.0, 0.0, -1.0);  // recorte do radar: centro e raio, em pontos

varying flat vec3 v_caixa;
varying vec2 v_em;
varying vec2 v_tela;

void vertex() {
	float cresce = max(0.0, INSTANCE_CUSTOM.w * ponto - INSTANCE_CUSTOM.z);
	v_caixa = INSTANCE_CUSTOM.xyz + (INSTANCE_CUSTOM.w > 0.0 ? cresce : 0.0);
	VERTEX = sign(VERTEX) * (v_caixa.xy + pixel * 1.5);
	v_em = VERTEX;
	v_tela = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 q = abs(v_em) - v_caixa.xy + v_caixa.z;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - v_caixa.z;
	float a = clamp(0.5 - d / pixel, 0.0, 1.0);
	if (circulo.z > 0.0) {
		a *= clamp((circulo.z - distance(v_tela, circulo.xy)) * ponto / pixel + 0.5, 0.0, 1.0);
	}
	COLOR = vec4(COLOR.rgb, COLOR.a * a);
}
