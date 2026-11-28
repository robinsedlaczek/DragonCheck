class_name TrackPath
extends RefCounted
## Geschlossene Rennstrecke als Kurve durch Kontrollpunkte. Die Kurve wird einmal in
## gleichmaessigen Abstaenden abgetastet; alle Abfragen arbeiten in Streckenmetern.

const STEP := 2.0

var pts := PackedVector3Array()
var tans := PackedVector3Array()
var length := 0.0


func build(ctrl: PackedVector3Array) -> void:
	# 1. fein abtasten (Catmull-Rom, geschlossen)
	var fine := PackedVector3Array()
	var n := ctrl.size()
	for i in n:
		var p0 := ctrl[(i - 1 + n) % n]
		var p1 := ctrl[i]
		var p2 := ctrl[(i + 1) % n]
		var p3 := ctrl[(i + 2) % n]
		for k in 48:
			fine.append(p1.cubic_interpolate(p2, p0, p3, float(k) / 48.0))
	fine.append(fine[0])
	# 2. Laengen aufsummieren
	var acc := PackedFloat32Array([0.0])
	for i in range(1, fine.size()):
		acc.append(acc[i - 1] + fine[i].distance_to(fine[i - 1]))
	var total := acc[acc.size() - 1]
	# 3. gleichmaessig neu abtasten
	var count := int(round(total / STEP))
	var step := total / count
	var j := 0
	pts.clear()
	for i in count:
		var d := i * step
		while j < acc.size() - 2 and acc[j + 1] < d:
			j += 1
		var t := inverse_lerp(acc[j], acc[j + 1], d)
		pts.append(fine[j].lerp(fine[j + 1], t))
	length = total
	tans.clear()
	for i in count:
		tans.append((pts[(i + 1) % count] - pts[(i - 1 + count) % count]).normalized())


func _step() -> float:
	return length / pts.size()


func wrap_s(s: float) -> float:
	return fposmod(s, length)


func pos_at(s: float) -> Vector3:
	var f := wrap_s(s) / _step()
	var i := int(f) % pts.size()
	return pts[i].lerp(pts[(i + 1) % pts.size()], f - floor(f))


func tan_at(s: float) -> Vector3:
	var f := wrap_s(s) / _step()
	var i := int(f) % pts.size()
	return tans[i].lerp(tans[(i + 1) % pts.size()], f - floor(f)).normalized()


## Koordinatensystem an der Strecke: x = rechts, y = oben, -z = Flugrichtung.
func frame_at(s: float) -> Basis:
	var f := tan_at(s)
	var right := f.cross(Vector3.UP).normalized()
	var up := right.cross(f).normalized()
	return Basis(right, up, -f)


## Punkt an Streckenmeter s, seitlich versetzt (x = rechts, y = oben).
func point(s: float, lateral: Vector2) -> Vector3:
	var b := frame_at(s)
	return pos_at(s) + b.x * lateral.x + b.y * lateral.y


## Naechster Streckenmeter zu p, gesucht im Fenster um hint.
func closest(p: Vector3, hint: float, window: float) -> float:
	var st := _step()
	var n := pts.size()
	var center := int(wrap_s(hint) / st)
	var span := int(window / st)
	var best := center
	var best_d := 1e12
	for k in range(-span, span + 1):
		var i := (center + k + n * 4) % n
		var d := p.distance_squared_to(pts[i])
		if d < best_d:
			best_d = d
			best = i
	var fine := clampf((p - pts[best]).dot(tans[best]), -st, st)
	return wrap_s(best * st + fine)


## Kuerzeste Differenz b - a auf der Rundstrecke (zwischen -L/2 und +L/2).
func delta(a: float, b: float) -> float:
	var d := fposmod(b - a, length)
	if d > length * 0.5:
		d -= length
	return d


## Waagerechter Abstand zur Strecke und deren Hoehe dort (grob, fuer die Platzierung von Kulissen).
func clearance(x: float, z: float) -> Vector2:
	var best := 1e12
	var y := 0.0
	for i in range(0, pts.size(), 6):
		var dx := pts[i].x - x
		var dz := pts[i].z - z
		var d := dx * dx + dz * dz
		if d < best:
			best = d
			y = pts[i].y
	return Vector2(sqrt(best), y)
