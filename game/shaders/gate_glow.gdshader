shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Hervorhebung des naechsten Rings: leuchtender Schlauch um den Rahmen und ein zarter
// Schleier im Ring. Der Stil passt zur Welt:
// 0 Pulsieren, 1 Flammen, 2 Regenbogen, 3 Funkeln, 4 Lauflicht.

#include "noise.gdshaderinc"

uniform vec3 color_a : source_color = vec3(1.0, 0.85, 0.3);
uniform vec3 color_b : source_color = vec3(1.0, 0.45, 0.1);
uniform int style = 0;
uniform float energy = 1.1;
uniform float radius = 19.0;
uniform bool film = false;

varying vec3 lp;

vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float ang = atan(lp.y, lp.x);
	float turn = ang / TAU + 0.5;
	float d = length(lp.xy) / radius;
	vec3 col = color_a;
	float a = 1.0;
	if (style == 1) {
		// Flammen, die am Ring entlang zuengeln
		float n = fbm(vec2(turn * 26.0, TIME * 2.2 - d * 4.0));
		col = mix(color_b, color_a, smoothstep(0.25, 0.75, n));
		a = 0.45 + 0.9 * n;
	} else if (style == 2) {
		col = hue(turn + TIME * 0.2);
		a = 0.8 + 0.2 * sin(TIME * 3.0);
	} else if (style == 3) {
		// Funkeln wie eine Wunderkerze
		vec2 cell = vec2(floor(turn * 90.0), floor(TIME * 12.0));
		float spark = step(0.8, hash12(cell));
		col = mix(color_a, color_b, hash12(cell + 7.0));
		a = 0.4 + 1.6 * spark;
	} else if (style == 4) {
		// Lauflicht: Abschnitte wandern um den Ring
		float seg = fract(turn * 12.0 - TIME * 1.2);
		col = mix(color_a, color_b, step(0.5, fract(turn * 6.0)));
		a = 0.3 + 0.9 * smoothstep(0.0, 0.15, seg) * smoothstep(0.6, 0.45, seg);
	} else {
		col = mix(color_a, color_b, 0.5 + 0.5 * sin(ang * 3.0 + TIME * 2.0));
		a = 0.65 + 0.35 * sin(TIME * 4.5);
	}
	if (film) {
		// Schleier: in der Mitte durchsichtig, die Wellen laufen nach innen.
		float ripple = 0.5 + 0.5 * sin(d * 20.0 + TIME * 6.0);
		a *= pow(d, 2.6) * (0.08 + 0.22 * ripple);
	} else {
		// Der Schlauch leuchtet an den Raendern weicher.
		a *= 0.35 + 0.65 * pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.6);
	}
	ALBEDO = col * energy * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
