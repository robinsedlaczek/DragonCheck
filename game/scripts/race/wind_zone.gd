class_name WindZone
extends Node3D
## Gegenwind: ein sichtbarer Windschlauch entlang der Strecke. Wer hineingeraet, wird
## gegen die Flugrichtung zurueckgedrueckt. Der Schlauch fuellt nur einen Teil des Tors,
## man kann also seitlich ausweichen.

const PUSH := 62.0

var offset := 0.0
var lateral := Vector2.ZERO
var radius := 11.0
var half_length := 35.0

var _center := Vector3.ZERO
var _forward := Vector3.FORWARD


func setup(path: TrackPath, s: float, lat: Vector2, r: float, zone_length: float, color: Color) -> void:
	offset = s
	lateral = lat
	radius = r
	half_length = zone_length * 0.5
	_center = path.point(s, lat)
	_forward = path.tan_at(s)

	# Schlauch folgt der Strecke, damit er auch in Kurven im Tor bleibt.
	var pts := PackedVector3Array()
	var radii := PackedVector2Array()
	var steps := 10
	for i in steps + 1:
		var d := -half_length + zone_length * float(i) / steps
		pts.append(path.point(s + d, lat))
		radii.append(Vector2(r, r))
	for layer in 2:
		var k := MeshKit.new()
		var rr := PackedVector2Array()
		for i in radii.size():
			rr.append(radii[i] * (1.0 if layer == 0 else 0.55))
		k.loft(pts, rr, 16, Vector3.UP, false)
		var mat := Mat.shader("wind", {
			"tint": color, "tube_length": zone_length,
			"strength": 0.42 if layer == 0 else 0.3,
			"speed": 2.4 if layer == 0 else 3.4,
		})
		k.attach(self, mat, false)


## Schub an der Position pos (Nullvektor ausserhalb des Windes).
func push_at(pos: Vector3) -> Vector3:
	var d := pos - _center
	var along := d.dot(_forward)
	if absf(along) > half_length:
		return Vector3.ZERO
	var radial := (d - _forward * along).length()
	if radial > radius:
		return Vector3.ZERO
	var strength := smoothstep(radius, radius * 0.6, radial)
	strength *= smoothstep(half_length, half_length - 8.0, absf(along))
	return -_forward * PUSH * strength
