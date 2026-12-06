shader_type sky;
// The sky inside the ring of Saturn: black space with stars, the huge planet lit from the side
// (one half bright, one dark) and the plane of its rings running into the depth as far as the
// planet. Planet and rings are computed by following the line of sight: all lengths are in
// radii of the planet, the viewer floats `eye_height` above the ring plane (y = 0).

#include "noise.gdshaderinc"

// Direction from the viewer to the middle of the planet (in the ring plane) and the distance.
uniform vec3 planet_dir = vec3(0.0, 0.0, -1.0);
uniform float planet_distance = 2.1;
uniform float eye_height = 0.012;
uniform float ring_inner = 1.24;
uniform float ring_outer = 2.32;
uniform vec3 planet_a : source_color = vec3(0.93, 0.8, 0.55);
uniform vec3 planet_b : source_color = vec3(0.72, 0.56, 0.36);
uniform vec3 ring_color : source_color = vec3(0.86, 0.78, 0.64);
uniform float star_amount = 1.4;
uniform float energy = 1.0;

// How much material the ring has at a distance from the planet: broad bands, fine grooves and
// the dark gap two thirds of the way out.
float ring_density(float rho) {
	if (rho < ring_inner || rho > ring_outer) {
		return 0.0;
	}
	float k = (rho - ring_inner) / (ring_outer - ring_inner);
	float broad = 0.45 + 0.55 * fbm(vec2(k * 9.0, 3.7));
	float fine = 0.75 + 0.25 * sin(k * 260.0 + fbm(vec2(k * 40.0, 1.0)) * 9.0);
	float gap = smoothstep(0.02, 0.035, abs(k - 0.66));
	float edges = smoothstep(0.0, 0.05, k) * smoothstep(1.0, 0.96, k);
	return broad * fine * gap * edges * mix(0.55, 1.0, smoothstep(0.1, 0.4, k));
}

// Distance along a line of sight to the planet (-1 = missed).
float hit_planet(vec3 from, vec3 dir, vec3 centre) {
	vec3 oc = from - centre;
	float b = dot(oc, dir);
	float c = dot(oc, oc) - 1.0;
	float disc = b * b - c;
	if (disc < 0.0) {
		return -1.0;
	}
	float t = -b - sqrt(disc);
	return t > 0.0 ? t : -1.0;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col = vec3(0.0);

	// Stars: a round dot in some cells of the sky sphere
	vec3 q = d * 230.0;
	vec3 cell = floor(q);
	float s = hash13(cell);
	float tw = hash13(cell + 7.0);
	float point = smoothstep(0.1 + 0.22 * tw, 0.0, length(fract(q) - 0.5));
	col += mix(vec3(0.8, 0.88, 1.0), vec3(1.0, 0.92, 0.8), tw) * step(1.0 - 0.012 * star_amount, s) * point * (0.6 + 3.0 * tw);
	// A faint band of the Milky Way
	float band = smoothstep(0.5, 0.0, abs(dot(d, normalize(vec3(0.35, 0.8, 0.45)))));
	col += vec3(0.05, 0.06, 0.1) * band * fbm3(d * 3.0 + vec3(2.0, 5.0, 1.0));

	vec3 light = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(vec3(1.0, 0.25, 0.2));
	vec3 eye = vec3(0.0, eye_height, 0.0);
	vec3 centre = normalize(vec3(planet_dir.x, 0.0, planet_dir.z)) * planet_distance;

	float t_planet = hit_planet(eye, d, centre);
	float t_ring = d.y < -0.00001 ? -eye_height / d.y : -1.0;

	if (t_planet > 0.0) {
		vec3 p = eye + d * t_planet;
		vec3 n = normalize(p - centre);
		float lit = smoothstep(-0.08, 0.35, dot(n, light));
		// Bands of cloud along the latitude, a little wavy
		float lat = n.y;
		float wave = fbm(vec2(atan(n.z, n.x) * 2.0, lat * 5.0)) * 0.06;
		float bands = fbm(vec2((lat + wave) * 14.0, 2.5));
		vec3 surface = mix(planet_b, planet_a, smoothstep(0.25, 0.75, bands));
		surface = mix(surface, planet_b * 0.8, smoothstep(0.75, 1.0, abs(lat)) * 0.6);
		// The shadow of the rings on the planet
		if (light.y * n.y > 0.0 || abs(light.y) > 0.001) {
			float tl = -p.y / light.y;
			if (tl > 0.0) {
				vec3 on_plane = p + light * tl;
				surface *= 1.0 - 0.65 * ring_density(length(on_plane - centre));
			}
		}
		float rim = pow(1.0 - max(dot(n, -d), 0.0), 3.0);
		col = surface * lit * 1.1 + planet_a * rim * 0.35 * lit;
		// The night side is not quite black: light from the rings
		col += planet_b * 0.025 * (1.0 - lit);
	}

	if (t_ring > 0.0 && (t_planet < 0.0 || t_ring < t_planet)) {
		vec3 p = eye + d * t_ring;
		float rho = length(p - centre);
		float dens = ring_density(rho);
		if (dens > 0.0) {
			// In the shadow of the planet the ring is dark
			float shade = hit_planet(p, light, centre) > 0.0 ? 0.06 : 1.0;
			// Grain: the ring is made of countless pieces
			float grain = 0.75 + 0.5 * fbm(p.xz * 900.0);
			// Seen at a flat angle the ring looks denser
			float depth = clamp(dens * (0.35 + 0.012 / max(-d.y, 0.012)), 0.0, 0.96);
			// Near the viewer the pieces are real rocks: the painted plane fades out
			depth *= smoothstep(0.02, 0.3, t_ring);
			col = mix(col, ring_color * grain * shade * (0.55 + 0.45 * dens), depth);
		}
	}

	COLOR = col * energy;
}
