extends TestSuite
## Spielzustand: Modi, Schwierigkeit, Szenenwechsel zwischen Wiese und Rennen.


func after_each() -> void:
	Game.close_current()
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Game.opts.erase("autopilot")
	Players.assign(1)


func test_modes() -> void:
	Game.mode = Game.Mode.SINGLE
	eq(Game.player_count(), 1, "Einzelspiel: ein Spieler")
	Game.mode = Game.Mode.TWO_PLAYER
	eq(Game.player_count(), 2, "zu zweit: zwei Spieler")
	Game.mode = Game.Mode.TRAINING
	eq(Game.player_count(), 1, "Training: ein Spieler")


func test_command_line_options_are_parsed() -> void:
	eq(Game.opts.get("test", ""), Game.opts.get("test", "x"), "Optionen nach -- werden gelesen")
	ok(Game.opts.has("test"), "--test ist gesetzt")


func test_scene_changes() -> void:
	Game.show_meadow()
	ok(Game.current is MeadowScene, "show_meadow zeigt die Drachenwiese")
	var meadow := Game.current
	Game.opts["autopilot"] = "1"
	Game.track_id = &"medieval"
	Game.start_race()
	ok(Game.current is RaceScene, "start_race zeigt das Rennen")
	ok(not meadow.is_inside_tree(), "die Wiese ist nicht mehr im Bild")
	Game.show_meadow()
	ok(Game.current is MeadowScene, "und zurueck zur Wiese")
	ok(not get_tree().paused, "nach dem Szenenwechsel laeuft das Spiel")
	await get_tree().process_frame
	await get_tree().process_frame
	ok(Game.current.is_inside_tree(), "die Wiese laeuft zwei Bilder lang ohne Fehler")


func test_meadow_menu_starts_training_and_race() -> void:
	Game.show_meadow()
	var meadow := Game.current as MeadowScene
	ok(meadow._menu != null and meadow.world.dragons.size() >= 2, "Wiese mit Menue und Drachen")
	# Rennen: erst das Gluecksrad
	meadow._on_race_requested()
	ok(not meadow._menu.visible, "beim Auslosen ist das Menue ausgeblendet")
	var wheels := 0
	for c in meadow._ui.get_children():
		if c is TrackRoulette:
			wheels += 1
	eq(wheels, 1, "das Gluecksrad erscheint")
	Game.opts["autopilot"] = "1"
	meadow._on_track_drawn(&"scifi")
	ok(Game.current is RaceScene, "nach dem Auslosen startet das Rennen")
	eq((Game.current as RaceScene).def.id, &"scifi", "auf der ausgelosten Strecke")
