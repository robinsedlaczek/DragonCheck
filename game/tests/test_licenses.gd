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


func test_license_file_is_the_text_the_game_builds() -> void:
	var file := FileAccess.get_file_as_string(_root().path_join("THIRD-PARTY-LICENSES.txt")).replace("\r\n", "\n")
	ok(file == Licenses.text(false), "the file is exactly the text of the game with English headings (else run tools/write-licenses.sh)")
	var german := Licenses.text(true)
	ok(german.contains("Spiel-Engine") and german.contains("Lizenztexte"), "the game shows it with German headings")
	ok(german.contains(Engine.get_license_text().strip_edges()), "with the license of the engine in its original wording")
	var texts := Engine.get_license_info()
	var missing := 0
	for name: String in texts:
		if not german.contains(String(texts[name])):
			missing += 1
	eq(missing, 0, "and every license text in full")
	var photos := Mat.photos()
	ok(photos.size() >= 14, "the surfaces from others are listed (%d)" % photos.size())
	for surface: String in photos:
		var entry: Dictionary = photos[surface]
		eq(entry["license"], "CC0 1.0", "%s is free of conditions" % surface)
		ok(german.contains(String(entry["page"])) and file.contains(String(entry["page"])), "credit for the surface %s with its page" % surface)
		ok(file.contains(String(entry["title"])), "and its name (%s)" % entry["title"])
		for kind: String in ["albedo", "normal", "orm"]:
			ok(ResourceLoader.exists("res://textures/%s_%s.jpg" % [surface, kind]), "%s has its %s picture" % [surface, kind])
	var pictures := 0
	for name: String in DirAccess.get_files_at("res://textures"):
		if name.ends_with(".jpg"):
			pictures += 1
			ok(photos.has(name.get_slice("_", 0)), "the picture %s belongs to a listed surface" % name)
	eq(pictures, photos.size() * 3, "no picture without a source")
	for source: String in Licenses.SURFACE_TERMS:
		ok(file.contains(Licenses.SURFACE_TERMS[source]), "the terms of %s are linked" % source)
	var sounds := Licenses.sounds()
	ok(sounds.size() >= 1, "the recorded sounds are listed (%d)" % sounds.size())
	var listed := {}
	for sound: String in sounds:
		var entry: Dictionary = sounds[sound]
		eq(entry["license"], "CC0 1.0", "the recording %s is free of conditions" % sound)
		ok(german.contains(String(entry["page"])) and file.contains(String(entry["page"])), "credit for the recording %s with its page" % sound)
		ok(file.contains(String(entry["author"])), "and its author (%s)" % entry["author"])
		ok((entry["files"] as Array).size() >= 1, "%s has files" % sound)
		ok(String(entry.get("sound", "")) != "", "%s says under which name the game plays it" % sound)
		for name: String in entry["files"]:
			listed[name] = true
			ok(ResourceLoader.exists("res://sounds/%s" % name), "the file %s exists" % name)
	var recordings := 0
	for name: String in DirAccess.get_files_at("res://sounds"):
		if name.ends_with(".wav") or name.ends_with(".ogg") or name.ends_with(".mp3"):
			recordings += 1
			ok(listed.has(name), "the recording %s belongs to a listed source" % name)
	eq(recordings, listed.size(), "no recording without a source")
	for source: String in Licenses.SOUND_TERMS:
		ok(file.contains(Licenses.SOUND_TERMS[source]), "the terms of %s are linked" % source)
	for line: String in Licenses.MUSIC_CREDIT:
		ok(german.contains(line) and file.contains(line), "credit for the instruments: %s" % line)
	var dir := ProjectSettings.globalize_path("user://licenses_test.txt")
	ok(Licenses.write(dir), "the text can be written to a file")
	eq(FileAccess.get_file_as_string(dir), Licenses.text(false), "which then holds the same text")
	DirAccess.remove_absolute(dir)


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
