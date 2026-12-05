shader_type spatial;
// High-rise of the future city: dark glass/metal facade with randomly lit windows
// and neon bands. The pattern is derived from the world position; the color comes per house
// from the instance color (rgb = light color, a = random value).

#include "noise.gdshaderinc"
#include "detail.gdshaderinc"

uniform vec3 wall_color : source_color = vec3(0.025, 0.03, 0.045);
uniform float window_size = 4.2;
uniform float brightness = 1.25;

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
	float side = 1.0 - step(0.7, an.y);
	vec2 p = (an.x > an.z ? wpos.zy : wpos.xy) / vec2(window_size, window_size * 1.2);
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float seed = floor(tint.a * 97.0);
	float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.22, f.y) * step(f.y, 0.8);
	float lit = step(0.7, hash12(cell + seed));
	float tone = hash12(cell * 1.7 + seed + 3.0);
	// individual floors with a continuous band of light
	float band = step(0.955, hash12(vec2(cell.y, seed))) * step(0.04, f.y) * step(f.y, 0.2);
	vec3 warm = mix(vec3(1.0, 0.82, 0.5), tint.rgb, 0.6) * (0.25 + 0.75 * tone);
	vec3 glow = warm * win * lit + tint.rgb * band * 2.5;
	// In the distance individual windows flicker: blend to the average there.
	float detail = clamp(1.0 - length(fwidth(p)) * 1.1, 0.0, 1.0);
	glow = mix(warm * 0.12 + tint.rgb * 0.05, glow, detail);

	ALBEDO = wall_color * (1.0 + 2.0 * win * detail);
	METALLIC = 0.75;
	ROUGHNESS = mix(0.4, 0.12, win * detail);
	EMISSION = glow * brightness * side;

	// Photographed detail (from the graphics level "Hoch" on, see detail.gdshaderinc).
	if (detail_amount > 0.0) {
		vec3 d_albedo = ALBEDO;
		float d_rough = ROUGHNESS;
		vec3 d_normal;
		photo_detail(wpos, normalize(wnrm), 1.0 - win * detail, d_albedo, d_rough, d_normal);
		ALBEDO = d_albedo;
		ROUGHNESS = d_rough;
		NORMAL = normalize((VIEW_MATRIX * vec4(d_normal, 0.0)).xyz);
	}
}
