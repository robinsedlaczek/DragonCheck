class_name Mat
extends RefCounted
## Shorthands for materials.

static var _shaders: Dictionary = {}


static func shader(shader_name: String, params: Dictionary = {}) -> ShaderMaterial:
	if not _shaders.has(shader_name):
		_shaders[shader_name] = load("res://shaders/%s.gdshader" % shader_name)
	var m := ShaderMaterial.new()
	m.shader = _shaders[shader_name]
	for key in params:
		m.set_shader_parameter(key, params[key])
	return m


static func std(albedo: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	return m


## Self-illuminating material (neon, flames, treat glow).
static func glow(color: Color, energy: float = 3.0, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Translucent, additively glowing material (halo, wind veil).
static func halo(color: Color, energy: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


## Procedural surface (see shaders/surface.gdshader).
## mode: 0 noise, 1 masonry, 2 wooden planks, 3 roof shingles, 4 rock, 5 half-timbering/plaster, 6 straw
static func surface(mode: int, color_a: Color, color_b: Color, scale: float = 1.0, roughness: float = 0.85) -> ShaderMaterial:
	return shader("surface", {
		"mode": mode, "color_a": color_a, "color_b": color_b, "scale": scale, "roughness": roughness,
	})
