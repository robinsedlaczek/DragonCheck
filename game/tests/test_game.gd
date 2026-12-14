extends TestSuite
## Game state: modes, difficulty, scene changes between meadow and race.


func after_each() -> void:
	Game.close_current()
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Game.opts.erase("autopilot")
	Players.assign(1)


func test_modes() -> void:
	Game.mode = Game.Mode.SINGLE
	eq(Game.player_count(), 1, "single player: one player")
	Game.mode = Game.Mode.TWO_PLAYER
	eq(Game.player_count(), 2, "two-player mode: two players")
	Game.mode = Game.Mode.TRAINING
	Game.training_players = 1
	eq(Game.player_count(), 1, "training: one player")
	Game.training_players = 2
	eq(Game.player_count(), 2, "training for two: two players")
	Game.training_players = 1


func test_command_line_options_are_parsed() -> void:
	eq(Game.opts.get("test", ""), Game.opts.get("test", "x"), "options after -- are read")
	ok(Game.opts.has("test"), "--test is set")


func test_scene_changes() -> void:
	Game.show_meadow()
	ok(Game.current is MeadowScene, "show_meadow shows the dragon meadow")
	var meadow := Game.current
	Game.opts["autopilot"] = "1"
	Game.track_id = &"medieval"
	Game.start_race()
	ok(Game.current is RaceScene, "start_race shows the race")
	ok(not meadow.is_inside_tree(), "the meadow is no longer on screen")
	Game.show_meadow()
	ok(Game.current is MeadowScene, "and back to the meadow")
	ok(not get_tree().paused, "the game is running after the scene change")
	await get_tree().process_frame
	await get_tree().process_frame
	ok(Game.current.is_inside_tree(), "the meadow runs for two frames without errors")


func test_meadow_menu_starts_training_and_race() -> void:
	Game.show_meadow()
	var meadow := Game.current as MeadowScene
	ok(meadow._menu != null and meadow.world.dragons.size() >= 2, "meadow with menu and dragons")
	# Race: first the wheel of fortune
	meadow._on_race_requested()
	ok(not meadow._menu.visible, "the menu is hidden during the draw")
	var wheels := 0
	for c in meadow._ui.get_children():
		if c is TrackRoulette:
			wheels += 1
	eq(wheels, 1, "the wheel of fortune appears")
	Game.opts["autopilot"] = "1"
	meadow._on_track_drawn(&"scifi")
	ok(Game.current is RaceScene, "the race starts after the draw")
	eq((Game.current as RaceScene).def.id, &"scifi", "on the drawn track")
