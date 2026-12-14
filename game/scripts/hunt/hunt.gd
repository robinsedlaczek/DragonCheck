class_name Hunt
extends Node3D
## Free flight: the hunt for points within a fixed time. Keeps the clock and the points of every
## dragon and owns everything that belongs to the hunt: the flying objects, what they turn into
## when they are shot down, the numbers and sparks that show points, and the fire and ice the
## breath leaves on the world.
##
## Ways to win points: shooting down or touching a flying object and eating a treat; objects
## shot down in quick succession count more (series). The rings of the track play no role.

signal time_up

## Length of a free flight in seconds.
const SECONDS := 120.0
## How far from the track the dragons may fly.
const TERRITORY := 300.0
const TREAT_POINTS := 3
## A pigeon of the flocks of Taubenstadt.
const PIGEON_POINTS := 5
## Objects shot down within this many seconds of each other form a series; the factor of the
## points grows with it up to SERIES_MAX.
const SERIES_WINDOW := 4.0
const SERIES_MAX := 3

const COLOR_OBJECT := Color(1.0, 0.95, 0.7)
const COLOR_RARE := Color(1.0, 0.8, 0.2)
const COLOR_TREAT := Color(0.6, 1.0, 0.7)


## What one dragon has won.
class Score:
	var points := 0
	## Flying objects shot down (pigeons of the flocks included).
	var objects := 0
	var treats := 0
	var series := 0
	var best_series := 0
	var series_time := 0.0


var targets: Targets
var remains: Remains
var fx: HuntFx
var blaze: Blaze
var path: TrackPath
var racers: Array[Racer] = []
var scores: Array[Score] = []
var seconds := SECONDS
var time_left := SECONDS
var running := false
var over := false

var _last_second := -1
## Test helper --show-remains: the two objects on show and when they next turn into remains.
var _shown: Array[Targets.Thing] = []
var _show_wait := 0.0


## Sets the dragons free and puts the flying objects into the world.
func setup(scene: RaceScene) -> void:
	name = "Hunt"
	path = scene.path
	racers = scene.racers
	if Game.opts.has("hunt-seconds"):
		# Test helper --hunt-seconds=<s>: a shorter or longer free flight.
		seconds = maxf(float(Game.opts["hunt-seconds"]), 1.0)
	time_left = seconds
	for r in racers:
		r.free = true
		r.hard = false
		r.corridor = TERRITORY
		scores.append(Score.new())
	fx = HuntFx.new()
	add_child(fx)
	remains = Remains.new()
	remains.world = scene.world
	remains.fx = fx
	add_child(remains)
	targets = Targets.new()
	add_child(targets)
	targets.setup(scene.world, path, scene.def.id)
	blaze = Blaze.new()
	add_child(blaze)
	blaze.setup(scene.world)
	scene.world.hunt = self
	if Game.opts.has("show-targets") or Game.opts.has("show-remains"):
		_show_targets.call_deferred()


## Test helper --show-targets: one object of each kind stands still above the track, in front
## of a camera of its own (for pictures of the flying objects of a world).
## --show-remains=fire|ice: below each of the two hangs what it turns into.
func _show_targets() -> void:
	var s := 70.0
	var side := path.frame_at(s).x
	for k in 2:
		for thing in targets.things:
			if thing.kind == k:
				thing.centre = path.point(s, Vector2(-5.5 + 11.0 * k, 17.0))
				thing.orbit = 0.001
				thing.turn = 0.00001
				thing.angle = atan2(-side.x, side.z)
				thing.bob = 0.0
				_shown.append(thing)
				break
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 6000.0
	add_child(cam)
	cam.look_at_from_position(path.point(s - 27.0, Vector2(0.0, 14.0)), path.point(s, Vector2(0.0, 13.0)))
	cam.make_current()


func _show_remains(delta: float) -> void:
	_show_wait -= delta
	if _show_wait > 0.0:
		return
	var first := remains.falling.is_empty()
	_show_wait = 1.1
	var fire := String(Game.opts["show-remains"]) != "ice"
	for thing in _shown:
		var kind := targets.kind_of(thing)
		var at := thing.centre + Vector3(0, -8.0, 0)
		if Remains.BURSTS.has(Remains.of(kind, fire)) or first:
			remains.drop(kind, thing.node.mesh, thing.size, at, fire, Vector3.ZERO, true)


func start() -> void:
	running = true
	if Game.opts.has("show-blaze"):
		_show_blaze()


## Test helper --show-blaze=fire|ice|both: what stands around the first dragon burns or is iced
## from the start (for pictures).
func _show_blaze() -> void:
	var how := String(Game.opts["show-blaze"])
	var at := racers[0].position + racers[0].forward() * 170.0
	var near: Array = []
	for spot in blaze.spots:
		var d := Vector2(spot.centre.x - at.x, spot.centre.z - at.z).length()
		if d < 220.0:
			# Trees before buildings
			near.append([d + (0.0 if spot.box.is_empty() else 150.0), spot])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(near.size(), Blaze.LIMIT):
		var spot: Blaze.Spot = near[i][1]
		var fire := how == "fire" or (how == "both" and i % 2 == 0)
		blaze.mark(spot, fire, Blaze.touch_point(spot, at, (spot.centre - at).normalized()))
	print("Blaze: %d of %d spots marked, %d fires, %d iced" % [blaze.marks.size(), near.size(), blaze.count(true), blaze.count(false)])


func score_of(racer: Racer) -> Score:
	return scores[racers.find(racer)]


## Remaining time as it is shown: "1:07".
func clock() -> String:
	var left := int(ceil(maxf(time_left, 0.0)))
	return "%d:%02d" % [left / 60, left % 60]


func tick(delta: float) -> void:
	targets.tick(delta)
	remains.tick(delta)
	fx.tick(delta)
	if Game.opts.has("show-remains") and not _shown.is_empty():
		_show_remains(delta)
	if not running:
		return
	blaze.tick(racers, delta)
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
			var at := thing.position()
			if thing.by_breath:
				# Shot down: it turns into something else that falls.
				var fire := racer.def.breath == DragonDefinition.BreathKind.FIRE
				remains.drop(kind, thing.node.mesh, thing.size, at, fire, racer.forward() * racer.speed * 0.35)
			else:
				# Touched: it bursts in sparks.
				fx.sparks(at, [kind["color"], kind["accent"], Color.WHITE], 30, 13.0, 9.0, thing.size * 0.28)
			shot(racer, int(kind["points"]), String(kind["name"]), thing.kind == 1, 1, at + Vector3(0, thing.size + 1.5, 0))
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
## at: where it happened - the points rise into the air there.
func shot(racer: Racer, points: int, what: String, rare: bool = false, count: int = 1, at: Vector3 = Vector3.INF) -> int:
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
	var short := "+%d" % won
	if factor > 1:
		text += "  ×%d" % factor
		short += " ×%d" % factor
	if racer.player >= 0:
		Sfx.play("chime" if rare else "pop", -3.0, 1.0 + 0.12 * (factor - 1))
		if rare:
			Players.rumble(racer.player, 0.5, 0.3, 0.2)
	if at.is_finite():
		fx.points(at, short, COLOR_RARE if rare else COLOR_OBJECT)
	_give(racer, won, text, COLOR_RARE if rare else COLOR_OBJECT)
	return won


## A dragon has eaten a treat.
func treat(racer: Racer) -> void:
	if not running:
		return
	score_of(racer).treats += 1
	fx.sparks(racer.position, [COLOR_TREAT, Color(1.0, 0.9, 0.4), Color.WHITE], 22, 11.0, 8.0, 0.6)
	fx.points(racer.position + racer.forward() * 10.0 + Vector3(0, 3.0, 0), "+%d" % TREAT_POINTS, COLOR_TREAT)
	_give(racer, TREAT_POINTS, "+%d  Leckerli" % TREAT_POINTS, COLOR_TREAT)


func _give(racer: Racer, points: int, text: String, color: Color) -> void:
	score_of(racer).points += points
	if racer.player >= 0:
		racer.message.emit(text, 1.1, color)


## The dragons in the order of their points, best first.
func ranking() -> Array[Racer]:
	var order: Array[Racer] = racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		var pa := score_of(a).points
		var pb := score_of(b).points
		return pa > pb if pa != pb else a.index < b.index)
	return order
