class_name AutoScale
extends RefCounted
## Keeps the picture smooth: chooses how large the 3D picture is worked out (scale, 1 = full size)
## from the times of the frames. Slow frames make it smaller, room makes it grow back. The rule
## knows nothing about viewports - Game applies the scale (see Gfx.auto_scale).

## The frame rate the game aims at, below which the picture shrinks, and from which on it may grow.
const TARGET := 60.0
const LOW := 54.0
const GOOD := 57.0
## Above this the frame rate is clearly not held down by V-Sync: the room is known.
const FREE := 66.0
const MIN_SCALE := 0.5
## Frames are judged in windows of this many seconds.
const WINDOW := 0.5
## Slow windows in a row before the picture shrinks.
const SLOW_WINDOWS := 2
## Seconds of smooth frames before the picture grows; doubled after a failed trial.
const WAIT := 4.0
const LONGEST_WAIT := 40.0
## A slow window this soon after growing means the trial failed.
const TRIAL_SECONDS := 3.0
## The step of a trial when the room is not known (share of the width).
const TRIAL_STEP := 0.04
## A frame longer than this is a hitch (loading, a stall) and is left out.
const HITCH := 0.25

var scale := 1.0
## Seconds of smooth frames needed before the next growth.
var wait := WAIT
## Frame rate of the last complete window (0 = none yet).
var last_fps := 0.0
## How often the picture shrank and grew (for tests and the log).
var shrinks := 0
var growths := 0

var _time := 0.0
var _frames := 0
var _slow := 0
var _good_seconds := 0.0
var _since_growth := 1000.0


## Forgets the running window (after loading a scene). The scale stays.
func reset() -> void:
	_time = 0.0
	_frames = 0
	_slow = 0
	_good_seconds = 0.0


## Takes the time of one frame in seconds. Returns true if the scale changed.
func feed(delta: float) -> bool:
	if delta <= 0.0 or delta > HITCH:
		return false
	_time += delta
	_frames += 1
	_since_growth += delta
	if _time < WINDOW:
		return false
	last_fps = _frames / _time
	var seconds := _time
	_time = 0.0
	_frames = 0
	if last_fps < LOW:
		_good_seconds = 0.0
		_slow += 1
		if _since_growth < TRIAL_SECONDS:
			# The trial was too much: back at once, and wait longer before the next one.
			wait = minf(wait * 2.0, LONGEST_WAIT)
			_since_growth = 1000.0
			_slow = SLOW_WINDOWS
		if _slow < SLOW_WINDOWS or scale <= MIN_SCALE:
			return false
		_slow = 0
		# The pixels shrink by the share the frame rate is missing.
		scale = maxf(scale * clampf(sqrt(last_fps / TARGET), 0.8, 0.97), MIN_SCALE)
		shrinks += 1
		return true
	_slow = 0
	if last_fps < GOOD:
		_good_seconds = 0.0
		return false
	_good_seconds += seconds
	if scale >= 1.0 or _good_seconds < wait:
		return false
	if _since_growth < 1000.0:
		# The last trial held.
		wait = maxf(wait * 0.5, WAIT)
	_good_seconds = 0.0
	_since_growth = 0.0
	if last_fps > FREE:
		scale = minf(scale * minf(sqrt(last_fps / (TARGET * 1.08)), 1.1), 1.0)
	else:
		scale = minf(scale + TRIAL_STEP, 1.0)
	growths += 1
	return true
