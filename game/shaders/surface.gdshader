shader_type spatial;
// Procedural building materials without textures. Patterns are computed from the object position
// (projection along the strongest normal axis), so no clean UVs are needed.
// mode: 0 noise, 1 masonry, 2 wooden planks, 3 roof shingles, 4 rock, 5 half-timbering/plaster, 6 straw

#include "noise.gdshaderinc"

uniform int mode = 0;
uniform vec3 color_a : source_color = vec3(0.5);
uniform vec3 color_b : source_color = vec3(0.3);
uniform float scale = 1.0;
uniform float roughness = 0.85;

varying vec3 opos;
varying vec3 onrm;

void vertex() {
	opos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	onrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(onrm);
	vec2 p;
	if (an.y > an.x && an.y > an.z) {
		p = opos.xz;
	} else if (an.x > an.z) {
		p = opos.zy;
	} else {
		p = opos.xy;
	}
	p *= scale;
	vec3 col = color_a;
	float height = 0.0;
	float rough = roughness;
	float grain = fbm(p * 6.0);

	if (mode == 1) {
		// Masonry: staggered blocks with joints
		vec2 q = p * vec2(0.7, 1.4);
		float row = floor(q.y);
		q.x += mod(row, 2.0) * 0.5;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float joint = smoothstep(0.0, 0.07, f.x) * smoothstep(1.0, 0.93, f.x)
				* smoothstep(0.0, 0.12, f.y) * smoothstep(1.0, 0.88, f.y);
		float tone = hash12(id);
		col = mix(color_a, color_b, tone * 0.8 + grain * 0.3);
		col *= mix(0.4, 1.0, joint) * (0.85 + 0.3 * fbm(p * 2.5));
		height = joint * (0.8 + 0.2 * tone) + grain * 0.15;
	} else if (mode == 2) {
		// Wooden planks with grain
		float board = floor(p.x * 2.2);
		float f = fract(p.x * 2.2);
		float gap = smoothstep(0.0, 0.06, f) * smoothstep(1.0, 0.94, f);
		float rings = fbm(vec2(p.x * 14.0 + hash12(vec2(board, 3.0)) * 9.0, p.y * 0.9));
		col = mix(color_b, color_a, rings) * (0.8 + 0.35 * hash12(vec2(board, 1.0)));
		col *= mix(0.35, 1.0, gap);
		height = gap * 0.7 + rings * 0.2;
	} else if (mode == 3) {
		// Roof shingles: overlapping rows
		vec2 q = p * vec2(1.6, 2.2);
		float row = floor(q.y);
		q.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(q);
		float tone = hash12(floor(q));
		float lip = smoothstep(0.0, 0.3, f.y);
		float side = smoothstep(0.0, 0.08, f.x) * smoothstep(1.0, 0.92, f.x);
		col = mix(color_a, color_b, tone) * mix(0.45, 1.0, lip * side) * (0.85 + 0.3 * grain);
		height = lip * side;
	} else if (mode == 4) {
		// Rock: layering and cracks
		float strata = fbm(vec2(p.x * 0.3, p.y * 2.5));
		vec3 cell = voronoi(p * 0.6 + grain);
		float crack = smoothstep(0.0, 0.08, cell.y - cell.x);
		col = mix(color_a, color_b, strata) * (0.7 + 0.5 * grain) * mix(0.5, 1.0, crack);
		height = crack * 0.6 + strata * 0.5 + grain * 0.3;
	} else if (mode == 5) {
		// Plaster with dark half-timbering beams
		vec2 f = fract(p * vec2(0.35, 0.33));
		float beam = min(smoothstep(0.0, 0.09, f.x) * smoothstep(1.0, 0.91, f.x),
				smoothstep(0.0, 0.1, f.y) * smoothstep(1.0, 0.9, f.y));
		float diag = smoothstep(0.045, 0.075, abs(f.x - f.y));
		beam = min(beam, mix(1.0, diag, step(0.5, hash12(floor(p * vec2(0.35, 0.33))))));
		col = mix(color_b, color_a * (0.9 + 0.2 * grain), beam);
		height = beam * 0.3 + grain * 0.1;
		rough = mix(0.7, roughness, beam);
	} else if (mode == 6) {
		// Straw / hay: long fibers
		float fibre = fbm(vec2(p.x * 30.0, p.y * 2.0));
		float clump = fbm(p * 1.5);
		col = mix(color_b, color_a, fibre) * (0.7 + 0.5 * clump);
		height = fibre;
	} else {
		float n = fbm(p * 1.5);
		col = mix(color_a, color_b, n) * (0.85 + 0.3 * grain);
		height = n * 0.5 + grain * 0.3;
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	NORMAL = bump_normal(NORMAL, VERTEX, height, 0.06);
}
