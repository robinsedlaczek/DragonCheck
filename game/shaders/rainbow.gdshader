shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Rainbow: UV.x runs across the band (0 = inside, 1 = outside), UV.y along the arc (0..1).

uniform float strength = 0.75;

vec3 hue(float t) {
	// from violet (inside) via blue, green, yellow, orange to red (outside)
	vec3 c = clamp(abs(mod((1.0 - t) * 4.6 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return c;
}

void fragment() {
	float band = floor(UV.x * 7.0) / 6.0;
	vec3 col = mix(hue(UV.x), hue(band), 0.6);
	float edge = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float ends = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y);
	ALBEDO = col * 1.25;
	ALPHA = strength * edge * ends;
}
