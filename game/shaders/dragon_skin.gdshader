shader_type spatial;
// Dragon skin with procedural scales.
// Vertex color: r = weight of the tail movement, g = belly plates on/off.

#include "noise.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.6, 0.08, 0.06);
uniform vec3 belly_color : source_color = vec3(0.85, 0.6, 0.35);
uniform vec3 dark_color : source_color = vec3(0.2, 0.02, 0.02);
uniform float scales_around = 36.0;
uniform float scales_along = 9.5;
uniform float scale_strength = 1.0;
uniform float gloss = 0.5;
uniform float metal = 0.15;
uniform float sway_amp = 0.25;
uniform float sway_speed = 2.2;
// How dirty the dragon is (0..1): white splashes of pigeon droppings on what faces up.
uniform float soil = 0.0;

varying float belly_flag;
varying float faces_up;

void vertex() {
	float w = COLOR.r * COLOR.r;
	VERTEX.x += sin(TIME * sway_speed - VERTEX.z * 0.9) * sway_amp * w;
	VERTEX.y += cos(TIME * sway_speed * 0.6 - VERTEX.z * 0.7) * sway_amp * 0.3 * w;
	belly_flag = COLOR.g;
	faces_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	// Scales: staggered cells in the unwrapped surface of the body.
	vec2 p = vec2(UV.x * scales_around, UV.y * scales_along);
	vec3 cell = voronoi(p);
	float edge = smoothstep(0.02, 0.22, cell.y - cell.x);
	float dome = (1.0 - smoothstep(0.0, 0.75, cell.x)) * edge;

	// Belly: light transverse plates on the underside (u = 0.75).
	float belly = belly_flag * smoothstep(0.17, 0.09, abs(UV.x - 0.75));
	float plate = fract(UV.y * 4.2);
	float plate_edge = smoothstep(0.0, 0.1, plate) * smoothstep(1.0, 0.86, plate);
	float plate_dome = plate_edge * (0.6 + 0.4 * sin(plate * 3.14159));

	// Back slightly darker, large-scale color variation.
	float back = smoothstep(0.2, 0.0, abs(UV.x - 0.25));
	float blotch = fbm(vec2(UV.x * 5.0, UV.y * 0.9));
	vec3 col = base_color * (0.8 + 0.3 * cell.z + 0.3 * blotch);
	col = mix(col, dark_color, back * 0.55 * belly_flag);
	col = mix(mix(dark_color, base_color, 0.35), col, mix(1.0, edge, 0.6 * scale_strength));
	vec3 bcol = belly_color * (0.85 + 0.25 * plate_dome) * mix(0.55, 1.0, plate_edge);
	col = mix(col, bcol, belly);

	float height = mix(dome * scale_strength, plate_dome, belly);
	NORMAL = bump_normal(NORMAL, VERTEX, height, 0.05 * mix(scale_strength, 1.0, belly));

	// Droppings: splashes with short runs, more and larger the dirtier the dragon is.
	float level = mix(0.86, 0.4, soil);
	float splash = smoothstep(level, level + 0.035, fbm(vec2(UV.x * 16.0, UV.y * 6.0) + 3.7))
			* step(0.001, soil) * smoothstep(-0.1, 0.45, faces_up);
	col = mix(col, vec3(0.9, 0.9, 0.84) * (0.8 + 0.2 * blotch), splash);

	ALBEDO = col;
	ROUGHNESS = mix(clamp(mix(0.75, 0.75 - gloss * 0.55, mix(dome, plate_dome, belly)), 0.08, 1.0), 0.7, splash);
	METALLIC = metal * (1.0 - belly) * (1.0 - splash);
	SPECULAR = 0.6;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
