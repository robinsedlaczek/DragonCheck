class_name Mat
extends RefCounted
## Shorthands for materials.

static var _shaders: Dictionary = {}
## The photographed surfaces of the game (res://textures/sources.json): name -> where it comes
## from, its size in metres and its mean color.
static var _photos: Dictionary = {}
static var _photo_textures: Dictionary = {}
## How strongly the relief of a photographed surface shows (1 = as photographed).
const PHOTO_RELIEF := {&"roof": 1.8, &"planks": 1.3, &"thatch": 1.5, &"brick": 1.4}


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


## The photographed surfaces: name -> description (see tools/textures/fetch.py).
static func photos() -> Dictionary:
	if _photos.is_empty() and FileAccess.file_exists("res://textures/sources.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://textures/sources.json"))
		if parsed is Dictionary:
			_photos = parsed
	return _photos


## Whether the surface with this name is shown as a photograph: it has to exist, and the graphics
## level has to include photographed surfaces.
static func uses_photo(photo: StringName) -> bool:
	return photo != &"" and Gfx.has(Gfx.PHOTO) and photos().has(String(photo))


## One picture of a photographed surface: kind is "albedo", "normal" or "orm".
static func photo_texture(photo: StringName, kind: String) -> Texture2D:
	var key := "%s_%s" % [photo, kind]
	if not _photo_textures.has(key):
		_photo_textures[key] = load("res://textures/%s.jpg" % key)
	return _photo_textures[key]


## The mean color of a photographed surface (linear light).
static func photo_mean(photo: StringName) -> Vector3:
	var mean: Array = photos()[String(photo)].get("mean", [0.3, 0.3, 0.3])
	return Vector3(mean[0], mean[1], mean[2])


## A photographed surface tinted with two colors (see shaders/surface_photo.gdshader).
## size: how many times its true size the picture is laid out. mode 5 adds half-timbering beams.
static func photographed(photo: StringName, color_a: Color, color_b: Color, size: float = 1.0, mode: int = 0, scale: float = 1.0) -> ShaderMaterial:
	return shader("surface_photo", {
		"relief": float(PHOTO_RELIEF.get(photo, 1.0)),
		"albedo_tex": photo_texture(photo, "albedo"), "normal_tex": photo_texture(photo, "normal"),
		"orm_tex": photo_texture(photo, "orm"), "mean_color": photo_mean(photo),
		"tile": float(photos()[String(photo)].get("metres", 2.0)) * size,
		"color_a": color_a, "color_b": color_b, "mode": mode, "scale": scale,
	})


## Like std, but from the graphics level "Hoch" on the photographed surface in this color
## (for things without metal: concrete, asphalt, bark).
static func std_photo(albedo: Color, roughness: float, photo: StringName, photo_size: float = 1.0) -> Material:
	if uses_photo(photo):
		return photographed(photo, albedo, albedo.darkened(0.15), photo_size)
	return std(albedo, roughness)


## Lends a computed surface (a shader with detail.gdshaderinc) the grain, relief and roughness of a
## photographed one, from the graphics level "Hoch" on. size: how many times its true size.
static func detail(material: ShaderMaterial, photo: StringName, size: float = 1.0, amount: float = 1.0, relief: float = 1.0) -> ShaderMaterial:
	if uses_photo(photo):
		material.set_shader_parameter("detail_albedo", photo_texture(photo, "albedo"))
		material.set_shader_parameter("detail_normal", photo_texture(photo, "normal"))
		material.set_shader_parameter("detail_orm", photo_texture(photo, "orm"))
		material.set_shader_parameter("detail_mean", photo_mean(photo))
		material.set_shader_parameter("detail_tile", float(photos()[String(photo)].get("metres", 2.0)) * size)
		material.set_shader_parameter("detail_amount", amount)
		material.set_shader_parameter("detail_relief", relief)
	return material


## The terrain: computed (shaders/terrain.gdshader), or with photographed grass and rock from the
## graphics level "Hoch" on if photo is true (shaders/terrain_photo.gdshader).
static func terrain(params: Dictionary = {}, photo: bool = false) -> ShaderMaterial:
	if not (photo and uses_photo(&"grass") and uses_photo(&"rock")):
		return shader("terrain", params)
	var all := params.duplicate()
	for part: StringName in [&"grass", &"rock"]:
		for kind: String in ["albedo", "normal", "orm"]:
			all["%s_%s" % [part, kind]] = photo_texture(part, kind)
		all["%s_mean" % part] = photo_mean(part)
		all["%s_tile" % part] = float(photos()[String(part)].get("metres", 2.0))
	return shader("terrain_photo", all)


## Procedural surface (see shaders/surface.gdshader).
## mode: 0 noise, 1 masonry, 2 wooden planks, 3 roof shingles, 4 rock, 5 half-timbering/plaster, 6 straw
## photo: name of a photographed surface that takes its place from the graphics level "Hoch" on
## (photo_size: how many times its true size it is laid out).
static func surface(mode: int, color_a: Color, color_b: Color, scale: float = 1.0, roughness: float = 0.85, photo: StringName = &"", photo_size: float = 1.0) -> ShaderMaterial:
	if uses_photo(photo):
		return photographed(photo, color_a, color_b, photo_size, mode, scale)
	return shader("surface", {
		"mode": mode, "color_a": color_a, "color_b": color_b, "scale": scale, "roughness": roughness,
	})
