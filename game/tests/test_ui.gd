extends TestSuite
## User interface: menu list, main menu with all pages, wheel of fortune, overlays, map.

var menu: MainMenu


func before_each() -> void:
	Game.opts.erase("page")
	Game.opts.erase("menu")
	Game.mode = Game.Mode.SINGLE


func after_each() -> void:
	if menu != null:
		remove_child(menu)
		menu.free()
		menu = null
	Game.opts.erase("roulette-track")
	Game.mode = Game.Mode.SINGLE
	Game.free_flight = false
	Game.training_players = 1
	Game.track_id = &"medieval"
	Players.assign(1)


func _open_menu() -> void:
	menu = MainMenu.new()
	add_child(menu)


func _press(list: MenuList, name: String) -> void:
	list._unhandled_input(action(name))


func _ids(list: MenuList) -> Array[String]:
	return list._ids.duplicate()


# ---------------------------------------------------------------- Menu list

func test_menu_list_navigation() -> void:
	var list := MenuList.new()
	add_child(list)
	list.add_item("a", "Erstes")
	list.add_item("b", "Wert", true, "eins")
	list.add_item("c", "Drittes")
	eq(list.current_id(), "a", "first row selected")
	var got := {"moved": "", "chosen": "", "changed": "", "dir": 0, "cancelled": 0}
	list.moved.connect(func(id: String) -> void: got["moved"] = id)
	list.chosen.connect(func(id: String) -> void: got["chosen"] = id)
	list.changed.connect(func(id: String, d: int) -> void:
		got["changed"] = id
		got["dir"] = d)
	_press(list, "ui_down")
	eq(list.current_id(), "b", "down selects the next row")
	eq(got["moved"], "b", "moved is emitted")
	_press(list, "ui_left")
	eq([got["changed"], got["dir"]], ["b", -1], "left changes the value backwards")
	_press(list, "ui_right")
	eq(got["dir"], 1, "right changes the value forwards")
	_press(list, "ui_accept")
	eq(got["chosen"], "", "A on a value row does not confirm but cycles to the next value")
	_press(list, "ui_down")
	_press(list, "ui_accept")
	eq(got["chosen"], "c", "A confirms the row")
	_press(list, "ui_down")
	eq(list.current_id(), "a", "at the bottom it wraps around to the top")
	_press(list, "ui_up")
	eq(list.current_id(), "c", "at the top it wraps around to the bottom")
	# B/Esc is only intercepted when someone is listening
	_press(list, "ui_cancel")
	eq(got["cancelled"], 0, "without a listener nothing happens on B")
	list.cancelled.connect(func() -> void: got["cancelled"] += 1)
	_press(list, "ui_cancel")
	eq(got["cancelled"], 1, "B signals back")
	list.set_value("b", "zwei")
	list.select("b")
	ok(list._values[1].text.contains("zwei"), "value is shown")
	ok(list._values[1].text.contains("◀"), "the selected value row shows arrows")
	list.set_item_visible("c", false)
	_press(list, "ui_down")
	eq(list.current_id(), "a", "invisible rows are skipped")
	list.lock_time = 1.0
	_press(list, "ui_down")
	eq(list.current_id(), "a", "during the lock time nothing is accepted")
	list._process(1.1)
	_press(list, "ui_down")
	eq(list.current_id(), "b", "after the lock time it continues")
	list.clear_items()
	eq(list.current_id(), "", "cleared list has no selection")
	remove_child(list)
	list.free()


# ---------------------------------------------------------------- Main menu

func test_home_page() -> void:
	_open_menu()
	eq(_ids(menu.menu), ["race1", "race2", "training", "board", "settings", "quit"] as Array[String], "main menu: sections")
	ok(menu._info.text != "", "every row has an explanation")
	ok(not menu._preview.visible, "no track preview in the main menu")


func test_credits_are_shown() -> void:
	_open_menu()
	var found := false
	for l in menu.find_children("*", "Label", true, false):
		if (l as Label).text.contains("Berenike und Papi"):
			found = true
	ok(found, "'Produziert von Berenike und Papi' is shown in the menu")


func test_race_page_single() -> void:
	_open_menu()
	menu.menu.select("race1")
	_press(menu.menu, "ui_accept")
	eq(menu._page, "race1", "page race 1 player")
	eq(Game.mode, Game.Mode.SINGLE, "mode single player")
	eq(_ids(menu.menu), ["p1", "p2", "go", "back"] as Array[String], "rows: dragon, opponent, start, back")
	eq(menu.menu.current_id(), "go", "'Rennen starten' is preselected")
	# Switch dragons
	var got := {"focus": -2, "race": 0, "training": 0}
	menu.focus_changed.connect(func(i: int) -> void: got["focus"] = i)
	menu.race_requested.connect(func() -> void: got["race"] += 1)
	menu.training_requested.connect(func() -> void: got["training"] += 1)
	menu.menu.select("p1")
	var before := Game.dragon_ids[0]
	_press(menu.menu, "ui_right")
	ok(Game.dragon_ids[0] != before, "right selects another dragon")
	eq(got["focus"], DragonRegistry.index_of(Game.dragon_ids[0]), "the camera should follow the selected dragon")
	ok(menu._info.text.contains(DragonRegistry.by_id(Game.dragon_ids[0]).display_name), "description of the dragon")
	_press(menu.menu, "ui_left")
	eq(Game.dragon_ids[0], before, "left selects back")
	menu.menu.select("go")
	_press(menu.menu, "ui_accept")
	eq(got["race"], 1, "start signals: race (track is drawn)")
	eq(got["training"], 0, "no training")
	_press(menu.menu, "ui_cancel")
	eq(menu._page, "home", "B leads back to the main menu")
	eq(menu.menu.current_id(), "race1", "the previous row is selected again")


func test_race_page_two_players() -> void:
	_open_menu()
	menu._show_page("race2")
	eq(Game.mode, Game.Mode.TWO_PLAYER, "mode two players")
	eq(Players.slots.size(), 2, "two devices assigned")
	ok(menu._devices.text.contains("Spieler 1") and menu._devices.text.contains("Spieler 2"), "both devices are shown")
	menu.menu.select("back")
	_press(menu.menu, "ui_accept")
	eq(menu._page, "home", "Back leads to the main menu")


func test_training_page() -> void:
	_open_menu()
	menu._show_page("training")
	eq(Game.mode, Game.Mode.TRAINING, "mode training")
	eq(_ids(menu.menu), ["kind", "players", "p1", "p2", "track", "go", "back"] as Array[String], "rows: kind, players, dragons, track, start, back")
	ok(not menu.menu._rows[3].visible, "alone there is no row for a second dragon")
	ok(menu._preview.visible, "track preview visible")
	menu.menu.select("track")
	var seen := {}
	for i in Tracks.all().size():
		seen[Game.track_id] = true
		eq(menu._preview_name.text, Tracks.by_id(Game.track_id).display_name, "preview shows the selected track")
		_press(menu.menu, "ui_right")
	eq(seen.size(), Tracks.all().size(), "in training all tracks are selectable")
	var got := {"race": 0, "training": 0}
	menu.race_requested.connect(func() -> void: got["race"] += 1)
	menu.training_requested.connect(func() -> void: got["training"] += 1)
	menu.menu.select("go")
	_press(menu.menu, "ui_accept")
	eq([got["race"], got["training"]], [0, 1], "start signals: training without a draw")


func test_training_as_free_flight() -> void:
	_open_menu()
	menu._show_page("training")
	ok(not Game.free_flight, "the training starts as a race")
	ok(menu.menu._values[0].text.contains("Rennen"), "the row shows 'Rennen'")
	menu.menu.select("kind")
	_press(menu.menu, "ui_right")
	ok(Game.free_flight and Game.is_free_flight(), "right switches to free flight")
	ok(menu.menu._values[0].text.contains("Freiflug"), "the row shows 'Freiflug'")
	ok(menu._info.text.contains("Punkte"), "free flight is explained")
	eq(menu.menu._titles[5].text, "Freiflug starten", "the start row says what starts")
	ok(menu._preview_info.text.contains("Rekord"), "the preview shows the record instead of the best time")
	menu.menu.select("track")
	menu._refresh()
	var kinds := Targets.kinds_of(Game.track_id)
	ok(menu._info.text.contains(String(kinds[0]["name"])) and menu._info.text.contains(String(kinds[1]["name"])), "the track row names the flying objects of the world")
	var got := {"training": 0}
	menu.training_requested.connect(func() -> void: got["training"] += 1)
	menu.menu.select("go")
	_press(menu.menu, "ui_accept")
	eq(got["training"], 1, "the free flight starts like a training")
	menu.menu.select("kind")
	_press(menu.menu, "ui_left")
	ok(not Game.free_flight, "and back to the race")


func test_training_for_two_players() -> void:
	_open_menu()
	menu._show_page("training")
	eq(Game.player_count(), 1, "the training starts for one player")
	eq(Players.slots.size(), 1, "one device")
	menu.menu.select("players")
	_press(menu.menu, "ui_right")
	eq(Game.training_players, 2, "right switches to two players")
	eq(Game.player_count(), 2, "the game counts two players")
	eq(Players.slots.size(), 2, "two devices assigned")
	ok(menu.menu._rows[3].visible, "the row of the second dragon appears")
	eq(menu.menu._titles[2].text, "Spieler 1", "the first dragon row is now player 1")
	ok(menu._devices.text.contains("Spieler 2"), "both devices are shown")
	menu.menu.select("p2")
	var before := Game.dragon_ids[1]
	_press(menu.menu, "ui_right")
	ok(Game.dragon_ids[1] != before, "player 2 chooses a dragon")
	_press(menu.menu, "ui_left")
	menu.menu.select("players")
	_press(menu.menu, "ui_right")
	eq(Game.player_count(), 1, "and back to one player")
	ok(not menu.menu._rows[3].visible, "the second row is gone again")
	_press(menu.menu, "ui_cancel")
	eq(Players.slots.size(), 1, "the main menu needs one device")


func test_settings_page() -> void:
	_open_menu()
	menu._show_page("settings")
	eq(_ids(menu.menu), ["difficulty", "inv1", "inv2", "music", "graphics", "smooth", "hud", "licenses", "back"] as Array[String], "rows of the settings")
	var before := Game.difficulty
	menu.menu.select("difficulty")
	var names := {}
	for i in Game.DIFFICULTY_NAMES.size():
		names[Game.DIFFICULTY_NAMES[Game.difficulty]] = true
		ok(menu.menu._values[0].text.contains(Game.DIFFICULTY_NAMES[Game.difficulty]), "difficulty is shown")
		ok(menu._info.text.contains(Game.DIFFICULTY_NAMES[Game.difficulty]), "difficulty is explained")
		_press(menu.menu, "ui_right")
	eq(names.size(), Game.DIFFICULTY_NAMES.size(), "all difficulty levels are selectable")
	eq(Game.difficulty, before, "once all the way round leads back to the start")
	menu.menu.select("inv1")
	var inv := Players.invert.duplicate()
	_press(menu.menu, "ui_right")
	eq(Players.invert[0], not inv[0], "stick of player 1 toggled")
	eq(Players.invert[1], inv[1], "player 2 stays unchanged")
	ok(menu.menu._values[1].text.contains("sinken" if Players.invert[0] else "steigen"), "display of the stick of player 1")
	_press(menu.menu, "ui_right")
	menu.menu.select("inv2")
	_press(menu.menu, "ui_accept")
	eq(Players.invert[1], not inv[1], "stick of player 2 toggled")
	eq(Players.invert[0], inv[0], "player 1 stays unchanged")
	_press(menu.menu, "ui_accept")
	eq(Players.invert[1], inv[1], "and back again")
	ok(menu._devices.text.contains("Spieler 2"), "the settings show the controller assignment")


func test_licenses_page() -> void:
	_open_menu()
	menu._show_page("settings")
	menu.menu.select("licenses")
	menu._refresh()
	ok(menu._info.text.contains("Lizenzen"), "the entry is explained")
	ok(not menu._licenses.visible, "the license text is not shown in the settings")
	_press(menu.menu, "ui_accept")
	eq(menu._page, "licenses", "A on 'Lizenzen' opens the page")
	eq(menu._page_title.text, "LIZENZEN", "the page has its title")
	eq(_ids(menu.menu), ["back"] as Array[String], "the page only has the way back")
	ok(menu._licenses.visible, "the panel with the license text is shown")
	ok(not menu._preview.visible, "the track preview is not")
	var text := menu._license_text.text
	eq(text, Licenses.text(true), "it shows the complete text with German headings")
	ok(text.contains("VSCO 2: Community Edition") and text.contains("Versilian Studios"), "the recorded instruments are credited")
	ok(text.contains("Godot Engine") and text.contains("Permission is hereby granted"), "the license of the engine is shown in full")
	ok(text.contains("The FreeType Project") and text.contains("Lizenztexte"), "and the components built into it with their license texts")
	ok(menu._hint.text.contains("blättern"), "the hint explains how to scroll")
	# The text is far longer than the panel; up/down scrolls it.
	await get_tree().process_frame
	await get_tree().process_frame
	var bar := menu._license_text.get_v_scroll_bar()
	ok(menu._license_text.get_content_height() > 5000, "the text is long (%d pixels)" % menu._license_text.get_content_height())
	near(bar.value, 0.0, 0.001, "it starts at the top")
	near(menu.scroll_licenses(-50.0), 0.0, 0.001, "it cannot be scrolled above the top")
	ok(menu.scroll_licenses(300.0) > 250.0, "scrolling down moves the text")
	Input.action_press("ui_down")
	var before := bar.value
	menu._process(0.1)
	var slow := bar.value - before
	ok(slow > 20.0, "holding 'down' scrolls (%.0f pixels in a tenth of a second)" % slow)
	for i in 40:
		menu._process(0.1)
	before = bar.value
	menu._process(0.1)
	ok(bar.value - before > slow * 4.0, "holding it longer scrolls much faster")
	Input.action_release("ui_down")
	before = bar.value
	menu._process(0.1)
	near(bar.value, before, 0.001, "letting go stops the scrolling")
	near(menu.scroll_licenses(1.0e9), bar.max_value - bar.page, 1.0, "it stops at the end of the text")
	# Back leads to the settings, with 'Lizenzen' selected; opening it again starts at the top.
	_press(menu.menu, "ui_cancel")
	eq(menu._page, "settings", "B leads back to the settings")
	eq(menu.menu.current_id(), "licenses", "with 'Lizenzen' selected")
	ok(not menu._licenses.visible, "the text is hidden again")
	ok(menu._hint.text.contains("bestätigen"), "the hint is the usual one again")
	_press(menu.menu, "ui_accept")
	near(bar.value, 0.0, 0.001, "opened again, the text starts at the top")
	_press(menu.menu, "ui_accept")
	eq(menu._page, "settings", "A on 'Zurück' leads back as well")
	_press(menu.menu, "ui_cancel")
	eq(menu._page, "home", "and B once more to the start page")
	eq(menu.menu.current_id(), "settings", "with the settings selected")


func test_start_page_option() -> void:
	Game.opts["page"] = "settings"
	Game.opts["menu"] = "2"
	_open_menu()
	eq(menu._page, "settings", "--page selects the page")
	eq(menu.menu.current_id(), "inv2", "--menu selects the row")
	Game.opts.erase("page")
	Game.opts.erase("menu")


# ---------------------------------------------------------------- Wheel of fortune

func test_roulette_stops_on_drawn_track() -> void:
	for id: StringName in [Tracks.all()[0].id, Tracks.all()[Tracks.all().size() - 1].id, &"berlin"]:
		Game.opts["roulette-track"] = String(id)
		var wheel := TrackRoulette.new()
		add_child(wheel)
		eq(wheel._cards.size(), Tracks.all().size(), "one card per track")
		var result := {"id": &""}
		wheel.finished.connect(func(track: StringName) -> void: result["id"] = track)
		var lit := {}
		var t := 0.0
		while t < 30.0 and result["id"] == &"":
			wheel._process(0.05)
			lit[wheel._at] = true
			t += 0.05
		eq(result["id"], id, "the wheel stops on the drawn track")
		between(t, 3.0, 14.0, "the draw takes a few seconds")
		eq(lit.size(), Tracks.all().size(), "all tracks are highlighted one after another")
		ok(wheel._result.text.contains(Tracks.by_id(id).display_name), "the result is named")
		remove_child(wheel)
		wheel.free()


func test_roulette_draws_randomly() -> void:
	Game.opts.erase("roulette-track")
	var seen := {}
	for i in 60:
		var wheel := TrackRoulette.new()
		seen[wheel._target] = true
		wheel.free()
	ok(seen.size() >= 4, "without a preset different tracks are drawn (%d)" % seen.size())


# ---------------------------------------------------------------- Overlay, map, design

func test_overlay() -> void:
	var o := Overlay.new("Ergebnis")
	add_child(o)
	var line := o.add_line("Zeile", 30)
	eq(line.text, "Zeile", "text line")
	o.add_row("1.  Glut", "1:20.00", UiKit.TEXT, true)
	o.add_gap(10)
	var list := o.add_menu()
	list.add_item("again", "Nochmal")
	eq(o.menu, list, "menu is attached to the overlay")
	var got := {"n": 0}
	o.cancelled.connect(func() -> void: got["n"] += 1)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	o._unhandled_input(esc)
	eq(got["n"], 1, "Esc closes the overlay")
	remove_child(o)
	o.free()


func test_track_map() -> void:
	var map := TrackMap.new()
	map.size = Vector2(200, 120)
	add_child(map)
	map.set_outline(Tracks.by_id(&"berlin").outline(6))
	ok(map._max.x - map._min.x > 1500.0, "Berlin is a long course")
	var outside := 0
	for p in map._outline:
		var q := map._to_map(p)
		if q.x < 0.0 or q.x > 200.0 or q.y < 0.0 or q.y > 120.0:
			outside += 1
	eq(outside, 0, "the outline lies inside the map")
	var centre := map._to_map((map._min + map._max) * 0.5)
	near(centre.distance_to(Vector2(100, 60)), 0.0, 0.01, "the track is centred in the map")
	var east := map._to_map(Vector2(map._max.x, 0))
	var west := map._to_map(Vector2(map._min.x, 0))
	ok(east.x > west.x, "east is on the right")
	map.set_markers([{"pos": Vector2.ZERO, "color": Color.RED}] as Array[Dictionary])
	eq(map.markers.size(), 1, "marker set")
	remove_child(map)
	map.free()


func test_ui_kit() -> void:
	ok(UiKit.font(false) != null and UiKit.font(true) != null, "font exists")
	eq(UiKit.font(true), UiKit.font(true), "font is reused")
	var l := UiKit.label("Text", 30, UiKit.GOLD, true)
	eq(l.text, "Text", "label")
	ok(l.get_theme_constant("outline_size") >= 3, "label has an outline (readable on any background)")
	eq(UiKit.caption("runde").text, "RUNDE", "captions in capital letters")
	ok(UiKit.PANEL.a < 0.9 and UiKit.PANEL.a > 0.4, "panels are semi-transparent")
	var card := UiKit.card()
	ok(UiKit.is_leather(card), "a card is a panel of dragon leather, as the result banner")
	var leather := card.material as ShaderMaterial
	ok(leather.shader.resource_path.ends_with("panel.gdshader"), "drawn by the panel shader")
	ok(float(leather.get_shader_parameter("opacity")) > 0.7 and float(leather.get_shader_parameter("opacity")) < 1.0, "still letting a little of the game through")
	near(leather.get_shader_parameter("rich"), 1.0, 0.001, "with scales and gold lines")
	ok(card.get_theme_stylebox("panel").get_margin(SIDE_LEFT) >= 18.0, "the content keeps its distance from the border")
	var inset := UiKit.card(UiKit.PANEL_LIGHT, 14, 16)
	near((inset.material as ShaderMaterial).get_shader_parameter("rich"), 0.0, 0.001, "a card inside a card is a plain inset")
	inset.free()
	var line := UiKit.divider()
	ok(line is ResultBanner.Divider and line.custom_minimum_size.y > 0.0, "headings are followed by the gold line with the diamond of the banner")
	line.free()
	l.free()
	card.free()
