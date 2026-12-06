class_name TrackDefinition
extends RefCounted
## Data of a race track. A new track is a new definition in tracks.gd
## plus a world script that builds the scenery.

var id: StringName
var display_name := ""
var description := ""
## Short classification for menu and track maps, e.g. "Mittelalter".
var theme := ""
## Color of the track in maps and menus.
var color := Color(1.0, 0.8, 0.3)
var laps := 3
var world_script: GDScript
var control_points := PackedVector3Array()
var gate_spacing := 80.0
var gate_radius := 19.0
## Treats: [fraction of the lap 0..1, sideways to the right in m, upwards in m]
var treats: Array = []
## Headwinds: [fraction of the lap 0..1, sideways to the right in m, upwards in m, radius in m, length in m]
var winds: Array = []
## How many small rocks fly across the track and slow down a dragon they hit (0 = none). They
## take the place of the headwinds on a track in space; the world moves them.
var rocks := 0


## Helper function: circuit from [angle in degrees, distance to the center, height].
func ring(points: Array, radius_scale: float = 1.0) -> void:
	control_points.clear()
	for p in points:
		var a := deg_to_rad(p[0])
		var r: float = p[1] * radius_scale
		control_points.append(Vector3(cos(a) * r, p[2], -sin(a) * r))


## Free course from [x, height, z]; scale stretches only the area, not the height.
func points(list: Array, scale: float = 1.0) -> void:
	control_points.clear()
	for p in list:
		control_points.append(Vector3(p[0] * scale, p[1], p[2] * scale))


## Lying figure eight. The two branches cross in the middle at different heights.
func figure_eight(half_length: float, half_width: float, base_height: float, height_swing: float, count: int = 16) -> void:
	control_points.clear()
	for i in count:
		var t := TAU * float(i) / count
		control_points.append(Vector3(half_length * cos(t), base_height + height_swing * sin(t), half_width * sin(2.0 * t)))


## Trefoil knot: three loops that cross three times at different heights.
func trefoil(size: float, base_height: float, height_swing: float, count: int = 24) -> void:
	control_points.clear()
	for i in count:
		var t := TAU * float(i) / count
		control_points.append(Vector3(
				size * (sin(t) + 2.0 * sin(2.0 * t)),
				base_height - height_swing * sin(3.0 * t),
				size * (cos(t) - 2.0 * cos(2.0 * t))))


## Course seen from above (x, z) as a closed, smoothed line - for maps.
func outline(steps: int = 6) -> PackedVector2Array:
	var result := PackedVector2Array()
	var n := control_points.size()
	for i in n:
		var p0 := control_points[(i - 1 + n) % n]
		var p1 := control_points[i]
		var p2 := control_points[(i + 1) % n]
		var p3 := control_points[(i + 2) % n]
		for k in steps:
			var p := p1.cubic_interpolate(p2, p0, p3, float(k) / steps)
			result.append(Vector2(p.x, p.z))
	return result
