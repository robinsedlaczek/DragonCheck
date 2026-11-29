extends TestSuite
## Jede Strecke: Welt bauen, Kurs pruefen (frei von Boden und Hindernissen) und ein komplettes
## Rennen der Computerpiloten fliegen. Gilt automatisch fuer jede neue Strecke in tracks.gd.

var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Game.difficulty = 0


func _check_course(id: StringName) -> void:
	var n := "'%s'" % id
	var world := scene.world
	var path := scene.path
	ok(world.get_child_count() >= 3, n + ": die Welt hat Kulissen")
	eq(scene.gate_offsets.size(), int(round(path.length / scene.def.gate_spacing)), n + ": Ringe im richtigen Abstand")
	eq(scene.treats.size(), scene.def.treats.size(), n + ": alle Leckerlis aufgestellt")
	eq(scene.winds.size(), scene.def.winds.size(), n + ": alle Gegenwinde aufgestellt")
	# Die Mittellinie ist frei: genug Luft ueber dem Boden, unter der Decke, kein Hindernis.
	var lowest := 1e9
	var blocked := 0
	var highest := -1e9
	var s := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		lowest = minf(lowest, p.y - (world.height_at(p.x, p.z) + world.floor_margin))
		if not world.push_out(p, 5.0).is_equal_approx(p):
			blocked += 1
		for side: float in [-1.0, 1.0]:
			var q := path.point(s, Vector2(side * (scene.def.gate_radius - 6.0), 0.0))
			if not world.push_out(q, 4.5).is_equal_approx(q):
				blocked += 1
		highest = maxf(highest, p.y)
		s += 6.0
	ok(lowest >= 4.0, n + ": Strecke liegt hoch genug ueber dem Boden (knappste Stelle %.1f m)" % lowest)
	eq(blocked, 0, n + ": kein Hindernis im Flugschlauch")
	ok(highest < world.ceiling - 5.0, n + ": Strecke bleibt unter der groessten Flughoehe")
	# Kein Ring steckt im Boden.
	var buried := 0
	for g in scene.gate_offsets:
		var p := path.pos_at(g)
		if p.y - world.height_at(p.x, p.z) < scene.def.gate_radius + 1.0:
			buried += 1
	eq(buried, 0, n + ": kein Ring steckt im Boden")
	# Bauteile der Strecke
	var gate := world.make_gate(scene.def.gate_radius, true)
	ok(gate.get_child_count() >= 1, n + ": das Starttor hat ein Modell")
	gate.free()
	var treat := world.make_treat()
	ok(treat.get_child_count() >= 1, n + ": das Leckerli hat ein Modell")
	treat.free()


func _check_race(id: StringName, seconds: float) -> void:
	var n := "'%s'" % id
	between(seconds, 55.0, 140.0, n + ": Renndauer etwa 1,5 Minuten")
	var eaten := 0
	for r in scene.racers:
		ok(r.is_finished(), n + ": %s kommt ins Ziel" % r.display_name())
		eq(r.lap, scene.def.laps, n + ": %s fliegt alle Runden" % r.display_name())
		finite(r.position, n + ": Position von " + r.display_name())
		eaten += r.treats_eaten
	ok(eaten >= 2, n + ": die Computerpiloten fressen Leckerlis (%d)" % eaten)


func test_every_track_builds_and_can_be_raced() -> void:
	for t in Tracks.all():
		scene = make_race(t.id, 0)
		_check_course(t.id)
		var farthest := 0.0
		start_race(scene)
		var time := 0.0
		while time < 240.0 and not (scene.racers[0].is_finished() and scene.racers[1].is_finished()):
			step_race(scene)
			time += STEP
			for r in scene.racers:
				if not r.is_finished():
					farthest = maxf(farthest, r.position.distance_to(scene.path.pos_at(r.offset)))
		_check_race(t.id, time)
		ok(farthest < Racer.CORRIDOR, "'%s': die Computerpiloten bleiben auf der Strecke (groesster Abstand %.1f m)" % [t.id, farthest])
		print("      Strecke %-10s %4d m x %d, Rennen %5.1f s" % [t.id, int(scene.path.length), scene.def.laps, time])
		free_scene(scene)
		scene = null


func test_every_track_with_ring_rules() -> void:
	# "Normal" und "Schwer": die Computerpiloten kommen ohne Strafen durch alle Ringe.
	for level: int in [1, 2]:
		var name: String = Game.DIFFICULTY_NAMES[level]
		for t in Tracks.all():
			scene = make_race(t.id, level)
			var time := run_race(scene)
			for r in scene.racers:
				ok(r.is_finished(), "'%s' %s: %s kommt ins Ziel" % [t.id, name, r.display_name()])
				eq(r.penalties, 0, "'%s' %s: %s verpasst keinen Ring" % [t.id, name, r.display_name()])
				ok(r.bounces <= 3, "'%s' %s: %s prallt hoechstens selten ab (%d)" % [t.id, name, r.display_name(), r.bounces])
			between(time, 55.0, 150.0, "'%s' %s: Renndauer" % [t.id, name])
			free_scene(scene)
			scene = null
