extends TestSuite
## Rennablauf und Flugphysik auf der Burgstrecke: Countdown, Turbo, Gegenwind, Zuruecksetzen,
## Ringregeln, Platzierung, Ergebnis, Training, geteilter Bildschirm, Pause.


## Pilot mit festen Eingaben.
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
	eq(scene.state, RaceScene.State.COUNTDOWN, "Rennen beginnt mit dem Countdown")
	eq(scene.racers.size(), 2, "zwei Drachen am Start")
	var start_pos := scene.racers[0].position
	_run_seconds(1.0)
	ok(not scene.racers[0].active, "vor dem Start fliegt niemand los")
	near(scene.racers[0].position.distance_to(start_pos), 0.0, 0.01, "Drache wartet an der Startlinie")
	start_race(scene)
	eq(scene.state, RaceScene.State.RACING, "nach dem Countdown laeuft das Rennen")
	ok(scene.racers[0].active and scene.racers[1].active, "beide Drachen sind gestartet")
	ok(scene.racers[0].position.distance_to(scene.racers[1].position) > 10.0, "die Drachen starten nebeneinander")


func test_dragon_flies_forward_and_levels_out() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	var pilot := StubPilot.new()
	r.pilot = pilot
	var before := r.progress
	_run_seconds(2.0)
	ok(r.progress - before > 40.0, "ohne Eingabe fliegt der Drache von selbst vorwaerts")
	near(r.speed, r.def.cruise_speed, 4.0, "ohne Gas: Reisetempo")
	pilot.throttle_v = 1.0
	_run_seconds(3.0)
	ok(r.speed > r.def.cruise_speed + 5.0, "mit Gas wird der Drache schneller")
	ok(r.speed <= r.def.max_speed + 0.5, "ohne Turbo nicht schneller als das Hoechsttempo")
	pilot.throttle_v = 0.0
	pilot.brake_v = 1.0
	_run_seconds(3.0)
	ok(r.speed < r.def.cruise_speed - 5.0, "Bremsen macht langsamer")
	pilot.brake_v = 0.0
	pilot.steer_v = Vector2(0.0, 1.0)
	_run_seconds(1.0)
	ok(r.pitch > 0.4, "Stick hoch: der Drache steigt")
	pilot.steer_v = Vector2.ZERO
	_run_seconds(2.0)
	near(r.pitch, 0.0, 0.05, "losgelassen: der Drache richtet sich waagerecht aus")
	var yaw := r.yaw
	pilot.steer_v = Vector2(1.0, 0.0)
	_run_seconds(1.0)
	ok(r.yaw < yaw - 0.5, "Stick rechts: der Drache dreht nach rechts")
	ok(r.roll < -0.3, "in der Kurve legt er sich hinein")


func test_treat_gives_boost() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	near(r.boost, 0.0, 0.0001, "am Start kein Turbo")
	r.position = scene.treats[0].position
	step_race(scene)
	eq(r.treats_eaten, 1, "Leckerli gefressen")
	ok(r.boost > 2.0, "Leckerli gibt Turbo")
	_run_seconds(1.5)
	ok(r.speed > r.def.max_speed * 1.1, "im Turbo schneller als das Hoechsttempo")
	_run_seconds(Racer.BOOST_SECONDS)
	ok(r.boost <= 0.0, "der Turbo endet nach kurzer Zeit")


func test_headwind_pushes_back() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var w := scene.winds[0]
	var inside := scene.path.point(w.offset, w.lateral)
	ok(w.push_at(inside).length() > 30.0, "im Windschlauch wirkt kraeftiger Schub")
	ok(w.push_at(inside).dot(scene.path.tan_at(w.offset)) < 0.0, "der Wind drueckt gegen die Flugrichtung")
	var dodge := scene.path.point(w.offset, w.lateral + Vector2(w.radius + 12.0, 0.0).rotated(0.0) * (-1.0 if w.lateral.x > 0.0 else 1.0))
	near(w.push_at(dodge).length(), 0.0, 0.01, "seitlich neben dem Wind ist Ruhe - man kann ausweichen")
	near(w.push_at(scene.path.point(w.offset + w.half_length + 30.0, w.lateral)).length(), 0.0, 0.01, "hinter dem Wind ist Ruhe")
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	r._place_on_track(w.offset - 5.0, w.lateral)
	r.progress = w.offset - 5.0
	_run_seconds(0.6)
	ok(r.in_wind, "der Drache steckt im Gegenwind")
	ok(r.wind.dot(scene.path.tan_at(r.offset)) < -15.0, "der Gegenwind bremst den Drachen")


func test_respawn_after_leaving_the_track() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	_run_seconds(2.0)
	r.position += scene.path.frame_at(r.offset).x * 300.0
	_run_seconds(1.0)
	ok(r.off_track > 0.5, "weit neben der Strecke laeuft die Uhr")
	_run_seconds(3.6)
	near(r.off_track, 0.0, 0.2, "nach 4 Sekunden wird der Drache zurueckgesetzt")
	ok(r.position.distance_to(scene.path.pos_at(r.offset)) < 20.0, "er steht wieder auf der Strecke")


func test_ground_and_ceiling() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var r := scene.racers[0]
	r.pilot = StubPilot.new()
	r.position.y = scene.world.height_at(r.position.x, r.position.z) - 30.0
	_run_seconds(1.5)
	ok(r.position.y > scene.world.height_at(r.position.x, r.position.z) + scene.world.floor_margin - 2.0, "der Drache faellt nicht durch den Boden")
	r.position.y = scene.world.ceiling + 80.0
	_run_seconds(3.0)
	ok(r.position.y < scene.world.ceiling + 15.0, "ueber der groessten Flughoehe geht es wieder hinunter")


func test_rings_easy_have_no_consequences() -> void:
	Game.opts["ai-offset"] = "30"
	scene = make_race(&"medieval", 0)
	start_race(scene)
	_run_seconds(25.0)
	eq(scene.racers[0].bounces, 0, "Einfach: kein Abprallen")
	eq(scene.racers[0].penalties, 0, "Einfach: keine Strafe")
	ok(scene.racers[0].progress > 600.0, "Einfach: der Drache kommt ungehindert voran")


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
	ok(r.bounces >= 1, "Normal: am Rahmen prallt der Drache ab")
	eq(r.penalties, 0, "Normal: am Rahmen gibt es keine 100-m-Strafe")
	ok(slowest < r.def.cruise_speed * 0.75, "Normal: beim Abprallen verliert er Tempo")
	eq(scene.racers[1].bounces + scene.racers[1].penalties, 0, "Normal: der zweite Computerpilot fliegt sauber durch")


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
	ok(r.penalties >= 1, "Normal: ein ausgelassener Ring wird bestraft")
	between(biggest_drop, 95.0, 135.0, "Normal: die Strafe setzt etwa 100 m zurueck")
	ok(r.position.distance_to(scene.path.pos_at(r.offset)) < 3.0, "nach der Strafe steht der Drache mitten auf der Strecke")


func test_placing_follows_progress() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	_run_seconds(1.0)
	scene.racers[0].progress = 500.0
	scene.racers[1].progress = 300.0
	scene._update_race()
	eq(scene.racers[0].place, 1, "wer weiter ist, liegt vorn")
	eq(scene.racers[1].place, 2, "der andere ist Zweiter")
	scene.racers[1].progress = 700.0
	scene._update_race()
	eq(scene.racers[1].place, 1, "Ueberholen aendert die Platzierung")


func test_full_race_and_results() -> void:
	scene = make_race(&"medieval")
	var seconds := run_race(scene)
	between(seconds, 55.0, 140.0, "ein Rennen dauert etwa 1,5 Minuten")
	for r in scene.racers:
		ok(r.is_finished(), "%s ist im Ziel" % r.display_name())
		eq(r.lap, scene.def.laps, "%s ist alle Runden geflogen" % r.display_name())
		ok(r.best_lap > 10.0 and r.best_lap < r.finish_time, "%s hat eine beste Runde" % r.display_name())
		ok(r.treats_eaten >= 1, "%s hat Leckerlis gefressen" % r.display_name())
	var first := scene.racers[0] if scene.racers[0].place == 1 else scene.racers[1]
	var second := scene.racers[1] if scene.racers[0].place == 1 else scene.racers[0]
	ok(first.finish_time <= second.finish_time, "der Sieger hat die kuerzere Zeit")
	_run_seconds(4.0)
	eq(scene.state, RaceScene.State.RESULTS, "nach dem Zieleinlauf erscheint das Ergebnis")
	eq(Game.last_results.size(), 2, "Ergebnis fuer beide Drachen")
	eq(Game.last_results[0]["place"], 1, "Ergebnisliste beginnt mit dem Sieger")
	near(Save.best_time(&"medieval"), 0.0, 0.0001, "Computerzeiten zaehlen nicht als Bestzeit")


func test_ai_adapts_to_the_player() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	eq(scene.human_count(), 1, "ein menschlicher Spieler")
	eq(scene.racers[0].player, 0, "Drache 1 gehoert Spieler 1")
	eq(scene.racers[1].player, -1, "Drache 2 fliegt der Computer")
	start_race(scene)
	var ai := scene.racers[1]
	ai.progress = scene.racers[0].progress + 400.0
	near(ai.pilot.throttle(), 0.0, 0.001, "liegt der Computer weit vorn, nimmt er das Gas weg")
	ok(ai.pilot.brake() > 0.0, "und bremst")
	ai.progress = scene.racers[0].progress - 400.0
	near(ai.pilot.throttle(), 1.0, 0.001, "liegt er weit hinten, gibt er Vollgas")
	near(ai.pilot.brake(), 0.0, 0.001, "und bremst nicht")


func test_training_has_one_dragon() -> void:
	scene = make_race(&"scifi", 0, Game.Mode.TRAINING, false)
	eq(scene.racers.size(), 1, "im Training fliegt nur ein Drache")
	eq(scene.racers[0].player, 0, "es ist der Drache des Spielers")
	eq(scene.huds.size(), 1, "eine Anzeige")
	eq(scene.def.id, &"scifi", "die gewaehlte Strecke wird geflogen")


func test_two_players_split_screen() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, false)
	eq(scene.racers.size(), 2, "zwei Drachen")
	eq(scene.human_count(), 2, "beide gehoeren Spielern")
	eq(scene.huds.size(), 2, "jeder Spieler hat eine eigene Anzeige")
	eq(scene._views.size(), 2, "jeder Spieler hat ein eigenes Bild")
	ok(scene.huds[0].anchor_right <= 0.5 and scene.huds[1].anchor_left >= 0.5, "die Anzeigen liegen links und rechts")
	ok(scene.huds[0]._map != null and scene.huds[1]._map != null, "jeder Spieler sieht eine Streckenkarte")
	start_race(scene)
	for h in scene.huds:
		h._process(0.1)
		eq(h._map.markers.size(), 2, "die Karte zeigt beide Drachen")


func test_pause_menu() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	start_race(scene)
	scene._set_paused(true)
	ok(get_tree().paused, "Pause haelt das Spiel an")
	ok(scene._pause != null, "das Pausenmenue ist da")
	scene._on_menu("resume")
	ok(not get_tree().paused, "Weiter setzt das Spiel fort")
	get_tree().paused = false


func test_hud_shows_race_state() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	start_race(scene)
	_run_seconds(2.0)
	var hud := scene.huds[0]
	hud._process(0.1)
	eq(hud._lap.text, "1/%d" % scene.def.laps, "Rundenanzeige")
	ok(hud._time.text.begins_with("0:0"), "Zeitanzeige laeuft")
	ok(int(hud._speed.text) > 0, "Tempoanzeige")
	ok(hud._place.text in ["1.", "2."], "Platzanzeige")
	hud.show_message("Hallo", 1.0)
	ok(hud._msg_card.visible and hud._msg.text == "Hallo", "Meldungen werden angezeigt")
