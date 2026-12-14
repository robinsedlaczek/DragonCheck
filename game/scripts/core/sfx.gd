extends Node
## Sound. The sounds are computed at startup; the calls of the animals (pigeons, polar bears,
## penguins) and the howling wind are recordings (res://sounds, see Licenses.sounds()).

const RATE := 22050

var enabled := true
## The sound played last (also counted when the sound is switched off; for tests).
var last_played := ""
var _streams: Dictionary = {}
## Recorded variants of a sound: name -> Array of AudioStream. One of them is played at random.
var _recorded: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _wind: Array[AudioStreamPlayer] = []
## Sounds of a world that run all the time (howling wind, the hum of space): name -> player.
var _ambience: Dictionary = {}
## The ambience asked for last and how loud (also when the sound is switched off; for tests).
var ambience := ""
var ambience_db := -60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_recordings()
	if DisplayServer.get_name() == "headless":
		enabled = false
		return
	_streams["click"] = _make(0.05, func(t: float, k: float) -> float: return sin(TAU * 900.0 * t) * (1.0 - k) * 0.35)
	_streams["beep"] = _make(0.2, func(t: float, k: float) -> float: return sin(TAU * 520.0 * t) * _env(k, 0.05) * 0.5)
	_streams["go"] = _make(0.7, func(t: float, k: float) -> float:
		return (sin(TAU * 1040.0 * t) + 0.6 * sin(TAU * 780.0 * t)) * _env(k, 0.02) * 0.35)
	_streams["treat"] = _make(0.36, func(t: float, k: float) -> float:
		var notes := [660.0, 880.0, 1320.0]
		var f: float = notes[mini(int(k * 3.0), 2)]
		return (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * _env(fmod(k * 3.0, 1.0), 0.1) * 0.4)
	_streams["lap"] = _make(0.45, func(t: float, k: float) -> float:
		var f := 700.0 if k < 0.5 else 1050.0
		return sin(TAU * f * t) * _env(fmod(k * 2.0, 1.0), 0.08) * 0.4)
	_streams["finish"] = _make(1.5, func(t: float, k: float) -> float:
		var notes := [523.0, 659.0, 784.0, 1046.0, 1318.0]
		var idx := mini(int(k * 5.0), 4)
		var f: float = notes[idx]
		var e := _env(fmod(k * 5.0, 1.0), 0.05) if idx < 4 else (1.0 - (k * 5.0 - 4.0)) + 0.2
		return (sin(TAU * f * t) + 0.4 * sin(TAU * f * 1.5 * t)) * e * 0.3)
	# Fanfare for the victory ceremony: a rising triad with a long final note
	_streams["fanfare"] = _make(2.6, func(t: float, k: float) -> float:
		var notes := [392.0, 523.0, 659.0, 784.0, 659.0, 784.0, 1046.0, 1046.0]
		var idx := mini(int(k * 8.0), 7)
		var f: float = notes[idx]
		var e := _env(fmod(k * 8.0, 1.0), 0.06) if idx < 6 else clampf(1.0 - (k * 8.0 - 6.0) * 0.5, 0.0, 1.0)
		return (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.0 * t) + 0.25 * sin(TAU * f * 3.0 * t)) * e * 0.22)
	# Distant firework bang
	_streams["bang"] = _noise(0.7, 0.05, func(k: float) -> float: return pow(1.0 - k, 3.0) * 0.9, 70.0, 40.0)
	# Breath of the dragons: a low roar for fire, a bright hiss for ice
	_streams["fire"] = _noise(0.7, 0.06, func(k: float) -> float: return sin(PI * minf(k * 1.3, 1.0)) * 0.85, 110.0, 70.0)
	_streams["ice"] = _noise(0.7, 0.55, func(k: float) -> float: return sin(PI * minf(k * 1.3, 1.0)) * 0.45, 0.0, 0.0)
	_streams["boost"] = _noise(0.9, 0.12, func(k: float) -> float: return sin(PI * minf(k * 1.4, 1.0)) * 0.8, 240.0, 900.0)
	_streams["wind_hit"] = _noise(0.8, 0.03, func(k: float) -> float: return sin(PI * k) * 0.9, 60.0, 90.0)
	_streams["flap"] = _noise(0.3, 0.05, func(k: float) -> float: return pow(sin(PI * k), 2.0) * 0.5, 0.0, 0.0)
	_streams["coo"] = _coo()
	# A pigeon's dropping lands
	_streams["splat"] = _noise(0.16, 0.12, func(k: float) -> float: return pow(1.0 - k, 2.0) * 0.8, 170.0, 60.0)
	# The thundercloud of the victory ceremony: a rolling thunder and a few seconds of rain.
	_streams["thunder"] = _noise(2.2, 0.035, func(k: float) -> float: return minf(k * 30.0, 1.0) * pow(1.0 - k, 1.6) * (0.75 + 0.25 * sin(k * 37.0)), 52.0, 34.0)
	_streams["rain"] = _noise(4.6, 0.7, func(k: float) -> float: return sin(PI * pow(k, 0.7)) * 0.3, 0.0, 0.0)
	# Gletscherland: growl of a polar bear, call of a penguin, howling wind. Recordings take
	# their place if there are any (see _load_recordings).
	_streams["bear"] = _voice(1.3, func(k: float) -> float: return lerpf(95.0, 70.0, k) * (1.0 + 0.04 * sin(k * 60.0)), func(k: float) -> float: return sin(PI * pow(k, 0.6)) * 0.9, 38.0, 0.5)
	_streams["penguin"] = _voice(0.5, func(k: float) -> float: return lerpf(520.0, 430.0, k) + 60.0 * sin(k * 25.0), func(k: float) -> float: return pow(sin(PI * k), 0.5) * 0.7, 55.0, 0.25)
	_streams["howl"] = _howl(9.0)
	# Saturnringe: sounds of space (there are none - these are made up). A rock rushing past, a
	# rock hitting a dragon, a distant zap, and the hum that runs all the time.
	_streams["rock_pass"] = _voice(0.9, func(k: float) -> float: return lerpf(210.0, 95.0, pow(k, 0.7)), func(k: float) -> float: return pow(sin(PI * k), 1.5) * 0.8, 31.0, 0.35)
	_streams["rock_hit"] = _noise(0.9, 0.08, func(k: float) -> float: return minf(k * 60.0, 1.0) * pow(1.0 - k, 2.2), 120.0, 30.0)
	_streams["zap"] = _make(0.32, func(t: float, k: float) -> float:
		var f := lerpf(1900.0, 260.0, pow(k, 0.45))
		return (sin(TAU * f * t * (1.0 - 0.35 * k)) + 0.4 * sin(TAU * f * 1.5 * t)) * pow(1.0 - k, 1.4) * 0.4)
	_streams["space_hum"] = _hum(4.0)
	# Free flight: a flying object bursts (pop), a rare one rings (chime).
	_streams["pop"] = _make(0.16, func(t: float, k: float) -> float:
		var f := lerpf(620.0, 1500.0, pow(k, 0.5))
		return sin(TAU * f * t) * pow(1.0 - k, 1.5) * 0.45)
	_streams["chime"] = _make(0.6, func(t: float, k: float) -> float:
		var notes := [1046.0, 1318.0, 1568.0, 2093.0]
		var f: float = notes[mini(int(k * 4.0), 3)]
		return (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)) * _env(fmod(k * 4.0, 1.0), 0.08) * (1.0 - 0.5 * k) * 0.35)
	_streams["wind_loop"] = _noise(2.0, 0.08, func(_k: float) -> float: return 0.6, 0.0, 0.0, true)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 2:
		var w := AudioStreamPlayer.new()
		w.stream = _streams["wind_loop"]
		w.volume_db = -60.0
		add_child(w)
		_wind.append(w)


func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	last_played = sound
	if not enabled or not _streams.has(sound):
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	var variants: Array = _recorded.get(sound, [])
	p.stream = _streams[sound] if variants.is_empty() else variants.pick_random()
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


## Airstream of a player; intensity 0..1 controls volume and pitch.
func set_wind(player: int, intensity: float) -> void:
	if not enabled or player >= _wind.size():
		return
	var w := _wind[player]
	if intensity <= 0.001:
		if w.playing:
			w.stop()
		return
	if not w.playing:
		w.play()
	w.volume_db = lerpf(-30.0, -9.0, clampf(intensity, 0.0, 1.0))
	w.pitch_scale = lerpf(0.7, 1.5, clampf(intensity, 0.0, 1.0))


func stop_wind() -> void:
	for w in _wind:
		w.stop()
	stop_ambience()


## The sound of a world that runs all the time, e.g. "howl". Called every frame by the world;
## another name fades over to the other sound.
func set_ambience(sound: String, volume_db: float) -> void:
	ambience = sound
	ambience_db = volume_db
	if not enabled or not _streams.has(sound):
		return
	for other: String in _ambience:
		if other != sound:
			(_ambience[other] as AudioStreamPlayer).stop()
	if not _ambience.has(sound):
		var p := AudioStreamPlayer.new()
		var variants: Array = _recorded.get(sound, [])
		p.stream = _streams[sound] if variants.is_empty() else _looped(variants[0])
		add_child(p)
		_ambience[sound] = p
	var player: AudioStreamPlayer = _ambience[sound]
	player.volume_db = volume_db
	if not player.playing:
		player.play()


func stop_ambience() -> void:
	ambience = ""
	ambience_db = -60.0
	for sound: String in _ambience:
		(_ambience[sound] as AudioStreamPlayer).stop()


## A recording that begins again at its end.
func _looped(stream: AudioStream) -> AudioStream:
	var wav := stream as AudioStreamWAV
	if wav == null:
		return stream
	var copy: AudioStreamWAV = wav.duplicate()
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(copy.get_length() * copy.mix_rate)
	return copy


## The recorded variants of a sound (empty if it is only computed).
func recordings(sound: String) -> Array:
	return _recorded.get(sound, [])


func _load_recordings() -> void:
	var sources := Licenses.sounds()
	for key: String in sources:
		var entry: Dictionary = sources[key]
		var variants: Array = []
		for file: String in entry.get("files", []):
			var stream := load("res://sounds/%s" % file) as AudioStream
			if stream != null:
				variants.append(stream)
		_recorded[String(entry.get("sound", key))] = variants


## The computed call of a pigeon, used only if the recordings are missing: "bu-huu", a short syllable and a longer one that rises and falls, with the
## soft purr of a pigeon's voice. The pitch glides, so the phase runs along.
func _coo() -> AudioStreamWAV:
	var seconds := 0.95
	var n := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var pitch := 340.0
		var loud := 0.0
		if t < 0.2:
			var k := t / 0.2
			pitch = lerpf(330.0, 362.0, k)
			loud = pow(sin(PI * k), 0.8) * 0.75
		elif t >= 0.27:
			var k := (t - 0.27) / (seconds - 0.27)
			pitch = lerpf(350.0, 405.0, k / 0.3) if k < 0.3 else lerpf(405.0, 312.0, (k - 0.3) / 0.7)
			loud = sin(PI * pow(k, 0.6))
			# the purr
			loud *= 1.0 - 0.32 * (0.5 + 0.5 * sin(TAU * 24.0 * t))
		phase += TAU * pitch / RATE
		var v := (sin(phase) + 0.22 * sin(2.0 * phase) + 0.06 * sin(3.0 * phase)) * loud * 0.5
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _wav(bytes, false, n)


## A voice: a buzzing tone whose pitch follows pitch(k), roughened at `rough` Hz, mixed with
## the share `breath` of noise. For growls, calls and things that rush past.
func _voice(seconds: float, pitch: Callable, loud: Callable, rough: float, breath: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		var t := float(i) / RATE
		phase += TAU * float(pitch.call(k)) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.2)
		var tone := sin(phase) + 0.5 * sin(2.0 * phase) + 0.33 * sin(3.0 * phase) + 0.2 * sin(5.0 * phase)
		tone *= 0.6 + 0.4 * sin(TAU * rough * t)
		var v := (tone * 0.4 * (1.0 - breath) + lp * 2.0 * breath) * float(loud.call(k))
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _wav(bytes, false, n)


## Howling wind that begins again without a break: noise through a narrow filter whose pitch
## rises and falls slowly, in two voices.
func _howl(seconds: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var low := [0.0, 0.0]
	var band := [0.0, 0.0]
	for i in n:
		var k := float(i) / n
		var white := rng.randf_range(-1.0, 1.0)
		var v := 0.0
		for voice in 2:
			# Whole numbers of swells per loop, so that the end meets the beginning
			var swell := sin(TAU * k * (2.0 + voice)) * 0.5 + 0.5
			var freq := (380.0 + 300.0 * voice) * (1.0 + 0.55 * swell + 0.15 * sin(TAU * k * 7.0))
			var f := 2.0 * sin(PI * freq / RATE)
			low[voice] += f * band[voice]
			band[voice] += f * (white - low[voice] - 0.06 * band[voice])
			v += band[voice] * (0.25 + 0.75 * swell) * (0.07 if voice == 0 else 0.04)
		samples[i] = v
	var fade := 4000
	for i in fade:
		var a := float(i) / fade
		samples[i] = samples[i] * a + samples[n - fade + i] * (1.0 - a)
	n -= fade
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	return _wav(bytes, true, n)


## The hum of space: two low tones that beat against each other, with a slow shimmer on top.
func _hum(seconds: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		# All frequencies are multiples of 1 / seconds: the loop closes exactly.
		var v := sin(TAU * 55.0 * t) * 0.3 + sin(TAU * 55.5 * t) * 0.3 + sin(TAU * 110.25 * t) * 0.12
		v += sin(TAU * 440.0 * t) * 0.03 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _wav(bytes, true, n)


func _env(k: float, attack: float) -> float:
	if k < attack:
		return k / attack
	return 1.0 - (k - attack) / (1.0 - attack)


func _make(seconds: float, fn: Callable) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v: float = fn.call(float(i) / RATE, float(i) / n)
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _wav(bytes, false, n)


## Filtered noise. smoothing: smaller = duller. Optionally with a sine sweep.
func _noise(seconds: float, smoothing: float, env: Callable, f0: float, f1: float, loop: bool = false) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var k := float(i) / n
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), smoothing)
		var v := lp * 3.0
		if f0 > 0.0:
			phase += TAU * lerpf(f0, f1, k) / RATE
			v = v * 0.7 + sin(phase) * 0.25
		samples[i] = v * float(env.call(k))
	if loop:
		# Crossfade the end into the beginning so the loop does not click.
		var fade := 3000
		for i in fade:
			var a := float(i) / fade
			samples[i] = samples[i] * a + samples[n - fade + i] * (1.0 - a)
		n -= fade
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	return _wav(bytes, loop, n)


func _wav(bytes: PackedByteArray, loop: bool, n: int) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n
	return s
