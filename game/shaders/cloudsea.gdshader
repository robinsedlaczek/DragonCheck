shader_type spatial;
// Sea of clouds from above: soft, bright, with rosy shadows.

#include "noise.gdshaderinc"

uniform vec3 light_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shade_color : source_color = vec3(0.78, 0.8, 0.95);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz + vec2(TIME * 1.5, TIME * 0.6);
	float big = fbm(p * 0.006);
	float puff = fbm(p * 0.03 + big * 2.0);
	float fine = fbm(p * 0.15);
	float h = big * 3.0 + puff * 1.6 + fine * 0.4;
	ALBEDO = mix(shade_color, light_color, smoothstep(0.25, 0.8, puff * 0.7 + fine * 0.3));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = bump_normal(NORMAL, VERTEX, h, 2.2);
	EMISSION = light_color * 0.16;
	BACKLIGHT = vec3(0.45);
}
