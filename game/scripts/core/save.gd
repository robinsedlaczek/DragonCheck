extends Node
## Spielstand: Bestzeiten, Einstellungen und (fuer spaeter) der Zustand der Drachen.

const DEFAULT_PATH := "user://dragoncheck.json"
const TEST_PATH := "user://dragoncheck_test.json"

## Datei des Spielstands. Im Testlauf (--test) eine eigene Datei, damit der echte
## Spielstand unberuehrt bleibt; --save-file=<name> waehlt eine andere Datei in user://.
var path := DEFAULT_PATH

var data: Dictionary = {
	"best": {},
	"settings": {"invert_y": false},
	"dragons": {},
}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--test" or arg.begins_with("--test="):
			path = TEST_PATH
			# Jeder Testlauf beginnt mit einem leeren Spielstand.
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		elif arg.begins_with("--save-file="):
			path = "user://" + arg.trim_prefix("--save-file=").get_file()
	load_file()


## Liest den Spielstand aus der Datei (fehlt sie, bleiben die Vorgaben).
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
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))


func setting(key: String, fallback: Variant) -> Variant:
	return data["settings"].get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	flush()


## Beste Rennzeit einer Strecke in Sekunden, 0 wenn es noch keine gibt.
func best_time(track: StringName) -> float:
	return float(data["best"].get(String(track), 0.0))


## Meldet eine Rennzeit. Gibt true zurueck, wenn sie eine neue Bestzeit ist.
func submit_time(track: StringName, seconds: float) -> bool:
	var old := best_time(track)
	if old > 0.0 and seconds >= old:
		return false
	data["best"][String(track)] = seconds
	flush()
	return true


## Gespeicherter Zustand eines Drachen (Hunger, Durst, ...). Vorbereitet fuer Version 2.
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
