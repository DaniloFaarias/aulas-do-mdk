shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Capim com vento. A cor vem no vértice; o alfa dela diz quanto a ponta balança.

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.27) * 0.6 + sin(TIME * 3.9 + w.x * 1.3) * 0.25;
	VERTEX.xz += vec2(0.055, 0.035) * s * COLOR.a * COLOR.a;
	float longe = distance(w, CAMERA_POSITION_WORLD);
	VERTEX.y *= 1.0 - smoothstep(38.0, 56.0, longe);  // baixa aos poucos em vez de sumir
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
