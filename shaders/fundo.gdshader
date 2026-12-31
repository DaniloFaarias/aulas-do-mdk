shader_type spatial;
render_mode cull_disabled;
// Cidade e mata do horizonte: sempre de pé, e só aparecem para lá do que os ladrilhos mostram.

uniform float some = 520.0;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (distance(mundo.xz, CAMERA_POSITION_WORLD.xz) < some) {
		discard;
	}
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
