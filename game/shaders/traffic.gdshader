shader_type spatial;
render_mode unshaded, shadows_disabled;
// Fliegender Verkehr: Lichter, die entlang ihrer lokalen z-Achse eine Bahn abfahren.
// INSTANCE_CUSTOM: x = Tempo (Durchlaeufe pro Sekunde), y = Startversatz 0..1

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
