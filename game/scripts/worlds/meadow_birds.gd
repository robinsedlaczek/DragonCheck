class_name MeadowBirds
extends Node3D
## Vogelschwarm, der in weitem Bogen ueber die Drachenwiese zieht. Fliegende Drachen
## koennen sich hinter den Schwarm setzen und ein Stueck mitfliegen.

const SPEED := 11.0

var heading := Vector3.FORWARD

var _angle := 0.0
var _birds: Array[Node3D] = []


func setup(seed_angle: float) -> void:
	_angle = seed_angle
	var k := MeshKit.new()
	# Koerper (hell), Fluegel mit dunklen Spitzen; Blick nach -z
	k.color = Color(0.95, 0.95, 0.93)
	k.sphere(Vector3.ZERO, Vector3(0.16, 0.14, 0.5), 5, 8)
	k.sphere(Vector3(0, 0.05, -0.55), Vector3(0.1, 0.1, 0.16), 4, 6)
	for s: float in [-1.0, 1.0]:
		var white := Color(0.95, 0.95, 0.93)
		var dark := Color(0.12, 0.12, 0.14)
		k.ctri(Vector3(0, 0, -0.25), Vector3(s * 0.9, 0, -0.1), Vector3(0, 0, 0.3), white, white, white)
		k.ctri(Vector3(s * 0.9, 0, -0.1), Vector3(s * 1.7, 0, 0.15), Vector3(0, 0, 0.3), white, dark, white)
	var mesh := k.commit()
	# Keilformation
	for i in 7:
		var bird := MeshInstance3D.new()
		bird.mesh = mesh
		bird.material_override = Mat.shader("bird", {"phase": i * 1.7, "flap_speed": 8.0 + (i % 3)})
		var row := (i + 1) / 2
		var side := 1.0 if i % 2 == 0 else -1.0
		bird.position = Vector3(side * row * 2.4, sin(i * 2.0) * 0.5, row * 2.6) if i > 0 else Vector3.ZERO
		add_child(bird)
		_birds.append(bird)
	_step(0.0)


func _path(a: float) -> Vector3:
	return Vector3(4.0 + 100.0 * cos(a), 25.0 + 5.0 * sin(a * 2.0), 10.0 + 58.0 * sin(a))


func _process(delta: float) -> void:
	_step(minf(delta, 0.1))


func _step(dt: float) -> void:
	var here := _path(_angle)
	var ahead := _path(_angle + 0.01)
	var tangent := ahead - here
	_angle += SPEED * dt / (tangent.length() / 0.01)
	heading = tangent.normalized()
	position = here
	basis = Basis.looking_at(heading, Vector3.UP)


## Platz hinter dem Schwarm fuer einen mitfliegenden Drachen.
func follow_point(slot: int) -> Vector3:
	var side := basis.x * ((slot % 2) * 2.0 - 1.0) * 7.0
	return position - heading * 15.0 + Vector3(0, 1.5, 0) + side
