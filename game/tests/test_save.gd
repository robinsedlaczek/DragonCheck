extends TestSuite
## Save file: best times, settings, separate file in the test run.


## Reads the save file afresh - as after a restart of the game.
func _reloaded() -> Node:
	var copy: Node = load("res://scripts/core/save.gd").new()
	copy.path = Save.path
	copy.load_file()
	return copy


func test_uses_test_file() -> void:
	eq(Save.path, Save.TEST_PATH, "tests never write to the real save file")
	ok(Save.path != Save.DEFAULT_PATH, "test file is not the game file")


func test_format_time() -> void:
	eq(Save.format_time(0.0), "--:--.--", "no time")
	eq(Save.format_time(-1.0), "--:--.--", "negative time")
	eq(Save.format_time(75.5), "1:15.50", "1 minute 15.5")
	eq(Save.format_time(9.04), "0:09.04", "under 10 seconds")
	eq(Save.format_time(600.0), "10:00.00", "10 minutes")


func test_best_times() -> void:
	var track := &"test_strecke"
	near(Save.best_time(track), 0.0, 0.0001, "no best time yet")
	ok(Save.submit_time(track, 90.0), "first time is a best time")
	ok(not Save.submit_time(track, 95.0), "slower time is not a best time")
	ok(not Save.submit_time(track, 90.0), "equal time is not a best time")
	ok(Save.submit_time(track, 80.5), "faster time is a best time")
	near(Save.best_time(track), 80.5, 0.0001, "best time saved")
	var copy := _reloaded()
	near(copy.best_time(track), 80.5, 0.0001, "best time is in the file after a restart")
	copy.free()


func test_settings_round_trip() -> void:
	eq(Save.setting("gibt_es_nicht", 7), 7, "default value for an unknown setting")
	Save.set_setting("probe", "wert")
	eq(Save.setting("probe", ""), "wert", "setting set")
	var copy := _reloaded()
	eq(copy.setting("probe", ""), "wert", "setting is in the file after a restart")
	copy.free()


func test_difficulty_and_stick_are_saved() -> void:
	var before := Game.difficulty
	Game.set_difficulty(1)
	Players.set_invert(0, true)
	Players.set_invert(1, true)
	var copy := _reloaded()
	eq(int(copy.setting("difficulty", -1)), 1, "difficulty saved")
	eq(copy.setting("invert_p1", false), true, "stick of player 1 saved")
	eq(copy.setting("invert_p2", false), true, "stick of player 2 saved")
	copy.free()
	Players.set_invert(0, false)
	Players.set_invert(1, false)
	copy = _reloaded()
	eq(copy.setting("invert_p1", true), false, "stick of player 1 reset")
	eq(copy.setting("invert_p2", true), false, "stick of player 2 reset independently")
	copy.free()
	Game.set_difficulty(before)


func test_dragon_state() -> void:
	var st := Save.dragon_state(&"ember")
	ok(st.has("hunger") and st.has("thirst") and st.has("tiredness"), "state of a dragon has all fields")
