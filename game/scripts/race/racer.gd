class_name Racer
extends Node3D
## A dragon in the race: flight physics, boost, headwind, track progress and laps.

signal lap_done(racer: Racer, lap_time: float)
signal finished(racer: Racer)
signal message(text: String, seconds: float, color: Color)

const BOOST_SECONDS := 2.4
const CORRIDOR := 48.0
const MAX_PITCH := 0.84

var def: DragonDefinition
var visual: DragonVisual
var pilot: Pilot
var path: TrackPath
var world: WorldBase
var index := 0
## Player index for humans, -1 for the AI opponent.
var player := -1
var laps := 3
## From difficulty "Normal" upwards the ring rules apply (hard). Track meters of all rings and
## the clear radius of each ring (in "Schwer" alternating large and small).
var hard := false
## Free flight: no laps and no rules of the rings; the dragon may leave the track as far as
## `corridor` allows.
var free := false
## How far from the track the dragon may fly before it is put back onto it.
var corridor := CORRIDOR
var gates := PackedFloat32Array()
var gate_radii := PackedFloat32Array()

var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var speed := 0.0
var boost := 0.0
## Set by the race every frame: push of the wind zone at the current position.
var wind_target := Vector3.ZERO
var wind := Vector3.ZERO
var in_wind := false

var offset := 0.0
var progress := 0.0
var lap := 0
var lap_time := 0.0
var best_lap := 0.0
var race_time := 0.0
var finish_time := -1.0
var place := 1
var active := false
var off_track := 0.0
## Counters for difficulty "Normal".
var bounces := 0
## How often a flying rock hit this dragon (track Saturnringe).
var rock_hits := 0
var penalties := 0
## How dirty the dragon is (0..1), see add_soil().
var soil := 0.0
## How many treats the dragon has eaten.
var treats_eaten := 0
## True while the dragon breathes fire or ice.
var breathing := false
## Set by the race every frame: true while the dragon is inside the breath of another dragon,
## and which kind of breath it is. Seconds spent in a stream are counted in chilled_time.
var chilled := false
var chilled_kind: DragonDefinition.BreathKind = DragonDefinition.BreathKind.FIRE
var chilled_time := 0.0
var breath_fx: Breath
## The rider on the dragon's back (null if the dragon has none).
var rider: RiderVisual

var _safe_progress := 0.0
var _wrong_way := 0.0
var _flap_wait := 0.0
var _steer := Vector2.ZERO
var _throttle := 0.0
var _was_chilled := false
var _breath_sound := 0.0
var _search := 0.0


func setup(definition: DragonDefinition, track: TrackPath, world_node: WorldBase, start_offset: float, lateral: Vector2) -> void:
	def = definition
	path = track
	world = world_node
	visual = DragonVisual.new()
	add_child(visual)
	visual.setup(def)
	visual.set_pose(DragonVisual.Pose.FLY)
	if Game.opts.has("soil"):
		# Test helper --soil=<0..1>: the dragons start this dirty.
		add_soil(float(Game.opts["soil"]))
	var rider_def := Riders.for_dragon(def.id)
	if rider_def != null:
		rider = visual.mount(rider_def)
		# On a layer of her own, so that the camera of her own player can leave her out.
		rider.set_layers(rider_layer(index))
	breath_fx = Breath.new()
	visual.head.add_child(breath_fx)
	breath_fx.setup(def.breath)
	# At the front of the mouth
	breath_fx.position = Vector3(0.0, -0.08, -1.15)
	progress = start_offset
	_safe_progress = start_offset
	_place_on_track(start_offset, lateral)
	speed = 0.0


## Render layer on which the rider of the dragon with this index is drawn. A camera that sits on
## the dragon leaves this layer out.
static func rider_layer(racer_index: int) -> int:
	return 1 << (4 + racer_index)


## Direction of flight.
func forward() -> Vector3:
	return -Basis.from_euler(Vector3(pitch, yaw, 0.0)).z


## Where the breath starts: a little in front of the dragon.
func mouth() -> Vector3:
	return global_position + forward() * 4.0


func is_finished() -> bool:
	return finish_time >= 0.0


func display_name() -> String:
	if player >= 0:
		return "Spieler %d (%s)" % [player + 1, def.display_name]
	return "%s (Computer)" % def.display_name


func eat_treat() -> void:
	boost = BOOST_SECONDS
	treats_eaten += 1
	if player >= 0:
		Sfx.play("treat")
		Sfx.play("boost", -4.0)
		Players.rumble(player, 0.4, 0.2, 0.25)
		message.emit("Lecker! Turbo!", 1.2, Color(1.0, 0.85, 0.2))


func _place_on_track(s: float, lateral: Vector2) -> void:
	offset = path.wrap_s(s)
	position = path.point(s, lateral)
	var f := path.tan_at(s)
	yaw = atan2(-f.x, -f.z)
	pitch = asin(clampf(f.y, -1.0, 1.0))
	roll = 0.0
	wind = Vector3.ZERO
	_apply_transform()


## A flying rock hits the dragon: it keeps only the share `keep` of its speed. A boost is over.
func hit_by_rock(keep: float, text: String) -> void:
	rock_hits += 1
	speed *= clampf(keep, 0.0, 1.0)
	boost = 0.0
	if player >= 0:
		Players.rumble(player, 0.9, 0.9, 0.4)
		message.emit(text, 1.5, Color(1.0, 0.7, 0.4))


## The dragon gets dirtier (pigeon droppings); it only shows, it does not slow the dragon down.
func add_soil(amount: float) -> void:
	soil = clampf(soil + amount, 0.0, 1.0)
	if visual != null:
		visual.set_soil(soil)


func _process(delta: float) -> void:
	if not active:
		visual.flap_rate = 1.5
		visual.flap_amp = 0.85
		_apply_transform()
		return
	# The flight physics runs in small fixed substeps. This keeps it stable even with
	# stutters or in fast-forward (test runs).
	var remaining := minf(delta, 1.0)
	while remaining > 0.0001:
		var dt := minf(remaining, 0.035)
		_step(dt)
		remaining -= dt
		if not active:
			break
	_apply_transform()
	_animate(minf(delta, 0.1))


func _step(dt: float) -> void:
	if not is_finished():
		race_time += dt
		lap_time += dt

	pilot.dt = dt
	_steer = pilot.steer()
	_throttle = pilot.throttle()
	var brake := pilot.brake()
	breathing = pilot.breath() and not is_finished()

	# Steering: yaw directly, pitch springs back to level, roll follows the turn.
	var agility := def.turn_rate * (0.8 if boost > 0.0 else 1.0)
	yaw -= _steer.x * agility * dt
	pitch += (_steer.y * MAX_PITCH - pitch) * minf(dt * 3.4, 1.0)
	roll = lerpf(roll, -_steer.x * deg_to_rad(54.0), minf(dt * 4.5, 1.0))

	# Speed
	var target := def.cruise_speed + _throttle * (def.max_speed - def.cruise_speed) - brake * def.cruise_speed * 0.55
	target -= sin(pitch) * 9.0
	var accel := def.acceleration
	if boost > 0.0:
		boost -= dt
		target = def.max_speed * def.boost_factor
		accel *= 3.0
	if speed > target:
		accel = 20.0
	# Inside the breath of another dragon: slowed down for as long as the stream hits. A boost
	# does not protect against it.
	if chilled:
		chilled_time += dt
		var slow := def.cruise_speed * Breath.SLOW_FACTOR
		if target > slow:
			target = slow
			accel = Breath.BRAKE
	if chilled and not _was_chilled and player >= 0:
		Sfx.play("wind_hit", -3.0, 1.3)
		Players.rumble(player, 0.5, 0.6, 0.35)
		var fire := chilled_kind == DragonDefinition.BreathKind.FIRE
		message.emit("Feuer! Weich aus!" if fire else "Eis! Weich aus!", 1.2, Color(1.0, 0.6, 0.25) if fire else Color(0.7, 0.9, 1.0))
	_was_chilled = chilled
	speed = move_toward(speed, target, accel * dt)

	# Headwind pushes the dragon back
	var was_in_wind := in_wind
	in_wind = wind_target.length() > 8.0
	wind = wind.lerp(wind_target, minf(dt * 5.0, 1.0))
	if in_wind and not was_in_wind and player >= 0:
		Sfx.play("wind_hit")
		Players.rumble(player, 0.2, 0.7, 0.4)
		message.emit("Gegenwind! Weich aus!", 1.4, Color(0.75, 0.9, 1.0))

	var fwd := -Basis.from_euler(Vector3(pitch, yaw, 0.0)).z
	position += (fwd * speed + wind) * dt

	# Ground, ceiling and obstacles
	var ground := world.height_at(position.x, position.z) + world.floor_margin
	if position.y < ground:
		position.y = lerpf(position.y, ground, minf(dt * 10.0, 1.0))
		pitch = maxf(pitch, 0.2)
	if position.y > world.ceiling:
		position.y = lerpf(position.y, world.ceiling, minf(dt * 4.0, 1.0))
		pitch = minf(pitch, -0.1)
	var pushed := world.push_out(position, 4.5)
	if not pushed.is_equal_approx(position):
		position = pushed
		speed = maxf(speed - 60.0 * dt, def.cruise_speed * 0.45)

	_track(dt, fwd)


func _track(dt: float, fwd: Vector3) -> void:
	var s := path.closest(position, offset, 80.0)
	if free:
		# Far from the track the nearest point may lie anywhere on it: look along all of it now
		# and then.
		_search -= dt
		if _search <= 0.0:
			_search = 0.2
			s = path.closest(position, offset, path.length * 0.5)
	var before := offset
	progress += path.delta(offset, s)
	offset = s
	if hard and not is_finished() and _check_gates(before, s):
		return
	var dist := position.distance_to(path.pos_at(s))
	if dist < corridor:
		off_track = 0.0
		_safe_progress = progress if free else maxf(_safe_progress, progress - 25.0)
	else:
		off_track += dt
		if off_track > 4.0:
			respawn()
			return
	if free:
		return
	if fwd.dot(path.tan_at(s)) < -0.35:
		_wrong_way += dt
		if _wrong_way > 1.5 and player >= 0:
			_wrong_way = 0.0
			message.emit("Falsche Richtung!", 1.5, Color(1.0, 0.4, 0.3))
	else:
		_wrong_way = 0.0

	if not is_finished() and progress >= (lap + 1) * path.length:
		lap += 1
		if best_lap <= 0.0 or lap_time < best_lap:
			best_lap = lap_time
		lap_done.emit(self, lap_time)
		lap_time = 0.0
		if lap >= laps:
			finish_time = race_time
			finished.emit(self)


## Difficulty "Normal": checks every ring whose plane was crossed in this step.
## At the frame the dragon bounces off and loses speed; a skipped ring costs 100 m.
## Returns true if the dragon was moved.
func _check_gates(before: float, now: float) -> bool:
	for i in gates.size():
		var g := gates[i]
		var gate_radius := gate_radii[i]
		var to_gate := path.delta(before, g)
		var past := path.delta(g, now)
		if to_gate <= 0.0 or to_gate > 40.0 or past < 0.0 or past > 40.0:
			continue
		var centre := path.pos_at(g)
		var tangent := path.tan_at(g)
		var lateral := position - centre
		lateral -= tangent * lateral.dot(tangent)
		var d := lateral.length()
		if d <= gate_radius - 1.0:
			return false
		boost = 0.0
		wind = Vector3.ZERO
		if d <= gate_radius + 4.6:
			# Bounced off the frame: a bit back and towards the ring center.
			position = centre - tangent * 9.0 + lateral.normalized() * (gate_radius - 6.5)
			yaw = atan2(-tangent.x, -tangent.z)
			pitch = asin(clampf(tangent.y, -1.0, 1.0))
			speed *= 0.45
			var s2 := path.closest(position, g - 9.0, 40.0)
			progress += path.delta(offset, s2)
			offset = s2
			bounces += 1
			if Game.opts.has("race-log"):
				print("Bounced off: ", def.display_name, " at ", int(g), " m, distance ", snappedf(d, 0.1))
			if player >= 0:
				Sfx.play("wind_hit", 2.0, 1.5)
				Players.rumble(player, 0.8, 0.8, 0.35)
				message.emit("Autsch! Am Ring abgeprallt", 1.4, Color(1.0, 0.6, 0.3))
		else:
			# Ring skipped: 100 m penalty.
			progress = progress - past - 100.0
			_safe_progress = minf(_safe_progress, progress)
			_place_on_track(progress, Vector2.ZERO)
			speed = def.cruise_speed * 0.6
			penalties += 1
			if Game.opts.has("race-log"):
				print("Ring missed: ", def.display_name, " at ", int(g), " m, distance ", snappedf(d, 0.1), " -> back to ", int(progress), " m")
			if player >= 0:
				Sfx.play("wind_hit", 0.0, 0.7)
				Players.rumble(player, 0.4, 1.0, 0.5)
				message.emit("Ring verpasst! 100 m zurück", 2.0, Color(1.0, 0.4, 0.3))
		_apply_transform()
		return true
	return false


## Resets the dragon to the last safe point of the track.
func respawn() -> void:
	progress = _safe_progress
	off_track = 0.0
	boost = 0.0
	_place_on_track(progress, Vector2.ZERO)
	speed = def.cruise_speed * 0.7
	if player >= 0:
		message.emit("Zurück auf die Strecke!", 1.5, Color(1.0, 0.8, 0.3))


func _apply_transform() -> void:
	basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	visual.rotation = Vector3(0.0, 0.0, roll)


func _animate(dt: float) -> void:
	var gliding := boost > 0.0 or pitch < -0.3
	var want_amp := 0.3 if gliding else lerpf(0.8, 1.0, _throttle)
	var want_rate := 2.4 if boost > 0.0 else lerpf(1.15, 1.85, _throttle)
	visual.flap_amp = lerpf(visual.flap_amp, want_amp, minf(dt * 3.0, 1.0))
	visual.flap_rate = lerpf(visual.flap_rate, want_rate, minf(dt * 3.0, 1.0))
	visual.look = visual.look.lerp(_steer, minf(dt * 5.0, 1.0))
	visual.breath = 1.0 if breathing else 0.0
	if rider != null:
		# The rider looks into the curve.
		rider.look = lerpf(rider.look, -_steer.x, minf(dt * 4.0, 1.0))
	breath_fx.set_active(breathing)
	if breathing and player >= 0:
		_breath_sound -= dt
		if _breath_sound <= 0.0:
			_breath_sound = 0.55
			Sfx.play("fire" if def.breath == DragonDefinition.BreathKind.FIRE else "ice", -5.0)
	elif not breathing:
		_breath_sound = 0.0
	if player >= 0:
		_flap_wait -= dt * visual.flap_rate
		if _flap_wait <= 0.0:
			_flap_wait = 1.0
			Sfx.play("flap", -16.0 + 6.0 * visual.flap_amp, 0.9 + randf() * 0.2)
