class_name MeadowDragon
extends Node3D
## Ein Drache auf der Drachenwiese, der sich selbststaendig beschaeftigt: fressen, trinken,
## umherlaufen, eine Runde fliegen, unter dem Baum schlafen, in den Stall gehen.
##
## Jede Beschaeftigung ist eine Folge einfacher Schritte (laufen, drehen, fressen ...).
## Ist die Folge abgearbeitet, sucht sich der Drache etwas Neues. Stationen sind immer nur
## von einem Drachen belegt, daher frisst der eine, waehrend der andere z. B. trinkt.

enum Act { IDLE, WALK, TURN, EAT, SLEEP, FLY }

const WALK_SPEED := 3.6
const STRIDE := 3.0
const FLY_SPEED := 15.0

var visual: DragonVisual
var world: MeadowWorld
var index := 0
var station: Station
## Was der Drache gerade tut (fuer Anzeige und Tests).
var activity := ""

var _rng := RandomNumberGenerator.new()
var _steps: Array[Dictionary] = []
var _act: Act = Act.IDLE
var _timer := 0.0
var _target := Vector3.ZERO
var _yaw := 0.0
var _want_yaw := 0.0
var _wait := 0.0
var _last_plan := ""
var _path := PackedVector3Array()
var _path_at := PackedFloat32Array()
var _path_pos := 0.0
var _speed := 0.0
var _zzz: Label3D
var _t := 0.0
var _sleep_total := 0.0


func setup(definition: DragonDefinition, meadow: MeadowWorld, dragon_index: int) -> void:
	world = meadow
	index = dragon_index
	_rng.seed = 77 + dragon_index * 131
	visual = DragonVisual.new()
	add_child(visual)
	visual.setup(definition)
	visual.set_pose(DragonVisual.Pose.STAND)
	_zzz = Label3D.new()
	_zzz.text = "z Z z"
	_zzz.font_size = 120
	_zzz.pixel_size = 0.012
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.modulate = Color(0.85, 0.92, 1.0)
	_zzz.outline_size = 24
	_zzz.outline_modulate = Color(0.1, 0.15, 0.3)
	_zzz.top_level = true
	_zzz.visible = false
	add_child(_zzz)


## Stellt den Drachen sofort an eine Station und laesst ihn dort beginnen.
func start_at(st: Station) -> void:
	station = st
	st.occupant = self
	position = st.stand_point
	var dir := st.look_point - st.stand_point
	_yaw = atan2(-dir.x, -dir.z)
	rotation = Vector3(0, _yaw, 0)
	activity = "eat" if st.kind == Station.Kind.FEED else "drink"
	_last_plan = activity
	_steps = [
		{"act": Act.IDLE, "time": 1.0 + index * 2.5},
		{"act": Act.EAT, "time": _rng.randf_range(6.0, 9.0)},
		{"act": Act.IDLE, "time": 1.5},
	]
	_next()


## Fuer weitere Drachen ohne feste Startstation: an einem freien Platz beginnen.
func start_free(pos: Vector3) -> void:
	position = pos
	_yaw = _rng.randf() * TAU
	rotation = Vector3(0, _yaw, 0)
	_next()


func is_flying() -> bool:
	return _act == Act.FLY


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	_t += dt
	match _act:
		Act.IDLE:
			_settle(dt)
			_timer -= dt
			if _timer <= 0.0:
				_next()
		Act.WALK:
			_walk(dt)
		Act.TURN:
			_settle(dt)
			var err := wrapf(_want_yaw - _yaw, -PI, PI)
			_yaw += clampf(err, -1.5 * dt, 1.5 * dt)
			visual.walk = 0.5
			visual.walk_phase += dt * 5.0
			if absf(err) < 0.04:
				visual.walk = 0.0
				_next()
		Act.EAT:
			_settle(dt)
			visual.eat = 1.0
			_timer -= dt
			if _timer <= 0.0:
				visual.eat = 0.0
				_next()
		Act.SLEEP:
			_settle(dt)
			visual.sleep = 1.0
			_timer -= dt
			_zzz.visible = visual.sleep > 0.5 and _timer > 1.0 and _timer < _sleep_total - 3.0
			if _zzz.visible:
				_zzz.global_position = visual.head.global_position + Vector3(0, 1.9 + sin(_t * 1.6) * 0.35, 0)
			if _timer <= 0.0:
				visual.sleep = 0.0
				_zzz.visible = false
				_next()
		Act.FLY:
			_fly(dt)
	if _act != Act.FLY:
		rotation.y = _yaw


## Am Boden: aufrecht ausrichten und der Bodenhoehe folgen.
func _settle(dt: float) -> void:
	rotation.x = lerpf(rotation.x, 0.0, minf(dt * 4.0, 1.0))
	rotation.z = lerpf(rotation.z, 0.0, minf(dt * 4.0, 1.0))
	position.y = lerpf(position.y, world.ground_at(position.x, position.z), minf(dt * 5.0, 1.0))


func _walk(dt: float) -> void:
	_settle(dt)
	var to := _target - position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.5:
		visual.walk = 0.0
		_next()
		return
	# Dem anderen Drachen kurz den Vortritt lassen, statt durch ihn hindurchzulaufen.
	var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	for other in world.dragons:
		if other == self or other.is_flying() or index < other.index:
			continue
		var gap := other.position - position
		gap.y = 0.0
		if gap.length() < 8.5 and gap.normalized().dot(fwd) > 0.45 and _wait < 3.5:
			_wait += dt
			visual.walk = 0.0
			return
	_wait = maxf(_wait - dt * 0.5, 0.0)
	var want := atan2(-to.x, -to.z)
	var err := wrapf(want - _yaw, -PI, PI)
	_yaw += clampf(err, -1.7 * dt, 1.7 * dt)
	# In engen Wendungen langsamer werden.
	var speed := WALK_SPEED * clampf(1.0 - absf(err) * 0.9, 0.2, 1.0)
	fwd = Vector3(-sin(_yaw), 0, -cos(_yaw))
	position += fwd * speed * dt
	visual.walk = 1.0
	visual.walk_phase += speed * dt / STRIDE * TAU


func _fly(dt: float) -> void:
	var total := _path_at[_path_at.size() - 1]
	var remaining := total - _path_pos
	var want_speed := FLY_SPEED
	if remaining < 18.0:
		want_speed = lerpf(4.5, FLY_SPEED, remaining / 18.0)
	_speed = move_toward(_speed, want_speed, 7.0 * dt)
	_path_pos += _speed * dt
	if _path_pos >= total:
		position = _path[_path.size() - 1]
		visual.air = 0.0
		_next()
		return
	var p := _sample(_path_pos)
	var ahead := _sample(minf(_path_pos + 1.5, total))
	var tangent := (ahead - p).normalized()
	position = p
	visual.air = 1.0 if remaining > 10.0 else 0.0
	visual.flap_rate = 1.9 if _path_pos < 25.0 or remaining < 20.0 else 1.4
	visual.flap_amp = 1.0
	var want := atan2(-tangent.x, -tangent.z)
	var err := wrapf(want - _yaw, -PI, PI)
	var turn := clampf(err, -2.2 * dt, 2.2 * dt)
	_yaw += turn
	# In die Kurve legen und der Steigung folgen; beim Landen wieder aufrichten.
	var level := clampf(remaining / 12.0, 0.0, 1.0) * clampf(_path_pos / 8.0, 0.0, 1.0)
	var bank := clampf(turn / maxf(dt, 0.001) * 0.55, -0.6, 0.6) * level
	rotation = Vector3(
			lerpf(rotation.x, asin(clampf(tangent.y, -1.0, 1.0)) * 0.8 * level, minf(dt * 4.0, 1.0)),
			_yaw,
			lerpf(rotation.z, bank, minf(dt * 3.0, 1.0)))


func _sample(d: float) -> Vector3:
	var i := 0
	var lo := 0
	var hi := _path_at.size() - 1
	while hi - lo > 1:
		i = (lo + hi) / 2
		if _path_at[i] <= d:
			lo = i
		else:
			hi = i
	var span := _path_at[hi] - _path_at[lo]
	return _path[lo].lerp(_path[hi], (d - _path_at[lo]) / maxf(span, 0.001))


# ---------------------------------------------------------------- Schritte und Plaene

func _next() -> void:
	if _steps.is_empty():
		_plan()
	var step: Dictionary = _steps.pop_front()
	_act = step["act"]
	match _act:
		Act.IDLE:
			_timer = step["time"]
		Act.WALK:
			_target = step["pos"]
			_wait = 0.0
		Act.TURN:
			_want_yaw = step["yaw"]
		Act.EAT:
			_timer = step["time"]
		Act.SLEEP:
			_timer = step["time"]
			_sleep_total = _timer
		Act.FLY:
			_build_flight(step["pos"])


func _release() -> void:
	if station != null and station.occupant == self:
		station.occupant = null
	station = null


## Sucht die naechste Beschaeftigung aus. Belegte Stationen und die letzte Beschaeftigung
## werden uebersprungen, damit Abwechslung entsteht.
func _plan() -> void:
	_release()
	var options := ["eat", "drink", "sleep", "stable", "fly", "wander", "wander"]
	var forced: String = Game.opts.get("meadow-plan", "")
	var choice := ""
	for attempt in 12:
		var pick: String = options[_rng.randi() % options.size()]
		if forced != "" and attempt == 0 and _last_plan != forced:
			pick = forced
		if pick == _last_plan:
			continue
		var kind := _station_kind(pick)
		if kind < 0:
			choice = pick
			break
		var st := world.station_of(kind)
		if st != null and st.occupant == null:
			station = st
			st.occupant = self
			choice = pick
			break
	if choice == "":
		choice = "wander"
	_last_plan = choice
	activity = choice
	if Game.opts.has("meadow-log"):
		print("Wiese: ", visual.def.display_name, " -> ", choice)
	_steps.clear()
	match choice:
		"eat", "drink":
			_walk_to(station.stand_point)
			_face(station.stand_point, station.look_point)
			_steps.append({"act": Act.EAT, "time": _rng.randf_range(6.0, 10.0)})
			_steps.append({"act": Act.IDLE, "time": 1.5})
		"sleep":
			# Unter dem Baum im Heunest
			_walk_to(station.stand_point)
			_face(station.stand_point, station.look_point)
			_steps.append({"act": Act.SLEEP, "time": _rng.randf_range(14.0, 22.0)})
			_steps.append({"act": Act.IDLE, "time": 3.0})
		"stable":
			# Durch das Tor hinein, umdrehen, im Heu ausruhen, wieder heraus
			_walk_to(world.stable_door())
			_steps.append({"act": Act.WALK, "pos": station.stand_point})
			_face(station.stand_point, world.stable_door())
			_steps.append({"act": Act.IDLE, "time": 2.0})
			_steps.append({"act": Act.SLEEP, "time": _rng.randf_range(9.0, 14.0)})
			_steps.append({"act": Act.IDLE, "time": 3.0})
			_steps.append({"act": Act.WALK, "pos": world.stable_door()})
		"fly":
			_steps.append({"act": Act.IDLE, "time": 1.0})
			_steps.append({"act": Act.FLY, "pos": world.random_spot(_rng)})
			_steps.append({"act": Act.IDLE, "time": 2.5})
		_:
			_walk_to(world.random_spot(_rng))
			_steps.append({"act": Act.IDLE, "time": _rng.randf_range(2.0, 5.0)})


func _station_kind(choice: String) -> int:
	match choice:
		"eat":
			return Station.Kind.FEED
		"drink":
			return Station.Kind.DRINK
		"sleep":
			return Station.Kind.REST
		"stable":
			return Station.Kind.STABLE
	return -1


func _walk_to(dest: Vector3) -> void:
	var from := position
	if not _steps.is_empty():
		for i in range(_steps.size() - 1, -1, -1):
			if _steps[i]["act"] == Act.WALK:
				from = _steps[i]["pos"]
				break
	for p in world.route(from, dest):
		_steps.append({"act": Act.WALK, "pos": p})


func _face(from: Vector3, look: Vector3) -> void:
	var dir := look - from
	_steps.append({"act": Act.TURN, "yaw": atan2(-dir.x, -dir.z)})


## Flugbahn: abheben, einen Bogen ueber die Wiese fliegen, am Ziel landen.
func _build_flight(dest: Vector3) -> void:
	var start := position
	var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var ctrl: Array[Vector3] = [start, start + fwd * 9.0 + Vector3(0, 4.5, 0)]
	var centre := Vector3(4.0, 0.0, 14.0)
	var radius := _rng.randf_range(24.0, 32.0)
	var height := _rng.randf_range(17.0, 25.0)
	var a0 := atan2(start.z + fwd.z * 16.0 - centre.z, start.x + fwd.x * 16.0 - centre.x)
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var sweep := _rng.randf_range(PI * 1.1, PI * 1.9)
	var n := 6
	for k in range(1, n + 1):
		var a := a0 + dir * sweep * float(k) / n
		var h := height * (0.75 + 0.25 * sin(PI * float(k) / (n + 1)))
		ctrl.append(centre + Vector3(cos(a) * radius, h, sin(a) * radius))
	var last := ctrl[ctrl.size() - 1]
	var approach := dest - last
	approach.y = 0.0
	approach = approach.normalized()
	ctrl.append(dest - approach * 13.0 + Vector3(0, 6.0, 0))
	ctrl.append(dest)
	_path.clear()
	_path_at.clear()
	var acc := 0.0
	for i in ctrl.size() - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(i + 2, ctrl.size() - 1)]
		for k in 16:
			var p := p1.cubic_interpolate(p2, p0, p3, float(k) / 16.0)
			if not _path.is_empty():
				acc += p.distance_to(_path[_path.size() - 1])
			_path.append(p)
			_path_at.append(acc)
	acc += dest.distance_to(_path[_path.size() - 1])
	_path.append(dest)
	_path_at.append(acc)
	_path_pos = 0.0
	_speed = 2.0
	visual.walk = 0.0
