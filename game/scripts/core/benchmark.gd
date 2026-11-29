class_name Benchmark
extends Node
## Messlauf fuer die Bildrate (tools/run-benchmark.sh, Start mit "-- --bench").
##
## Spielt nacheinander jede Strecke allein und zu zweit und die Drachenwiese ab, jeweils mit vollem und
## mit verkleinertem 3D-Bild. Je Szene: laden, auf den Rennstart warten, aufwaermen, dann die Dauer
## jedes einzelnen Bildes mitschreiben. Die Auswertung (Kennzahlen, Ampel, Bericht) macht BenchStats.
##
## Optionen:  --bench[=<Filter>]        nur Szenen, deren Kennung den Text enthaelt (z. B. pigeons, wiese)
##            --bench-seconds=<s>       Messdauer je Szene (Standard 30)
##            --bench-warmup=<s>        Aufwaermzeit je Szene (Standard 5)
##            --bench-quick             kurzer Lauf: 10 s messen, 3 s aufwaermen
##            --bench-scale=1,0.5       Groesse des 3D-Bilds je Durchgang
##            --bench-out=<Ordner>      Ordner fuer die Berichte
##            --windowed                im Fenster statt im Vollbild
##            --screen=<Nummer>         Bildschirm waehlen
## Esc bricht ab und schreibt den Bericht mit den bis dahin gemessenen Szenen.

signal finished(report: Dictionary)

var seconds := 30.0
var warmup := 5.0
var scales: Array[float] = [1.0, 0.5]
var filter := ""
var fullscreen := true
## Bei Rennen erst messen, wenn der Countdown vorbei ist.
var wait_for_start := true
var out_dir := ""
var quit_when_done := true
var show_progress := true
## Ergebnis des letzten Laufs und die geschriebenen Dateien.
var report: Dictionary = {}
var files: PackedStringArray = []

var _frames := PackedFloat64Array()
var _measuring := false
var _last_usec := 0
var _focus_lost := false
var _draw_calls := 0
var _primitives := 0
var _aborted := false
var _label: Label
var _headless := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_headless = DisplayServer.get_name() == "headless"


## Uebernimmt die Kommandozeilen-Optionen.
func configure(opts: Dictionary) -> void:
	var f := String(opts.get("bench", "1"))
	filter = "" if f == "1" else f
	if opts.has("bench-quick"):
		seconds = 10.0
		warmup = 3.0
	if opts.has("bench-seconds"):
		seconds = maxf(float(opts["bench-seconds"]), 0.1)
	if opts.has("bench-warmup"):
		warmup = maxf(float(opts["bench-warmup"]), 0.0)
	if opts.has("bench-scale"):
		scales.clear()
		for v in String(opts["bench-scale"]).split_floats(","):
			scales.append(clampf(v, 0.25, 1.0))
	if opts.has("bench-out"):
		out_dir = String(opts["bench-out"])
	fullscreen = not opts.has("windowed")


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _measuring:
		_frames.append((now - _last_usec) / 1000.0)
		if not _headless and not DisplayServer.window_is_focused():
			_focus_lost = true
		if _frames.size() % 20 == 0:
			_draw_calls = maxi(_draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			_primitives = maxi(_primitives, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	_last_usec = now


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_aborted = true
		get_viewport().set_input_as_handled()


## Fuehrt den ganzen Messlauf aus und liefert den Bericht.
func run() -> Dictionary:
	var saved_difficulty := Game.difficulty
	var saved_mode := Game.mode
	var saved_sound := Sfx.enabled
	Sfx.enabled = false
	Game.difficulty = 0
	_prepare_window()
	for i in 5:
		await get_tree().process_frame
	var pairs: Array = []
	for t in Tracks.all():
		pairs.append([t.id, t.display_name])
	var list := BenchStats.filter_scenarios(BenchStats.scenarios(pairs), filter)
	report = {
		"date": Time.get_datetime_string_from_system(false, true).substr(0, 16),
		"seconds": seconds, "warmup": warmup, "aborted": false,
		"env": _environment(), "runs": [],
	}
	print("Messlauf: %d Szenen, %d Durchgang/Durchgaenge, je %.0f s (+ %.0f s Aufwaermen). Esc bricht ab." % [
		list.size(), scales.size(), seconds, warmup])
	print("Grafikchip: %s   Fenster: %s   Strom: %s" % [report["env"]["gpu"], report["env"]["window"], report["env"]["power"]])
	if list.is_empty():
		print("Keine Szene passt zum Filter '%s'." % filter)
	var total := list.size() * scales.size()
	var number := 0
	for scale in scales:
		if _aborted:
			break
		Game.set_render_scale(scale)
		var win := _window_size()
		var results: Array = []
		var one := {"scale": scale, "window": [win.x, win.y],
			"render": [int(round(win.x * scale)), int(round(win.y * scale))], "results": results}
		report["runs"].append(one)
		print("")
		print(BenchStats.run_title(one))
		for sc in list:
			if _aborted:
				break
			number += 1
			_show("Messlauf %d von %d  ·  %s, %s  ·  Esc bricht ab" % [number, total, sc["name"], sc["variant"]])
			var r := await _measure(sc)
			if _aborted:
				break
			results.append(r)
			print(BenchStats.console_line(r))
	report["aborted"] = _aborted
	Game.set_render_scale(1.0)
	Game.opts.erase("split")
	Game.opts.erase("autopilot")
	Game.opts.erase("meadow-seed")
	Game.difficulty = saved_difficulty
	Game.mode = saved_mode
	Sfx.enabled = saved_sound
	if _label != null:
		_label.get_parent().queue_free()
		_label = null
	_write()
	finished.emit(report)
	if quit_when_done:
		Game.quit()
	return report


## Laedt eine Szene und misst sie.
func _measure(sc: Dictionary) -> Dictionary:
	# Fester Zufallsstartwert: jeder Lauf sieht denselben Flug.
	seed(20261129)
	Game.opts["autopilot"] = "1"
	Game.opts["meadow-seed"] = "7"
	var t0 := Time.get_ticks_usec()
	if sc["variant"] == BenchStats.VARIANT_MEADOW:
		Game.opts.erase("split")
		Game.mode = Game.Mode.SINGLE
		Game.show_meadow()
	else:
		Game.track_id = StringName(sc["track"])
		if sc["variant"] == BenchStats.VARIANT_SPLIT:
			Game.mode = Game.Mode.TWO_PLAYER
			Game.opts["split"] = "1"
		else:
			Game.mode = Game.Mode.SINGLE
			Game.opts.erase("split")
		Game.start_race()
	# Zwei Bilder abwarten: Das erste Bild (mit dem Uebersetzen der Shader) gehoert zur Ladezeit.
	for i in 3:
		await get_tree().process_frame
	var load_s := (Time.get_ticks_usec() - t0) / 1000000.0
	if wait_for_start and Game.current is RaceScene:
		var began := Time.get_ticks_msec()
		while not _aborted and (Game.current as RaceScene).state == RaceScene.State.COUNTDOWN and Time.get_ticks_msec() - began < 20000:
			await get_tree().process_frame
	await _wait(warmup)
	_frames.clear()
	_focus_lost = false
	_draw_calls = 0
	_primitives = 0
	_measuring = true
	await _wait(seconds)
	_measuring = false
	var summary := BenchStats.summarize(_frames)
	var result := sc.duplicate()
	result.merge(summary)
	result["load_s"] = load_s
	result["rating"] = BenchStats.rate(summary, sc["variant"])
	result["disturbed"] = _focus_lost
	result["capped"] = BenchStats.looks_capped(summary, report["env"].get("screen_hz", 60.0))
	result["draw_calls"] = _draw_calls
	result["primitives"] = _primitives
	result["video_mem_mb"] = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	result["static_mem_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	return result


## Wartet in echter Zeit (auch wenn das Spiel pausiert oder in Zeitlupe laeuft).
func _wait(time: float) -> void:
	var until := Time.get_ticks_usec() + int(time * 1000000.0)
	while Time.get_ticks_usec() < until and not _aborted:
		await get_tree().process_frame


func _prepare_window() -> void:
	if _headless:
		return
	var win := get_window()
	if Game.opts.has("screen"):
		win.current_screen = int(Game.opts["screen"])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.screen_set_keep_on(true)
	if fullscreen:
		win.mode = Window.MODE_FULLSCREEN
	win.grab_focus()


func _window_size() -> Vector2i:
	return DisplayServer.window_get_size() if not _headless else Vector2i(get_viewport().get_visible_rect().size)


func _show(text: String) -> void:
	if not show_progress:
		return
	if _label == null:
		var layer := CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		_label = Label.new()
		_label.anchor_right = 1.0
		_label.offset_top = 6.0
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.add_theme_font_size_override("font_size", 20)
		_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
		_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		_label.add_theme_constant_override("outline_size", 6)
		layer.add_child(_label)
	_label.text = text


# ---------------------------------------------------------------- Umgebung

func _environment() -> Dictionary:
	var win := _window_size()
	var hz := 60.0
	var vsync := "aus"
	if not _headless:
		hz = DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
		if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
			vsync = "an"
	return {
		"gpu": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(),
		"cores": OS.get_processor_count(),
		"window": "%d × %d" % [win.x, win.y],
		"fullscreen": fullscreen and not _headless and get_window().mode == Window.MODE_FULLSCREEN,
		"screen_hz": hz if hz > 0.0 else 60.0,
		"vsync": vsync,
		"power": _power(),
		"engine": Engine.get_version_info()["string"],
		"program": "fertige EXE" if OS.has_feature("template") else "Engine (Entwicklungsversion)",
		"debug": OS.is_debug_build(),
		"renderer": String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "?")),
		"commit": _commit(),
	}


## Netz- oder Akkubetrieb (nur Windows).
func _power() -> String:
	if _headless or OS.get_name() != "Windows":
		return "unbekannt"
	var out: Array = []
	var code := OS.execute("powershell", ["-NoProfile", "-Command",
		"(Get-CimInstance Win32_Battery | Select-Object -First 1).BatteryStatus"], out)
	if code != 0 or out.is_empty():
		return "unbekannt"
	return power_text(String(out[0]).strip_edges())


## Uebersetzt den Akkustatus von Windows (Win32_Battery.BatteryStatus).
static func power_text(status: String) -> String:
	if status == "":
		return "Netz (kein Akku)"
	if not status.is_valid_int():
		return "unbekannt"
	# 1 = entlaedt sich, 4 = niedrig, 5 = kritisch; alles andere haengt am Netz.
	return "Akku" if int(status) in [1, 4, 5] else "Netz"


## Stand des Quelltexts (nur beim Start aus dem Projekt).
func _commit() -> String:
	if _headless or OS.has_feature("template"):
		return "unbekannt"
	var dir := ProjectSettings.globalize_path("res://")
	var out: Array = []
	if OS.execute("git", ["-C", dir, "rev-parse", "--short", "HEAD"], out) != 0 or out.is_empty():
		return "unbekannt"
	var text := String(out[0]).strip_edges()
	var dirty: Array = []
	if OS.execute("git", ["-C", dir, "status", "--porcelain", "--untracked-files=no"], dirty) == 0 and not dirty.is_empty() and String(dirty[0]).strip_edges() != "":
		text += " mit noch nicht eingecheckten Änderungen"
	return text


# ---------------------------------------------------------------- Bericht

func default_out_dir() -> String:
	if OS.has_feature("template"):
		return OS.get_executable_path().get_base_dir().path_join("messungen")
	return ProjectSettings.globalize_path("res://").path_join("../docs/tests/messungen").simplify_path()


func _write() -> void:
	files.clear()
	var dir := out_dir if out_dir != "" else default_out_dir()
	dir = ProjectSettings.globalize_path(dir) if dir.begins_with("user://") or dir.begins_with("res://") else dir
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := Time.get_datetime_string_from_system(false, true).substr(0, 16).replace(" ", "-").replace(":", "")
	var base := dir.path_join("messlauf-%s" % stamp)
	var text := BenchStats.markdown(report)
	for entry: Array in [[base + ".md", text], [base + ".json", JSON.stringify(report, "\t")]]:
		var f := FileAccess.open(entry[0], FileAccess.WRITE)
		if f == null:
			push_warning("Bericht laesst sich nicht schreiben: %s" % entry[0])
			continue
		f.store_string(entry[1])
		f.close()
		files.append(entry[0])
	print("")
	for run: Dictionary in report["runs"]:
		var count := BenchStats.tally(run["results"])
		print("%s: %d Ziel erreicht, %d knapp, %d verfehlt, %d gestoert" % [
			BenchStats.run_title(run), count["gruen"], count["gelb"], count["rot"], count["gestoert"]])
	for path in files:
		print("Bericht: ", path)
