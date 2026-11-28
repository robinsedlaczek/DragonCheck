class_name TrackDefinition
extends RefCounted
## Daten einer Rennstrecke. Eine neue Strecke ist eine neue Definition in tracks.gd
## plus ein Welt-Skript, das die Kulisse baut.

var id: StringName
var display_name := ""
var description := ""
var laps := 3
var world_script: GDScript
var control_points := PackedVector3Array()
var gate_spacing := 80.0
var gate_radius := 19.0
## Leckerlis: [Anteil der Runde 0..1, seitlich rechts in m, nach oben in m]
var treats: Array = []
## Gegenwinde: [Anteil der Runde 0..1, seitlich rechts in m, nach oben in m, Radius in m, Laenge in m]
var winds: Array = []


## Hilfsfunktion: Rundkurs aus [Winkel in Grad, Abstand zur Mitte, Hoehe].
func ring(points: Array, radius_scale: float = 1.0) -> void:
	control_points.clear()
	for p in points:
		var a := deg_to_rad(p[0])
		var r: float = p[1] * radius_scale
		control_points.append(Vector3(cos(a) * r, p[2], -sin(a) * r))
