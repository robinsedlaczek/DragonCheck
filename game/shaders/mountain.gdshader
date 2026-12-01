shader_type spatial;
render_mode fog_disabled;
// Distant high mountains: dark, cold rock with strata, snow above the snow line, dark forest on
// the gentle lower slopes. The scene fog is switched off; instead the lower slopes fade into
// their own haze, so that the peaks stay clear and the mountains look huge.

#include "noise.gdshaderinc"

uniform vec3 rock_a : source_color = vec3(0.23, 0.24, 0.3);
uniform vec3 rock_b : source_color = vec3(0.09, 0.095, 0.13);
uniform vec3 forest : source_color = vec3(0.05, 0.1, 0.07);
uniform vec3 snow : source_color = vec3(0.86, 0.9, 0.97);
uniform vec3 haze_color : source_color = vec3(0.68, 0.79, 0.93);
uniform float snow_line = 430.0;
// Up to this height the haze thins out; haze_base is its strength at the foot.
uniform float haze_top = 560.0;
uniform float haze_base = 0.66;
uniform float haze_far = 0.22;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope = 1.0 - wnrm.y;
	float big = fbm(wpos.xz * 0.0009);
	float mid = fbm(wpos.xz * 0.007);
	float fine = fbm(wpos.xz * 0.05);

	// Rock: tilted strata, darker in the gullies
	float strata = fbm(vec2(wpos.y * 0.02 + big * 3.0, (wpos.x + wpos.z) * 0.0025));
	vec3 rock = mix(rock_a, rock_b, strata) * (0.75 + 0.5 * mid);
	rock *= mix(0.6, 1.0, smoothstep(0.3, 0.6, mid));

	// Dark conifer forest on the gentle lower slopes
	float woods = smoothstep(420.0, 220.0, wpos.y + (mid - 0.5) * 200.0) * smoothstep(0.5, 0.25, slope);
	vec3 col = mix(rock, forest * (0.7 + 0.6 * fine), woods);

	// Snow: above the snow line, less on steep faces, tongues reaching down the gullies
	float line = snow_line + (big - 0.5) * 300.0 - (mid - 0.5) * 240.0;
	float snowy = smoothstep(line - 60.0, line + 110.0, wpos.y) * smoothstep(0.66, 0.4, slope + (fine - 0.5) * 0.3 + (mid - 0.5) * 0.25);
	// Bare rock faces and ribs break up the snow; higher up the snow closes.
	snowy *= smoothstep(0.34, 0.6, strata * 0.55 + mid * 0.45 + (wpos.y - line) / 1100.0);
	col = mix(col, snow * (0.9 + 0.1 * fine), snowy);

	float haze = clamp(haze_far + haze_base * smoothstep(haze_top, 0.0, wpos.y), 0.0, 1.0);
	ALBEDO = col * (1.0 - haze);
	EMISSION = haze_color * haze;
	ROUGHNESS = mix(0.95, 0.55, snowy);
	SPECULAR = 0.2 * (1.0 - haze);
	NORMAL = bump_normal(NORMAL, VERTEX, mix(mid + fine * 0.6, fine * 0.3, snowy), 0.5);
}
