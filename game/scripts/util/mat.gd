class_name Mat
extends RefCounted
## Kurzschreibweisen fuer Materialien.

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


## Selbstleuchtendes Material (Neon, Flammen, Leckerli-Schein).
static func glow(color: Color, energy: float = 3.0, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Durchscheinendes, additiv leuchtendes Material (Lichthof, Windschleier).
static func halo(color: Color, energy: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


## Prozedurale Oberflaeche (siehe shaders/surface.gdshader).
## mode: 0 Rauschen, 1 Mauerwerk, 2 Holzbretter, 3 Dachschindeln, 4 Fels, 5 Fachwerk/Putz, 6 Stroh
static func surface(mode: int, color_a: Color, color_b: Color, scale: float = 1.0, roughness: float = 0.85) -> ShaderMaterial:
	return shader("surface", {
		"mode": mode, "color_a": color_a, "color_b": color_b, "scale": scale, "roughness": roughness,
	})
