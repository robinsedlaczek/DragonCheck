class_name Racer
extends Node3D
## Ein Drache im Rennen: Flugphysik, Turbo, Gegenwind, Streckenfortschritt und Runden.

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
## Spielerindex bei Menschen, -1 beim Computergegner.
var player := -1
var laps := 3
## Ab Schwierigkeit "Normal" gelten die Ringregeln (hard). Streckenmeter aller Ringe und
## der lichte Radius jedes Rings (in "Schwer" abwechselnd gross und klein).
var hard := false
var gates := PackedFloat32Array()
var gate_radii := PackedFloat32Array()

var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var speed := 0.0
var boost := 0.0
## Wird vom Rennen jedes Bild gesetzt: Schub der Windzone an der aktuellen Position.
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
## Zaehler fuer die Schwierigkeit "Normal".
var bounces := 0
var penalties := 0
## Wie viele Leckerlis der Drache gefressen hat.
var treats_eaten := 0

var _safe_progress := 0.0
var _wrong_way := 0.0
var _flap_wait := 0.0
var _steer := Vector2.ZERO
var _throttle := 0.0


func setup(definition: DragonDefinition, track: TrackPath, world_node: WorldBase, start_offset: float, lateral: Vector2) -> void:
	def = definition
	path = track
	world = world_node
	visual = DragonVisual.new()
	add_child(visual)
	visual.setup(def)
	visual.set_pose(DragonVisual.Pose.FLY)
	progress = start_offset
	_safe_progress = start_offset
	_place_on_track(start_offset, lateral)
	speed = 0.0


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


func _process(delta: float) -> void:
	if not active:
		visual.flap_rate = 1.5
		visual.flap_amp = 0.85
		_apply_transform()
		return
	# Die Flugphysik laeuft in kleinen festen Teilschritten. So bleibt sie auch bei
	# Rucklern oder im Zeitraffer (Testlaeufe) stabil.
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

	# Lenken: Gieren direkt, Nicken federt in die Waagerechte zurueck, Rollen folgt der Kurve.
	var agility := def.turn_rate * (0.8 if boost > 0.0 else 1.0)
	yaw -= _steer.x * agility * dt
	pitch += (_steer.y * MAX_PITCH - pitch) * minf(dt * 3.4, 1.0)
	roll = lerpf(roll, -_steer.x * deg_to_rad(54.0), minf(dt * 4.5, 1.0))

	# Tempo
	var target := def.cruise_speed + _throttle * (def.max_speed - def.cruise_speed) - brake * def.cruise_speed * 0.55
	target -= sin(pitch) * 9.0
	var accel := def.acceleration
	if boost > 0.0:
		boost -= dt
		target = def.max_speed * def.boost_factor
		accel *= 3.0
	if speed > target:
		accel = 20.0
	speed = move_toward(speed, target, accel * dt)

	# Gegenwind drueckt den Drachen zurueck
	var was_in_wind := in_wind
	in_wind = wind_target.length() > 8.0
	wind = wind.lerp(wind_target, minf(dt * 5.0, 1.0))
	if in_wind and not was_in_wind and player >= 0:
		Sfx.play("wind_hit")
		Players.rumble(player, 0.2, 0.7, 0.4)
		message.emit("Gegenwind! Weich aus!", 1.4, Color(0.75, 0.9, 1.0))

	var fwd := -Basis.from_euler(Vector3(pitch, yaw, 0.0)).z
	position += (fwd * speed + wind) * dt

	# Boden, Decke und Hindernisse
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
	var before := offset
	progress += path.delta(offset, s)
	offset = s
	if hard and not is_finished() and _check_gates(before, s):
		return
	var dist := position.distance_to(path.pos_at(s))
	if dist < CORRIDOR:
		off_track = 0.0
		_safe_progress = maxf(_safe_progress, progress - 25.0)
	else:
		off_track += dt
		if off_track > 4.0:
			respawn()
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


## Schwierigkeit "Normal": prueft jeden Ring, dessen Ebene in diesem Schritt ueberquert wurde.
## Am Rahmen prallt der Drache ab und verliert Tempo; ein ausgelassener Ring kostet 100 m.
## Gibt true zurueck, wenn der Drache versetzt wurde.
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
			# Am Rahmen abgeprallt: ein Stueck zurueck und zur Ringmitte hin.
			position = centre - tangent * 9.0 + lateral.normalized() * (gate_radius - 6.5)
			yaw = atan2(-tangent.x, -tangent.z)
			pitch = asin(clampf(tangent.y, -1.0, 1.0))
			speed *= 0.45
			var s2 := path.closest(position, g - 9.0, 40.0)
			progress += path.delta(offset, s2)
			offset = s2
			bounces += 1
			if Game.opts.has("race-log"):
				print("Abgeprallt: ", def.display_name, " bei ", int(g), " m, Abstand ", snappedf(d, 0.1))
			if player >= 0:
				Sfx.play("wind_hit", 2.0, 1.5)
				Players.rumble(player, 0.8, 0.8, 0.35)
				message.emit("Autsch! Am Ring abgeprallt", 1.4, Color(1.0, 0.6, 0.3))
		else:
			# Ring ausgelassen: 100 m Strafe.
			progress = progress - past - 100.0
			_safe_progress = minf(_safe_progress, progress)
			_place_on_track(progress, Vector2.ZERO)
			speed = def.cruise_speed * 0.6
			penalties += 1
			if Game.opts.has("race-log"):
				print("Ring verpasst: ", def.display_name, " bei ", int(g), " m, Abstand ", snappedf(d, 0.1), " -> zurueck auf ", int(progress), " m")
			if player >= 0:
				Sfx.play("wind_hit", 0.0, 0.7)
				Players.rumble(player, 0.4, 1.0, 0.5)
				message.emit("Ring verpasst! 100 m zurück", 2.0, Color(1.0, 0.4, 0.3))
		_apply_transform()
		return true
	return false


## Setzt den Drachen an den letzten sicheren Punkt der Strecke zurueck.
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
	if player >= 0:
		_flap_wait -= dt * visual.flap_rate
		if _flap_wait <= 0.0:
			_flap_wait = 1.0
			Sfx.play("flap", -16.0 + 6.0 * visual.flap_amp, 0.9 + randf() * 0.2)
