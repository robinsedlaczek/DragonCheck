class_name Tracks
extends RefCounted
## Liste aller Rennstrecken.

static var _all: Array[TrackDefinition] = []


static func all() -> Array[TrackDefinition]:
	if _all.is_empty():
		_all = [_medieval(), _scifi()]
	return _all


## Zufaellige Strecke fuer ein Rennen.
static func random_id() -> StringName:
	var list := all()
	return list[randi() % list.size()].id


static func by_id(id: StringName) -> TrackDefinition:
	for t in all():
		if t.id == id:
			return t
	return all()[0]


static func index_of(id: StringName) -> int:
	var list := all()
	for i in list.size():
		if list[i].id == id:
			return i
	return 0


static func _medieval() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"medieval"
	t.display_name = "Burg Drachenfels"
	t.theme = "Mittelalter"
	t.color = Color(1.0, 0.72, 0.3)
	t.description = "Mittelalter: Rund um die Burg, über das Dorf und zwischen den schwebenden Felsen hindurch."
	t.world_script = load("res://scripts/worlds/medieval_world.gd")
	t.laps = 3
	# Rundkurs um den Burgberg (Mitte), gegen den Uhrzeigersinn.
	t.ring([
		[0, 235, 95], [28, 262, 112], [58, 222, 138], [88, 178, 124],
		[118, 214, 92], [150, 262, 74], [182, 232, 86], [212, 186, 116],
		[242, 206, 142], [272, 252, 128], [302, 236, 100], [332, 204, 84],
	], 1.1)
	t.treats = [
		[0.06, 0, 0],
		[0.21, 9, 3],
		[0.36, -8, -4],
		[0.52, 6, 5],
		[0.68, -9, 2],
		[0.83, 0, -6],
	]
	t.winds = [
		[0.13, -9, 0, 11, 70],
		[0.28, 8, -3, 11, 70],
		[0.43, 9, 3, 11, 75],
		[0.60, -8, 2, 11, 70],
		[0.75, 9, 0, 12, 80],
		[0.89, -9, -2, 11, 70],
	]
	return t


static func _scifi() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"scifi"
	t.display_name = "Neonstadt Orbit 7"
	t.theme = "Science-Fiction"
	t.color = Color(0.3, 0.9, 1.0)
	t.description = "Science-Fiction: Durch die Häuserschluchten einer Stadt der Zukunft, vorbei am Zentralturm."
	t.world_script = load("res://scripts/worlds/scifi_world.gd")
	t.laps = 3
	t.ring([
		[0, 250, 150], [26, 215, 185], [52, 170, 160], [80, 215, 110],
		[108, 268, 95], [138, 240, 130], [166, 190, 175], [196, 228, 205],
		[226, 270, 170], [256, 232, 120], [286, 182, 100], [318, 226, 120],
	], 1.1)
	t.treats = [
		[0.05, 0, 0],
		[0.18, -9, 4],
		[0.31, 8, -3],
		[0.46, -7, 0],
		[0.60, 0, 6],
		[0.74, 9, -2],
	]
	t.winds = [
		[0.12, 9, 0, 11, 70],
		[0.24, -8, 3, 11, 70],
		[0.39, 8, 2, 12, 80],
		[0.53, -9, -2, 11, 70],
		[0.68, -8, 0, 11, 75],
		[0.80, 9, 3, 11, 70],
		[0.94, -8, -3, 11, 70],
	]
	return t
