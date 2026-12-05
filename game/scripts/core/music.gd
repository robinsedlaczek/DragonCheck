extends Node
## Background music (autoload "Music"): the piece of the dragon meadow, a piece for every track
## and one for the victory ceremony (all in Scores). The fallback for a piece without a sound file:
## the 8-bit pieces of ChipSongs, and for the meadow the old piece for strings (StringPieces).
##
## A piece that has a sound file in res://audio/music (<id>.ogg, played by recorded instruments,
## see tools/render-music.sh) is played from that file. A piece without a file is computed by the
## game itself: the strings by the StringSynth, the 8-bit pieces by the ChipSynth.
##
## play(id) fades from the running piece to the new one. Rendering takes about a second for an
## 8-bit piece and several seconds for the strings, so it happens in a background thread; a piece
## that is not ready yet starts as soon as it is. The strings are kept in a file after rendering.
## In test runs without sound nothing is rendered or played, but "wanted" still says which piece
## should be playing.

const VOLUME_DB := -9.0
const SILENT_DB := -60.0
## Loudness of the string music and where its rendered sound is kept.
const STRINGS_DB := -5.0
const CACHE_DIR := "user://music"
## Where the finished sound files of pieces lie, and how loud they are played.
const FILE_DIR := "res://audio/music"
const FILE_DB := -3.0

## Switched by the player in the settings ("Musik").
var enabled := true
## The piece that should be playing right now ("" = none).
var wanted: StringName = &""
## The piece that is actually audible.
var playing: StringName = &""

var _silent := false
var _streams: Dictionary = {}
var _from_file: Dictionary = {}
var _claimed: Dictionary = {}
var _mutex := Mutex.new()
var _tasks: Array[int] = []
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _fades: Array[Tween] = [null, null]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = DisplayServer.get_name() == "headless"
	enabled = bool(Save.setting("music", true))
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	if not _silent and enabled:
		# The music of the meadow first, then all other pieces one after another in the background.
		var all: Array[StringName] = [StringPieces.MEADOW]
		all.append_array(ChipSongs.ids())
		var order: Array[StringName] = []
		for id in all:
			if not _load_file(id):
				order.append(id)
		_render_later(order)


func _exit_tree() -> void:
	ChipSynth.abort = true
	StringSynth.abort = true
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	ChipSynth.abort = false
	StringSynth.abort = false


## Is there a piece with this id?
func has_piece(id: StringName) -> bool:
	return id == StringPieces.MEADOW or ChipSongs.has(id)


## The path of the sound file of a piece, or "" if the piece has none (then it is computed).
func file_for(id: StringName) -> String:
	var path := "%s/%s.ogg" % [FILE_DIR, id]
	return path if ResourceLoader.exists(path) else ""


## The sound file of a piece as a stream that repeats, or null if the piece has no file.
func file_stream(id: StringName) -> AudioStream:
	var path := file_for(id)
	if path == "":
		return null
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	return stream


## How loud a piece is played, in dB.
func loudness(id: StringName) -> float:
	if _from_file.has(id) or file_for(id) != "":
		return FILE_DB
	return STRINGS_DB if id == StringPieces.MEADOW else VOLUME_DB


## True if music can be heard at all (not in test runs, not when switched off).
func audible() -> bool:
	return enabled and not _silent and Sfx.enabled


## Fades to the piece with this id. Unknown ids fall back to the spare piece.
func play(id: StringName, fade: float = 1.2) -> void:
	if not has_piece(id):
		id = ChipSongs.SPARE
	wanted = id
	if not audible() or playing == id:
		return
	if _streams.has(id) or _load_file(id):
		_start(id, fade)
	else:
		_render_one(id)


## Fades the music out (e.g. during the countdown before a race).
func stop(fade: float = 0.8) -> void:
	wanted = &""
	playing = &""
	_fade_out(_active, fade)


## Makes sure a piece is rendered soon (e.g. the piece of the track that was just drawn).
func prepare(id: StringName) -> void:
	if audible() and has_piece(id) and not _streams.has(id) and not _load_file(id):
		_render_one(id)


func set_enabled(value: bool) -> void:
	enabled = value
	Save.set_setting("music", value)
	if value:
		var again := wanted
		playing = &""
		if again != &"":
			play(again)
	else:
		playing = &""
		_fade_out(_active, 0.3)


func _start(id: StringName, fade: float) -> void:
	_fade_out(_active, fade)
	_active = 1 - _active
	var p := _players[_active]
	if _fades[_active] != null:
		_fades[_active].kill()
	var loud := loudness(id)
	p.stream = _streams[id]
	p.volume_db = SILENT_DB if fade > 0.0 else loud
	p.play()
	playing = id
	if OS.is_debug_build():
		print("Music: '%s' (%s, %.1f dB)" % [id, "sound file" if _from_file.has(id) else "computed", loud])
	if fade > 0.0:
		var tween := create_tween()
		tween.set_ignore_time_scale(true)
		tween.tween_property(p, "volume_db", loud, fade)
		_fades[_active] = tween


func _fade_out(index: int, fade: float) -> void:
	var p := _players[index]
	if not p.playing:
		return
	if _fades[index] != null:
		_fades[index].kill()
	if fade <= 0.0:
		p.stop()
		return
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(p, "volume_db", SILENT_DB, fade)
	tween.tween_callback(p.stop)
	_fades[index] = tween


# ---------------------------------------------------------------- Sound files

## Takes the sound file of a piece if there is one. Returns false if the piece has to be computed.
func _load_file(id: StringName) -> bool:
	if _from_file.has(id):
		return true
	var stream := file_stream(id)
	if stream == null:
		return false
	_mutex.lock()
	_claimed[id] = true
	_mutex.unlock()
	_streams[id] = stream
	_from_file[id] = true
	return true


# ---------------------------------------------------------------- Rendering in the background

func _render_one(id: StringName) -> void:
	var one: Array[StringName] = [id]
	_render_later(one)


func _render_later(ids: Array[StringName]) -> void:
	var todo: Array[StringName] = []
	_mutex.lock()
	for id in ids:
		if not _claimed.has(id):
			todo.append(id)
	_mutex.unlock()
	if todo.is_empty():
		return
	_tasks.append(WorkerThreadPool.add_task(_render_job.bind(todo), false, "DragonCheck music"))


## Runs in a worker thread.
func _render_job(ids: Array[StringName]) -> void:
	for id in ids:
		_mutex.lock()
		var taken := _claimed.has(id)
		if not taken:
			_claimed[id] = true
		_mutex.unlock()
		if taken or ChipSynth.abort:
			continue
		var bytes: PackedByteArray
		if id == StringPieces.MEADOW:
			bytes = StringSynth.cached(StringPieces.meadow(), CACHE_DIR)
		else:
			bytes = ChipSynth.render(ChipSongs.by_id(id))
		if bytes.is_empty():
			continue
		_rendered.call_deferred(id, bytes)


func _rendered(id: StringName, bytes: PackedByteArray) -> void:
	_streams[id] = StringSynth.stream(bytes) if id == StringPieces.MEADOW else ChipSynth.stream(bytes)
	if wanted == id and playing != id and audible():
		_start(id, 0.6)
