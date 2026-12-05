extends SceneTree
## Packs shading and roughness of the surfaces that come as single pictures into one (_orm.jpg:
## shading in red, roughness in green), then measures the mean color of every photographed surface and writes it to game/textures/sources.json
## ("mean": red, green, blue in linear light). The shaders divide by it, so that a surface can be
## tinted with the colors a world sets.
##
##   tools/godot.sh --headless -s ../tools/textures/measure.gd      (tools/textures/prepare.sh does it)


func _init() -> void:
	var path := "res://textures/sources.json"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for surface: String in data:
		if data[surface].has("pack"):
			var root := ProjectSettings.globalize_path("res://").path_join("..")
			var shade := Image.load_from_file(root.path_join(data[surface]["pack"][0]))
			var rough := Image.load_from_file(root.path_join(data[surface]["pack"][1]))
			var packed := Image.create(shade.get_width(), shade.get_height(), false, Image.FORMAT_RGB8)
			for y: int in shade.get_height():
				for x: int in shade.get_width():
					packed.set_pixel(x, y, Color(shade.get_pixel(x, y).r, rough.get_pixel(x, y).r, 0.0))
			packed.save_jpg(ProjectSettings.globalize_path("res://textures/%s_orm.jpg" % surface), 0.9)
			print("%-10s packed" % surface)
		var image := Image.load_from_file(ProjectSettings.globalize_path("res://textures/%s_albedo.jpg" % surface))
		image.resize(64, 64, Image.INTERPOLATE_LANCZOS)
		var sum := Vector3.ZERO
		for y: int in 64:
			for x: int in 64:
				var c := image.get_pixel(x, y).srgb_to_linear()
				sum += Vector3(c.r, c.g, c.b)
		sum /= 64.0 * 64.0
		data[surface]["mean"] = [snappedf(sum.x, 0.0001), snappedf(sum.y, 0.0001), snappedf(sum.z, 0.0001)]
		print("%-10s mean %.3f %.3f %.3f" % [surface, sum.x, sum.y, sum.z])
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t", true) + "\n")
	file.close()
	quit()
