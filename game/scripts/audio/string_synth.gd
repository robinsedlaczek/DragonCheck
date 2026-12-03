class_name StringSynth
extends RefCounted
## Sound generator for a string ensemble: soft, wide and calm. Each note is played by several
## slightly detuned instruments (saw-like tones with rounded-off overtones) that fade in and out
## slowly; the instruments sit at different places between left and right; a large hall adds a long
## reverb. The result is 16-bit stereo sound that repeats without a break.

const RATE := 16000
## Counts as part of the name of the cache file: raise it when the sound of the synth changes.
const VERSION := 3
const TABLE := 512
const BLOCK := 128
## Seconds of fading out and reverb that are folded back into the beginning, so that the piece
## repeats seamlessly.
const TAIL := 5.0
## Voices: instruments per note, loudness, seconds to fade in and out, vibrato depth.
const VOICES := {
	"bass": {"players": 2, "vol": 0.2, "attack": 1.3, "release": 2.2, "vibrato": 0.0},
	"pad": {"players": 2, "vol": 0.105, "attack": 1.6, "release": 2.6, "vibrato": 0.0012},
	"shimmer": {"players": 2, "vol": 0.03, "attack": 2.4, "release": 2.8, "vibrato": 0.0015},
	"melody": {"players": 3, "vol": 0.12, "attack": 0.55, "release": 1.5, "vibrato": 0.004},
}
## Detuning of the instruments of one note in cents, and where each sits (0 = left, 1 = right).
const DETUNE := [-6.0, 7.0, 0.5]
const PAN := [0.22, 0.78, 0.5]
## Hall: delay lines in milliseconds for the left and the right ear, how much comes back
## (length of the reverb), and how loud the hall is compared with the direct sound.
const COMBS_LEFT := [50.3, 56.1, 61.7, 68.3]
const COMBS_RIGHT := [51.9, 57.4, 63.2, 70.1]
const FEEDBACK := 0.87
const DAMPING := 0.28
const DRY := 0.6
const WET := 0.55

## Set to true to make running render() calls stop early (when the game quits).
static var abort := false


## Seconds until the piece repeats.
static func length_seconds(piece: Dictionary) -> float:
	return float(piece["bar_seconds"]) * (piece["bars"] as Array).size()


## How many string instruments play at the same time in a bar (bass, chord, shimmer and melody).
static func players_in_bar(bar: Dictionary) -> int:
	var count := (bar.get("bass", []) as Array).size() * int(VOICES["bass"]["players"])
	count += (bar.get("pad", []) as Array).size() * int(VOICES["pad"]["players"])
	count += int(VOICES["shimmer"]["players"])
	if not (bar.get("melody", []) as Array).is_empty():
		count += int(VOICES["melody"]["players"])
	return count


## One period of a string tone: a saw wave whose overtones are rounded off, and only as many of
## them as fit below 4 kHz (so nothing sounds sharp).
static func _table(freq: float) -> PackedFloat32Array:
	var table := PackedFloat32Array()
	table.resize(TABLE)
	var harmonics := clampi(int(4000.0 / freq), 1, 24)
	var peak := 0.0
	for i in TABLE:
		var x := TAU * float(i) / TABLE
		var v := 0.0
		for k in range(1, harmonics + 1):
			v += sin(x * k) / k * exp(-0.11 * k)
		table[i] = v
		peak = maxf(peak, absf(v))
	for i in TABLE:
		table[i] /= peak
	return table


## Renders the piece (or only its first max_bars bars) into 16-bit stereo samples at RATE.
static func render(piece: Dictionary, max_bars: int = -1) -> PackedByteArray:
	var bars: Array = piece["bars"]
	if max_bars >= 0 and bars.size() > max_bars:
		bars = bars.slice(0, max_bars)
	var bar_len := float(piece["bar_seconds"])
	var frames := int(round(bars.size() * bar_len * RATE))
	var tail := int(minf(TAIL, bars.size() * bar_len * 0.5) * RATE)
	var total := frames + tail
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(total)
	right.resize(total)
	var tables := {}
	var beat := bar_len / StringPieces.BEATS
	for b in bars.size():
		if abort:
			return PackedByteArray()
		var bar: Dictionary = bars[b]
		var start := b * bar_len
		for note: String in bar.get("bass", []):
			_note(left, right, tables, ChipSynth.note_midi(note), start, bar_len, VOICES["bass"], b)
		var pad: Array = bar.get("pad", [])
		for note: String in pad:
			_note(left, right, tables, ChipSynth.note_midi(note), start, bar_len, VOICES["pad"], b + 3)
		if not pad.is_empty():
			# The top note of the chord again an octave higher, very softly: a shimmer above everything.
			_note(left, right, tables, ChipSynth.note_midi(String(pad[pad.size() - 1])) + 12, start, bar_len, VOICES["shimmer"], b + 7)
		for m: Array in bar.get("melody", []):
			_note(left, right, tables, ChipSynth.note_midi(String(m[0])), start + int(m[1]) * beat, int(m[2]) * beat, VOICES["melody"], b + int(m[1]))
	if abort:
		return PackedByteArray()
	_hall(left, COMBS_LEFT)
	_hall(right, COMBS_RIGHT)
	# What sounds on after the end is folded back into the beginning: the piece repeats seamlessly.
	for i in tail:
		left[i] += left[frames + i]
		right[i] += right[frames + i]
	var peak := 0.001
	for i in frames:
		peak = maxf(peak, maxf(absf(left[i]), absf(right[i])))
	var gain := 0.85 / peak * 32767.0
	var bytes := PackedByteArray()
	bytes.resize(frames * 4)
	for i in frames:
		bytes.encode_s16(i * 4, int(left[i] * gain))
		bytes.encode_s16(i * 4 + 2, int(right[i] * gain))
	return bytes


## One note, played by several instruments: each slightly detuned, at its own place, with its own
## slow swell of the bow.
static func _note(left: PackedFloat32Array, right: PackedFloat32Array, tables: Dictionary, midi: int,
		start_s: float, length_s: float, voice: Dictionary, seed_value: int) -> void:
	if midi < 0:
		return
	var freq := ChipSynth.frequency(midi)
	if not tables.has(midi):
		tables[midi] = _table(freq)
	var table: PackedFloat32Array = tables[midi]
	var total := left.size()
	var attack := float(voice["attack"])
	var release := float(voice["release"])
	var vol := float(voice["vol"])
	var vibrato := float(voice["vibrato"])
	var first := int(start_s * RATE)
	var held := int(length_s * RATE)
	var last := mini(first + held + int(release * RATE), total)
	for player in int(voice["players"]):
		var tune := pow(2.0, float(DETUNE[player]) / 1200.0)
		var pan := float(PAN[player])
		var gain_l := cos(pan * PI * 0.5)
		var gain_r := sin(pan * PI * 0.5)
		var base_inc := freq * tune * TABLE / RATE
		var inc := base_inc
		# Every instrument starts at another point of its tone and of its vibrato.
		var phase := fmod(float(midi * 37 + player * 211 + seed_value * 53), float(TABLE))
		var wobble := float(seed_value * 3 + player * 5) * 0.7
		var i := first
		while i < last:
			var block_end := mini(i + BLOCK, last)
			var t := float(i - first) / RATE
			# Fade in slowly, hold, fade out slowly after the note has ended
			var amp := vol * smoothstep(0.0, 1.0, t / attack)
			if i > first + held:
				amp *= 1.0 - smoothstep(0.0, 1.0, float(i - first - held) / (release * RATE))
			# The bow never moves completely evenly.
			amp *= 1.0 + 0.06 * sin(t * 1.9 + wobble)
			if vibrato > 0.0:
				inc = base_inc * (1.0 + vibrato * smoothstep(0.3, 1.2, t) * sin(TAU * 5.1 * t + wobble))
			var al := amp * gain_l
			var ar := amp * gain_r
			for j in range(i, block_end):
				phase += inc
				if phase >= TABLE:
					phase -= TABLE
				var v := table[int(phase)]
				left[j] += v * al
				right[j] += v * ar
			i = block_end


## A large hall for one ear: four delay lines that feed themselves, with the highs fading faster
## than the lows, then two short delays that blur the echoes into each other.
static func _hall(buf: PackedFloat32Array, combs_ms: Array) -> void:
	var n := buf.size()
	var wet := PackedFloat32Array()
	wet.resize(n)
	for ms: float in combs_ms:
		var size := int(ms * 0.001 * RATE)
		var line := PackedFloat32Array()
		line.resize(size)
		var at := 0
		var dull := 0.0
		for i in n:
			var out := line[at]
			dull = out * (1.0 - DAMPING) + dull * DAMPING
			line[at] = buf[i] + dull * FEEDBACK
			wet[i] += out
			at += 1
			if at == size:
				at = 0
	for ms: float in [5.0, 1.7]:
		var size := int(ms * 0.001 * RATE)
		var line := PackedFloat32Array()
		line.resize(size)
		var at := 0
		for i in n:
			var delayed := line[at]
			var x := wet[i]
			line[at] = x + delayed * 0.5
			wet[i] = delayed - x * 0.5
			at += 1
			if at == size:
				at = 0
	var mix := WET / combs_ms.size()
	for i in n:
		buf[i] = buf[i] * DRY + wet[i] * mix


## Wraps rendered samples into a looping stereo audio stream.
static func stream(bytes: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = true
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = bytes.size() / 4
	return s


## Name of the file in which the rendered piece is kept: it changes whenever the piece or the
## sound generator changes.
static func cache_path(piece: Dictionary, dir: String) -> String:
	var key := "%d|%d|%s" % [VERSION, RATE, JSON.stringify(piece)]
	return dir.path_join("%s-%s.pcm" % [piece.get("id", "piece"), key.md5_text().substr(0, 12)])


## The rendered piece - read from its file if it was rendered before, otherwise rendered now
## (that takes several seconds) and written to the file for the next time.
static func cached(piece: Dictionary, dir: String) -> PackedByteArray:
	var path := cache_path(piece, dir)
	var expected := int(round(length_seconds(piece) * RATE)) * 4
	if FileAccess.file_exists(path):
		var stored := FileAccess.get_file_as_bytes(path)
		if stored.size() == expected:
			return stored
	var bytes := render(piece)
	if bytes.size() == expected:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		# Older versions of the piece are no longer needed.
		for old in DirAccess.get_files_at(dir):
			if old.begins_with("%s-" % piece.get("id", "piece")) and old.ends_with(".pcm"):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(old)))
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(bytes)
			f.close()
	return bytes
