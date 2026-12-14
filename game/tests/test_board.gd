extends TestSuite
## The board of the best results: kept in the save file, shown in the main menu.

var menu: MainMenu


func after_each() -> void:
	if menu != null:
		remove_child(menu)
		menu.free()
		menu = null
	Game.opts.erase("page")
	Game.mode = Game.Mode.SINGLE
	Game.free_flight = false
	Game.training_players = 1
	Game.track_id = &"medieval"
	Players.assign(1)


func _reloaded() -> Node:
	var copy: Node = load("res://scripts/core/save.gd").new()
	copy.path = Save.path
	copy.load_file()
	return copy


func _values(track: StringName, kind: String) -> Array:
	var list: Array = []
	for entry: Dictionary in Save.board(track, kind):
		list.append(entry["value"])
	return list


func test_race_times_are_kept_best_first() -> void:
	var track := &"board_race"
	eq(Save.board(track, Save.RACE).size(), 0, "no times yet")
	for seconds: float in [90.0, 84.0, 95.0, 70.5]:
		Save.submit_time(track, seconds, &"ember")
	eq(_values(track, Save.RACE), [70.5, 84.0, 90.0, 95.0], "the times are in order, the fastest first")
	near(Save.best_time(track), 70.5, 0.001, "the best time is the first of the board")
	var entry: Dictionary = Save.board(track, Save.RACE)[0]
	eq(entry["dragon"], "ember", "the dragon is kept with it")
	eq(entry["date"], Time.get_date_string_from_system(), "and the day")


func test_the_board_keeps_five_results() -> void:
	var track := &"board_five"
	for seconds: float in [60.0, 61.0, 62.0, 63.0, 64.0, 65.0]:
		Save.submit_time(track, seconds)
	eq(_values(track, Save.RACE), [60.0, 61.0, 62.0, 63.0, 64.0], "the sixth time does not get onto the board")
	ok(not Save.submit_time(track, 62.5), "a time in the middle is not a best time")
	eq(_values(track, Save.RACE), [60.0, 61.0, 62.0, 62.5, 63.0], "but it pushes the slowest one off")
	ok(Save.submit_time(track, 59.0), "a faster time is a best time")
	eq(Save.board(track, Save.RACE).size(), Save.BOARD_SIZE, "never more than five")


func test_points_are_kept_highest_first() -> void:
	var track := &"board_points"
	eq(Save.best_points(track), 0, "no points yet")
	ok(Save.submit_points(track, 120, &"azur"), "the first result is a record")
	ok(not Save.submit_points(track, 80, &"ember"), "fewer points are not")
	ok(not Save.submit_points(track, 120, &"ember"), "the same points are not")
	ok(Save.submit_points(track, 200, &"ember"), "more points are a record")
	eq(_values(track, Save.HUNT), [200.0, 120.0, 120.0, 80.0], "the points are in order, the most first")
	eq(Save.board(track, Save.HUNT)[1]["dragon"], "azur", "of equal results the older one stays ahead")
	ok(not Save.submit_points(track, 0), "no points are not a result")
	eq(Save.board(track, Save.HUNT).size(), 4, "and do not get onto the board")
	eq(Save.best_points(track), 200, "the record of the track")
	eq(Save.board(track, Save.RACE).size(), 0, "points and times are two lists")


func test_the_board_survives_a_restart() -> void:
	var track := &"board_file"
	Save.submit_time(track, 77.0, &"ember")
	Save.submit_points(track, 150, &"azur")
	var copy := _reloaded()
	eq(copy.board(track, Save.RACE).size(), 1, "the time is in the file")
	near(float(copy.board(track, Save.RACE)[0]["value"]), 77.0, 0.001, "with its value")
	eq(copy.best_points(track), 150, "the points are in the file")
	eq(copy.board(track, Save.HUNT)[0]["dragon"], "azur", "with the dragon")
	copy.free()


func test_old_best_times_are_taken_over() -> void:
	var copy: Node = load("res://scripts/core/save.gd").new()
	copy.data = {"best": {"old_track": 88.25, "other": 0.0}, "settings": {}, "dragons": {}}
	copy._adopt_best_times()
	eq(copy.board(&"old_track", Save.RACE).size(), 1, "the best time of an older version is on the board")
	near(float(copy.board(&"old_track", Save.RACE)[0]["value"]), 88.25, 0.001, "with its time")
	eq(copy.board(&"old_track", Save.RACE)[0]["date"], "", "its day is not known")
	eq(copy.board(&"other", Save.RACE).size(), 0, "a track without a best time stays empty")
	copy._adopt_best_times()
	eq(copy.board(&"old_track", Save.RACE).size(), 1, "it is taken over only once")
	copy.free()


func test_trial_runs_do_not_write_the_board() -> void:
	var copy: Node = load("res://scripts/core/save.gd").new()
	copy.path = "user://dragoncheck_test_readonly.json"
	copy.read_only = true
	copy.submit_points(&"x", 50)
	copy.submit_time(&"x", 50.0)
	ok(not FileAccess.file_exists(copy.path), "a read-only run leaves no file")
	copy.free()


func test_days_are_written_the_german_way() -> void:
	eq(Save.format_date("2026-12-14"), "14.12.2026", "day, month, year")
	eq(Save.format_date(""), "", "no day")


func test_lines_of_the_board() -> void:
	var track := &"board_lines"
	Save.submit_time(track, 75.5, DragonRegistry.all()[0].id)
	Save.submit_points(track, 240, DragonRegistry.all()[1].id)
	var times := MainMenu.board_lines(track, Save.RACE)
	eq(times.size(), Save.BOARD_SIZE, "five lines")
	eq(times[0][0], "1.", "the rank")
	eq(times[0][1], "1:15.50", "the time")
	eq(times[0][2], DragonRegistry.all()[0].display_name, "the name of the dragon")
	eq(times[0][3], Save.format_date(Time.get_date_string_from_system()), "the day")
	eq(times[1], ["2.", "–", "", ""], "empty ranks show a dash")
	var points := MainMenu.board_lines(track, Save.HUNT)
	eq(points[0][1], "240", "the points")
	eq(points[0][2], DragonRegistry.all()[1].display_name, "and who won them")


func test_board_page_of_the_menu() -> void:
	Save.submit_points(&"medieval", 310, DragonRegistry.all()[0].id)
	menu = MainMenu.new()
	add_child(menu)
	ok(menu.menu._ids.has("board"), "the main menu has the row 'Bestenliste'")
	ok(not menu._board.visible, "the board is not shown in the main menu")
	menu.menu.select("board")
	menu.menu._unhandled_input(action("ui_accept"))
	eq(menu._page, "board", "page of the board")
	eq(menu.menu._ids, ["track", "back"] as Array[String], "rows: track, back")
	ok(menu._board.visible, "the board is shown")
	ok(not menu._preview.visible, "the track preview of the training is not")
	var texts := _texts()
	ok(texts.has(Tracks.by_id(Game.track_id).display_name), "the board names the track")
	ok(texts.has("310"), "it shows the points")
	ok(texts.has("Rennen · beste Zeiten") or texts.has("RENNEN · BESTE ZEITEN"), "a list of the race times")
	ok(texts.has("Freiflug · meiste Punkte") or texts.has("FREIFLUG · MEISTE PUNKTE"), "a list of the points")
	var before := Game.track_id
	menu.menu._unhandled_input(action("ui_right"))
	ok(Game.track_id != before, "left and right go through the tracks")
	ok(_texts().has(Tracks.by_id(Game.track_id).display_name), "the board follows")
	menu.menu._unhandled_input(action("ui_cancel"))
	eq(menu._page, "home", "B leads back")
	ok(not menu._board.visible, "the board is gone")


func _texts() -> Array[String]:
	var list: Array[String] = []
	for l in menu._board_box.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			list.append((l as Label).text)
	return list
