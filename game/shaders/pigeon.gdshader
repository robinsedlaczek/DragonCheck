shader_type spatial;
render_mode cull_disabled;
// Pigeon in a flock (MultiMesh). Each pigeon circles around the center of its instance and
// flaps its wings - all in the shader, so many hundreds of pigeons cost almost nothing.
// INSTANCE_CUSTOM: r = orbit radius, g = angular velocity (sign = direction),
// b = start angle (0..1), a = 1 flying / 0 sitting.
// The color comes from vertex color times instance color.
// The world sets the clock, so that the game knows where every pigeon is (PigeonWorld).

uniform float clock = 0.0;

varying vec3 tint;

void vertex() {
	float radius = INSTANCE_CUSTOM.r;
	float speed = INSTANCE_CUSTOM.g;
	float start = INSTANCE_CUSTOM.b;
	float flying = INSTANCE_CUSTOM.a;
	float a = clock * speed + start * TAU;
	vec3 v = VERTEX;
	// Wing beat: everything away from the body center moves up and down
	v.y += (sin(clock * (9.0 + start * 5.0) + start * 40.0) * 0.55 + 0.1) * abs(v.x) * flying;
	// Looking along the circular path (the model faces -z)
	float dir = speed < 0.0 ? -1.0 : 1.0;
	vec3 fwd = vec3(-sin(a), 0.0, cos(a)) * dir;
	vec3 right = vec3(-fwd.z, 0.0, fwd.x);
	// Lean into the turn
	float bank = 0.35 * dir * flying;
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - vec3(cos(a), 0.0, sin(a)) * bank);
	vec3 world = right * v.x + up * v.y - fwd * v.z;
	world += vec3(cos(a), 0.0, sin(a)) * radius;
	world.y += sin(a * 2.0 + start * 20.0) * radius * 0.05 * flying;
	VERTEX = world;
	NORMAL = normalize(right * NORMAL.x + up * NORMAL.y - fwd * NORMAL.z);
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.75;
}
