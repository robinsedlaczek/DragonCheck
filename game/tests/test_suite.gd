class_name TestSuite
extends Node
## Basis aller Testdateien. Jede Methode, deren Name mit "test_" beginnt, ist ein Test.
## Pruefhilfen: ok, eq, near, has. Szenen (Rennen, Wiese) werden im Test von Hand in festen
## Zeitschritten weitergerechnet - das ist schnell und laeuft jedes Mal gleich ab.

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
	return ok(actual == expected, "%s (erwartet %s, ist %s)" % [what, str(expected), str(actual)])


func near(actual: float, expected: float, tolerance: float, what: String) -> bool:
	return ok(absf(actual - expected) <= tolerance, "%s (erwartet %s ± %s, ist %s)" % [what, str(expected), str(tolerance), str(actual)])


func between(actual: float, low: float, high: float, what: String) -> bool:
	return ok(actual >= low and actual <= high, "%s (erwartet %s bis %s, ist %s)" % [what, str(low), str(high), str(actual)])


func finite(v: Vector3, what: String) -> bool:
	return ok(is_finite(v.x) and is_finite(v.y) and is_finite(v.z), "%s ist keine gueltige Position: %s" % [what, str(v)])


## Wird vor und nach jedem Test aufgerufen.
func before_each() -> void:
	pass


func after_each() -> void:
	pass


# ---------------------------------------------------------------- Hilfen fuer Szenen

## Baut ein Rennen, das nicht von selbst laeuft. Weiterrechnen mit step_race().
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


## Rechnet ein Rennen um dt weiter (Ablauf, Drachen, Leckerlis, Anzeigen).
func step_race(scene: RaceScene, dt: float = STEP) -> void:
	scene._process(dt)
	for r in scene.racers:
		r._process(dt)
	for t in scene.treats:
		t._process(dt)


## Rechnet weiter, bis das Rennen laeuft (Countdown vorbei).
func start_race(scene: RaceScene) -> void:
	var guard := 0
	while scene.state == RaceScene.State.COUNTDOWN and guard < 1000:
		step_race(scene)
		guard += 1


## Rechnet weiter, bis alle im Ziel sind oder die Zeit abgelaufen ist. Liefert die Rennzeit.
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
	Engine.time_scale = 1.0
	get_tree().root.disable_3d = false


## Eingabe wie vom Controller oder der Tastatur: eine Menue-Aktion ("ui_down", "ui_accept" ...).
func action(name: String) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = true
	return ev
