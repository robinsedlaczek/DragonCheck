class_name ChipSongs
extends RefCounted
## The 8-bit pieces of music of the game as data for the ChipSynth: one piece per track, the
## victory tune, and a spare piece for tracks that have none of their own. All melodies are
## original. (The dragon meadow has its own music, see Scores.meadow().)
##
## Notation: see ChipSynth. Per section: chords per bar and the melody per bar; optionally settings
## that differ from the rest of the piece (quiet middle part, other bass ...).

## Plays on tracks that have no piece of their own. (Up to version 1.6 it was the title music.)
const SPARE := &"spare"
const VICTORY := &"victory"

static var _songs: Dictionary = {}


static func ids() -> Array[StringName]:
	_build()
	var out: Array[StringName] = []
	for id: StringName in _songs:
		out.append(id)
	return out


static func has(id: StringName) -> bool:
	_build()
	return _songs.has(id)


static func by_id(id: StringName) -> Dictionary:
	_build()
	return _songs.get(id, {})


## The piece that belongs to a track (the spare piece if a track has none).
static func for_track(track_id: StringName) -> StringName:
	return track_id if has(track_id) and track_id != SPARE and track_id != VICTORY else SPARE


static func _build() -> void:
	if not _songs.is_empty():
		return
	for song: Dictionary in [_spare(), _victory(), _medieval(), _scifi(), _berlin(), _silvester(),
			_volcano(), _clouds(), _deathstar(), _pigeons(), _ice(), _saturn()]:
		_songs[StringName(song["id"])] = song


## Spare piece: adventurous and cheerful. Main theme, variation, quiet middle part in the minor
## key, a build-up, and the theme again.
static func _spare() -> Dictionary:
	return {
		"id": "spare", "name": "Abenteuer", "bpm": 132.0, "key": "C", "scale": "major",
		"bass": "r.r.o.r.5.r.o.r.", "drums": "k.h.s.h.k.k.s.h.",
		"order": ["intro", "theme", "variation", "quiet", "rise", "theme", "variation"],
		"sections": {
			"intro": {
				"chords": ["C", "G"], "lead": ["r:16", "r:8 G4:2 B4:2 D5:2 G5:2"],
				"drums": "k...h...k...h.h.",
			},
			"theme": {
				"chords": ["C", "G", "Am", "F", "C", "G", "F G", "C"],
				"lead": [
					"G4:2 C5:2 E5:4 G5:4 E5:2 C5:2",
					"D5:2 G5:2 B5:4 A5:2 G5:2 D5:4",
					"E5:2 A5:2 C6:4 B5:2 A5:2 E5:4",
					"F5:4 A5:2 G5:2 F5:2 E5:2 D5:4",
					"G4:2 C5:2 E5:4 G5:4 C6:4",
					"B5:2 A5:2 G5:4 D5:2 G5:2 B5:4",
					"A5:2 F5:2 C6:4 B5:2 G5:2 D6:4",
					"C6:8 G5:2 E5:2 C5:4",
				],
			},
			"variation": {
				"chords": ["C", "G", "Am", "F", "C", "G", "F G", "C"],
				"lead": [
					"E5:1 G5:1 C6:2 G5:2 E5:2 C6:2 G5:2 E5:2 G5:2",
					"D5:1 G5:1 B5:2 G5:2 D5:2 B5:2 A5:2 G5:2 D5:2",
					"C5:1 E5:1 A5:2 E5:2 C6:2 B5:2 A5:2 G5:2 E5:2",
					"F5:2 A5:2 C6:2 A5:2 G5:2 F5:2 E5:2 D5:2",
					"E5:1 G5:1 C6:2 E6:4 D6:2 C6:2 G5:4",
					"B5:2 D6:2 B5:2 G5:2 A5:2 B5:2 D6:4",
					"C6:2 A5:2 F5:2 A5:2 D6:2 B5:2 G5:2 B5:2",
					"C6:6 r:2 G5:2 C6:2 E6:4",
				],
				"arp": [0, 2, 1, 2],
			},
			"quiet": {
				"chords": ["Am", "F", "C", "G", "Am", "F", "G", "E"],
				"lead": [
					"A4:6 C5:2 E5:8",
					"F5:6 E5:2 C5:8",
					"E5:6 D5:2 C5:4 G4:4",
					"B4:6 D5:2 G5:8",
					"A5:6 G5:2 E5:4 C5:4",
					"F5:4 A5:4 C6:6 A5:2",
					"B5:4 G5:4 D5:4 G5:4",
					"G#5:8 B5:4 E6:4",
				],
				"arp_rate": 2, "arp_octave": 4, "bass": "r.......5.......", "drums": "k...h...h...h...",
				"drum_vol": 0.6, "lead_duty": 0.25,
			},
			"rise": {
				"chords": ["F", "G", "Em", "Am", "F", "G", "G", "G"],
				"lead": [
					"A5:2 C6:2 A5:2 F5:2 A5:2 C6:2 F6:4",
					"B5:2 D6:2 B5:2 G5:2 B5:2 D6:2 G6:4",
					"G5:2 B5:2 E6:4 D6:2 B5:2 G5:4",
					"A5:2 C6:2 E6:4 C6:2 A5:2 E5:4",
					"F5:2 A5:2 C6:2 F6:2 E6:2 C6:2 A5:4",
					"G5:2 B5:2 D6:2 G6:2 F6:2 D6:2 B5:4",
					"D6:1 B5:1 G5:2 D6:1 B5:1 G5:2 E6:1 C6:1 G5:2 E6:1 C6:1 G5:2",
					"D6:4 E6:4 F6:4 G6:4",
				],
				"drums": "k.h.s.h.k.h.s.ss",
			},
		},
	}


## Short victory tune for the ceremony and the result.
static func _victory() -> Dictionary:
	return {
		"id": "victory", "name": "Siegerehrung", "bpm": 140.0, "key": "C", "scale": "major",
		"bass": "r.r.5.r.o.r.5.r.", "drums": "k.h.s.h.k.k.s.hh",
		"order": ["a"],
		"sections": {
			"a": {
				"chords": ["C", "F", "G", "C", "Am", "F", "G", "C"],
				"lead": [
					"G5:2 C6:2 E6:2 G6:6 E6:4",
					"F6:2 A6:2 F6:2 C6:6 A5:4",
					"G5:2 B5:2 D6:2 G6:6 D6:4",
					"E6:4 C6:4 G5:8",
					"A5:2 C6:2 E6:4 C6:2 A5:2 E5:4",
					"F5:2 A5:2 C6:4 A5:2 C6:2 F6:4",
					"G6:2 F6:2 D6:2 B5:2 G5:2 B5:2 D6:4",
					"C6:8 r:8",
				],
			},
		},
	}


## Burg Drachenfels: medieval dance in D Dorian, 6/8 time, with a fanfare as the second part.
static func _medieval() -> Dictionary:
	return {
		"id": "medieval", "name": "Burg Drachenfels", "bpm": 150.0, "steps": 12, "key": "D", "scale": "dorian",
		"bass": "r.....5.....", "drums": "k.h.h.s.h.h.", "arp": [0, 1, 2], "arp_rate": 2, "arp_octave": 4,
		"lead_duty": 0.25,
		"order": ["dance", "dance", "fanfare", "dance"],
		"sections": {
			"dance": {
				"chords": ["Dm", "C", "Dm", "Am", "Dm", "G", "C", "Dm"],
				"lead": [
					"D5:4 E5:2 F5:4 A5:2",
					"G5:4 E5:2 C5:4 E5:2",
					"F5:4 E5:2 D5:4 A4:2",
					"C5:4 E5:2 A5:6",
					"D5:4 E5:2 F5:4 A5:2",
					"B5:4 A5:2 G5:4 D5:2",
					"E5:2 G5:2 C6:2 B5:2 G5:2 E5:2",
					"F5:4 E5:2 D5:6",
				],
			},
			"fanfare": {
				"chords": ["F", "C", "Dm", "Am", "F", "C", "G", "A"],
				"lead": [
					"A5:6 C6:4 A5:2",
					"G5:6 E5:4 G5:2",
					"F5:2 A5:2 D6:2 C6:2 A5:2 F5:2",
					"E5:6 A5:6",
					"A5:6 C6:4 A5:2",
					"G5:4 C6:2 E6:4 C6:2",
					"D6:4 B5:2 G5:4 B5:2",
					"A5:4 C#6:2 E6:6",
				],
				"lead_duty": 0.5, "drums": "k.h.s.k.h.s.",
			},
		},
	}


## Neonstadt Orbit 7: fast, driving, electronic, in A minor.
static func _scifi() -> Dictionary:
	return {
		"id": "scifi", "name": "Neonstadt Orbit 7", "bpm": 152.0, "key": "A", "scale": "minor",
		"bass": "rorororororororo", "drums": "k.h.s.h.k.h.s.hh", "arp": [0, 2, 1, 2], "lead_duty": 0.25,
		"order": ["drive", "drive", "lift", "drive", "lift"],
		"sections": {
			"drive": {
				"chords": ["Am", "Am", "F", "G", "Am", "Am", "F", "E"],
				"lead": [
					"A5:3 A5:3 C6:2 E6:4 D6:2 C6:2",
					"A5:3 A5:3 C6:2 B5:2 A5:2 G5:2 E5:2",
					"F5:3 F5:3 A5:2 C6:4 A5:2 F5:2",
					"G5:3 G5:3 B5:2 D6:4 B5:2 G5:2",
					"A5:3 A5:3 C6:2 E6:4 D6:2 C6:2",
					"E6:3 D6:3 C6:2 B5:2 A5:2 G5:2 A5:2",
					"F5:2 A5:2 C6:2 F6:2 E6:2 C6:2 A5:2 F5:2",
					"E5:2 G#5:2 B5:2 E6:2 D6:2 B5:2 G#5:4",
				],
			},
			"lift": {
				"chords": ["Dm", "Am", "Dm", "E", "F", "G", "Am", "Am"],
				"lead": [
					"D6:4 F6:4 A5:4 D6:4",
					"C6:4 E6:4 A5:8",
					"D6:2 F6:2 D6:2 A5:2 D6:2 F6:2 A6:4",
					"G#5:4 B5:4 E6:8",
					"A5:2 C6:2 F6:4 E6:2 C6:2 A5:4",
					"B5:2 D6:2 G6:4 F6:2 D6:2 B5:4",
					"A5:2 C6:2 E6:2 A6:2 G6:2 E6:2 C6:2 A5:2",
					"A5:8 r:4 E5:2 G5:2",
				],
				"lead_duty": 0.5,
			},
		},
	}


## Berlin: cheerful and brisk, a march for a stroll through the city, in C major.
static func _berlin() -> Dictionary:
	return {
		"id": "berlin", "name": "Berlin", "bpm": 126.0, "key": "C", "scale": "major",
		"bass": "r...5...r...5...", "drums": "k...s...k...s.h.", "arp_rate": 2, "arp_octave": 4,
		"order": ["stroll", "stroll", "trio", "stroll"],
		"sections": {
			"stroll": {
				"chords": ["C", "C", "G7", "G7", "G7", "G7", "C", "C"],
				"lead": [
					"E5:2 G5:2 C6:4 E5:2 G5:2 C6:4",
					"E6:2 D6:2 C6:2 G5:2 E5:4 G5:4",
					"D5:2 G5:2 B5:4 D5:2 G5:2 B5:4",
					"D6:2 C6:2 B5:2 G5:2 F5:4 D5:4",
					"F5:2 G5:2 A5:2 B5:2 D6:4 B5:4",
					"G5:2 A5:2 B5:2 D6:2 F6:4 D6:4",
					"E6:2 C6:2 G5:2 C6:2 E6:2 C6:2 G5:2 E5:2",
					"C6:4 G5:4 C5:4 r:4",
				],
			},
			"trio": {
				"chords": ["F", "F", "C", "C", "G7", "G7", "C", "C"],
				"lead": [
					"A5:4 C6:2 A5:2 F5:4 A5:4",
					"C6:4 A5:2 F5:2 C6:4 F6:4",
					"E6:4 C6:2 G5:2 E5:4 G5:4",
					"C6:4 G5:2 E5:2 C6:8",
					"B5:2 D6:2 F6:2 D6:2 B5:2 G5:2 B5:4",
					"D6:2 B5:2 G5:2 F5:2 D5:4 G5:4",
					"E5:2 G5:2 C6:2 E6:2 G6:4 E6:4",
					"C6:8 r:8",
				],
				"lead_duty": 0.25,
			},
		},
	}


## Silvesternacht: festive and sparkling, in G major, with bright fast arpeggios.
static func _silvester() -> Dictionary:
	return {
		"id": "silvester", "name": "Silvesternacht", "bpm": 144.0, "key": "G", "scale": "major",
		"bass": "r.r.5.r.o.r.5.r.", "drums": "k.h.s.h.k.h.s.hh", "arp": [0, 1, 2, 3], "arp_octave": 5,
		"lead_shift": -12,
		"order": ["party", "party", "sparkle", "party"],
		"sections": {
			"party": {
				"chords": ["G", "D", "Em", "C", "G", "D", "C D", "G"],
				"lead": [
					"B5:2 D6:2 G6:4 D6:2 B5:2 G5:4",
					"A5:2 D6:2 F#6:4 D6:2 A5:2 F#5:4",
					"G5:2 B5:2 E6:4 B5:2 G5:2 E5:4",
					"E5:2 G5:2 C6:2 E6:2 D6:2 C6:2 G5:4",
					"B5:2 D6:2 G6:4 B6:4 G6:4",
					"A6:2 F#6:2 D6:4 A5:2 D6:2 F#6:4",
					"E6:2 C6:2 G5:2 C6:2 F#6:2 D6:2 A5:2 D6:2",
					"G6:6 D6:2 B5:2 D6:2 G6:4",
				],
			},
			"sparkle": {
				"chords": ["C", "D", "Bm", "Em", "C", "D", "G", "G"],
				"lead": [
					"E6:4 G6:4 E6:2 C6:2 G5:4",
					"F#6:4 A6:4 F#6:2 D6:2 A5:4",
					"D6:4 F#6:4 B5:8",
					"E6:2 G6:2 B6:4 G6:2 E6:2 B5:4",
					"C6:2 E6:2 G6:2 C7:2 B6:2 G6:2 E6:4",
					"D6:2 F#6:2 A6:2 D7:2 C7:2 A6:2 F#6:4",
					"B6:2 G6:2 D6:2 G6:2 B6:2 G6:2 D6:2 B5:2",
					"G6:8 r:4 D6:2 G6:2",
				],
				"lead_duty": 0.25,
			},
		},
	}


## Vulkaninsel Feuerschlund: dark and heavy, in E Phrygian, with a thin, sharp lead voice.
static func _volcano() -> Dictionary:
	return {
		"id": "volcano", "name": "Vulkaninsel Feuerschlund", "bpm": 138.0, "key": "E", "scale": "phrygian",
		"bass": "r..r..r.r..r..r.", "drums": "k..k..s.k..k..s.", "arp": [0, 1, 2, 1], "arp_rate": 2, "arp_octave": 4,
		"lead_duty": 0.125, "lead_shift": -12, "lead_vol": 0.3,
		"order": ["lava", "lava", "crater", "lava"],
		"sections": {
			"lava": {
				"chords": ["Em", "Em", "F", "Em", "Em", "Dm", "F", "Em"],
				"lead": [
					"E5:4 E5:2 F5:2 E5:4 B4:4",
					"E5:2 G5:2 B5:4 A5:2 G5:2 E5:4",
					"F5:4 F5:2 A5:2 C6:4 A5:4",
					"B5:2 G5:2 E5:4 F5:2 E5:2 B4:4",
					"E5:4 E5:2 F5:2 E5:4 B4:4",
					"D5:2 F5:2 A5:4 G5:2 F5:2 D5:4",
					"C6:4 A5:4 F5:4 A5:4",
					"G5:2 F5:2 E5:8 r:4",
				],
			},
			"crater": {
				"chords": ["Am", "Am", "F", "F", "Dm", "Dm", "E", "E"],
				"lead": [
					"A5:6 C6:2 E6:8",
					"E6:2 D6:2 C6:2 B5:2 A5:8",
					"F5:6 A5:2 C6:8",
					"C6:2 B5:2 A5:2 G5:2 F5:8",
					"D5:2 F5:2 A5:2 D6:2 F6:4 D6:4",
					"A5:2 D6:2 F6:2 A6:2 F6:4 D6:4",
					"E5:2 G#5:2 B5:2 E6:2 G#6:4 E6:4",
					"B5:4 G#5:4 E5:8",
				],
				"lead_duty": 0.25,
			},
		},
	}


## Wolkenreich: light, dreamy and floating, in F major, with long notes.
static func _clouds() -> Dictionary:
	return {
		"id": "clouds", "name": "Wolkenreich", "bpm": 104.0, "key": "F", "scale": "major",
		"bass": "r.......5.......", "drums": "k...h...h...h...", "drum_vol": 0.6, "arp_rate": 2, "arp_octave": 5,
		"arp_vol": 0.1, "lead_shift": -12, "lead_duty": 0.5,
		"order": ["drift", "glide", "drift", "glide"],
		"sections": {
			"drift": {
				"chords": ["F", "C", "Dm", "Bb", "F", "C", "Bb", "C"],
				"lead": [
					"A5:6 C6:2 F6:8",
					"E6:6 C6:2 G5:8",
					"F5:4 A5:4 D6:6 C6:2",
					"Bb5:4 D6:4 F6:8",
					"A5:6 C6:2 F6:4 A6:4",
					"G6:6 E6:2 C6:8",
					"D6:4 Bb5:4 F5:4 Bb5:4",
					"C6:4 E6:4 G6:8",
				],
			},
			"glide": {
				"chords": ["Bb", "F", "Gm", "C", "Bb", "F", "C", "F"],
				"lead": [
					"D6:2 F6:2 Bb6:4 F6:4 D6:4",
					"C6:2 F6:2 A6:4 F6:4 C6:4",
					"Bb5:2 D6:2 G6:4 D6:4 Bb5:4",
					"E6:4 G6:4 C6:8",
					"F6:6 D6:2 Bb5:8",
					"A5:4 C6:4 F6:8",
					"G5:2 C6:2 E6:2 G6:2 E6:2 C6:2 G5:4",
					"F5:8 A5:4 C6:4",
				],
				"arp": [0, 2, 1, 2],
			},
		},
	}


## Todesstern: a gloomy march in G minor (an original piece).
static func _deathstar() -> Dictionary:
	return {
		"id": "deathstar", "name": "Todesstern", "bpm": 112.0, "key": "G", "scale": "minor",
		"bass": "r...r...r...r.5.", "drums": "k.s.k.ssk.s.k.ss", "arp_rate": 2, "arp_octave": 4, "arp_vol": 0.08,
		"lead_shift": -12, "lead_vol": 0.3, "vibrato": false,
		"order": ["march", "march", "trench", "march"],
		"sections": {
			"march": {
				"chords": ["Gm", "Gm", "Eb", "D", "Gm", "Cm", "D", "Gm"],
				"lead": [
					"D5:6 Bb4:2 G4:4 Bb4:4",
					"D5:4 G5:4 F5:2 D5:2 Bb4:4",
					"Eb5:6 G5:2 Bb5:4 G5:4",
					"F#5:4 A5:4 D5:8",
					"D5:6 Bb4:2 G4:4 D5:4",
					"Eb5:4 G5:4 C6:6 G5:2",
					"A5:4 F#5:4 D5:4 F#5:4",
					"G5:8 D5:4 G4:4",
				],
			},
			"trench": {
				"chords": ["Cm", "Gm", "Cm", "D", "Eb", "Cm", "D", "D"],
				"lead": [
					"C5:2 Eb5:2 G5:4 Eb5:4 C5:4",
					"Bb4:2 D5:2 G5:4 D5:4 Bb4:4",
					"C5:2 Eb5:2 G5:2 C6:2 Eb6:4 C6:4",
					"D6:4 A5:4 F#5:8",
					"G5:4 Bb5:4 Eb6:8",
					"Eb6:2 D6:2 C6:2 G5:2 Eb5:8",
					"D5:2 F#5:2 A5:2 D6:2 C6:4 A5:4",
					"F#5:8 D5:8",
				],
				"lead_duty": 0.25,
			},
		},
	}


## Taubenstadt: bouncy and cheeky, in D major, with short detached notes.
static func _pigeons() -> Dictionary:
	return {
		"id": "pigeons", "name": "Taubenstadt", "bpm": 120.0, "key": "D", "scale": "major",
		"bass": "r.-.5.-.r.-.5.-.", "drums": "k.h.s.h.k.h.s.h.", "arp_rate": 2, "arp_octave": 4, "lead_duty": 0.25,
		"order": ["hop", "hop", "flutter", "hop"],
		"sections": {
			"hop": {
				"chords": ["D", "Bm", "G", "A", "D", "Bm", "G A", "D"],
				"lead": [
					"F#5:2 r:2 A5:2 r:2 D6:2 A5:2 F#5:4",
					"D5:2 r:2 F#5:2 r:2 B5:2 F#5:2 D5:4",
					"B5:2 r:2 D6:2 r:2 G6:2 D6:2 B5:4",
					"C#6:2 E6:2 A5:2 C#6:2 E6:4 r:4",
					"F#5:2 A5:2 D6:2 F#6:2 E6:2 D6:2 A5:4",
					"B5:2 D6:2 F#6:4 D6:2 B5:2 F#5:4",
					"G5:2 B5:2 D6:4 A5:2 C#6:2 E6:4",
					"D6:4 r:2 A5:2 D6:4 r:4",
				],
			},
			"flutter": {
				"chords": ["G", "D", "Em", "A", "G", "D", "A7", "D"],
				"lead": [
					"G5:1 B5:1 D6:2 B5:2 G5:2 B5:2 D6:2 G6:4",
					"F#5:1 A5:1 D6:2 A5:2 F#5:2 A5:2 D6:2 F#6:4",
					"E5:1 G5:1 B5:2 G5:2 E5:2 G5:2 B5:2 E6:4",
					"C#6:2 A5:2 E5:2 A5:2 C#6:4 E6:4",
					"G5:1 B5:1 D6:2 B5:2 G5:2 B5:2 D6:2 G6:4",
					"F#5:1 A5:1 D6:2 A5:2 F#5:2 A5:2 D6:2 F#6:4",
					"E6:2 C#6:2 A5:2 C#6:2 E6:2 G6:2 E6:2 C#6:2",
					"D6:8 r:8",
				],
				"lead_duty": 0.5,
			},
		},
	}


## Gletscherland: wide, cold and clear, in B minor, with long notes above bright arpeggios.
static func _ice() -> Dictionary:
	return {
		"id": "ice", "name": "Gletscherland", "bpm": 126.0, "key": "B", "scale": "minor",
		"bass": "r.r.r.r.5.r.r.r.", "drums": "k.h.h.h.s.h.h.h.", "drum_vol": 0.8, "arp": [0, 1, 2, 3], "arp_octave": 5,
		"lead_duty": 0.25,
		"order": ["glacier", "glacier", "aurora", "glacier"],
		"sections": {
			"glacier": {
				"chords": ["Bm", "G", "D", "A", "Bm", "Em", "G", "F#m"],
				"lead": [
					"F#5:6 B5:2 D6:8",
					"E6:6 D6:2 B5:8",
					"A5:6 D6:2 F#6:8",
					"E6:8 C#6:4 A5:4",
					"F#5:6 B5:2 D6:4 F#6:4",
					"G6:6 F#6:2 E6:4 B5:4",
					"D6:4 B5:4 G5:4 B5:4",
					"C#6:12 A5:4",
				],
			},
			"aurora": {
				"chords": ["D", "A", "Bm", "G", "Em", "D", "G", "A"],
				"lead": [
					"F#6:8 E6:4 D6:4",
					"C#6:6 E6:2 A5:8",
					"B5:4 D6:4 F#6:6 E6:2",
					"D6:10 B5:2 G5:4",
					"E5:4 G5:4 B5:4 E6:4",
					"D6:6 A5:2 F#5:8",
					"G5:4 B5:4 D6:4 G6:4",
					"E6:12 r:4",
				],
				"lead_duty": 0.5, "arp": [0, 2, 1, 2],
			},
		},
	}


## Saturnringe: an adventure in space in E minor over a galloping bass (an original piece).
static func _saturn() -> Dictionary:
	return {
		"id": "saturn", "name": "Saturnringe", "bpm": 132.0, "key": "E", "scale": "minor",
		"bass": "r.rrr.rrr.rrr.rr", "drums": "k.hhs.hhk.hhs.ss", "arp_rate": 2, "arp_octave": 4,
		"order": ["launch", "launch", "rings", "launch"],
		"sections": {
			"launch": {
				"chords": ["Em", "C", "D", "B", "Em", "Am", "C", "D"],
				"lead": [
					"E5:6 D5:2 E5:4 G5:4",
					"G5:8 E5:4 C5:4",
					"D5:6 C5:2 D5:4 F#5:4",
					"F#5:12 B4:4",
					"E5:6 D5:2 E5:4 B5:4",
					"C6:8 B5:4 A5:4",
					"G5:4 E5:4 G5:4 C6:4",
					"A5:12 D5:4",
				],
			},
			"rings": {
				"chords": ["G", "D", "Em", "C", "Am", "G", "C", "B"],
				"lead": [
					"B5:8 D6:4 B5:4",
					"A5:8 F#5:4 D5:4",
					"G5:4 F#5:4 E5:4 B5:4",
					"E5:8 G5:8",
					"A5:4 B5:4 C6:8",
					"D6:8 B5:4 G5:4",
					"E5:4 G5:4 C6:4 B5:4",
					"B5:12 r:4",
				],
				"lead_duty": 0.25,
			},
		},
	}
