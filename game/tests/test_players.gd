extends TestSuite
## Eingabe: Zuordnung der Geraete, Menuetasten des Controllers, Stick je Spieler.


func after_each() -> void:
	Players.assign(1)


func test_menu_buttons_on_controller() -> void:
	# Fehler aus Version 1.1: die A-Taste funktionierte in den Menues nicht.
	var a := InputEventJoypadButton.new()
	a.device = -1
	a.button_index = JOY_BUTTON_A
	ok(InputMap.action_has_event("ui_accept", a), "A-Taste bestaetigt im Menue")
	var b := InputEventJoypadButton.new()
	b.device = -1
	b.button_index = JOY_BUTTON_B
	ok(InputMap.action_has_event("ui_cancel", b), "B-Taste geht im Menue zurueck")
	# Ein Druck auf A von Controller 1 gilt als "ui_accept".
	var press := InputEventJoypadButton.new()
	press.device = 0
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	ok(press.is_action_pressed("ui_accept"), "Druck auf A loest ui_accept aus")


func test_assign() -> void:
	Players.assign(1)
	eq(Players.slots.size(), 1, "ein Spieler, ein Geraet")
	Players.assign(2)
	eq(Players.slots.size(), 2, "zwei Spieler, zwei Geraete")
	var pads := Input.get_connected_joypads().size()
	for i in 2:
		var kind: int = Players.slots[i]["kind"]
		if i < pads:
			eq(kind, Players.Kind.JOYPAD, "Spieler %d bekommt einen Controller" % (i + 1))
		else:
			ok(kind == Players.Kind.KEYS_A or kind == Players.Kind.KEYS_B, "Spieler %d bekommt die Tastatur" % (i + 1))
		ok(Players.device_label(i).length() > 3, "Geraet von Spieler %d hat einen Namen" % (i + 1))
	if pads == 0:
		ok(Players.slots[0]["kind"] != Players.slots[1]["kind"], "zwei verschiedene Tastaturbelegungen")
	eq(Players.device_label(5), "-", "unbekannter Spieler")


func test_no_input_means_no_steering() -> void:
	Players.assign(2)
	if Input.get_connected_joypads().is_empty():
		eq(Players.steer(0), Vector2.ZERO, "ohne Eingabe keine Lenkung")
		near(Players.throttle(0), 0.0, 0.0001, "ohne Eingabe kein Gas")
		near(Players.brake(1), 0.0, 0.0001, "ohne Eingabe keine Bremse")
	eq(Players.steer(7), Vector2.ZERO, "unbekannter Spieler lenkt nicht")
	near(Players.throttle(7), 0.0, 0.0001, "unbekannter Spieler gibt kein Gas")


func test_invert_per_player() -> void:
	Players.set_invert(0, false)
	Players.set_invert(1, true)
	eq(Players.invert[0], false, "Spieler 1 nicht umgekehrt")
	eq(Players.invert[1], true, "Spieler 2 umgekehrt")
	# VR-Zustand als Eingabequelle nutzen, um die Umkehr zu pruefen.
	Players.assign(2)
	Players.xr_state = {"steer": Vector2(0.0, 1.0)}
	if Input.get_connected_joypads().is_empty():
		Players.use_xr(0)
		near(Players.steer(0).y, 1.0, 0.001, "Spieler 1: Stick hoch = steigen")
		Players.use_xr(1)
		near(Players.steer(1).y, -1.0, 0.001, "Spieler 2: Stick hoch = sinken")
	Players.xr_state = {}
	Players.set_invert(1, false)
	eq(Players.invert[1], false, "zurueckgestellt")


func test_human_pilot_reads_player() -> void:
	var p := HumanPilot.new(1)
	eq(p.player, 1, "Pilot gehoert zu Spieler 2")
	ok(p.steer() is Vector2, "Pilot liefert eine Lenkung")
