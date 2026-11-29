extends Node
## Zentraler Spielzustand und Szenenwechsel (Wiese <-> Rennen).

## SINGLE: Rennen gegen den Computer. TWO_PLAYER: Rennen zu zweit am geteilten Bildschirm.
## TRAINING: ein Spieler allein, Strecke frei gewaehlt.
enum Mode { SINGLE, TWO_PLAYER, TRAINING }

const DIFFICULTY_NAMES := ["Einfach", "Normal", "Schwer"]

var mode: Mode = Mode.SINGLE
## Gewaehlter Drache je Spieler-Slot. Im Einzelspiel fliegt Slot 2 als Gegner mit.
var dragon_ids: Array[StringName] = [&"ember", &"azur"]
var track_id: StringName = &"medieval"
var vr_active := false
## 0 = Einfach, 1 = Normal (Abprallen an den Ringen, Ringe sind Pflicht),
## 2 = Schwer (wie Normal, dazu sind die Ringe abwechselnd kleiner und groesser).
var difficulty := 0
## Groesse des 3D-Bilds im Verhaeltnis zum Fenster (1 = volle Aufloesung). Anzeigen bleiben scharf.
var render_scale := 1.0
## Kommandozeilen-Optionen (nach "--"), z. B. --race=medieval --players=2 --shot=bild.png
var opts: Dictionary = {}
var current: Node
var last_results: Array = []

var _host: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	difficulty = clampi(int(Save.setting("difficulty", 0)), 0, DIFFICULTY_NAMES.size() - 1)
	# Testhilfen: --easy, --hard (= Normal), --expert (= Schwer) oder --difficulty=0|1|2
	if opts.has("hard"):
		difficulty = 1
	if opts.has("expert"):
		difficulty = 2
	if opts.has("easy"):
		difficulty = 0
	if opts.has("difficulty"):
		difficulty = clampi(int(opts["difficulty"]), 0, DIFFICULTY_NAMES.size() - 1)
	if opts.has("shot"):
		# Testlaeufe sollen dem Benutzer nicht den Tastaturfokus wegnehmen.
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	elif OS.has_feature("template") and not opts.has("windowed") and DisplayServer.get_name() != "headless":
		# Das fertige Spiel (EXE) startet im Vollbild; F11 schaltet um, --windowed startet im Fenster.
		get_window().mode = Window.MODE_FULLSCREEN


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
	if opts.has("training"):
		mode = Mode.TRAINING
	if opts.has("p1"):
		dragon_ids[0] = StringName(opts["p1"])
	if opts.has("p2"):
		dragon_ids[1] = StringName(opts["p2"])
	if opts.has("render-scale"):
		set_render_scale(float(opts["render-scale"]))
	if opts.has("test"):
		# Automatische Tests (tools/run-tests.sh). Die Tests liegen nicht in der fertigen EXE.
		var runner: Node = load("res://tests/test_runner.gd").new()
		host.add_child(runner)
		return
	if opts.has("bench"):
		# Messlauf fuer die Bildrate (tools/run-benchmark.sh).
		var bench := Benchmark.new()
		host.add_child(bench)
		bench.configure(opts)
		bench.run.call_deferred()
		return
	if opts.has("showcase"):
		_swap(Showcase.new())
	elif opts.has("race"):
		track_id = StringName(opts["race"])
		start_race()
	else:
		show_meadow()
	if opts.has("shot"):
		_take_shots()
	if opts.has("press-a"):
		_press_a(float(opts["press-a"]))


func player_count() -> int:
	return 2 if mode == Mode.TWO_PLAYER else 1


## Ab "Normal": am Ringrahmen prallt man ab, ausgelassene Ringe kosten 100 m.
func ring_rules() -> bool:
	return difficulty >= 1


## Nur "Schwer": die Ringe sind abwechselnd groesser und kleiner.
func varied_rings() -> bool:
	return difficulty >= 2


## Groesse eines Rings im Verhaeltnis zur normalen Groesse. Der Startring (Nummer 0) ist gross.
func ring_scale(gate_index: int) -> float:
	if not varied_rings():
		return 1.0
	return 1.25 if gate_index % 2 == 0 else 0.75


func set_difficulty(value: int) -> void:
	difficulty = clampi(value, 0, DIFFICULTY_NAMES.size() - 1)
	Save.set_setting("difficulty", difficulty)


## Rechnet das 3D-Bild kleiner als das Fenster und vergroessert es beim Anzeigen (spart Grafikleistung).
func set_render_scale(value: float) -> void:
	render_scale = clampf(value, 0.25, 1.0)
	get_tree().root.scaling_3d_scale = render_scale


func show_meadow() -> void:
	get_tree().paused = false
	Players.assign(1)
	_swap(MeadowScene.new())


func start_race() -> void:
	get_tree().paused = false
	Players.assign(player_count())
	if vr_active:
		Players.use_xr(0)
	_swap(RaceScene.new())


## Ebene fuer Menues und Anzeigen. Im VR-Modus liegt sie auf einer Tafel in der 3D-Welt.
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


## Entfernt die laufende Szene (fuer Tests).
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
		# Erst aus dem Baum nehmen, damit alte und neue Szene nie gleichzeitig aktiv sind.
		_host.remove_child(current)
		current.queue_free()
	Sfx.stop_wind()
	current = scene
	_host.add_child(scene)


## Automatische Bildschirmfotos fuer Tests:
## --shot=<Datei> [--shot-delay=<s>] [--shots=<Anzahl>] [--shot-interval=<s>]
func _take_shots() -> void:
	var path: String = opts["shot"]
	var count := int(opts.get("shots", "1"))
	await get_tree().create_timer(float(opts.get("shot-delay", "3")), true, false, true).timeout
	for i in count:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var file := path if count == 1 else path.replace(".png", "_%d.png" % i)
		img.save_png(file)
		print("Bildschirmfoto: ", file, "  (", Engine.get_frames_per_second(), " Bilder/s)")
		if i < count - 1:
			await get_tree().create_timer(float(opts.get("shot-interval", "5")), true, false, true).timeout
	quit()


## Testhilfe: simuliert nach einer Wartezeit einen Druck auf die A-Taste von Controller 1
## (--press-a=<Sekunden>). So laesst sich die Menuebedienung ohne Menschen pruefen.
func _press_a(delay: float) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	for pressed: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = 0
		ev.button_index = JOY_BUTTON_A
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
	print("Test: A-Taste gedrueckt")
