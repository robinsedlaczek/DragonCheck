shader_type spatial;
render_mode cull_disabled;
// Life on a lane (MultiMesh, see scripts/worlds/life.gd): every copy travels along the z axis of
// its instance, from +half the lane to -half the lane, and begins again. At both ends it shrinks
// to nothing, so that nothing pops in or out. The model faces -z.
// INSTANCE_CUSTOM: r = length of the lane (in units of the model), g = laps per second,
// b = start (0..1), a = how high it bobs when walking (in units of the model).
// Color = vertex color times color of the copy. A vertex alpha below 1 marks a lamp.

uniform float step_rate = 9.0;
uniform float glow = 3.0;
uniform float self_glow = 0.0;

varying vec3 tint;
varying float lamp;

void vertex() {
	float lane = INSTANCE_CUSTOM.r;
	float start = INSTANCE_CUSTOM.b;
	float t = fract(TIME * INSTANCE_CUSTOM.g + start);
	float edge = min(8.0 / max(lane, 1.0), 0.2);
	float ends = smoothstep(0.0, edge, t) * smoothstep(1.0, 1.0 - edge, t);
	vec3 v = VERTEX * ends;
	float beat = TIME * step_rate + start * 40.0;
	v.y += abs(sin(beat)) * INSTANCE_CUSTOM.a * ends;
	v.x += sin(beat) * INSTANCE_CUSTOM.a * 0.3 * VERTEX.y;
	v.z += (0.5 - t) * lane;
	VERTEX = v;
	tint = COLOR.rgb;
	lamp = 1.0 - COLOR.a;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.7;
	EMISSION = tint * (lamp * glow + self_glow);
}
