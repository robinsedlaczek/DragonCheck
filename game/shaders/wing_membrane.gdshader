shader_type spatial;
render_mode cull_disabled;
// Wing membrane: leathery, with veins, lets backlight shine through.

#include "noise.gdshaderinc"

uniform vec3 membrane_color : source_color = vec3(0.7, 0.2, 0.1);
uniform vec3 vein_color : source_color = vec3(0.25, 0.03, 0.03);
uniform float translucency = 0.6;
uniform float flutter = 0.05;
// How dirty the dragon is (0..1): white splashes of pigeon droppings.
uniform float soil = 0.0;

void vertex() {
	// COLOR.r = weight for the flutter (trailing edge).
	VERTEX.y += sin(TIME * 9.0 + VERTEX.x * 1.7 + VERTEX.z * 2.3) * flutter * COLOR.r;
}

void fragment() {
	vec2 p = UV * 3.0;
	// Veins: narrow lines along the borders of a distorted cell pattern.
	vec2 warp = vec2(fbm(p * 1.3), fbm(p * 1.3 + 5.2)) * 0.8;
	vec3 cell = voronoi(p * vec2(1.0, 2.4) + warp);
	float vein = 1.0 - smoothstep(0.0, 0.07, cell.y - cell.x);
	float fine = fbm(p * 9.0);
	vec3 col = membrane_color * (0.7 + 0.45 * fine);
	col = mix(col, vein_color, vein * 0.75);
	// darker towards the edge and towards the bones
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.5, COLOR.g));
	float level = mix(0.86, 0.42, soil);
	float splash = smoothstep(level, level + 0.035, fbm(UV * vec2(7.0, 11.0) + 1.9)) * step(0.001, soil);
	col = mix(col, vec3(0.9, 0.9, 0.84) * (0.8 + 0.2 * fine), splash);
	ALBEDO = col;
	ROUGHNESS = 0.55 + 0.25 * fine;
	SPECULAR = 0.35;
	NORMAL = bump_normal(NORMAL, VERTEX, fine * 0.5 - vein * 0.6, 0.015);
	BACKLIGHT = membrane_color * translucency * (1.0 - vein * 0.6);
}
