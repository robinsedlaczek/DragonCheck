shader_type spatial;
render_mode cull_disabled;
// Bird: the wings (everything away from the body center) flap up and down.
// The color comes from the vertex color.

uniform float phase = 0.0;
uniform float flap_speed = 9.0;

void vertex() {
	float w = abs(VERTEX.x);
	VERTEX.y += (sin(TIME * flap_speed + phase) * 0.6 + 0.1) * w;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
}
