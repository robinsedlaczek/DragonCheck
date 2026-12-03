class_name MeadowDragon
extends Node3D
## A dragon on the dragon meadow that keeps itself busy on its own: eating, drinking,
## wandering around, flying, landing on the stable roof, flying along with the birds, swimming
## in the pond and hunting fish, playing ball, sleeping under the tree, going into the stable.
##
## Every activity is a sequence of simple steps (walk, turn, eat ...).
## Once the sequence is finished, the dragon randomly picks something new. The randomness is
## restarted on every visit to the meadow, so things play out differently each time.

enum Act { IDLE, WALK, TURN, EAT, SLEEP, FLY, FOLLOW, SWIM, BALL, STARTLE, FIGHT }

const WALK_SPEED := 3.6
const STRIDE := 3.0
const FLY_SPEED := 15.0
const PLANS := ["eat", "drink", "sleep", "stable", "roof", "ball", "swim", "birds", "fly", "wander", "wander"]

var visual: DragonVisual
var world: MeadowWorld
## True while a sequence (the departure for a race) moves the dragon instead of its own plans.
var scripted := false
var _visited := false
var index := 0
var station: Station
## What the dragon is currently doing (for display and tests).
var activity := ""

## Counters for tests and statistics.
var fish_caught := 0
var ball_kicks := 0

var _rng := RandomNumberGenerator.new()
var _steps: Array[Dictionary] = []
var _act: Act = Act.IDLE
var _timer := 0.0
var _target := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _want_yaw := 0.0
var _wait := 0.0
var _last_plan := ""
var _forced_plan := ""
var _path := PackedVector3Array()
var _path_at := PackedFloat32Array()
var _path_pos := 0.0
var _speed := 0.0
## Standing height when the dragon is not standing on the ground (stable roof); NAN = terrain.
var _floor := NAN
var _zzz: Label3D
var _t := 0.0
var _sleep_total := 0.0
var _kicks_left := 0
var _nudge := 0.0
var _fish: MeadowFish
var _monster: MeadowMonster
## Counters: how often the lake monster has snapped at this dragon and how often it fought back.
var scares := 0
var fights := 0


func setup(definition: DragonDefinition, meadow: MeadowWorld, dragon_index: int) -> void:
	world = meadow
	index = dragon_index
	if Game.opts.has("meadow-seed"):
		_rng.seed = int(Game.opts["meadow-seed"]) + dragon_index * 131
	else:
		_rng.randomize()
	visual = DragonVisual.new()
	add_child(visual)
	visual.setup(definition)
	visual.set_pose(DragonVisual.Pose.STAND)
	_zzz = Label3D.new()
	_zzz.text = "z Z z"
	_zzz.font = UiKit.font(true)
	_zzz.font_size = 120
	_zzz.pixel_size = 0.012
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.modulate = Color(0.85, 0.92, 1.0)
	_zzz.outline_size = 24
	_zzz.outline_modulate = Color(0.1, 0.15, 0.3)
	_zzz.top_level = true
	_zzz.visible = false
	add_child(_zzz)


## Takes the dragon out of its own life and stands it at a spot, looking in a direction. From
## then on whoever called this moves it.
func hold_at(pos: Vector3, yaw: float) -> void:
	scripted = true
	_release()
	_steps.clear()
	_act = Act.IDLE
	visual.eat = 0.0
	visual.sleep = 0.0
	visual.walk = 0.0
	visual.bite = 0.0
	visual.set_pose(DragonVisual.Pose.STAND)
	_zzz.visible = false
	position = Vector3(pos.x, world.ground_at(pos.x, pos.z), pos.z)
	_yaw = yaw
	rotation = Vector3(0.0, yaw, 0.0)
	activity = "departure"


## Can its rider come over and stroke it right now? Only when it stands, eats or sleeps on the
## open meadow - not in the air, in the lake, in the stable or while playing.
func can_be_visited() -> bool:
	if scripted or not (_act == Act.IDLE or _act == Act.EAT or _act == Act.SLEEP):
		return false
	if position.y > world.height_at(position.x, position.z) + 1.2:
		return false
	var in_stable := absf(position.x - MeadowWorld.STABLE.x) < MeadowWorld.STABLE_SIZE.x * 0.5 + 1.5 \
			and absf(position.z - MeadowWorld.STABLE.z) < MeadowWorld.STABLE_SIZE.z * 0.5 + 1.5
	var at_lake := Vector2(position.x - MeadowWorld.POND.x, position.z - MeadowWorld.POND.z).length() < MeadowWorld.POND_RADIUS + 3.0
	return not in_stable and not at_lake


## Asks the dragon to stay where it is for this many seconds, because its rider is coming.
## Returns true if it waits.
func wait_for_visit(seconds: float) -> bool:
	if not can_be_visited():
		return false
	_timer = maxf(_timer, seconds)
	if _act == Act.SLEEP:
		_sleep_total = maxf(_sleep_total, _timer)
	_visited = true
	return true


## Is it (still) waiting for its rider?
func is_waiting_for_visit() -> bool:
	return _visited and not scripted and (_act == Act.IDLE or _act == Act.EAT or _act == Act.SLEEP)


func is_awake_and_idle() -> bool:
	return _act == Act.IDLE


## The visit is over: an awake dragon soon goes on with its day.
func release_visit() -> void:
	if _visited and (_act == Act.IDLE or _act == Act.EAT):
		_timer = minf(_timer, 1.5)
	_visited = false


## Starts at a free spot with a random first activity.
func start_free(pos: Vector3) -> void:
	position = Vector3(pos.x, world.ground_at(pos.x, pos.z), pos.z)
	_yaw = _rng.randf() * TAU
	rotation = Vector3(0, _yaw, 0)
	_steps = [{"act": Act.IDLE, "time": _rng.randf_range(0.5, 3.0)}]
	_next()


func is_flying() -> bool:
	return _act == Act.FLY or _act == Act.FOLLOW


## Is the dragon currently drinking or swimming? Then the lake monster can snap at it.
func is_at_lake() -> bool:
	if _act == Act.SWIM:
		return true
	return _act == Act.EAT and station != null and station.kind == Station.Kind.DRINK


## The lake monster surfaces and snaps: jump back startled and - if fight - fight back.
func monster_attack(monster: MeadowMonster, fight: bool) -> void:
	if scripted:
		return
	_monster = monster
	var swimming := _act == Act.SWIM
	activity = "monster"
	scares += 1
	visual.eat = 0.0
	visual.walk = 0.0
	_fish = null
	_steps.clear()
	_steps.append({"act": Act.STARTLE, "time": 0.9})
	if fight:
		fights += 1
		_steps.append({"act": Act.FIGHT, "time": 40.0})
	else:
		_steps.append({"act": Act.IDLE, "time": 2.5})
	if swimming and station != null:
		_steps.append({"act": Act.WALK, "pos": station.stand_point})
	_steps.append({"act": Act.IDLE, "time": _rng.randf_range(1.5, 3.0)})
	_next()


## Can the dragon currently be invited to play ball?
func is_free_for_play() -> bool:
	if scripted:
		return false
	return activity == "wander" and not is_flying()


## The other dragon invites it to play ball: abort the current activity and join in.
func invite_to_ball() -> void:
	_forced_plan = "ball"
	_steps.clear()
	_steps.append({"act": Act.IDLE, "time": 0.4})
	visual.walk = 0.0
	_act = Act.IDLE
	_timer = 0.2


func _process(delta: float) -> void:
	if scripted:
		return
	var dt := minf(delta, 0.1)
	_t += dt
	_nudge = maxf(_nudge - dt, 0.0)
	match _act:
		Act.IDLE:
			_settle(dt)
			_timer -= dt
			if _timer <= 0.0:
				_next()
		Act.WALK:
			if _move_to(_target, dt, WALK_SPEED, 0.5):
				_next()
		Act.TURN:
			_settle(dt)
			if _turn_to(_want_yaw, dt):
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
		Act.FOLLOW:
			_follow(dt)
		Act.SWIM:
			_swim(dt)
		Act.BALL:
			_play_ball(dt)
		Act.STARTLE:
			_startle(dt)
		Act.FIGHT:
			_fight(dt)
	if not is_flying():
		rotation.y = _yaw


# ---------------------------------------------------------------- Movement on the ground

## On the ground: straighten up and follow the ground height.
func _settle(dt: float) -> void:
	rotation.x = lerpf(rotation.x, 0.0, minf(dt * 4.0, 1.0))
	rotation.z = lerpf(rotation.z, 0.0, minf(dt * 4.0, 1.0))
	var ground := world.ground_at(position.x, position.z) if is_nan(_floor) else _floor
	position.y = lerpf(position.y, ground, minf(dt * 5.0, 1.0))


## Turns on the spot towards direction yaw. Returns true when it is reached.
func _turn_to(yaw: float, dt: float) -> bool:
	var err := wrapf(yaw - _yaw, -PI, PI)
	_yaw += clampf(err, -1.5 * dt, 1.5 * dt)
	visual.walk = 0.5
	visual.walk_phase += dt * 5.0
	if absf(err) < 0.05:
		visual.walk = 0.0
		return true
	return false


## Walks to a point. Returns true when it is reached.
func _move_to(dest: Vector3, dt: float, max_speed: float, arrive: float) -> bool:
	_settle(dt)
	var to := dest - position
	to.y = 0.0
	if to.length() < arrive:
		visual.walk = 0.0
		return true
	# Briefly give way to the other dragon instead of walking through it.
	var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	for other in world.dragons:
		if other == self or other.is_flying() or index < other.index:
			continue
		var gap := other.position - position
		gap.y = 0.0
		if gap.length() < 8.5 and gap.normalized().dot(fwd) > 0.45 and _wait < 3.5:
			_wait += dt
			visual.walk = 0.0
			return false
	_wait = maxf(_wait - dt * 0.5, 0.0)
	var err := wrapf(atan2(-to.x, -to.z) - _yaw, -PI, PI)
	_yaw += clampf(err, -1.7 * dt, 1.7 * dt)
	# Slow down in tight turns.
	var speed := max_speed * clampf(1.0 - absf(err) * 0.9, 0.2, 1.0)
	fwd = Vector3(-sin(_yaw), 0, -cos(_yaw))
	position += fwd * speed * dt
	visual.walk = 1.0
	visual.walk_phase += speed * dt / STRIDE * TAU
	return false


# ---------------------------------------------------------------- Lake monster

## Turns towards the lake monster and returns the way to it (horizontal).
func _face_monster(dt: float, speed: float) -> Vector3:
	var to := _monster.position - position
	to.y = 0.0
	var err := wrapf(atan2(-to.x, -to.z) - _yaw, -PI, PI)
	_yaw += clampf(err, -speed * dt, speed * dt)
	return to


## Jump back startled: one leap backwards, the wings go up.
func _startle(dt: float) -> void:
	_timer -= dt
	var to := _face_monster(dt, 6.0)
	var k := clampf(1.0 - _timer / 0.9, 0.0, 1.0)
	if to.length() > 0.1:
		position -= to.normalized() * 5.5 * (1.0 - k) * dt
	position.y = world.ground_at(position.x, position.z) + sin(k * PI) * 1.3
	rotation.x = 0.0
	rotation.z = 0.0
	visual.walk = 0.0
	visual.bite = 0.0
	visual.air = 0.35 * sin(k * PI)
	if _timer <= 0.0:
		visual.air = 0.0
		_next()


## Fight back: threaten and snap back as long as the lake monster is not winding up; when it
## winds up, back away. The distance always stays greater than the lake monster's reach.
func _fight(dt: float) -> void:
	_timer -= dt
	var to := _face_monster(dt, 5.0)
	var busy := _monster.state == MeadowMonster.State.SNAP or _monster.state == MeadowMonster.State.FIGHT
	if not busy or _timer <= 0.0:
		visual.bite = 0.0
		visual.air = 0.0
		visual.walk = 0.0
		_next()
		return
	var dist := to.length()
	var want := _monster.reach + MeadowMonster.KEEP_AWAY + (1.8 if _monster.threat else 0.0)
	var gap := dist - want
	var speed := 5.0 if _monster.threat else 2.2
	if absf(gap) > 0.15 and dist > 0.1:
		position += to / dist * clampf(gap, -1.0, 1.0) * speed * dt
		visual.walk = 0.7
		visual.walk_phase += speed * dt / STRIDE * TAU
	else:
		visual.walk = 0.0
	_settle(dt)
	if _monster.threat:
		visual.bite = 0.0
		visual.air = 0.3
	else:
		visual.bite = 0.55 + 0.45 * sin(_t * 9.0)
		visual.air = 0.16


# ---------------------------------------------------------------- Flying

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
		_pitch = 0.0
		_next()
		return
	var p := _sample(_path_pos)
	var ahead := _sample(minf(_path_pos + 1.5, total))
	var tangent := (ahead - p).normalized()
	position = p
	visual.air = 1.0 if remaining > 10.0 else 0.0
	visual.flap_rate = 1.9 if _path_pos < 25.0 or remaining < 20.0 else 1.4
	visual.flap_amp = 1.0
	var err := wrapf(atan2(-tangent.x, -tangent.z) - _yaw, -PI, PI)
	var turn := clampf(err, -2.2 * dt, 2.2 * dt)
	_yaw += turn
	# Bank into the turn and follow the slope; level out again when landing.
	var level := clampf(remaining / 12.0, 0.0, 1.0) * clampf(_path_pos / 8.0, 0.0, 1.0)
	var bank := clampf(turn / maxf(dt, 0.001) * 0.55, -0.6, 0.6) * level
	rotation = Vector3(
			lerpf(rotation.x, asin(clampf(tangent.y, -1.0, 1.0)) * 0.8 * level, minf(dt * 4.0, 1.0)),
			_yaw,
			lerpf(rotation.z, bank, minf(dt * 3.0, 1.0)))


## Fly freely behind the flock of birds.
func _follow(dt: float) -> void:
	_timer -= dt
	var target := world.birds.follow_point(index)
	var to := target - position
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var err := wrapf(atan2(-dir.x, -dir.z) - _yaw, -PI, PI)
	var turn := clampf(err, -1.7 * dt, 1.7 * dt)
	_yaw += turn
	_pitch = lerpf(_pitch, asin(clampf(dir.y, -0.5, 0.6)), minf(dt * 2.0, 1.0))
	# Catch up, then keep the pace of the flock
	_speed = move_toward(_speed, clampf(MeadowBirds.SPEED + (dist - 4.0) * 0.5, 8.0, 21.0), 8.0 * dt)
	position += Vector3(-sin(_yaw) * cos(_pitch), sin(_pitch), -cos(_yaw) * cos(_pitch)) * _speed * dt
	position.y = maxf(position.y, world.ground_at(position.x, position.z) + 0.2)
	visual.air = 1.0
	visual.flap_rate = 1.8 if dist > 12.0 else 1.3
	visual.flap_amp = 1.0 if dist > 12.0 else 0.75
	var bank := clampf(turn / maxf(dt, 0.001) * 0.55, -0.6, 0.6)
	rotation = Vector3(_pitch * 0.8, _yaw, lerpf(rotation.z, bank, minf(dt * 3.0, 1.0)))
	if _timer <= 0.0:
		_next()


func _sample(d: float) -> Vector3:
	var lo := 0
	var hi := _path_at.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if _path_at[mid] <= d:
			lo = mid
		else:
			hi = mid
	var span := _path_at[hi] - _path_at[lo]
	return _path[lo].lerp(_path[hi], (d - _path_at[lo]) / maxf(span, 0.001))


## Flight path: take off (or continue from the air), an arc over the meadow, land at the destination.
func _build_flight(dest: Vector3) -> void:
	var start := position
	var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var ctrl: Array[Vector3] = [start, start + fwd * 9.0 + Vector3(0, 4.5, 0)]
	var centre := Vector3(4.0, 0.0, 14.0)
	var radius := _rng.randf_range(24.0, 32.0)
	var height := _rng.randf_range(17.0, 25.0)
	var a0 := atan2(start.z + fwd.z * 16.0 - centre.z, start.x + fwd.x * 16.0 - centre.x)
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var sweep := _rng.randf_range(PI * 0.9, PI * 1.9)
	var n := 6
	for k in range(1, n + 1):
		var a := a0 + dir * sweep * float(k) / n
		var h := height * (0.75 + 0.25 * sin(PI * float(k) / (n + 1)))
		ctrl.append(centre + Vector3(cos(a) * radius, maxf(h, dest.y + 8.0), sin(a) * radius))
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
	_speed = maxf(_speed, 2.0) if is_flying() else 2.0
	visual.walk = 0.0


# ---------------------------------------------------------------- Swimming and ball

## Paddle in the pond and chase fish.
func _swim(dt: float) -> void:
	_timer -= dt
	if visual.eat > 0.5:
		# Snap
		_settle(dt)
		_wait -= dt
		if _wait <= 0.0:
			visual.eat = 0.0
			_fish = null
		return
	if _fish == null or not _fish.is_catchable():
		_fish = world.nearest_fish(position)
	if _timer <= 0.0 or _fish == null:
		visual.eat = 0.0
		_next()
		return
	# The head reaches about 4 m forward: stop that far in front of the fish.
	var to := _fish.position - position
	to.y = 0.0
	if to.length() < 4.6 and absf(wrapf(atan2(-to.x, -to.z) - _yaw, -PI, PI)) < 0.5:
		visual.walk = 0.0
		visual.eat = 1.0
		_wait = 1.8
		_fish.catch_fish()
		fish_caught += 1
		if Game.opts.has("meadow-log"):
			print("Meadow: ", visual.def.display_name, " snaps a fish")
		return
	# Do not swim beyond the shore
	var goal := _fish.position
	var from_centre := goal - MeadowWorld.POND
	from_centre.y = 0.0
	goal = MeadowWorld.POND + from_centre.limit_length(world.pond_radius() - 5.5)
	_move_to(goal, dt, 2.3, 0.3)


func _play_ball(dt: float) -> void:
	var ball := world.ball
	_timer -= dt
	if _kicks_left <= 0 or _timer <= 0.0:
		ball.players.erase(self)
		visual.eat = 0.0
		_next()
		return
	visual.eat = 1.0 if _nudge > 0.25 else 0.0
	var to_ball := ball.position - position
	to_ball.y = 0.0
	if not ball.is_turn_of(self) or not ball.is_resting():
		# Wait and watch the ball
		_settle(dt)
		_turn_to(atan2(-to_ball.x, -to_ball.z), dt)
		return
	# Target of the nudge: the other player, otherwise somewhere on the meadow
	var aim := MeadowBall.CENTRE + Vector3(sin(_t * 0.7) * 20.0, 0, cos(_t * 0.5) * 20.0)
	for other in ball.players:
		if other != self:
			aim = other.position
	var dir := aim - ball.position
	dir.y = 0.0
	dir = dir.normalized()
	# Walk behind the ball (as seen from the target), then nudge it with the snout.
	var spot := ball.position - dir * 4.4
	if _move_to(spot, dt, WALK_SPEED, 1.4):
		if _turn_to(atan2(-dir.x, -dir.z), dt):
			ball.kick(dir, _rng.randf_range(13.0, 19.0))
			_kicks_left -= 1
			ball_kicks += 1
			_nudge = 0.7
			if Game.opts.has("meadow-log"):
				print("Meadow: ", visual.def.display_name, " nudges the ball")


# ---------------------------------------------------------------- Steps and plans

func _next() -> void:
	_visited = false
	if _steps.is_empty():
		_plan()
	var step: Dictionary = _steps.pop_front()
	_act = step["act"]
	match _act:
		Act.IDLE, Act.EAT, Act.STARTLE, Act.FIGHT:
			_timer = step["time"]
		Act.WALK:
			_target = step["pos"]
			_wait = 0.0
		Act.TURN:
			_want_yaw = step["yaw"]
		Act.SLEEP:
			_timer = step["time"]
			_sleep_total = _timer
		Act.FLY:
			_build_flight(step["pos"])
			_floor = step.get("floor", NAN)
		Act.FOLLOW:
			_timer = step["time"]
			_speed = 3.0
			_floor = NAN
		Act.SWIM:
			_timer = step["time"]
			_fish = null
		Act.BALL:
			_timer = 60.0
			_kicks_left = _rng.randi_range(4, 7)
			if not world.ball.players.has(self):
				world.ball.players.append(self)


func _release() -> void:
	if station != null and station.occupant == self:
		station.occupant = null
	station = null
	world.ball.players.erase(self)


## Randomly picks the next activity. Occupied stations and the last
## activity are skipped so that there is variety.
func _plan() -> void:
	_release()
	var forced: String = _forced_plan
	# Test helper: --meadow-plan=<activity> applies to the first dragon.
	if index == 0 and forced == "" and _last_plan != Game.opts.get("meadow-plan", ""):
		forced = Game.opts.get("meadow-plan", "")
	_forced_plan = ""
	var choice := ""
	for attempt in 14:
		var pick: String = PLANS[_rng.randi() % PLANS.size()]
		if forced != "" and attempt == 0:
			pick = forced
		elif pick == _last_plan:
			continue
		if pick == "ball":
			if world.ball.players.size() < 2:
				choice = pick
				break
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
		print("Meadow: ", visual.def.display_name, " -> ", choice)
	_steps.clear()
	match choice:
		"eat", "drink":
			_walk_to(station.stand_point)
			_face(station.stand_point, station.look_point)
			_steps.append({"act": Act.EAT, "time": _rng.randf_range(5.0, 11.0)})
			_steps.append({"act": Act.IDLE, "time": _rng.randf_range(1.0, 3.0)})
		"sleep":
			# Under the tree in the hay nest
			_walk_to(station.stand_point)
			_face(station.stand_point, station.look_point)
			_steps.append({"act": Act.SLEEP, "time": _rng.randf_range(12.0, 24.0)})
			_steps.append({"act": Act.IDLE, "time": 3.0})
		"stable":
			# In through the gate, turn around, rest in the hay, back out again
			_walk_to(world.stable_door())
			_steps.append({"act": Act.WALK, "pos": station.stand_point})
			_face(station.stand_point, world.stable_door())
			_steps.append({"act": Act.IDLE, "time": _rng.randf_range(1.5, 4.0)})
			if _rng.randf() < 0.7:
				_steps.append({"act": Act.SLEEP, "time": _rng.randf_range(8.0, 15.0)})
				_steps.append({"act": Act.IDLE, "time": 3.0})
			_steps.append({"act": Act.WALK, "pos": world.stable_door()})
		"roof":
			# Fly onto the ridge of the stable roof, keep a lookout, come back down
			var perch := world.roof_point(_rng.randf_range(-9.0, 9.0))
			_steps.append({"act": Act.IDLE, "time": 1.0})
			_steps.append({"act": Act.FLY, "pos": perch, "floor": perch.y})
			_steps.append({"act": Act.TURN, "yaw": PI + _rng.randf_range(-0.4, 0.4)})
			_steps.append({"act": Act.IDLE, "time": _rng.randf_range(6.0, 12.0)})
			_steps.append({"act": Act.FLY, "pos": world.random_spot(_rng)})
			_steps.append({"act": Act.IDLE, "time": 2.0})
		"birds":
			# Take off and fly along with the flock of birds for a while
			_steps.append({"act": Act.IDLE, "time": 1.0})
			_steps.append({"act": Act.FOLLOW, "time": _rng.randf_range(14.0, 24.0)})
			_steps.append({"act": Act.FLY, "pos": world.random_spot(_rng)})
			_steps.append({"act": Act.IDLE, "time": 2.5})
		"swim":
			# Walk into the pond, paddle, hunt fish, back to the shore
			_walk_to(station.stand_point)
			_steps.append({"act": Act.WALK, "pos": MeadowWorld.POND + (station.stand_point - MeadowWorld.POND).limit_length(world.pond_radius() - 6.0)})
			_steps.append({"act": Act.SWIM, "time": _rng.randf_range(16.0, 26.0)})
			_steps.append({"act": Act.WALK, "pos": station.stand_point})
			_steps.append({"act": Act.IDLE, "time": 2.0})
		"ball":
			# Invite the other dragon if it is not doing anything special right now
			world.ball.players.append(self)
			for other in world.dragons:
				if other != self and other.is_free_for_play() and world.ball.players.size() < 2:
					other.invite_to_ball()
			_steps.append({"act": Act.BALL})
			_steps.append({"act": Act.IDLE, "time": 2.0})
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
		"drink", "swim":
			return Station.Kind.DRINK
		"sleep":
			return Station.Kind.REST
		"stable":
			return Station.Kind.STABLE
		"roof":
			return Station.Kind.ROOF
	return -1


func _walk_to(dest: Vector3) -> void:
	var from := position
	for i in range(_steps.size() - 1, -1, -1):
		if _steps[i]["act"] == Act.WALK:
			from = _steps[i]["pos"]
			break
	for p in world.route(from, dest):
		_steps.append({"act": Act.WALK, "pos": p})


func _face(from: Vector3, look: Vector3) -> void:
	var dir := look - from
	_steps.append({"act": Act.TURN, "yaw": atan2(-dir.x, -dir.z)})
