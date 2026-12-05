extends TestSuite
## The splash screen at the start of the game: its timeline, confirming it with a key, and when it is shown.

var _saved_opts: Dictionary


func before_each() -> void:
	_saved_opts = Game.opts.duplicate()


func after_each() -> void:
	Game.close_current()
	Game.opts = _saved_opts
	Game.vr_active = false
	Players.assign(1)


func _splash() -> SplashScreen:
	Game.show_splash()
	return Game.current as SplashScreen


func test_splash_says_that_the_meadow_is_loading() -> void:
	var splash := _splash()
	splash.set_time(SplashScreen.READY)
	eq(splash.prompt.text, "Drücke eine Taste", "the finished picture asks for a key")
	splash.show_loading()
	eq(splash.prompt.text, "Lädt …", "once confirmed, the same line says that the meadow is loading")
	near(splash.prompt.modulate.a, 1.0, 0.001, "fully visible")
	ok(not splash.is_processing(), "and the picture stands still")


func test_game_shows_the_splash_screen_and_then_the_meadow() -> void:
	var splash := _splash()
	ok(splash != null, "show_splash shows the splash screen")
	eq(Music.wanted, StringPieces.MEADOW, "the music of the meadow begins under it")
	ok(not splash.done, "it is running")
	splash.advance(SplashScreen.READY + 30.0)
	ok(not splash.done and Game.current == splash, "it does not end by itself: it waits for a key")
	near(splash.title.visible_ratio, 1.0, 0.001, "showing the finished picture")
	splash.confirm()
	ok(splash.done, "confirmed with a key it is over")
	ok(Game.current is MeadowScene, "and the dragon meadow is shown")
	eq(Music.wanted, StringPieces.MEADOW, "the music simply continues")


func test_timeline_ring_dragon_title() -> void:
	var splash := _splash()
	between(SplashScreen.READY, 4.0, 8.0, "the animation takes a few seconds")
	# The beginning: dark, nothing to see yet.
	splash.set_time(0.0)
	near(splash.veil.color.a, 1.0, 0.001, "it begins in the dark")
	eq(splash.veil.color.r, SplashScreen.NIGHT.r, "in the color the window opens with")
	ok(not splash.ring.visible and not splash.dragon.visible, "ring and dragon are not there yet")
	near(splash.title.modulate.a, 0.0, 0.001, "nor is the title")
	# The ring appears first.
	splash.set_time(SplashScreen.RING_TO)
	ok(splash.ring.visible, "then the ring is there")
	near(splash.ring.scale.x, 1.0, 0.001, "in full size")
	near(splash.veil.color.a, 0.0, 0.001, "the dark is gone")
	# The dragon comes out of the distance and flies through the ring towards the viewer.
	var camera_z := SplashScreen.CAMERA_POSITION.z
	splash.set_time(SplashScreen.FLIGHT_FROM + 0.1)
	ok(splash.dragon.visible, "the dragon appears")
	ok(splash.dragon.position.z > 40.0, "far behind the ring (%.0f m)" % splash.dragon.position.z)
	var middle := splash.dragon_position(SplashScreen.PASS)
	near(middle.distance_to(SplashScreen.RING_CENTER), 0.0, 0.001, "it passes exactly through the middle of the ring")
	splash.set_time(SplashScreen.PASS + 0.3)
	ok(splash.dragon.position.z < 0.0 and splash.dragon.position.z > camera_z, "then it is between ring and viewer")
	var forward := -splash.dragon.global_transform.basis.z
	ok(forward.z < -0.8, "flying towards the viewer, head first")
	var speed := splash.dragon_position(2.0).distance_to(splash.dragon_position(1.9)) / 0.1
	near(speed, SplashScreen.SPEED, 1.0, "at the flight speed of the game")
	var late := splash.dragon_position(SplashScreen.PASS + 0.7)
	ok(late.y > 3.0 and late.x < -3.0, "it rises and sweeps past, to the right of the viewer")
	ok(late.distance_to(SplashScreen.CAMERA_POSITION) > 4.0, "without flying into the camera")
	splash.set_time(SplashScreen.FLIGHT_TO)
	ok(not splash.dragon.visible, "then it is gone")
	# The second dragon follows through the same ring and leaves on the other side.
	var follow := SplashScreen.FOLLOW
	eq(splash.dragons.size(), 2, "both dragons of the game fly")
	between(follow, 0.25, 0.8, "the second follows closely")
	ok(splash.second.visible, "it is still there when the first is gone")
	splash.set_time(SplashScreen.FLIGHT_FROM + 0.1)
	ok(not splash.second.visible, "and appears a moment after the first")
	splash.set_time(SplashScreen.PASS)
	ok(splash.second.visible and splash.second.position.z > 10.0, "when the first passes the ring, the second is still behind it")
	near(splash.dragon_position(SplashScreen.PASS + follow, 1).distance_to(SplashScreen.RING_CENTER), 0.0, 0.001, "it passes through the middle of the ring too")
	var late_second := splash.dragon_position(SplashScreen.PASS + follow + 0.7, 1)
	ok(late_second.y > 3.0 and late_second.x > 3.0, "and sweeps past on the other side, to the left of the viewer")
	near(late_second.x, -late.x, 0.001, "mirrored")
	for i: int in 40:
		var t := SplashScreen.FLIGHT_FROM + i * 0.07
		ok(splash.dragon_position(t, 0).distance_to(splash.dragon_position(t, 1)) > 8.0, "the two never come close to each other (second %.2f)" % t)
	splash.set_time(SplashScreen.FLIGHT_TO + follow)
	ok(not splash.second.visible, "then it is gone as well")
	near(splash.ring_flare(SplashScreen.PASS + follow), 1.0, 0.001, "the ring flares again for the second dragon")
	# The ring flares as the dragon passes.
	near(splash.ring_flare(SplashScreen.PASS - 0.5), 0.0, 0.001, "before the dragon the ring glows quietly")
	near(splash.ring_flare(SplashScreen.PASS), 1.0, 0.001, "it flares when the dragon passes")
	ok(splash.ring_flare(SplashScreen.PASS + 1.1) < 0.5, "and calms down again")
	near(splash.ring_flare(SplashScreen.READY), 0.0, 0.001, "completely")
	splash.set_time(SplashScreen.PASS + 0.4)
	ok(splash.pulse.visible and splash.pulse.scale.x > 1.0, "a second ring spreads from it")
	# The title follows the dragon.
	ok(SplashScreen.TITLE_FROM > SplashScreen.PASS + SplashScreen.FOLLOW, "the title comes after both dragons have passed")
	splash.set_time((SplashScreen.TITLE_FROM + SplashScreen.TITLE_TO) * 0.5)
	between(splash.title.visible_ratio, 0.3, 0.7, "it appears letter by letter")
	near(splash.caption.modulate.a, 0.0, 0.001, "the small lines wait")
	splash.set_time(SplashScreen.LINES_TO + 0.2)
	eq(splash.title.text, "DragonCheck", "the title is the name of the game")
	near(splash.title.visible_ratio, 1.0, 0.001, "now complete")
	near(splash.title.modulate.a, 1.0, 0.001, "and fully visible")
	near(splash.line.size.x, SplashScreen.LINE_WIDTH, 0.5, "the line below it is drawn")
	near(splash.caption.modulate.a, 1.0, 0.001, "the caption is there")
	ok(splash.credit.modulate.a > 0.7, "and the credit")
	ok(not splash.pulse.visible, "the second ring has faded")
	# The request for a key comes last.
	splash.set_time(SplashScreen.LINES_TO)
	near(splash.prompt.modulate.a, 0.0, 0.001, "the request for a key is not there yet")
	ok(SplashScreen.READY > SplashScreen.LINES_TO, "it comes after everything else")
	splash.set_time(SplashScreen.READY)
	near(splash.prompt.modulate.a, 1.0, 0.001, "then it asks for a key")
	eq(splash.prompt.text, "Drücke eine Taste", "in German")
	var dimmest := 1.0
	for i: int in 60:
		var glow := splash.prompt_glow(SplashScreen.READY + i * 0.1)
		dimmest = minf(dimmest, glow)
		between(glow, 0.35, 1.0, "it breathes while it waits, always readable")
	ok(dimmest < 0.6, "noticeably (down to %.2f)" % dimmest)
	eq(splash.title.get_theme_color("font_color"), UiKit.GOLD, "the title has the gold of the menus")


func test_a_button_confirms_the_splash_screen() -> void:
	var splash := _splash()
	var count := [0]
	splash.finished.connect(func() -> void: count[0] += 1)
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	splash.set_time(SplashScreen.SKIP_AFTER * 0.5)
	splash._unhandled_input(press)
	ok(not splash.done, "in the very first moment a button does not skip it yet")
	splash.set_time(1.0)
	var release := InputEventJoypadButton.new()
	release.button_index = JOY_BUTTON_A
	release.pressed = false
	splash._unhandled_input(release)
	ok(not splash.done, "letting go of a button does nothing")
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	splash._unhandled_input(stick)
	ok(not splash.done, "nor does moving a stick")
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	splash._unhandled_input(f11)
	ok(not splash.done, "F11 only switches the window")
	splash._unhandled_input(press)
	ok(not splash.done, "a button during the animation does not end the screen")
	near(splash.time, SplashScreen.READY, 0.001, "it jumps to the finished picture")
	near(splash.prompt.modulate.a, 1.0, 0.001, "which asks for a key")
	splash._unhandled_input(release)
	ok(not splash.done, "letting go still does nothing")
	splash._unhandled_input(press)
	ok(splash.done, "a button on the finished picture confirms it")
	eq(count[0], 1, "the end is announced")
	ok(Game.current is MeadowScene, "and the meadow is shown")
	splash.finish()
	splash.advance(10.0)
	eq(count[0], 1, "only once")


func test_a_key_confirms_it_too() -> void:
	var splash := _splash()
	splash.set_time(SplashScreen.READY + 3.0)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	splash._unhandled_input(key)
	ok(splash.done and Game.current is MeadowScene, "any key confirms the finished picture")


func test_when_the_splash_screen_is_shown() -> void:
	Game.opts = {}
	ok(Game.wants_splash(), "a normal start shows it")
	Game.opts = {"windowed": "1", "hard": "1"}
	ok(Game.wants_splash(), "also in a window or with a chosen difficulty")
	Game.opts = {"no-splash": "1"}
	ok(not Game.wants_splash(), "--no-splash leaves it out")
	for helper: String in ["shot", "page", "menu", "press-a", "timescale", "autopilot"]:
		Game.opts = {helper: "1"}
		ok(not Game.wants_splash(), "a run with the test helper --%s starts without it" % helper)
	Game.opts = {"shot": "x.png", "splash": "3.0"}
	ok(Game.wants_splash(), "--splash shows it anyway")
	Game.opts = {}
	Game.vr_active = true
	ok(not Game.wants_splash(), "in VR there is none")
	Game.vr_active = false
	eq(ProjectSettings.get_setting("application/boot_splash/show_image"), false, "the engine shows no picture of its own before it")
	var boot: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	ok(boot.is_equal_approx(SplashScreen.NIGHT), "the window opens in the color the splash screen begins with")


func test_a_still_picture_for_screenshots() -> void:
	Game.opts = {"splash": "6.0"}
	var splash := _splash()
	near(splash.time, 6.0, 0.001, "--splash=<second> shows that moment")
	ok(not splash.is_processing(), "standing still")
	near(splash.title.visible_ratio, 1.0, 0.001, "with the title")
