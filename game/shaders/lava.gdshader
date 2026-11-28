shader_type spatial;
// Lava: gluehende, langsam fliessende Masse mit dunklen, erkalteten Schollen.

#include "noise.gdshaderinc"

uniform float flow_speed = 0.06;
uniform float scale = 0.05;
uniform float energy = 5.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * scale;
	vec2 warp = vec2(fbm(p + TIME * flow_speed), fbm(p + 4.7 - TIME * flow_speed * 0.7));
	float n = fbm(p * 1.7 + warp * 1.6);
	vec3 cell = voronoi(p * 2.2 + warp);
	float crust = smoothstep(0.42, 0.62, n) * smoothstep(0.04, 0.18, cell.y - cell.x);
	vec3 hot = mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.85, 0.3), smoothstep(0.2, 0.75, 1.0 - n));
	ALBEDO = mix(hot * 0.3, vec3(0.05, 0.04, 0.04), crust);
	ROUGHNESS = mix(0.4, 0.95, crust);
	EMISSION = hot * energy * (1.0 - crust * 0.96) * (0.8 + 0.2 * sin(TIME * 1.7 + n * 12.0));
}
