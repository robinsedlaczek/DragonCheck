extends TestSuite
## Oberflaeche: Menueliste, Hauptmenue mit allen Seiten, Gluecksrad, Einblendungen, Karte.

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
	Game.track_id = &"medieval"
	Players.assign(1)


func _open_menu() -> void:
	menu = MainMenu.new()
	add_child(menu)


func _press(list: MenuList, name: String) -> void:
	list._unhandled_input(action(name))


func _ids(list: MenuList) -> Array[String]:
	return list._ids.duplicate()


# ---------------------------------------------------------------- Menueliste

func test_menu_list_navigation() -> void:
	var list := MenuList.new()
	add_child(list)
	list.add_item("a", "Erstes")
	list.add_item("b", "Wert", true, "eins")
	list.add_item("c", "Drittes")
	eq(list.current_id(), "a", "erste Zeile gewaehlt")
	var got := {"moved": "", "chosen": "", "changed": "", "dir": 0, "cancelled": 0}
	list.moved.connect(func(id: String) -> void: got["moved"] = id)
	list.chosen.connect(func(id: String) -> void: got["chosen"] = id)
	list.changed.connect(func(id: String, d: int) -> void:
		got["changed"] = id
		got["dir"] = d)
	_press(list, "ui_down")
	eq(list.current_id(), "b", "runter waehlt die naechste Zeile")
	eq(got["moved"], "b", "moved wird gemeldet")
	_press(list, "ui_left")
	eq([got["changed"], got["dir"]], ["b", -1], "links aendert den Wert rueckwaerts")
	_press(list, "ui_right")
	eq(got["dir"], 1, "rechts aendert den Wert vorwaerts")
	_press(list, "ui_accept")
	eq(got["chosen"], "", "A auf einer Wert-Zeile bestaetigt nicht, sondern schaltet weiter")
	_press(list, "ui_down")
	_press(list, "ui_accept")
	eq(got["chosen"], "c", "A bestaetigt die Zeile")
	_press(list, "ui_down")
	eq(list.current_id(), "a", "unten angekommen geht es oben weiter")
	_press(list, "ui_up")
	eq(list.current_id(), "c", "oben angekommen geht es unten weiter")
	# B/Esc wird nur abgefangen, wenn jemand zuhoert
	_press(list, "ui_cancel")
	eq(got["cancelled"], 0, "ohne Zuhoerer passiert bei B nichts")
	list.cancelled.connect(func() -> void: got["cancelled"] += 1)
	_press(list, "ui_cancel")
	eq(got["cancelled"], 1, "B meldet zurueck")
	list.set_value("b", "zwei")
	list.select("b")
	ok(list._values[1].text.contains("zwei"), "Wert wird angezeigt")
	ok(list._values[1].text.contains("◀"), "die gewaehlte Wert-Zeile zeigt Pfeile")
	list.set_item_visible("c", false)
	_press(list, "ui_down")
	eq(list.current_id(), "a", "unsichtbare Zeilen werden uebersprungen")
	list.lock_time = 1.0
	_press(list, "ui_down")
	eq(list.current_id(), "a", "waehrend der Sperrzeit wird nichts angenommen")
	list._process(1.1)
	_press(list, "ui_down")
	eq(list.current_id(), "b", "nach der Sperrzeit geht es weiter")
	list.clear_items()
	eq(list.current_id(), "", "geleerte Liste hat keine Auswahl")
	remove_child(list)
	list.free()


# ---------------------------------------------------------------- Hauptmenue

func test_home_page() -> void:
	_open_menu()
	eq(_ids(menu.menu), ["race1", "race2", "training", "settings", "quit"] as Array[String], "Hauptmenue: Bereiche")
	ok(menu._info.text != "", "zu jeder Zeile gibt es eine Erklaerung")
	ok(not menu._preview.visible, "keine Streckenvorschau im Hauptmenue")


func test_credits_are_shown() -> void:
	_open_menu()
	var found := false
	for l in menu.find_children("*", "Label", true, false):
		if (l as Label).text.contains("Berenike und Papi"):
			found = true
	ok(found, "'Produziert von Berenike und Papi' steht im Menue")


func test_race_page_single() -> void:
	_open_menu()
	menu.menu.select("race1")
	_press(menu.menu, "ui_accept")
	eq(menu._page, "race1", "Seite Rennen 1 Spieler")
	eq(Game.mode, Game.Mode.SINGLE, "Modus Einzelspiel")
	eq(_ids(menu.menu), ["p1", "p2", "go", "back"] as Array[String], "Zeilen: Drache, Gegner, Start, Zurueck")
	eq(menu.menu.current_id(), "go", "'Rennen starten' ist vorgewaehlt")
	# Drachen wechseln
	var got := {"focus": -2, "race": 0, "training": 0}
	menu.focus_changed.connect(func(i: int) -> void: got["focus"] = i)
	menu.race_requested.connect(func() -> void: got["race"] += 1)
	menu.training_requested.connect(func() -> void: got["training"] += 1)
	menu.menu.select("p1")
	var before := Game.dragon_ids[0]
	_press(menu.menu, "ui_right")
	ok(Game.dragon_ids[0] != before, "rechts waehlt einen anderen Drachen")
	eq(got["focus"], DragonRegistry.index_of(Game.dragon_ids[0]), "die Kamera soll dem gewaehlten Drachen folgen")
	ok(menu._info.text.contains(DragonRegistry.by_id(Game.dragon_ids[0]).display_name), "Beschreibung des Drachen")
	_press(menu.menu, "ui_left")
	eq(Game.dragon_ids[0], before, "links waehlt zurueck")
	menu.menu.select("go")
	_press(menu.menu, "ui_accept")
	eq(got["race"], 1, "Start meldet: Rennen (Strecke wird ausgelost)")
	eq(got["training"], 0, "kein Training")
	_press(menu.menu, "ui_cancel")
	eq(menu._page, "home", "B fuehrt zurueck ins Hauptmenue")
	eq(menu.menu.current_id(), "race1", "die vorige Zeile ist wieder gewaehlt")


func test_race_page_two_players() -> void:
	_open_menu()
	menu._show_page("race2")
	eq(Game.mode, Game.Mode.TWO_PLAYER, "Modus zu zweit")
	eq(Players.slots.size(), 2, "zwei Geraete zugeordnet")
	ok(menu._devices.text.contains("Spieler 1") and menu._devices.text.contains("Spieler 2"), "beide Geraete werden angezeigt")
	menu.menu.select("back")
	_press(menu.menu, "ui_accept")
	eq(menu._page, "home", "Zurueck fuehrt ins Hauptmenue")


func test_training_page() -> void:
	_open_menu()
	menu._show_page("training")
	eq(Game.mode, Game.Mode.TRAINING, "Modus Training")
	eq(_ids(menu.menu), ["p1", "track", "go", "back"] as Array[String], "Zeilen: Drache, Strecke, Start, Zurueck")
	ok(menu._preview.visible, "Streckenvorschau sichtbar")
	menu.menu.select("track")
	var seen := {}
	for i in Tracks.all().size():
		seen[Game.track_id] = true
		eq(menu._preview_name.text, Tracks.by_id(Game.track_id).display_name, "Vorschau zeigt die gewaehlte Strecke")
		_press(menu.menu, "ui_right")
	eq(seen.size(), Tracks.all().size(), "im Training sind alle Strecken waehlbar")
	var got := {"race": 0, "training": 0}
	menu.race_requested.connect(func() -> void: got["race"] += 1)
	menu.training_requested.connect(func() -> void: got["training"] += 1)
	menu.menu.select("go")
	_press(menu.menu, "ui_accept")
	eq([got["race"], got["training"]], [0, 1], "Start meldet: Training ohne Auslosung")


func test_settings_page() -> void:
	_open_menu()
	menu._show_page("settings")
	eq(_ids(menu.menu), ["difficulty", "inv1", "inv2", "back"] as Array[String], "Zeilen der Einstellungen")
	var before := Game.difficulty
	menu.menu.select("difficulty")
	var names := {}
	for i in Game.DIFFICULTY_NAMES.size():
		names[Game.DIFFICULTY_NAMES[Game.difficulty]] = true
		ok(menu.menu._values[0].text.contains(Game.DIFFICULTY_NAMES[Game.difficulty]), "Schwierigkeit wird angezeigt")
		ok(menu._info.text.contains(Game.DIFFICULTY_NAMES[Game.difficulty]), "Schwierigkeit wird erklaert")
		_press(menu.menu, "ui_right")
	eq(names.size(), Game.DIFFICULTY_NAMES.size(), "alle Schwierigkeitsgrade sind waehlbar")
	eq(Game.difficulty, before, "einmal rundherum fuehrt zum Anfang")
	menu.menu.select("inv1")
	var inv := Players.invert.duplicate()
	_press(menu.menu, "ui_right")
	eq(Players.invert[0], not inv[0], "Stick Spieler 1 umgeschaltet")
	eq(Players.invert[1], inv[1], "Spieler 2 bleibt unveraendert")
	ok(menu.menu._values[1].text.contains("sinken" if Players.invert[0] else "steigen"), "Anzeige Stick Spieler 1")
	_press(menu.menu, "ui_right")
	menu.menu.select("inv2")
	_press(menu.menu, "ui_accept")
	eq(Players.invert[1], not inv[1], "Stick Spieler 2 umgeschaltet")
	eq(Players.invert[0], inv[0], "Spieler 1 bleibt unveraendert")
	_press(menu.menu, "ui_accept")
	eq(Players.invert[1], inv[1], "und wieder zurueck")
	ok(menu._devices.text.contains("Spieler 2"), "die Einstellungen zeigen die Controller-Zuordnung")


func test_start_page_option() -> void:
	Game.opts["page"] = "settings"
	Game.opts["menu"] = "2"
	_open_menu()
	eq(menu._page, "settings", "--page waehlt die Seite")
	eq(menu.menu.current_id(), "inv2", "--menu waehlt die Zeile")
	Game.opts.erase("page")
	Game.opts.erase("menu")


# ---------------------------------------------------------------- Gluecksrad

func test_roulette_stops_on_drawn_track() -> void:
	for id: StringName in [Tracks.all()[0].id, Tracks.all()[Tracks.all().size() - 1].id, &"berlin"]:
		Game.opts["roulette-track"] = String(id)
		var wheel := TrackRoulette.new()
		add_child(wheel)
		eq(wheel._cards.size(), Tracks.all().size(), "eine Karte je Strecke")
		var result := {"id": &""}
		wheel.finished.connect(func(track: StringName) -> void: result["id"] = track)
		var lit := {}
		var t := 0.0
		while t < 30.0 and result["id"] == &"":
			wheel._process(0.05)
			lit[wheel._at] = true
			t += 0.05
		eq(result["id"], id, "das Rad bleibt auf der ausgelosten Strecke stehen")
		between(t, 3.0, 14.0, "das Auslosen dauert einige Sekunden")
		eq(lit.size(), Tracks.all().size(), "alle Strecken werden nacheinander hervorgehoben")
		ok(wheel._result.text.contains(Tracks.by_id(id).display_name), "das Ergebnis wird genannt")
		remove_child(wheel)
		wheel.free()


func test_roulette_draws_randomly() -> void:
	Game.opts.erase("roulette-track")
	var seen := {}
	for i in 60:
		var wheel := TrackRoulette.new()
		seen[wheel._target] = true
		wheel.free()
	ok(seen.size() >= 4, "ohne Vorgabe werden verschiedene Strecken ausgelost (%d)" % seen.size())


# ---------------------------------------------------------------- Einblendung, Karte, Design

func test_overlay() -> void:
	var o := Overlay.new("Ergebnis")
	add_child(o)
	var line := o.add_line("Zeile", 30)
	eq(line.text, "Zeile", "Textzeile")
	o.add_row("1.  Glut", "1:20.00", UiKit.TEXT, true)
	o.add_gap(10)
	var list := o.add_menu()
	list.add_item("again", "Nochmal")
	eq(o.menu, list, "Menue haengt in der Einblendung")
	var got := {"n": 0}
	o.cancelled.connect(func() -> void: got["n"] += 1)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	o._unhandled_input(esc)
	eq(got["n"], 1, "Esc schliesst die Einblendung")
	remove_child(o)
	o.free()


func test_track_map() -> void:
	var map := TrackMap.new()
	map.size = Vector2(200, 120)
	add_child(map)
	map.set_outline(Tracks.by_id(&"berlin").outline(6))
	ok(map._max.x - map._min.x > 1500.0, "Berlin ist ein langer Kurs")
	var outside := 0
	for p in map._outline:
		var q := map._to_map(p)
		if q.x < 0.0 or q.x > 200.0 or q.y < 0.0 or q.y > 120.0:
			outside += 1
	eq(outside, 0, "der Verlauf liegt innerhalb der Karte")
	var centre := map._to_map((map._min + map._max) * 0.5)
	near(centre.distance_to(Vector2(100, 60)), 0.0, 0.01, "die Strecke ist in der Karte zentriert")
	var east := map._to_map(Vector2(map._max.x, 0))
	var west := map._to_map(Vector2(map._min.x, 0))
	ok(east.x > west.x, "Osten liegt rechts")
	map.set_markers([{"pos": Vector2.ZERO, "color": Color.RED}] as Array[Dictionary])
	eq(map.markers.size(), 1, "Markierung gesetzt")
	remove_child(map)
	map.free()


func test_ui_kit() -> void:
	ok(UiKit.font(false) != null and UiKit.font(true) != null, "Schrift vorhanden")
	eq(UiKit.font(true), UiKit.font(true), "Schrift wird wiederverwendet")
	var l := UiKit.label("Text", 30, UiKit.GOLD, true)
	eq(l.text, "Text", "Beschriftung")
	ok(l.get_theme_constant("outline_size") >= 3, "Beschriftung hat einen Rand (lesbar auf jedem Hintergrund)")
	eq(UiKit.caption("runde").text, "RUNDE", "Ueberschriften in Grossbuchstaben")
	ok(UiKit.PANEL.a < 0.9 and UiKit.PANEL.a > 0.4, "Flaechen sind halbtransparent")
	var card := UiKit.card()
	ok(card.get_theme_stylebox("panel") is StyleBoxFlat, "Karte hat eine Flaeche")
	l.free()
	card.free()
