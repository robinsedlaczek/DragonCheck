class_name ChipSynth
extends RefCounted
## Sound generator in the style of an 8-bit console. Renders a piece (see ChipSongs) into 8-bit
## sound: two square-wave voices (melody and chords as arpeggios), one triangle voice in coarse steps
## (bass) and one noise voice (drums).
##
## Time is counted in steps (sixteenth notes). A bar has song["steps"] steps (16 = 4/4, 12 = 6/8).
## Melody notation per bar: "E5:2 G5:2 r:4 A5:8" = note name with octave (or r for a rest) and
## length in steps. Chords per bar: "C", "Am", "G7", or two chords for the two halves: "F G".

const RATE := 22050
const NOTE_PC := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
const CHORDS := {
	"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10],
	"maj7": [0, 4, 7, 11], "dim": [0, 3, 6], "sus4": [0, 5, 7],
}
const SCALES := {
	"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10],
	"dorian": [0, 2, 3, 5, 7, 9, 10], "phrygian": [0, 1, 3, 5, 7, 8, 10],
}
const DEFAULTS := {
	"steps": 16, "bpm": 130.0, "scale": "major",
	"lead_duty": 0.5, "lead_vol": 0.26, "lead_shift": 0, "vibrato": true,
	"arp": [0, 1, 2, 1], "arp_rate": 1, "arp_duty": 0.25, "arp_vol": 0.11, "arp_octave": 5,
	"bass": "r.r.o.r.5.r.o.r.", "bass_vol": 0.3,
	"drums": "k.h.s.h.k.h.s.h.", "drum_vol": 1.0,
}
const BLOCK := 96
const MASTER := 0.85

## Set to true to make running render() calls stop early (when the game quits).
static var abort := false


# ---------------------------------------------------------------- Notation

## MIDI number of a note name such as "C4" (60), "F#5" or "Bb3"; -1 if it cannot be read.
static func note_midi(text: String) -> int:
	if text.is_empty() or not NOTE_PC.has(text[0]):
		return -1
	var pc: int = NOTE_PC[text[0]]
	var i := 1
	if text.length() > i and text[i] == "#":
		pc += 1
		i += 1
	elif text.length() > i and text[i] == "b":
		pc -= 1
		i += 1
	var octave := text.substr(i)
	if not octave.is_valid_int():
		return -1
	return 12 * (int(octave) + 1) + pc


static func frequency(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


## A chord name as [pitch class of the root, intervals ...]; empty if it cannot be read.
static func chord(text: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	if text.is_empty() or not NOTE_PC.has(text[0]):
		return out
	var pc: int = NOTE_PC[text[0]]
	var i := 1
	if text.length() > i and (text[i] == "#" or text[i] == "b"):
		pc += 1 if text[i] == "#" else -1
		i += 1
	var quality := text.substr(i)
	if not CHORDS.has(quality):
		return out
	out.append(posmod(pc, 12))
	for interval: int in CHORDS[quality]:
		out.append(interval)
	return out


## One bar of melody as a list of [midi or -1 for a rest, length in steps]; null if it cannot be read.
static func parse_melody(text: String) -> Variant:
	var out: Array = []
	for token in text.split(" ", false):
		var parts := token.split(":")
		if parts.size() != 2 or not parts[1].is_valid_int() or int(parts[1]) <= 0:
			return null
		var midi := -1
		if parts[0] != "r":
			midi = note_midi(parts[0])
			if midi < 0:
				return null
		out.append([midi, int(parts[1])])
	return out


## Value of a setting: the bar's section overrides the song, the song overrides the defaults.
static func _opt(song: Dictionary, section: Dictionary, key: String) -> Variant:
	if section.has(key):
		return section[key]
	return song.get(key, DEFAULTS[key])


## The piece as a flat list of bars in playing order. Each bar: {"chords": [...], "lead": String,
## "section": Dictionary, "name": String}.
static func bars(song: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for section_name: String in song["order"]:
		var section: Dictionary = song["sections"][section_name]
		var chords: Array = section["chords"]
		var lead: Array = section.get("lead", [])
		for i in chords.size():
			out.append({
				"chords": String(chords[i]).split(" ", false),
				"lead": String(lead[i]) if i < lead.size() else "",
				"section": section, "name": section_name,
			})
	return out


static func step_seconds(song: Dictionary) -> float:
	return 60.0 / float(song.get("bpm", DEFAULTS["bpm"])) / 4.0


static func length_seconds(song: Dictionary) -> float:
	return bars(song).size() * int(song.get("steps", 16)) * step_seconds(song)


## Checks the notation of a piece. Returns a list of problems (empty = everything is fine).
static func check(song: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var steps := int(song.get("steps", 16))
	if not SCALES.has(song.get("scale", "major")):
		problems.append("unknown scale '%s'" % song.get("scale", ""))
	if note_midi(String(song.get("key", "C")) + "4") < 0:
		problems.append("unknown key '%s'" % song.get("key", ""))
	for name: String in song["order"]:
		if not song["sections"].has(name):
			problems.append("section '%s' is missing" % name)
	if not problems.is_empty():
		return problems
	for name: String in song["sections"]:
		var section: Dictionary = song["sections"][name]
		var chords: Array = section["chords"]
		var lead: Array = section.get("lead", [])
		if not lead.is_empty() and lead.size() != chords.size():
			problems.append("section %s: %d bars of chords but %d bars of melody" % [name, chords.size(), lead.size()])
		for i in chords.size():
			var names := String(chords[i]).split(" ", false)
			if names.is_empty() or names.size() > 2:
				problems.append("section %s bar %d: one or two chords per bar" % [name, i + 1])
			for c in names:
				if chord(c).is_empty():
					problems.append("section %s bar %d: unknown chord '%s'" % [name, i + 1, c])
		for i in lead.size():
			var notes: Variant = parse_melody(String(lead[i]))
			if notes == null:
				problems.append("section %s bar %d: melody cannot be read" % [name, i + 1])
				continue
			var total := 0
			for n: Array in notes:
				total += int(n[1])
				var midi := int(n[0]) + int(_opt(song, section, "lead_shift"))
				if int(n[0]) >= 0 and (midi < 48 or midi > 96):
					problems.append("section %s bar %d: note outside the playable range" % [name, i + 1])
			if total != steps:
				problems.append("section %s bar %d: melody has %d steps instead of %d" % [name, i + 1, total, steps])
		for key: String in ["bass", "drums"]:
			var pattern := String(_opt(song, section, key))
			if pattern.length() != steps:
				problems.append("section %s: %s pattern has %d steps instead of %d" % [name, key, pattern.length(), steps])
	return problems


## Share of the melody notes (0..1) that belong to the key of the piece or to the chord of their bar.
static func in_key_share(song: Dictionary) -> float:
	var scale: Array = SCALES[song.get("scale", "major")]
	var key_pc := posmod(note_midi(String(song.get("key", "C")) + "4"), 12)
	var total := 0
	var fitting := 0
	for bar in bars(song):
		var allowed := {}
		for interval: int in scale:
			allowed[posmod(key_pc + interval, 12)] = true
		for c: String in bar["chords"]:
			var tones := chord(c)
			for k in range(1, tones.size()):
				allowed[posmod(tones[0] + tones[k], 12)] = true
		var notes: Variant = parse_melody(bar["lead"])
		if notes == null:
			continue
		for n: Array in notes:
			if int(n[0]) < 0:
				continue
			total += 1
			if allowed.has(posmod(int(n[0]), 12)):
				fitting += 1
	return 1.0 if total == 0 else float(fitting) / total


# ---------------------------------------------------------------- Rendering

## Renders the piece (or only its first max_bars bars) into signed 8-bit samples at RATE.
static func render(song: Dictionary, max_bars: int = -1) -> PackedByteArray:
	var list := bars(song)
	if max_bars >= 0 and list.size() > max_bars:
		list.resize(max_bars)
	var steps := int(song.get("steps", 16))
	var step := step_seconds(song) * RATE
	var total := int(round(list.size() * steps * step))
	var buf := PackedFloat32Array()
	buf.resize(total)
	for b in list.size():
		if abort:
			return PackedByteArray()
		var bar: Dictionary = list[b]
		var section: Dictionary = bar["section"]
		var bar_start := b * steps * step
		_lead(buf, bar, song, section, bar_start, step)
		_arps(buf, bar, song, section, bar_start, step, steps)
		_bass(buf, bar, song, section, bar_start, step, steps)
		_drums(buf, song, section, bar_start, step, steps)
	# Mix down to 8 bits (signed), with a little headroom.
	var bytes := PackedByteArray()
	bytes.resize(total)
	for i in total:
		bytes[i] = int(round(clampf(buf[i] * MASTER, -1.0, 1.0) * 127.0)) & 0xFF
	return bytes


## Wraps rendered samples into a looping audio stream.
static func stream(bytes: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_8_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = bytes.size()
	return s


static func _lead(buf: PackedFloat32Array, bar: Dictionary, song: Dictionary, section: Dictionary, bar_start: float, step: float) -> void:
	var notes: Variant = parse_melody(bar["lead"])
	if notes == null:
		return
	var duty := float(_opt(song, section, "lead_duty"))
	var vol := float(_opt(song, section, "lead_vol"))
	var shift := int(_opt(song, section, "lead_shift"))
	var vibrato := bool(_opt(song, section, "vibrato"))
	var at := 0
	for n: Array in notes:
		var length := int(n[1])
		if int(n[0]) >= 0:
			# Short notes are played detached, long ones almost through.
			var gate := 0.78 if length <= 2 else 0.9
			_pulse(buf, int(bar_start + at * step), int(length * step * gate), frequency(int(n[0]) + shift), duty, vol, vibrato)
		at += length


static func _arps(buf: PackedFloat32Array, bar: Dictionary, song: Dictionary, section: Dictionary, bar_start: float, step: float, steps: int) -> void:
	var vol := float(_opt(song, section, "arp_vol"))
	if vol <= 0.0:
		return
	var pattern: Array = _opt(song, section, "arp")
	var rate := maxi(int(_opt(song, section, "arp_rate")), 1)
	var duty := float(_opt(song, section, "arp_duty"))
	var octave := int(_opt(song, section, "arp_octave"))
	var names: PackedStringArray = bar["chords"]
	var index := 0
	for s in range(0, steps, rate):
		var tones := chord(names[mini(s * names.size() / steps, names.size() - 1)])
		if tones.is_empty():
			continue
		var pick := int(pattern[index % pattern.size()])
		index += 1
		# Chord tones upwards from the root; beyond the chord the next octave follows.
		var count := tones.size() - 1
		var midi := 12 * (octave + 1) + tones[0] + tones[1 + pick % count] + 12 * (pick / count)
		_pulse(buf, int(bar_start + s * step), int(rate * step * 0.82), frequency(midi), duty, vol, false)


static func _bass(buf: PackedFloat32Array, bar: Dictionary, song: Dictionary, section: Dictionary, bar_start: float, step: float, steps: int) -> void:
	var vol := float(_opt(song, section, "bass_vol"))
	var pattern := String(_opt(song, section, "bass"))
	if vol <= 0.0 or pattern.length() != steps:
		return
	var names: PackedStringArray = bar["chords"]
	var s := 0
	while s < steps:
		var c := pattern[s]
		var length := 1
		while s + length < steps and pattern[s + length] == ".":
			length += 1
		if c != "-" and c != ".":
			var tones := chord(names[mini(s * names.size() / steps, names.size() - 1)])
			if not tones.is_empty():
				# Root between G2 and F#3, so that the bass is audible on small speakers too.
				var root := (48 if tones[0] < 7 else 36) + tones[0]
				var midi := root
				match c:
					"o":
						midi = root + 12
					"5":
						midi = root + 7
					"3":
						midi = root + tones[1]
				_triangle(buf, int(bar_start + s * step), int(length * step * 0.92), frequency(midi), vol)
		s += length


static func _drums(buf: PackedFloat32Array, song: Dictionary, section: Dictionary, bar_start: float, step: float, steps: int) -> void:
	var vol := float(_opt(song, section, "drum_vol"))
	var pattern := String(_opt(song, section, "drums"))
	if vol <= 0.0 or pattern.length() != steps:
		return
	for s in steps:
		var at := int(bar_start + s * step)
		match pattern[s]:
			"k":
				_kick(buf, at, 0.36 * vol)
			"s":
				_noise(buf, at, int(0.13 * RATE), 0.2 * vol, 2, 9.0)
			"h":
				_noise(buf, at, int(0.035 * RATE), 0.07 * vol, 1, 18.0)


## Square wave with a simple volume envelope and optional vibrato.
static func _pulse(buf: PackedFloat32Array, start: int, length: int, freq: float, duty: float, vol: float, vibrato: bool) -> void:
	var total := buf.size()
	var end := mini(start + length, total)
	var phase := 0.0
	var inc := freq / RATE
	var i := maxi(start, 0)
	var release := mini(int(0.014 * RATE), length / 3)
	while i < end:
		var block_end := mini(i + BLOCK, end)
		var t := float(i - start) / RATE
		# Quick attack, decay to a plateau, short release at the end of the note
		var amp := vol * minf(1.0, 0.25 + t / 0.004) * (0.72 + 0.28 * maxf(0.0, 1.0 - t / 0.09))
		if end - i <= release:
			amp *= float(end - i) / maxf(release, 1.0)
		if vibrato and t > 0.2:
			inc = freq * (1.0 + 0.007 * sin(TAU * 5.5 * t)) / RATE
		var neg := -amp
		for j in range(i, block_end):
			phase += inc
			if phase >= 1.0:
				phase -= 1.0
			buf[j] += amp if phase < duty else neg
		i = block_end


## Triangle wave in 16 coarse steps, as on old consoles.
static func _triangle(buf: PackedFloat32Array, start: int, length: int, freq: float, vol: float) -> void:
	var end := mini(start + length, buf.size())
	var phase := 0.0
	var inc := freq / RATE
	var fade := mini(int(0.008 * RATE), length / 2)
	for j in range(maxi(start, 0), end):
		phase += inc
		if phase >= 1.0:
			phase -= 1.0
		var v := floorf(absf(phase * 2.0 - 1.0) * 15.99) / 7.5 - 1.0
		buf[j] += v * vol * (1.0 if end - j > fade else float(end - j) / fade)


## Bass drum: a tone that drops quickly.
static func _kick(buf: PackedFloat32Array, start: int, vol: float) -> void:
	var length := int(0.11 * RATE)
	var end := mini(start + length, buf.size())
	var phase := 0.0
	for j in range(maxi(start, 0), end):
		var k := float(j - start) / length
		phase += (170.0 * pow(0.26, k)) / RATE
		buf[j] += sin(TAU * phase) * vol * (1.0 - k) * (1.0 - k)


## Noise burst (snare, hi-hat). hold: samples per random value (higher = duller).
static func _noise(buf: PackedFloat32Array, start: int, length: int, vol: float, hold: int, decay: float) -> void:
	var end := mini(start + length, buf.size())
	var state := (start * 7919 + 12345) & 0x7FFFFFFF
	var value := 0.0
	var count := 0
	for j in range(maxi(start, 0), end):
		if count == 0:
			state = (state * 1103515245 + 12345) & 0x7FFFFFFF
			value = float((state >> 16) & 0xFF) / 127.5 - 1.0
			count = hold
		count -= 1
		buf[j] += value * vol * exp(-decay * float(j - start) / RATE * 3.0)
