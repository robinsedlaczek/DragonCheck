extends TestSuite
## Free flight (hunt for points within a fixed time) and the training for two players.


## Pilot with fixed inputs.
class StubPilot extends Pilot:
	var breath_v := false

	func breath() -> bool:
		return breath_v


var scene: RaceScene
var _slots: Array[Dictionary] = []


func before_each() -> void:
	_slots = Players.slots.duplicate(true)


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Players.slots = _slots
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Game.hud_details = false
	Players.assign(1)


## Builds a free flight and lets it begin.
func _fly(track: StringName, players: int = 1, autopilot: bool = false, difficulty: int = 0) -> Hunt:
	scene = make_training(track, players, true, autopilot, difficulty)
	start_race(scene)
	return scene.hunt


## Makes this the only flying object that is there.
func _only(thing: Targets.Thing) -> void:
	for other in scene.hunt.targets.things:
		if other != thing:
			scene.hunt.targets.burst(other)
	if not thing.there():
		scene.hunt.targets._place(thing)


## Puts the dragon behind the object, looking at it, `gap` meters away.
func _aim(racer: Racer, thing: Targets.Thing, gap: float = 24.0) -> void:
	racer.yaw = 0.0
	racer.pitch = 0.0
	racer.position = thing.position() + Vector3(0, 0, gap)
	racer._apply_transform()


func _first(kind: int) -> Targets.Thing:
	for thing in scene.hunt.targets.things:
		if thing.kind == kind:
			return thing
	return null


## Lets all rings rest, so that a flight through one does not change the points of a test.
func _rest_rings() -> void:
	for rest in scene.hunt._rest:
		rest.fill(999.0)


func _until_results(max_seconds: float = 30.0) -> void:
	var t := 0.0
	while scene.state != RaceScene.State.RESULTS and t < max_seconds:
		step_race(scene)
		t += STEP


# ---------------------------------------------------------------- Modes

func test_what_the_training_can_be() -> void:
	Game.mode = Game.Mode.TRAINING
	Game.training_players = 1
	Game.free_flight = false
	eq(Game.player_count(), 1, "training alone: one player")
	ok(not Game.is_free_flight(), "a training race is not a free flight")
	Game.training_players = 2
	eq(Game.player_count(), 2, "training for two: two players")
	Game.free_flight = true
	ok(Game.is_free_flight(), "free flight chosen in the training")
	Game.mode = Game.Mode.SINGLE
	ok(not Game.is_free_flight(), "the race against the computer is never a free flight")
	eq(Game.player_count(), 1, "single player stays one player")
	Game.mode = Game.Mode.TWO_PLAYER
	ok(not Game.is_free_flight(), "the race for two is never a free flight")


func test_training_race_for_two_players() -> void:
	scene = make_training(&"clouds", 2, false, false)
	eq(scene.racers.size(), 2, "two dragons")
	for i in 2:
		eq(scene.racers[i].player, i, "dragon %d is flown by player %d" % [i + 1, i + 1])
		ok(scene.racers[i].pilot is HumanPilot, "no computer pilot in the training for two")
		ok(not scene.racers[i].free, "a race: the dragons stay on the track")
	eq(scene.huds.size(), 2, "split screen: one display per player")
	eq(scene.cameras.size(), 2, "and one camera per player")
	ok(scene.hunt == null, "a race has no hunt for points")
	eq(scene.huds[0].hunt_card, null, "and no card with points")


func test_training_alone_still_has_one_dragon() -> void:
	scene = make_training(&"clouds", 1, false, false)
	eq(scene.racers.size(), 1, "one dragon")
	ok(scene.hunt == null, "no hunt")


# ---------------------------------------------------------------- The flight

func test_free_flight_sets_the_dragons_free() -> void:
	var hunt := _fly(&"clouds", 1, false, 2)
	ok(hunt != null, "a free flight has a hunt for points")
	var r := scene.racers[0]
	eq(scene.racers.size(), 1, "alone: one dragon")
	ok(r.free, "the dragon is free")
	ok(not r.hard, "the rules of the rings do not apply, whatever the difficulty")
	near(r.corridor, Hunt.TERRITORY, 0.01, "it may fly far from the track")
	eq(scene.highlights.size(), 0, "no ring is marked as the next one")
	near(Hunt.SECONDS, 120.0, 0.01, "a free flight lasts two minutes")
	ok(hunt.running, "the clock runs after the start signal")
	eq(hunt.score_of(r).points, 0, "it starts without points")


func test_the_clock_before_and_after_the_start() -> void:
	scene = make_training(&"clouds", 1, true, false)
	var hunt := scene.hunt
	ok(not hunt.running, "the clock stands during the countdown")
	eq(hunt.clock(), "2:00", "two minutes on the clock")
	step_race(scene)
	near(hunt.time_left, Hunt.SECONDS, 0.001, "no time is lost before the start")
	eq(hunt.shot(scene.racers[0], 10, "x"), 0, "nothing counts before the start")
	start_race(scene)
	step_race(scene)
	step_race(scene)
	ok(hunt.time_left < Hunt.SECONDS, "then the time runs")
	hunt.time_left = 67.2
	eq(hunt.clock(), "1:08", "the clock shows whole seconds")


func test_the_dragon_may_leave_the_track_but_not_the_territory() -> void:
	_fly(&"clouds")
	var r := scene.racers[0]
	var s := 300.0
	var side := scene.path.frame_at(s).x
	side.y = 0.0
	side = side.normalized()
	var near_by := scene.path.pos_at(s) + side * 60.0
	ok(scene.path.clearance(near_by.x, near_by.z).x < Hunt.TERRITORY, "(the test point lies inside the territory)")
	r.position = near_by
	for i in 6:
		r._track(1.0, r.forward())
	near(r.position.distance_to(near_by), 0.0, 0.01, "60 m beside the track the dragon is left alone")
	near(r.off_track, 0.0, 0.001, "it does not count as off the track")
	# Far outside: after a few seconds the dragon is back on the track.
	var far := scene.path.pos_at(s) + Vector3(0, 0, 1) * 5000.0
	r.position = far
	r._track(1.0, r.forward())
	ok(r.off_track > 0.0, "5 km away is outside the territory")
	for i in 5:
		r._track(1.0, r.forward())
	ok(scene.path.clearance(r.position.x, r.position.z).x < 20.0, "it is put back onto the track")


func test_no_laps_and_no_finish_in_free_flight() -> void:
	_fly(&"clouds")
	var r := scene.racers[0]
	r.progress = scene.path.length * 7.0
	r._track(0.03, r.forward())
	eq(r.lap, 0, "no laps are counted")
	ok(not r.is_finished(), "there is no finish")


# ---------------------------------------------------------------- Flying objects

func test_every_world_has_two_kinds_of_flying_objects() -> void:
	var names := {}
	for track in Tracks.all():
		ok(Targets.KINDS.has(track.id), "%s has flying objects of its own" % track.id)
		var kinds := Targets.kinds_of(track.id)
		eq(kinds.size(), 2, "%s: a common and a rare kind" % track.id)
		ok(int(kinds[1]["points"]) > int(kinds[0]["points"]), "%s: the rare kind is worth more" % track.id)
		ok(String(kinds[0]["name"]) != String(kinds[1]["name"]), "%s: the two kinds have different names" % track.id)
		for kind: Dictionary in kinds:
			names[kind["name"]] = true
			var mesh := Targets.mesh_for(kind)
			ok(mesh.get_surface_count() > 0, "%s has a shape" % kind["name"])
			var box := mesh.get_aabb()
			var size := float(kind["size"])
			between(box.get_longest_axis_size(), size * 0.8, size * 5.0, "%s is about as large as it says" % kind["name"])
	ok(names.size() >= 16, "the worlds have objects of their own (%d different ones)" % names.size())


func test_the_objects_fly_near_the_track_of_every_world() -> void:
	for track in Tracks.all():
		scene = make_training(track.id, 1, true, true)
		var targets := scene.hunt.targets
		var counts := Targets.counts_for(scene.path.length)
		eq(targets.count(0), counts.x, "%s: all common objects are there" % track.id)
		eq(targets.count(1), counts.y, "%s: all rare objects are there" % track.id)
		ok(counts.x >= 26 and counts.y >= 4, "%s: enough to hunt" % track.id)
		var world := scene.world
		for thing in targets.things:
			var p := thing.position()
			finite(p, "object of %s" % track.id)
			ok(scene.path.clearance(p.x, p.z).x < Hunt.TERRITORY - 100.0, "%s: an object flies inside the territory" % track.id)
			ok(thing.centre.y <= world.ceiling, "%s: below the ceiling" % track.id)
			ok(thing.centre.y >= minf(world.height_at(thing.centre.x, thing.centre.z) + Targets.GROUND_CLEARANCE, world.ceiling - Targets.CEILING_CLEARANCE) - 0.01,
				"%s: above the ground" % track.id)
		var before := targets.things[0].position()
		targets.tick(0.5)
		ok(targets.things[0].position().distance_to(before) > 0.5, "%s: the objects move" % track.id)
		free_scene(scene)
		scene = null


func test_the_breath_shoots_an_object_down() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	var thing := _first(0)
	var kind := hunt.targets.kind_of(thing)
	_only(thing)
	_aim(r, thing)
	var texts: Array[String] = []
	r.message.connect(func(text: String, _s: float, _c: Color) -> void: texts.append(text))
	r.breathing = false
	hunt.tick(0.01)
	eq(hunt.score_of(r).points, 0, "without breath nothing happens at 24 m")
	ok(thing.there(), "the object flies on")
	r.breathing = true
	hunt.tick(0.01)
	eq(hunt.score_of(r).points, int(kind["points"]), "the object in the stream gives its points")
	eq(hunt.score_of(r).objects, 1, "one object shot down")
	ok(not thing.there(), "it has burst")
	ok(not texts.is_empty() and texts[-1].contains(String(kind["name"])), "the player reads what was hit")
	hunt.tick(0.01)
	eq(hunt.score_of(r).points, int(kind["points"]), "a burst object gives nothing more")


func test_out_of_reach_and_beside_the_stream_nothing_is_hit() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	var thing := _first(0)
	_only(thing)
	r.breathing = true
	_aim(r, thing, Breath.RANGE + 4.0 + thing.size + 6.0)
	hunt.tick(0.01)
	ok(thing.there(), "too far away")
	_aim(r, thing, 24.0)
	r.position += Vector3(Breath.START_RADIUS + 20.0 * Breath.SPREAD + thing.size + 4.0, 0, 0)
	hunt.tick(0.01)
	ok(thing.there(), "beside the stream")
	eq(hunt.score_of(r).points, 0, "no points")


func test_touching_an_object_counts_too() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	var thing := _first(0)
	_only(thing)
	r.breathing = false
	r.position = thing.position() + Vector3(2.0, 0, 0)
	hunt.tick(0.01)
	ok(not thing.there(), "an object the dragon flies into bursts")
	eq(hunt.score_of(r).objects, 1, "and counts")


func test_the_rare_object_is_worth_more() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	var thing := _first(1)
	_only(thing)
	_aim(r, thing)
	r.breathing = true
	hunt.tick(0.01)
	eq(hunt.score_of(r).points, 30, "30 points for the rare object")


func test_a_burst_object_comes_back_elsewhere() -> void:
	var hunt := _fly(&"clouds")
	var targets := hunt.targets
	var thing := _first(0)
	var all := targets.count()
	var where := thing.centre
	targets.burst(thing)
	eq(targets.count(), all - 1, "one object fewer")
	targets.tick(0.1)
	ok(thing.node.visible, "it is seen bursting for a moment")
	targets.tick(Targets.POP + 0.1)
	ok(not thing.node.visible, "then it is gone")
	targets.tick(Targets.RESPAWN)
	ok(thing.there(), "after a few seconds it is back")
	eq(targets.count(), all, "all objects are there again")
	ok(thing.centre.distance_to(where) > 1.0, "at another place")
	targets.tick(0.5)
	ok(thing.node.visible, "and can be seen")


func test_a_series_of_hits_counts_double_and_triple() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	var score := hunt.score_of(r)
	r.breathing = true
	var expected := 0
	for factor: int in [1, 2, 3, 3]:
		var thing := _first(0)
		_only(thing)
		_aim(r, thing)
		hunt.tick(0.01)
		expected += 10 * factor
		eq(score.points, expected, "hit in a row counts times %d" % factor)
	eq(score.best_series, Hunt.SERIES_MAX, "the best series is remembered")
	# A pause ends the series.
	r.breathing = false
	for thing in hunt.targets.things:
		hunt.targets.burst(thing)
	r.position = Vector3(0, 400, 0)
	hunt.tick(Hunt.SERIES_WINDOW + 0.1)
	eq(score.series, 0, "after four seconds without a hit the series is over")
	var again := _first(0)
	_only(again)
	_aim(r, again)
	r.breathing = true
	hunt.tick(0.01)
	eq(score.points, expected + 10, "the next hit counts once again")


func test_the_pigeons_of_taubenstadt_give_points() -> void:
	var hunt := _fly(&"pigeons")
	var world := scene.world as PigeonWorld
	var r := scene.racers[0]
	for thing in hunt.targets.things:
		hunt.targets.burst(thing)
	var pigeon := int(world.flock_pigeons(3).x)
	r.yaw = 0.0
	r.pitch = 0.0
	r.position = world.pigeon_position(pigeon) + Vector3(0, 0, 22.0)
	r._apply_transform()
	r.breathing = true
	world.tick(scene.racers, 0.02)
	var score := hunt.score_of(r)
	ok(score.objects >= 1, "pigeons of the flock were shot down (%d)" % score.objects)
	eq(score.points, Hunt.PIGEON_POINTS * score.objects, "each gives 5 points")
	eq(world.roasted + world.frozen, score.objects, "they are the pigeons that fell")


# ---------------------------------------------------------------- Rings and treats

func test_flying_through_a_ring_gives_points() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	for thing in hunt.targets.things:
		hunt.targets.burst(thing)
	var g := 3
	var centre := scene.path.pos_at(scene.gate_offsets[g])
	var along := scene.path.tan_at(scene.gate_offsets[g])
	var score := hunt.score_of(r)
	hunt._last[0] = centre - along * 5.0
	r.position = centre + along * 5.0
	hunt.tick(0.01)
	eq(score.rings, 1, "through the ring")
	eq(score.points, Hunt.RING_POINTS, "5 points for a ring")
	# Straight back through the same ring: it rests.
	hunt._last[0] = centre + along * 5.0
	r.position = centre - along * 5.0
	hunt.tick(0.01)
	eq(score.rings, 1, "the same ring does not count again at once")
	r.position = centre - along * 5.0
	hunt.tick(Hunt.RING_REST + 0.1)
	hunt._last[0] = centre - along * 5.0
	r.position = centre + along * 5.0
	hunt.tick(0.01)
	eq(score.rings, 2, "after its rest the ring counts again")
	# The other direction counts as well (another ring).
	var centre2 := scene.path.pos_at(scene.gate_offsets[5])
	var along2 := scene.path.tan_at(scene.gate_offsets[5])
	hunt._last[0] = centre2 + along2 * 4.0
	r.position = centre2 - along2 * 4.0
	hunt.tick(0.01)
	eq(score.rings, 3, "against the direction of the track counts too")


func test_past_a_ring_and_jumps_do_not_count() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	for thing in hunt.targets.things:
		hunt.targets.burst(thing)
	var g := 4
	var centre := scene.path.pos_at(scene.gate_offsets[g])
	var along := scene.path.tan_at(scene.gate_offsets[g])
	var beside := scene.path.frame_at(scene.gate_offsets[g]).x * (scene.gate_radius_at(g) + 6.0)
	hunt._last[0] = centre + beside - along * 5.0
	r.position = centre + beside + along * 5.0
	hunt.tick(0.01)
	eq(hunt.score_of(r).rings, 0, "past the ring on the outside: no points")
	hunt._last[0] = centre - along * 60.0
	r.position = centre + along * 60.0
	hunt.tick(0.01)
	eq(hunt.score_of(r).rings, 0, "a jump across the ring (put back onto the track) is not a flight through it")


func test_a_treat_gives_points_and_the_turbo() -> void:
	var hunt := _fly(&"clouds")
	var r := scene.racers[0]
	for thing in hunt.targets.things:
		hunt.targets.burst(thing)
	ok(not scene.treats.is_empty(), "the treats stay in the world")
	r.position = scene.treats[0].position
	hunt._last[0] = r.position
	step_race(scene)
	var score := hunt.score_of(r)
	eq(score.treats, 1, "the treat is eaten")
	ok(score.points >= Hunt.TREAT_POINTS, "3 points for a treat")
	ok(r.boost > 0.0, "and the turbo as always")


# ---------------------------------------------------------------- End and result

func test_when_the_time_is_up_the_result_is_shown() -> void:
	Game.opts["hunt-seconds"] = "2"
	var hunt := _fly(&"clouds")
	near(hunt.seconds, 2.0, 0.001, "(test helper: a short flight)")
	_rest_rings()
	hunt.scores[0].points = 77
	hunt.scores[0].objects = 6
	var t := 0.0
	while not hunt.over and t < 10.0:
		step_race(scene)
		t += STEP
	ok(hunt.over, "the flight ends when the time is up")
	between(t, 1.8, 2.3, "after the time of the flight")
	ok(not scene.racers[0].active, "the dragon stops")
	eq(hunt.shot(scene.racers[0], 10, "x"), 0, "nothing counts after the end")
	_until_results()
	eq(scene.state, RaceScene.State.RESULTS, "the result is shown")
	ok(scene.ceremony == null, "without the ceremony of the race")
	var data := scene.results.data
	eq(data["heading"], "Freiflug beendet", "heading of the banner")
	eq(data["rows"][0]["time"], "77 Punkte", "points instead of a time")
	ok(String(data["rows"][0]["lap"]).contains("Abgeschossen: 6"), "what the points came from")
	ok(data["new_best"], "the first result is a record")
	eq(data["new_best_title"], "Neuer Rekord!", "and is called so")
	eq(Save.best_points(&"clouds"), 77, "the points are on the board")
	eq(Save.board(&"clouds", Save.HUNT)[0]["dragon"], String(scene.racers[0].def.id), "with the dragon")
	near(Save.best_time(&"clouds"), 0.0, 0.001, "a free flight leaves no race time")
	eq(scene.results.menu._ids, ["again", "meadow"] as Array[String], "fly again or back to the meadow")


func test_computer_dragons_do_not_get_onto_the_board() -> void:
	Game.opts["hunt-seconds"] = "1"
	var hunt := _fly(&"volcano", 1, true)
	eq(scene.racers.size(), 2, "(autopilot: two computer dragons)")
	hunt.scores[0].points = 500
	_until_results()
	eq(scene.state, RaceScene.State.RESULTS, "the flight of the computer dragons ends too")
	eq(Save.best_points(&"volcano"), 0, "their points are not kept")


func test_two_players_hunt_against_each_other() -> void:
	Game.opts["hunt-seconds"] = "2"
	var hunt := _fly(&"clouds", 2)
	eq(scene.racers.size(), 2, "two dragons")
	eq(scene.huds.size(), 2, "two displays")
	for i in 2:
		ok(scene.racers[i].free and scene.racers[i].player == i, "player %d flies freely" % (i + 1))
	_rest_rings()
	hunt.scores[1].points = 40
	hunt.scores[0].points = 15
	step_race(scene)
	eq(scene.racers[1].place, 1, "whoever has more points leads")
	eq(scene.racers[0].place, 2, "the other one follows")
	scene.huds[0]._process(0.03)
	ok(scene.huds[0]._rival.visible and scene.huds[0]._rival.text.contains("40"), "each sees the points of the other")
	_until_results()
	var rows: Array = scene.results.data["rows"]
	eq(rows[0]["time"], "40 Punkte", "the winner comes first")
	ok(rows[0]["winner"] and not rows[1]["winner"], "and is marked")
	eq(Save.board(&"clouds", Save.HUNT).size() >= 2, true, "both results go onto the board")


# ---------------------------------------------------------------- Display

func test_points_and_time_are_always_on_the_screen() -> void:
	Game.hud_details = false
	var hunt := _fly(&"clouds")
	var hud := scene.huds[0]
	ok(hud.hunt_card != null and hud.hunt_card.visible, "the card with points and time is shown with the plain display")
	hunt.scores[0].points = 135
	hunt.time_left = 59.5
	hud._process(0.03)
	eq(hud._points.text, "135", "the points")
	eq(hud._clock.text, "1:00", "the time left")
	ok(not hud._place.is_visible_in_tree() and not hud._lap.is_visible_in_tree(), "place and lap are left out")
	hud.set_details(true)
	ok(not hud._lap.is_visible_in_tree(), "also with the extended display")
	ok(hud._speed.is_visible_in_tree(), "which still shows the speed")
	ok(not hud._rival.visible, "alone there is no rival")


func test_the_miniature_shows_the_flying_objects() -> void:
	var hunt := _fly(&"clouds")
	var hud := scene.huds[0]
	hud._process(0.03)
	eq(hud._map.markers.size(), hunt.targets.count() + 1, "one dot per object and the own dragon")
	var r := scene.racers[0]
	r.yaw = 1.0
	hud._map_turned = false
	hud._process(0.03)
	var nose := r.forward()
	ok(hud._map.heading().dot(Vector2(nose.x, nose.z).normalized()) > 0.99, "in free flight the miniature turns with the nose of the dragon")
