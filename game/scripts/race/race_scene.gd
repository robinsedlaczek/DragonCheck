class_name RaceScene
extends Node3D
## A complete race: builds world and track, starts the dragons, counts laps,
## determines the ranking and shows the result.

enum State { COUNTDOWN, RACING, FINISHED, CEREMONY, RESULTS }

var def: TrackDefinition
var path: TrackPath
var world: WorldBase
var racers: Array[Racer] = []
var treats: Array[Treat] = []
var winds: Array[WindZone] = []
var huds: Array[Hud] = []
var gate_offsets := PackedFloat32Array()
## Clear radius of each ring (in "Schwer" alternating large and small).
var gate_radii := PackedFloat32Array()
var gates: Array[Node3D] = []
## Glow rings that highlight the next ring for each watched dragon.
var highlights: Array[Node3D] = []
var highlight_gate: Array[int] = []
var watched: Array[Racer] = []
## The camera of each watched dragon (empty with a fixed test camera or in VR).
var cameras: Array[ChaseCamera] = []
var state: State = State.COUNTDOWN
## The victory ceremony, once the race is over (null before the finish and in VR).
var ceremony: Ceremony
## The result banner at the right edge, once the result is shown.
var results: ResultBanner
## The hunt for points, if this is a free flight (null in a race).
var hunt: Hunt

var _countdown := 4.3
var _last_tick := 5
var _finish_wait := 0.0
var _timeout := 0.0
var _ui: Node
var _pause: Overlay
var _views: Array[SubViewport] = []
var _autopilot := false
var _split_layer: CanvasLayer
## True after jump_to_ceremony(): the times are made up and must not count as best times.
var _invented_times := false
## Length of the step that is being worked on.
var _step := 0.0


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
	if Game.is_free_flight():
		hunt = Hunt.new()
		add_child(hunt)
		hunt.setup(self)
		hunt.time_up.connect(_on_time_up)
		# The rings play no role in free flight: they are not shown.
		for gate in gates:
			gate.visible = false
	_ui = Game.ui_layer(self)
	_setup_views()
	_setup_highlights()
	if Game.opts.has("timescale"):
		Engine.time_scale = float(Game.opts["timescale"])
	print("Track '%s': %d m per lap, %d laps" % [def.display_name, int(path.length), def.laps])
	if Game.opts.has("ceremony"):
		# Test helper: --ceremony (first dragon wins) or --ceremony=2 (second dragon wins)
		jump_to_ceremony.call_deferred(clampi(int(Game.opts["ceremony"]) - 1, 0, racers.size() - 1))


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


## Placement of a ring; the gate model is built for the normal size and gets scaled.
func _gate_transform(i: int) -> Transform3D:
	var s := gate_offsets[i]
	return Transform3D(path.frame_at(s).scaled(Vector3.ONE * (gate_radii[i] / def.gate_radius)), path.pos_at(s))


## Number of the next ring that lies ahead from track meter s.
func next_gate(s: float) -> int:
	var count := gate_offsets.size()
	var spacing := path.length / count
	return int(ceil(path.wrap_s(s) / spacing - 0.0001)) % count


func gate_radius_at(i: int) -> float:
	return gate_radii[i]


func _spawn_racers() -> void:
	_autopilot = Game.opts.has("autopilot")
	var humans := 0 if _autopilot else Game.player_count()
	# In training no computer dragon flies along: one dragon per player.
	var count := humans if Game.mode == Game.Mode.TRAINING and not _autopilot else 2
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


# ---------------------------------------------------------------- Views

func human_count() -> int:
	var n := 0
	for r in racers:
		if r.player >= 0:
			n += 1
	return n


## Progress of the leading human player (for the rubber banding of the AI opponents).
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
			# Test helper: both AI pilots in split screen (--autopilot --split).
			watched.assign(racers)
		else:
			watched.append(racers[0])

	if Game.opts.has("cam"):
		# Test helper: fixed camera, --cam=x,y,z,targetx,targety,targetz
		var v: PackedFloat64Array = String(Game.opts["cam"]).split_floats(",")
		var fixed := Camera3D.new()
		fixed.far = 6000.0
		fixed.fov = 55.0
		add_child(fixed)
		fixed.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		fixed.make_current()
		return

	if Game.vr_active:
		# In VR the player sits where the rider would sit, so she is not drawn.
		if watched[0].rider != null:
			watched[0].rider.visible = false
		VrRig.instance.ride(watched[0])
		_add_hud(watched[0], 0.0, 1.0)
		return

	if watched.size() == 1:
		var cam := ChaseCamera.new()
		cam.target = watched[0]
		add_child(cam)
		cam.make_current()
		_register_camera(cam, 0xFFFFF)
		_add_hud(watched[0], 0.0, 1.0)
		return

	# Split screen: each player gets their own view of the same 3D world.
	get_tree().root.disable_3d = true
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	_split_layer = back
	for i in watched.size():
		var svp := SubViewport.new()
		svp.world_3d = get_viewport().find_world_3d()
		svp.add_to_group("view3d")
		Gfx.apply_viewport(svp, Game.window_pixels())
		svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		svp.positional_shadow_atlas_size = 2048
		add_child(svp)
		_views.append(svp)
		var cam := ChaseCamera.new()
		cam.target = watched[i]
		# Each camera shows only the ring highlight of its own player (layer 2 or 3).
		svp.add_child(cam)
		cam.make_current()
		_register_camera(cam, 0xFFFFF & ~(1 << (2 - i)))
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


## Remembers the camera of a watched dragon and restores the perspective its player used last.
func _register_camera(cam: ChaseCamera, mask: int) -> void:
	var i := cameras.size()
	cam.base_mask = mask
	cam.cull_mask = mask
	cameras.append(cam)
	var view := int(Save.setting("view_p%d" % (i + 1), ChaseCamera.View.FAR))
	if Game.opts.has("view"):
		# Test helper: --view=1..4 starts in that perspective.
		view = int(Game.opts["view"]) - 1
	cam.set_view(clampi(view, 0, ChaseCamera.View.size() - 1) as ChaseCamera.View)
	cam._switching = 0.0


## Switches the camera of a watched dragon to the next perspective (RB).
func cycle_view(index: int) -> void:
	if index < 0 or index >= cameras.size():
		return
	var cam := cameras[index]
	cam.cycle()
	Save.set_setting("view_p%d" % (index + 1), int(cam.view))
	Sfx.play("click")
	watched[index].message.emit("Ansicht: %s" % cam.view_name(), 1.3, UiKit.CYAN)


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
	if hunt != null:
		hud.set_hunt(hunt)
	huds.append(hud)


# ---------------------------------------------------------------- Next ring

## One glow ring per watched dragon that always sits at the next ring.
func _setup_highlights() -> void:
	if hunt != null:
		# In free flight no ring is the next one.
		return
	for i in watched.size():
		var glow := world.make_highlight(def.gate_radius)
		# In split screen each highlight lies on its own layer.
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
		# The ring stays marked until the dragon is 3 m through it.
		var idx := next_gate(r.offset - 3.0)
		highlights[i].visible = not r.is_finished()
		if idx != highlight_gate[i]:
			highlight_gate[i] = idx
			highlights[i].transform = _gate_transform(idx)


# ---------------------------------------------------------------- Flow

func _process(delta: float) -> void:
	_step = delta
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
					Music.play(ChipSongs.for_track(def.id), 0.3)
					state = State.RACING
					if hunt != null:
						hunt.start()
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
				if wants_ceremony():
					_begin_ceremony()
				else:
					_show_results()
		State.CEREMONY:
			if ceremony.time >= Ceremony.INTRO:
				_show_results()
		State.RESULTS:
			# During the ceremony the race itself stands still.
			if ceremony == null:
				_update_race()


func _update_race() -> void:
	world.tick(racers, get_process_delta_time())
	if hunt != null:
		hunt.tick(_step)
	for r in racers:
		var push := Vector3.ZERO
		for w in winds:
			push += w.push_at(r.position)
		r.wind_target = push
		for t in treats:
			if t.try_collect(r):
				r.eat_treat()
				if hunt != null:
					hunt.treat(r)
		if r.player >= 0 and state != State.RESULTS:
			Sfx.set_wind(r.player, clampf((r.speed - 15.0) / 65.0, 0.05, 1.0) + (0.3 if r.in_wind else 0.0))
	# Ranking: whoever has finished comes first by finish time, otherwise progress counts.
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.is_finished() != b.is_finished():
			return a.is_finished()
		if a.is_finished():
			return a.finish_time < b.finish_time
		return a.progress > b.progress)
	if hunt != null:
		order = hunt.ranking()
	for i in order.size():
		order[i].place = i + 1
	_update_breath()
	_update_highlights()


## Which dragon is inside the breath of another one right now.
func _update_breath() -> void:
	for r in racers:
		r.chilled = false
	for a in racers:
		if not a.breathing:
			continue
		for b in racers:
			if b != a and Breath.hits(a.mouth(), a.forward(), b.global_position):
				b.chilled = true
				b.chilled_kind = a.def.breath


func _big(text: String, seconds: float, color: Color) -> void:
	for h in huds:
		h.big(text, seconds, color)


func _on_lap(r: Racer, lap_time: float) -> void:
	if r.player >= 0 and r.lap < r.laps:
		Sfx.play("lap")
		var text := "Letzte Runde!" if r.lap == r.laps - 1 else "Runde %d" % (r.lap + 1)
		r.message.emit("%s   (%s)" % [text, Save.format_time(lap_time)], 2.0, Color.WHITE)


func _on_finished(r: Racer) -> void:
	print("Finished: %s  %s  (bounced off: %d, penalties: %d)" % [r.display_name(), Save.format_time(r.finish_time), r.bounces, r.penalties])
	if r.player >= 0:
		Sfx.play("finish")
		for h in huds:
			if h.racer == r:
				h.big("ZIEL!", 3.0, Color(1.0, 0.85, 0.25))
		# After crossing the finish line the dragon keeps flying on its own.
		r.pilot = AiPilot.new(r, self, 0.5)
	var waiting := false
	for other in racers:
		if not other.is_finished() and (other.player >= 0 or _autopilot):
			waiting = true
	if waiting:
		# The second player still gets time to finish the race.
		if _timeout <= 0.0 and r.player >= 0:
			_timeout = 45.0
	else:
		_end_race()


## Free flight: the time is up. The dragons stop where they are, then the result is shown.
func _on_time_up() -> void:
	_big("ZEIT UM!", 2.5, Color(1.0, 0.85, 0.25))
	Sfx.play("finish")
	for r in racers:
		r.active = false
		r.breathing = false
		r.breath_fx.set_active(false)
	_end_race()


func _end_race() -> void:
	if state == State.RACING:
		state = State.FINISHED
		_finish_wait = 3.0


## A ceremony follows every race that somebody has finished - also the training, where a dragon
## flies alone. Not in VR and not with the test option --no-ceremony.
func wants_ceremony() -> bool:
	if Game.vr_active or Game.opts.has("no-ceremony"):
		return false
	return winner() != null and winner().is_finished()


## The dragon in first place.
func winner() -> Racer:
	for r in racers:
		if r.place == 1:
			return r
	return null


## Free spot for the ceremony platform: above the start ring, raised until neither the ground
## nor an obstacle of the world is in the way.
func ceremony_spot() -> Vector3:
	var p := path.pos_at(0.0) + Vector3.UP * (def.gate_radius + 40.0)
	for i in 14:
		var free := world.push_out(p, 20.0).distance_to(p) < 0.05 and p.y - 12.0 > world.height_at(p.x, p.z) + 6.0
		if free:
			break
		p.y += 30.0
	return p


## Test helper: ends the race at once with the given dragon as the winner and starts the ceremony.
## The invented times are never saved as best times.
func jump_to_ceremony(winner_index: int) -> void:
	_invented_times = true
	for i in racers.size():
		var r := racers[i]
		r.place = 1 if i == winner_index else 2
		r.lap = r.laps
		r.finish_time = 80.0 if i == winner_index else 86.5
	if wants_ceremony():
		_begin_ceremony()
	else:
		_show_results()


## Cross-fade from the race to the victory ceremony.
func _begin_ceremony() -> void:
	state = State.CEREMONY
	Sfx.stop_wind()
	Music.play(ChipSongs.VICTORY, 0.6)
	Game.cross_fade(1.1)
	var first := winner()
	var second: Racer = null
	for r in racers:
		if r != first:
			second = r
	# The race stands still and disappears from the picture.
	for r in racers:
		r.active = false
		r.visible = false
	for h in huds:
		h.visible = false
	for h in highlights:
		h.visible = false
	_leave_split_screen()
	ceremony = Ceremony.new()
	ceremony.sound = Sfx.enabled
	add_child(ceremony)
	# The camera looks along the track, so the scenery is the backdrop.
	var forward := -path.frame_at(0.0).z
	forward.y = 0.0
	if forward.length() < 0.1:
		forward = Vector3.FORWARD
	ceremony.transform = Transform3D(Basis.looking_at(forward.normalized(), Vector3.UP), ceremony_spot())
	ceremony.setup(first.def, second.def if second != null else null, first.soil, second.soil if second != null else 0.0, world.washes_at_ceremony())
	# The riders got off: the racing dragons are hidden anyway.
	ceremony.camera.make_current()
	if second != null:
		print("Ceremony: %s wins, %s looks on" % [first.display_name(), second.display_name()])
	else:
		print("Ceremony: %s is celebrated" % first.display_name())


## The ceremony uses the whole screen: take down the two half pictures.
func _leave_split_screen() -> void:
	if _views.is_empty():
		return
	get_tree().root.disable_3d = false
	for svp in _views:
		svp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _split_layer != null:
		_split_layer.visible = false


func _show_results() -> void:
	state = State.RESULTS
	Sfx.stop_wind()
	if ceremony == null:
		Music.play(ChipSongs.VICTORY, 0.6)
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.place < b.place)
	Game.last_results.clear()
	var new_best := false
	var rows: Array = []
	if hunt != null:
		_show_hunt_results(order)
		return
	for r: Racer in order:
		var time_text := Save.format_time(r.finish_time) if r.is_finished() else "nicht im Ziel"
		var line := "%d.   %s   %s" % [r.place, r.display_name(), time_text]
		if r.best_lap > 0.0:
			line += "   (beste Runde %s)" % Save.format_time(r.best_lap)
		print("Result: ", line)
		rows.append({
			"place": r.place, "name": r.display_name(), "time": time_text, "color": r.def.body_color,
			"winner": r.place == 1 and r.is_finished(),
			"lap": "Beste Runde  %s" % Save.format_time(r.best_lap) if r.best_lap > 0.0 and def.laps > 1 else "",
			"detail": "Abgeprallt: %d  ·  Ringe verpasst: %d" % [r.bounces, r.penalties] if Game.ring_rules() and r.player >= 0 else "",
		})
		Game.last_results.append({"place": r.place, "dragon": r.def.id, "time": r.finish_time})
		if r.player >= 0 and r.is_finished() and not _invented_times and Save.submit_time(def.id, r.finish_time, r.def.id):
			new_best = true
	_open_banner({
		"heading": "Training beendet" if Game.mode == Game.Mode.TRAINING else "Ergebnis",
		"track": def.display_name, "difficulty": "Schwierigkeit: %s" % Game.DIFFICULTY_NAMES[Game.difficulty],
		"rows": rows, "best": Save.format_time(Save.best_time(def.id)), "new_best": new_best,
	})


## Result of a free flight: points instead of times.
func _show_hunt_results(order: Array) -> void:
	var record := false
	var rows: Array = []
	var top := hunt.score_of(order[0]).points
	for r: Racer in order:
		var score := hunt.score_of(r)
		print("Result: %d.   %s   %d points  (objects %d, treats %d, best series %d)" % [
			r.place, r.display_name(), score.points, score.objects, score.treats, score.best_series])
		rows.append({
			"place": r.place, "name": r.display_name(), "time": "%d Punkte" % score.points, "color": r.def.body_color,
			"winner": score.points == top and score.points > 0,
			"lap": "Abgeschossen: %d  ·  Leckerlis: %d" % [score.objects, score.treats],
			"detail": "Beste Serie: ×%d" % score.best_series if score.best_series > 1 else "",
		})
		Game.last_results.append({"place": r.place, "dragon": r.def.id, "points": score.points})
		if r.player >= 0 and not _invented_times and Save.submit_points(def.id, score.points, r.def.id):
			record = true
	_open_banner({
		"heading": "Freiflug beendet", "track": def.display_name,
		"difficulty": "Freiflug  ·  %s" % ("%d Minuten" % int(hunt.seconds / 60.0) if hunt.seconds >= 120.0 else "%d Sekunden" % int(hunt.seconds)),
		"rows": rows, "best": "%d Punkte" % Save.best_points(def.id), "new_best": record,
		"best_title": "Rekord", "new_best_title": "Neuer Rekord!",
	})


func _open_banner(content: Dictionary) -> void:
	results = ResultBanner.new()
	_ui.add_child(results)
	results.setup(content)
	results.menu.lock_time = 1.5
	results.menu.add_item("again", "Nochmal fliegen")
	results.menu.add_item("meadow", "Zur Drachenwiese")
	results.menu.chosen.connect(_on_menu)
	if ceremony != null:
		# The podium moves into the part of the picture that the banner leaves free.
		ceremony.show_wide(results.share())
	if Game.opts.has("quit-after"):
		await get_tree().create_timer(0.5, true, false, true).timeout
		Game.quit()


# ---------------------------------------------------------------- Pause

func _unhandled_input(event: InputEvent) -> void:
	if state == State.CEREMONY:
		# A (or Enter) skips the rest of the ceremony intro.
		if ceremony.time > 1.0 and event.is_action_pressed("ui_accept"):
			_show_results()
			get_viewport().set_input_as_handled()
		return
	if state == State.COUNTDOWN or state == State.RACING or state == State.FINISHED:
		var who := Players.view_player(event)
		if who >= 0:
			# With a single camera (training, single player, autopilot) every such button switches it.
			cycle_view(mini(who, cameras.size() - 1))
			get_viewport().set_input_as_handled()
			return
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
		_pause.add_line("RT / A: Gas     B: Bremse", 26, Color(0.85, 0.88, 0.95))
		_pause.add_line("LT: Feuer oder Eis speien     RB: Ansicht wechseln", 26, Color(0.85, 0.88, 0.95))
		if hunt != null:
			_pause.add_line("Freiflug: Flugobjekte abschießen (die mit dem Lichtring), Leckerlis fressen", 24, UiKit.GOLD)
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
