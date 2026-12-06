shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Light snowfall (MultiMesh of small quads): every flake has a place in a cube of `extent`
// metres; the cube repeats around the camera, so the flakes are always where somebody looks.
// The flakes fall, drift with the wind and always face the camera.

uniform float extent = 110.0;
uniform float fall_speed = 5.0;
uniform vec3 drift = vec3(3.5, 0.0, 1.5);
uniform vec3 color : source_color = vec3(1.0, 1.0, 1.0);

varying float fade;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float seed = fract(home.x * 0.37 + home.z * 0.71);
	vec3 p = home + drift * TIME + vec3(sin(TIME * 0.9 + seed * 40.0), 0.0, cos(TIME * 0.7 + seed * 23.0)) * 0.8;
	p.y -= TIME * fall_speed * (0.7 + 0.6 * seed);
	// Repeat the cube around the camera
	p = CAMERA_POSITION_WORLD + mod(p - CAMERA_POSITION_WORLD, vec3(extent)) - vec3(extent * 0.5);
	float dist = length(p - CAMERA_POSITION_WORLD);
	fade = smoothstep(extent * 0.5, extent * 0.3, dist) * smoothstep(2.0, 6.0, dist);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 world = p + (right * VERTEX.x + up * VERTEX.y) * (0.7 + seed);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = color;
	ALPHA = smoothstep(1.0, 0.3, d) * fade * 0.85;
}
