class_name TrackMap
extends Control
## Schematische Karte einer Strecke von oben: Verlauf, Startlinie und Markierungen fuer die
## Drachen. Wird im Rennen (kleine Karte je Spieler), im Menue und im Gluecksrad benutzt.

var line_color := Color(1, 1, 1, 0.9)
var line_width := 4.0
var padding := 12.0
## Markierungen: {"pos": Vector2 (Welt x/z), "color": Color, "radius": float, "ring": bool}
var markers: Array[Dictionary] = []

var _outline := PackedVector2Array()
var _min := Vector2.ZERO
var _max := Vector2.ONE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Verlauf in Weltkoordinaten (x, z), geschlossen.
func set_outline(points: PackedVector2Array) -> void:
	_outline = points
	if points.is_empty():
		return
	_min = points[0]
	_max = points[0]
	for p in points:
		_min = _min.min(p)
		_max = _max.max(p)
	queue_redraw()


func set_markers(list: Array[Dictionary]) -> void:
	markers = list
	queue_redraw()


func _to_map(p: Vector2) -> Vector2:
	var span := _max - _min
	var area := size - Vector2(padding, padding) * 2.0
	var scale_factor := minf(area.x / maxf(span.x, 1.0), area.y / maxf(span.y, 1.0))
	# Norden (-z) liegt oben, Osten (+x) rechts.
	return size * 0.5 + (p - (_min + _max) * 0.5) * scale_factor


func _draw() -> void:
	if _outline.size() < 3:
		return
	var pts := PackedVector2Array()
	for p in _outline:
		pts.append(_to_map(p))
	pts.append(pts[0])
	draw_polyline(pts, Color(0, 0, 0, 0.55), line_width + 4.0, true)
	draw_polyline(pts, line_color, line_width, true)
	# Start/Ziel: kurzer Querstrich
	var dir := (pts[1] - pts[0]).normalized()
	var across := Vector2(-dir.y, dir.x) * (line_width * 2.2)
	draw_line(pts[0] - across, pts[0] + across, Color.WHITE, 3.0, true)
	for m in markers:
		var c := _to_map(m["pos"])
		var r: float = m.get("radius", 6.0)
		draw_circle(c, r + 2.5, Color(0, 0, 0, 0.7))
		if m.get("ring", false):
			draw_circle(c, r + 2.0, Color.WHITE)
		draw_circle(c, r, m["color"])
