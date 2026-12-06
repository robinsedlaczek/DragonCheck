shader_type canvas_item;
// Writing that seems to lie on the ground of the 3D world: the far (upper) edge is narrower and
// the whole text is squashed, as if it were seen slanted from above.

uniform vec2 extent = vec2(200.0, 30.0);
// Width of the far edge as a share of the near edge.
uniform float far_width = 0.86;
// Height as a share of the real height.
uniform float squash = 0.7;

void vertex() {
	float up = clamp(1.0 - VERTEX.y / max(extent.y, 1.0), 0.0, 1.0);
	float middle = extent.x * 0.5;
	VERTEX.x = middle + (VERTEX.x - middle) * mix(1.0, far_width, up);
	VERTEX.y = extent.y - (extent.y - VERTEX.y) * squash;
}
