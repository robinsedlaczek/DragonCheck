shader_type spatial;
// Colorful ball / balloon: vertical stripes in three colors around the vertical axis.

uniform vec3 color_a : source_color = vec3(0.95, 0.2, 0.2);
uniform vec3 color_b : source_color = vec3(1.0, 0.85, 0.2);
uniform vec3 color_c : source_color = vec3(0.2, 0.5, 0.95);
uniform float stripes = 6.0;
uniform float glow = 0.0;

varying vec3 opos;

void vertex() {
	opos = VERTEX;
}

void fragment() {
	float a = atan(opos.z, opos.x) / 6.28318 + 0.5;
	float k = mod(floor(a * stripes), 3.0);
	vec3 col = k < 0.5 ? color_a : (k < 1.5 ? color_b : color_c);
	ALBEDO = col;
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	EMISSION = col * glow;
}
