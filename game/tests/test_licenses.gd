extends TestSuite
## Components from others: the license texts that have to go with every copy of the game
## (THIRD-PARTY-LICENSES.txt, written by tools/write-licenses.sh) are there and up to date.


func _root() -> String:
	return ProjectSettings.globalize_path("res://").path_join("..")


func test_license_file_fits_the_engine_in_use() -> void:
	var path := _root().path_join("THIRD-PARTY-LICENSES.txt")
	ok(FileAccess.file_exists(path), "THIRD-PARTY-LICENSES.txt exists")
	var text := FileAccess.get_file_as_string(path)
	var version := String(Engine.get_version_info()["string"])
	ok(text.contains("Godot Engine %s" % version), "it was written for the engine version in use (%s; else run tools/write-licenses.sh)" % version)
	ok(text.contains(Engine.get_license_text().strip_edges()), "it contains the license text of the engine")
	var missing := PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		if not text.contains(String(component["name"])):
			missing.append(String(component["name"]))
	eq(missing.size(), 0, "every component built into the engine is named (missing: %s)" % ", ".join(missing))
	var texts := Engine.get_license_info()
	var without_text := 0
	for name: String in texts:
		if not text.contains(String(texts[name]).strip_edges().left(200)):
			without_text += 1
	eq(without_text, 0, "the text of every license is included (%d licenses)" % texts.size())


func test_recorded_instruments_are_credited() -> void:
	var text := FileAccess.get_file_as_string(_root().path_join("THIRD-PARTY-LICENSES.txt"))
	ok(text.contains("VSCO 2: Community Edition"), "the instrument collection is named")
	ok(text.contains("Versilian Studios"), "and its makers")
	ok(text.contains("CC0 1.0"), "and its license")
	ok(FileAccess.file_exists(_root().path_join("docs/licenses.md")), "the overview of all licenses exists")
	# The game contains the finished music only, never the recordings themselves.
	var recordings := 0
	var dir := DirAccess.open("res://audio/music")
	if dir != null:
		for file in dir.get_files():
			if file.get_extension().to_lower() == "wav":
				recordings += 1
	eq(recordings, 0, "no recordings of the collection lie in the game")
