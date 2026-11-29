extends TestSuite
## Drachenwiese: Aufbau, Wegfindung und das selbststaendige Leben der Drachen im Zeitraffer.

var world: MeadowWorld


func after_each() -> void:
	if world != null:
		remove_child(world)
		world.free()
		world = null
	Game.opts.erase("meadow-seed")
	Game.opts.erase("meadow-plan")
	Game.opts.erase("monster")


func _build(seed_value: int) -> void:
	Game.opts["meadow-seed"] = str(seed_value)
	seed(seed_value)
	world = MeadowWorld.new()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(world)
	world.build()


## Rechnet die Wiese um dt weiter.
func _step(dt: float = 0.1) -> void:
	for d in world.dragons:
		d._process(dt)
	world.ball._process(dt)
	world.birds._process(dt)
	for f in world.fish:
		f._process(dt)
	for extra in world.get_children():
		if extra.has_method("step_for_test"):
			extra.step_for_test(dt)


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_world_layout() -> void:
	_build(1)
	ok(world.dragons.size() >= 2, "beide Drachen sind auf der Wiese")
	for kind: int in [Station.Kind.FEED, Station.Kind.DRINK, Station.Kind.REST, Station.Kind.STABLE, Station.Kind.ROOF]:
		ok(world.station_of(kind) != null, "Station %d vorhanden" % kind)
	ok(world.ball != null and world.birds != null, "Ball und Vogelschwarm vorhanden")
	ok(world.fish.size() >= 6, "Fische im Teich")
	ok(world.height_at(MeadowWorld.POND.x, MeadowWorld.POND.z) < -1.5, "der Teich ist eine Mulde")
	near(world.ground_at(MeadowWorld.STABLE.x, MeadowWorld.STABLE.z), 0.3, 0.001, "im Stall steht man auf dem Heuboden")
	near(world.roof_point(0.0).y, MeadowWorld.ROOF_Y, 0.001, "der Dachfirst liegt in Firsthoehe")
	ok(world.stable_door().z > MeadowWorld.STABLE.z + MeadowWorld.STABLE_SIZE.z * 0.5, "das Tor liegt vor dem Stall")
	var drink := world.station_of(Station.Kind.DRINK)
	ok(_flat_dist(drink.stand_point, MeadowWorld.POND) > world.pond_radius(), "die Traenke liegt am Ufer, nicht im Wasser")
	ok(_flat_dist(drink.stand_point, MeadowWorld.POND) < world.pond_radius() + 5.0, "die Traenke liegt direkt am Wasser")
	for f in world.fish:
		ok(_flat_dist(f.position, MeadowWorld.POND) < world.pond_radius() - 1.0, "jeder Fisch schwimmt im Teich")


func test_route_avoids_obstacles() -> void:
	_build(1)
	var r := world.pond_radius()
	var from := MeadowWorld.POND + Vector3(-r - 14.0, 0, 0)
	var to := MeadowWorld.POND + Vector3(r + 14.0, 0, 1.0)
	var route := world.route(from, to)
	ok(route.size() >= 2, "quer ueber den Teich gibt es einen Umweg")
	near(route[route.size() - 1].distance_to(to), 0.0, 0.001, "der Weg endet am Ziel")
	for i in route.size() - 1:
		ok(_flat_dist(route[i], MeadowWorld.POND) > r, "Ausweichpunkt liegt neben dem Teich")
	# Entlang des ganzen Weges bleibt man aus dem Wasser.
	var prev := from
	var wet := 0
	for p in route:
		for k in 21:
			if _flat_dist(prev.lerp(p, k / 20.0), MeadowWorld.POND) < r - 0.5:
				wet += 1
		prev = p
	eq(wet, 0, "der Weg fuehrt nicht durch den Teich")
	var drink := world.station_of(Station.Kind.DRINK).stand_point
	eq(world.route(drink + (drink - MeadowWorld.POND).normalized() * 10.0, drink).size(), 1, "zur Traenke geht es geradeaus")
	eq(world.route(Vector3(5, 0, 20), Vector3(5, 0, 20)).size(), 1, "kein Weg noetig, wenn man schon da ist")


func test_random_spots_are_free() -> void:
	_build(1)
	var chance := RandomNumberGenerator.new()
	chance.seed = 99
	var blocked := 0
	for i in 200:
		var p := world.random_spot(chance)
		var free := true
		for b in world.blocks():
			if _flat_dist(p, Vector3(b.x, 0, b.z)) < b.y:
				free = false
		if not free:
			blocked += 1
	eq(blocked, 0, "zufaellige Plaetze liegen in keinem Hindernis")


func test_dragons_live_on_their_own() -> void:
	_build(7)
	var seen := {}
	var slept := false
	var flew := false
	var on_roof := false
	var in_water := false
	var problems: Array[String] = []
	var r := world.pond_radius()
	for i in 9000:  # 15 Spielminuten
		_step()
		for d in world.dragons:
			seen[d.activity] = true
			var p := d.position
			if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
				problems.append("ungueltige Position")
				break
			if Vector2(p.x, p.z).length() > 140.0:
				problems.append("%s verlaesst die Wiese (%s)" % [d.visual.def.display_name, str(p)])
			if p.y > 70.0 or p.y < world.height_at(p.x, p.z) - 0.6:
				problems.append("%s in falscher Hoehe (%s bei %s)" % [d.visual.def.display_name, str(p), d.activity])
			var at_pond := _flat_dist(p, MeadowWorld.POND) < r - 1.5
			if at_pond and not d.is_flying():
				if d.activity in ["swim", "drink", "monster"]:
					in_water = in_water or d.activity == "swim"
				else:
					problems.append("%s laeuft durch den Teich (%s)" % [d.visual.def.display_name, d.activity])
			if d.visual.sleep > 0.5:
				slept = true
			if d.is_flying():
				flew = true
			if d.activity == "roof" and not d.is_flying() and p.y > MeadowWorld.ROOF_Y - 1.0:
				on_roof = true
			if d.station != null and d.station.occupant != d:
				problems.append("Station doppelt belegt")
		var bp := world.ball.position
		if _flat_dist(bp, MeadowBall.CENTRE) > MeadowBall.FIELD + 1.5 or not is_finite(bp.y):
			problems.append("der Ball verlaesst das Feld")
		if problems.size() > 5:
			break
	eq(problems.size(), 0, "keine Auffaelligkeiten in 15 Minuten" + ("" if problems.is_empty() else ": " + problems[0]))
	for plan: String in ["eat", "drink", "sleep", "stable", "roof", "ball", "swim", "birds", "fly", "wander"]:
		ok(seen.has(plan), "Beschaeftigung '%s' kommt vor" % plan)
	ok(slept, "ein Drache hat geschlafen")
	ok(flew, "ein Drache ist geflogen")
	ok(on_roof, "ein Drache ist auf dem Stalldach gelandet")
	ok(in_water, "ein Drache ist geschwommen")
	var fish := 0
	var kicks := 0
	for d in world.dragons:
		fish += d.fish_caught
		kicks += d.ball_kicks
	ok(fish >= 1, "die Drachen fangen Fische (%d)" % fish)
	ok(kicks >= 2, "die Drachen spielen mit dem Ball (%d Stupser)" % kicks)


func _sequence(seed_value: int) -> String:
	_build(seed_value)
	var log := ""
	var last := ["", ""]
	for i in 2400:
		_step()
		for k in 2:
			if world.dragons[k].activity != last[k]:
				last[k] = world.dragons[k].activity
				log += "%d:%s " % [k, last[k]]
	remove_child(world)
	world.free()
	world = null
	return log


func test_every_visit_is_different() -> void:
	# Anforderung A-20: kein fester Rhythmus.
	var a := _sequence(1)
	var b := _sequence(2)
	var a_again := _sequence(1)
	ok(a != b, "zwei Besuche laufen verschieden ab")
	eq(a, a_again, "mit gleichem Startwert ist der Ablauf wiederholbar (fuer Tests)")


func test_forced_plan() -> void:
	Game.opts["meadow-plan"] = "roof"
	_build(3)
	var reached := false
	for i in 900:
		_step()
		var d := world.dragons[0]
		if d.activity == "roof" and not d.is_flying() and d.position.y > MeadowWorld.ROOF_Y - 1.0:
			reached = true
			break
	ok(reached, "--meadow-plan=roof: der erste Drache landet auf dem Dach")


func test_playing_ball_together() -> void:
	Game.opts["meadow-plan"] = "ball"
	_build(5)
	var together := false
	var kicked := [0, 0]
	for i in 3000:
		_step()
		if world.ball.players.size() == 2:
			together = true
		for k in 2:
			kicked[k] = world.dragons[k].ball_kicks
		if kicked[0] >= 2 and kicked[1] >= 2:
			break
	ok(together, "beide Drachen spielen gemeinsam")
	ok(kicked[0] >= 2 and kicked[1] >= 2, "sie stupsen den Ball abwechselnd (%d und %d)" % [kicked[0], kicked[1]])


func test_ball_physics() -> void:
	_build(1)
	var ball := world.ball
	ball.position = Vector3(6, 6, 16)
	ball.velocity = Vector3.ZERO
	for i in 200:
		ball._process(0.05)
	near(ball.position.y, world.height_at(ball.position.x, ball.position.z) + MeadowBall.RADIUS, 0.2, "der Ball faellt und bleibt auf dem Boden liegen")
	ok(ball.is_resting(), "der Ball kommt zur Ruhe")
	ball.kick(Vector3(1, 0, 0), 16.0)
	ok(not ball.is_resting(), "nach dem Stups rollt er")
	for i in 400:
		ball._process(0.05)
	ok(ball.is_resting(), "und bleibt wieder liegen")
	ok(ball.position.x > 10.0, "er ist in Stupsrichtung gerollt")
	# In den Teich rollt er nicht hinein.
	ball.position = MeadowWorld.POND + Vector3(world.pond_radius() + 6.0, 1.3, 0)
	ball.velocity = Vector3(-14.0, 0, 0)
	var min_d := 1e9
	for i in 200:
		ball._process(0.05)
		min_d = minf(min_d, _flat_dist(ball.position, MeadowWorld.POND))
	ok(min_d > world.pond_radius() - 0.5, "der Ball prallt am Teich ab")


func test_fish() -> void:
	_build(1)
	var f := world.fish[0]
	ok(f.is_catchable(), "ein Fisch laesst sich fangen")
	f.catch_fish()
	ok(not f.is_catchable() and not f.visible, "ein geschnappter Fisch taucht ab")
	for i in 200:
		f._process(0.1)
	ok(f.is_catchable() and f.visible, "nach einer Weile ist er wieder da")
	eq(world.nearest_fish(f.position), f, "nearest_fish findet den naechsten Fisch")
	var jumped := false
	for i in 600:
		f._process(0.05)
		if f.position.y > MeadowFish.WATER_Y + 0.5:
			jumped = true
	ok(jumped, "Fische springen ab und zu aus dem Wasser")


func test_birds_fly_past() -> void:
	_build(1)
	var start := world.birds.position
	var far := 0.0
	var lowest := 1e9
	for i in 600:
		world.birds._process(0.1)
		far = maxf(far, world.birds.position.distance_to(start))
		lowest = minf(lowest, world.birds.position.y)
	ok(lowest > 15.0, "die Voegel fliegen hoch ueber der Wiese")
	ok(far > 100.0, "der Schwarm zieht in weitem Bogen")
	var slot0 := world.birds.follow_point(0)
	var slot1 := world.birds.follow_point(1)
	ok(slot0.distance_to(slot1) > 8.0, "zwei Drachen haben getrennte Plaetze hinter dem Schwarm")
	ok((world.birds.position - slot0).dot(world.birds.heading) > 5.0, "der Platz liegt hinter dem Schwarm")
