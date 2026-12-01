extends Node
## Save file: best times, settings and (for later) the state of the dragons.

const DEFAULT_PATH := "user://dragoncheck.json"
const TEST_PATH := "user://dragoncheck_test.json"

## File of the save. In a test run (--test) a separate file, so that the real
## save file stays untouched; --save-file=<name> selects another file in user://.
var path := DEFAULT_PATH
## If true, nothing is written to the file (trial runs with test helpers).
var read_only := false

var data: Dictionary = {
	"best": {},
	"settings": {"invert_y": false},
	"dragons": {},
}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--test" or arg.begins_with("--test="):
			path = TEST_PATH
			# Every test run starts with an empty save file.
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		elif arg.begins_with("--save-file="):
			path = "user://" + arg.trim_prefix("--save-file=").get_file()
		elif arg.begins_with("--shot=") or arg == "--bench" or arg.begins_with("--bench="):
			# Screenshot and benchmark runs read the save file of the players but never change it.
			read_only = true
	load_file()


## Reads the save data from the file (if it is missing, the defaults remain).
func load_file() -> void:
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for key in parsed:
			data[key] = parsed[key]


func flush() -> void:
	if read_only:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))


func setting(key: String, fallback: Variant) -> Variant:
	return data["settings"].get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	flush()


## Best race time of a track in seconds, 0 if there is none yet.
func best_time(track: StringName) -> float:
	return float(data["best"].get(String(track), 0.0))


## Submits a race time. Returns true if it is a new best time.
func submit_time(track: StringName, seconds: float) -> bool:
	var old := best_time(track)
	if old > 0.0 and seconds >= old:
		return false
	data["best"][String(track)] = seconds
	flush()
	return true


## Saved state of a dragon (hunger, thirst, ...). Prepared for version 2.
func dragon_state(id: StringName) -> Dictionary:
	var key := String(id)
	if not data["dragons"].has(key):
		data["dragons"][key] = {"hunger": 0.0, "thirst": 0.0, "tiredness": 0.0, "affection": 0.0}
	return data["dragons"][key]


static func format_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "--:--.--"
	var m := int(seconds) / 60
	var s := seconds - m * 60.0
	return "%d:%05.2f" % [m, s]
