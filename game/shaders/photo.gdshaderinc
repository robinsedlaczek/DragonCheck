// Photographed surfaces laid onto shapes without unwrapping them: the pictures are projected from
// the three axes of the world and blended by the direction a face looks in (triplanar).
// On walls the top of the picture points up.

// How much each of the three projections counts for a face with this normal.
vec3 tri_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(8.0));
	return w / (w.x + w.y + w.z);
}

vec4 tri_sample(sampler2D tex, vec3 p, vec3 w) {
	return texture(tex, vec2(p.z, -p.y)) * w.x + texture(tex, p.xz) * w.y + texture(tex, vec2(p.x, -p.y)) * w.z;
}

// The same for a picture that holds numbers instead of colors (the engine wants a function of its own).
vec4 tri_data(sampler2D tex, vec3 p, vec3 w) {
	return texture(tex, vec2(p.z, -p.y)) * w.x + texture(tex, p.xz) * w.y + texture(tex, vec2(p.x, -p.y)) * w.z;
}

// One sample of a relief picture (only red and green are stored; blue is worked out).
vec3 relief_sample(sampler2D tex, vec2 uv, float strength) {
	vec2 xy = (texture(tex, uv).rg * 2.0 - 1.0) * strength;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.05)));
}

// The relief of the three projections, bent onto the normal n of the face (both in world space).
vec3 tri_normal(sampler2D tex, vec3 p, vec3 w, vec3 n, float strength) {
	vec3 tx = relief_sample(tex, vec2(p.z, -p.y), strength);
	vec3 ty = relief_sample(tex, p.xz, strength);
	vec3 tz = relief_sample(tex, vec2(p.x, -p.y), strength);
	// x projection: red runs along z, green up. y projection: red along x, green towards -z.
	// z projection: red along x, green up.
	vec3 nx = vec3(abs(tx.z) * n.x, tx.y + n.y, tx.x + n.z);
	vec3 ny = vec3(ty.x + n.x, abs(ty.z) * n.y, -ty.y + n.z);
	vec3 nz = vec3(tz.x + n.x, tz.y + n.y, abs(tz.z) * n.z);
	return normalize(nx * w.x + ny * w.y + nz * w.z);
}

// Tints a photographed color: divided by the mean color of the picture and multiplied by the wanted
// color, as far as "amount" says (0 = the picture as it is, 1 = fully in the wanted color).
vec3 tint_photo(vec3 photo, vec3 mean, vec3 wanted, float amount) {
	vec3 ratio = clamp(wanted / max(mean, vec3(0.02)), vec3(0.0), vec3(4.0));
	return photo * mix(vec3(1.0), ratio, amount);
}
