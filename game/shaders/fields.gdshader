shader_type spatial;
// Field landscape in winter: a patchwork of plowed fields, winter crops and hoarfrost.
// Each field has its own color and furrow direction.

#include "noise.gdshaderinc"
#include "detail.gdshaderinc"

uniform float field_size = 190.0;
uniform float frost = 0.45;
uniform float brightness = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 cell = voronoi(p / field_size + vec2(fbm(p * 0.002), fbm(p * 0.002 + 9.0)) * 0.6);
	float id = cell.z;
	float border = smoothstep(0.0, 0.035, cell.y - cell.x);
	// Field type by random value: plowed field, winter crop, stubble field, meadow
	vec3 earth = vec3(0.2, 0.15, 0.11);
	vec3 crop = vec3(0.14, 0.3, 0.12);
	vec3 stubble = vec3(0.42, 0.36, 0.2);
	vec3 meadow = vec3(0.17, 0.27, 0.1);
	vec3 col = id < 0.3 ? earth : (id < 0.55 ? crop : (id < 0.75 ? stubble : meadow));
	// Furrows in a random direction
	float ang = id * 6.2831;
	float furrow = sin(dot(p, vec2(cos(ang), sin(ang))) * 1.4);
	float far_fade = clamp(1.0 - fwidth(p.x) * 0.25, 0.0, 1.0);
	col *= 1.0 + 0.16 * furrow * far_fade * step(id, 0.75);
	// Hedges and field paths at the borders
	col = mix(vec3(0.07, 0.11, 0.06), col, border);
	// Hoarfrost and patches of snow
	float rime = smoothstep(0.5, 0.75, fbm(p * 0.02 + id * 17.0) + frost * 0.5 - 0.25);
	col = mix(col, vec3(0.78, 0.84, 0.92), rime * 0.7);
	ALBEDO = col * brightness * (0.85 + 0.3 * fbm(p * 0.4));
	ROUGHNESS = mix(0.95, 0.6, rime);

	// Photographed detail (from the graphics level "Hoch" on, see detail.gdshaderinc).
	if (detail_amount > 0.0) {
		vec3 d_albedo = ALBEDO;
		float d_rough = ROUGHNESS;
		vec3 d_normal;
		photo_detail_top(wpos, 1.0 - 0.7 * rime, d_albedo, d_rough, d_normal);
		ALBEDO = d_albedo;
		ROUGHNESS = d_rough;
		NORMAL = normalize((VIEW_MATRIX * vec4(d_normal, 0.0)).xyz);
	}
}
