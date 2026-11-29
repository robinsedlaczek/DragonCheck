class_name RaceScene
extends Node3D
## Ein komplettes Rennen: baut Welt und Strecke, startet die Drachen, zaehlt Runden,
## ermittelt die Platzierung und zeigt das Ergebnis.

enum State { COUNTDOWN, RACING, FINISHED, RESULTS }

var def: TrackDefinition
var path: TrackPath
var world: WorldBase
var racers: Array[Racer] = []
var treats: Array[Treat] = []
var winds: Array[WindZone] = []
var huds: Array[Hud] = []
var gate_offsets := PackedFloat32Array()
## Lichter Radius jedes Rings (in "Schwer" abwechselnd gross und klein).
var gate_radii := PackedFloat32Array()
var gates: Array[Node3D] = []
## Leuchtringe, die je beobachtetem Drachen den naechsten Ring hervorheben.
var highlights: Array[Node3D] = []
var highlight_gate: Array[int] = []
var watched: Array[Racer] = []
var state: State = State.COUNTDOWN

var _countdown := 4.3
var _last_tick := 5
var _finish_wait := 0.0
var _timeout := 0.0
var _ui: Node
var _pause: Overlay
var _views: Array[SubViewport] = []
var _autopilot := false


func _ready() -> void:
	def = Tracks.by_id(Game.track_id)
	path = TrackPath.new()
	path.build(def.control_points)
	world = def.world_script.new() as WorldBase
	world.path = path
	world.def = def
	add_child(world)
	world.build()
	world.decorate_track()
	_build_course()
	_spawn_racers()
	_ui = Game.ui_layer(self)
	_setup_views()
	_setup_highlights()
	if Game.opts.has("timescale"):
		Engine.time_scale = float(Game.opts["timescale"])
	print("Strecke '%s': %d m je Runde, %d Runden" % [def.display_name, int(path.length), def.laps])


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_tree().root.disable_3d = false


func _build_course() -> void:
	var count := int(round(path.length / def.gate_spacing))
	for i in count:
		var s := path.length * float(i) / count
		gate_offsets.append(s)
		gate_radii.append(def.gate_radius * Game.ring_scale(i))
		var gate := world.make_gate(def.gate_radius, i == 0)
		add_child(gate)
		gate.transform = _gate_transform(i)
		gates.append(gate)
	for t: Array in def.treats:
		var treat := Treat.new()
		treat.offset = float(t[0]) * path.length
		treat.lateral = Vector2(t[1], t[2])
		add_child(treat)
		treat.position = path.point(treat.offset, treat.lateral)
		treat.setup(world.make_treat())
		treats.append(treat)
	for w: Array in def.winds:
		var zone := WindZone.new()
		add_child(zone)
		zone.setup(path, float(w[0]) * path.length, Vector2(w[1], w[2]), w[3], w[4], world.wind_color)
		winds.append(zone)


## Lage eines Rings; das Tor-Modell ist fuer die normale Groesse gebaut und wird skaliert.
func _gate_transform(i: int) -> Transform3D:
	var s := gate_offsets[i]
	return Transform3D(path.frame_at(s).scaled(Vector3.ONE * (gate_radii[i] / def.gate_radius)), path.pos_at(s))


## Nummer des naechsten Rings, der ab Streckenmeter s vor einem liegt.
func next_gate(s: float) -> int:
	var count := gate_offsets.size()
	var spacing := path.length / count
	return int(ceil(path.wrap_s(s) / spacing - 0.0001)) % count


func gate_radius_at(i: int) -> float:
	return gate_radii[i]


func _spawn_racers() -> void:
	_autopilot = Game.opts.has("autopilot")
	var humans := 0 if _autopilot else Game.player_count()
	# Im Training fliegt der Spieler allein.
	var count := 1 if Game.mode == Game.Mode.TRAINING and not _autopilot else 2
	for i in count:
		var r := Racer.new()
		r.index = i
		r.laps = def.laps
		r.hard = Game.ring_rules()
		r.gates = gate_offsets
		r.gate_radii = gate_radii
		add_child(r)
		r.setup(DragonRegistry.by_id(Game.dragon_ids[i]), path, world, -45.0, Vector2(-9.0 + 18.0 * i, 0.0))
		if i < humans:
			r.player = i
			r.pilot = HumanPilot.new(i)
		else:
			r.pilot = AiPilot.new(r, self, 0.8 if humans > 0 else 0.7 + 0.25 * i)
		r.finished.connect(_on_finished)
		r.lap_done.connect(_on_lap)
		racers.append(r)


# ---------------------------------------------------------------- Ansichten

func human_count() -> int:
	var n := 0
	for r in racers:
		if r.player >= 0:
			n += 1
	return n


## Fortschritt des fuehrenden menschlichen Spielers (fuer das Gummiband der Computergegner).
func human_progress() -> float:
	var best := -1e9
	for r in racers:
		if r.player >= 0:
			best = maxf(best, r.progress)
	return best


func _setup_views() -> void:
	for r in racers:
		if r.player >= 0:
			watched.append(r)
	if watched.is_empty():
		if Game.opts.has("split"):
			# Testhilfe: beide Computerpiloten im geteilten Bildschirm (--autopilot --split).
			watched.assign(racers)
		else:
			watched.append(racers[0])

	if Game.opts.has("cam"):
		# Testhilfe: feste Kamera, --cam=x,y,z,zielx,ziely,zielz
		var v: PackedFloat64Array = String(Game.opts["cam"]).split_floats(",")
		var fixed := Camera3D.new()
		fixed.far = 6000.0
		fixed.fov = 55.0
		add_child(fixed)
		fixed.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		fixed.make_current()
		return

	if Game.vr_active:
		VrRig.instance.ride(watched[0])
		_add_hud(watched[0], 0.0, 1.0)
		return

	if watched.size() == 1:
		var cam := ChaseCamera.new()
		cam.target = watched[0]
		add_child(cam)
		cam.make_current()
		_add_hud(watched[0], 0.0, 1.0)
		return

	# Geteilter Bildschirm: je Spieler ein eigenes Bild derselben 3D-Welt.
	get_tree().root.disable_3d = true
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	for i in watched.size():
		var svp := SubViewport.new()
		svp.world_3d = get_viewport().find_world_3d()
		svp.msaa_3d = Viewport.MSAA_2X
		svp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		svp.positional_shadow_atlas_size = 2048
		svp.scaling_3d_scale = Game.render_scale
		add_child(svp)
		_views.append(svp)
		var cam := ChaseCamera.new()
		cam.target = watched[i]
		# Jede Kamera zeigt nur die Ring-Hervorhebung des eigenen Spielers (Ebene 2 bzw. 3).
		cam.cull_mask = 0xFFFFF & ~(1 << (2 - i))
		svp.add_child(cam)
		cam.make_current()
		var rect := TextureRect.new()
		rect.texture = svp.get_texture()
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.anchor_left = 0.5 * i
		rect.anchor_right = 0.5 * (i + 1)
		rect.anchor_bottom = 1.0
		back.add_child(rect)
		_add_hud(watched[i], 0.5 * i, 0.5 * (i + 1))
	var divider := ColorRect.new()
	divider.color = Color(0, 0, 0, 0.9)
	divider.anchor_left = 0.5
	divider.anchor_right = 0.5
	divider.anchor_bottom = 1.0
	divider.offset_left = -3
	divider.offset_right = 3
	back.add_child(divider)
	get_viewport().size_changed.connect(_resize_views)
	_resize_views()


func _resize_views() -> void:
	var win := DisplayServer.window_get_size()
	for svp in _views:
		svp.size = Vector2i(maxi(win.x / _views.size(), 64), maxi(win.y, 64))


func _add_hud(r: Racer, left: float, right: float) -> void:
	var hud := Hud.new()
	hud.anchor_left = left
	hud.anchor_right = right
	hud.anchor_bottom = 1.0
	_ui.add_child(hud)
	hud.setup(r, racers, def, right - left < 0.99)
	huds.append(hud)


# ---------------------------------------------------------------- Naechster Ring

## Je beobachtetem Drachen ein Leuchtring, der immer am naechsten Ring sitzt.
func _setup_highlights() -> void:
	for i in watched.size():
		var glow := world.make_highlight(def.gate_radius)
		# Im geteilten Bildschirm liegt jede Hervorhebung auf einer eigenen Ebene.
		if watched.size() > 1:
			for mesh in glow.get_children():
				if mesh is VisualInstance3D:
					(mesh as VisualInstance3D).layers = 1 << (1 + i)
		add_child(glow)
		highlights.append(glow)
		highlight_gate.append(-1)
	_update_highlights()


func _update_highlights() -> void:
	for i in highlights.size():
		var r := watched[i]
		# Der Ring bleibt noch markiert, bis der Drache 3 m hindurch ist.
		var idx := next_gate(r.offset - 3.0)
		highlights[i].visible = not r.is_finished()
		if idx != highlight_gate[i]:
			highlight_gate[i] = idx
			highlights[i].transform = _gate_transform(idx)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			_countdown -= delta
			var tick := int(ceil(_countdown))
			if tick != _last_tick and tick <= 3:
				_last_tick = tick
				if tick > 0:
					_big(str(tick), 0.9, Color.WHITE)
					Sfx.play("beep")
				else:
					_big("LOS!", 1.2, Color(0.4, 1.0, 0.4))
					Sfx.play("go")
					state = State.RACING
					for r in racers:
						r.active = true
						r.speed = r.def.cruise_speed * 0.5
		State.RACING:
			_update_race()
			if _timeout > 0.0:
				_timeout -= delta
				if _timeout <= 0.0:
					_end_race()
		State.FINISHED:
			_update_race()
			_finish_wait -= delta
			if _finish_wait <= 0.0:
				_show_results()
		State.RESULTS:
			_update_race()


func _update_race() -> void:
	for r in racers:
		var push := Vector3.ZERO
		for w in winds:
			push += w.push_at(r.position)
		r.wind_target = push
		for t in treats:
			if t.try_collect(r):
				r.eat_treat()
		if r.player >= 0 and state != State.RESULTS:
			Sfx.set_wind(r.player, clampf((r.speed - 15.0) / 65.0, 0.05, 1.0) + (0.3 if r.in_wind else 0.0))
	# Platzierung: wer im Ziel ist, steht nach Zielzeit vorn, sonst zaehlt der Fortschritt.
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.is_finished() != b.is_finished():
			return a.is_finished()
		if a.is_finished():
			return a.finish_time < b.finish_time
		return a.progress > b.progress)
	for i in order.size():
		order[i].place = i + 1
	_update_highlights()


func _big(text: String, seconds: float, color: Color) -> void:
	for h in huds:
		h.big(text, seconds, color)


func _on_lap(r: Racer, lap_time: float) -> void:
	if r.player >= 0 and r.lap < r.laps:
		Sfx.play("lap")
		var text := "Letzte Runde!" if r.lap == r.laps - 1 else "Runde %d" % (r.lap + 1)
		r.message.emit("%s   (%s)" % [text, Save.format_time(lap_time)], 2.0, Color.WHITE)


func _on_finished(r: Racer) -> void:
	print("Im Ziel: %s  %s  (abgeprallt: %d, Strafen: %d)" % [r.display_name(), Save.format_time(r.finish_time), r.bounces, r.penalties])
	if r.player >= 0:
		Sfx.play("finish")
		for h in huds:
			if h.racer == r:
				h.big("ZIEL!", 3.0, Color(1.0, 0.85, 0.25))
		# Nach dem Zieleinlauf fliegt der Drache von selbst weiter.
		r.pilot = AiPilot.new(r, self, 0.5)
	var waiting := false
	for other in racers:
		if not other.is_finished() and (other.player >= 0 or _autopilot):
			waiting = true
	if waiting:
		# Der zweite Spieler bekommt noch Zeit, das Rennen zu beenden.
		if _timeout <= 0.0 and r.player >= 0:
			_timeout = 45.0
	else:
		_end_race()


func _end_race() -> void:
	if state == State.RACING:
		state = State.FINISHED
		_finish_wait = 3.0


func _show_results() -> void:
	state = State.RESULTS
	Sfx.stop_wind()
	var panel := Overlay.new("Training beendet" if Game.mode == Game.Mode.TRAINING else "Ergebnis")
	panel.add_line("%s  ·  %s" % [def.display_name, Game.DIFFICULTY_NAMES[Game.difficulty]], 26, UiKit.CYAN, true)
	panel.add_gap(6)
	_ui.add_child(panel)
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.place < b.place)
	Game.last_results.clear()
	var new_best := false
	for r: Racer in order:
		var time_text := Save.format_time(r.finish_time) if r.is_finished() else "nicht im Ziel"
		var line := "%d.   %s   %s" % [r.place, r.display_name(), time_text]
		if r.best_lap > 0.0:
			line += "   (beste Runde %s)" % Save.format_time(r.best_lap)
		var right_text := time_text
		if r.best_lap > 0.0 and def.laps > 1:
			right_text += "   ·   beste Runde %s" % Save.format_time(r.best_lap)
		panel.add_row("%d.   %s" % [r.place, r.display_name()], right_text, r.def.body_color.lightened(0.5), r.place == 1)
		if Game.ring_rules() and r.player >= 0:
			panel.add_line("Am Ring abgeprallt: %d   ·   Ringe verpasst: %d" % [r.bounces, r.penalties], 22, UiKit.MUTED)
		print("Ergebnis: ", line)
		Game.last_results.append({"place": r.place, "dragon": r.def.id, "time": r.finish_time})
		if r.player >= 0 and r.is_finished() and Save.submit_time(def.id, r.finish_time):
			new_best = true
	if new_best:
		panel.add_line("Neue Bestzeit!", 40, Color(1.0, 0.85, 0.25))
	else:
		panel.add_line("Bestzeit: %s" % Save.format_time(Save.best_time(def.id)), 28, Color(0.8, 0.85, 0.9))
	var menu := panel.add_menu()
	menu.lock_time = 1.5
	menu.add_item("again", "Nochmal fliegen")
	menu.add_item("meadow", "Zur Drachenwiese")
	menu.chosen.connect(_on_menu)
	if Game.opts.has("quit-after"):
		await get_tree().create_timer(0.5, true, false, true).timeout
		Game.quit()


# ---------------------------------------------------------------- Pause

func _unhandled_input(event: InputEvent) -> void:
	if state == State.RESULTS or _autopilot:
		return
	var start: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	var esc: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if start or esc:
		_set_paused(_pause == null)
		get_viewport().set_input_as_handled()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	if paused:
		Sfx.stop_wind()
		_pause = Overlay.new("Pause")
		_pause.add_line("Linker Stick: lenken, steigen, sinken", 26, Color(0.85, 0.88, 0.95))
		_pause.add_line("RT / A: Gas     LT / B: Bremse", 26, Color(0.85, 0.88, 0.95))
		var menu := _pause.add_menu()
		menu.add_item("resume", "Weiter")
		menu.add_item("again", "Neu starten")
		menu.add_item("meadow", "Zur Drachenwiese")
		menu.chosen.connect(_on_menu)
		_pause.cancelled.connect(_set_paused.bind(false))
		_ui.add_child(_pause)
	elif _pause != null:
		_pause.queue_free()
		_pause = null


func _on_menu(id: String) -> void:
	match id:
		"resume":
			_set_paused(false)
		"again":
			Game.start_race()
		"meadow":
			Game.show_meadow()
