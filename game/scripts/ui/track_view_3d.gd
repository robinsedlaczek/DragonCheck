class_name TrackView3D
extends Control
## Track miniature of the race in three dimensions: the course is seen slanted from behind and
## above, so that climbs and descents show besides the curves. The player's own place stays
## fixed at the anchor and the track turns around it - the direction of flight always points up.
## It draws by itself (lines and dots), without a second 3D picture.
##
## The track floats above its shadow on the ground; posts join the two, high parts are brighter.

## The camera of the miniature looks down at this angle (90 degrees would be the view from above).
const TILT := deg_to_rad(42.0)
## At most this many pieces of track are drawn.
const MAX_PIECES := 260

var line_color := Color(1, 1, 1, 0.9)
var line_width := 3.0
## Where the own dragon sits, as a share of the size of the miniature.
var anchor := Vector2(0.5, 0.6)
## Markers: {"pos": Vector3 (world), "color": Color, "radius": float, "own": bool}
var markers: Array[Dictionary] = []

var _points := PackedVector3Array()
var _low := 0.0
var _high := 1.0
## Horizontal distance in metres from the anchor to the left or right edge.
var _reach := 500.0
## Heights are drawn this many times larger (flat tracks would look flat otherwise).
var _lift := 1.0
var _pos := Vector3.ZERO
var _heading := Vector2(0, -1)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## The course in world coordinates, closed (the last point joins the first).
func set_track(points: PackedVector3Array) -> void:
	_points = PackedVector3Array()
	var n := points.size()
	if n < 3:
		return
	var every := maxi(int(ceil(float(n) / MAX_PIECES)), 1)
	var lowest := points[0]
	var highest := points[0]
	for i in range(0, n, every):
		_points.append(points[i])
		lowest = lowest.min(points[i])
		highest = highest.max(points[i])
	_low = lowest.y
	_high = highest.y
	var across := Vector2(highest.x - lowest.x, highest.z - lowest.z).length()
	_reach = maxf(across * 0.6, 50.0)
	_lift = clampf(across * 0.25 / maxf(_high - _low, 1.0), 1.0, 4.0)
	_pos = _points[0]
	queue_redraw()


## Fixes this place at the anchor and turns the heading (x, z) upwards.
func set_view(pos: Vector3, heading: Vector2) -> void:
	_pos = pos
	if heading.length() > 0.001:
		_heading = heading.normalized()
	queue_redraw()


func set_markers(list: Array[Dictionary]) -> void:
	markers = list
	queue_redraw()


func heading() -> Vector2:
	return _heading


func lift() -> float:
	return _lift


func piece_count() -> int:
	return _points.size()


## Pixels per metre.
func zoom() -> float:
	return size.x * 0.5 / _reach


## How far ahead of the own place a point lies (metres along the heading) - what is further
## away is drawn first.
func depth_of(p: Vector3) -> float:
	return (p.x - _pos.x) * _heading.x + (p.z - _pos.z) * _heading.y


## Where a place of the world lies in the miniature.
func project(p: Vector3) -> Vector2:
	var right := Vector2(-_heading.y, _heading.x)
	var side := (p.x - _pos.x) * right.x + (p.z - _pos.z) * right.y
	var up := (p.y - _pos.y) * _lift
	return size * anchor + Vector2(side, -(depth_of(p) * sin(TILT) + up * cos(TILT))) * zoom()


## The place on the ground of the miniature below a point.
func ground(p: Vector3) -> Vector3:
	return Vector3(p.x, _low - (_high - _low) * 0.15 - 4.0, p.z)


## Color of the track at a height: low parts darker, high parts brighter.
func color_at(y: float) -> Color:
	var t := clampf(inverse_lerp(_low, _high, y), 0.0, 1.0) if _high > _low else 0.5
	return line_color.darkened(0.45 * (1.0 - t)).lightened(0.35 * t)


## The pieces of the track from the farthest to the nearest.
func draw_order() -> Array[int]:
	var order: Array[int] = []
	for i in _points.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return depth_of(_points[a]) > depth_of(_points[b]))
	return order


## The markers in the order they are drawn: plain dots (flying objects) at the bottom, then the
## own dragon, the other dragons on top.
func marker_order() -> Array[Dictionary]:
	var plain: Array[Dictionary] = []
	var own: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for m in markers:
		if m.get("plain", false):
			plain.append(m)
		elif m.get("own", false):
			own.append(m)
		else:
			others.append(m)
	return plain + own + others


func _draw() -> void:
	var n := _points.size()
	if n < 3:
		return
	var flat := PackedVector2Array()
	var top := PackedVector2Array()
	for p in _points:
		flat.append(project(ground(p)))
		top.append(project(p))
	# Shadow of the track on the ground and the posts that carry it
	var shadow := flat.duplicate()
	shadow.append(flat[0])
	draw_polyline(shadow, Color(0, 0, 0, 0.5), line_width + 1.0, true)
	var post := Color(line_color, 0.4)
	for i in range(0, n, 3):
		draw_line(flat[i], top[i], post, 1.0, true)
	# The track itself, from back to front, so that the nearer part lies on top at crossings
	var order := draw_order()
	for i in order:
		var j := (i + 1) % n
		draw_line(top[i], top[j], Color(0, 0, 0, 0.6), line_width + 3.0, true)
	for i in order:
		var j := (i + 1) % n
		draw_line(top[i], top[j], color_at((_points[i].y + _points[j].y) * 0.5), line_width, true)
	# Start/finish: a short white bar across the track
	var dir := top[1] - top[0]
	if dir.length() > 0.01:
		var across := Vector2(-dir.y, dir.x).normalized() * (line_width * 2.4)
		draw_line(top[0] - across, top[0] + across, Color.WHITE, 3.0, true)
	# The dragons: the own one as an arrow that points up, the others as dots on posts. The dots
	# are drawn last: a rival that flies wing to wing stays visible on the larger arrow.
	for m in marker_order():
		var world: Vector3 = m["pos"]
		var c := project(world)
		var foot := project(ground(world))
		var r: float = m.get("radius", 6.0)
		var color: Color = m["color"]
		if m.get("plain", false):
			# A flying object: just a dot, without a post.
			draw_circle(c, r, color)
			continue
		draw_line(foot, c, Color(color, 0.7), 1.5, true)
		draw_circle(foot, 2.5, Color(0, 0, 0, 0.6))
		if m.get("own", false):
			var arrow := PackedVector2Array([c + Vector2(0, -r * 1.7), c + Vector2(r * 1.2, r * 1.1), c + Vector2(0, r * 0.45), c + Vector2(-r * 1.2, r * 1.1)])
			var rim := PackedVector2Array()
			for a in arrow:
				rim.append(c + (a - c) * 1.45)
			draw_colored_polygon(rim, Color.WHITE)
			draw_colored_polygon(arrow, color)
		else:
			draw_circle(c, r + 1.5, Color(0, 0, 0, 0.8))
			draw_circle(c, r, color)
