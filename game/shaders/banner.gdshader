shader_type canvas_item;
// Background of the result banner at the right edge of the screen: dark dragon leather with a
// quiet pattern of scales. The left edge is jagged like the membrane of a wing and traced with a
// gold line, as on the winner's crown.

// Size of the rectangle in pixels and width of the jagged strip at its left edge.
uniform vec2 size = vec2(600.0, 1080.0);
uniform float edge = 38.0;
// Distance between two tips of the membrane.
uniform float span = 190.0;
uniform vec3 top_color : source_color = vec3(0.13, 0.05, 0.07);
uniform vec3 bottom_color : source_color = vec3(0.04, 0.045, 0.09);
uniform vec3 gold : source_color = vec3(1.0, 0.78, 0.26);
uniform float opacity = 0.9;

// Overlapping scales, like roof tiles. Returns the brightness of the scale relief (0..1).
float scales(vec2 p) {
	vec2 cell = vec2(46.0, 27.0);
	float row = floor(p.y / cell.y);
	float best = 0.0;
	// A point can lie on the scale of its own row or on the one hanging down from the row above.
	for (int k = 0; k < 2; k++) {
		float r = row - float(k);
		float shift = mod(r, 2.0) * 0.5;
		float col = floor(p.x / cell.x - shift);
		vec2 centre = vec2((col + 0.5 + shift) * cell.x, r * cell.y);
		vec2 d = (p - centre) / vec2(cell.x * 0.5, cell.y * 1.9);
		float inside = step(d.y, 1.0) * step(0.0, d.y) * step(length(vec2(d.x, max(d.y, 0.0))), 1.0);
		// Brighter towards the lower rim of the scale.
		float relief = smoothstep(0.35, 1.0, length(vec2(d.x, max(d.y, 0.0))));
		best = max(best, inside * relief);
	}
	return best;
}

void fragment() {
	vec2 p = UV * size;
	// Membrane: tips at regular distances, curved inwards between them.
	float membrane = edge * pow(abs(sin(PI * p.y / span)), 0.75);
	float d = p.x - membrane;
	float shape = smoothstep(-0.8, 0.8, d);

	vec3 col = mix(top_color, bottom_color, UV.y);
	// The scales are clear at the edge and fade towards the text.
	float near_edge = 1.0 - smoothstep(0.0, 260.0, d);
	col += vec3(0.16, 0.1, 0.09) * scales(p) * (0.2 + 0.8 * near_edge);
	// Soft shadow along the edge gives the leather some thickness.
	col *= 0.7 + 0.3 * smoothstep(0.0, 34.0, d);
	// Gold lines: one bold along the edge, a fine one beside it.
	float bold = 1.0 - smoothstep(1.4, 2.8, abs(d - 3.5));
	float fine = (1.0 - smoothstep(0.5, 1.4, abs(d - 11.0))) * 0.55;
	col = mix(col, gold, max(bold, fine));

	COLOR = vec4(col, shape * mix(opacity, 1.0, max(bold, fine)));
}
