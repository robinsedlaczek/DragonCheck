class_name MeadowRider
extends Node
## What a rider does on the dragon meadow: mostly she stands talking next to the door of her
## house. Every now and then, when her dragon stands or lies on the meadow nearby, she walks over,
## strokes its neck for a few seconds and walks back to her place.

enum State { HOME, GO, STROKE, BACK }

const WALK_SPEED := 2.7
const STRIDE := 1.3
## She only sets off if her dragon is no further away than this (meters from her place).
const REACH := 60.0
## Where she stands next to the dragon: this far to its side and this far towards its head.
const SIDE := 2.5
const AHEAD := 1.3

var world: MeadowWorld
var figure: RiderVisual
var dragon: MeadowDragon
var state: State = State.HOME
## How often she has stroked her dragon so far.
var visits := 0
var stopped := false
## Seconds until she next looks whether her dragon can be visited.
var wait := 0.0

var _home := Vector3.ZERO
var _home_yaw := 0.0
var _home_look := 0.0
var _route: Array[Vector3] = []
var _timer := 0.0
var _dragon_at := Vector3.ZERO
var _lowered := false
var _rng := RandomNumberGenerator.new()


func setup(meadow: MeadowWorld, rider: RiderVisual, own_dragon: MeadowDragon, seed_value: int) -> void:
	name = "RiderLife_%s" % rider.def.id
	world = meadow
	figure = rider
	dragon = own_dragon
	_rng.seed = seed_value
	_home = rider.position
	_home_yaw = rider.rotation.y
	_home_look = rider.look
	wait = _rng.randf_range(12.0, 40.0)
	if Game.opts.has("rider-visit"):
		# Test helper: --rider-visit sends the riders off almost at once.
		wait = 1.5


func _process(delta: float) -> void:
	step(minf(delta, 0.1))


## Used by the tests, which advance the meadow by hand.
func step_for_test(dt: float) -> void:
	step(dt)


## Ends her own comings and goings (a sequence such as the departure takes over).
func stop() -> void:
	stopped = true
	if _lowered:
		dragon.visual.eat = 0.0
		_lowered = false
	if state == State.GO or state == State.STROKE:
		dragon.release_visit()
	state = State.HOME


func step(dt: float) -> void:
	if stopped:
		return
	match state:
		State.HOME:
			wait -= dt
			if wait <= 0.0:
				if not _set_off():
					wait = _rng.randf_range(6.0, 15.0)
		State.GO:
			if not dragon.is_waiting_for_visit() or _flat(dragon.position, _dragon_at) > 2.5:
				# The dragon went away after all: turn back.
				_go_home()
			elif _walk(dt):
				_begin_stroking()
		State.STROKE:
			_timer -= dt
			if _timer <= 0.0 or not dragon.is_waiting_for_visit():
				if _lowered:
					dragon.visual.eat = 0.0
					_lowered = false
				visits += 1
				dragon.release_visit()
				_go_home()
		State.BACK:
			if _walk(dt):
				figure.position = _home
				figure.rotation.y = _home_yaw
				figure.look = _home_look
				figure.set_pose(RiderVisual.Pose.TALK)
				state = State.HOME
				wait = _rng.randf_range(45.0, 100.0)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Where she stands to stroke the dragon: beside its shoulder, on the side she comes from.
func stroke_spot() -> Vector3:
	var forward := -Basis(Vector3.UP, dragon.rotation.y).z
	var right := forward.cross(Vector3.UP)
	var side := 1.0 if (figure.position - dragon.position).dot(right) >= 0.0 else -1.0
	var p := dragon.position + right * side * SIDE + forward * AHEAD
	return Vector3(p.x, world.height_at(p.x, p.z), p.z)


## Starts a visit if the dragon can be visited right now. Returns true if she sets off.
func _set_off() -> bool:
	if not dragon.can_be_visited() or _flat(dragon.position, _home) > REACH:
		return false
	var spot := stroke_spot()
	var route := world.route(figure.position, spot)
	var length := 0.0
	var from := figure.position
	for p in route:
		length += _flat(from, p)
		from = p
	var stroke := _rng.randf_range(5.0, 8.0)
	if not dragon.wait_for_visit(length / WALK_SPEED + stroke + 3.0):
		return false
	_route = route
	_timer = stroke
	_dragon_at = dragon.position
	figure.set_pose(RiderVisual.Pose.WALK)
	state = State.GO
	return true


func _begin_stroking() -> void:
	# The comforting pose strokes with the left hand, slightly to the left: so she turns to the
	# dragon's neck with it a little to her left.
	var forward := -Basis(Vector3.UP, dragon.rotation.y).z
	var neck := dragon.position + forward * 2.0
	var to := neck - figure.position
	figure.rotation.y = atan2(-to.x, -to.z) - 0.35
	figure.set_pose(RiderVisual.Pose.COMFORT)
	# An awake dragon lowers its head a little to her.
	if dragon.is_awake_and_idle():
		dragon.visual.eat = 0.3
		_lowered = true
	state = State.STROKE


func _go_home() -> void:
	_route = world.route(figure.position, _home)
	figure.set_pose(RiderVisual.Pose.WALK)
	state = State.BACK


## Walks along the route. Returns true when its end is reached.
func _walk(dt: float) -> bool:
	var left := WALK_SPEED * dt
	figure.walk_phase += left / STRIDE * PI
	while left > 0.0 and not _route.is_empty():
		var target := _route[0]
		var to := Vector3(target.x - figure.position.x, 0.0, target.z - figure.position.z)
		var dist := to.length()
		if dist <= left:
			figure.position = Vector3(target.x, world.height_at(target.x, target.z), target.z)
			left -= dist
			_route.remove_at(0)
			continue
		var dir := to / dist
		var p := figure.position + dir * left
		figure.position = Vector3(p.x, world.height_at(p.x, p.z), p.z)
		figure.rotation.y = lerp_angle(figure.rotation.y, atan2(-dir.x, -dir.z), minf(dt * 8.0, 1.0))
		left = 0.0
	return _route.is_empty()
