shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Gaivota que bate asa e peixe que abana o rabo. COLOR é a cor da peça; UV.x é quanto ela balança.
uniform bool peixe = false;
instance uniform float fase = 0.0;
void vertex() {
	float t = TIME * (peixe ? 7.0 : 5.0) + fase + INSTANCE_CUSTOM.x * 40.0;
	if (peixe) {
		VERTEX.x += sin(t + VERTEX.z * 9.0) * 0.05 * UV.x;
	} else {
		float plana = smoothstep(-0.2, 0.4, sin(TIME * 0.35 + INSTANCE_CUSTOM.x * 20.0));
		VERTEX.y += (sin(t) * 0.30 * plana + 0.10) * UV.x * abs(VERTEX.x) * 1.6;
	}
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
}
