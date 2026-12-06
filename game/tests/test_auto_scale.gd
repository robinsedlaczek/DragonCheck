extends TestSuite
## "Flüssiges Bild": the size of the 3D picture follows the frame rate (AutoScale), reaches the
## viewports (Gfx.auto_scale) and can be switched off in the settings.

var rule: AutoScale


func before_each() -> void:
	rule = AutoScale.new()


func after_each() -> void:
	Gfx.auto_scale = 1.0
	Game.auto_scale.scale = 1.0
	Game.auto_scale.reset()
	Game.smooth = true
	Save.data["settings"].erase("auto_scale")
	Gfx.set_level(Gfx.DEFAULT_LEVEL)


## Feeds frames of an even frame rate for some seconds. Returns how often the scale changed.
func _run(fps: float, seconds: float) -> int:
	var changes := 0
	var t := 0.0
	while t < seconds:
		if rule.feed(1.0 / fps):
			changes += 1
		t += 1.0 / fps
	return changes


## An invented machine: it reaches `full` frames per second at full size, the frame rate grows as
## the pixels shrink, and V-Sync holds it at `cap`. Returns the frame rate at the end.
func _machine(full: float, cap: float, seconds: float) -> float:
	var t := 0.0
	var fps := 0.0
	while t < seconds:
		fps = minf(full / (rule.scale * rule.scale), cap)
		rule.feed(1.0 / fps)
		t += 1.0 / fps
	return fps


func test_a_smooth_picture_is_left_alone() -> void:
	eq(_run(60.0, 30.0), 0, "60 frames per second change nothing")
	near(rule.scale, 1.0, 0.0001, "the picture stays at full size")
	eq(_run(56.0, 20.0), 0, "56 is not smooth enough to grow and not slow enough to shrink")
	eq(_run(144.0, 10.0), 0, "more than enough frames at full size change nothing either")
	near(rule.last_fps, 144.0, 1.0, "the rule knows the frame rate (%.1f)" % rule.last_fps)


func test_slow_frames_make_the_picture_smaller() -> void:
	eq(_run(40.0, 0.7), 0, "one slow half second is not enough")
	eq(_run(40.0, 0.5), 1, "after a second of slow frames the picture shrinks")
	near(rule.scale, sqrt(40.0 / 60.0), 0.01, "by the share that is missing: to %.0f %% of the width" % (rule.scale * 100.0))
	rule = AutoScale.new()
	_run(53.0, 1.2)
	between(rule.scale, 0.9, 0.97, "a little too slow: a small step (%.2f)" % rule.scale)
	rule = AutoScale.new()
	_run(10.0, 1.5)
	near(rule.scale, 0.8, 0.001, "far too slow: at most a fifth per step")
	_run(10.0, 60.0)
	near(rule.scale, AutoScale.MIN_SCALE, 0.0001, "never smaller than half the width")
	var shrinks := rule.shrinks
	_run(10.0, 5.0)
	eq(rule.shrinks, shrinks, "at the limit nothing more happens")


func test_a_slow_machine_becomes_smooth_and_stays_calm() -> void:
	# 38 fps at full size, as "Hoch" in Taubenstadt on the hot machine; V-Sync at 60.
	var fps := _machine(38.0, 60.0, 20.0)
	ok(fps >= AutoScale.LOW, "after a few seconds the picture is smooth (%.1f fps at %.0f %%)" % [fps, rule.scale * 100.0])
	between(rule.scale, 0.7, 0.86, "at about four fifths of the width")
	var changes_early := rule.shrinks + rule.growths
	ok(rule.shrinks <= 4, "in few steps (%d)" % rule.shrinks)
	fps = _machine(38.0, 60.0, 300.0)
	ok(fps >= AutoScale.LOW, "and it stays smooth")
	var changes := rule.shrinks + rule.growths - changes_early
	ok(changes <= 30, "in five minutes the size changes rarely (%d times): the trials get rarer" % changes)
	ok(rule.wait >= AutoScale.WAIT * 2.0, "a trial that was too much made the wait longer (%.0f s)" % rule.wait)


func test_the_picture_grows_back_when_there_is_room() -> void:
	_machine(38.0, 60.0, 20.0)
	ok(rule.scale < 0.9, "the picture is small (%.2f)" % rule.scale)
	# The machine cools down: 75 fps at full size, V-Sync at 60 - the room cannot be seen.
	var before := rule.scale
	_machine(75.0, 60.0, rule.wait + 0.7)
	near(rule.scale, before + AutoScale.TRIAL_STEP, 0.001, "under V-Sync it grows by a trial step")
	_machine(75.0, 60.0, 240.0)
	near(rule.scale, 1.0, 0.0001, "and step by step back to full size")
	near(rule.wait, AutoScale.WAIT, 0.001, "trials that hold shorten the wait again")
	# Without V-Sync the room is known and the picture grows faster.
	rule = AutoScale.new()
	rule.scale = 0.6
	_run(120.0, AutoScale.WAIT + 0.6)
	near(rule.scale, 0.66, 0.001, "without V-Sync it grows by a tenth at once")


func test_a_failed_trial_goes_back_and_waits_longer() -> void:
	rule.scale = 0.8
	_run(60.0, AutoScale.WAIT + 0.6)
	near(rule.scale, 0.84, 0.001, "after four smooth seconds a trial")
	eq(_run(50.0, 0.6), 1, "the trial was too much: back after the first slow half second")
	ok(rule.scale < 0.84, "the picture is smaller again (%.2f)" % rule.scale)
	near(rule.wait, AutoScale.WAIT * 2.0, 0.001, "the next trial waits twice as long")
	eq(_run(60.0, AutoScale.WAIT + 1.0), 0, "so four seconds are no longer enough")
	eq(_run(60.0, AutoScale.WAIT), 1, "eight are")


func test_hitches_and_loading_are_ignored() -> void:
	_run(60.0, 0.3)
	for i in 5:
		ok(not rule.feed(0.8), "a frame of 0.8 s is a hitch, not a slow machine")
	_run(60.0, 5.0)
	near(rule.scale, 1.0, 0.0001, "the picture stays at full size")
	ok(not rule.feed(0.0) and not rule.feed(-1.0), "nonsense is ignored")
	_run(40.0, 0.7)
	rule.reset()
	eq(_run(40.0, 0.7), 0, "after loading a scene the count begins again")
	rule.scale = 0.7
	rule.reset()
	near(rule.scale, 0.7, 0.0001, "the size itself is kept over a change of scene")


func test_the_size_reaches_the_pictures() -> void:
	var view := SubViewport.new()
	add_child(view)
	Gfx.set_level(0)
	Gfx.auto_scale = 1.0
	Gfx.apply_viewport(view, 1920.0 * 1080.0)
	near(view.scaling_3d_scale, Game.render_scale, 0.001, "full size as long as the picture is smooth")
	eq(view.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR, "and nothing is enlarged")
	Gfx.auto_scale = 0.8
	Gfx.apply_viewport(view, 1920.0 * 1080.0)
	near(view.scaling_3d_scale, Game.render_scale * 0.8, 0.001, "the smaller size is set")
	eq(view.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR, "and enlarged sharply")
	eq(view.msaa_3d, Viewport.MSAA_2X, "the edges stay smoothed")
	Gfx.set_level(1)
	Gfx.apply_viewport(view, 3840.0 * 2400.0)
	near(view.scaling_3d_scale, Game.render_scale * Gfx.upscale_factor(3840.0 * 2400.0) * 0.8, 0.001, "on a large screen both reductions multiply")
	eq(view.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR2, "with the enlarging of the level 'Hoch'")
	view.queue_free()


func test_switching_it_off_and_where_it_does_not_run() -> void:
	ok(not Game.auto_scale_active(), "in a test run without a screen the size is never adapted")
	ok(Game.smooth, "it is switched on by default")
	Game.auto_scale.scale = 0.7
	Game.apply_auto_scale()
	near(Gfx.auto_scale, 0.7, 0.0001, "the game hands the size to the graphics")
	Game.set_auto_scale(false)
	ok(not Game.smooth and not bool(Save.setting("auto_scale", true)), "switching off is remembered")
	near(Game.auto_scale.scale, 1.0, 0.0001, "the picture is back at full size at once")
	near(Gfx.auto_scale, 1.0, 0.0001, "also for the graphics")
	Game.set_auto_scale(true)
	ok(Game.smooth and bool(Save.setting("auto_scale", false)), "and switching on too")
