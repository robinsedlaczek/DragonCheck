shader_type spatial;
// Oberflaeche der Raumstation: graue Metallplatten in drei Groessen, dunkle Fugen und
// vereinzelte Lichtpunkte. Das Muster haengt an der Weltposition, daher passen Boden,
// Grabenwaende und Aufbauten zusammen. In der Superlaser-Schuessel laufen Ringe und Rippen.

#include "noise.gdshaderinc"

uniform vec3 base : source_color = vec3(0.3, 0.31, 0.33);
// Schuessel: x, z = Mitte, y = Radius (0 = keine)
uniform vec3 dish = vec3(0.0, 0.0, 0.0);
uniform float lights = 1.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 an = abs(wnrm);
	vec2 p = an.y > 0.6 ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	float shade = 0.0;
	float seam = 0.0;
	for (int i = 0; i < 3; i++) {
		float size = i == 0 ? 176.0 : (i == 1 ? 44.0 : 11.0);
		vec2 q = p / size;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float h = hash12(id + float(i) * 17.0);
		float aa = fwidth(q.x) + fwidth(q.y);
		float keep = clamp(1.0 - aa * 3.0, 0.0, 1.0);
		shade += (h - 0.5) * (i == 0 ? 0.22 : (i == 1 ? 0.26 : 0.16)) * keep;
		float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float width = i == 0 ? 0.008 : (i == 1 ? 0.022 : 0.05);
		seam = max(seam, (1.0 - smoothstep(width, width + aa, edge)) * keep * (i == 0 ? 1.0 : (i == 1 ? 0.85 : 0.55)));
	}
	vec3 col = base * (1.0 + shade);
	col *= mix(1.0, 0.35, seam);

	// Superlaser-Schuessel: konzentrische Ringe und acht Rippen
	float rim = 0.0;
	if (dish.y > 0.0) {
		vec2 dp = wpos.xz - dish.xz;
		float d = length(dp) / dish.y;
		if (d < 1.0) {
			float ring = 1.0 - smoothstep(0.02, 0.06, abs(fract(d * 9.0) - 0.5));
			float rib = 1.0 - smoothstep(0.012, 0.03, abs(fract(atan(dp.y, dp.x) / TAU * 8.0) - 0.5));
			col *= 0.82 - 0.28 * max(ring, rib);
			col += vec3(0.02, 0.07, 0.03) * (1.0 - d);
		}
		rim = 1.0 - smoothstep(0.0, 0.012, abs(d - 1.0));
	}

	// Lichtpunkte: kleine helle Fenster, wenige davon rot
	vec2 wq = p / 5.5;
	vec2 wid = floor(wq);
	vec2 wf = fract(wq);
	float detail = clamp(1.0 - (fwidth(wq.x) + fwidth(wq.y)) * 1.6, 0.0, 1.0);
	float chosen = step(0.972, hash12(wid + 3.0));
	float lit = chosen * step(0.3, wf.x) * step(wf.x, 0.7) * step(0.36, wf.y) * step(wf.y, 0.64);
	vec3 lamp = mix(vec3(1.0, 0.93, 0.78), vec3(1.0, 0.22, 0.12), step(0.88, hash12(wid + 9.0)));

	ALBEDO = col;
	ROUGHNESS = 0.62;
	METALLIC = 0.35;
	EMISSION = lamp * lit * detail * 2.6 * lights + vec3(0.25, 0.9, 0.4) * rim * 0.5;
}
