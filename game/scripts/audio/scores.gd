class_name Scores
extends RefCounted
## The music of the dragon meadow, of the tracks and of the victory ceremony, written as notes for recorded instruments.
## The game does not play these notes itself: tools/render-music.sh renders them into the sound
## files in audio/music (see tools/music/render.py). They are drafts, to be judged by ear.
##
## A piece has bars of equal length, divided into "beats" (8 = eighth notes of a 4/4 bar, 6 = eighth
## notes of a 3/4 or 6/8 bar). A bar has voices; each voice is a text:
##   "D5/0/2 F5/2/1"     notes: name / first beat / length in beats (fractions are allowed;
##                       a note may reach into the next bar). A bare name sounds for the whole bar.
##   "@pad:0 2 1 2"      a pattern of equal steps over the notes of another voice of the same bar,
##                       counted from the lowest (0); a number beyond the highest note goes on an
##                       octave higher; "c" = all of its notes together, "-" = nothing.
##                       "@pad+12:..." plays the pattern an octave higher.
##   "bd/0 snare/4/0.6"  percussion: name / beat / loudness (1 = full). The beat after the last
##                       one ("swell/8" in a bar of 8) is the first beat of the next bar: a
##                       swelling cymbal is placed so that it is loudest there.
## Voices that are the same for a chord are written once in "chords", voices that are the same in
## every bar in "every_bar"; a bar can replace both.
## "parts" says which instrument plays which voice: {"voice", "instrument", "db" (level), "pan"
## (0 = left, 1 = right), "shift" (semitones), "attack"/"release" (seconds of fading for held
## notes), "damp" (a plucked note stops after its length), "from_bar"/"to_bar"}.

const VICTORY := &"victory"
const MEADOW := &"meadow"

## The instruments a part can name (the table of tools/music/samples.py).
const INSTRUMENTS: Array[String] = [
	"violins", "violas", "cellos", "contrabass", "violins_trem", "violas_trem", "cellos_trem",
	"violins_pizz", "violas_pizz", "cellos_pizz", "contrabass_pizz", "violins_spic", "violas_spic",
	"cellos_spic", "harp", "flute", "flute_stac", "piccolo", "oboe", "oboe_stac", "clarinet",
	"clarinet_stac", "bassoon", "bassoon_stac", "horn", "horn_stac", "trumpet", "trumpet_stac",
	"trombone", "trombone_stac", "tuba", "tuba_stac", "glock", "xylo", "marimba", "bells",
]
## The percussion a voice can name.
const PERCUSSION: Array[String] = [
	"bd", "snare", "tap", "roll", "tamb", "shake", "tri", "sleigh", "crash", "cymbal", "swell",
	"gong", "anvil", "claves", "log", "loghi", "conga", "tumba", "belltree", "zap",
]
const PERCUSSION_PART := "percussion"


## The ids of all pieces: "meadow", the id of a track, or "victory".
static func ids() -> Array[StringName]:
	return [MEADOW, &"medieval", &"scifi", &"berlin", &"silvester", &"volcano", &"clouds", &"deathstar", &"pigeons", &"ice", &"saturn", VICTORY]


static func by_id(id: StringName) -> Dictionary:
	match id:
		MEADOW: return meadow()
		&"medieval": return medieval()
		&"scifi": return scifi()
		&"berlin": return berlin()
		&"silvester": return silvester()
		&"volcano": return volcano()
		&"clouds": return clouds()
		&"deathstar": return deathstar()
		&"pigeons": return pigeons()
		&"ice": return ice()
		&"saturn": return saturn()
		VICTORY: return victory()
	return {}


static func _part(voice: String, instrument: String, db: float, pan: float, more: Dictionary = {}) -> Dictionary:
	var part := {"voice": voice, "instrument": instrument, "db": db, "pan": pan}
	part.merge(more)
	return part


static func _bars(rows: Array) -> Array:
	var bars: Array = []
	for row: Array in rows:
		var bar := {"chord": row[0], "melody": row[1]}
		if row.size() > 2:
			bar.merge(row[2])
		bars.append(bar)
	return bars


## The dragon meadow: a morning hymn in G major, calm and bright. A harp flows through all of it.
## The flute sings the tune (bars 1 to 8), the horn takes it over alone above a soft tuba (9 to 16),
## then both sing together with trombones, glockenspiel and tubular bells (17 to 24). Of the bowed
## strings only quiet cellos lie below. The last bar rests on the dominant and leads back.
static func meadow() -> Dictionary:
	var swell := {"shine": "swell/8/0.7"}
	var beat := {"shine": "bd/0/0.5"}
	return {
		"id": "meadow", "name": "Drachenwiese", "key": "G", "beats": 8, "bar_seconds": 3.2, "hall": 0.6,
		"parts": [
			_part("melody", "flute", -2.0, 0.42, {"attack": 0.12, "release": 0.8, "to_bar": 8}),
			_part("melody", "horn", -2.0, 0.6, {"shift": -24, "attack": 0.16, "release": 0.9, "from_bar": 9}),
			_part("melody", "flute", -5.0, 0.42, {"attack": 0.12, "release": 0.8, "from_bar": 17}),
			_part("wave", "harp", -5.0, 0.3),
			_part("bass", "harp", -7.0, 0.3),
			_part("pad", "cellos", -17.0, 0.66, {"attack": 1.2, "release": 2.2}),
			_part("warm", "clarinet", -11.0, 0.5, {"attack": 0.7, "release": 1.6}),
			_part("warm", "trombone", -12.0, 0.68, {"shift": -12, "attack": 0.8, "release": 1.6, "from_bar": 17}),
			_part("bass", "bassoon", -10.0, 0.56, {"attack": 0.5, "release": 1.4}),
			_part("bass", "tuba", -12.0, 0.62, {"attack": 0.6, "release": 1.6, "from_bar": 9}),
			_part("spark", "glock", -16.0, 0.62),
			_part("chime", "bells", -4.0, 0.4),
			_part("shine", PERCUSSION_PART, -8.0, 0.5),
		],
		"chords": {
			"G": {"pad": "G3 B3 D4 G4", "warm": "B3 D4", "bass": "G2"},
			"G/B": {"pad": "G3 B3 D4 G4", "warm": "D4 G4", "bass": "B2"},
			"D/F#": {"pad": "F#3 A3 D4 F#4", "warm": "A3 D4", "bass": "F#2"},
			"D": {"pad": "F#3 A3 D4 F#4", "warm": "F#3 A3", "bass": "D2"},
			"Dsus": {"pad": "A3 D4 G4 A4", "warm": "A3 D4", "bass": "D2"},
			"Em": {"pad": "G3 B3 E4 G4", "warm": "G3 B3", "bass": "E2"},
			"Em7": {"pad": "G3 B3 D4 E4", "warm": "G3 B3", "bass": "E2"},
			"C": {"pad": "G3 C4 E4 G4", "warm": "C4 E4", "bass": "C2"},
			"Cadd9": {"pad": "G3 C4 D4 E4", "warm": "C4 E4", "bass": "C2"},
			"Am7": {"pad": "G3 A3 C4 E4", "warm": "A3 C4", "bass": "A2"},
			"Bm7": {"pad": "F#3 A3 B3 D4", "warm": "A3 D4", "bass": "B2"},
		},
		"every_bar": {
			"wave": "@pad:0 1 2 3 2 1 2 1",
			"spark": "@pad+24:- - - - - - 3 -",
		},
		"bars": _bars([
			["G", "D5/0/3 G5/3/1 B5/4/4", {"shine": "tri/0/0.5"}],
			["D/F#", "A5/0/5 F#5/5/1 D5/6/2"],
			["Em7", "E5/0/3 G5/3/1 B5/4/2 A5/6/2"],
			["Cadd9", "G5/0/6 E5/6/2"],
			["G/B", "D5/0/3 G5/3/1 D6/4/4", {"shine": "tri/0/0.5"}],
			["C", "C6/0/3 B5/3/1 G5/4/4"],
			["Am7", "A5/0/2 B5/2/2 C6/4/2 A5/6/2"],
			["Dsus", "A5/0/6", swell],
			["Em", "B5/0/4 G5/4/2 E5/6/2", beat],
			["C", "E5/0/2 G5/2/2 C6/4/4"],
			["G", "B5/0/3 A5/3/1 G5/4/2 D5/6/2"],
			["D", "F#5/0/2 A5/2/6"],
			["Em", "B5/0/4 D6/4/2 B5/6/2", beat],
			["Cadd9", "C6/0/3 B5/3/1 G5/4/4"],
			["Am7", "A5/0/2 C6/2/2 E6/4/4"],
			["D", "D6/0/6 A5/6/2", swell],
			["C", "E6/0/3 D6/3/1 C6/4/2 G5/6/2", {"shine": "bd/0/0.6", "chime": "G4"}],
			["D", "F#5/0/3 A5/3/1 D6/4/4"],
			["Bm7", "D6/0/4 B5/4/2 A5/6/2"],
			["Em7", "G5/0/3 A5/3/1 B5/4/4"],
			["C", "C6/0/3 B5/3/1 G5/4/2 E5/6/2", {"shine": "bd/0/0.5", "chime": "G4"}],
			["G/B", "D5/0/3 G5/3/1 B5/4/4"],
			["Am7", "A5/0/4 G5/4/2 E5/6/2"],
			["Dsus", "D5/0/6", {"shine": "swell/8/0.4"}],
		]),
	}


## Burg Drachenfels: a dance in the dorian mode on D. Flute (joined by the oboe in the second
## half) over a harp, plucked bass, a soft bed of strings, tambourine and hand drums.
static func medieval() -> Dictionary:
	return {
		"id": "medieval", "name": "Burg Drachenfels", "key": "D dorian", "beats": 6, "bar_seconds": 1.7, "hall": 0.5,
		"parts": [
			_part("melody", "flute", -1.0, 0.42, {"attack": 0.05, "release": 0.22}),
			_part("melody", "oboe", -7.0, 0.58, {"shift": -12, "attack": 0.05, "release": 0.22, "from_bar": 9}),
			_part("harp", "harp", -6.0, 0.30),
			_part("pad", "cellos", -11.0, 0.64, {"attack": 0.5, "release": 1.2}),
			_part("pad", "violas", -12.0, 0.55, {"attack": 0.6, "release": 1.2}),
			_part("pluck", "contrabass_pizz", -4.0, 0.6),
			_part("drum", PERCUSSION_PART, -9.0, 0.55),
			_part("jingle", PERCUSSION_PART, -15.0, 0.4),
		],
		"chords": {
			"Dm": {"pad": "D3 A3 D4 F4", "bass": "D2"},
			"C": {"pad": "C3 G3 C4 E4", "bass": "C2"},
			"Am": {"pad": "A2 E3 A3 C4", "bass": "A1"},
			"G": {"pad": "G2 D3 G3 B3", "bass": "G1"},
			"F": {"pad": "F3 A3 C4 F4", "bass": "F2"},
		},
		"every_bar": {
			"harp": "@pad:0 2 3 2 1 2",
			"pluck": "@bass:0 - - 0 - -",
			"drum": "tumba/0 conga/2/0.5 conga/3/0.8 conga/5/0.5",
			"jingle": "tamb/0 tamb/3/0.7 tamb/4/0.5",
		},
		"bars": _bars([
			["Dm", "D5/0/2 E5/2/1 F5/3/2 A5/5/1"],
			["C", "G5/0/2 E5/2/1 C5/3/2 E5/5/1"],
			["Dm", "F5/0/2 G5/2/1 A5/3/1 G5/4/1 F5/5/1"],
			["Am", "E5/0/3 A4/3/3"],
			["Dm", "D5/0/2 E5/2/1 F5/3/2 A5/5/1"],
			["G", "B5/0/2 A5/2/1 G5/3/2 B5/5/1"],
			["C", "C6/0/2 B5/2/1 G5/3/1 E5/4/1 G5/5/1"],
			["Dm", "A5/0/2 F5/2/1 D5/3/3"],
			["F", "A5/0/3 C6/3/2 A5/5/1"],
			["C", "G5/0/3 E5/3/2 G5/5/1"],
			["Dm", "F5/0/2 E5/2/1 D5/3/2 F5/5/1"],
			["Am", "E5/0/2 C5/2/1 A4/3/3"],
			["Dm", "D5/0/2 F5/2/1 A5/3/2 D6/5/1"],
			["G", "B5/0/2 D6/2/1 B5/3/2 G5/5/1"],
			["Am", "C6/0/2 A5/2/1 E5/3/2 G5/5/1"],
			["Dm", "F5/0/1 E5/1/1 D5/2/4"],
		]),
	}


## Neonstadt Orbit 7: a pulsing pattern of marimba and plucked strings under shimmering high
## strings; flute and glockenspiel float above it in long notes.
static func scifi() -> Dictionary:
	var a := [
		["C#m9", "G#5/0/3 B5/3/1 C#6/4/4"],
		["Amaj7", "B5/0/2 G#5/2/2 E5/4/4"],
		["Emaj9", "F#5/0/3 G#5/3/1 B5/4/4"],
		["B6", "G#5/0/2 F#5/2/2 D#5/4/4"],
	]
	var rows: Array = a.duplicate()
	rows.append_array([
		["C#m9", "G#5/0/3 B5/3/1 E6/4/4"],
		["Amaj7", "C#6/0/2 B5/2/2 G#5/4/4"],
		["Emaj9", "B5/0/3 G#5/3/1 F#5/4/2 G#5/6/2"],
		["B6", "F#5/0/7", {"shine": "swell/8/0.7"}],
		["F#m9", "A5/0/3 G#5/3/1 F#5/4/2 C#6/6/2"],
		["Amaj7", "B5/0/4 C#6/4/2 E6/6/2"],
		["Emaj9", "D#6/0/3 B5/3/1 G#5/4/4"],
		["Bsus", "F#5/0/4 E5/4/2 F#5/6/2"],
		["C#m9", "G#5/0/3 B5/3/1 C#6/4/4"],
		["Amaj7", "E6/0/2 C#6/2/2 B5/4/4"],
		["Emaj9", "G#5/0/3 F#5/3/1 E5/4/4"],
		["B6", "F#5/0/5 D#5/6/2", {"shine": "swell/8/0.7"}],
	])
	return {
		"id": "scifi", "name": "Neonstadt Orbit 7", "key": "C# minor", "beats": 8, "bar_seconds": 2.0, "hall": 0.55,
		"parts": [
			_part("melody", "flute", -3.0, 0.45, {"attack": 0.09, "release": 0.5}),
			_part("melody", "glock", -9.0, 0.35, {"shift": 12}),
			_part("pulse", "marimba", -6.0, 0.62),
			_part("spark", "violins_pizz", -11.0, 0.3),
			_part("pad", "violins_trem", -13.0, 0.36, {"shift": 12, "attack": 0.9, "release": 1.6}),
			_part("pad", "violas", -11.0, 0.56, {"attack": 0.9, "release": 1.6}),
			_part("bass", "horn", -12.0, 0.5, {"shift": 12, "attack": 0.7, "release": 1.4}),
			_part("bass", "contrabass", -5.0, 0.6, {"attack": 0.3, "release": 1.0}),
			_part("step", "cellos_pizz", -7.0, 0.66),
			_part("shine", PERCUSSION_PART, -8.0, 0.5),
		],
		"chords": {
			"C#m9": {"pad": "E3 G#3 B3 D#4", "bass": "C#2"},
			"Amaj7": {"pad": "E3 G#3 A3 C#4", "bass": "A1"},
			"Emaj9": {"pad": "F#3 G#3 B3 D#4", "bass": "E2"},
			"B6": {"pad": "D#3 F#3 G#3 B3", "bass": "B1"},
			"F#m9": {"pad": "E3 G#3 A3 C#4", "bass": "F#2"},
			"Bsus": {"pad": "E3 F#3 B3 C#4", "bass": "B1"},
		},
		"every_bar": {
			"pulse": "@pad:0 2 3 2 1 2 3 2 0 2 3 2 1 2 4 2",
			"spark": "@pad+12:- - - 3 - - - 2 - - - 3 - - 1 -",
			"step": "@bass:0 - - 0 - - 0 -",
		},
		"bars": _bars(rows),
	}


## Berlin: a cheerful brass band. Tuba and horns play the oom-pah, clarinet (and later the
## trumpet) the tune, the snare drum marches along.
static func berlin() -> Dictionary:
	return {
		"id": "berlin", "name": "Berlin", "key": "C major", "beats": 8, "bar_seconds": 1.9, "hall": 0.42,
		"parts": [
			_part("melody", "clarinet", -2.0, 0.4, {"attack": 0.03, "release": 0.12}),
			_part("melody", "trumpet", -7.0, 0.6, {"attack": 0.03, "release": 0.14, "from_bar": 9}),
			_part("bass", "tuba_stac", -3.0, 0.55),
			_part("bass", "contrabass_pizz", -8.0, 0.6),
			_part("oom", "horn_stac", -9.0, 0.5),
			_part("oom", "trombone_stac", -11.0, 0.66),
			_part("pad", "violas", -15.0, 0.56, {"attack": 0.6, "release": 1.0}),
			_part("pad", "violins", -17.0, 0.36, {"shift": 12, "attack": 0.7, "release": 1.0}),
			_part("drum", PERCUSSION_PART, -10.0, 0.5),
		],
		"chords": {
			"C": {"pad": "E3 G3 C4", "bass": "C2/0/2 G2/4/2"},
			"G7": {"pad": "F3 G3 B3", "bass": "G2/0/2 D2/4/2"},
			"F": {"pad": "F3 A3 C4", "bass": "F2/0/2 C2/4/2"},
			"A7": {"pad": "E3 G3 C#4", "bass": "A2/0/2 E2/4/2"},
			"Dm": {"pad": "F3 A3 D4", "bass": "D2/0/2 A2/4/2"},
		},
		"every_bar": {
			"oom": "@pad:- - c - - - c -",
			"drum": "bd/0/0.5 snare/2/0.6 bd/4/0.4 snare/6/0.6 snare/7/0.3",
		},
		"bars": _bars([
			["C", "E5/0/1 G5/1/1 C6/2/2 B5/4/1 A5/5/1 G5/6/2"],
			["C", "E5/0/2 G5/2/2 E5/4/2 C5/6/2"],
			["G7", "D5/0/1 F5/1/1 B5/2/2 A5/4/1 G5/5/1 F5/6/2"],
			["G7", "D5/0/2 F5/2/2 D5/4/2 B4/6/2"],
			["G7", "G5/0/1 A5/1/1 B5/2/2 D6/4/2 B5/6/2"],
			["G7", "A5/0/1 G5/1/1 F5/2/2 D5/4/2 F5/6/2"],
			["C", "E5/0/1 G5/1/1 C6/2/2 D6/4/1 C6/5/1 G5/6/2"],
			["C", "E5/0/3 C6/4/3"],
			["F", "A5/0/3 C6/3/1 A5/4/2 F5/6/2"],
			["F", "A5/0/1 Bb5/1/1 A5/2/1 G5/3/1 F5/4/4"],
			["C", "G5/0/3 C6/3/1 G5/4/2 E5/6/2"],
			["A7", "G5/0/1 A5/1/1 G5/2/1 E5/3/1 C#5/4/4"],
			["Dm", "D5/0/1 E5/1/1 F5/2/2 A5/4/2 D6/6/2"],
			["G7", "B5/0/2 A5/2/1 G5/3/1 F5/4/2 D5/6/2"],
			["C", "E5/0/1 G5/1/1 C6/2/2 G5/4/1 E5/5/1 C5/6/2"],
			["G7", "D5/0/2 G5/2/2 B5/4/2 D6/6/2"],
		]),
	}


## Silvesternacht: a festive waltz. Violins and glockenspiel sing, the harp plays the waltz steps,
## bells chime and sleigh bells jingle.
static func silvester() -> Dictionary:
	return {
		"id": "silvester", "name": "Silvesternacht", "key": "A major", "beats": 6, "bar_seconds": 1.8, "hall": 0.55,
		"parts": [
			_part("melody", "violins", 1.0, 0.38, {"attack": 0.12, "release": 0.5}),
			_part("melody", "glock", -8.0, 0.45, {"shift": 12}),
			_part("melody", "flute", -8.0, 0.55, {"attack": 0.07, "release": 0.4, "from_bar": 9}),
			_part("waltz", "harp", -6.0, 0.3),
			_part("waltz", "violas_pizz", -10.0, 0.58),
			_part("boom", "contrabass_pizz", -3.0, 0.6),
			_part("boom", "harp", -7.0, 0.3, {"shift": 12}),
			_part("pad", "violas", -14.0, 0.56, {"attack": 0.7, "release": 1.3}),
			_part("pad", "cellos", -15.0, 0.66, {"shift": -12, "attack": 0.7, "release": 1.3}),
			_part("chime", "bells", -7.0, 0.7),
			_part("jingle", PERCUSSION_PART, -17.0, 0.6),
			_part("shine", PERCUSSION_PART, -8.0, 0.5),
		],
		"chords": {
			"A": {"pad": "A3 C#4 E4", "bass": "A2"},
			"E7": {"pad": "G#3 B3 D4", "bass": "E2"},
			"F#m": {"pad": "A3 C#4 F#4", "bass": "F#2"},
			"D": {"pad": "A3 D4 F#4", "bass": "D2"},
			"E": {"pad": "G#3 B3 E4", "bass": "E2"},
			"C#m": {"pad": "G#3 C#4 E4", "bass": "C#2"},
			"Bm": {"pad": "B3 D4 F#4", "bass": "B1"},
			"A/E": {"pad": "A3 C#4 E4", "bass": "E2"},
		},
		"every_bar": {
			"waltz": "@pad:- - c - c -",
			"boom": "@bass:0 - - - - -",
			"jingle": "sleigh/0 sleigh/2/0.6 sleigh/4/0.6",
		},
		"bars": _bars([
			["A", "E5/0/2 A5/2/2 C#6/4/2", {"chime": "E5/0", "shine": "tri/0/0.6"}],
			["A", "B5/0/3 A5/3/1 E5/4/2"],
			["E7", "D5/0/2 G#5/2/2 B5/4/2"],
			["E7", "A5/0/3 G#5/3/1 E5/4/2"],
			["F#m", "C#6/0/4 A5/4/2", {"chime": "C#5/0", "shine": "tri/0/0.6"}],
			["F#m", "F#5/0/2 A5/2/2 C#6/4/2"],
			["D", "D6/0/4 C#6/4/1 B5/5/1"],
			["E", "B5/0/4 G#5/4/2", {"shine": "swell/6/0.6"}],
			["A", "A5/0/2 C#6/2/2 E6/4/2", {"chime": "E5/0", "shine": "crash/0/0.35"}],
			["C#m", "E6/0/3 D6/3/1 C#6/4/2"],
			["D", "D6/0/2 B5/2/2 A5/4/2"],
			["Bm", "B5/0/4 F#5/4/2"],
			["A/E", "E5/0/2 A5/2/2 C#6/4/2", {"chime": "E5/0", "shine": "tri/0/0.6"}],
			["E7", "B5/0/2 D6/2/2 G#5/4/2"],
			["A", "A5/0/4 C#6/4/2", {"chime": "A4/0 C#5/2 E5/4"}],
			["A", "A5/0/5", {"chime": "A4/0 E5/3", "shine": "belltree/3/0.5"}],
		]),
	}


## Vulkaninsel Feuerschlund: dark and heavy, in the phrygian mode on D. Low brass and hammering
## low strings, the big drum, a gong and the anvil; horns and trombones carry the tune.
static func volcano() -> Dictionary:
	var metal := {"metal": "anvil/0/0.8 anvil/3/0.6 anvil/6/0.8"}
	return {
		"id": "volcano", "name": "Vulkaninsel Feuerschlund", "key": "D phrygian", "beats": 8, "bar_seconds": 2.4, "hall": 0.55,
		"parts": [
			_part("melody", "horn", -2.0, 0.42, {"shift": -12, "attack": 0.08, "release": 0.5}),
			_part("melody", "trombone", -5.0, 0.62, {"shift": -12, "attack": 0.1, "release": 0.5}),
			_part("melody", "trumpet", -9.0, 0.36, {"attack": 0.06, "release": 0.5, "from_bar": 9}),
			_part("bass", "tuba", -5.0, 0.55, {"attack": 0.15, "release": 0.8}),
			_part("bass", "trombone", -9.0, 0.64, {"shift": 12, "attack": 0.2, "release": 0.8}),
			_part("hammer", "cellos_spic", -7.0, 0.66),
			_part("hammer", "contrabass_pizz", -6.0, 0.6),
			_part("stab", "violas_spic", -12.0, 0.56),
			_part("pad", "violins_trem", -14.0, 0.36, {"shift": 12, "attack": 0.8, "release": 1.4}),
			_part("pad", "cellos", -12.0, 0.66, {"attack": 0.8, "release": 1.4}),
			_part("drum", PERCUSSION_PART, -6.0, 0.5),
			_part("metal", PERCUSSION_PART, -13.0, 0.7),
		],
		"chords": {
			"Dm": {"pad": "D3 F3 A3 D4", "bass": "D2"},
			"Bb": {"pad": "D3 F3 Bb3 D4", "bass": "Bb1"},
			"A": {"pad": "C#3 E3 A3 C#4", "bass": "A1"},
			"Eb": {"pad": "Eb3 G3 Bb3 Eb4", "bass": "Eb2"},
			"Gm": {"pad": "D3 G3 Bb3 D4", "bass": "G1"},
		},
		"every_bar": {
			"hammer": "@bass+12:0 - 0 0 - 0 0 -",
			"stab": "@pad:c - - c - - c -",
			"drum": "bd/0 bd/3/0.55 bd/6/0.7",
		},
		"bars": _bars([
			["Dm", "D4/0/3 F4/3/3 A4/6/2", {"metal": "gong/0"}],
			["Dm", "A4/0/3 G4/3/1 F4/4/4"],
			["Bb", "D4/0/3 F4/3/3 Bb4/6/2"],
			["A", "A4/0/4 G4/4/1 E4/5/3", metal],
			["Dm", "D4/0/3 F4/3/3 A4/6/2"],
			["Eb", "Bb4/0/3 G4/3/3 Eb4/6/2"],
			["Dm", "F4/0/3 A4/3/3 D5/6/2"],
			["A", "C#5/0/4 A4/4/4", metal],
			["Gm", "D5/0/3 Bb4/3/3 G4/6/2", {"metal": "gong/0"}],
			["Bb", "F4/0/3 Bb4/3/3 D5/6/2"],
			["Eb", "Eb5/0/4 D5/4/1 Bb4/5/1 G4/6/2"],
			["A", "E4/0/3 A4/3/3 C#5/6/2", metal],
		]),
	}


## Wolkenreich: floating, in the lydian mode on F. Waves of the harp, a slow flute, high strings,
## hardly any drums.
static func clouds() -> Dictionary:
	var swell := {"shine": "swell/8/0.6"}
	return {
		"id": "clouds", "name": "Wolkenreich", "key": "F lydian", "beats": 8, "bar_seconds": 3.0, "hall": 0.65,
		"parts": [
			_part("melody", "flute", -2.0, 0.45, {"attack": 0.12, "release": 0.8}),
			_part("wave", "harp", -5.0, 0.3),
			_part("spark", "glock", -15.0, 0.6),
			_part("pad", "violins", -10.0, 0.36, {"shift": 12, "attack": 1.2, "release": 2.0}),
			_part("pad", "violas", -10.0, 0.56, {"attack": 1.2, "release": 2.0}),
			_part("bass", "cellos", -6.0, 0.66, {"attack": 0.8, "release": 1.8}),
			_part("bass", "harp", -7.0, 0.3),
			_part("shine", PERCUSSION_PART, -7.0, 0.5),
		],
		"chords": {
			"Fmaj9": {"pad": "A3 C4 E4 G4", "bass": "F2"},
			"C/E": {"pad": "G3 C4 E4 G4", "bass": "E2"},
			"Dm9": {"pad": "F3 A3 C4 E4", "bass": "D2"},
			"Gsus": {"pad": "G3 C4 D4 G4", "bass": "G2"},
			"Fmaj7": {"pad": "A3 C4 E4 A4", "bass": "F2"},
			"Em7": {"pad": "G3 B3 D4 G4", "bass": "E2"},
			"Am9": {"pad": "G3 B3 C4 E4", "bass": "A2"},
			"G": {"pad": "G3 B3 D4 G4", "bass": "G2"},
			"Dm7": {"pad": "F3 A3 C4 F4", "bass": "D2"},
		},
		"every_bar": {
			"wave": "@pad:0 1 2 3 4 5 6 7 6 5 4 3 2 1 2 1",
			"spark": "@pad+24:- - - - - - 3 - - - - - - - 2 -",
		},
		"bars": _bars([
			["Fmaj9", "E5/0/4 G5/4/2 A5/6/2", {"shine": "tri/0/0.5"}],
			["C/E", "G5/0/5 E5/5/3"],
			["Dm9", "F5/0/3 E5/3/2 C5/5/3"],
			["Gsus", "D5/0/6 G5/6/2", swell],
			["Fmaj7", "A5/0/4 B5/4/2 C6/6/2", {"shine": "tri/0/0.5"}],
			["Em7", "B5/0/5 G5/5/3"],
			["Am9", "C6/0/3 B5/3/2 E5/5/3"],
			["G", "D5/0/6", swell],
			["Fmaj7", "C6/0/4 A5/4/2 E6/6/2", {"shine": "tri/0/0.5"}],
			["C/E", "D6/0/3 C6/3/2 G5/5/3"],
			["Dm7", "A5/0/4 F5/4/2 E5/6/2"],
			["Gsus", "D5/0/5 C5/5/3", swell],
		]),
	}


## Todesstern: a threatening march in C minor. The snare drum drives, low brass and low strings
## weigh down, the trumpets call out the tune.
static func deathstar() -> Dictionary:
	return {
		"id": "deathstar", "name": "Todesstern", "key": "C minor", "beats": 8, "bar_seconds": 2.2, "hall": 0.5,
		"parts": [
			_part("melody", "trumpet", -3.0, 0.42, {"attack": 0.04, "release": 0.35}),
			_part("melody", "horn", -9.0, 0.55, {"shift": -24, "attack": 0.06, "release": 0.4}),
			_part("bass", "tuba", -5.0, 0.55, {"attack": 0.12, "release": 0.7}),
			_part("bass", "trombone", -8.0, 0.64, {"shift": 12, "attack": 0.15, "release": 0.7}),
			_part("tread", "cellos_spic", -8.0, 0.66),
			_part("tread", "contrabass_pizz", -8.0, 0.6),
			_part("pad", "violins_trem", -14.0, 0.36, {"shift": 12, "attack": 0.9, "release": 1.5}),
			_part("pad", "cellos", -12.0, 0.66, {"attack": 0.8, "release": 1.4}),
			_part("drum", PERCUSSION_PART, -9.0, 0.5),
			_part("deep", PERCUSSION_PART, -8.0, 0.5),
			_part("metal", PERCUSSION_PART, -14.0, 0.6),
		],
		"chords": {
			"Cm": {"pad": "C3 Eb3 G3 C4", "bass": "C2"},
			"Ab": {"pad": "C3 Eb3 Ab3 C4", "bass": "Ab1"},
			"G": {"pad": "B2 D3 G3 B3", "bass": "G1"},
			"Fm": {"pad": "C3 F3 Ab3 C4", "bass": "F1"},
			"Db": {"pad": "Db3 F3 Ab3 Db4", "bass": "Db2"},
		},
		"every_bar": {
			"tread": "@bass+12:0 - 0 0 0 - 0 0",
			"drum": "snare/0 snare/1.5/0.4 snare/2/0.7 snare/3/0.6 snare/4/0.9 snare/5.5/0.4 snare/6/0.7 snare/7/0.5 snare/7.5/0.5",
			"deep": "bd/0 bd/4/0.6",
		},
		"bars": _bars([
			["Cm", "C5/0/4 Eb5/4/2 D5/6/2", {"metal": "gong/0/0.7"}],
			["Cm", "G4/0/6 C5/6/2"],
			["Ab", "Eb5/0/4 F5/4/2 Eb5/6/2"],
			["G", "D5/0/6 B4/6/2"],
			["Cm", "C5/0/4 Eb5/4/2 G5/6/2", {"metal": "cymbal/0/0.6"}],
			["Fm", "Ab5/0/4 G5/4/2 F5/6/2"],
			["Db", "Ab5/0/3 F5/3/3 Db5/6/2"],
			["G", "D5/0/7"],
			["Ab", "Eb5/0/3 C5/3/3 Ab4/6/2", {"metal": "cymbal/0/0.6"}],
			["Fm", "C5/0/3 F5/3/3 Ab5/6/2"],
			["Db", "Ab5/0/4 F5/4/2 Db5/6/2"],
			["G", "D5/0/4 G4/4/2 B4/6/2", {"metal": "swell/8/0.6"}],
		]),
	}


## Taubenstadt: playful. Plucked strings hop along, xylophone and clarinet chatter, the bassoon
## waddles underneath.
static func pigeons() -> Dictionary:
	return {
		"id": "pigeons", "name": "Taubenstadt", "key": "G major", "beats": 8, "bar_seconds": 1.8, "hall": 0.42,
		"parts": [
			_part("melody", "xylo", -6.0, 0.4),
			_part("melody", "clarinet", -4.0, 0.58, {"shift": -12, "attack": 0.03, "release": 0.1}),
			_part("hop", "cellos_pizz", -5.0, 0.66),
			_part("hop", "contrabass_pizz", -7.0, 0.6),
			_part("peck", "violas_pizz", -8.0, 0.56),
			_part("peck", "violins_pizz", -9.0, 0.36, {"shift": 12}),
			_part("waddle", "bassoon_stac", -9.0, 0.6),
			_part("pad", "violas", -15.0, 0.56, {"attack": 0.6, "release": 1.0}),
			_part("pad", "violins", -17.0, 0.36, {"shift": 12, "attack": 0.7, "release": 1.0}),
			_part("jingle", PERCUSSION_PART, -16.0, 0.6),
		],
		"chords": {
			"G": {"pad": "G3 B3 D4", "bass": "G2"},
			"C": {"pad": "G3 C4 E4", "bass": "C2"},
			"D7": {"pad": "F#3 A3 C4", "bass": "D2"},
			"Em": {"pad": "G3 B3 E4", "bass": "E2"},
			"Am": {"pad": "A3 C4 E4", "bass": "A2"},
			"G/B": {"pad": "G3 B3 D4", "bass": "B2"},
		},
		"every_bar": {
			"hop": "@bass:0 - - - 0 - - -",
			"peck": "@pad:- - c - - c c -",
			"waddle": "@pad-12:0 - 2 - 1 - 2 -",
			"jingle": "tri/0/0.6 tamb/2/0.6 tamb/6/0.6",
		},
		"bars": _bars([
			["G", "D5/0/1 D5/1/1 G5/2/1 B5/3/1 D6/4/2 B5/6/2"],
			["G", "A5/0/1 B5/1/1 A5/2/1 G5/3/1 D5/4/3"],
			["C", "E5/0/1 E5/1/1 G5/2/1 C6/3/1 E6/4/2 C6/6/2"],
			["D7", "D6/0/1 C6/1/1 A5/2/1 F#5/3/1 D5/4/3"],
			["G", "D5/0/1 D5/1/1 G5/2/1 B5/3/1 D6/4/2 G6/6/2"],
			["Em", "E6/0/2 B5/2/2 G5/4/2 E5/6/2"],
			["Am", "A5/0/1 B5/1/1 C6/2/2 E6/4/1 C6/5/1 A5/6/2"],
			["D7", "F#5/0/2 A5/2/2 D6/4/3"],
			["C", "E6/0/1 E6/1/1 C6/2/2 G5/4/1 A5/5/1 G5/6/2"],
			["G/B", "D6/0/1 D6/1/1 B5/2/2 G5/4/2 D5/6/2"],
			["Am", "C6/0/1 C6/1/1 A5/2/2 E5/4/1 A5/5/1 C6/6/2"],
			["D7", "A5/0/1 F#5/1/1 D5/2/2 F#5/4/2 A5/6/2"],
			["Em", "B5/0/2 G5/2/1 E5/3/1 G5/4/2 B5/6/2"],
			["C", "C6/0/2 G5/2/1 E5/3/1 G5/4/2 C6/6/2"],
			["D7", "D6/0/1 C6/1/1 A5/2/1 F#5/3/1 A5/4/1 C6/5/1 D6/6/1 F#6/7/1"],
			["G", "G6/0/2 D6/2/2 G5/4/3"],
		]),
	}


## Gletscherland: wide, cold and clear, in B minor. Flute (later with the piccolo) and glockenspiel
## sing above waves of the harp and sustained strings; short low strings keep a steady pulse,
## sleigh bells and tubular bells glitter. The last bar hangs on the open chord of A and leads back.
static func ice() -> Dictionary:
	var swell := {"shine": "swell/8/0.6"}
	var ring := {"shine": "tri/0/0.5"}
	return {
		"id": "ice", "name": "Gletscherland", "key": "B minor", "beats": 8, "bar_seconds": 2.0, "hall": 0.6,
		"parts": [
			_part("melody", "flute", -2.0, 0.44, {"attack": 0.08, "release": 0.5}),
			_part("melody", "glock", -10.0, 0.36, {"shift": 12}),
			_part("melody", "piccolo", -10.0, 0.56, {"attack": 0.08, "release": 0.5, "from_bar": 9, "to_bar": 12}),
			_part("melody", "piccolo", -10.0, 0.56, {"attack": 0.08, "release": 0.5, "from_bar": 14}),
			_part("wave", "harp", -6.0, 0.3),
			_part("spark", "glock", -15.0, 0.64),
			_part("pad", "violins", -10.0, 0.36, {"shift": 12, "attack": 0.9, "release": 1.6}),
			_part("pad", "violas", -11.0, 0.56, {"attack": 0.9, "release": 1.6}),
			_part("bass", "cellos", -8.0, 0.66, {"attack": 0.5, "release": 1.2}),
			_part("bass", "contrabass", -8.0, 0.6, {"attack": 0.4, "release": 1.0}),
			_part("drive", "cellos_spic", -9.0, 0.66),
			_part("step", "contrabass_pizz", -7.0, 0.6),
			_part("chime", "bells", -7.0, 0.7),
			_part("drum", PERCUSSION_PART, -12.0, 0.5),
			_part("jingle", PERCUSSION_PART, -18.0, 0.6),
			_part("shine", PERCUSSION_PART, -8.0, 0.5),
		],
		"chords": {
			"Bm": {"pad": "F#3 B3 D4 F#4", "bass": "B1"},
			"G": {"pad": "G3 B3 D4 G4", "bass": "G1"},
			"D": {"pad": "F#3 A3 D4 F#4", "bass": "D2"},
			"D/F#": {"pad": "F#3 A3 D4 F#4", "bass": "F#2"},
			"A": {"pad": "E3 A3 C#4 E4", "bass": "A1"},
			"Asus": {"pad": "E3 A3 D4 E4", "bass": "A1"},
			"Em": {"pad": "G3 B3 E4 G4", "bass": "E2"},
			"F#m": {"pad": "F#3 A3 C#4 F#4", "bass": "F#2"},
		},
		"every_bar": {
			"wave": "@pad:0 2 1 2 3 2 1 2 0 2 1 2 3 2 4 2",
			"spark": "@pad+24:- - - 3 - - - 2",
			"drive": "@bass+12:0 0 0 0 0 0 0 0",
			"step": "@bass+12:0 - - - 0 - - -",
			"drum": "bd/0/0.6 bd/4/0.4",
			"jingle": "sleigh/2/0.6 sleigh/6/0.6",
		},
		"bars": _bars([
			["Bm", "F#5/0/3 B5/3/1 D6/4/4", {"chime": "B4/0", "shine": "tri/0/0.5"}],
			["G", "E6/0/3 D6/3/1 B5/4/4"],
			["D", "A5/0/3 D6/3/1 F#6/4/4"],
			["A", "E6/0/4 C#6/4/2 A5/6/2"],
			["Bm", "F#5/0/3 B5/3/1 D6/4/2 F#6/6/2", ring],
			["Em", "G6/0/3 F#6/3/1 E6/4/2 B5/6/2"],
			["G", "D6/0/2 B5/2/2 G5/4/2 B5/6/2"],
			["F#m", "C#6/0/6 A5/6/2", swell],
			["D", "F#6/0/4 E6/4/2 D6/6/2", {"chime": "D5/0", "shine": "crash/0/0.3"}],
			["A", "C#6/0/3 E6/3/1 A5/4/4"],
			["Bm", "B5/0/2 D6/2/2 F#6/4/3 E6/7/1"],
			["G", "D6/0/5 B5/5/1 G5/6/2"],
			["Em", "E5/0/2 G5/2/2 B5/4/2 E6/6/2", {"chime": "B4/0", "shine": "tri/0/0.5"}],
			["D/F#", "D6/0/3 A5/3/1 F#5/4/4"],
			["G", "G5/0/2 B5/2/2 D6/4/2 G6/6/2", {"shine": "belltree/4/0.4"}],
			["Asus", "E6/0/6", swell],
		]),
	}


## Saturnringe: an adventure among the rings, in E minor and in 12/8 time (an original piece). Low
## strings gallop, trumpet and horn carry the tune, the violins join for the brighter second half
## in G; sustained horns and shimmering strings keep it wide, the harp glitters like ice in the sun.
static func saturn() -> Dictionary:
	return {
		"id": "saturn", "name": "Saturnringe", "key": "E minor", "beats": 12, "bar_seconds": 2.2, "hall": 0.6,
		"parts": [
			_part("melody", "trumpet", -3.0, 0.42, {"attack": 0.04, "release": 0.35}),
			_part("melody", "horn", -5.0, 0.56, {"shift": -24, "attack": 0.07, "release": 0.45}),
			_part("melody", "violins", -1.0, 0.34, {"attack": 0.08, "release": 0.4, "from_bar": 9}),
			_part("bass", "tuba", -6.0, 0.55, {"attack": 0.12, "release": 0.7}),
			_part("bass", "trombone", -9.0, 0.64, {"shift": 12, "attack": 0.15, "release": 0.7}),
			_part("gallop", "cellos_spic", -7.0, 0.66),
			_part("gallop", "contrabass_pizz", -8.0, 0.6),
			_part("stab", "violas_spic", -12.0, 0.56),
			_part("pad", "violins_trem", -14.0, 0.36, {"shift": 12, "attack": 0.9, "release": 1.5}),
			_part("pad", "cellos", -12.0, 0.66, {"attack": 0.8, "release": 1.4}),
			_part("pad", "horn", -13.0, 0.5, {"attack": 0.5, "release": 1.2}),
			_part("glitter", "harp", -11.0, 0.3),
			_part("drum", PERCUSSION_PART, -11.0, 0.5),
			_part("deep", PERCUSSION_PART, -8.0, 0.5),
			_part("metal", PERCUSSION_PART, -9.0, 0.6),
		],
		"chords": {
			"Em": {"pad": "E3 G3 B3 E4", "bass": "E2"},
			"C": {"pad": "E3 G3 C4 E4", "bass": "C2"},
			"D": {"pad": "D3 F#3 A3 D4", "bass": "D2"},
			"B": {"pad": "D#3 F#3 B3 D#4", "bass": "B1"},
			"Am": {"pad": "E3 A3 C4 E4", "bass": "A1"},
			"G": {"pad": "D3 G3 B3 D4", "bass": "G1"},
		},
		"every_bar": {
			"gallop": "@bass+12:0 - 0 0 - 0 0 - 0 0 - 0",
			"stab": "@pad:c - - - - - c - - - - -",
			"glitter": "@pad+24:- - - 3 2 1 - - - 2 1 0",
			"drum": "snare/0/0.8 snare/3/0.5 snare/6/0.7 snare/9/0.5 snare/10/0.3 snare/11/0.4",
			"deep": "bd/0 bd/6/0.6",
		},
		"bars": _bars([
			["Em", "E5/0/5 D5/5/1 E5/6/3 G5/9/3", {"metal": "crash/0/0.5"}],
			["C", "G5/0/6 E5/6/3 C5/9/3"],
			["D", "D5/0/5 C5/5/1 D5/6/3 F#5/9/3"],
			["B", "F#5/0/9 B4/9/3"],
			["Em", "E5/0/5 D5/5/1 E5/6/3 B5/9/3", {"metal": "cymbal/0/0.5"}],
			["Am", "C6/0/6 B5/6/3 A5/9/3"],
			["C", "G5/0/3 E5/3/3 G5/6/3 C6/9/3"],
			["D", "A5/0/9 D5/9/3", {"metal": "swell/12/0.7"}],
			["G", "B5/0/6 D6/6/3 B5/9/3", {"metal": "crash/0/0.6"}],
			["D", "A5/0/6 F#5/6/3 D5/9/3"],
			["Em", "G5/0/3 F#5/3/3 E5/6/3 B5/9/3"],
			["C", "E5/0/6 G5/6/6"],
			["Am", "A5/0/3 B5/3/3 C6/6/6", {"metal": "cymbal/0/0.5"}],
			["G", "D6/0/6 B5/6/3 G5/9/3"],
			["C", "E5/0/3 G5/3/3 C6/6/3 B5/9/3"],
			["B", "B5/0/10", {"metal": "swell/12/0.7"}],
		]),
	}


## Victory ceremony: a fanfare in D major. Trumpets above horns and trombones, the tuba below,
## drums and cymbals.
static func victory() -> Dictionary:
	return {
		"id": "victory", "name": "Siegerehrung", "key": "D major", "beats": 8, "bar_seconds": 2.0, "hall": 0.55,
		"parts": [
			_part("melody", "trumpet", -2.0, 0.4, {"attack": 0.03, "release": 0.3}),
			_part("melody", "violins", -5.0, 0.34, {"attack": 0.08, "release": 0.4}),
			_part("pad", "horn", -8.0, 0.56, {"attack": 0.1, "release": 0.6}),
			_part("pad", "trombone", -10.0, 0.64, {"attack": 0.12, "release": 0.6}),
			_part("pad", "violins", -12.0, 0.36, {"shift": 12, "attack": 0.4, "release": 1.0}),
			_part("pad", "violas", -12.0, 0.56, {"attack": 0.4, "release": 1.0}),
			_part("bass", "tuba", -5.0, 0.55, {"attack": 0.08, "release": 0.6}),
			_part("bass", "contrabass", -7.0, 0.6, {"attack": 0.2, "release": 0.8}),
			_part("bright", "glock", -12.0, 0.5),
			_part("drum", PERCUSSION_PART, -9.0, 0.5),
			_part("deep", PERCUSSION_PART, -7.0, 0.5),
			_part("metal", PERCUSSION_PART, -6.0, 0.6),
		],
		"chords": {
			"D": {"pad": "D3 F#3 A3 D4", "bass": "D2"},
			"G": {"pad": "D3 G3 B3 D4", "bass": "G1"},
			"A": {"pad": "C#3 E3 A3 C#4", "bass": "A1"},
			"Bm": {"pad": "D3 F#3 B3 D4", "bass": "B1"},
		},
		"every_bar": {
			"bright": "@pad+36:0 - 1 - 2 - 3 -",
			"drum": "snare/0 snare/3/0.5 snare/4/0.8 snare/6/0.5 snare/7/0.5",
			"deep": "bd/0 bd/4/0.6",
		},
		"bars": _bars([
			["D", "D5/0/1.5 D5/1.5/0.5 F#5/2/2 A5/4/3 F#5/7/1", {"metal": "crash/0/0.8"}],
			["G", "G5/0/1.5 G5/1.5/0.5 B5/2/2 D6/4/4"],
			["A", "C#6/0/2 B5/2/1 A5/3/1 E5/4/2 A5/6/2"],
			["D", "A5/0/5 D5/6/1 F#5/7/1", {"metal": "swell/8/0.6"}],
			["Bm", "B5/0/3 A5/3/1 F#5/4/2 D5/6/2", {"metal": "crash/0/0.6"}],
			["G", "G5/0/3 A5/3/1 B5/4/2 D6/6/2"],
			["A", "A5/0/2 C#6/2/2 D6/4/1 C#6/5/1 A5/6/2"],
			["D", "D6/0/6", {"metal": "swell/8/0.7"}],
		]),
	}


## The voices of one bar: what is the same in every bar, then the voices of the chord, then what
## the bar itself says.
static func voices_of(piece: Dictionary, index: int) -> Dictionary:
	var bar: Dictionary = (piece.get("bars", []) as Array)[index]
	var out: Dictionary = (piece.get("every_bar", {}) as Dictionary).duplicate()
	out.merge((piece.get("chords", {}) as Dictionary).get(bar.get("chord", ""), {}), true)
	for voice: String in bar:
		if voice != "chord":
			out[voice] = bar[voice]
	return out


## Reads one bar. Returns {"notes": {voice: [[midi, first beat, beats]]}, "hits": {voice: [[name,
## beat, loudness]]}}; what cannot be read is added to `problems`.
static func read_bar(piece: Dictionary, index: int, problems: PackedStringArray) -> Dictionary:
	var beats := int(piece.get("beats", 8))
	var voices := voices_of(piece, index)
	var notes := {}
	var hits := {}
	var patterns: Array[String] = []
	for voice: String in voices:
		var text := String(voices[voice]).strip_edges()
		if text.begins_with("@"):
			patterns.append(voice)
			continue
		for token in text.split(" ", false):
			var f := token.split("/")
			var first := float(f[1]) if f.size() > 1 else 0.0
			if f.size() > 3 or (f.size() > 1 and not f[1].is_valid_float()) or (f.size() > 2 and not f[2].is_valid_float()) or first < 0.0 or first > beats:
				problems.append("bar %d, %s: '%s' cannot be read" % [index + 1, voice, token])
			elif PERCUSSION.has(f[0]):
				if not hits.has(voice):
					hits[voice] = []
				(hits[voice] as Array).append([f[0], first, float(f[2]) if f.size() > 2 else 1.0])
			elif ChipSynth.note_midi(f[0]) >= 0:
				var length := float(f[2]) if f.size() > 2 else (1.0 if f.size() > 1 else float(beats))
				if length <= 0.0:
					problems.append("bar %d, %s: '%s' has no length" % [index + 1, voice, token])
				if not notes.has(voice):
					notes[voice] = []
				(notes[voice] as Array).append([ChipSynth.note_midi(f[0]), first, length])
			else:
				problems.append("bar %d, %s: unknown note or percussion '%s'" % [index + 1, voice, token])
	for voice in patterns:
		var text := String(voices[voice])
		var colon := text.find(":")
		var head := text.substr(1, colon - 1) if colon > 0 else ""
		var shift := 0
		for symbol: String in ["+", "-"]:
			var at := head.find(symbol)
			if at > 0:
				shift = int(head.substr(at))
				head = head.substr(0, at)
		if not notes.has(head):
			problems.append("bar %d, %s: the pattern names the voice '%s', which has no notes here" % [index + 1, voice, head])
			continue
		var pitches: Array[int] = []
		for note: Array in notes[head]:
			if not pitches.has(int(note[0])):
				pitches.append(int(note[0]))
		pitches.sort()
		var steps := text.substr(colon + 1).split(" ", false)
		if steps.is_empty():
			problems.append("bar %d, %s: the pattern has no steps" % [index + 1, voice])
			continue
		var step := float(beats) / steps.size()
		var out: Array = []
		for i in steps.size():
			var token := steps[i]
			if token == "-":
				continue
			var chosen: Array[int] = []
			if token == "c":
				chosen = pitches.duplicate()
			elif token.is_valid_int() and int(token) >= 0:
				var n := int(token)
				@warning_ignore("integer_division")
				chosen = [pitches[n % pitches.size()] + 12 * (n / pitches.size())]
			else:
				problems.append("bar %d, %s: step '%s' cannot be read" % [index + 1, voice, token])
			for midi in chosen:
				out.append([midi + shift, i * step, step])
		notes[voice] = out
	return {"notes": notes, "hits": hits}


## The piece as numbers for the script that plays it with recorded instruments
## (tools/music/render.py): every note as [midi, beat counted from the beginning, beats], every
## percussion hit as [name, beat, loudness], the parts as written.
static func as_numbers(piece: Dictionary) -> Dictionary:
	var beats := int(piece.get("beats", 8))
	var voices := {}
	var hits := {}
	var roots: Array = []
	var problems := PackedStringArray()
	var count := (piece.get("bars", []) as Array).size()
	for index in count:
		var bar := read_bar(piece, index, problems)
		for voice: String in bar["notes"]:
			if not voices.has(voice):
				voices[voice] = []
			for note: Array in bar["notes"][voice]:
				(voices[voice] as Array).append([int(note[0]), index * beats + float(note[1]), float(note[2])])
		for voice: String in bar["hits"]:
			if not hits.has(voice):
				hits[voice] = []
			for hit: Array in bar["hits"][voice]:
				(hits[voice] as Array).append([hit[0], index * beats + float(hit[1]), float(hit[2])])
		var root := -1
		var lowest := 1000
		for note: Array in (bar["notes"] as Dictionary).get("bass", []):
			if float(note[1]) == 0.0 and int(note[0]) < lowest:
				lowest = int(note[0])
				root = lowest % 12
		roots.append(root)
	return {
		"format": 2, "id": String(piece.get("id", "")), "name": String(piece.get("name", "")),
		"bar_seconds": float(piece.get("bar_seconds", 0.0)), "beats": beats, "bar_count": count,
		"hall": float(piece.get("hall", 0.5)), "parts": piece.get("parts", []),
		"voices": voices, "hits": hits, "roots": roots,
	}


static func length_seconds(piece: Dictionary) -> float:
	return (piece.get("bars", []) as Array).size() * float(piece.get("bar_seconds", 0.0))


## Checks the notation of a piece. Returns a list of problems (empty = everything is fine).
static func check(piece: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if float(piece.get("bar_seconds", 0.0)) <= 0.0:
		problems.append("bar_seconds is missing")
	var bars: Array = piece.get("bars", [])
	if bars.is_empty():
		problems.append("the piece has no bars")
	var chords: Dictionary = piece.get("chords", {})
	var sounding := {}
	for index in bars.size():
		var chord := String((bars[index] as Dictionary).get("chord", ""))
		if not chord.is_empty() and not chords.has(chord):
			problems.append("bar %d: the chord '%s' is not in the table of chords" % [index + 1, chord])
		var bar := read_bar(piece, index, problems)
		for voice: String in bar["notes"]:
			sounding[voice] = "notes"
		for voice: String in bar["hits"]:
			if sounding.get(voice, "hits") != "hits" or (bar["notes"] as Dictionary).has(voice):
				problems.append("bar %d: the voice '%s' mixes notes and percussion" % [index + 1, voice])
			sounding[voice] = "hits"
	var parts: Array = piece.get("parts", [])
	if parts.is_empty():
		problems.append("the piece has no parts")
	for part: Dictionary in parts:
		var voice := String(part.get("voice", ""))
		var instrument := String(part.get("instrument", ""))
		if not sounding.has(voice):
			problems.append("the part for '%s' has no notes" % voice)
		elif instrument == PERCUSSION_PART:
			if sounding[voice] != "hits":
				problems.append("the percussion part '%s' has notes instead of hits" % voice)
		elif not INSTRUMENTS.has(instrument):
			problems.append("unknown instrument '%s'" % instrument)
		elif sounding[voice] != "notes":
			problems.append("the part '%s' for %s has percussion hits instead of notes" % [voice, instrument])
	return problems


## All notes of the piece as MIDI numbers (for checking the key and the range).
static func all_notes(piece: Dictionary, voice := "") -> PackedInt32Array:
	var out := PackedInt32Array()
	var numbers := as_numbers(piece)
	for name: String in numbers["voices"]:
		if voice.is_empty() or name == voice:
			for note: Array in numbers["voices"][name]:
				out.append(int(note[0]))
	return out
