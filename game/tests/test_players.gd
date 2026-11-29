extends TestSuite
## Input: device assignment, menu buttons of the controller, stick per player.


func after_each() -> void:
	Players.assign(1)


func test_menu_buttons_on_controller() -> void:
	# Bug from version 1.1: the A button did not work in the menus.
	var a := InputEventJoypadButton.new()
	a.device = -1
	a.button_index = JOY_BUTTON_A
	ok(InputMap.action_has_event("ui_accept", a), "A button confirms in the menu")
	var b := InputEventJoypadButton.new()
	b.device = -1
	b.button_index = JOY_BUTTON_B
	ok(InputMap.action_has_event("ui_cancel", b), "B button goes back in the menu")
	# A press of A on controller 1 counts as "ui_accept".
	var press := InputEventJoypadButton.new()
	press.device = 0
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	ok(press.is_action_pressed("ui_accept"), "pressing A triggers ui_accept")


func test_assign() -> void:
	Players.assign(1)
	eq(Players.slots.size(), 1, "one player, one device")
	Players.assign(2)
	eq(Players.slots.size(), 2, "two players, two devices")
	var pads := Input.get_connected_joypads().size()
	for i in 2:
		var kind: int = Players.slots[i]["kind"]
		if i < pads:
			eq(kind, Players.Kind.JOYPAD, "player %d gets a controller" % (i + 1))
		else:
			ok(kind == Players.Kind.KEYS_A or kind == Players.Kind.KEYS_B, "player %d gets the keyboard" % (i + 1))
		ok(Players.device_label(i).length() > 3, "device of player %d has a name" % (i + 1))
	if pads == 0:
		ok(Players.slots[0]["kind"] != Players.slots[1]["kind"], "two different keyboard layouts")
	eq(Players.device_label(5), "-", "unknown player")


func test_no_input_means_no_steering() -> void:
	Players.assign(2)
	if Input.get_connected_joypads().is_empty():
		eq(Players.steer(0), Vector2.ZERO, "no input, no steering")
		near(Players.throttle(0), 0.0, 0.0001, "no input, no throttle")
		near(Players.brake(1), 0.0, 0.0001, "no input, no brake")
	eq(Players.steer(7), Vector2.ZERO, "unknown player does not steer")
	near(Players.throttle(7), 0.0, 0.0001, "unknown player gives no throttle")


func test_invert_per_player() -> void:
	Players.set_invert(0, false)
	Players.set_invert(1, true)
	eq(Players.invert[0], false, "player 1 not inverted")
	eq(Players.invert[1], true, "player 2 inverted")
	# Use the VR state as the input source to check the inversion.
	Players.assign(2)
	Players.xr_state = {"steer": Vector2(0.0, 1.0)}
	if Input.get_connected_joypads().is_empty():
		Players.use_xr(0)
		near(Players.steer(0).y, 1.0, 0.001, "player 1: stick up = climb")
		Players.use_xr(1)
		near(Players.steer(1).y, -1.0, 0.001, "player 2: stick up = descend")
	Players.xr_state = {}
	Players.set_invert(1, false)
	eq(Players.invert[1], false, "reset")


func test_human_pilot_reads_player() -> void:
	var p := HumanPilot.new(1)
	eq(p.player, 1, "pilot belongs to player 2")
	ok(p.steer() is Vector2, "pilot returns a steering value")
