class_name Departure
extends Node3D
## Start sequence before a race, played on the dragon meadow: the riders walk from their house
## to their dragons waiting in front of it, mount them, and the dragons take off and fly away.
## The king sees them off. A (or Enter) skips the sequence.

signal finished

## Seconds: talking before they set off, mounting, flying away, and when skipping is allowed.
const WAIT := 0.7
const MOUNT := 0.9
const FLIGHT := 3.4
const SKIP_AFTER := 0.8
const WALK_SPEED := 4.3
const STRIDE := 1.35

enum Phase { WAIT, WALK, MOUNT, FLY, DONE }

var world: MeadowWorld
var phase: Phase = Phase.WAIT
var time := 0.0
## The dragons taking part and their riders, in the same order.
var dragons: Array[MeadowDragon] = []
var riders: Array[RiderVisual] = []

var _phase_time := 0.0
var _routes: Array[PackedVector3Array] = []
var _walked: Array[float] = []
var _lengths: Array[float] = []
var _from: Array[Vector3] = []
var _starts: Array[Vector3] = []
var _yaws: Array[float] = []
var _look := Vector3.ZERO
var _hint: Label


## Direction in which the dragons take off: away from the house, across the meadow.
static func flight_direction() -> Vector3:
	var b := MeadowWorld.riders_house_basis()
	return (b.x * 0.9 - b.z * 0.45).normalized()


## Sets the scene: the dragons taking part wait in front of the riders' house, side by side.
func setup(meadow: MeadowWorld, dragon_ids: Array[StringName]) -> void:
	name = "Departure"
	world = meadow
	world.stop_rider_lives()
	var door := world.riders_door()
	var b := MeadowWorld.riders_house_basis()
	var front := b.x
	var along := b.z
	var fly := flight_direction()
	var taking: Array[MeadowDragon] = []
	for id in dragon_ids:
		for d in world.dragons:
			if d.visual.def.id == id and not taking.has(d) and world.riders.has(id):
				taking.append(d)
				break
	for i in taking.size():
		var d := taking[i]
		var side := (float(i) - (taking.size() - 1) * 0.5) * 2.0
		var spot := door + front * 10.5 + along * side * 7.5
		# The dragons look across the meadow - the way they will fly off.
		var yaw := atan2(-fly.x, -fly.z)
		d.hold_at(spot, yaw)
		dragons.append(d)
		_starts.append(d.position)
		_yaws.append(yaw)
		var rider: RiderVisual = world.riders[d.visual.def.id]
		riders.append(rider)
		# Route: from where she stands to the side of her dragon that faces the house.
		var route := PackedVector3Array()
		route.append(rider.position)
		route.append(_on_ground(spot - front * 2.7 - fly * 0.3))
		_routes.append(route)
		var total := 0.0
		for k in range(1, route.size()):
			total += route[k - 1].distance_to(route[k])
		_lengths.append(total)
		_walked.append(0.0)
		_from.append(Vector3.ZERO)
	var king := world.show_king()
	king.position = _on_ground(door + front * 5.0 - along * 13.0)
	var to_dragons := door + front * 10.5 - king.position
	king.rotation.y = atan2(-to_dragons.x, -to_dragons.z)
	king.set_pose(RiderVisual.Pose.SALUTE)
	_look = door + front * 8.0 + Vector3(0, 2.0, 0)


func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, world.height_at(p.x, p.z), p.z)


## Small note at the bottom of the screen.
func add_hint(layer: Node) -> void:
	_hint = UiKit.label("A  überspringen", 24, UiKit.MUTED)
	UiKit.pin(_hint, 1.0, 1.0, Vector2(-40, -36))
	layer.add_child(_hint)


func _exit_tree() -> void:
	if _hint != null and is_instance_valid(_hint):
		_hint.queue_free()


## Total duration of the sequence in seconds (without skipping).
func duration() -> float:
	var longest := 0.0
	for l in _lengths:
		longest = maxf(longest, l)
	return WAIT + longest / WALK_SPEED + MOUNT + FLIGHT


func skip() -> void:
	if phase != Phase.DONE and time >= SKIP_AFTER:
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		skip()
		get_viewport().set_input_as_handled()


func _set_phase(p: Phase) -> void:
	phase = p
	_phase_time = 0.0


func _finish() -> void:
	if phase == Phase.DONE:
		return
	_set_phase(Phase.DONE)
	finished.emit()


func _process(delta: float) -> void:
	if phase == Phase.DONE:
		return
	var dt := minf(delta, 0.1)
	time += dt
	_phase_time += dt
	match phase:
		Phase.WAIT:
			if _phase_time >= WAIT or riders.is_empty():
				for r in riders:
					r.set_pose(RiderVisual.Pose.WALK)
				_set_phase(Phase.WALK)
		Phase.WALK:
			var arrived := 0
			for i in riders.size():
				if _walk(i, dt):
					arrived += 1
			if arrived == riders.size():
				for i in riders.size():
					_from[i] = riders[i].position
					riders[i].set_pose(RiderVisual.Pose.RIDE)
				_set_phase(Phase.MOUNT)
		Phase.MOUNT:
			var k := clampf(_phase_time / MOUNT, 0.0, 1.0)
			for i in riders.size():
				# Up in an arc onto the saddle
				var seat := _seat_position(i)
				var p := _from[i].lerp(seat, smoothstep(0.0, 1.0, k))
				p.y += sin(PI * k) * 0.9
				riders[i].position = p
				riders[i].rotation.y = lerp_angle(riders[i].rotation.y, _yaws[i], minf(dt * 8.0, 1.0))
			if k >= 1.0:
				for i in riders.size():
					# From now on the rider sits firmly on her dragon.
					riders[i].visible = false
					dragons[i].visual.mount(riders[i].def)
					dragons[i].visual.air = 1.0
					dragons[i].visual.flap_rate = 2.1
					dragons[i].visual.flap_amp = 1.0
				_set_phase(Phase.FLY)
		Phase.FLY:
			for i in dragons.size():
				_fly(i, _phase_time + i * -0.25)
			if _phase_time >= FLIGHT:
				_finish()
	_look = _look.lerp(_focus(), minf(dt * 2.5, 1.0))


## Moves a rider along her route. Returns true when she has arrived.
func _walk(i: int, dt: float) -> bool:
	var rider := riders[i]
	if _walked[i] >= _lengths[i]:
		return true
	var step := WALK_SPEED * dt
	_walked[i] = minf(_walked[i] + step, _lengths[i])
	rider.walk_phase += step / STRIDE * TAU * 0.5
	var route := _routes[i]
	var left := _walked[i]
	for k in range(1, route.size()):
		var seg := route[k - 1].distance_to(route[k])
		if left <= seg or k == route.size() - 1:
			var p := route[k - 1].lerp(route[k], clampf(left / maxf(seg, 0.001), 0.0, 1.0))
			rider.position = _on_ground(p)
			var dir := route[k] - route[k - 1]
			rider.rotation.y = lerp_angle(rider.rotation.y, atan2(-dir.x, -dir.z), minf(dt * 8.0, 1.0))
			break
		left -= seg
	return _walked[i] >= _lengths[i]


## Where the rider's feet are when she sits in the saddle of dragon i.
func _seat_position(i: int) -> Vector3:
	var visual := dragons[i].visual
	var seat := visual.body.to_global(visual.seat)
	var rider := riders[i]
	return world.to_local(seat) - Vector3(0.0, rider.hip_height() - 0.06 * rider.def.height, 0.0)


## Take-off: a short run-up, then climbing steeply into the meadow.
func _fly(i: int, t: float) -> void:
	var d := dragons[i]
	var u := maxf(t, 0.0)
	var fwd := -Basis(Vector3.UP, _yaws[i]).z
	var p := _starts[i] + fwd * (3.0 * u + 4.2 * u * u) + Vector3.UP * (2.6 * u * u)
	d.position = p
	var climb := atan2(5.2 * u, 3.0 + 8.4 * u)
	d.rotation = Vector3(climb, _yaws[i], 0.0)


## What the camera looks at: the riders while they walk, then the dragons.
func _focus() -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	if phase == Phase.FLY:
		for d in dragons:
			sum += d.position + Vector3(0, 1.5, 0)
			count += 1
	else:
		for r in riders:
			sum += r.position + Vector3(0, 1.4, 0)
			count += 1
		for d in dragons:
			sum += d.position + Vector3(0, 2.0, 0)
			count += 1
	return sum / count if count > 0 else _look


## Places the camera of the meadow: inside the fence, off to the side, looking at the action.
func place_camera(cam: Camera3D) -> void:
	var b := MeadowWorld.riders_house_basis()
	# In the meadow between the lake and the stable, looking back at the house.
	var pos := world.riders_door() + b.x * 24.0 - b.z * 20.0
	pos.y = world.height_at(pos.x, pos.z) + 4.2
	cam.look_at_from_position(pos, _look)
	cam.fov = 44.0
