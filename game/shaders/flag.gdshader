shader_type spatial;
render_mode cull_disabled;
// Waving flag / banner. UV.x = distance from the pole (0..1), where the cloth is held.

uniform vec3 color_a : source_color = vec3(0.7, 0.08, 0.06);
uniform vec3 color_b : source_color = vec3(0.95, 0.75, 0.2);
uniform float wave = 0.5;
uniform float stripes = 0.0;

void vertex() {
	float w = UV.x;
	float phase = TIME * 4.0 - UV.x * 6.0 + UV.y * 1.5 + MODEL_MATRIX[3].x * 0.1;
	VERTEX += NORMAL * sin(phase) * wave * w;
}

void fragment() {
	float band = stripes > 0.5 ? step(0.5, fract(UV.y * 3.0)) : smoothstep(0.42, 0.44, abs(UV.y - 0.5) * 2.0 + 0.0);
	// Checkerboard for the finish flag
	if (stripes > 1.5) {
		band = mod(floor(UV.x * 8.0) + floor(UV.y * 3.0), 2.0);
	}
	ALBEDO = mix(color_a, color_b, band);
	ROUGHNESS = 0.9;
	BACKLIGHT = ALBEDO * 0.4;
}
