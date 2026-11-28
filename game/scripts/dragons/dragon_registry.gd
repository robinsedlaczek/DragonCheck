class_name DragonRegistry
extends RefCounted
## Liest alle Drachen-Definitionen aus res://data/dragons/.

const DIR := "res://data/dragons"

static var _defs: Array[DragonDefinition] = []


static func all() -> Array[DragonDefinition]:
	if _defs.is_empty():
		_load()
	return _defs


static func by_id(id: StringName) -> DragonDefinition:
	for d in all():
		if d.id == id:
			return d
	return all()[0]


static func index_of(id: StringName) -> int:
	var list := all()
	for i in list.size():
		if list[i].id == id:
			return i
	return 0


static func _load() -> void:
	for file in DirAccess.get_files_at(DIR):
		# Im exportierten Spiel heissen die Dateien "*.tres.remap".
		var name := file.trim_suffix(".remap")
		if not name.ends_with(".tres"):
			continue
		var res := load(DIR + "/" + name)
		if res is DragonDefinition and not _defs.has(res):
			_defs.append(res)
	_defs.sort_custom(func(a: DragonDefinition, b: DragonDefinition) -> bool: return a.sort_order < b.sort_order)
