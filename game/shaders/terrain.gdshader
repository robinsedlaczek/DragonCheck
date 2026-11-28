shader_type spatial;
// Gelaende: Gras, Fels, Sand und Schnee werden aus Hoehe und Hangneigung gemischt.

#include "noise.gdshaderinc"

uniform vec3 grass_a : source_color = vec3(0.16, 0.3, 0.07);
uniform vec3 grass_b : source_color = vec3(0.32, 0.4, 0.12);
uniform vec3 rock_a : source_color = vec3(0.34, 0.32, 0.3);
uniform vec3 rock_b : source_color = vec3(0.2, 0.19, 0.18);
uniform vec3 sand : source_color = vec3(0.6, 0.53, 0.38);
uniform vec3 snow : source_color = vec3(0.92, 0.94, 0.97);
uniform float snow_height = 250.0;
uniform float water_level = 0.0;
uniform float rock_bias = 0.0;
// Oberhalb dieser Hoehe ist der Boden immer Fels (z. B. Vulkanhang).
uniform float rock_height = 100000.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope = 1.0 - wnrm.y;
	float big = fbm(wpos.xz * 0.006);
	float mid = fbm(wpos.xz * 0.05);
	float fine = fbm(wpos.xz * 0.6);

	vec3 grass = mix(grass_a, grass_b, big) * (0.75 + 0.5 * mid) * (0.85 + 0.3 * fine);
	// Felder und Wiesen: leicht gelbliche Flecken
	grass = mix(grass, grass * vec3(1.35, 1.2, 0.7), smoothstep(0.55, 0.7, fbm(wpos.xz * 0.012 + 40.0)) * 0.6);
	vec3 rock = mix(rock_a, rock_b, fbm(vec2(wpos.x * 0.03 + wpos.z * 0.02, wpos.y * 0.12))) * (0.7 + 0.6 * fine);

	float rockiness = smoothstep(0.1, 0.3, slope + (mid - 0.5) * 0.14 + rock_bias);
	rockiness = max(rockiness, smoothstep(rock_height - 35.0, rock_height + 35.0, wpos.y + (mid - 0.5) * 60.0));
	vec3 col = mix(grass, rock, rockiness);
	float shore = smoothstep(water_level + 3.5, water_level + 0.4, wpos.y + (mid - 0.5) * 2.0);
	col = mix(col, sand * (0.85 + 0.3 * fine), shore);
	float snowy = smoothstep(snow_height - 40.0, snow_height + 40.0, wpos.y + (big - 0.5) * 120.0) * (1.0 - rockiness * 0.55);
	col = mix(col, snow, snowy);

	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.6, snowy);
	SPECULAR = 0.25;
	NORMAL = bump_normal(NORMAL, VERTEX, mix(fine * 0.4, fine * 1.3 + mid, rockiness), 0.35);
}
