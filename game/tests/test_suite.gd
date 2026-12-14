class_name TestSuite
extends Node
## Base of all test files. Every method whose name starts with "test_" is a test.
## Check helpers: ok, eq, near, has. Scenes (race, meadow) are advanced by hand in fixed
## time steps in the test - that is fast and runs the same way every time.

const STEP := 1.0 / 30.0

var checks := 0
var failures: Array[String] = []
var current := ""


func ok(condition: bool, what: String) -> bool:
	checks += 1
	if not condition:
		failures.append("%s: %s" % [current, what])
	return condition


func eq(actual: Variant, expected: Variant, what: String) -> bool:
	return ok(actual == expected, "%s (expected %s, got %s)" % [what, str(expected), str(actual)])


func near(actual: float, expected: float, tolerance: float, what: String) -> bool:
	return ok(absf(actual - expected) <= tolerance, "%s (expected %s ± %s, got %s)" % [what, str(expected), str(tolerance), str(actual)])


func between(actual: float, low: float, high: float, what: String) -> bool:
	return ok(actual >= low and actual <= high, "%s (expected %s to %s, got %s)" % [what, str(low), str(high), str(actual)])


func finite(v: Vector3, what: String) -> bool:
	return ok(is_finite(v.x) and is_finite(v.y) and is_finite(v.z), "%s is not a valid position: %s" % [what, str(v)])


## Called before and after every test.
func before_each() -> void:
	pass


func after_each() -> void:
	pass


# ---------------------------------------------------------------- Helpers for scenes

## Builds a race that does not run by itself. Advance it with step_race().
func make_race(track: StringName, difficulty: int = 0, mode: int = Game.Mode.SINGLE, autopilot: bool = true) -> RaceScene:
	Game.track_id = track
	Game.difficulty = difficulty
	Game.mode = mode as Game.Mode
	if autopilot:
		Game.opts["autopilot"] = "1"
	else:
		Game.opts.erase("autopilot")
	Players.assign(Game.player_count())
	var scene := RaceScene.new()
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(scene)
	return scene


## Builds a training: a race or a free flight, for one player or two, without computer dragons
## (with autopilot: two computer dragons, as in the trial runs).
func make_training(track: StringName, players: int = 1, free_flight: bool = false, autopilot: bool = false, difficulty: int = 0) -> RaceScene:
	Game.training_players = players
	Game.free_flight = free_flight
	return make_race(track, difficulty, Game.Mode.TRAINING, autopilot)


## Advances a race by dt (race flow, dragons, treats, displays).
func step_race(scene: RaceScene, dt: float = STEP) -> void:
	scene._process(dt)
	for r in scene.racers:
		r._process(dt)
	for t in scene.treats:
		t._process(dt)
	if scene.ceremony != null:
		scene.ceremony._process(dt)
		scene.ceremony.winner._process(dt)
		if scene.ceremony.loser != null:
			scene.ceremony.loser._process(dt)


## Advances until the race is running (countdown over).
func start_race(scene: RaceScene) -> void:
	var guard := 0
	while scene.state == RaceScene.State.COUNTDOWN and guard < 1000:
		step_race(scene)
		guard += 1


## Advances until everyone has finished or the time has run out. Returns the race time.
func run_race(scene: RaceScene, max_seconds: float = 240.0) -> float:
	start_race(scene)
	var t := 0.0
	while t < max_seconds:
		step_race(scene)
		t += STEP
		var done := true
		for r in scene.racers:
			if not r.is_finished():
				done = false
		if done:
			break
	return t


func free_scene(scene: Node) -> void:
	remove_child(scene)
	scene.free()
	Game.opts.erase("autopilot")
	Game.opts.erase("no-ceremony")
	Game.opts.erase("hunt-seconds")
	Game.free_flight = false
	Game.training_players = 1
	Engine.time_scale = 1.0
	get_tree().root.disable_3d = false


## Input as from the controller or the keyboard: a menu action ("ui_down", "ui_accept" ...).
func action(name: String) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = true
	return ev
