shader_type spatial;
// Wasser: bewegte Wellen ueber Rauschen, spiegelt den Himmel.

#include "noise.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.02, 0.1, 0.16);
uniform vec3 shallow_color : source_color = vec3(0.08, 0.3, 0.33);
uniform float wave_scale = 0.08;
uniform float wave_strength = 0.6;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * wave_scale;
	float h = fbm(p + vec2(TIME * 0.06, TIME * 0.04)) + 0.5 * fbm(p * 2.7 - vec2(TIME * 0.09, 0.0));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep_color, shallow_color, fres * 0.6 + h * 0.15);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	NORMAL = bump_normal(NORMAL, VERTEX, h, wave_strength);
}
