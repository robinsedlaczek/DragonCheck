shader_type spatial;
// Ground of the future city: dark plates, streets in a grid with glowing guide lines.

#include "noise.gdshaderinc"
#include "detail.gdshaderinc"

uniform float grid = 85.0;
uniform vec3 line_color : source_color = vec3(0.1, 0.8, 1.0);
uniform vec3 accent_color : source_color = vec3(1.0, 0.25, 0.8);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	// Distance to the nearest street center (streets lie between the houses)
	vec2 g = abs(fract(p / grid) - 0.5) * grid;
	float d = min(g.x, g.y);
	float aa = clamp(fwidth(d), 0.02, 40.0);
	float street = 1.0 - smoothstep(9.0, 9.0 + aa, d);
	float center = 1.0 - smoothstep(0.35, 0.35 + aa, d);
	float edge = 1.0 - smoothstep(0.0, aa, abs(d - 9.0) - 0.2);
	vec2 plate = floor(p / 6.0);
	float tone = hash12(plate);
	float pulse = 0.6 + 0.4 * sin(TIME * 1.5 + (p.x + p.y) * 0.02);
	float far_fade = clamp(1.0 - aa * 0.12, 0.0, 1.0);

	ALBEDO = mix(vec3(0.018, 0.02, 0.03), vec3(0.035, 0.04, 0.055), tone) * mix(1.0, 0.6, street);
	METALLIC = 0.6;
	ROUGHNESS = mix(0.5, 0.25, street);
	vec3 glow = line_color * center * 3.0 * pulse + accent_color * edge * 0.8;
	// scattered glowing ground plates
	glow += mix(line_color, accent_color, hash12(plate + 9.0)) * step(0.992, tone) * (1.0 - street) * 2.0;
	EMISSION = glow * far_fade + line_color * 0.012;

	// Photographed detail (from the graphics level "Hoch" on, see detail.gdshaderinc).
	if (detail_amount > 0.0) {
		vec3 d_albedo = ALBEDO;
		float d_rough = ROUGHNESS;
		vec3 d_normal;
		photo_detail_top(wpos, 1.0, d_albedo, d_rough, d_normal);
		ALBEDO = d_albedo;
		ROUGHNESS = d_rough;
		NORMAL = normalize((VIEW_MATRIX * vec4(d_normal, 0.0)).xyz);
	}
}
