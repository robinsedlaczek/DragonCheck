extends TestSuite
## Spielstand: Bestzeiten, Einstellungen, eigene Datei im Testlauf.


## Liest die Datei des Spielstands frisch ein - wie nach einem Neustart des Spiels.
func _reloaded() -> Node:
	var copy: Node = load("res://scripts/core/save.gd").new()
	copy.path = Save.path
	copy.load_file()
	return copy


func test_uses_test_file() -> void:
	eq(Save.path, Save.TEST_PATH, "Tests schreiben nie in den echten Spielstand")
	ok(Save.path != Save.DEFAULT_PATH, "Testdatei ist nicht die Spieldatei")


func test_format_time() -> void:
	eq(Save.format_time(0.0), "--:--.--", "keine Zeit")
	eq(Save.format_time(-1.0), "--:--.--", "negative Zeit")
	eq(Save.format_time(75.5), "1:15.50", "1 Minute 15,5")
	eq(Save.format_time(9.04), "0:09.04", "unter 10 Sekunden")
	eq(Save.format_time(600.0), "10:00.00", "10 Minuten")


func test_best_times() -> void:
	var track := &"test_strecke"
	near(Save.best_time(track), 0.0, 0.0001, "noch keine Bestzeit")
	ok(Save.submit_time(track, 90.0), "erste Zeit ist Bestzeit")
	ok(not Save.submit_time(track, 95.0), "langsamere Zeit ist keine Bestzeit")
	ok(not Save.submit_time(track, 90.0), "gleiche Zeit ist keine Bestzeit")
	ok(Save.submit_time(track, 80.5), "schnellere Zeit ist Bestzeit")
	near(Save.best_time(track), 80.5, 0.0001, "Bestzeit gespeichert")
	var copy := _reloaded()
	near(copy.best_time(track), 80.5, 0.0001, "Bestzeit steht nach Neustart in der Datei")
	copy.free()


func test_settings_round_trip() -> void:
	eq(Save.setting("gibt_es_nicht", 7), 7, "Vorgabewert fuer unbekannte Einstellung")
	Save.set_setting("probe", "wert")
	eq(Save.setting("probe", ""), "wert", "Einstellung gesetzt")
	var copy := _reloaded()
	eq(copy.setting("probe", ""), "wert", "Einstellung steht nach Neustart in der Datei")
	copy.free()


func test_difficulty_and_stick_are_saved() -> void:
	var before := Game.difficulty
	Game.set_difficulty(1)
	Players.set_invert(0, true)
	Players.set_invert(1, true)
	var copy := _reloaded()
	eq(int(copy.setting("difficulty", -1)), 1, "Schwierigkeit gespeichert")
	eq(copy.setting("invert_p1", false), true, "Stick Spieler 1 gespeichert")
	eq(copy.setting("invert_p2", false), true, "Stick Spieler 2 gespeichert")
	copy.free()
	Players.set_invert(0, false)
	Players.set_invert(1, false)
	copy = _reloaded()
	eq(copy.setting("invert_p1", true), false, "Stick Spieler 1 zurueckgestellt")
	eq(copy.setting("invert_p2", true), false, "Stick Spieler 2 unabhaengig zurueckgestellt")
	copy.free()
	Game.set_difficulty(before)


func test_dragon_state() -> void:
	var st := Save.dragon_state(&"ember")
	ok(st.has("hunger") and st.has("thirst") and st.has("tiredness"), "Zustand eines Drachen hat alle Felder")
