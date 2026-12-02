class_name MeadowScene
extends Node3D
## Start screen: the dragon meadow with the main menu in front of it.

var world: MeadowWorld
var cam: Camera3D
## The start sequence before a race, while it runs.
var departure: Departure

var _t := 0.0
var _focus := -1
var _look := Vector3(-3.0, 4.0, -8.0)
var _dist := 36.0
var _height := 8.5
var _centre := 0.0
var _ui: Node
var _menu: MainMenu
var _pan := 0.0
var _tilt := 0.0


func _ready() -> void:
	world = MeadowWorld.new()
	add_child(world)
	world.build()
	if Game.vr_active:
		VrRig.instance.stand_at(Vector3(2.0, 0.0, 24.0), 0.0)
	else:
		cam = Camera3D.new()
		cam.fov = 50.0
		# Far enough for the mountains behind the village.
		cam.far = 6000.0
		add_child(cam)
		cam.make_current()
	_ui = Game.ui_layer(self)
	if Game.opts.has("no-menu"):
		# Test helper: meadow without menu (for screenshots)
		_ui.visible = false
	_menu = MainMenu.new()
	_menu.focus_changed.connect(_on_focus)
	_menu.training_requested.connect(begin_departure)
	_menu.race_requested.connect(_on_race_requested)
	_ui.add_child(_menu)
	_move_camera(1.0)
	if Game.opts.has("depart"):
		# Test helper: --depart starts the start sequence at once (use with --players=2 or --training).
		begin_departure.call_deferred()


## Race: first show the wheel of fortune that draws the track, then start.
func _on_race_requested() -> void:
	_menu.visible = false
	_focus = -1
	var wheel := TrackRoulette.new()
	wheel.finished.connect(_on_track_drawn)
	_ui.add_child(wheel)


func _on_track_drawn(track_id: StringName) -> void:
	Game.track_id = track_id
	begin_departure()


## Start sequence: the riders walk to their dragons, mount and fly off; then the race begins.
## Left out in VR and with the test option --no-intro.
func begin_departure() -> void:
	if departure != null:
		return
	if Game.opts.has("no-intro") or Game.vr_active or cam == null:
		Game.start_race()
		return
	_focus = -1
	_menu.visible = false
	_menu.process_mode = Node.PROCESS_MODE_DISABLED
	for child in _ui.get_children():
		if child is TrackRoulette:
			child.queue_free()
	var ids: Array[StringName] = [Game.dragon_ids[0]]
	if Game.mode != Game.Mode.TRAINING:
		ids.append(Game.dragon_ids[1])
	Game.cross_fade(0.6)
	departure = Departure.new()
	add_child(departure)
	departure.setup(world, ids)
	departure.add_hint(_ui)
	departure.finished.connect(_on_departed)
	departure.place_camera(cam)


func _on_departed() -> void:
	Game.cross_fade(0.8)
	Game.start_race()


func _on_focus(dragon_index: int) -> void:
	_focus = dragon_index


func _process(delta: float) -> void:
	_t += delta
	_move_camera(minf(delta * 1.6, 1.0))


## The camera sways slowly. When a dragon is selected in the menu, it moves towards it.
func _move_camera(blend: float) -> void:
	if cam == null:
		return
	if departure != null:
		departure.place_camera(cam)
		return
	if Game.opts.has("cam"):
		# Test helper: fixed camera, --cam=x,y,z,targetx,targety,targetz
		var v: PackedFloat64Array = String(Game.opts["cam"]).split_floats(",")
		cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		return
	var want_look := Vector3(-3.0, 4.0, -8.0)
	var want_dist := 36.0
	var want_height := 8.5
	var want_centre := 0.0
	if _focus >= 0 and not world.dragons.is_empty():
		var d := world.dragons[_focus % world.dragons.size()]
		want_look = d.global_position + Vector3(0, 2.6, 0)
		want_dist = 17.0
		want_height = 4.5
		if d.global_position.y > 10.0 and not d.is_flying():
			# If the dragon sits on the stable roof, the camera looks from higher up and further away.
			want_dist = 30.0
			want_height = d.global_position.y + 4.0
		# Always look at the dragon from the open meadow so that neither the stable nor
		# trees stand between camera and dragon - even when it walks or flies.
		var dir := Vector3(6.0, 0.0, 34.0) - d.global_position
		dir.y = 0.0
		if dir.length() < 4.0:
			dir = Vector3(0, 0, 1)
		want_centre = atan2(dir.x, dir.z)
	elif not world.dragons.is_empty():
		# Overview: keep both dragons in view wherever they walk or fly.
		var points: Array[Vector3] = []
		for d in world.dragons:
			points.append(d.global_position)
		# When the lake monster surfaces, it should be visible.
		if world.monster != null and world.monster.is_out():
			points.append(world.monster.global_position + Vector3(0, 3.0, 0))
		var mid := Vector3.ZERO
		for p in points:
			mid += p
		mid /= points.size()
		var spread := 0.0
		for p in points:
			spread = maxf(spread, p.distance_to(mid))
		want_look = Vector3(mid.x, minf(mid.y, 9.0) + 3.0, mid.z)
		want_dist = clampf(24.0 + spread * 1.5, 32.0, 80.0)
		want_height = 6.0 + want_dist * 0.12
		var away := Vector3(4.0, 0.0, 40.0) - mid
		away.y = 0.0
		if away.length() > 6.0:
			want_centre = atan2(away.x, away.z) * 0.6
	# Follow a walking or flying dragon swiftly.
	_look = _look.lerp(want_look, minf(blend * (3.0 if _focus >= 0 else 1.0), 1.0))
	_dist = lerpf(_dist, want_dist, blend)
	_height = lerpf(_height, want_height, blend)
	_centre = lerp_angle(_centre, want_centre, blend)
	var ang := _centre + sin(_t * 0.09) * (0.4 if _focus < 0 else 0.18)
	var pos := _look + Vector3(sin(ang) * _dist, _height - _look.y, cos(ang) * _dist)
	pos.y = maxf(pos.y, world.height_at(pos.x, pos.z) + 1.5)
	cam.look_at_from_position(pos, _look)
	# Pan slightly to the left: the dragon then stands to the right of the menu instead of behind it.
	_pan = lerpf(_pan, 0.2 if _focus >= 0 else 0.13, blend)
	cam.rotate_object_local(Vector3.UP, _pan)
	# Tilt up a little: the snow-capped mountains behind the village belong in the picture.
	_tilt = lerpf(_tilt, deg_to_rad(4.0) if _focus >= 0 else deg_to_rad(9.5), blend)
	cam.rotate_object_local(Vector3.RIGHT, _tilt)
