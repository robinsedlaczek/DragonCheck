extends Node
## Central game state and scene switching (meadow <-> race).

## SINGLE: race against the computer. TWO_PLAYER: race for two on a split screen.
## TRAINING: no computer dragon, track freely chosen; for one player or two (training_players),
## as a race or as a free flight (free_flight).
enum Mode { SINGLE, TWO_PLAYER, TRAINING }

const DIFFICULTY_NAMES := ["Einfach", "Normal", "Schwer"]
## Options that leave the start of the game as it is; with any other one (a test helper) the game
## starts without the splash screen.
const SPLASH_OPTIONS: Array[String] = ["splash", "windowed", "easy", "hard", "expert", "difficulty", "render-scale", "gfx", "gfx-pixels"]

var mode: Mode = Mode.SINGLE
## Training: how many players fly (1 or 2).
var training_players := 1
## Training: free flight (hunt for points within a fixed time) instead of a race.
var free_flight := false
## Chosen dragon per player slot. In single player, slot 2 flies along as the opponent.
var dragon_ids: Array[StringName] = [&"ember", &"azur"]
var track_id: StringName = &"medieval"
var vr_active := false
## 0 = "Einfach", 1 = "Normal" (bouncing off the rings, rings are mandatory),
## 2 = "Schwer" (like "Normal", plus the rings are alternately smaller and larger).
var difficulty := 0
## Size of the 3D image relative to the window (1 = full resolution). HUD and menus stay sharp.
var render_scale := 1.0
## Keeps the picture smooth by working out a smaller 3D picture when frames get slow (setting
## "Flüssiges Bild"). smooth = switched on by the player; the rule itself is AutoScale.
var smooth := true
## Setting "Erweiterte Anzeige": the HUD of a race also shows place, lap, time, speed and boost.
## Off: only the name of the dragon and the track miniature.
var hud_details := false
var auto_scale := AutoScale.new()
var _last_frame_usec := 0
## Command-line options (after "--"), e.g. --race=medieval --players=2 --shot=image.png
var opts: Dictionary = {}
var current: Node
var last_results: Array = []
## Whether a loading screen covers the building of a world (not in automatic runs; never in VR).
var loading_screens := true
## The loading screen shown right now, or null.
var loading: LoadingScreen
## How long the last change of scene took.
var last_load_seconds := 0.0

## A change of scene behind a loading screen is complete (the screen is gone).
signal loaded

var _host: Node
var _fade: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	loading_screens = DisplayServer.get_name() != "headless"
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	difficulty = clampi(int(Save.setting("difficulty", 0)), 0, DIFFICULTY_NAMES.size() - 1)
	# Test helpers: --easy, --hard (= "Normal"), --expert (= "Schwer") or --difficulty=0|1|2
	if opts.has("hard"):
		difficulty = 1
	if opts.has("expert"):
		difficulty = 2
	if opts.has("easy"):
		difficulty = 0
	if opts.has("difficulty"):
		difficulty = clampi(int(opts["difficulty"]), 0, DIFFICULTY_NAMES.size() - 1)
	# Test helper --no-life: the worlds stay without their moving background life.
	Life.enabled = not opts.has("no-life")
	if opts.has("shot"):
		# Test runs should not take the keyboard focus away from the user.
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	elif OS.has_feature("template") and not opts.has("windowed") and DisplayServer.get_name() != "headless":
		# The finished game (EXE) starts in fullscreen; F11 toggles, --windowed starts in a window.
		get_window().mode = Window.MODE_FULLSCREEN


func _input(_event: InputEvent) -> void:
	# Nothing can be triggered while a world is loading.
	if loading != null:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var win := get_window()
		win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func boot(host: Node) -> void:
	_host = host
	vr_active = VrRig.try_start(host)
	if opts.has("timescale"):
		Engine.time_scale = float(opts["timescale"])
	if opts.has("players") and int(opts["players"]) == 2 and not vr_active:
		mode = Mode.TWO_PLAYER
	if opts.has("training") or opts.has("free-flight"):
		# Test helpers: --training [--players=2] [--free-flight]
		training_players = 2 if mode == Mode.TWO_PLAYER else 1
		mode = Mode.TRAINING
		free_flight = opts.has("free-flight")
	if opts.has("p1"):
		dragon_ids[0] = StringName(opts["p1"])
	if opts.has("p2"):
		dragon_ids[1] = StringName(opts["p2"])
	if opts.has("render-scale"):
		set_render_scale(float(opts["render-scale"]))
	# Level of graphics: from the save file; --gfx=<level or steps> overrides it for this run.
	Gfx.allowed = not vr_active and RenderingServer.get_current_rendering_method() == "forward_plus"
	Gfx.set_level(int(Save.setting("graphics", Gfx.DEFAULT_LEVEL)))
	if opts.has("gfx-pixels"):
		Gfx.pixel_budget = maxf(float(opts["gfx-pixels"]), 10000.0)
	if opts.has("gfx") and not Gfx.set_from_text(String(opts["gfx"])):
		push_warning("Unknown --gfx=%s. Levels: standard, high, ultra. Steps: %s" % [opts["gfx"], ", ".join(Gfx.STEPS)])
	smooth = bool(Save.setting("auto_scale", true))
	hud_details = bool(Save.setting("hud_details", false))
	if opts.has("hud"):
		# Test helper --hud=full|plain
		hud_details = String(opts["hud"]) == "full"
	if opts.has("auto-scale"):
		# Test helper --auto-scale=on|off (on also in benchmark and screenshot runs)
		smooth = String(opts["auto-scale"]) != "off"
	loaded.connect(auto_scale.reset)
	apply_graphics()
	if opts.has("test"):
		# Automated tests (tools/run-tests.sh). The tests are not part of the finished EXE.
		var runner: Node = load("res://tests/test_runner.gd").new()
		host.add_child(runner)
		return
	if opts.has("dump-music"):
		# Writes the notes of the pieces as files for the rendering script (tools/render-music.sh).
		for path in StringPieces.dump(opts["dump-music"]):
			print("Music notes written: ", path)
		quit.call_deferred()
		return
	if opts.has("dump-licenses"):
		# Writes the license texts of the engine and the credits to a file (tools/write-licenses.sh).
		if Licenses.write(opts["dump-licenses"]):
			var n := Licenses.counts()
			print("License texts written: %s (%d components, %d license texts)" % [opts["dump-licenses"], n.x, n.y])
		else:
			push_error("cannot write %s" % opts["dump-licenses"])
		quit.call_deferred()
		return
	if opts.has("bench"):
		# Frame-rate benchmark (tools/run-benchmark.sh).
		var bench := Benchmark.new()
		host.add_child(bench)
		loading_screens = false
		bench.configure(opts)
		bench.run.call_deferred()
		return
	if opts.has("showcase"):
		_swap(Showcase.new())
	elif opts.has("loading"):
		# Test helper --loading[=<track id>]: the loading screen, standing still.
		var id: String = opts["loading"]
		loading = LoadingScreen.for_meadow() if id == "1" or id == "meadow" else LoadingScreen.for_track(StringName(id))
		add_child(loading)
	elif opts.has("race"):
		track_id = StringName(opts["race"])
		start_race()
	elif wants_splash():
		show_splash()
	else:
		show_meadow(false)
	if opts.has("shot"):
		_take_shots()
	if opts.has("press-a"):
		_press_a(float(opts["press-a"]))


func player_count() -> int:
	if mode == Mode.TRAINING:
		return 2 if training_players == 2 and not vr_active else 1
	return 2 if mode == Mode.TWO_PLAYER else 1


## Is the game that is chosen a free flight (points within a fixed time) and not a race?
func is_free_flight() -> bool:
	return free_flight and mode == Mode.TRAINING


## From "Normal" up: you bounce off the ring frame, skipped rings cost 100 m.
func ring_rules() -> bool:
	return difficulty >= 1


## "Schwer" only: the rings are alternately larger and smaller.
func varied_rings() -> bool:
	return difficulty >= 2


## Size of a ring relative to the normal size. The start ring (number 0) is large.
func ring_scale(gate_index: int) -> float:
	if not varied_rings():
		return 1.0
	return 1.25 if gate_index % 2 == 0 else 0.75


func set_difficulty(value: int) -> void:
	difficulty = clampi(value, 0, DIFFICULTY_NAMES.size() - 1)
	Save.set_setting("difficulty", difficulty)


## Is the size of the picture adapted to the frame rate right now? Not in VR, not without a
## screen, and not in runs that measure or photograph (unless --auto-scale=on asks for it).
func auto_scale_active() -> bool:
	if not smooth or vr_active or DisplayServer.get_name() == "headless":
		return false
	if (opts.has("bench") or opts.has("shot")) and not opts.has("auto-scale"):
		return false
	return true


## Switches "Flüssiges Bild" on or off and remembers it. Off: back to full size at once.
func set_hud_details(on: bool) -> void:
	hud_details = on
	Save.set_setting("hud_details", on)
	get_tree().call_group("hud", "set_details", on)


func set_auto_scale(on: bool) -> void:
	smooth = on
	Save.set_setting("auto_scale", on)
	if not on:
		auto_scale.scale = 1.0
		auto_scale.reset()
		apply_auto_scale()


## Gives the size chosen by AutoScale to the window and to the pictures of the split screen.
func apply_auto_scale() -> void:
	Gfx.auto_scale = auto_scale.scale
	if DisplayServer.get_name() == "headless":
		return
	Gfx.apply_viewport(get_tree().root, window_pixels())
	for view in get_tree().get_nodes_in_group("view3d"):
		if view is Viewport:
			Gfx.apply_viewport(view as Viewport, window_pixels())


func _process(_delta: float) -> void:
	# The real time of the frame, whatever the game speed.
	var now := Time.get_ticks_usec()
	var seconds := (now - _last_frame_usec) / 1000000.0
	_last_frame_usec = now
	if not auto_scale_active() or loading != null or get_tree().paused:
		return
	if auto_scale.feed(seconds):
		apply_auto_scale()
		if opts.has("auto-scale-log"):
			print("Picture size: %.0f %% (%.1f fps)" % [auto_scale.scale * 100.0, auto_scale.last_fps])


## Chooses the level of graphics and remembers it. It shows in the next scene that is loaded.
func set_graphics(value: int) -> void:
	Gfx.set_level(value)
	Save.set_setting("graphics", Gfx.level)
	apply_graphics()


## Applies the chosen graphics to the program and the window.
func apply_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Gfx.apply_global()
	Gfx.apply_viewport(get_tree().root, window_pixels())


## How many pixels the window has.
func window_pixels() -> float:
	var size := get_window().size
	return float(size.x) * float(size.y)


## Renders the 3D image smaller than the window and scales it up for display (saves GPU time).
func set_render_scale(value: float) -> void:
	render_scale = clampf(value, 0.25, 1.0)
	get_tree().root.scaling_3d_scale = render_scale
	apply_graphics()


## Whether the game opens with the splash screen: at every normal start, but not in VR and not in
## runs with test helpers (a screenshot, a chosen menu page ...). --splash shows it anyway,
## --no-splash leaves it out.
func wants_splash() -> bool:
	if opts.has("no-splash") or vr_active:
		return false
	if opts.has("splash"):
		return true
	for option: String in opts:
		if not SPLASH_OPTIONS.has(option):
			return false
	return true


## The splash screen; when it is confirmed with a key, it fades over to the dragon meadow. The music
## of the meadow begins under it.
func show_splash() -> void:
	get_tree().paused = false
	Players.assign(1)
	var splash := SplashScreen.new()
	_swap(splash)
	Music.play(StringPieces.MEADOW)
	splash.finished.connect(func() -> void:
		if uses_loading_screens():
			# Building the meadow takes a moment: the splash screen says so before it stands still.
			splash.show_loading()
			await _drawn(1)
		cross_fade(1.2)
		show_meadow(false))
	if opts.get("splash", "1") != "1":
		# Test helper --splash=<second>: the picture of that moment, standing still.
		splash.set_process(false)
		splash.set_process_unhandled_input(false)
		splash.set_time(float(opts["splash"]))


## Shows the dragon meadow. screen = behind a loading screen (if loading screens are in use).
func show_meadow(screen: bool = true) -> void:
	if screen and uses_loading_screens():
		_load(LoadingScreen.for_meadow, _enter_meadow)
	elif loading == null:
		_enter_meadow()


## Starts the race on the chosen track. screen = behind a loading screen.
func start_race(screen: bool = true) -> void:
	if screen and uses_loading_screens():
		_load(LoadingScreen.for_track.bind(track_id), _enter_race)
	elif loading == null:
		_enter_race()


func uses_loading_screens() -> bool:
	return loading_screens and not vr_active


## Changes the scene behind a loading screen: the screen fades in, the scene is built (the game
## stands still meanwhile), the first pictures of the new scene are drawn, the screen fades out.
## A second change while one is running is ignored.
func _load(make_screen: Callable, enter: Callable) -> void:
	if loading != null:
		return
	loading = make_screen.call()
	add_child(loading)
	loading.set_shown(0.0)
	await _fade_loading(1.0, LoadingScreen.FADE_IN)
	await _drawn(1)
	if _fade != null:
		_fade.queue_free()
		_fade = null
	enter.call()
	# The first pictures of a new scene stutter; they stay behind the screen.
	await _drawn(3)
	await _fade_loading(0.0, LoadingScreen.FADE_OUT)
	loading.queue_free()
	loading = null
	loaded.emit()


func _fade_loading(to: float, seconds: float) -> void:
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_method(loading.set_shown, loading.shown(), to, seconds)
	await tween.finished


## Waits until this many pictures were drawn.
func _drawn(count: int) -> void:
	for i in count:
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw


func _enter_meadow() -> void:
	get_tree().paused = false
	Players.assign(1)
	_swap(MeadowScene.new())
	Music.play(StringPieces.MEADOW)


func _enter_race() -> void:
	get_tree().paused = false
	Players.assign(player_count())
	if vr_active:
		Players.use_xr(0)
	# Quiet during the countdown; the piece of the track starts with the start signal.
	Music.stop(0.8)
	Music.prepare(ChipSongs.for_track(track_id))
	_swap(RaceScene.new())


## Layer for menus and HUDs. In VR mode it lies on a panel in the 3D world.
func ui_layer(owner_node: Node, layer: int = 1) -> Node:
	if vr_active and VrRig.instance != null:
		return VrRig.instance.ui_container(owner_node)
	var canvas := CanvasLayer.new()
	canvas.layer = layer
	owner_node.add_child(canvas)
	return canvas


func quit() -> void:
	Save.flush()
	get_tree().quit()


## Soft cross-fade: the picture shown right now stays on top of whatever comes next and fades out.
## Returns false if there is no picture to fade (headless, VR).
func cross_fade(seconds: float = 1.0) -> bool:
	if DisplayServer.get_name() == "headless" or vr_active:
		return false
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return false
	if _fade != null:
		_fade.queue_free()
	_fade = CanvasLayer.new()
	_fade.layer = 90
	add_child(_fade)
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(img)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.add_child(rect)
	var layer := _fade
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(rect, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
		if _fade == layer:
			_fade = null)
	return true


## Removes the running scene (for tests).
func close_current() -> void:
	if current != null:
		_host.remove_child(current)
		current.free()
		current = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().root.disable_3d = false


func _swap(scene: Node) -> void:
	if current != null:
		# Remove it from the tree first, so the old and new scene are never active at the same time.
		_host.remove_child(current)
		current.queue_free()
	Sfx.stop_wind()
	current = scene
	var from := Time.get_ticks_usec()
	_host.add_child(scene)
	last_load_seconds = float(Time.get_ticks_usec() - from) / 1e6


## Automatic screenshots for tests:
## --shot=<file> [--shot-delay=<s>] [--shots=<count>] [--shot-interval=<s>]
func _take_shots() -> void:
	var path: String = opts["shot"]
	var count := int(opts.get("shots", "1"))
	await get_tree().create_timer(float(opts.get("shot-delay", "3")), true, false, true).timeout
	for i in count:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var file := path if count == 1 else path.replace(".png", "_%d.png" % i)
		img.save_png(file)
		print("Screenshot: ", file, "  (", Engine.get_frames_per_second(), " fps, loaded in %.1f s)" % last_load_seconds)
		if i < count - 1:
			await get_tree().create_timer(float(opts.get("shot-interval", "5")), true, false, true).timeout
	quit()


## Test helper: after a delay, simulates a press of the A button of controller 1
## (--press-a=<seconds>). This way the menu controls can be checked without a human.
func _press_a(delay: float) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	for pressed: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = 0
		ev.button_index = JOY_BUTTON_A
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
	print("Test: A button pressed")
