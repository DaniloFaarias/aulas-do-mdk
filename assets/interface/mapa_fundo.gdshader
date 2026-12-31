shader_type canvas_item;
render_mode unshaded;
// Terra, água e praças: polígono de cor lisa, com o mesmo recorte redondo do radar.
uniform vec3 circulo = vec3(0.0, 0.0, -1.0);
varying vec2 v_tela;
void vertex() { v_tela = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	if (circulo.z > 0.0 && distance(v_tela, circulo.xy) > circulo.z) { discard; }
}
