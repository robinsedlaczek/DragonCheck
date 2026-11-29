shader_type spatial;
render_mode unshaded, shadows_disabled;
// Flying traffic: lights that travel a path along their local z axis.
// INSTANCE_CUSTOM: x = speed (cycles per second), y = start offset 0..1

uniform float lane_length = 3000.0;

varying vec3 tint;

void vertex() {
	float t = fract(TIME * INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y);
	VERTEX.z += (t - 0.5) * lane_length;
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = tint * 5.0;
}
