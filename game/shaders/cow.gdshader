shader_type spatial;
// Cow hide: two colors in large patches. The patches come from noise in space,
// each cow gets its own pattern via "seed".

#include "noise.gdshaderinc"

uniform vec3 color_a : source_color = vec3(0.95, 0.94, 0.9);
uniform vec3 color_b : source_color = vec3(0.06, 0.05, 0.05);
uniform float patches = 0.5;
uniform float seed = 0.0;
uniform float glow = 0.12;

varying vec3 opos;

void vertex() {
	opos = VERTEX;
}

void fragment() {
	float n = fbm3(opos * 0.9 + vec3(seed * 7.3, seed * 3.1, seed));
	float spot = smoothstep(0.48, 0.52, n + (patches - 0.5) * 0.6);
	vec3 col = mix(color_a, color_b, spot) * (0.9 + 0.2 * vnoise3(opos * 6.0));
	ALBEDO = col;
	ROUGHNESS = 0.85;
	// slight self-glow so that the cows can be made out at night too
	EMISSION = col * glow;
}
