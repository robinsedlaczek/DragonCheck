class_name MeadowScene
extends Node3D
## Startbildschirm: die Drachenwiese mit dem Hauptmenue davor.

var world: MeadowWorld
var cam: Camera3D

var _t := 0.0
var _focus := -1
var _look := Vector3(-3.0, 4.0, -8.0)
var _dist := 36.0
var _height := 8.5
var _centre := 0.0
var _ui: Node
var _menu: MainMenu
var _pan := 0.0


func _ready() -> void:
	world = MeadowWorld.new()
	add_child(world)
	world.build()
	if Game.vr_active:
		VrRig.instance.stand_at(Vector3(2.0, 0.0, 24.0), 0.0)
	else:
		cam = Camera3D.new()
		cam.fov = 50.0
		cam.far = 3000.0
		add_child(cam)
		cam.make_current()
	_ui = Game.ui_layer(self)
	if Game.opts.has("no-menu"):
		# Testhilfe: Wiese ohne Menue (fuer Bildschirmfotos)
		_ui.visible = false
	_menu = MainMenu.new()
	_menu.focus_changed.connect(_on_focus)
	_menu.training_requested.connect(Game.start_race)
	_menu.race_requested.connect(_on_race_requested)
	_ui.add_child(_menu)
	_move_camera(1.0)


## Rennen: erst das Gluecksrad zeigen, das die Strecke auslost, dann starten.
func _on_race_requested() -> void:
	_menu.visible = false
	_focus = -1
	var wheel := TrackRoulette.new()
	wheel.finished.connect(_on_track_drawn)
	_ui.add_child(wheel)


func _on_track_drawn(track_id: StringName) -> void:
	Game.track_id = track_id
	Game.start_race()


func _on_focus(dragon_index: int) -> void:
	_focus = dragon_index


func _process(delta: float) -> void:
	_t += delta
	_move_camera(minf(delta * 1.6, 1.0))


## Die Kamera pendelt langsam. Wird im Menue ein Drache gewaehlt, faehrt sie zu ihm hin.
func _move_camera(blend: float) -> void:
	if cam == null:
		return
	if Game.opts.has("cam"):
		# Testhilfe: feste Kamera, --cam=x,y,z,zielx,ziely,zielz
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
			# Sitzt der Drache auf dem Stalldach, schaut die Kamera von weiter oben und weiter weg.
			want_dist = 30.0
			want_height = d.global_position.y + 4.0
		# Immer von der offenen Wiese aus auf den Drachen schauen, damit weder Stall noch
		# Baeume zwischen Kamera und Drache stehen - auch wenn er laeuft oder fliegt.
		var dir := Vector3(6.0, 0.0, 34.0) - d.global_position
		dir.y = 0.0
		if dir.length() < 4.0:
			dir = Vector3(0, 0, 1)
		want_centre = atan2(dir.x, dir.z)
	elif not world.dragons.is_empty():
		# Uebersicht: beide Drachen im Bild behalten, wohin sie auch laufen oder fliegen.
		var points: Array[Vector3] = []
		for d in world.dragons:
			points.append(d.global_position)
		# Taucht das Ungeheuer auf, soll man es sehen.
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
	# Einem laufenden oder fliegenden Drachen zuegig folgen.
	_look = _look.lerp(want_look, minf(blend * (3.0 if _focus >= 0 else 1.0), 1.0))
	_dist = lerpf(_dist, want_dist, blend)
	_height = lerpf(_height, want_height, blend)
	_centre = lerp_angle(_centre, want_centre, blend)
	var ang := _centre + sin(_t * 0.09) * (0.4 if _focus < 0 else 0.18)
	var pos := _look + Vector3(sin(ang) * _dist, _height - _look.y, cos(ang) * _dist)
	pos.y = maxf(pos.y, world.height_at(pos.x, pos.z) + 1.5)
	cam.look_at_from_position(pos, _look)
	# Leicht nach links schwenken: der Drache steht dann rechts neben dem Menue statt dahinter.
	_pan = lerpf(_pan, 0.2 if _focus >= 0 else 0.13, blend)
	cam.rotate_object_local(Vector3.UP, _pan)
