extends Node
## Save file: best times, the board of the best results, settings and (for later) the state of
## the dragons.

const DEFAULT_PATH := "user://dragoncheck.json"
const TEST_PATH := "user://dragoncheck_test.json"

## File of the save. In a test run (--test) a separate file, so that the real
## save file stays untouched; --save-file=<name> selects another file in user://.
var path := DEFAULT_PATH
## If true, nothing is written to the file (trial runs with test helpers).
var read_only := false

## The board keeps this many results per track and kind.
const BOARD_SIZE := 5
## The two lists of the board: race times (the lower the better) and points of the free flight
## (the higher the better).
const RACE := "race"
const HUNT := "hunt"

var data: Dictionary = {
	"best": {},
	"board": {},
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
	_adopt_best_times()


## Best times from before the board existed become its first entries (without dragon and day).
func _adopt_best_times() -> void:
	if not data.get("board") is Dictionary:
		data["board"] = {}
	for track: String in data["best"]:
		var seconds := float(data["best"][track])
		if seconds > 0.0 and board(StringName(track), RACE).is_empty():
			_lists(track)[RACE] = [{"value": seconds, "dragon": "", "date": ""}]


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


## Submits a race time; it goes onto the board if it is among the best. Returns true if it is
## a new best time.
func submit_time(track: StringName, seconds: float, dragon: StringName = &"") -> bool:
	if seconds <= 0.0:
		return false
	var rank := _enter(track, RACE, seconds, dragon)
	var old := best_time(track)
	if old > 0.0 and seconds >= old:
		if rank >= 0:
			flush()
		return false
	data["best"][String(track)] = seconds
	flush()
	return true


## Submits the points of a free flight. Returns true if it is a new record of the track.
func submit_points(track: StringName, points: int, dragon: StringName = &"") -> bool:
	if points <= 0:
		return false
	var record := points > best_points(track)
	if _enter(track, HUNT, float(points), dragon) >= 0:
		flush()
	return record


## Most points ever won in a free flight on this track, 0 if there are none yet.
func best_points(track: StringName) -> int:
	var list := board(track, HUNT)
	return 0 if list.is_empty() else int(list[0]["value"])


## The best results of a track, best first: kind RACE (seconds) or HUNT (points). Each entry:
## {"value", "dragon" (id or ""), "date" ("YYYY-MM-DD" or "")}.
func board(track: StringName, kind: String) -> Array:
	var lists: Dictionary = data["board"].get(String(track), {})
	var list: Variant = lists.get(kind, [])
	return list if list is Array else []


func _lists(track: String) -> Dictionary:
	if not data["board"].get(track) is Dictionary:
		data["board"][track] = {}
	return data["board"][track]


## Puts a result into its list. Returns its rank (0 = best) or -1 if it is not among the best.
func _enter(track: StringName, kind: String, value: float, dragon: StringName) -> int:
	var list := board(track, kind).duplicate()
	var rank := list.size()
	for i in list.size():
		var other := float(list[i]["value"])
		if (kind == RACE and value < other) or (kind == HUNT and value > other):
			rank = i
			break
	if rank >= BOARD_SIZE:
		return -1
	list.insert(rank, {"value": value, "dragon": String(dragon), "date": Time.get_date_string_from_system()})
	if list.size() > BOARD_SIZE:
		list.resize(BOARD_SIZE)
	_lists(String(track))[kind] = list
	return rank


## Saved state of a dragon (hunger, thirst, ...). Prepared for version 2.
func dragon_state(id: StringName) -> Dictionary:
	var key := String(id)
	if not data["dragons"].has(key):
		data["dragons"][key] = {"hunger": 0.0, "thirst": 0.0, "tiredness": 0.0, "affection": 0.0}
	return data["dragons"][key]


## A day of the board ("2026-12-14") the way it is written in the game ("14.12.2026").
static func format_date(day: String) -> String:
	var parts := day.split("-")
	if parts.size() != 3:
		return ""
	return "%s.%s.%s" % [parts[2], parts[1], parts[0]]


static func format_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "--:--.--"
	var m := int(seconds) / 60
	var s := seconds - m * 60.0
	return "%d:%05.2f" % [m, s]
