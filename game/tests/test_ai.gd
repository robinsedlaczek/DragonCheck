extends TestSuite
## AI opponent: behaves the same at every frame rate and never gets stuck in the headwind.

var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Game.difficulty = 0


func _race_time(track: StringName, difficulty: int, dt: float) -> float:
	scene = make_race(track, difficulty)
	start_race(scene)
	var t := 0.0
	while t < 240.0 and not (scene.racers[0].is_finished() and scene.racers[1].is_finished()):
		step_race(scene, dt)
		t += dt
	var slowest := 0.0
	for r in scene.racers:
		ok(r.is_finished(), "%s finishes at %d frames/s ('%s', difficulty %d)" % [r.display_name(), int(round(1.0 / dt)), track, difficulty])
		eq(r.penalties, 0, "%s misses no ring at %d frames/s" % [r.display_name(), int(round(1.0 / dt))])
		slowest = maxf(slowest, r.finish_time)
	free_scene(scene)
	scene = null
	return slowest


func test_same_result_at_every_frame_rate() -> void:
	# Bug from version 1.2: the AI opponent smoothed its steering per frame instead of per second.
	# At a low frame rate it dodged the headwind too slowly and stayed stuck in it forever.
	var times: Array[float] = []
	for dt: float in [1.0 / 20.0, 1.0 / 30.0, 1.0 / 60.0, 1.0 / 144.0]:
		times.append(_race_time(&"silvester", 1, dt))
	for t in times:
		near(t, times[2], 6.0, "race time hardly depends on the frame rate (%s)" % str(times))


func test_never_stuck_in_headwind() -> void:
	scene = make_race(&"clouds", 1)
	start_race(scene)
	var stalled := 0.0
	var worst := 0.0
	var last := [scene.racers[0].progress, scene.racers[1].progress]
	var t := 0.0
	var mark := 0.0
	while t < 200.0 and not (scene.racers[0].is_finished() and scene.racers[1].is_finished()):
		step_race(scene)
		t += STEP
		if t - mark >= 5.0:
			mark = t
			for i in 2:
				var r := scene.racers[i]
				if not r.is_finished() and r.progress - last[i] < 60.0:
					stalled += 5.0
					worst = maxf(worst, stalled)
				last[i] = r.progress
	near(worst, 0.0, 5.0, "no AI pilot is stuck on the spot for longer than 5 seconds")
