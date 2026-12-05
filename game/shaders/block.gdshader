shader_type spatial;
// City house by day: plastered facade with a window grid and a roof.
// The color comes per house from the instance color (rgb = facade, a = random value).

#include "noise.gdshaderinc"
#include "detail.gdshaderinc"

uniform vec2 window_size = vec2(3.4, 3.6);
uniform float glassiness = 0.0;

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 tint;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tint = COLOR;
}

void fragment() {
	vec3 an = abs(wnrm);
	float top = step(0.7, an.y);
	vec2 p = (an.x > an.z ? wpos.zy : wpos.xy) / window_size;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float win = step(0.24, f.x) * step(f.x, 0.76) * step(0.28, f.y) * step(f.y, 0.82);
	win = mix(win, step(0.06, f.x) * step(0.1, f.y), glassiness);
	// In the distance the windows blur into a mid-tone.
	float detail = clamp(1.0 - length(fwidth(p)) * 1.2, 0.0, 1.0);
	float seed = floor(tint.a * 31.0);
	vec3 wall = tint.rgb * (0.92 + 0.12 * hash12(vec2(cell.y, seed)));
	vec3 glass = vec3(0.1, 0.14, 0.2) + 0.22 * hash12(cell + seed);
	vec3 col = mix(wall, glass, win * detail);
	col = mix(col, mix(wall, glass, 0.3 + 0.5 * glassiness), 1.0 - detail);
	vec3 roof = mix(vec3(0.42, 0.2, 0.15), vec3(0.3, 0.3, 0.33), step(0.5, fract(tint.a * 7.0)));
	ALBEDO = mix(col, roof * (0.9 + 0.2 * fbm(wpos.xz * 0.3)), top);
	ROUGHNESS = mix(0.85, 0.15, win * detail * (1.0 - top));
	METALLIC = 0.4 * win * detail * (1.0 - top) * (0.4 + glassiness);

	// Photographed detail (from the graphics level "Hoch" on, see detail.gdshaderinc).
	if (detail_amount > 0.0) {
		vec3 d_albedo = ALBEDO;
		float d_rough = ROUGHNESS;
		vec3 d_normal;
		photo_detail(wpos, normalize(wnrm), (1.0 - top) * (1.0 - win * detail), d_albedo, d_rough, d_normal);
		ALBEDO = d_albedo;
		ROUGHNESS = d_rough;
		NORMAL = normalize((VIEW_MATRIX * vec4(d_normal, 0.0)).xyz);
	}
}
