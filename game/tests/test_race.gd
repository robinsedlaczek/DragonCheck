extends TestSuite
## Race flow and flight physics on the castle track: countdown, boost, headwind, respawn,
## ring rules, placing, results, training, split screen, pause.


## Pilot with fixed inputs.
class StubPilot extends Pilot:
	var steer_v := Vector2.ZERO
	var throttle_v := 0.0
	var brake_v := 0.0

	func steer() -> Vector2:
		return steer_v

	func throttle() -> float:
		return throttle_v

	func brake() -> float:
		return brake_v


var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Game.opts.erase("ai-offset")
	Game.difficulty = 0
	Game.mode = Game.Mode.SINGLE


func _run_seconds(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		t += STEP


func test_countdown() -> void:
	scene = make_race(&"medieval")
	eq(scene.state, RaceScene.State.COUNTDOWN, "race starts with the countdown")
	eq(scene.racers.size(), 2, "two dragons at the start")
	var start_pos := scene.racers[0].position
	_run_seconds(1.0)
	ok(not scene.racers[0].active, "nobody takes off before the start")
	near(scene.racers[0].position.distance_to(start_pos), 0.0, 0.01, "dragon waits at the start line")
	start_race(scene)
	eq(scene.state, RaceScene.State.RACING, "after the countdown the race is running")
	ok(scene.racers[0].active and scene.racers[1].active, "both dragons have started")
	ok(scene.racers[0].position.distance_to(scene.racers[1].position) > 10.0, "the dragons start side by side")


func test_dragon_flies_forward_and_levels_out() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	var pilot := StubPilot.new()
	r.pilot = pilot
	var before := r.progress
	_run_seconds(2.0)
	ok(r.progress - before > 40.0, "without input the dragon flies forward on its own")
	near(r.speed, r.def.cruise_speed, 4.0, "no throttle: cruise speed")
	pilot.throttle_v = 1.0
	_run_seconds(3.0)
	ok(r.speed > r.def.cruise_speed + 5.0, "with throttle the dragon gets faster")
	ok(r.speed <= r.def.top_speed() + 0.5, "without boost no faster than the top speed")
	pilot.throttle_v = 0.0
	pilot.brake_v = 1.0
	_run_seconds(3.0)
	ok(r.speed < r.def.cruise_speed - 5.0, "braking slows down")
	pilot.brake_v = 0.0
	pilot.steer_v = Vector2(0.0, 1.0)
	_run_seconds(1.0)
	ok(r.pitch > 0.4, "stick up: the dragon climbs")
	pilot.steer_v = Vector2.ZERO
	_run_seconds(2.0)
	near(r.pitch, 0.0, 0.05, "released: the dragon levels out")
	var yaw := r.yaw
	pilot.steer_v = Vector2(1.0, 0.0)
	_run_seconds(1.0)
	ok(r.yaw < yaw - 0.5, "stick right: the dragon turns right")
	ok(r.roll < -0.3, "in the turn it banks into it")


func test_treat_gives_boost() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	near(r.boost, 0.0, 0.0001, "no boost at the start")
	r.position = scene.treats[0].position
	step_race(scene)
	eq(r.treats_eaten, 1, "treat eaten")
	ok(r.boost > 2.0, "treat gives boost")
	_run_seconds(1.5)
	ok(r.speed > r.def.top_speed() * 1.02, "during boost faster than the top speed")
	_run_seconds(Racer.BOOST_SECONDS)
	ok(r.boost <= 0.0, "the boost ends after a short time")


## Runs until the dragon has reached the given share of a speed; returns the seconds it took.
func _time_to_reach(r: Racer, speed: float, limit: float = 10.0) -> float:
	var t := 0.0
	while r.speed < speed and t < limit:
		step_race(scene)
		t += STEP
	return t


func test_throttle_accelerates_to_the_former_treat_speed() -> void:
	scene = make_race(&"berlin")
	start_race(scene)
	for t in scene.treats:
		t.queue_free()
	scene.treats.clear()
	scene.winds.clear()
	for r in scene.racers:
		var pilot := StubPilot.new()
		r.pilot = pilot
		var top := r.def.top_speed()
		near(top, r.def.max_speed * r.def.boost_factor, 0.001, "%s: top speed = the speed a treat gave until now" % r.def.display_name)
		ok(top > r.def.cruise_speed * 1.5, "%s: clearly faster than cruising" % r.def.display_name)
		_run_seconds(1.5)
		near(r.speed, r.def.cruise_speed, 3.0, "%s: without throttle it cruises" % r.def.display_name)
		pilot.throttle_v = 1.0
		var seconds := _time_to_reach(r, top * 0.97)
		between(seconds, 0.8, 2.6, "%s: it reaches its top speed after a short time (%.1f s)" % [r.def.display_name, seconds])
		_run_seconds(3.0)
		near(r.speed, top, 1.5, "%s: then it stays at the top speed" % r.def.display_name)
		pilot.throttle_v = 0.5
		_run_seconds(4.0)
		near(r.speed, (r.def.cruise_speed + top) * 0.5, 2.0, "%s: half throttle gives half the gain" % r.def.display_name)
		pilot.throttle_v = 0.0
		_run_seconds(4.0)
		near(r.speed, r.def.cruise_speed, 3.0, "%s: letting go returns to cruising" % r.def.display_name)


func test_treat_is_faster_than_throttle_and_both_add_up() -> void:
	scene = make_race(&"berlin")
	start_race(scene)
	for t in scene.treats:
		t.queue_free()
	scene.treats.clear()
	scene.winds.clear()
	var r := scene.racers[0]
	var pilot := StubPilot.new()
	r.pilot = pilot
	var top := r.def.top_speed()
	# Treat without throttle
	_run_seconds(1.0)
	r.boost = 30.0
	_run_seconds(4.0)
	var treat_only := r.speed
	near(treat_only, top * Racer.BOOST_ALONE, 1.5, "a treat alone: a little faster than full throttle")
	ok(treat_only > top * 1.03 and treat_only < top * 1.15, "a little faster, not a lot (%.0f against %.0f m/s)" % [treat_only, top])
	# Treat with throttle
	pilot.throttle_v = 1.0
	_run_seconds(4.0)
	var both := r.speed
	near(both, top * Racer.BOOST_WITH_THROTTLE, 1.5, "treat and throttle together add up")
	ok(both > treat_only + 8.0, "both together are clearly faster than the treat alone (%.0f against %.0f m/s)" % [both, treat_only])
	# Throttle without treat
	r.boost = 0.0
	_run_seconds(5.0)
	var throttle_only := r.speed
	near(throttle_only, top, 1.5, "throttle alone: the top speed")
	ok(r.def.cruise_speed < throttle_only and throttle_only < treat_only and treat_only < both, "cruising < throttle < treat < treat with throttle")
	ok(Racer.BOOST_ALONE > 1.0 and Racer.BOOST_WITH_THROTTLE > Racer.BOOST_ALONE, "so the treat is still a power-up")


func test_ai_eases_off_before_tight_curves() -> void:
	# The volcano island has the tightest curves of all tracks.
	scene = make_race(&"volcano")
	start_race(scene)
	var r := scene.racers[1]
	var ai := r.pilot as AiPilot
	var lowest := 1.0
	var highest := 0.0
	var bad := 0
	var s := 0.0
	while s < scene.path.length:
		r.offset = s
		var limit := ai.curve_limit()
		if limit < 0.0 or limit > 1.0:
			bad += 1
		lowest = minf(lowest, limit)
		highest = maxf(highest, limit)
		s += 20.0
	eq(bad, 0, "the throttle limit is always between 0 and 1")
	ok(highest > 0.9, "on straight stretches the AI may use full throttle")
	ok(lowest < 0.6, "before tight curves it eases off (down to %.2f)" % lowest)
	r.offset = 0.0
	ai.dt = STEP
	ok(ai.throttle() <= ai.curve_limit() + 0.001, "its throttle never exceeds the limit")


func test_headwind_pushes_back() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var w := scene.winds[0]
	var inside := scene.path.point(w.offset, w.lateral)
	ok(w.push_at(inside).length() > 30.0, "inside the wind tube there is a strong push")
	ok(w.push_at(inside).dot(scene.path.tan_at(w.offset)) < 0.0, "the wind pushes against the flight direction")
	var dodge := scene.path.point(w.offset, w.lateral + Vector2(w.radius + 12.0, 0.0).rotated(0.0) * (-1.0 if w.lateral.x > 0.0 else 1.0))
	near(w.push_at(dodge).length(), 0.0, 0.01, "beside the wind it is calm - you can dodge")
	near(w.push_at(scene.path.point(w.offset + w.half_length + 30.0, w.lateral)).length(), 0.0, 0.01, "behind the wind it is calm")
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	r._place_on_track(w.offset - 5.0, w.lateral)
	r.progress = w.offset - 5.0
	_run_seconds(0.6)
	ok(r.in_wind, "the dragon is in the headwind")
	ok(r.wind.dot(scene.path.tan_at(r.offset)) < -15.0, "the headwind slows the dragon")


func test_respawn_after_leaving_the_track() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	_run_seconds(2.0)
	r.position += scene.path.frame_at(r.offset).x * 300.0
	_run_seconds(1.0)
	ok(r.off_track > 0.5, "far off the track the clock is running")
	_run_seconds(3.6)
	near(r.off_track, 0.0, 0.2, "after 4 seconds the dragon is respawned")
	ok(r.position.distance_to(scene.path.pos_at(r.offset)) < 20.0, "it is back on the track")


func test_ground_and_ceiling() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	r.position.y = scene.world.height_at(r.position.x, r.position.z) - 30.0
	_run_seconds(1.5)
	ok(r.position.y > scene.world.height_at(r.position.x, r.position.z) + scene.world.floor_margin - 2.0, "the dragon does not fall through the ground")
	r.position.y = scene.world.ceiling + 80.0
	_run_seconds(3.0)
	ok(r.position.y < scene.world.ceiling + 15.0, "above the maximum flight height it goes back down")


func test_rings_easy_have_no_consequences() -> void:
	Game.opts["ai-offset"] = "30"
	scene = make_race(&"medieval", 0)
	start_race(scene)
	_run_seconds(25.0)
	eq(scene.racers[0].bounces, 0, "Einfach: no bouncing off")
	eq(scene.racers[0].penalties, 0, "Einfach: no penalty")
	ok(scene.racers[0].progress > 600.0, "Einfach: the dragon advances unhindered")


func test_rings_normal_bounce_on_frame() -> void:
	Game.opts["ai-offset"] = "21"
	scene = make_race(&"medieval", 1)
	start_race(scene)
	var r := scene.racers[0]
	var slowest := 1e9
	var t := 0.0
	while t < 25.0:
		var before := r.bounces
		step_race(scene)
		if r.bounces > before:
			slowest = minf(slowest, r.speed)
		t += STEP
	ok(r.bounces >= 1, "Normal: the dragon bounces off the frame")
	eq(r.penalties, 0, "Normal: no 100 m penalty at the frame")
	ok(slowest < r.def.cruise_speed * 0.75, "Normal: when bouncing off it loses speed")
	eq(scene.racers[1].bounces + scene.racers[1].penalties, 0, "Normal: the second AI pilot flies through cleanly")


func test_rings_normal_penalty_for_missed_ring() -> void:
	Game.opts["ai-offset"] = "32"
	scene = make_race(&"medieval", 1)
	start_race(scene)
	var r := scene.racers[0]
	var biggest_drop := 0.0
	var t := 0.0
	while t < 25.0 and r.penalties == 0:
		var before := r.progress
		step_race(scene)
		biggest_drop = maxf(biggest_drop, before - r.progress)
		t += STEP
	ok(r.penalties >= 1, "Normal: a missed ring is penalised")
	between(biggest_drop, 95.0, 135.0, "Normal: the penalty sets back about 100 m")
	ok(r.position.distance_to(scene.path.pos_at(r.offset)) < 3.0, "after the penalty the dragon is in the middle of the track")


func test_placing_follows_progress() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	_run_seconds(1.0)
	scene.racers[0].progress = 500.0
	scene.racers[1].progress = 300.0
	scene._update_race()
	eq(scene.racers[0].place, 1, "whoever is further along is in front")
	eq(scene.racers[1].place, 2, "the other one is second")
	scene.racers[1].progress = 700.0
	scene._update_race()
	eq(scene.racers[1].place, 1, "overtaking changes the placing")


func test_full_race_and_results() -> void:
	scene = make_race(&"medieval")
	var seconds := run_race(scene)
	between(seconds, 40.0, 140.0, "a race takes about a minute")
	for r in scene.racers:
		ok(r.is_finished(), "%s has finished" % r.display_name())
		eq(r.lap, scene.def.laps, "%s has flown all laps" % r.display_name())
		ok(r.best_lap > 10.0 and r.best_lap < r.finish_time, "%s has a best lap" % r.display_name())
		ok(r.treats_eaten >= 1, "%s has eaten treats" % r.display_name())
	var first := scene.racers[0] if scene.racers[0].place == 1 else scene.racers[1]
	var second := scene.racers[1] if scene.racers[0].place == 1 else scene.racers[0]
	ok(first.finish_time <= second.finish_time, "the winner has the shorter time")
	_run_seconds(4.0)
	eq(scene.state, RaceScene.State.CEREMONY, "after the finish the victory ceremony begins")
	_run_seconds(Ceremony.INTRO + 0.5)
	eq(scene.state, RaceScene.State.RESULTS, "after the ceremony the results appear")
	eq(Game.last_results.size(), 2, "results for both dragons")
	eq(Game.last_results[0]["place"], 1, "results list starts with the winner")
	near(Save.best_time(&"medieval"), 0.0, 0.0001, "AI times do not count as best time")


func test_ai_adapts_to_the_player() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	eq(scene.human_count(), 1, "one human player")
	eq(scene.racers[0].player, 0, "dragon 1 belongs to player 1")
	eq(scene.racers[1].player, -1, "dragon 2 is flown by the AI")
	start_race(scene)
	var ai := scene.racers[1]
	ai.progress = scene.racers[0].progress + 400.0
	near(ai.pilot.throttle(), 0.0, 0.001, "when the AI is far ahead, it lets off the throttle")
	ok(ai.pilot.brake() > 0.0, "and brakes")
	ai.progress = scene.racers[0].progress - 400.0
	near(ai.pilot.throttle(), 1.0, 0.001, "when it is far behind, it goes full throttle")
	near(ai.pilot.brake(), 0.0, 0.001, "and does not brake")


func test_training_has_one_dragon() -> void:
	scene = make_race(&"scifi", 0, Game.Mode.TRAINING, false)
	eq(scene.racers.size(), 1, "in training only one dragon flies")
	eq(scene.racers[0].player, 0, "it is the player's dragon")
	eq(scene.huds.size(), 1, "one HUD")
	eq(scene.def.id, &"scifi", "the selected track is flown")


func test_two_players_split_screen() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, false)
	eq(scene.racers.size(), 2, "two dragons")
	eq(scene.human_count(), 2, "both belong to players")
	eq(scene.huds.size(), 2, "each player has their own HUD")
	eq(scene._views.size(), 2, "each player has their own view")
	ok(scene.huds[0].anchor_right <= 0.5 and scene.huds[1].anchor_left >= 0.5, "the HUDs are on the left and right")
	ok(scene.huds[0]._map != null and scene.huds[1]._map != null, "each player sees a track map")
	start_race(scene)
	for h in scene.huds:
		h._process(0.1)
		eq(h._map.markers.size(), 2, "the map shows both dragons")


func test_pause_menu() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	start_race(scene)
	scene._set_paused(true)
	ok(get_tree().paused, "pause stops the game")
	ok(scene._pause != null, "the pause menu is there")
	scene._on_menu("resume")
	ok(not get_tree().paused, "Resume continues the game")
	get_tree().paused = false


func test_hud_shows_race_state() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	start_race(scene)
	_run_seconds(2.0)
	var hud := scene.huds[0]
	hud._process(0.1)
	eq(hud._lap.text, "1/%d" % scene.def.laps, "lap display")
	ok(hud._time.text.begins_with("0:0"), "time display is running")
	ok(int(hud._speed.text) > 0, "speed display")
	ok(hud._place.text in ["1.", "2."], "place display")
	hud.show_message("Hallo", 1.0)
	ok(hud._msg_card.visible and hud._msg.text == "Hallo", "messages are shown")
