shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Headwind: translucent tube with streaks that run against the flight direction.
// UV.x = circumference (0..1), UV.y = length in meters.

#include "noise.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.85, 0.93, 1.0);
uniform float strength = 0.7;
uniform float speed = 2.4;
uniform float tube_length = 70.0;
uniform float direction = 1.0;

void fragment() {
	float a = UV.x * 6.28318;
	float v = UV.y * 0.05 + TIME * speed * direction;
	// seamless around the circumference: noise on a cylinder
	vec3 p = vec3(cos(a) * 3.0, sin(a) * 3.0, v);
	float streak = smoothstep(0.5, 0.82, vnoise3(vec3(p.xy * 2.6, v * 0.55)));
	float gust = vnoise3(vec3(p.xy * 0.8, v * 0.3 + 4.0));
	float wisps = fbm3(vec3(p.xy * 1.2, v * 1.6));
	float fade = smoothstep(0.0, 9.0, UV.y) * smoothstep(tube_length, tube_length - 9.0, UV.y);
	float rim = 0.3 + 0.9 * pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	float alpha = (streak * (0.4 + gust) * 1.5 + wisps * 0.28) * strength * fade * rim;
	ALBEDO = tint;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
