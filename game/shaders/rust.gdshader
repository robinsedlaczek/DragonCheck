shader_type spatial;
// Old iron with rust patches and run marks. The pattern is tied to the world position
// (for static parts such as the stable sign).

#include "noise.gdshaderinc"

uniform vec3 iron : source_color = vec3(0.34, 0.33, 0.33);
uniform vec3 rust_light : source_color = vec3(0.62, 0.34, 0.14);
uniform vec3 rust_dark : source_color = vec3(0.38, 0.17, 0.07);
// Share of the rusty area, 0..1
uniform float amount = 0.42;
uniform float scale = 1.6;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (wpos.xy + wpos.z * 0.6) * scale;
	float patches = fbm(p * 0.8);
	// Run marks: stretched vertically, as if rusty water had run down
	float streaks = fbm(vec2(p.x * 2.6, p.y * 0.4 + 3.0));
	float fine = fbm(p * 5.0);
	float value = patches * 0.65 + streaks * 0.35;
	float limit = mix(0.72, 0.36, amount);
	float r = smoothstep(limit - 0.1, limit + 0.1, value);
	vec3 rust = mix(rust_dark, rust_light, fine);
	ALBEDO = mix(iron * (0.85 + 0.3 * fine), rust, r);
	// Only moderately metallic: bare iron would look almost black in the shade.
	METALLIC = mix(0.45, 0.0, r);
	ROUGHNESS = mix(0.5, 0.95, r);
}
