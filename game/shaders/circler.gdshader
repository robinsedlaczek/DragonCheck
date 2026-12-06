shader_type spatial;
render_mode cull_disabled;
// Life in the air (MultiMesh, see scripts/worlds/life.gd): every copy circles around the centre
// of its instance, leans into the turn and - if it has wings - beats them. The model faces -z,
// its wings reach along x.
// INSTANCE_CUSTOM: r = radius of the circle (in units of the model), g = angular speed in
// radians per second (the sign is the direction), b = start (0..1), a = how much it rises and
// sinks on its way (share of the radius).
// Color = vertex color times color of the copy. A vertex alpha below 1 marks a lamp.

uniform float flap = 0.0;
uniform float flap_rate = 9.0;
// Half the width of the body: only what lies further out beats.
uniform float body = 0.0;
uniform float bank = 0.35;
uniform float glow = 3.0;
uniform float self_glow = 0.0;

varying vec3 tint;
varying float lamp;

void vertex() {
	float radius = INSTANCE_CUSTOM.r;
	float speed = INSTANCE_CUSTOM.g;
	float start = INSTANCE_CUSTOM.b;
	float a = TIME * speed + start * TAU;
	vec3 v = VERTEX;
	float wing = max(abs(v.x) - body, 0.0);
	v.y += (sin(TIME * (flap_rate + start * 3.0) + start * 40.0) * 0.9 + 0.15) * wing * flap;
	float dir = speed < 0.0 ? -1.0 : 1.0;
	vec3 fwd = vec3(-sin(a), 0.0, cos(a)) * dir;
	vec3 right = vec3(-fwd.z, 0.0, fwd.x);
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - vec3(cos(a), 0.0, sin(a)) * bank * dir);
	vec3 world = right * v.x + up * v.y - fwd * v.z;
	world += vec3(cos(a), 0.0, sin(a)) * radius;
	world.y += sin(a * 2.0 + start * 20.0) * radius * INSTANCE_CUSTOM.a;
	VERTEX = world;
	NORMAL = normalize(right * NORMAL.x + up * NORMAL.y - fwd * NORMAL.z);
	tint = COLOR.rgb;
	lamp = 1.0 - COLOR.a;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.7;
	EMISSION = tint * (lamp * glow + self_glow);
}
