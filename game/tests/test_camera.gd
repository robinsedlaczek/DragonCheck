extends TestSuite
## Camera perspectives in the race: four views relative to the dragon, switched with RB
## (keyboard: C / Page Down), separately per player, remembered for the next race.

var scene: RaceScene
var _slots: Array[Dictionary] = []


func before_each() -> void:
	_slots = Players.slots.duplicate(true)
	Save.data["settings"].erase("view_p1")
	Save.data["settings"].erase("view_p2")


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Players.slots = _slots
	Save.data["settings"].erase("view_p1")
	Save.data["settings"].erase("view_p2")
	Game.opts.erase("view")
	Game.opts.erase("split")
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Players.assign(1)


func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	return ev


func _button(device: int, button: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = button
	ev.pressed = true
	return ev


## Lets the race and the cameras run for a moment.
func _settle(seconds: float = 1.5) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		for cam in scene.cameras:
			cam._process(STEP)
		t += STEP


# ---------------------------------------------------------------- the four views

func test_four_perspectives_in_order() -> void:
	eq(ChaseCamera.View.size(), 4, "there are four perspectives")
	eq(ChaseCamera.VIEW_NAMES.size(), 4, "each has a name")
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	eq(scene.cameras.size(), 1, "single player: one camera")
	var cam := scene.cameras[0]
	eq(cam.view, ChaseCamera.View.FAR, "a race starts in the previous view (perspective 4)")
	var order: Array[int] = []
	for i in 5:
		order.append(int(cam.cycle()))
	eq(order, [0, 1, 2, 3, 0] as Array[int], "RB switches 1, 2, 3, 4 and back to 1")
	eq(int(ChaseCamera.View.DRAGON), 0, "perspective 1 is the dragon view")
	eq(int(ChaseCamera.View.RIDER), 1, "perspective 2 is the rider view")
	eq(int(ChaseCamera.View.CLOSE), 2, "perspective 3 is close behind")
	eq(int(ChaseCamera.View.FAR), 3, "perspective 4 is further behind")


func test_where_the_camera_sits() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	start_race(scene)
	_settle(1.0)
	var cam := scene.cameras[0]
	var r := scene.racers[0]
	var fwd := r.forward()
	var along := {}
	var dist := {}
	var height := {}
	for v in ChaseCamera.View.size():
		cam.set_view(v as ChaseCamera.View)
		var want := cam.wanted()
		var rel := want[0] - r.global_position
		along[v] = rel.dot(fwd)
		dist[v] = rel.length()
		height[v] = rel.y
		ok((want[1] - want[0]).normalized().dot(fwd) > 0.9, "%s: the camera looks ahead in the direction of flight" % ChaseCamera.VIEW_NAMES[v])
	# 1: as the dragon - at the very front, in front of the head.
	ok(along[0] > 3.0, "dragon view: the camera sits at the front of the dragon, at its snout")
	ok(along[0] > (r.visual.head.global_position - r.global_position).dot(fwd), "dragon view: in front of the head joint, so the own dragon is not in the way")
	# 2: on the dragon - on its back, above it, seeing only a little of it.
	ok(absf(along[1]) < 2.5 and height[1] > 1.0, "rider view: the camera sits on the dragon's back")
	ok(along[1] < along[0] - 2.0, "rider view: behind the head, so neck and head are in the picture")
	# 3: close behind, the whole dragon visible.
	ok(along[2] < -6.0 and dist[2] < 14.0, "close view: behind the dragon and fairly close")
	ok(dist[2] > 8.0, "close view: far enough to see the whole dragon")
	# 4: as before, further away.
	ok(dist[3] > dist[2] + 5.0, "far view: clearly further behind than the close view")
	near(dist[3], Vector3(0.0, 5.6, 18.0).length(), 0.5, "far view: the same distance as before this version")


func test_camera_follows_in_every_view() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	start_race(scene)
	var cam := scene.cameras[0]
	var bad := 0
	for v in ChaseCamera.View.size():
		cam.set_view(v as ChaseCamera.View)
		_settle(1.5)
		var want := cam.wanted()
		var allowed := 0.6 if cam.on_dragon() else 6.0
		if cam.global_position.distance_to(want[0]) > allowed:
			bad += 1
		if not is_finite(cam.global_position.x) or not is_finite(cam.fov) or cam.fov < 50.0 or cam.fov > 120.0:
			bad += 1
	eq(bad, 0, "in every view the camera stays with the flying dragon")
	ok(ChaseCamera.BASE_FOV[ChaseCamera.View.DRAGON] > ChaseCamera.BASE_FOV[ChaseCamera.View.FAR], "on the dragon the field of view is wider")


func test_own_rider_is_hidden_on_the_dragon() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	var cam := scene.cameras[0]
	var layer := Racer.rider_layer(scene.racers[0].index)
	var other := Racer.rider_layer(scene.racers[1].index)
	ok(layer != other, "each rider has a render layer of her own")
	cam.set_view(ChaseCamera.View.RIDER)
	eq(cam.cull_mask & layer, 0, "rider view: the own rider is not drawn (the camera sits in her head)")
	ok(cam.cull_mask & other != 0, "but the rider of the other dragon is")
	cam.set_view(ChaseCamera.View.DRAGON)
	eq(cam.cull_mask & layer, 0, "dragon view: the own rider is not drawn either")
	cam.set_view(ChaseCamera.View.CLOSE)
	ok(cam.cull_mask & layer != 0, "from behind the own rider is visible")
	cam.set_view(ChaseCamera.View.FAR)
	ok(cam.cull_mask & layer != 0, "also from further behind")


# ---------------------------------------------------------------- switching

func test_which_button_belongs_to_which_player() -> void:
	Players.slots = [
		{"kind": Players.Kind.JOYPAD, "device": 7, "also_keys": false},
		{"kind": Players.Kind.JOYPAD, "device": 9, "also_keys": false},
	]
	eq(Players.view_player(_button(7, JOY_BUTTON_RIGHT_SHOULDER)), 0, "RB on the first controller: player 1")
	eq(Players.view_player(_button(9, JOY_BUTTON_RIGHT_SHOULDER)), 1, "RB on the second controller: player 2")
	eq(Players.view_player(_button(3, JOY_BUTTON_RIGHT_SHOULDER)), -1, "RB on an unassigned controller: nobody")
	eq(Players.view_player(_button(7, JOY_BUTTON_LEFT_SHOULDER)), -1, "LB does not switch the view")
	eq(Players.view_player(_button(7, JOY_BUTTON_A)), -1, "A does not switch the view")
	var released := _button(7, JOY_BUTTON_RIGHT_SHOULDER)
	released.pressed = false
	eq(Players.view_player(released), -1, "releasing RB does nothing")
	Players.slots = [
		{"kind": Players.Kind.KEYS_A, "device": -1, "also_keys": false},
		{"kind": Players.Kind.KEYS_B, "device": -1, "also_keys": false},
	]
	eq(Players.view_player(_key(KEY_C)), 0, "keyboard: C for player 1")
	eq(Players.view_player(_key(KEY_PAGEDOWN)), 1, "keyboard: Page Down for player 2")
	eq(Players.view_player(_key(KEY_W)), -1, "other keys do nothing")
	Players.slots = [{"kind": Players.Kind.JOYPAD, "device": 7, "also_keys": true}]
	eq(Players.view_player(_key(KEY_C)), 0, "single player with controller: the keyboard works in addition")


func test_rb_switches_the_view_in_the_race() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	Players.slots = [{"kind": Players.Kind.JOYPAD, "device": 7, "also_keys": true}]
	var messages: Array[String] = []
	scene.racers[0].message.connect(func(text: String, _s: float, _c: Color) -> void: messages.append(text))
	var cam := scene.cameras[0]
	scene._unhandled_input(_button(7, JOY_BUTTON_RIGHT_SHOULDER))
	eq(cam.view, ChaseCamera.View.DRAGON, "RB during the countdown already switches to perspective 1")
	start_race(scene)
	scene._unhandled_input(_button(7, JOY_BUTTON_RIGHT_SHOULDER))
	eq(cam.view, ChaseCamera.View.RIDER, "RB in the race: perspective 2")
	scene._unhandled_input(_key(KEY_C))
	eq(cam.view, ChaseCamera.View.CLOSE, "the key C does the same: perspective 3")
	scene._unhandled_input(_button(7, JOY_BUTTON_A))
	eq(cam.view, ChaseCamera.View.CLOSE, "other buttons leave the view alone")
	eq(messages.size(), 3, "every switch is announced briefly in the HUD")
	ok(messages[2].contains(ChaseCamera.VIEW_NAMES[ChaseCamera.View.CLOSE]), "with the name of the perspective")
	eq(int(Save.setting("view_p1", -1)), int(ChaseCamera.View.CLOSE), "the choice is saved")


func test_each_player_has_their_own_view_in_split_screen() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, false)
	eq(scene.cameras.size(), 2, "two players: two cameras")
	Players.slots = [
		{"kind": Players.Kind.JOYPAD, "device": 7, "also_keys": false},
		{"kind": Players.Kind.JOYPAD, "device": 9, "also_keys": false},
	]
	scene._unhandled_input(_button(9, JOY_BUTTON_RIGHT_SHOULDER))
	eq(scene.cameras[0].view, ChaseCamera.View.FAR, "player 2 pressing RB leaves player 1's view alone")
	eq(scene.cameras[1].view, ChaseCamera.View.DRAGON, "and switches their own")
	scene._unhandled_input(_button(7, JOY_BUTTON_RIGHT_SHOULDER))
	scene._unhandled_input(_button(7, JOY_BUTTON_RIGHT_SHOULDER))
	eq(scene.cameras[0].view, ChaseCamera.View.RIDER, "player 1 switches their own view")
	eq(scene.cameras[1].view, ChaseCamera.View.DRAGON, "player 2's view stays")
	# Each half keeps showing only its own ring highlight.
	ok(scene.cameras[0].base_mask != scene.cameras[1].base_mask, "the two halves still differ in what they show")
	eq(int(Save.setting("view_p2", -1)), int(ChaseCamera.View.DRAGON), "the choice of player 2 is saved separately")


func test_view_is_remembered_and_works_in_training() -> void:
	scene = make_race(&"scifi", 0, Game.Mode.TRAINING, false)
	eq(scene.cameras.size(), 1, "training has a camera too")
	scene.cycle_view(0)
	scene.cycle_view(0)
	eq(scene.cameras[0].view, ChaseCamera.View.RIDER, "the view can be switched in training")
	free_scene(scene)
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	eq(scene.cameras[0].view, ChaseCamera.View.RIDER, "the next race starts in the view used last")
	free_scene(scene)
	Game.opts["view"] = "3"
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, true)
	eq(scene.cameras[0].view, ChaseCamera.View.CLOSE, "test option --view=3 starts in perspective 3")
	scene.cycle_view(5)
	eq(scene.cameras[0].view, ChaseCamera.View.CLOSE, "an unknown camera number is ignored")
