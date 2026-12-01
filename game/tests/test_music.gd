extends TestSuite
## 8-bit music: notation of every piece, the sound generator, and which piece plays when.

var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Game.close_current()
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Game.opts.erase("no-ceremony")
	Save.data["best"].clear()
	Players.assign(1)


func _run_seconds(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		t += STEP


## A sample of the rendered sound as a number from -128 to 127.
func _sample(bytes: PackedByteArray, i: int) -> int:
	return bytes[i] if bytes[i] < 128 else bytes[i] - 256


# ---------------------------------------------------------------- notation

func test_note_names_and_chords() -> void:
	eq(ChipSynth.note_midi("C4"), 60, "C4 is MIDI note 60")
	eq(ChipSynth.note_midi("A4"), 69, "A4 is the concert pitch")
	eq(ChipSynth.note_midi("F#5"), 78, "sharp")
	eq(ChipSynth.note_midi("Bb3"), 58, "flat")
	eq(ChipSynth.note_midi("H4"), -1, "unknown note names are rejected")
	eq(ChipSynth.note_midi("C"), -1, "a note needs an octave")
	near(ChipSynth.frequency(69), 440.0, 0.001, "A4 = 440 Hz")
	near(ChipSynth.frequency(81), 880.0, 0.001, "an octave higher = double the frequency")
	eq(Array(ChipSynth.chord("C")), [0, 0, 4, 7], "C major")
	eq(Array(ChipSynth.chord("Am")), [9, 0, 3, 7], "A minor")
	eq(Array(ChipSynth.chord("G7")), [7, 0, 4, 7, 10], "G seventh")
	eq(Array(ChipSynth.chord("Bb")), [10, 0, 4, 7], "B flat major")
	eq(ChipSynth.chord("Xy").size(), 0, "unknown chords are rejected")
	var bar: Array = ChipSynth.parse_melody("E5:2 r:2 G5:12")
	eq(bar.size(), 3, "three entries in the bar")
	eq(bar[0], [76, 2], "note and length")
	eq(bar[1], [-1, 2], "rest")
	ok(ChipSynth.parse_melody("E5 G5:2") == null, "a note without a length is an error")
	ok(ChipSynth.parse_melody("Q5:2") == null, "an unknown note is an error")


func test_every_piece_is_written_correctly() -> void:
	var ids := ChipSongs.ids()
	ok(ids.size() >= 10, "title music, victory tune and eight race pieces")
	for id in ids:
		var song := ChipSongs.by_id(id)
		var problems := ChipSynth.check(song)
		eq(problems.size(), 0, "%s: notation without errors%s" % [id, "" if problems.is_empty() else " (" + problems[0] + ")"])
		ok(ChipSynth.in_key_share(song) >= 0.95, "%s: the melody fits key and chords" % id)
		ok(String(song.get("name", "")) != "", "%s: has a name" % id)
		between(float(song["bpm"]), 90.0, 170.0, "%s: sensible tempo" % id)
	# The check really finds mistakes.
	var broken := ChipSongs.by_id(ChipSongs.VICTORY).duplicate(true)
	broken["sections"]["a"]["lead"][0] = "G5:2 C6:2"
	ok(ChipSynth.check(broken).size() > 0, "a bar that is too short is reported")
	broken = ChipSongs.by_id(ChipSongs.VICTORY).duplicate(true)
	broken["sections"]["a"]["chords"][1] = "Hm"
	ok(ChipSynth.check(broken).size() > 0, "an unknown chord is reported")
	broken = ChipSongs.by_id(ChipSongs.VICTORY).duplicate(true)
	broken["sections"]["a"]["lead"][3] = "F#5:4 C#6:4 G#5:8"
	ok(ChipSynth.in_key_share(broken) < 1.0, "notes outside the key are noticed")


func test_title_music_is_sophisticated() -> void:
	var title := ChipSongs.by_id(ChipSongs.TITLE)
	ok(ChipSynth.length_seconds(title) > 60.0, "the title music runs for more than a minute before it repeats")
	ok(title["sections"].size() >= 4, "it has several different parts")
	var used := {}
	for part: String in title["order"]:
		used[part] = true
	ok(used.size() >= 4, "and all of them are played")
	var theme: Array = title["sections"]["theme"]["lead"]
	var variation: Array = title["sections"]["variation"]["lead"]
	ok(theme != variation, "the variation differs from the theme")
	# The quiet middle part is in the minor key and softer.
	eq(String(title["sections"]["quiet"]["chords"][0]), "Am", "the middle part starts in the minor key")
	ok(float(title["sections"]["quiet"]["drum_vol"]) < 1.0, "with softer drums")
	# Catchy: the opening motif of the theme returns later in the theme.
	eq(String(theme[0]).substr(0, 14), String(theme[4]).substr(0, 14), "the opening motif comes back")


func test_every_track_has_its_own_piece() -> void:
	var seen := {}
	for def in Tracks.all():
		var id := ChipSongs.for_track(def.id)
		eq(id, def.id, "%s has its own piece" % def.display_name)
		var song := ChipSongs.by_id(id)
		var first := str(song["sections"][song["order"][0]]["lead"])
		ok(not seen.has(first), "%s: its melody is not used by another track" % def.display_name)
		seen[first] = true
		ok(first != str(ChipSongs.by_id(ChipSongs.TITLE)["sections"]["theme"]["lead"]), "%s: differs from the title music" % def.display_name)
	eq(ChipSongs.for_track(&"unknown_track"), ChipSongs.TITLE, "a track without a piece gets the title music")
	# The characters differ: slow and dreamy in the clouds, fast in the neon city, minor on the Death Star.
	ok(float(ChipSongs.by_id(&"clouds")["bpm"]) < float(ChipSongs.by_id(&"scifi")["bpm"]) - 30.0, "Wolkenreich is much slower than Neonstadt")
	eq(String(ChipSongs.by_id(&"deathstar")["scale"]), "minor", "Todesstern is in a minor key")
	eq(String(ChipSongs.by_id(&"volcano")["scale"]), "phrygian", "Vulkaninsel uses the dark Phrygian mode")
	eq(String(ChipSongs.by_id(&"medieval")["scale"]), "dorian", "Burg Drachenfels uses a church mode")
	eq(int(ChipSongs.by_id(&"medieval")["steps"]), 12, "and a dance rhythm in 6/8 time")


# ---------------------------------------------------------------- sound generator

func test_rendering_gives_8_bit_sound() -> void:
	var song := ChipSongs.by_id(ChipSongs.VICTORY)
	var bytes := ChipSynth.render(song, 2)
	var expected := int(round(2 * 16 * ChipSynth.step_seconds(song) * ChipSynth.RATE))
	eq(bytes.size(), expected, "two bars have exactly the expected length (one byte per sample = 8 bit)")
	var loud := 0
	var peak := 0
	var distinct := {}
	for i in range(0, bytes.size(), 3):
		var v := _sample(bytes, i)
		peak = maxi(peak, absi(v))
		distinct[v] = true
		if absi(v) > 20:
			loud += 1
	ok(peak > 50, "the piece is clearly audible")
	ok(loud > bytes.size() / 3 / 4, "and not just a few clicks")
	ok(distinct.size() > 20, "the sound uses many of the 256 levels")
	var stream := ChipSynth.stream(bytes)
	eq(stream.format, AudioStreamWAV.FORMAT_8_BITS, "the stream is 8-bit sound")
	eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "it repeats")
	eq(stream.loop_end, bytes.size(), "from the very end back to the beginning")
	eq(stream.mix_rate, ChipSynth.RATE, "with the sample rate of the generator")


func test_rendering_is_the_same_every_time_and_follows_the_notes() -> void:
	var song := ChipSongs.by_id(&"medieval")
	var a := ChipSynth.render(song, 1)
	var b := ChipSynth.render(song, 1)
	eq(a, b, "the same piece gives the same sound every time")
	var other := ChipSynth.render(ChipSongs.by_id(&"deathstar"), 1)
	ok(a != other, "different pieces sound different")
	# A bar with only rests and without accompaniment is silent.
	var silent := {"id": "silent", "bpm": 120.0, "order": ["a"], "arp_vol": 0.0, "bass_vol": 0.0, "drum_vol": 0.0,
		"sections": {"a": {"chords": ["C"], "lead": ["r:16"]}}}
	var nothing := ChipSynth.render(silent)
	var noise := 0
	for i in nothing.size():
		if nothing[i] != 0:
			noise += 1
	eq(noise, 0, "rests are silent")
	# One long note: a square wave with the right pitch (count the rising edges).
	silent["sections"]["a"]["lead"] = ["A4:16"]
	silent["vibrato"] = false
	var tone := ChipSynth.render(silent)
	var edges := 0
	var count := mini(tone.size(), ChipSynth.RATE)
	for i in range(1, count):
		if _sample(tone, i - 1) <= 0 and _sample(tone, i) > 0:
			edges += 1
	near(float(edges) * ChipSynth.RATE / count, 440.0, 6.0, "A4 sounds at 440 Hz")


# ---------------------------------------------------------------- music in the game

func test_title_music_on_the_meadow() -> void:
	Music.stop(0.0)
	eq(Music.wanted, &"", "nothing is asked for after stop")
	Game.show_meadow()
	eq(Music.wanted, ChipSongs.TITLE, "on the dragon meadow the title music plays")


func test_race_music_follows_the_track() -> void:
	for id: StringName in [&"deathstar", &"clouds"]:
		Music.play(ChipSongs.TITLE)
		scene = make_race(id)
		eq(Music.wanted, ChipSongs.TITLE, "before the start the piece of the track is not playing yet")
		start_race(scene)
		eq(Music.wanted, id, "from the start signal the piece of the track plays (%s)" % id)
		free_scene(scene)
		scene = null


func test_countdown_is_quiet_and_victory_tune_at_the_end() -> void:
	Game.opts["autopilot"] = "1"
	Game.track_id = &"scifi"
	Game.show_meadow()
	Game.start_race()
	eq(Music.wanted, &"", "the title music fades out for the countdown")
	Game.close_current()
	scene = make_race(&"scifi")
	start_race(scene)
	_run_seconds(0.5)
	scene.jump_to_ceremony(0)
	eq(Music.wanted, ChipSongs.VICTORY, "at the victory ceremony the victory tune plays")
	free_scene(scene)
	scene = make_race(&"scifi", 0, Game.Mode.TRAINING, false)
	start_race(scene)
	eq(Music.wanted, &"scifi", "training has the piece of the track too")
	scene.jump_to_ceremony(0)
	eq(Music.wanted, ChipSongs.VICTORY, "and the victory tune at the result")


func test_music_can_be_switched_off() -> void:
	var before := Music.enabled
	Music.set_enabled(false)
	ok(not Music.enabled, "music is off")
	ok(not bool(Save.setting("music", true)), "the choice is saved")
	ok(not Music.audible(), "nothing can be heard")
	Music.play(ChipSongs.TITLE)
	eq(Music.wanted, ChipSongs.TITLE, "the game still knows which piece belongs here")
	eq(Music.playing, &"", "but nothing plays")
	Music.set_enabled(true)
	ok(Music.enabled and bool(Save.setting("music", false)), "music is on again and saved")
	Music.set_enabled(before)
	# The settings page has the entry.
	var menu := MainMenu.new()
	add_child(menu)
	menu._show_page("settings")
	menu.menu.select("music")
	var was := Music.enabled
	menu._on_changed("music", 1)
	eq(Music.enabled, not was, "the entry Musik in the settings switches the music")
	menu._on_changed("music", 1)
	eq(Music.enabled, was, "and back again")
	remove_child(menu)
	menu.free()
