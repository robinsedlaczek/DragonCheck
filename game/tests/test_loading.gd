extends TestSuite
## Loading screens: what they say, and how a change of scene runs behind one.


func after_each() -> void:
	if Game.loading != null:
		await Game.loaded
	Game.loading_screens = false
	Game.vr_active = false
	Game.close_current()
	Game.track_id = &"medieval"
	Players.assign(1)


func test_screen_names_what_is_loaded() -> void:
	for track: TrackDefinition in Tracks.all():
		var screen := LoadingScreen.for_track(track.id)
		eq(screen.title, track.display_name, "the screen for %s carries its name" % track.id)
		eq(screen.color, track.color, "and its color")
		eq(Array(screen.lines()), [track.theme.to_upper(), track.display_name, "Lädt …"], "lines of %s" % track.id)
		screen.free()
	var meadow := LoadingScreen.for_meadow()
	eq(meadow.title, "Drachenwiese", "the way home names the dragon meadow")
	meadow.free()


func test_screen_covers_and_fades() -> void:
	var screen := LoadingScreen.for_track(&"berlin")
	add_child(screen)
	eq(screen.layer, 95, "the screen lies above the game, the menus and the cross-fade")
	near(screen.shown(), 1.0, 0.001, "a new screen covers everything")
	screen.set_shown(0.25)
	near(screen.shown(), 0.25, 0.001, "it can be faded")
	screen.set_shown(7.0)
	near(screen.shown(), 1.0, 0.001, "never more than fully shown")
	var labels: Array[String] = []
	for node: Node in screen.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	eq(labels, ["HAUPTSTADT", "Berlin", "Lädt …"], "the texts are on the screen")
	screen.free()


func test_race_loads_behind_the_screen() -> void:
	Game.show_meadow()
	ok(Game.current is MeadowScene, "without loading screens the scene changes at once")
	Game.loading_screens = true
	Game.opts["autopilot"] = "1"
	Game.track_id = &"volcano"
	Game.start_race()
	ok(Game.loading != null, "the loading screen comes first")
	eq(Game.loading.title, "Vulkaninsel Feuerschlund", "it names the track")
	ok(Game.current is MeadowScene, "the old scene is still there while the screen fades in")
	# A second start and a way home while loading: ignored.
	var screen := Game.loading
	Game.start_race()
	Game.show_meadow()
	Game.show_meadow(false)
	ok(Game.loading == screen, "a second change while loading is ignored")
	ok(Game.current is MeadowScene, "also one without a screen")
	await Game.loaded
	ok(Game.current is RaceScene, "then the race is there")
	ok(Game.loading == null, "and the screen is gone")
	ok(Game.last_load_seconds > 0.0, "how long building took is known (%.2f s)" % Game.last_load_seconds)
	Game.opts.erase("autopilot")


func test_way_home_loads_behind_the_screen() -> void:
	Game.loading_screens = true
	Game.show_meadow()
	ok(Game.loading != null and Game.loading.title == "Drachenwiese", "the way home shows the screen of the meadow")
	get_tree().paused = true
	await Game.loaded
	ok(Game.current is MeadowScene, "the meadow is there")
	ok(not get_tree().paused, "entering the scene lifts the pause; the screen also runs while paused")


func test_no_screen_in_vr() -> void:
	Game.loading_screens = true
	Game.vr_active = true
	ok(not Game.uses_loading_screens(), "no loading screen in VR")
	Game.vr_active = false
	ok(Game.uses_loading_screens(), "otherwise yes")
