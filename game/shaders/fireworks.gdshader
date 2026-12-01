shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
// Fireworks without a particle system: each spark is a small quad in a MultiMesh.
// All sparks of a rocket share the origin (center of the explosion) and the phase.
// INSTANCE_CUSTOM: xyz = flight direction of the spark, w = phase 0..1
// COLOR: rgb = color, a = duration of one cycle / 8 seconds

uniform float burst_radius = 30.0;
uniform float rise_height = 75.0;
// Scales the size of the sparks (small displays seen from close by).
uniform float spark_size = 1.0;

varying vec3 spark_color;
varying float fade;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec2 corner = (VERTEX - origin).xy;
	float period = max(COLOR.a * 8.0, 0.5);
	float t = fract(TIME / period + INSTANCE_CUSTOM.w);
	vec3 dir = INSTANCE_CUSTOM.xyz;
	vec3 wp;
	float size;
	if (t < 0.2) {
		// Rocket rises as a narrow trail of sparks
		float k = t / 0.2;
		wp = origin - vec3(0.0, rise_height * (1.0 - k) * (1.0 - k), 0.0) + dir * (0.6 + 2.5 * (1.0 - k)) * vec3(0.3, -1.0, 0.3);
		size = 0.8;
		fade = 0.5 * k;
		spark_color = vec3(1.0, 0.8, 0.5);
	} else {
		// Explosion: sparks fly apart, slow down and sink
		float u = (t - 0.2) / 0.8;
		float r = burst_radius * (1.0 - exp(-4.5 * u));
		wp = origin + dir * r - vec3(0.0, 16.0 * u * u, 0.0);
		size = 2.2 * (1.0 - 0.6 * u);
		float twinkle = 0.7 + 0.3 * sin(TIME * 40.0 + INSTANCE_CUSTOM.x * 50.0);
		fade = pow(1.0 - u, 1.6) * twinkle * smoothstep(0.0, 0.03, u) * 1.6;
		spark_color = mix(vec3(1.0), COLOR.rgb, smoothstep(0.0, 0.12, u));
	}
	VERTEX = wp + (INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y) * size * spark_size;
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float glow = smoothstep(1.0, 0.0, d);
	ALBEDO = spark_color * fade * glow * glow * 5.0;
}
