// Photographed detail for surfaces that stay computed (house fronts, streets, metal plates, fields):
// from the graphics level "Hoch" on, a photographed surface lends them its grain, its relief and its
// roughness; the colors and the pattern stay those of the computed surface.
// Off as long as detail_amount is 0 (Mat.detail switches it on).

#include "photo.gdshaderinc"

uniform sampler2D detail_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// shading in red, roughness in green
uniform sampler2D detail_orm : filter_linear_mipmap, repeat_enable;
// mean color of detail_albedo (linear)
uniform vec3 detail_mean = vec3(0.3);
// edge length of the photographed patch in metres
uniform float detail_tile = 2.0;
uniform float detail_amount = 0.0;
uniform float detail_relief = 1.0;

// wp, n: place and normal of the face in world space. mask: where the detail shows (0..1).
// Changes color and roughness and returns the normal with the relief (world space).
void photo_detail(vec3 wp, vec3 n, float mask, inout vec3 albedo, inout float roughness, out vec3 world_normal) {
	vec3 w = tri_weights(n);
	vec3 p = wp / detail_tile;
	float amount = detail_amount * mask;
	vec3 ratio = tri_sample(detail_albedo, p, w).rgb / max(detail_mean, vec3(0.02));
	albedo *= mix(vec3(1.0), clamp(ratio, vec3(0.0), vec3(3.0)), amount);
	roughness = mix(roughness, tri_data(detail_orm, p, w).g, amount * 0.7);
	world_normal = tri_normal(detail_normal, p, w, n, detail_relief * mask);
}

// The same for level ground: one projection from above instead of three (a third of the samples).
void photo_detail_top(vec3 wp, float mask, inout vec3 albedo, inout float roughness, out vec3 world_normal) {
	vec2 uv = wp.xz / detail_tile;
	float amount = detail_amount * mask;
	vec3 ratio = texture(detail_albedo, uv).rgb / max(detail_mean, vec3(0.02));
	albedo *= mix(vec3(1.0), clamp(ratio, vec3(0.0), vec3(3.0)), amount);
	roughness = mix(roughness, texture(detail_orm, uv).g, amount * 0.7);
	vec3 relief = relief_sample(detail_normal, uv, detail_relief * mask);
	world_normal = normalize(vec3(relief.x, abs(relief.z), -relief.y));
}
