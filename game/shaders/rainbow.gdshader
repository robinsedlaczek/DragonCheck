shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Regenbogen: UV.x laeuft quer ueber das Band (0 = innen, 1 = aussen), UV.y entlang des Bogens (0..1).

uniform float strength = 0.75;

vec3 hue(float t) {
	// von Violett (innen) ueber Blau, Gruen, Gelb, Orange nach Rot (aussen)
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
