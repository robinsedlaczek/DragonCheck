shader_type spatial;
render_mode fog_disabled, blend_mix, depth_draw_never, cull_back, shadows_disabled, unshaded;
// Soft dark cloud puffs (ellipsoids) that gather around a mountain peak. The edges dissolve
// towards the silhouette, the underside is darker than the top.

#include "noise.gdshaderinc"

uniform vec3 top_color : source_color = vec3(0.62, 0.65, 0.72);
uniform vec3 bottom_color : source_color = vec3(0.2, 0.21, 0.27);
uniform float density = 0.9;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - wpos);
	float facing = clamp(dot(normalize(wnrm), view_dir), 0.0, 1.0);
	float billow = fbm(wpos.xz * 0.004 + vec2(TIME * 0.01, 0.0)) * 0.6 + fbm(wpos.xy * 0.012) * 0.4;
	float shade = clamp(wnrm.y * 0.5 + 0.5 + (billow - 0.5) * 0.5, 0.0, 1.0);
	ALBEDO = mix(bottom_color, top_color, shade);
	ALPHA = clamp(pow(facing, 2.6) * (0.35 + 1.0 * billow) * density, 0.0, 1.0);
}
