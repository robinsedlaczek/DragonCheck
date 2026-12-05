class_name StringPieces
extends RefCounted
## Music for the StringSynth: the calm piece for string ensemble that played on the dragon meadow
## up to version 1.14. Since then the meadow has a piece of its own in Scores (Scores.meadow());
## this one is only what the game computes itself if the sound file of the meadow is missing.
##
## A piece is a row of bars of equal length. Each bar names the notes of the low strings ("bass"),
## of the middle strings ("pad", the chord) and the melody of the high strings. A bar is divided
## into 8 beats; a melody note is [note name, first beat, length in beats].

const MEADOW := &"meadow"
const BEATS := 8


## The piece for the dragon meadow: wide, slowly changing chords in D major with a quiet melody
## above them. Twelve bars of six seconds each, then it starts again without a break.
static func meadow() -> Dictionary:
	return {
		"id": "meadow", "name": "Drachenwiese", "key": "D", "bar_seconds": 6.0,
		"bars": [
			{"chord": "Dmaj9", "bass": ["D2", "A2"], "pad": ["F#3", "A3", "C#4", "E4"],
				"melody": [["F#5", 0, 4], ["E5", 4, 2], ["A5", 6, 2]]},
			{"chord": "Bm9", "bass": ["B1", "F#2"], "pad": ["D3", "F#3", "A3", "C#4"],
				"melody": [["F#5", 0, 5], ["D5", 5, 3]]},
			{"chord": "Gmaj9", "bass": ["G1", "D2"], "pad": ["B3", "D4", "F#4", "A4"],
				"melody": [["B5", 0, 4], ["A5", 4, 4]]},
			{"chord": "Asus", "bass": ["A1", "E2"], "pad": ["A3", "B3", "D4", "E4"],
				"melody": [["E5", 0, 6], ["C#5", 6, 2]]},
			{"chord": "F#m7", "bass": ["F#2", "C#3"], "pad": ["A3", "B3", "C#4", "E4"],
				"melody": [["C#5", 0, 3], ["E5", 3, 2], ["A5", 5, 3]]},
			{"chord": "Gmaj7", "bass": ["G2", "D3"], "pad": ["B3", "D4", "F#4"],
				"melody": [["F#5", 0, 6], ["D5", 6, 2]]},
			{"chord": "Em9", "bass": ["E2", "B2"], "pad": ["G3", "B3", "D4", "F#4"],
				"melody": [["G5", 0, 4], ["F#5", 4, 2], ["E5", 6, 2]]},
			{"chord": "A7sus", "bass": ["A1", "E2"], "pad": ["G3", "A3", "D4", "E4"],
				"melody": [["E5", 0, 8]]},
			{"chord": "Dmaj9", "bass": ["D2", "A2"], "pad": ["F#3", "A3", "C#4", "E4"],
				"melody": [["A5", 0, 4], ["F#5", 4, 2], ["E5", 6, 2]]},
			{"chord": "Bm7", "bass": ["B1", "F#2"], "pad": ["D3", "F#3", "A3"],
				"melody": [["D5", 0, 4], ["F#5", 4, 4]]},
			{"chord": "Gmaj9", "bass": ["G1", "D2"], "pad": ["B3", "D4", "F#4", "A4"],
				"melody": [["B5", 0, 3], ["A5", 3, 3], ["F#5", 6, 2]]},
			{"chord": "Asus", "bass": ["A1", "E2"], "pad": ["A3", "D4", "E4"],
				"melody": [["E5", 0, 5]]},
		],
	}


## The ids of the pieces of this notation that are rendered into sound files: none any more
## (the file of the meadow is rendered from Scores.meadow()).
static func ids() -> Array[StringName]:
	return []


static func by_id(id: StringName) -> Dictionary:
	return meadow() if id == MEADOW else {}


## The piece with all notes as MIDI numbers instead of names: what the script that plays it with
## recorded instruments reads (tools/music/render.py). A melody note is [midi, first beat, beats].
static func as_numbers(piece: Dictionary) -> Dictionary:
	var bars: Array = []
	for bar: Dictionary in piece.get("bars", []):
		var numbers := {"bass": [], "pad": [], "melody": []}
		for voice: String in ["bass", "pad"]:
			for note: String in bar.get(voice, []):
				(numbers[voice] as Array).append(ChipSynth.note_midi(note))
		for m: Array in bar.get("melody", []):
			(numbers["melody"] as Array).append([ChipSynth.note_midi(String(m[0])), int(m[1]), int(m[2])])
		bars.append(numbers)
	return {
		"id": String(piece.get("id", "")), "name": String(piece.get("name", "")),
		"bar_seconds": float(piece.get("bar_seconds", 0.0)), "beats": BEATS, "bars": bars,
	}


## Writes every piece as a JSON file into a folder (test helper --dump-music=<folder>).
## Returns the paths of the files written.
static func dump(folder: String) -> PackedStringArray:
	var written := PackedStringArray()
	DirAccess.make_dir_recursive_absolute(folder)
	var pieces := {}
	for id in ids():
		pieces[id] = as_numbers(by_id(id))
	# The pieces of the tracks and of the victory ceremony, written for more instruments.
	for id in Scores.ids():
		pieces[id] = Scores.as_numbers(Scores.by_id(id))
	for id: StringName in pieces:
		var path := folder.path_join("%s.json" % id)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			continue
		file.store_string(JSON.stringify(pieces[id], "\t"))
		file.close()
		written.append(path)
	return written


## Checks the notation of a piece. Returns a list of problems (empty = everything is fine).
static func check(piece: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if float(piece.get("bar_seconds", 0.0)) <= 0.0:
		problems.append("bar_seconds is missing")
	var bars: Array = piece.get("bars", [])
	if bars.is_empty():
		problems.append("the piece has no bars")
	for i in bars.size():
		var bar: Dictionary = bars[i]
		for voice: String in ["bass", "pad"]:
			for note: String in bar.get(voice, []):
				if ChipSynth.note_midi(note) < 0:
					problems.append("bar %d: unknown %s note '%s'" % [i + 1, voice, note])
		var last_end := 0
		for m: Array in bar.get("melody", []):
			if m.size() != 3 or ChipSynth.note_midi(String(m[0])) < 0:
				problems.append("bar %d: melody note cannot be read" % (i + 1))
				continue
			var start := int(m[1])
			var length := int(m[2])
			if start < last_end or length <= 0 or start + length > BEATS:
				problems.append("bar %d: melody notes overlap or leave the bar" % (i + 1))
			last_end = start + length
	return problems


## All notes of the piece as MIDI numbers (for checking the key).
static func all_notes(piece: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for bar: Dictionary in piece.get("bars", []):
		for voice: String in ["bass", "pad"]:
			for note: String in bar.get(voice, []):
				out.append(ChipSynth.note_midi(note))
		for m: Array in bar.get("melody", []):
			out.append(ChipSynth.note_midi(String(m[0])))
	return out
