extends TestSuite
## Leckerlis (Anforderung R-10): Ein gefressenes Leckerli ist nach 42 Millisekunden wieder da,
## damit auch der nachfolgende Drache es bekommt.

var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null


func _treat() -> Treat:
	var t := Treat.new()
	add_child(t)
	t.process_mode = Node.PROCESS_MODE_DISABLED
	t.setup(Node3D.new())
	t.position = Vector3(100, 50, 0)
	return t


func test_respawn_time_is_42_ms() -> void:
	near(Treat.RESPAWN, 0.042, 0.00001, "Wartezeit 42 Millisekunden")
	var t := _treat()
	var dragon := Node3D.new()
	dragon.position = t.position
	ok(t.try_collect(dragon), "ein Drache im Leckerli frisst es")
	ok(not t.available, "direkt danach ist es weg")
	t._process(0.03)
	ok(not t.available, "nach 30 ms ist es noch weg")
	t._process(0.013)
	ok(t.available, "nach 43 ms ist es wieder da")
	ok(t._model.visible, "und wieder zu sehen")
	t._process(0.2)
	near(t._model.scale.x, 1.0, 0.001, "es ploppt schnell auf volle Groesse auf")
	dragon.free()
	remove_child(t)
	t.free()


func test_following_dragon_gets_it_too() -> void:
	var t := _treat()
	var first := Node3D.new()
	var second := Node3D.new()
	first.position = t.position
	second.position = t.position + Vector3(0, 0, 40)
	ok(t.try_collect(first), "der erste Drache frisst das Leckerli")
	ok(not t.try_collect(second), "der zweite ist noch zu weit weg")
	t._process(0.05)
	second.position = t.position + Vector3(0, 0, 3)
	ok(t.try_collect(second), "der zweite Drache bekommt es 50 ms spaeter ebenfalls")
	first.free()
	second.free()
	remove_child(t)
	t.free()


func test_two_dragons_at_the_same_moment() -> void:
	var t := _treat()
	var a := Node3D.new()
	var b := Node3D.new()
	a.position = t.position
	b.position = t.position + Vector3(2, 0, 0)
	ok(t.try_collect(a), "Drache A frisst")
	ok(not t.try_collect(b), "im selben Augenblick ist fuer B nichts da")
	t._process(0.05)
	ok(t.try_collect(b), "einen Wimpernschlag spaeter bekommt B es auch")
	a.free()
	b.free()
	remove_child(t)
	t.free()


func test_same_dragon_only_once_per_pass() -> void:
	var t := _treat()
	var dragon := Node3D.new()
	dragon.position = t.position
	var eaten := 0
	# Der Drache bleibt eine Sekunde lang im Leckerli.
	for i in 30:
		if t.try_collect(dragon):
			eaten += 1
		t._process(STEP)
	eq(eaten, 1, "im Durchflug gibt es nur einmal Turbo")
	dragon.position = t.position + Vector3(0, 0, -30)
	ok(not t.try_collect(dragon), "ausserhalb gibt es nichts")
	dragon.position = t.position
	ok(t.try_collect(dragon), "beim naechsten Anflug (naechste Runde) gibt es wieder Turbo")
	dragon.free()
	remove_child(t)
	t.free()


func test_in_a_race_both_dragons_boost_at_the_same_treat() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var treat := scene.treats[0]
	var a := scene.racers[0]
	var b := scene.racers[1]
	a.position = treat.position
	b.position = treat.position + scene.path.tan_at(treat.offset) * -30.0
	step_race(scene)
	eq(a.treats_eaten, 1, "der vordere Drache frisst das Leckerli")
	eq(b.treats_eaten, 0, "der hintere noch nicht")
	a.position = treat.position + scene.path.tan_at(treat.offset) * 30.0
	b.position = treat.position
	step_race(scene)
	step_race(scene)
	eq(b.treats_eaten, 1, "der nachfolgende Drache bekommt dasselbe Leckerli")
	ok(b.boost > 2.0, "und damit Turbo")
	eq(a.treats_eaten, 1, "der erste hat es nur einmal bekommen")


func test_treat_is_visible_for_the_computer_pilot() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	var hidden_frames := 0
	var t := 0.0
	while t < 20.0:
		step_race(scene)
		t += STEP
		for treat in scene.treats:
			if not treat.available:
				hidden_frames += 1
	ok(scene.racers[0].treats_eaten + scene.racers[1].treats_eaten >= 2, "in 20 Sekunden werden Leckerlis gefressen")
	ok(hidden_frames <= 2 * (scene.racers[0].treats_eaten + scene.racers[1].treats_eaten), "Leckerlis fehlen hoechstens fuer zwei Bilder (%d)" % hidden_frames)
