shader_type spatial;
render_mode cull_disabled;
// Grashalme (MultiMesh): wiegen sich im Wind, Farbe verlaeuft von der Wurzel zur Spitze.

uniform vec3 root_color : source_color = vec3(0.06, 0.18, 0.04);
uniform vec3 tip_color : source_color = vec3(0.38, 0.6, 0.16);
uniform float wind = 0.3;

varying float blade_height;
varying vec3 tint;

void vertex() {
	blade_height = UV.y;
	tint = COLOR.rgb;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(TIME * 1.5 + wp.x * 0.33 + wp.z * 0.27) * 0.6 + sin(TIME * 3.1 + wp.x * 0.9 - wp.z * 0.6) * 0.25;
	float bend = UV.y * UV.y;
	VERTEX.x += w * wind * bend;
	VERTEX.z += w * wind * 0.5 * bend;
	// Normale nach oben: das Gras wird weich und gleichmaessig beleuchtet.
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = mix(root_color, tip_color, blade_height) * tint;
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	BACKLIGHT = tip_color * 0.35 * blade_height;
}
