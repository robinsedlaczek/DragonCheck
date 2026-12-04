extends SceneTree
## Writes the license texts of the Godot engine and of everything built into it to a file:
##   tools/godot.sh --headless --script <path of this file> -- <output file>
## The engine itself knows which components it contains, so the file always fits the engine
## version the game is built with. Used by tools/write-licenses.sh.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("output file missing")
		quit(1)
		return
	var lines := PackedStringArray()
	lines.append("DragonCheck - components from others and their licenses")
	lines.append("")
	lines.append("This file belongs to every copy of the game that is passed on.")
	lines.append("It is written by tools/write-licenses.sh; do not edit it by hand.")
	lines.append("")
	lines.append("=".repeat(78))
	lines.append("Music")
	lines.append("=".repeat(78))
	lines.append("")
	lines.append("The string instruments are recordings from the")
	lines.append("VSCO 2: Community Edition by Versilian Studios LLC / Sam Gossner,")
	lines.append("http://vis.versilstudios.net/vsco-community.html")
	lines.append("https://github.com/sgossner/VSCO-2-CE")
	lines.append("released under CC0 1.0 Universal (public domain dedication),")
	lines.append("https://creativecommons.org/publicdomain/zero/1.0/")
	lines.append("")
	lines.append("=".repeat(78))
	lines.append("Engine")
	lines.append("=".repeat(78))
	lines.append("")
	lines.append("This game uses Godot Engine, available under the following license:")
	lines.append("")
	lines.append("Godot Engine %s" % Engine.get_version_info()["string"])
	lines.append("https://godotengine.org")
	lines.append("")
	lines.append(Engine.get_license_text())
	lines.append("")
	lines.append("=".repeat(78))
	lines.append("Components built into the Godot Engine")
	lines.append("=".repeat(78))
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append(String(component["name"]))
		for part: Dictionary in component["parts"]:
			for copyright: String in part["copyright"]:
				lines.append("    (c) %s" % copyright)
			lines.append("    License: %s" % part["license"])
	lines.append("")
	lines.append("=".repeat(78))
	lines.append("License texts")
	lines.append("=".repeat(78))
	var texts := Engine.get_license_info()
	var names := texts.keys()
	names.sort()
	for name: String in names:
		lines.append("")
		lines.append("-".repeat(78))
		lines.append(name)
		lines.append("-".repeat(78))
		lines.append(String(texts[name]))
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		push_error("cannot write %s" % args[0])
		quit(1)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("License texts written: %s (%d components, %d license texts)" % [args[0], Engine.get_copyright_info().size(), texts.size()])
	quit(0)
