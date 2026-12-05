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
	ok(ids.size() >= 10, "spare piece, victory tune and eight race pieces")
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


func test_spare_piece_has_several_parts() -> void:
	var title := ChipSongs.by_id(ChipSongs.SPARE)
	ok(ChipSynth.length_seconds(title) > 60.0, "the spare piece runs for more than a minute before it repeats")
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
		ok(first != str(ChipSongs.by_id(ChipSongs.SPARE)["sections"]["theme"]["lead"]), "%s: differs from the spare piece" % def.display_name)
	eq(ChipSongs.for_track(&"unknown_track"), ChipSongs.SPARE, "a track without a piece gets the spare piece")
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
	eq(Music.wanted, StringPieces.MEADOW, "on the dragon meadow its own piece plays")
	ok(not ChipSongs.has(StringPieces.MEADOW), "it is not one of the 8-bit pieces")
	ok(Music.has_piece(StringPieces.MEADOW) and Music.has_piece(&"deathstar") and not Music.has_piece(&"nothing"), "the music knows the piece of the meadow and the 8-bit pieces")
	Music.play(&"nothing")
	eq(Music.wanted, ChipSongs.SPARE, "an unknown piece falls back to the spare piece")


func test_race_music_follows_the_track() -> void:
	for id: StringName in [&"deathstar", &"clouds"]:
		Music.play(StringPieces.MEADOW)
		scene = make_race(id)
		eq(Music.wanted, StringPieces.MEADOW, "before the start the piece of the track is not playing yet")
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
	Music.play(StringPieces.MEADOW)
	eq(Music.wanted, StringPieces.MEADOW, "the game still knows which piece belongs here")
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


# ---------------------------------------------------------------- strings on the dragon meadow

## A very short piece in the notation of the string music (for quick rendering in tests).
func _small_piece() -> Dictionary:
	return {
		"id": "small", "name": "Test", "key": "D", "bar_seconds": 2.0,
		"bars": [
			{"bass": ["D2"], "pad": ["F#3", "A3"], "melody": [["F#5", 0, 6]]},
			{"bass": ["A1"], "pad": ["E3", "A3"], "melody": [["E5", 2, 4]]},
		],
	}


## Loudness (root mean square) of a stretch of 16-bit stereo sound, both ears together.
func _rms(bytes: PackedByteArray, from_frame: int, frames: int) -> float:
	var sum := 0.0
	for i in range(from_frame, from_frame + frames):
		var l := bytes.decode_s16(i * 4)
		var r := bytes.decode_s16(i * 4 + 2)
		sum += float(l) * l + float(r) * r
	return sqrt(sum / (frames * 2))


func test_fallback_piece_of_the_meadow_is_calm_and_written_for_many_strings() -> void:
	var piece := StringPieces.meadow()
	eq(StringPieces.check(piece).size(), 0, "the notation of the piece has no errors")
	ok(StringSynth.length_seconds(piece) >= 60.0, "it runs for at least a minute before it repeats")
	ok(float(piece["bar_seconds"]) >= 4.0, "calm: every chord sounds for several seconds")
	var bars: Array = piece["bars"]
	ok(bars.size() >= 8, "it has many bars")
	# Many strings: in every bar low strings, a chord of middle strings and a melody play together.
	var fewest := 999
	var thin := 0
	var fast := 0
	for bar: Dictionary in bars:
		fewest = mini(fewest, StringSynth.players_in_bar(bar))
		if (bar["bass"] as Array).is_empty() or (bar["pad"] as Array).size() < 3 or (bar["melody"] as Array).is_empty():
			thin += 1
		for m: Array in bar["melody"]:
			if int(m[2]) < 2:
				fast += 1
	eq(thin, 0, "every bar has low strings, a full chord and a melody")
	ok(fewest >= 10, "at least ten string instruments play at any time (fewest: %d)" % fewest)
	eq(fast, 0, "calm: the melody has no quick notes")
	# All notes belong to D major.
	var scale := [2, 4, 6, 7, 9, 11, 1]
	var outside := 0
	var lowest := 200
	var highest := 0
	for midi in StringPieces.all_notes(piece):
		if not scale.has(midi % 12):
			outside += 1
		lowest = mini(lowest, midi)
		highest = maxi(highest, midi)
	eq(outside, 0, "all notes belong to the key of D major")
	ok(highest - lowest >= 36, "full: the notes span more than three octaves, from deep to high strings")
	# Soft: slow fading in and out, a long reverb.
	ok(float(StringSynth.VOICES["pad"]["attack"]) >= 1.0 and float(StringSynth.VOICES["bass"]["attack"]) >= 1.0, "soft: the chords fade in over more than a second")
	ok(float(StringSynth.VOICES["pad"]["release"]) >= 2.0, "and fade out slowly")
	ok(StringSynth.FEEDBACK > 0.8 and StringSynth.WET > 0.3, "spherical: a large hall with a long reverb")
	# The check finds mistakes.
	var broken := piece.duplicate(true)
	broken["bars"][0]["pad"][0] = "X9"
	ok(StringPieces.check(broken).size() > 0, "an unknown note is reported")
	broken = piece.duplicate(true)
	broken["bars"][1]["melody"] = [["F#5", 0, 5], ["D5", 3, 3]]
	ok(StringPieces.check(broken).size() > 0, "overlapping melody notes are reported")


func test_string_sound_is_soft_wide_and_repeats_without_a_break() -> void:
	var piece := _small_piece()
	var bytes := StringSynth.render(piece)
	var frames := bytes.size() / 4
	eq(frames, int(round(4.0 * StringSynth.RATE)), "two bars of two seconds, four bytes per moment (16 bit, two ears)")
	var peak := 0
	var differ := 0
	for i in range(0, frames, 3):
		var l := bytes.decode_s16(i * 4)
		var r := bytes.decode_s16(i * 4 + 2)
		peak = maxi(peak, maxi(absi(l), absi(r)))
		if absi(l - r) > 200:
			differ += 1
	between(float(peak), 20000.0, 32000.0, "loud enough, but nothing is cut off")
	ok(differ > frames / 3 / 4, "wide: the left and the right ear hear different things")
	# Soft: no hard beginning of a note anywhere - neighbouring moments never jump far apart.
	var biggest_step := 0
	var before := bytes.decode_s16(0)
	for i in range(1, frames):
		var v := bytes.decode_s16(i * 4)
		biggest_step = maxi(biggest_step, absi(v - before))
		before = v
	ok(biggest_step < 6000, "soft: the sound never jumps (largest step %d of 32767)" % biggest_step)
	var seam := absi(bytes.decode_s16(0) - bytes.decode_s16((frames - 1) * 4))
	ok(seam <= biggest_step, "it repeats without a click: the end runs smoothly into the beginning")
	# The second bar starts softly (its notes fade in), yet the hall still carries the first bar.
	var half := StringSynth.RATE / 10
	ok(_rms(bytes, 0, half) > 50.0, "the beginning is not silent: the end of the piece still sounds in the hall")
	# The same piece gives the same sound; another piece sounds different.
	eq(StringSynth.render(piece), bytes, "the same piece gives the same sound every time")
	var other := piece.duplicate(true)
	other["bars"][0]["melody"] = [["A5", 0, 6]]
	ok(StringSynth.render(other) != bytes, "another melody sounds different")
	var stream := StringSynth.stream(bytes)
	eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, "16-bit sound")
	ok(stream.stereo, "in stereo")
	eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "it repeats")
	eq(stream.loop_end, frames, "from the very end back to the beginning")


func test_string_tone_is_mellow() -> void:
	# One period of the tone: a saw wave without sharp overtones.
	var low := StringSynth._table(110.0)
	var high := StringSynth._table(1760.0)
	eq(low.size(), StringSynth.TABLE, "one period of the tone")
	var peak := 0.0
	for v in low:
		peak = maxf(peak, absf(v))
	near(peak, 1.0, 0.001, "at full level")
	# A high note has only a few overtones, so its wave is nearly round: small steps.
	var step_low := 0.0
	var step_high := 0.0
	for i in range(1, StringSynth.TABLE):
		step_low = maxf(step_low, absf(low[i] - low[i - 1]))
		step_high = maxf(step_high, absf(high[i] - high[i - 1]))
	ok(step_high < step_low, "high notes are rounder than low ones (no overtones above 4 kHz)")
	ok(step_low < 0.25, "even low notes have no hard edge")


func test_rendered_strings_are_kept_in_a_file() -> void:
	var dir := "user://music_test"
	var piece := _small_piece()
	var path := StringSynth.cache_path(piece, dir)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var first := StringSynth.cached(piece, dir)
	ok(FileAccess.file_exists(path), "after rendering the sound is written to a file")
	eq(FileAccess.get_file_as_bytes(path), first, "the file holds exactly the rendered sound")
	var second := StringSynth.cached(piece, dir)
	eq(second, first, "the next time the same sound comes from the file")
	var other := piece.duplicate(true)
	other["bar_seconds"] = 1.5
	ok(StringSynth.cache_path(other, dir) != path, "a changed piece gets another file")
	StringSynth.cached(other, dir)
	ok(not FileAccess.file_exists(path), "and the file of the old version is removed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StringSynth.cache_path(other, dir)))


# ---------------------------------------------------------------- pieces played by recorded instruments

func test_meadow_piece_is_calm_cheerful_and_has_few_strings() -> void:
	var piece := Scores.meadow()
	eq(Scores.MEADOW, StringPieces.MEADOW, "the piece of the meadow keeps its id")
	eq(Scores.check(piece).size(), 0, "the notation of the piece has no errors")
	ok(Scores.length_seconds(piece) >= 60.0, "it runs for more than a minute before it repeats (%.1f s)" % Scores.length_seconds(piece))
	# Cheerful: G major, and nothing outside its scale.
	var scale := [7, 9, 11, 0, 2, 4, 6]
	var outside := 0
	for midi in Scores.all_notes(piece):
		if not scale.has(midi % 12):
			outside += 1
	eq(outside, 0, "every note belongs to G major")
	eq((Scores.as_numbers(piece)["roots"] as Array)[0], 7, "it begins on G")
	# Calm: slow, and the tune moves in long notes.
	var quarter := float(piece["bar_seconds"]) / 4.0
	between(60.0 / quarter, 60.0, 84.0, "a calm pace (%.0f quarter notes per minute)" % (60.0 / quarter))
	var beats := 0.0
	var melody: Array = Scores.as_numbers(piece)["voices"]["melody"]
	for note: Array in melody:
		beats += float(note[2])
	ok(beats / melody.size() * float(piece["bar_seconds"]) / int(piece["beats"]) >= 0.9, "the notes of the tune last about a second on average")
	var hits: Dictionary = Scores.as_numbers(piece)["hits"]
	var drums := 0
	for voice: String in hits:
		for hit: Array in hits[voice]:
			if ["bd", "snare", "tap", "roll"].has(hit[0]):
				drums += 1
	ok(drums <= (piece["bars"] as Array).size() / 4, "no drums that drive (%d beats in the whole piece)" % drums)
	# Fewer strings, and the instruments that make it wide.
	var bowed := 0
	var named := {}
	for part: Dictionary in piece["parts"]:
		var instrument := String(part["instrument"])
		named[instrument] = true
		if ["violins", "violas", "cellos", "contrabass", "violins_trem", "violas_trem", "cellos_trem"].has(instrument):
			bowed += 1
			ok(float(part["db"]) <= -10.0, "the bowed strings (%s) stay in the background" % instrument)
	eq(bowed, 1, "only one part of bowed strings is left")
	for instrument: String in ["harp", "flute", "horn", "tuba", "bells"]:
		ok(named.has(instrument), "the piece is written for other instruments: %s" % instrument)
	var ogg := Music.file_stream(Scores.MEADOW) as AudioStreamOggVorbis
	ok(ogg != null and ogg.loop, "its sound file repeats")
	if ogg != null:
		near(ogg.get_length(), Scores.length_seconds(piece), 0.05, "and is as long as the written piece")


func test_meadow_music_comes_from_a_sound_file() -> void:
	var path := Music.file_for(StringPieces.MEADOW)
	eq(path, "res://audio/music/meadow.ogg", "the piece of the meadow has a sound file")
	var stream := Music.file_stream(StringPieces.MEADOW)
	ok(stream is AudioStreamOggVorbis, "it is an Ogg Vorbis file")
	var ogg := stream as AudioStreamOggVorbis
	ok(ogg.loop, "it repeats")
	near(ogg.loop_offset, 0.0, 0.0001, "from the very beginning")
	var written := Scores.length_seconds(Scores.meadow())
	near(ogg.get_length(), written, 0.05, "the file is as long as the written piece (%.1f s)" % written)
	ok(not ogg.is_monophonic(), "several notes sound at once")
	near(Music.loudness(StringPieces.MEADOW), Music.FILE_DB, 0.001, "a file is played at the level of files")


func test_piece_without_a_sound_file_is_computed() -> void:
	# The spare piece (for a future track without music of its own) is the one that is still computed.
	eq(Music.file_for(ChipSongs.SPARE), "", "the spare piece has no sound file")
	ok(Music.file_stream(ChipSongs.SPARE) == null, "so there is no stream from a file")
	near(Music.loudness(ChipSongs.SPARE), Music.VOLUME_DB, 0.001, "it is played at the level of the 8-bit pieces")
	eq(Music.file_for(&"no_such_piece"), "", "an unknown piece has no file either")
	ok(Music.has_piece(ChipSongs.SPARE), "the piece is still there and computed by the game")
	ok(not StringSynth.render(_small_piece()).is_empty(), "the computed strings still work as the fallback")


func test_sound_file_was_rendered_from_the_current_notes() -> void:
	# tools/render-music.sh keeps the notes a file was rendered from. If the piece is changed in
	# the game, the file has to be rendered again - otherwise the game plays the old music.
	var folder := ProjectSettings.globalize_path("res://").path_join("../tools/music/rendered")
	for id in StringPieces.ids():
		if Music.file_for(id) == "":
			continue
		var path := folder.path_join("%s.json" % id)
		ok(FileAccess.file_exists(path), "the notes the file of '%s' was rendered from are kept" % id)
		var rendered: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var current: Variant = JSON.parse_string(JSON.stringify(StringPieces.as_numbers(StringPieces.by_id(id))))
		ok(rendered == current, "the sound file of '%s' matches the notes in the game (else run tools/render-music.sh)" % id)
	for id in Scores.ids():
		var path := folder.path_join("%s.json" % id)
		ok(FileAccess.file_exists(path), "the notes the file of '%s' was rendered from are kept" % id)
		var rendered: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var current: Variant = JSON.parse_string(JSON.stringify(Scores.as_numbers(Scores.by_id(id))))
		ok(rendered == current, "the sound file of '%s' matches the notes in the game (else run tools/render-music.sh %s)" % [id, id])


func test_every_track_and_the_ceremony_have_composed_music() -> void:
	var wanted: Array[StringName] = [ChipSongs.VICTORY]
	for track in Tracks.all():
		wanted.append(ChipSongs.for_track(track.id))
		ok(Scores.ids().has(track.id), "the track '%s' has a piece written for it" % track.id)
	ok(Scores.ids().has(Scores.VICTORY) and Scores.VICTORY == ChipSongs.VICTORY, "and so has the victory ceremony")
	var names := {}
	for id in wanted:
		var piece := Scores.by_id(id)
		eq(Music.file_for(id), "res://audio/music/%s.ogg" % id, "'%s' has a sound file" % id)
		var ogg := Music.file_stream(id) as AudioStreamOggVorbis
		ok(ogg != null and ogg.loop, "it is an Ogg Vorbis file that repeats")
		if ogg == null:
			continue
		near(ogg.get_length(), Scores.length_seconds(piece), 0.05, "it is as long as the written piece (%.1f s)" % Scores.length_seconds(piece))
		between(ogg.get_length(), 15.0, 40.0, "a draft is short and repeats")
		near(Music.loudness(id), Music.FILE_DB, 0.001, "it is played at the level of files")
		names[String(piece["key"])] = true
	ok(names.size() >= 7, "the pieces are in different keys (%d)" % names.size())
	eq(ChipSongs.for_track(&"a_future_track"), ChipSongs.SPARE, "a track without a piece gets the spare one")


func test_notation_of_the_composed_pieces() -> void:
	var samples := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/music/samples.py"))
	for id in Scores.ids():
		var piece := Scores.by_id(id)
		var problems := Scores.check(piece)
		eq(problems.size(), 0, "'%s': the notation has no errors (%s)" % [id, ", ".join(problems)])
		eq(String(piece["id"]), String(id), "it carries its id")
		var numbers := Scores.as_numbers(piece)
		var beats := float(numbers["beats"]) * int(numbers["bar_count"])
		var voices: Dictionary = numbers["voices"]
		ok(voices.has("melody") and voices.has("pad") and voices.has("bass"), "it has a melody, chords and a bass")
		var sustained := 0
		for part: Dictionary in numbers["parts"]:
			var instrument := String(part["instrument"])
			if instrument == Scores.PERCUSSION_PART:
				ok((numbers["hits"] as Dictionary).has(part["voice"]), "percussion part '%s' has hits" % part["voice"])
				continue
			ok(voices.has(part["voice"]), "part '%s' has notes" % part["voice"])
			if String(part["voice"]) == "pad" and ["violins", "violas", "cellos", "violins_trem"].has(instrument):
				sustained += 1
			if not samples.is_empty():
				ok(samples.contains("\"%s\": _i(" % instrument), "the rendering script knows the instrument '%s'" % instrument)
		ok(sustained >= 1, "a soft layer of sustained strings lies under it")
		var in_time := true
		for voice: String in voices:
			for note: Array in voices[voice]:
				if float(note[1]) < 0.0 or float(note[1]) >= beats or float(note[2]) <= 0.0 or int(note[0]) < 21 or int(note[0]) > 108:
					in_time = false
		ok(in_time, "every note lies within the piece and within the range of an orchestra")
		var unknown := PackedStringArray()
		for voice: String in numbers["hits"]:
			for hit: Array in numbers["hits"][voice]:
				if not samples.is_empty() and not samples.contains("\"%s\": {\"prefix\"" % hit[0]) and not unknown.has(hit[0]):
					unknown.append(hit[0])
		eq(unknown.size(), 0, "the rendering script knows all its percussion (%s)" % ", ".join(unknown))
		eq((numbers["roots"] as Array).size(), int(numbers["bar_count"]), "the bass note of every bar is written down")
		ok(not (numbers["roots"] as Array).has(-1), "every bar begins with a bass note")


func test_voices_of_the_notation() -> void:
	var piece := {
		"id": "t", "beats": 8, "bar_seconds": 2.0,
		"parts": [{"voice": "melody", "instrument": "flute"}, {"voice": "wave", "instrument": "harp"}, {"voice": "drum", "instrument": "percussion"}],
		"chords": {"C": {"pad": "C3 E3 G3", "bass": "C2"}},
		"every_bar": {"wave": "@pad+12:0 2 c 3", "drum": "bd/0 snare/4/0.5"},
		"bars": [{"chord": "C", "melody": "G5/0/2 Bb5/2/1.5 E5/6"}, {"chord": "C", "melody": "C5", "drum": "swell/8"}],
	}
	eq(Scores.check(piece).size(), 0, "the example can be read")
	var numbers := Scores.as_numbers(piece)
	var voices: Dictionary = numbers["voices"]
	eq((voices["melody"] as Array)[0], [79, 0.0, 2.0], "note / first beat / beats")
	eq((voices["melody"] as Array)[1], [82, 2.0, 1.5], "flats and half beats")
	eq((voices["melody"] as Array)[2], [76, 6.0, 1.0], "a note without a length lasts one beat")
	eq((voices["melody"] as Array)[3], [72, 8.0, 8.0], "a bare note fills its bar; beats are counted from the beginning")
	eq((voices["pad"] as Array).size(), 6, "the voices of the chord are in every bar with that chord")
	var wave: Array = voices["wave"]
	eq(wave[0], [60, 0.0, 2.0], "a pattern step: the lowest note of the chord, an octave higher as asked")
	eq(wave[1], [67, 2.0, 2.0], "the third note of the chord")
	eq([wave[2][0], wave[3][0], wave[4][0]], [60, 64, 67], "'c' plays the whole chord")
	eq(wave[5], [72, 6.0, 2.0], "a step beyond the highest note goes on an octave higher")
	var hits: Dictionary = numbers["hits"]
	eq((hits["drum"] as Array)[0], ["bd", 0.0, 1.0], "a percussion hit at full loudness")
	eq((hits["drum"] as Array)[1], ["snare", 4.0, 0.5], "and a softer one")
	eq((hits["drum"] as Array)[2], ["swell", 16.0, 1.0], "a bar can replace the pattern; the beat after the last one is allowed")
	eq(numbers["roots"], [0, 0], "the bass note of each bar")
	var broken := piece.duplicate(true)
	broken["bars"][0]["melody"] = "H5/0/2"
	ok(Scores.check(broken).size() > 0, "an unknown note is reported")
	broken = piece.duplicate(true)
	broken["bars"][0]["chord"] = "Dm"
	ok(Scores.check(broken).size() > 0, "an unknown chord is reported")
	broken = piece.duplicate(true)
	broken["parts"][0]["instrument"] = "kazoo"
	ok(Scores.check(broken).size() > 0, "an unknown instrument is reported")
	broken = piece.duplicate(true)
	broken["every_bar"]["wave"] = "@nothing:0 1"
	ok(Scores.check(broken).size() > 0, "a pattern over a missing voice is reported")


func test_notes_are_written_as_numbers_for_the_rendering_script() -> void:
	var numbers := StringPieces.as_numbers(StringPieces.meadow())
	eq(String(numbers["id"]), "meadow", "the piece keeps its id")
	near(float(numbers["bar_seconds"]), 6.0, 0.001, "and the length of its bars")
	eq(int(numbers["beats"]), StringPieces.BEATS, "the beats of a bar are written down")
	var bars: Array = numbers["bars"]
	eq(bars.size(), (StringPieces.meadow()["bars"] as Array).size(), "every bar is there")
	var first: Dictionary = bars[0]
	eq(first["bass"], [38, 45], "bass notes as numbers: D2 and A2")
	eq(first["pad"], [54, 57, 61, 64], "the chord as numbers")
	eq((first["melody"] as Array)[0], [78, 0, 4], "a melody note: F#5 from the first beat for four beats")
	var dir := ProjectSettings.globalize_path("user://music_notes_test")
	var written := StringPieces.dump(dir)
	eq(written.size(), StringPieces.ids().size() + Scores.ids().size(), "one file per piece is written")
	var back: Variant = JSON.parse_string(FileAccess.get_file_as_string(written[0]))
	ok(back is Dictionary and (back as Dictionary).has("voices") and String((back as Dictionary)["id"]) == "meadow", "the file can be read again; the first one is the piece of the meadow")
	for path in written:
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(dir)
