shader_type spatial;
// City ground by day: street grid between the blocks of houses, a park (rectangle)
// and a wide avenue along the x axis.

#include "noise.gdshaderinc"
#include "detail.gdshaderinc"

uniform float grid = 70.0;
// Park as a rectangle: min x, min z, max x, max z
uniform vec4 park = vec4(-1150.0, -330.0, -70.0, 330.0);
// Avenue: from x to x, half width
uniform vec3 avenue = vec3(-1150.0, 760.0, 17.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float in_park = smoothstep(park.x - 4.0, park.x + 4.0, p.x) * smoothstep(park.z + 4.0, park.z - 4.0, p.x)
			* smoothstep(park.y - 4.0, park.y + 4.0, p.y) * smoothstep(park.w + 4.0, park.w - 4.0, p.y);
	vec2 g = abs(fract(p / grid) - 0.5) * grid;
	float d = min(g.x, g.y);
	float aa = clamp(fwidth(d), 0.05, 30.0);
	float street = 1.0 - smoothstep(8.0, 8.0 + aa, d);
	float mark = (1.0 - smoothstep(0.25, 0.25 + aa, d)) * step(0.5, fract((g.x < g.y ? p.y : p.x) / 9.0));
	float fine = fbm(p * 0.5);
	vec3 yard = vec3(0.4, 0.39, 0.37) * (0.85 + 0.3 * fine);
	vec3 asphalt = vec3(0.13, 0.135, 0.145) * (0.85 + 0.3 * fine);
	vec3 city = mix(yard, asphalt, street);
	city = mix(city, vec3(0.85), mark * street * clamp(1.0 - aa * 0.3, 0.0, 1.0));

	// Park: meadow with light paths
	float big = fbm(p * 0.01);
	vec3 grass = mix(vec3(0.1, 0.27, 0.07), vec3(0.24, 0.4, 0.12), big) * (0.8 + 0.4 * fine);
	float path = 1.0 - smoothstep(0.012, 0.03, abs(fbm(p * 0.006 + 7.0) - 0.5));
	grass = mix(grass, vec3(0.62, 0.56, 0.42), path * 0.8);
	vec3 col = mix(city, grass, in_park);

	// Avenue
	float on_avenue = step(avenue.x, p.x) * step(p.x, avenue.y);
	float road = (1.0 - smoothstep(avenue.z, avenue.z + 1.0, abs(p.y))) * on_avenue;
	float centre = (1.0 - smoothstep(0.3, 0.6, abs(p.y))) * step(0.4, fract(p.x / 12.0)) * on_avenue;
	col = mix(col, asphalt, road);
	col = mix(col, vec3(0.9), centre * clamp(1.0 - fwidth(p.y) * 0.4, 0.0, 1.0));

	ALBEDO = col;
	ROUGHNESS = 0.9;

	// Photographed detail (from the graphics level "Hoch" on, see detail.gdshaderinc).
	if (detail_amount > 0.0) {
		vec3 d_albedo = ALBEDO;
		float d_rough = ROUGHNESS;
		vec3 d_normal;
		photo_detail_top(wpos, 1.0 - in_park, d_albedo, d_rough, d_normal);
		ALBEDO = d_albedo;
		ROUGHNESS = d_rough;
		NORMAL = normalize((VIEW_MATRIX * vec4(d_normal, 0.0)).xyz);
	}
}
