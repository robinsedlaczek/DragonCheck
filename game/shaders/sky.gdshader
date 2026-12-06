shader_type sky;
// Procedural sky: color gradient, sun, clouds, stars, fog and planets.

#include "noise.gdshaderinc"

uniform vec3 top_color : source_color = vec3(0.12, 0.3, 0.7);
uniform vec3 horizon_color : source_color = vec3(0.65, 0.78, 0.92);
uniform vec3 ground_color : source_color = vec3(0.25, 0.3, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.7);
uniform float sun_size = 0.03;
uniform float sun_glow = 1.0;
uniform float cloud_cover = 0.5;
uniform float cloud_scale = 1.0;
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.45, 0.5, 0.6);
uniform float star_amount = 0.0;
uniform float nebula_amount = 0.0;
uniform vec3 nebula_a : source_color = vec3(0.5, 0.1, 0.6);
uniform vec3 nebula_b : source_color = vec3(0.05, 0.4, 0.7);
uniform float planet_amount = 0.0;
uniform vec3 planet_dir = vec3(0.4, 0.45, -0.8);
uniform float planet_radius = 0.22;
uniform vec3 planet_color_a : source_color = vec3(0.9, 0.55, 0.3);
uniform vec3 planet_color_b : source_color = vec3(0.55, 0.25, 0.2);
uniform vec3 moon_dir = vec3(-0.6, 0.3, 0.5);
uniform float moon_radius = 0.06;
uniform float energy = 1.0;
// Sunset: towards the sun the lower sky turns from dusk_far over dusk_mid to dusk_near
// (0 = off; the sky away from the sun keeps its colors).
uniform float dusk = 0.0;
uniform vec3 dusk_near : source_color = vec3(1.0, 0.8, 0.4);
uniform vec3 dusk_mid : source_color = vec3(1.0, 0.5, 0.6);
uniform vec3 dusk_far : source_color = vec3(0.6, 0.45, 0.85);

vec4 planet(vec3 d, vec3 dir, float radius, vec3 ca, vec3 cb, vec3 light, float rings) {
	dir = normalize(dir);
	float c = dot(d, dir);
	vec3 local = (d - dir * c) / radius;
	float r2 = dot(local, local);
	vec4 res = vec4(0.0);
	if (c > 0.0 && r2 < 1.0) {
		float z = sqrt(1.0 - r2);
		vec3 n = normalize(local - dir * z);
		float lit = clamp(dot(n, light) * 1.2 + 0.25, 0.03, 1.0);
		float band = fbm(vec2(local.y * 6.0 + fbm(local.xy * 3.0) * 0.8, local.x * 0.7));
		vec3 col = mix(ca, cb, band) * lit;
		// thin atmosphere at the rim
		col += ca * pow(1.0 - z, 3.0) * 0.5 * lit;
		res = vec4(col, 1.0);
	}
	if (rings > 0.0 && c > 0.0) {
		// Rings as a flat ellipse
		vec2 rp = vec2(dot(local, normalize(cross(dir, vec3(0.2, 1.0, 0.0)))), local.y * 3.6 + local.x * 0.9);
		float rr = length(rp);
		float ring = smoothstep(1.35, 1.45, rr) * smoothstep(2.3, 2.15, rr);
		ring *= 0.55 + 0.45 * sin(rr * 40.0);
		float behind = (r2 < 1.0 && rp.y > 0.0) ? 0.0 : 1.0;
		res.rgb = mix(res.rgb, ca * 0.9, ring * behind * 0.7);
		res.a = max(res.a, ring * behind * 0.7);
	}
	return res;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, pow(clamp(h, 0.0, 1.0), 0.5));
	col = mix(col, ground_color, smoothstep(0.0, -0.2, h));

	vec3 sd = LIGHT0_DIRECTION;
	float sun_dot = max(dot(d, sd), 0.0);
	if (dusk > 0.0) {
		float toward = dot(normalize(d.xz + vec2(0.00001)), normalize(sd.xz + vec2(0.00001))) * 0.5 + 0.5;
		float low = pow(1.0 - clamp(h, 0.0, 1.0), 2.5) * smoothstep(-0.25, 0.0, h);
		vec3 warm = mix(dusk_far, mix(dusk_mid, dusk_near, smoothstep(0.78, 0.98, toward) * pow(1.0 - clamp(h, 0.0, 1.0), 4.0)), smoothstep(0.45, 0.85, toward));
		col = mix(col, warm, dusk * low * smoothstep(0.3, 0.7, toward));
	}

	if (star_amount > 0.0 && h > -0.05) {
		// Each cell of the sky sphere can carry a star: a round dot in the cell center.
		vec3 q = d * 230.0;
		vec3 cell = floor(q);
		float s = hash13(cell);
		float tw = hash13(cell + 7.0);
		float dist = length(fract(q) - 0.5);
		float point = smoothstep(0.1 + 0.22 * tw, 0.0, dist);
		col += mix(vec3(0.8, 0.88, 1.0), vec3(1.0, 0.92, 0.8), tw) * step(1.0 - 0.012 * star_amount, s) * point * (0.6 + 3.0 * tw) * smoothstep(-0.05, 0.2, h);
	}
	if (nebula_amount > 0.0) {
		float n1 = fbm3(d * 2.2 + vec3(1.3, 0.0, 4.1));
		float n2 = fbm3(d * 3.7 + vec3(7.3, 2.0, 0.4));
		float band = smoothstep(0.75, 0.0, abs(dot(d, normalize(vec3(0.3, 0.8, 0.5)))));
		col += (nebula_a * smoothstep(0.45, 0.8, n1) + nebula_b * smoothstep(0.5, 0.85, n2)) * nebula_amount * band;
	}
	if (planet_amount > 0.0) {
		vec4 p1 = planet(d, planet_dir, planet_radius, planet_color_a, planet_color_b, sd, 1.0);
		col = mix(col, p1.rgb * planet_amount, p1.a);
		vec4 p2 = planet(d, moon_dir, moon_radius, vec3(0.75, 0.8, 0.9), vec3(0.4, 0.42, 0.5), sd, 0.0);
		col = mix(col, p2.rgb * planet_amount * 1.3, p2.a);
	}

	// Sun with halo
	if (LIGHT0_ENABLED) {
		float disc = smoothstep(cos(sun_size), cos(sun_size * 0.7), sun_dot);
		col += sun_color * (disc * 12.0 + pow(sun_dot, 180.0) * 1.2 * sun_glow + pow(sun_dot, 9.0) * 0.28 * sun_glow);
	}

	// Clouds on an imaginary plane, with simple self-shadowing towards the sun
	if (cloud_cover > 0.0 && h > 0.0) {
		vec2 uv = d.xz / (h + 0.1) * 0.55 * cloud_scale;
		float n = fbm(uv * 1.6 + vec2(3.1, 1.7)) * 0.65 + fbm(uv * 4.9) * 0.35;
		float lo = 1.0 - cloud_cover;
		float c = smoothstep(lo, lo + 0.28, n);
		vec2 to_sun = normalize(sd.xz + vec2(0.0001)) * 0.09;
		float n2 = fbm((uv + to_sun) * 1.6 + vec2(3.1, 1.7)) * 0.65 + fbm((uv + to_sun) * 4.9) * 0.35;
		float lit = clamp(0.55 + (n - n2) * 4.5, 0.0, 1.0);
		vec3 ccol = mix(cloud_shade, cloud_color, lit) + sun_color * pow(sun_dot, 6.0) * 0.35;
		c *= smoothstep(0.0, 0.14, h);
		col = mix(col, ccol, c * 0.93);
	}

	COLOR = col * energy;
}
