shader_type spatial;
// Building materials from photographed surfaces (the counterpart of surface.gdshader, used from the
// graphics level "Hoch" on). The picture is projected from three sides, so no clean UVs are needed,
// and tinted with the two colors the world sets.
// mode 5 draws the dark beams of half-timbering over the photographed plaster; other modes are plain.

#include "noise.gdshaderinc"
#include "photo.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// shading in red, roughness in green
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable;
// mean color of albedo_tex (linear)
uniform vec3 mean_color = vec3(0.3);
uniform vec3 color_a : source_color = vec3(0.5);
uniform vec3 color_b : source_color = vec3(0.3);
// edge length of the photographed patch in metres
uniform float tile = 2.0;
uniform float recolor = 0.9;
uniform float relief = 1.0;
uniform int mode = 0;
// scale of the computed pattern (beams of mode 5), as in surface.gdshader
uniform float scale = 1.0;

varying vec3 opos;
varying vec3 onrm;

void vertex() {
	opos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	onrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(onrm);
	vec3 w = tri_weights(n);
	vec3 p = opos / tile;
	vec3 photo = tri_sample(albedo_tex, p, w).rgb;
	vec3 orm = tri_data(orm_tex, p, w).rgb;

	// Large, soft patches between the two colors of the world hide the repetition of the picture.
	float patch = fbm(opos.xz * 0.11 + opos.y * 0.07);
	vec3 wanted = mix(color_a, color_b, smoothstep(0.3, 0.7, patch));
	vec3 col = tint_photo(photo, mean_color, wanted, recolor) * (0.98 + 0.24 * fbm(opos.xz * 0.9 + opos.y * 0.6));
	float rough = orm.g;
	float shade = orm.r;
	float strength = relief;

	if (mode == 5) {
		// Half-timbering: dark beams over the plaster, as in surface.gdshader.
		vec3 an = abs(n);
		vec2 q = (an.x > an.z) ? opos.zy : opos.xy;
		q *= scale;
		vec2 f = fract(q * vec2(0.35, 0.33));
		float beam = min(smoothstep(0.0, 0.09, f.x) * smoothstep(1.0, 0.91, f.x),
				smoothstep(0.0, 0.1, f.y) * smoothstep(1.0, 0.9, f.y));
		float diag = smoothstep(0.045, 0.075, abs(f.x - f.y));
		beam = min(beam, mix(1.0, diag, step(0.5, hash12(floor(q * vec2(0.35, 0.33))))));
		beam = mix(1.0, beam, step(an.y, 0.7));
		float grain = fbm(vec2(q.x * 18.0, q.y * 1.3));
		col = mix(color_b * (0.7 + 0.6 * grain), tint_photo(photo, mean_color, color_a, recolor), beam);
		rough = mix(0.75, rough, beam);
		strength *= mix(0.3, 1.0, beam);
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	AO = shade;
	AO_LIGHT_AFFECT = 0.15;
	NORMAL = normalize((VIEW_MATRIX * vec4(tri_normal(normal_tex, p, w, n, strength), 0.0)).xyz);
}
