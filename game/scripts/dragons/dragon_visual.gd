class_name DragonVisual
extends Node3D
## Sichtbares Drachenmodell mit Animation. Kapselt das Modell: die Spiellogik kennt nur
## diese Klasse, sodass das prozedurale Modell spaeter durch ein modelliertes ersetzt werden kann.

enum Pose { FLY, STAND }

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
## 0 = Kopf oben, 1 = Kopf am Boden (fressen/trinken).
var eat := 0.0
## Kopf folgt der Lenkung (x: links/rechts, y: hoch/runter), -1..1.
var look := Vector2.ZERO

var _phase := 0.0
var _t := 0.0
var _eat_smooth := 0.0
var _stand_pitch := deg_to_rad(14.0)
var _stand_height := 1.7
var _stand_shoulder := 1.0
var _stand_yaw := deg_to_rad(26.0)


func setup(definition: DragonDefinition) -> void:
	def = definition
	DragonBuilder.build(self, def)
	_t = randf() * 20.0
	_phase = randf() * TAU
	_solve_stand()
	_animate(0.0)


func set_pose(p: Pose) -> void:
	pose = p
	var sway := 0.22 if p == Pose.FLY else 0.12
	for m in skin_materials:
		m.set_shader_parameter("sway_amp", sway)
		m.set_shader_parameter("sway_speed", 2.6 if p == Pose.FLY else 1.1)
	_animate(0.0)


func _process(delta: float) -> void:
	_animate(delta)


func _animate(delta: float) -> void:
	_t += delta
	if pose == Pose.FLY:
		_animate_fly(delta)
	else:
		_animate_stand(delta)


func _animate_fly(delta: float) -> void:
	_phase += delta * flap_rate * TAU
	var a := sin(_phase)
	var sh := deg_to_rad(7.0) + flap_amp * deg_to_rad(31.0) * a
	var wr := flap_amp * deg_to_rad(30.0) * sin(_phase - 1.0) - deg_to_rad(5.0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		shoulders[i].basis = Basis(Vector3.BACK, sh * s)
		wrists[i].basis = Basis(Vector3.BACK, wr * s)
		hips[i].basis = Basis(Vector3.RIGHT, deg_to_rad(-66.0) + sin(_t * 1.7 + i) * 0.04)
	# Der Koerper hebt sich beim Abschlag der Fluegel.
	body.position = Vector3(0, -a * 0.13 * flap_amp, 0)
	body.basis = Basis(Vector3.RIGHT, cos(_phase) * 0.02 * flap_amp)
	neck1.basis = Basis(Vector3.UP, -look.x * 0.22) * Basis(Vector3.RIGHT, deg_to_rad(-9.0) + look.y * 0.12 + a * 0.02)
	neck2.basis = Basis(Vector3.UP, -look.x * 0.22) * Basis(Vector3.RIGHT, deg_to_rad(-9.0) + look.y * 0.12)
	head.basis = Basis(Vector3.UP, -look.x * 0.15) * Basis(Vector3.RIGHT, deg_to_rad(-5.0) - a * 0.02)
	jaw.basis = Basis(Vector3.RIGHT, -0.04)


func _animate_stand(delta: float) -> void:
	_eat_smooth = lerpf(_eat_smooth, eat, clampf(delta * 2.5, 0.0, 1.0))
	var e := smoothstep(0.0, 1.0, _eat_smooth)
	var breathe := sin(_t * 1.3)
	body.position = Vector3(0, _stand_height + breathe * 0.02, 0)
	body.basis = Basis(Vector3.RIGHT, _stand_pitch)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		shoulders[i].basis = Basis(Vector3.UP, _stand_yaw * s) * Basis(Vector3.BACK, -_stand_shoulder * s)
		# Hand nach oben-hinten einklappen (wie ein Flugsaurier am Boden)
		var fold := _stand_shoulder + deg_to_rad(74.0) + breathe * 0.015
		wrists[i].basis = Basis(Vector3.BACK, fold * s) * Basis(Vector3.UP, deg_to_rad(-42.0) * s)
		hips[i].basis = Basis(Vector3.RIGHT, -_stand_pitch)
	var look_yaw := sin(_t * 0.37) * 0.3 * (1.0 - e)
	neck1.basis = Basis(Vector3.UP, look_yaw * 0.5) * Basis(Vector3.RIGHT, lerpf(deg_to_rad(20.0), deg_to_rad(-50.0), e) + breathe * 0.012)
	neck2.basis = Basis(Vector3.UP, look_yaw * 0.5) * Basis(Vector3.RIGHT, lerpf(deg_to_rad(8.0), deg_to_rad(-34.0), e))
	head.basis = Basis(Vector3.RIGHT, lerpf(deg_to_rad(-32.0), deg_to_rad(20.0), e) + sin(_t * 0.53) * 0.05)
	var chew := e * (0.22 + 0.18 * sin(_t * 8.0))
	var yawn := maxf(0.0, sin(_t * 0.21) - 0.93) * 6.0
	jaw.basis = Basis(Vector3.RIGHT, -(0.03 + chew + yawn * (1.0 - e)))


## Berechnet die Standhaltung: Fuesse auf den Boden, dann den Schulterwinkel so,
## dass die Fluegelkrallen den Boden beruehren.
func _solve_stand() -> void:
	var bb := Basis(Vector3.RIGHT, _stand_pitch)
	_stand_height = leg_length - (bb * hip_local).y
	var shoulder_world := bb * shoulder_local + Vector3(0, _stand_height, 0)
	var best := 1e9
	for step in 181:
		var ang := deg_to_rad(float(step) * 0.5)
		var wb := bb * Basis(Vector3.UP, _stand_yaw) * Basis(Vector3.BACK, -ang)
		var w := shoulder_world + wb * wrist_local
		var err := absf(w.y - 0.22)
		if err < best:
			best = err
			_stand_shoulder = ang


## Punkt im Raum, an dem der Reiter bzw. die VR-Kamera sitzt.
func rider_point() -> Vector3:
	return Vector3(0, 1.15, -0.55)
