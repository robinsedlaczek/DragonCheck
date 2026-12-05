shader_type canvas_item;
// Background of the panels of menus, overlays and the HUD: the dragon leather of the result banner
// (banner.gdshader) for any rectangle. Dark red at the top fading to night blue, a quiet pattern of
// scales that fades from the border towards the text, a bold and a fine gold line along the border,
// corners cut at an angle like a shield.

// Size of the rectangle in pixels.
uniform vec2 size = vec2(400.0, 200.0);
// How much of each corner is cut off, in pixels.
uniform float cut = 14.0;
uniform vec3 top_color : source_color = vec3(0.13, 0.05, 0.07);
uniform vec3 bottom_color : source_color = vec3(0.04, 0.045, 0.09);
uniform vec3 gold : source_color = vec3(1.0, 0.78, 0.26);
uniform float opacity = 0.88;
// 1 = scales and both gold lines; 0 = a plain inset (only a faint line).
uniform float rich = 1.0;

// Overlapping scales, like roof tiles (as on the banner). Returns the brightness of the relief.
float scales(vec2 p) {
	vec2 cell = vec2(46.0, 27.0);
	float row = floor(p.y / cell.y);
	float best = 0.0;
	for (int k = 0; k < 2; k++) {
		float r = row - float(k);
		float shift = mod(r, 2.0) * 0.5;
		float col = floor(p.x / cell.x - shift);
		vec2 centre = vec2((col + 0.5 + shift) * cell.x, r * cell.y);
		vec2 d = (p - centre) / vec2(cell.x * 0.5, cell.y * 1.9);
		float inside = step(d.y, 1.0) * step(0.0, d.y) * step(length(vec2(d.x, max(d.y, 0.0))), 1.0);
		float relief = smoothstep(0.35, 1.0, length(vec2(d.x, max(d.y, 0.0))));
		best = max(best, inside * relief);
	}
	return best;
}

void fragment() {
	vec2 p = UV * size;
	// Distance to the border, measured inwards (the cut corners included).
	vec2 q = min(p, size - p);
	float d = min(min(q.x, q.y), (q.x + q.y - cut) * 0.7071);
	float shape = smoothstep(0.0, 1.2, d);

	vec3 col = mix(top_color, bottom_color, UV.y);
	// The scales are clear at the border and fade towards the text; small panels (HUD) show them
	// only faintly, so that numbers stay easy to read.
	float near_edge = 1.0 - smoothstep(0.0, 90.0, d);
	float room = mix(0.3, 1.0, smoothstep(90.0, 300.0, min(size.x, size.y)));
	col += vec3(0.11, 0.07, 0.06) * scales(p) * (0.06 + 0.94 * near_edge) * room * rich;
	// Soft shadow along the border gives the leather some thickness.
	col *= 0.78 + 0.22 * smoothstep(0.0, 26.0, d);
	float bold = (1.0 - smoothstep(0.9, 2.0, abs(d - 2.6))) * mix(0.35, 1.0, rich);
	float fine = (1.0 - smoothstep(0.4, 1.2, abs(d - 8.0))) * 0.5 * rich;
	float line = max(bold, fine);
	col = mix(col, gold, line);

	COLOR = vec4(col, shape * mix(opacity, 1.0, line));
}
