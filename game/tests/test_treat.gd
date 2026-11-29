extends TestSuite
## Treats (requirement R-10): an eaten treat is back after 42 milliseconds,
## so that the following dragon gets it too.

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
	near(Treat.RESPAWN, 0.042, 0.00001, "waiting time 42 milliseconds")
	var t := _treat()
	var dragon := Node3D.new()
	dragon.position = t.position
	ok(t.try_collect(dragon), "a dragon inside the treat eats it")
	ok(not t.available, "right afterwards it is gone")
	t._process(0.03)
	ok(not t.available, "after 30 ms it is still gone")
	t._process(0.013)
	ok(t.available, "after 43 ms it is back")
	ok(t._model.visible, "and visible again")
	t._process(0.2)
	near(t._model.scale.x, 1.0, 0.001, "it quickly pops up to full size")
	dragon.free()
	remove_child(t)
	t.free()


func test_following_dragon_gets_it_too() -> void:
	var t := _treat()
	var first := Node3D.new()
	var second := Node3D.new()
	first.position = t.position
	second.position = t.position + Vector3(0, 0, 40)
	ok(t.try_collect(first), "the first dragon eats the treat")
	ok(not t.try_collect(second), "the second is still too far away")
	t._process(0.05)
	second.position = t.position + Vector3(0, 0, 3)
	ok(t.try_collect(second), "the second dragon also gets it 50 ms later")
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
	ok(t.try_collect(a), "dragon A eats")
	ok(not t.try_collect(b), "at the same moment there is nothing there for B")
	t._process(0.05)
	ok(t.try_collect(b), "a blink of an eye later B gets it too")
	a.free()
	b.free()
	remove_child(t)
	t.free()


func test_same_dragon_only_once_per_pass() -> void:
	var t := _treat()
	var dragon := Node3D.new()
	dragon.position = t.position
	var eaten := 0
	# The dragon stays inside the treat for one second.
	for i in 30:
		if t.try_collect(dragon):
			eaten += 1
		t._process(STEP)
	eq(eaten, 1, "a fly-through gives boost only once")
	dragon.position = t.position + Vector3(0, 0, -30)
	ok(not t.try_collect(dragon), "outside there is nothing")
	dragon.position = t.position
	ok(t.try_collect(dragon), "on the next approach (next lap) there is boost again")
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
	eq(a.treats_eaten, 1, "the dragon in front eats the treat")
	eq(b.treats_eaten, 0, "the one behind not yet")
	a.position = treat.position + scene.path.tan_at(treat.offset) * 30.0
	b.position = treat.position
	step_race(scene)
	step_race(scene)
	eq(b.treats_eaten, 1, "the following dragon gets the same treat")
	ok(b.boost > 2.0, "and with it boost")
	eq(a.treats_eaten, 1, "the first got it only once")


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
	ok(scene.racers[0].treats_eaten + scene.racers[1].treats_eaten >= 2, "treats are eaten within 20 seconds")
	ok(hidden_frames <= 2 * (scene.racers[0].treats_eaten + scene.racers[1].treats_eaten), "treats are missing for at most two frames (%d)" % hidden_frames)
