extends TestSuite
## The graphics in steps and levels: what a level switches on, the choice in the settings, and that
## VR and the simple renderer keep the graphics of before.

var _level: int
var _active: Dictionary
var _allowed: bool


func before_each() -> void:
	_level = Gfx.level
	_active = Gfx.active.duplicate()
	_allowed = Gfx.allowed
	Gfx.allowed = true


func after_each() -> void:
	Game.close_current()
	Gfx.level = _level
	Gfx.active = _active
	Gfx.allowed = _allowed
	Game.mode = Game.Mode.SINGLE
	Players.assign(1)


func _environment(cfg: Dictionary = {}) -> Environment:
	var holder := Node3D.new()
	add_child(holder)
	var world := SkyKit.apply(holder, cfg)
	var env := world.environment
	remove_child(holder)
	holder.free()
	return env


func test_levels_build_on_each_other() -> void:
	ok(Gfx.level_count() >= 3, "there are several levels")
	eq(Gfx.level_steps(0).size(), 0, "the first level is the graphics of before: no step")
	var names := {}
	for i: int in Gfx.level_count():
		ok(not Gfx.level_name(i).is_empty() and not names.has(Gfx.level_name(i)), "level %d has a name of its own (%s)" % [i, Gfx.level_name(i)])
		names[Gfx.level_name(i)] = true
		ok(Gfx.level_text(i).begins_with(Gfx.level_name(i)), "and a sentence for the settings")
		for step: StringName in Gfx.level_steps(i):
			ok(Gfx.STEPS.has(step), "level %d only uses known steps (%s)" % [i, step])
		if i > 0:
			ok(Gfx.level_steps(i).size() > Gfx.level_steps(i - 1).size(), "level %d does more than the one below" % i)
			for step: StringName in Gfx.level_steps(i - 1):
				ok(Gfx.level_steps(i).has(step), "level %d keeps %s of the level below" % [i, step])
	between(Gfx.DEFAULT_LEVEL, 0, Gfx.level_count() - 1, "the level the game starts with exists")


func test_choosing_levels_and_steps() -> void:
	Gfx.set_level(1)
	eq(Gfx.active.size(), Gfx.level_steps(1).size(), "a level switches on its steps")
	ok(Gfx.has(Gfx.level_steps(1)[0]), "they count as on")
	eq(Gfx.describe(), "high", "the report names the level")
	Gfx.set_level(99)
	eq(Gfx.level, Gfx.level_count() - 1, "a level that does not exist becomes the highest")
	Gfx.set_level(0)
	eq(Gfx.active.size(), 0, "the first level switches everything off again")
	eq(Gfx.describe(), "standard", "and is called standard")
	ok(Gfx.set_from_text("ultra"), "--gfx=<level>")
	eq(Gfx.level, 2, "chooses the level")
	ok(Gfx.set_from_text("1"), "--gfx=<number>")
	eq(Gfx.level, 1, "as well")
	ok(Gfx.set_from_text("sdfgi, SSR"), "--gfx=<steps>")
	ok(Gfx.has(Gfx.SDFGI) and Gfx.has(Gfx.SSR) and Gfx.active.size() == 2, "switches on exactly those steps")
	eq(Gfx.describe(), "sdfgi,ssr", "the report lists them")
	ok(not Gfx.set_from_text("sdfgi,nonsense"), "an unknown step is refused")
	ok(not Gfx.set_from_text(""), "and so is nothing")
	ok(Gfx.has(Gfx.SDFGI) and Gfx.active.size() == 2, "and changes nothing")


func test_steps_in_the_environment() -> void:
	Gfx.set_level(0)
	var plain := _environment({"volumetric": 0.0004, "exposure": 1.1})
	eq(plain.tonemap_mode, Environment.TONE_MAPPER_ACES, "standard: the rendering of brightness of before")
	near(plain.tonemap_exposure, 1.1, 0.001, "with the exposure of the world")
	ok(not plain.sdfgi_enabled and not plain.ssil_enabled and not plain.ssr_enabled, "no bounced light, no reflections")
	ok(plain.ssao_enabled, "the shadows in corners were there before")
	Gfx.set_level(Gfx.level_count() - 1)
	var rich := _environment({"volumetric": 0.0004, "exposure": 1.1})
	eq(rich.tonemap_mode, Environment.TONE_MAPPER_AGX, "highest level: photographic rendering")
	ok(rich.sdfgi_enabled, "light bounces through the world")
	ok(rich.sdfgi_min_cell_size * 64.0 * pow(2.0, rich.sdfgi_cascades) > 1000.0, "far enough for worlds seen from the air")
	ok(rich.ssil_enabled, "light in corners")
	ok(rich.ssr_enabled, "reflections")
	ok(rich.volumetric_fog_enabled, "haze in the air")
	ok(Gfx.camera_attributes() is CameraAttributesPractical, "a lens for the blur in the distance")
	ok((Gfx.camera_attributes() as CameraAttributesPractical).dof_blur_far_distance > 150.0, "which leaves the dragons and the next rings sharp")
	# One step alone switches on only itself.
	Gfx.set_steps([Gfx.SSR])
	var one := _environment()
	ok(one.ssr_enabled and not one.sdfgi_enabled and not one.ssil_enabled, "one step alone switches on only itself")
	eq(one.tonemap_mode, Environment.TONE_MAPPER_ACES, "the rest stays as before")
	eq(Gfx.camera_attributes(), null, "no lens")


func test_haze_also_in_split_screen() -> void:
	Game.mode = Game.Mode.TWO_PLAYER
	Gfx.set_level(0)
	ok(not _environment({"volumetric": 0.0004}).volumetric_fog_enabled, "before, split screen had no haze")
	Gfx.set_steps([Gfx.HAZE])
	ok(_environment({"volumetric": 0.0004}).volumetric_fog_enabled, "with the step it has")
	ok(not _environment({"volumetric": 0.0}).volumetric_fog_enabled, "but only in worlds that have haze at all")


func test_sun_and_viewport() -> void:
	var view := SubViewport.new()
	add_child(view)
	Gfx.set_level(0)
	Gfx.apply_viewport(view)
	eq(view.msaa_3d, Viewport.MSAA_2X, "standard: edges smoothed as before")
	ok(not view.use_taa, "no smoothing over time")
	Gfx.set_steps([Gfx.MSAA4, Gfx.TAA])
	Gfx.apply_viewport(view)
	eq(view.msaa_3d, Viewport.MSAA_4X, "the step smooths edges with four samples")
	ok(view.use_taa, "and over time")
	remove_child(view)
	view.free()
	var sun := DirectionalLight3D.new()
	var bias := sun.shadow_normal_bias
	Gfx.set_level(0)
	Gfx.apply_sun(sun)
	eq(sun.shadow_normal_bias, bias, "standard leaves the sun alone")
	Gfx.set_steps([Gfx.SHADOWS])
	Gfx.apply_sun(sun)
	ok(sun.shadow_normal_bias <= 1.0, "finer shadows sit closer to what casts them")
	sun.free()


func test_vr_and_simple_renderer_keep_the_graphics_of_before() -> void:
	Gfx.set_level(Gfx.level_count() - 1)
	Gfx.allowed = false
	ok(not Gfx.has(Gfx.SDFGI) and not Gfx.has(Gfx.TONE), "no step counts as on")
	var env := _environment({"volumetric": 0.0004})
	eq(env.tonemap_mode, Environment.TONE_MAPPER_ACES, "the environment stays as before")
	ok(not env.sdfgi_enabled and not env.ssr_enabled, "without bounced light and reflections")
	eq(Gfx.camera_attributes(), null, "without a lens")
	ok(Gfx.describe().begins_with("standard"), "the report says so")


func test_setting_is_saved_and_shown() -> void:
	Game.set_graphics(1)
	eq(Gfx.level, 1, "Game.set_graphics chooses the level")
	eq(int(Save.setting("graphics", -1)), 1, "and remembers it in the save file")
	var menu := MainMenu.new()
	add_child(menu)
	menu._show_page("settings")
	menu.menu.select("graphics")
	menu._refresh()
	var seen := {}
	for i: int in Gfx.level_count():
		seen[Gfx.level] = true
		ok(menu._info.text.contains(Gfx.level_name()), "the settings explain the level %s" % Gfx.level_name())
		menu.menu._unhandled_input(action("ui_right"))
	eq(seen.size(), Gfx.level_count(), "every level can be chosen in the settings")
	eq(Gfx.level, 1, "once all the way round leads back")
	Gfx.allowed = false
	menu._show_page("settings")
	var shown := false
	for i: int in menu.menu._ids.size():
		if menu.menu._ids[i] == "graphics" and menu.menu._rows[i].visible:
			shown = true
	ok(not shown, "in VR the choice is not offered")
	remove_child(menu)
	menu.free()
	Game.set_graphics(Gfx.DEFAULT_LEVEL)


func test_moving_things_stay_out_of_the_bounced_light() -> void:
	var visual := DragonVisual.new()
	add_child(visual)
	visual.setup(DragonRegistry.by_id(Game.dragon_ids[0]))
	var meshes := visual.find_children("*", "GeometryInstance3D", true, false)
	ok(meshes.size() > 0, "a dragon consists of meshes")
	var all_dynamic := true
	for mesh: GeometryInstance3D in meshes:
		if mesh.gi_mode != GeometryInstance3D.GI_MODE_DYNAMIC:
			all_dynamic = false
	ok(all_dynamic, "all of them only receive the bounced light")
	remove_child(visual)
	visual.free()


func test_large_screens_are_upscaled() -> void:
	var budget := Gfx.pixel_budget
	Gfx.pixel_budget = Gfx.PIXEL_BUDGET
	Gfx.set_level(0)
	near(Gfx.upscale_factor(3840.0 * 2400.0), 1.0, 0.001, "standard works out every pixel, whatever the screen")
	Gfx.set_level(Gfx.DEFAULT_LEVEL)
	ok(Gfx.has(Gfx.UPSCALE), "the level the game starts with upscales large screens")
	near(Gfx.upscale_factor(1920.0 * 1080.0), 1.0, 0.001, "a Full HD screen is worked out in full")
	near(Gfx.upscale_factor(3840.0 * 1080.0), 1.0, 0.001, "so is the wide screen of the first benchmark runs")
	var big := Gfx.upscale_factor(3840.0 * 2400.0)
	near(big, 0.671, 0.005, "3840 x 2400 is worked out at about two thirds of width and height")
	near(big * big * 3840.0 * 2400.0, Gfx.PIXEL_BUDGET, 1000.0, "which is exactly the pixel budget")
	near(Gfx.upscale_factor(7680.0 * 4320.0), 0.6, 0.001, "never below 60 %, so the picture stays sharp")
	var view := SubViewport.new()
	add_child(view)
	Gfx.apply_viewport(view, 3840.0 * 2400.0)
	eq(view.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR2, "the picture is built from several frames (FSR 2)")
	near(view.scaling_3d_scale, big * Game.render_scale, 0.001, "at the reduced size")
	eq(view.msaa_3d, Viewport.MSAA_DISABLED, "which smooths the edges itself")
	Gfx.apply_viewport(view, 1920.0 * 1080.0)
	eq(view.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR, "a small screen is not upscaled")
	eq(view.msaa_3d, Viewport.MSAA_2X, "and keeps its edge smoothing")
	near(view.scaling_3d_scale, Game.render_scale, 0.001, "at full size")
	remove_child(view)
	view.free()
	Gfx.pixel_budget = budget


func test_photographed_surfaces_from_the_level_hoch_on() -> void:
	var red := Color(0.5, 0.16, 0.1)
	Gfx.set_level(0)
	ok(not Mat.uses_photo(&"masonry"), "standard uses no photographed surface")
	var computed := Mat.surface(1, red, red, 0.45, 0.85, &"masonry", 2.0)
	ok(computed.shader.resource_path.ends_with("surface.gdshader"), "a wall keeps its computed pattern")
	ok(Mat.terrain({}, true).shader.resource_path.ends_with("terrain.gdshader"), "and so does the terrain")
	Gfx.set_level(Gfx.DEFAULT_LEVEL)
	ok(Gfx.has(Gfx.PHOTO), "the level the game starts with includes photographed surfaces")
	ok(Mat.uses_photo(&"masonry"), "then a surface with a picture uses it")
	ok(not Mat.uses_photo(&"marzipan"), "a surface without a picture cannot")
	ok(not Mat.uses_photo(&""), "nor one that names none")
	var photo := Mat.surface(1, red, red, 0.45, 0.85, &"masonry", 2.0)
	ok(photo.shader.resource_path.ends_with("surface_photo.gdshader"), "the wall becomes a photographed one")
	ok(photo.get_shader_parameter("albedo_tex") is Texture2D, "with its color picture")
	ok(photo.get_shader_parameter("normal_tex") is Texture2D and photo.get_shader_parameter("orm_tex") is Texture2D, "its relief and its shading")
	eq(photo.get_shader_parameter("color_a"), red, "tinted with the color the world sets")
	near(photo.get_shader_parameter("tile"), float(Mat.photos()["masonry"]["metres"]) * 2.0, 0.001, "laid out at the size the world asks for")
	var mean: Vector3 = photo.get_shader_parameter("mean_color")
	ok(mean.x > 0.02 and mean.x < 0.9, "the mean color of the picture was measured")
	var plain := Mat.surface(1, red, red, 0.45)
	ok(plain.shader.resource_path.ends_with("surface.gdshader"), "a surface that names no picture stays computed")
	var ground := Mat.terrain({"snow_height": 270.0}, true)
	ok(ground.shader.resource_path.ends_with("terrain_photo.gdshader"), "a terrain that asks for it is photographed")
	near(ground.get_shader_parameter("snow_height"), 270.0, 0.001, "and keeps the settings of the world")
	ok(Mat.terrain({}).shader.resource_path.ends_with("terrain.gdshader"), "a terrain that does not ask stays computed")
	for surface: String in Mat.photos():
		var entry: Dictionary = Mat.photos()[surface]
		ok(float(entry["metres"]) > 0.3 and (entry["mean"] as Array).size() == 3, "%s has its size and its mean color" % surface)
	Gfx.allowed = false
	ok(not Mat.uses_photo(&"masonry"), "in VR the surfaces stay computed")


func test_computed_surfaces_take_photographed_detail() -> void:
	var grey := Color(0.74, 0.74, 0.72)
	Gfx.set_level(0)
	var plain := Mat.detail(Mat.shader("block"), &"plaster", 3.0)
	ok(plain.get_shader_parameter("detail_amount") == null, "standard: a house front stays as computed")
	ok(Mat.std_photo(grey, 0.7, &"concrete", 2.0) is StandardMaterial3D, "and plain concrete stays plain")
	Gfx.set_level(Gfx.DEFAULT_LEVEL)
	for shader: String in ["block", "city", "city_ground", "scifi_ground", "deathstar", "fields"]:
		var front := Mat.detail(Mat.shader(shader), &"plaster", 3.0, 0.8)
		near(front.get_shader_parameter("detail_amount"), 0.8, 0.001, "%s takes the grain of a photographed surface" % shader)
		ok(front.get_shader_parameter("detail_albedo") is Texture2D and front.get_shader_parameter("detail_normal") is Texture2D, "with its pictures")
		near(front.get_shader_parameter("detail_tile"), float(Mat.photos()["plaster"]["metres"]) * 3.0, 0.001, "at the size asked for")
	ok(Mat.detail(Mat.shader("block"), &"marzipan").get_shader_parameter("detail_amount") == null, "a picture that does not exist changes nothing")
	var concrete := Mat.std_photo(grey, 0.7, &"concrete", 2.0) as ShaderMaterial
	ok(concrete != null and concrete.shader.resource_path.ends_with("surface_photo.gdshader"), "plain concrete becomes photographed concrete")
	eq(concrete.get_shader_parameter("color_a"), grey, "in the color it had")


## How many surfaces under this node are photographed or carry photographed detail.
func _photographed(node: Node) -> int:
	var count := 0
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var instance := found as MeshInstance3D
		var materials: Array[Material] = [instance.material_override]
		if instance.mesh != null:
			for i in instance.mesh.get_surface_count():
				materials.append(instance.get_active_material(i))
		if instance.get_parent() is MultiMeshInstance3D:
			continue
		for material: Material in materials:
			var shaded := material as ShaderMaterial
			if shaded == null or shaded.shader == null:
				continue
			var path := shaded.shader.resource_path
			var detail: Variant = shaded.get_shader_parameter("detail_amount")
			if path.ends_with("_photo.gdshader") or (detail != null and float(detail) > 0.0):
				count += 1
	for found: Node in node.find_children("*", "MultiMeshInstance3D", true, false):
		var many := found as MultiMeshInstance3D
		var shaded := many.material_override as ShaderMaterial
		if shaded == null and many.multimesh != null and many.multimesh.mesh != null and many.multimesh.mesh.get_surface_count() > 0:
			shaded = many.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		if shaded != null and shaded.shader != null:
			var detail: Variant = shaded.get_shader_parameter("detail_amount")
			if shaded.shader.resource_path.ends_with("_photo.gdshader") or (detail != null and float(detail) > 0.0):
				count += 1
	return count


func test_every_world_has_photographed_surfaces_from_hoch_on() -> void:
	Game.opts["autopilot"] = "1"
	for track: TrackDefinition in Tracks.all():
		Game.track_id = track.id
		Gfx.set_level(0)
		Game.start_race()
		eq(_photographed(Game.current), 0, "%s: standard keeps the computed surfaces" % track.id)
		Gfx.set_level(Gfx.DEFAULT_LEVEL)
		Game.start_race()
		var count := _photographed(Game.current)
		ok(count > 0, "%s: from \"Hoch\" on it has photographed surfaces (%d)" % [track.id, count])
	Gfx.set_level(0)
	Game.show_meadow()
	eq(_photographed(Game.current), 0, "the dragon meadow: standard keeps the computed surfaces")
	Gfx.set_level(Gfx.DEFAULT_LEVEL)
	Game.show_meadow()
	ok(_photographed(Game.current) > 5, "the dragon meadow has photographed surfaces from \"Hoch\" on (%d)" % _photographed(Game.current))
	Game.close_current()
	Game.opts.erase("autopilot")
	Game.track_id = &"medieval"



func test_standard_costs_what_the_graphics_cost_before_the_levels() -> void:
	Gfx.set_level(0)
	eq(int(Gfx.sun_shadow_filter()), int(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM), "standard smooths the sun's shadows as before version 1.11 (medium)")
	eq(int(Gfx.sun_shadow_filter()), int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")), "that is the quality of the project settings")
	near(Gfx.upscale_factor(3840.0 * 1080.0), 1.0, 0.001, "and works out every pixel")
	Gfx.set_level(1)
	eq(int(Gfx.sun_shadow_filter()), int(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA), "'Hoch' has the finest shadows")
	Gfx.set_level(Gfx.DEFAULT_LEVEL)


func test_wolkenreich_is_clear_and_rich_in_contrast() -> void:
	Game.opts["autopilot"] = "1"
	Game.track_id = &"clouds"
	Game.start_race(false)
	var world := (Game.current as RaceScene).world
	var env: Environment = null
	var sun: DirectionalLight3D = null
	for child in world.get_children():
		if child is WorldEnvironment:
			env = (child as WorldEnvironment).environment
		if child is DirectionalLight3D:
			sun = child
	ok(env != null and sun != null, "Wolkenreich has its sky and its sun")
	ok(env.fog_density <= 0.0001, "hardly any fog (%.5f; 0.00035 before)" % env.fog_density)
	ok(not env.volumetric_fog_enabled, "no haze in the air")
	ok(env.fog_aerial_perspective <= 0.2, "the distance does not fade into the sky")
	ok(env.ambient_light_energy <= 0.9, "less light from all sides, so shadows are darker (%.2f; 1.3 before)" % env.ambient_light_energy)
	ok(sun.light_energy >= 2.2, "a stronger sun (%.1f; 1.9 before)" % sun.light_energy)
	ok(sun.light_energy / env.ambient_light_energy >= 2.5, "sun against shade: %.1f to 1 (1.5 to 1 before)" % (sun.light_energy / env.ambient_light_energy))
	ok(env.glow_intensity <= 0.35, "less glow around bright things")
	Game.close_current()
	Game.opts.erase("autopilot")
	Game.track_id = &"medieval"
