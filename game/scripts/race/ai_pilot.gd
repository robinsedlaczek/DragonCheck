class_name AiPilot
extends Pilot
## AI opponent: follows the track with look-ahead, steers towards treats,
## avoids headwinds and slightly adapts its pace to the players.

var racer: Racer
var race: RaceScene
## 0..1: how well the opponent flies.
var skill := 0.8

## Length of track over which the curve is measured, and how much of the turning circle the AI
## dares to use.
const CURVE_SPAN := 30.0
const CURVE_MARGIN := 0.62

var _lateral := Vector2.ZERO
var _burst := 0.0
var _pause := 0.0


func _init(r: Racer, scene: RaceScene, skill_level: float = 0.8) -> void:
	racer = r
	race = scene
	skill = skill_level


func steer() -> Vector2:
	var path := race.path
	var s := racer.offset
	# Base line: slight weaving so that two AI opponents do not stick to each other
	var want := Vector2(sin(s * 0.013 + racer.index * 2.1) * 5.0, cos(s * 0.017 + racer.index) * 3.0)
	for t: Treat in race.treats:
		if not t.available:
			continue
		var d := path.delta(s, t.offset)
		if d > 4.0 and d < 120.0:
			want = t.lateral
			break
	for w: WindZone in race.winds:
		var d := path.delta(s, w.offset)
		if d > -w.half_length - 15.0 and d < 170.0:
			var away := want - w.lateral
			if away.length() < w.radius + 8.0:
				if away.length() < 0.5:
					away = -w.lateral if w.lateral.length() > 0.5 else Vector2.RIGHT
				want = w.lateral + away.normalized() * (w.radius + 10.0)
	# With ring rules the AI keeps more distance from the frame of the next ring.
	# (The ring still counts for 12 m after passing through, so the tail gets through safely.)
	var ring := race.gate_radius_at(race.next_gate(s - 12.0))
	want = want.limit_length(ring - (9.0 if racer.hard else 5.0))
	# Test helper: --ai-offset=<m> makes the first AI pilot deliberately fly with a sideways offset.
	if racer.index == 0 and Game.opts.has("ai-offset"):
		want = Vector2(float(Game.opts["ai-offset"]), 0.0)
	# Time-based smoothing (equals 6 % per frame at 60 frames/s). If the dragon is already
	# in the headwind, it evades four times as fast.
	var rate := 3.7 * (4.0 if racer.in_wind else 1.0)
	_lateral = _lateral.lerp(want, 1.0 - exp(-rate * dt))

	var look := clampf(racer.speed * 0.95, 32.0, 75.0)
	if racer.in_wind:
		# The headwind is stronger than the dragon. Whoever got into it only gets out
		# sideways: aim steeply to the side instead of far ahead.
		look = 18.0
	# In curves a follower cuts the corner. So measure the actual sideways offset
	# and correct the target point by the error - this way it hits small rings too.
	var frame := path.frame_at(s)
	var rel := racer.global_position - path.pos_at(s)
	var actual := Vector2(rel.dot(frame.x), rel.dot(frame.y))
	var aim := _lateral + (_lateral - actual).limit_length(12.0) * 0.8
	var target := path.point(s + look, aim)
	var to := (target - racer.global_position).normalized()
	var want_yaw := atan2(-to.x, -to.z)
	var want_pitch := asin(clampf(to.y, -1.0, 1.0))
	var dyaw := wrapf(want_yaw - racer.yaw, -PI, PI)
	return Vector2(clampf(-dyaw * 2.6, -1.0, 1.0), clampf(want_pitch / deg_to_rad(48.0) * 1.35, -1.0, 1.0))


func throttle() -> float:
	if racer.index == 0 and Game.opts.has("ai-offset"):
		# Test helper: the deliberately offset flight is flown at cruising speed, so that it stays exact.
		return 0.0
	var limit := curve_limit()
	# Rubber banding: if the opponent is far ahead of the players, it eases off; if it is behind, it speeds up.
	var gap := racer.progress - race.human_progress()
	if race.human_count() == 0:
		return minf(skill, limit)
	return minf(clampf(skill - gap / 180.0, 0.0, 1.0), limit)


## How much throttle the curve ahead allows (0..1). A faster dragon flies wider curves; the AI
## looks at how sharply the track turns ahead and only goes as fast as its turning circle permits.
func curve_limit() -> float:
	var path := race.path
	var s := racer.offset
	var tightest := 1e9
	# Radius of the curve from the change of direction over a stretch of track, at several distances.
	for ahead: float in [8.0, 35.0, 65.0, 95.0]:
		var a := path.tan_at(s + ahead)
		var b := path.tan_at(s + ahead + CURVE_SPAN)
		var angle := a.angle_to(b)
		if angle > 0.001:
			tightest = minf(tightest, CURVE_SPAN / angle)
	var def := racer.def
	var safe := def.turn_rate * tightest * CURVE_MARGIN
	return clampf((safe - def.cruise_speed) / (def.top_speed() - def.cruise_speed), 0.0, 1.0)


func brake() -> float:
	var gap := racer.progress - race.human_progress()
	if race.human_count() > 0 and gap > 260.0:
		return 0.5
	return 0.0


## The AI opponent breathes at a player's dragon that is ahead of it within reach - in bursts with
## pauses. In "Einfach" the bursts are short and the pauses long.
func breath() -> bool:
	if Game.opts.has("breath"):
		# Test helper: --breath makes every AI pilot breathe all the time (for screenshots).
		return true
	if _pause > 0.0:
		_pause -= dt
		return false
	var in_reach := false
	for other in race.racers:
		if other != racer and other.player >= 0 and not other.is_finished() \
				and Breath.hits(racer.mouth(), racer.forward(), other.global_position):
			in_reach = true
	if not in_reach:
		_burst = 0.0
		return false
	_burst += dt
	if _burst >= (2.5 if racer.hard else 0.8):
		_burst = 0.0
		_pause = 1.5 if racer.hard else 5.0
	return true
