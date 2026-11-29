shader_type spatial;
render_mode cull_disabled;
// Taube im Schwarm (MultiMesh). Jede Taube kreist um den Mittelpunkt ihrer Instanz und
// schlaegt mit den Fluegeln - alles im Shader, daher kosten viele hundert Tauben fast nichts.
// INSTANCE_CUSTOM: r = Bahnradius, g = Winkelgeschwindigkeit (Vorzeichen = Richtung),
// b = Startwinkel (0..1), a = 1 fliegt / 0 sitzt.
// Die Farbe kommt aus Vertexfarbe mal Instanzfarbe.

varying vec3 tint;

void vertex() {
	float radius = INSTANCE_CUSTOM.r;
	float speed = INSTANCE_CUSTOM.g;
	float start = INSTANCE_CUSTOM.b;
	float flying = INSTANCE_CUSTOM.a;
	float a = TIME * speed + start * TAU;
	vec3 v = VERTEX;
	// Fluegelschlag: alles abseits der Koerpermitte bewegt sich auf und ab
	v.y += (sin(TIME * (9.0 + start * 5.0) + start * 40.0) * 0.55 + 0.1) * abs(v.x) * flying;
	// Blick entlang der Kreisbahn (das Modell schaut nach -z)
	float dir = speed < 0.0 ? -1.0 : 1.0;
	vec3 fwd = vec3(-sin(a), 0.0, cos(a)) * dir;
	vec3 right = vec3(-fwd.z, 0.0, fwd.x);
	// In die Kurve legen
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
