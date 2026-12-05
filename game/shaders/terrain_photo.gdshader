shader_type spatial;
// Terrain from photographed surfaces (the counterpart of terrain.gdshader, used from the graphics
// level "Hoch" on): grass and rock are pictures, tinted with the colors and the large patches the
// computed terrain has; sand and snow stay computed.

#include "noise.gdshaderinc"
#include "photo.gdshaderinc"

uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_orm : filter_linear_mipmap, repeat_enable;
uniform vec3 grass_mean = vec3(0.12, 0.15, 0.03);
uniform float grass_tile = 1.4;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_orm : filter_linear_mipmap, repeat_enable;
uniform vec3 rock_mean = vec3(0.23, 0.14, 0.08);
uniform float rock_tile = 2.7;
uniform float recolor = 0.85;
// Grass takes the colors of the world completely: the meadows keep their green.

uniform vec3 grass_a : source_color = vec3(0.16, 0.3, 0.07);
uniform vec3 grass_b : source_color = vec3(0.32, 0.4, 0.12);
uniform vec3 rock_a : source_color = vec3(0.34, 0.32, 0.3);
uniform vec3 rock_b : source_color = vec3(0.2, 0.19, 0.18);
uniform vec3 sand : source_color = vec3(0.6, 0.53, 0.38);
uniform vec3 snow : source_color = vec3(0.92, 0.94, 0.97);
uniform float snow_height = 250.0;
uniform float water_level = 0.0;
uniform float rock_bias = 0.0;
uniform float rock_height = 100000.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnrm);
	float slope = 1.0 - n.y;
	float big = fbm(wpos.xz * 0.006);
	float mid = fbm(wpos.xz * 0.05);
	float fine = fbm(wpos.xz * 0.6);
	float far = smoothstep(40.0, 260.0, length(VERTEX));

	// The colors of the computed terrain: they tint the pictures and are what remains in the distance.
	vec3 grass_tone = mix(grass_a, grass_b, big) * (0.75 + 0.5 * mid);
	grass_tone = mix(grass_tone, grass_tone * vec3(1.35, 1.2, 0.7), smoothstep(0.55, 0.7, fbm(wpos.xz * 0.012 + 40.0)) * 0.6);
	vec3 rock_tone = mix(rock_a, rock_b, fbm(vec2(wpos.x * 0.03 + wpos.z * 0.02, wpos.y * 0.12)));

	// Grass: from above, near in true size and once more nine times as large, so that the
	// repetition does not show from the air.
	vec2 guv = wpos.xz / grass_tile;
	vec3 grass_near = texture(grass_albedo, guv).rgb;
	vec3 grass_wide = texture(grass_albedo, guv / 9.0 + 0.37).rgb;
	vec3 grass = tint_photo(mix(grass_near, grass_wide, 0.35 + 0.5 * far), grass_mean, grass_tone, 1.0);
	vec3 grass_o = texture(grass_orm, guv).rgb;

	// Rock: from three sides, four times the photographed size (cliffs are seen from afar).
	vec3 w = tri_weights(n);
	vec3 rp = wpos / (rock_tile * 4.0);
	vec3 rock = tint_photo(tri_sample(rock_albedo, rp, w).rgb, rock_mean, rock_tone, recolor) * (0.8 + 0.4 * fine);
	vec3 rock_o = tri_data(rock_orm, rp, w).rgb;

	float rockiness = smoothstep(0.1, 0.3, slope + (mid - 0.5) * 0.14 + rock_bias);
	rockiness = max(rockiness, smoothstep(rock_height - 35.0, rock_height + 35.0, wpos.y + (mid - 0.5) * 60.0));
	vec3 col = mix(grass, rock, rockiness);
	float shore = smoothstep(water_level + 3.5, water_level + 0.4, wpos.y + (mid - 0.5) * 2.0);
	col = mix(col, sand * (0.85 + 0.3 * fine), shore);
	float snowy = smoothstep(snow_height - 40.0, snow_height + 40.0, wpos.y + (big - 0.5) * 120.0) * (1.0 - rockiness * 0.55);
	col = mix(col, snow, snowy);

	ALBEDO = col;
	// Grass never shines: seen from the air a meadow has no highlights.
	ROUGHNESS = mix(mix(max(grass_o.g, 0.9), max(rock_o.g, 0.7), rockiness), 0.6, snowy);
	SPECULAR = 0.25;
	AO = mix(mix(grass_o.r, rock_o.r, rockiness), 1.0, max(snowy, shore));
	AO_LIGHT_AFFECT = 0.3;

	vec3 grass_n = relief_sample(grass_normal, guv, 1.0 - 0.6 * far);
	vec3 gn = normalize(vec3(grass_n.x + n.x, abs(grass_n.z) * n.y, -grass_n.y + n.z));
	vec3 rn = tri_normal(rock_normal, rp, w, n, 1.3);
	vec3 world_n = normalize(mix(mix(gn, rn, rockiness), n, max(snowy * 0.7, shore * 0.6)));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
}
