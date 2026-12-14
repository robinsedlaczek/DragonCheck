class_name Hunt
extends Node3D
## Free flight: the hunt for points within a fixed time. Keeps the clock and the points of every
## dragon, owns the flying objects and checks the rings.
##
## Ways to win points: shooting down or touching a flying object, flying through a ring of the
## track, eating a treat; objects shot down in quick succession count more (series).

signal time_up

## Length of a free flight in seconds.
const SECONDS := 120.0
## How far from the track the dragons may fly.
const TERRITORY := 300.0
const RING_POINTS := 5
## Seconds until the same ring counts again for the same dragon.
const RING_REST := 15.0
const TREAT_POINTS := 3
## A pigeon of the flocks of Taubenstadt.
const PIGEON_POINTS := 5
## Objects shot down within this many seconds of each other form a series; the factor of the
## points grows with it up to SERIES_MAX.
const SERIES_WINDOW := 4.0
const SERIES_MAX := 3

const COLOR_OBJECT := Color(1.0, 0.92, 0.55)
const COLOR_RARE := Color(1.0, 0.8, 0.2)
const COLOR_RING := Color(0.6, 1.0, 0.7)
const COLOR_TREAT := Color(1.0, 0.85, 0.2)


## What one dragon has won.
class Score:
	var points := 0
	## Flying objects shot down (pigeons of the flocks included).
	var objects := 0
	var rings := 0
	var treats := 0
	var series := 0
	var best_series := 0
	var series_time := 0.0


var targets: Targets
var path: TrackPath
var racers: Array[Racer] = []
var scores: Array[Score] = []
var seconds := SECONDS
var time_left := SECONDS
var running := false
var over := false

var _gate_at := PackedVector3Array()
var _gate_dir := PackedVector3Array()
var _gate_radius := PackedFloat32Array()
## Per dragon: where it was a moment ago, and how long each ring still rests for it.
var _last: Array[Vector3] = []
var _rest: Array[PackedFloat32Array] = []
var _last_second := -1


## Sets the dragons free and puts the flying objects into the world.
func setup(scene: RaceScene) -> void:
	name = "Hunt"
	path = scene.path
	racers = scene.racers
	if Game.opts.has("hunt-seconds"):
		# Test helper --hunt-seconds=<s>: a shorter or longer free flight.
		seconds = maxf(float(Game.opts["hunt-seconds"]), 1.0)
	time_left = seconds
	for i in scene.gate_offsets.size():
		var s := scene.gate_offsets[i]
		_gate_at.append(path.pos_at(s))
		_gate_dir.append(path.tan_at(s))
		_gate_radius.append(scene.gate_radius_at(i))
	for r in racers:
		r.free = true
		r.hard = false
		r.corridor = TERRITORY
		scores.append(Score.new())
		_last.append(r.position)
		var rest := PackedFloat32Array()
		rest.resize(_gate_at.size())
		_rest.append(rest)
	targets = Targets.new()
	add_child(targets)
	targets.setup(scene.world, path, scene.def.id)
	scene.world.hunt = self
	if Game.opts.has("show-targets"):
		_show_targets.call_deferred()


## Test helper --show-targets: one object of each kind stands still above the track, in front
## of a camera of its own (for pictures of the flying objects of a world).
func _show_targets() -> void:
	var s := 70.0
	var side := path.frame_at(s).x
	for k in 2:
		for thing in targets.things:
			if thing.kind == k:
				thing.centre = path.point(s, Vector2(-4.0 + 8.0 * k, 16.0))
				thing.orbit = 0.001
				thing.turn = 0.00001
				thing.angle = atan2(-side.x, side.z)
				thing.bob = 0.0
				break
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 6000.0
	add_child(cam)
	cam.look_at_from_position(path.point(s - 15.0, Vector2(0.0, 17.5)), path.point(s, Vector2(0.0, 16.0)))
	cam.make_current()


func start() -> void:
	running = true
	for i in racers.size():
		_last[i] = racers[i].position


func score_of(racer: Racer) -> Score:
	return scores[racers.find(racer)]


## Remaining time as it is shown: "1:07".
func clock() -> String:
	var left := int(ceil(maxf(time_left, 0.0)))
	return "%d:%02d" % [left / 60, left % 60]


func tick(delta: float) -> void:
	targets.tick(delta)
	if not running:
		return
	time_left -= delta
	for i in racers.size():
		var racer := racers[i]
		var score := scores[i]
		if score.series_time > 0.0:
			score.series_time -= delta
			if score.series_time <= 0.0:
				score.series = 0
		for thing in targets.hits_of(racer):
			var kind := targets.kind_of(thing)
			shot(racer, int(kind["points"]), String(kind["name"]), thing.kind == 1)
		_check_rings(i, delta)
		_last[i] = racer.position
	var second := int(ceil(time_left))
	if second != _last_second:
		_last_second = second
		if second <= 5 and second > 0:
			Sfx.play("beep", -4.0, 1.3)
	if time_left <= 0.0:
		time_left = 0.0
		running = false
		over = true
		time_up.emit()


## A dragon has shot down flying objects worth `points` (`count` of them at once). Counts for
## the series: from the second in a row the points double, from the third they triple.
func shot(racer: Racer, points: int, what: String, rare: bool = false, count: int = 1) -> int:
	if not running:
		return 0
	var score := score_of(racer)
	score.series = score.series + 1 if score.series_time > 0.0 else 1
	score.series_time = SERIES_WINDOW
	score.best_series = maxi(score.best_series, mini(score.series, SERIES_MAX))
	score.objects += count
	var factor := mini(score.series, SERIES_MAX)
	var won := points * factor
	var text := "+%d  %s" % [won, what]
	if factor > 1:
		text += "  ×%d" % factor
	if racer.player >= 0:
		Sfx.play("chime" if rare else "pop", -3.0, 1.0 + 0.12 * (factor - 1))
		if rare:
			Players.rumble(racer.player, 0.5, 0.3, 0.2)
	_give(racer, won, text, COLOR_RARE if rare else COLOR_OBJECT)
	return won


## A dragon has eaten a treat.
func treat(racer: Racer) -> void:
	if not running:
		return
	score_of(racer).treats += 1
	_give(racer, TREAT_POINTS, "+%d  Leckerli" % TREAT_POINTS, COLOR_TREAT)


func _give(racer: Racer, points: int, text: String, color: Color) -> void:
	score_of(racer).points += points
	if racer.player >= 0:
		racer.message.emit(text, 1.1, color)


## Has the dragon flown through a ring since the last look? Any direction counts.
func _check_rings(index: int, delta: float) -> void:
	var racer := racers[index]
	var rest := _rest[index]
	var now := racer.position
	var before := _last[index]
	for g in _gate_at.size():
		if rest[g] > 0.0:
			rest[g] = maxf(rest[g] - delta, 0.0)
			continue
		var a := (before - _gate_at[g]).dot(_gate_dir[g])
		var b := (now - _gate_at[g]).dot(_gate_dir[g])
		# Not crossed, or a jump (put back onto the track) and not a flight through the ring.
		if a * b > 0.0 or absf(a) + absf(b) > 30.0 or is_equal_approx(a, b):
			continue
		var through := before.lerp(now, absf(a) / (absf(a) + absf(b))) - _gate_at[g]
		if through.length() > _gate_radius[g] - 1.0:
			continue
		rest[g] = RING_REST
		scores[index].rings += 1
		if racer.player >= 0:
			Sfx.play("lap", -6.0, 1.2)
		_give(racer, RING_POINTS, "+%d  Ring" % RING_POINTS, COLOR_RING)


## The dragons in the order of their points, best first.
func ranking() -> Array[Racer]:
	var order: Array[Racer] = racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		var pa := score_of(a).points
		var pb := score_of(b).points
		return pa > pb if pa != pb else a.index < b.index)
	return order
