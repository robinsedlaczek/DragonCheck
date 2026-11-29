class_name DragonVisual
extends Node3D
## Sichtbares Drachenmodell mit Animation. Kapselt das Modell: die Spiellogik kennt nur
## diese Klasse, sodass das prozedurale Modell spaeter durch ein modelliertes ersetzt werden kann.
##
## Die Haltung wird jedes Bild aus drei Grundhaltungen gemischt: Stehen/Laufen, Schlafen
## und Fliegen. Dadurch gibt es weiche Uebergaenge (Hinlegen, Abheben, Landen).

enum Pose { FLY, STAND }

## Eine vollstaendige Koerperhaltung: Drehung aller Gelenke.
class Frame:
	var body_y := 0.0
	var body := Quaternion.IDENTITY
	var shoulder: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var wrist: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var hip: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var neck1 := Quaternion.IDENTITY
	var neck2 := Quaternion.IDENTITY
	var head := Quaternion.IDENTITY
	var jaw := 0.0

	func mix(other: Frame, t: float) -> Frame:
		if t <= 0.001:
			return self
		if t >= 0.999:
			return other
		var f := Frame.new()
		f.body_y = lerpf(body_y, other.body_y, t)
		f.body = body.slerp(other.body, t)
		for i in 2:
			f.shoulder[i] = shoulder[i].slerp(other.shoulder[i], t)
			f.wrist[i] = wrist[i].slerp(other.wrist[i], t)
			f.hip[i] = hip[i].slerp(other.hip[i], t)
		f.neck1 = neck1.slerp(other.neck1, t)
		f.neck2 = neck2.slerp(other.neck2, t)
		f.head = head.slerp(other.head, t)
		f.jaw = lerpf(jaw, other.jaw, t)
		return f


var def: DragonDefinition
var pose: Pose = Pose.FLY

# Vom DragonBuilder gefuellt. Index 0 = rechts, 1 = links.
var body: Node3D
var neck1: Node3D
var neck2: Node3D
var head: Node3D
var jaw: Node3D
var shoulders: Array[Node3D] = [null, null]
var wrists: Array[Node3D] = [null, null]
var hips: Array[Node3D] = [null, null]
var shoulder_local := Vector3.ZERO
var wrist_local := Vector3.ZERO
var hip_local := Vector3.ZERO
var leg_length := 1.36
var skin_materials: Array[ShaderMaterial] = []

## Fluegelschlaege pro Sekunde und Ausschlag (0 = Gleiten, 1 = kraeftig).
var flap_rate := 1.2
var flap_amp := 1.0
## 0 = am Boden, 1 = in der Luft. Zwischenwerte beim Abheben und Landen.
var air := 1.0
## 0 = Kopf oben, 1 = Kopf am Boden (fressen/trinken).
var eat := 0.0
## 0 = wach, 1 = liegt und schlaeft.
var sleep := 0.0
## 0 = Kopf oben, 1 = Hals nach vorn gestreckt und Maul weit offen (drohen, zuschnappen).
var bite := 0.0
## 0 = steht, 1 = laeuft. walk_phase wird vom Aufrufer passend zur Wegstrecke weitergedreht.
var walk := 0.0
var walk_phase := 0.0
## Kopf folgt der Lenkung (x: links/rechts, y: hoch/runter), -1..1.
var look := Vector2.ZERO

var _phase := 0.0
var _t := 0.0
var _air := 1.0
var _eat := 0.0
var _sleep := 0.0
var _walk := 0.0
var _bite := 0.0
var _sway := -1.0
var _stand_pitch := deg_to_rad(14.0)
var _stand_height := 1.7
var _stand_shoulder := 1.0
var _stand_yaw := deg_to_rad(26.0)
var _sleep_shoulder := 0.3


func setup(definition: DragonDefinition) -> void:
	def = definition
	DragonBuilder.build(self, def)
	_t = randf() * 20.0
	_phase = randf() * TAU
	_solve_stand()
	_animate(0.0)


## Setzt die Haltung sofort (ohne Uebergang): FLY = in der Luft, STAND = am Boden.
func set_pose(p: Pose) -> void:
	pose = p
	air = 1.0 if p == Pose.FLY else 0.0
	_air = air
	_animate(0.0)


func _process(delta: float) -> void:
	_animate(delta)


func _animate(delta: float) -> void:
	_t += delta
	_phase += delta * flap_rate * TAU
	_air = move_toward(_air, air, delta * 1.1)
	_eat = lerpf(_eat, eat, clampf(delta * 2.5, 0.0, 1.0))
	_sleep = move_toward(_sleep, sleep, delta * 0.55)
	_walk = move_toward(_walk, walk, delta * 3.0)
	_bite = lerpf(_bite, bite, clampf(delta * 9.0, 0.0, 1.0))

	var a := smoothstep(0.0, 1.0, _air)
	var f: Frame
	if a >= 0.999:
		f = _frame_fly()
	else:
		f = _frame_stand().mix(_frame_sleep(), smoothstep(0.0, 1.0, _sleep))
		f = f.mix(_frame_fly(), a)
	body.position = Vector3(0, f.body_y, 0)
	body.basis = Basis(f.body)
	for i in 2:
		shoulders[i].basis = Basis(f.shoulder[i])
		wrists[i].basis = Basis(f.wrist[i])
		hips[i].basis = Basis(f.hip[i])
	neck1.basis = Basis(f.neck1)
	neck2.basis = Basis(f.neck2)
	head.basis = Basis(f.head)
	jaw.basis = Basis(Vector3.RIGHT, -f.jaw)

	# Schwanzbewegung: im Flug lebhaft, am Boden ruhig, im Schlaf fast still.
	var sway := lerpf(lerpf(0.12, 0.02, _sleep), 0.22, a)
	if absf(sway - _sway) > 0.005:
		_sway = sway
		for m in skin_materials:
			m.set_shader_parameter("sway_amp", sway)
			m.set_shader_parameter("sway_speed", lerpf(1.1, 2.6, a))


func _q(axis: Vector3, angle: float) -> Quaternion:
	return Quaternion(axis, angle)


func _frame_fly() -> Frame:
	var f := Frame.new()
	var a := sin(_phase)
	var sh := deg_to_rad(7.0) + flap_amp * deg_to_rad(31.0) * a
	var wr := flap_amp * deg_to_rad(30.0) * sin(_phase - 1.0) - deg_to_rad(5.0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		f.shoulder[i] = _q(Vector3.BACK, sh * s)
		f.wrist[i] = _q(Vector3.BACK, wr * s)
		f.hip[i] = _q(Vector3.RIGHT, deg_to_rad(-66.0) + sin(_t * 1.7 + i) * 0.04)
	# Der Koerper hebt sich beim Abschlag der Fluegel.
	f.body_y = -a * 0.13 * flap_amp
	f.body = _q(Vector3.RIGHT, cos(_phase) * 0.02 * flap_amp)
	f.neck1 = _q(Vector3.UP, -look.x * 0.22) * _q(Vector3.RIGHT, deg_to_rad(-9.0) + look.y * 0.12 + a * 0.02)
	f.neck2 = _q(Vector3.UP, -look.x * 0.22) * _q(Vector3.RIGHT, deg_to_rad(-9.0) + look.y * 0.12)
	f.head = _q(Vector3.UP, -look.x * 0.15) * _q(Vector3.RIGHT, deg_to_rad(-5.0) - a * 0.02)
	f.jaw = 0.04
	return f


func _frame_stand() -> Frame:
	var f := Frame.new()
	var e := smoothstep(0.0, 1.0, _eat)
	var w := _walk
	var breathe := sin(_t * 1.3)
	var step := sin(walk_phase)
	f.body_y = _stand_height + breathe * 0.02 + w * absf(cos(walk_phase)) * 0.07
	# Beim Laufen wiegt sich der Koerper leicht von Seite zu Seite.
	f.body = _q(Vector3.BACK, w * step * 0.035) * _q(Vector3.RIGHT, _stand_pitch)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		# Kreuzgang: rechter Fluegelarm schwingt mit dem linken Hinterbein.
		var arm := sin(walk_phase + (PI if i == 0 else 0.0))
		var leg := sin(walk_phase + (0.0 if i == 0 else PI))
		var lift := maxf(cos(walk_phase + (PI if i == 0 else 0.0)), 0.0)
		f.shoulder[i] = _q(Vector3.UP, (_stand_yaw + w * arm * 0.34) * s) \
				* _q(Vector3.BACK, -(_stand_shoulder - w * lift * 0.1) * s)
		# Hand nach oben-hinten einklappen (wie ein Flugsaurier am Boden)
		var fold := _stand_shoulder + deg_to_rad(74.0) + breathe * 0.015
		f.wrist[i] = _q(Vector3.BACK, fold * s) * _q(Vector3.UP, deg_to_rad(-42.0) * s)
		f.hip[i] = _q(Vector3.RIGHT, -_stand_pitch + w * leg * 0.42)
	var look_yaw := sin(_t * 0.37) * 0.3 * (1.0 - e) * (1.0 - w * 0.7)
	var nod := w * sin(walk_phase * 2.0) * 0.04
	f.neck1 = _q(Vector3.UP, look_yaw * 0.5) * _q(Vector3.RIGHT, lerpf(deg_to_rad(20.0), deg_to_rad(-50.0), e) + breathe * 0.012 + nod)
	f.neck2 = _q(Vector3.UP, look_yaw * 0.5) * _q(Vector3.RIGHT, lerpf(deg_to_rad(8.0), deg_to_rad(-34.0), e) - nod)
	f.head = _q(Vector3.RIGHT, lerpf(deg_to_rad(-32.0), deg_to_rad(20.0), e) + sin(_t * 0.53) * 0.05)
	var chew := e * (0.22 + 0.18 * sin(_t * 8.0))
	var yawn := maxf(0.0, sin(_t * 0.21) - 0.93) * 6.0
	f.jaw = 0.03 + chew + yawn * (1.0 - e)
	if _bite > 0.001:
		# Zuschnappen: Hals waagerecht nach vorn, Kopf gerade, Maul auf
		f.neck1 = f.neck1.slerp(_q(Vector3.RIGHT, deg_to_rad(-8.0)), _bite)
		f.neck2 = f.neck2.slerp(_q(Vector3.RIGHT, deg_to_rad(-8.0)), _bite)
		f.head = f.head.slerp(_q(Vector3.RIGHT, deg_to_rad(2.0)), _bite)
		f.jaw = lerpf(f.jaw, 0.75, _bite)
	return f


## Liegend: Bauch am Boden, Beine und Fluegel angelegt, Kopf seitlich abgelegt.
func _frame_sleep() -> Frame:
	var f := Frame.new()
	var breathe := sin(_t * 0.8)
	f.body_y = 0.6 + breathe * 0.035
	f.body = Quaternion.IDENTITY
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		# Fluegelarm nach hinten an den Koerper legen, Hand flach darueber falten.
		f.shoulder[i] = _q(Vector3.UP, deg_to_rad(-58.0) * s) * _q(Vector3.BACK, -_sleep_shoulder * s)
		f.wrist[i] = _q(Vector3.BACK, _sleep_shoulder * s) * _q(Vector3.UP, deg_to_rad(150.0) * s)
		# Hinterbeine nach vorn unter den Bauch ziehen.
		f.hip[i] = _q(Vector3.BACK, deg_to_rad(16.0) * s) * _q(Vector3.RIGHT, deg_to_rad(78.0))
	f.neck1 = _q(Vector3.UP, deg_to_rad(34.0)) * _q(Vector3.RIGHT, deg_to_rad(-18.0) + breathe * 0.01)
	f.neck2 = _q(Vector3.UP, deg_to_rad(40.0)) * _q(Vector3.RIGHT, deg_to_rad(-22.0))
	f.head = _q(Vector3.UP, deg_to_rad(26.0)) * _q(Vector3.RIGHT, deg_to_rad(26.0))
	f.jaw = 0.02 + maxf(breathe, 0.0) * 0.04
	return f


## Berechnet die Standhaltung: Fuesse auf den Boden, dann den Schulterwinkel so,
## dass die Fluegelkrallen den Boden beruehren. Dasselbe fuer die Liegehaltung.
func _solve_stand() -> void:
	var bb := Basis(Vector3.RIGHT, _stand_pitch)
	_stand_height = leg_length - (bb * hip_local).y
	_stand_shoulder = _solve_shoulder(bb, _stand_height, _stand_yaw, 0.22)
	_sleep_shoulder = _solve_shoulder(Basis.IDENTITY, 0.6, deg_to_rad(-58.0), 0.3)


func _solve_shoulder(body_basis: Basis, height: float, yaw: float, wrist_height: float) -> float:
	var shoulder_world := body_basis * shoulder_local + Vector3(0, height, 0)
	var best := 1e9
	var result := 0.0
	for step in 181:
		var ang := deg_to_rad(float(step) * 0.5)
		var wb := body_basis * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -ang)
		var w := shoulder_world + wb * wrist_local
		var err := absf(w.y - wrist_height)
		if err < best:
			best = err
			result = ang
	return result


## Punkt im Raum, an dem der Reiter bzw. die VR-Kamera sitzt.
func rider_point() -> Vector3:
	return Vector3(0, 1.15, -0.55)
