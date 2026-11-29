class_name MeadowBall
extends Node3D
## Colourful ball on the dragon meadow. The dragons nudge it; it rolls, bounces and rebounds
## off pond, stable, nest and trees. When two dragons play, they take turns.

const RADIUS := 1.3
const CENTRE := Vector3(6.0, 0.0, 16.0)
const FIELD := 46.0

var world: MeadowWorld
var velocity := Vector3.ZERO
## Dragons currently playing (at most two), and who may nudge next.
var players: Array[MeadowDragon] = []
var turn := 0

var _mesh: MeshInstance3D


func setup(meadow: MeadowWorld, pos: Vector3) -> void:
	world = meadow
	var k := MeshKit.new()
	k.sphere(Vector3.ZERO, Vector3.ONE * RADIUS, 10, 18)
	_mesh = k.attach(self, Mat.shader("ball", {"stripes": 6.0}))
	position = Vector3(pos.x, world.ground_at(pos.x, pos.z) + RADIUS, pos.z)


func is_resting() -> bool:
	return velocity.length() < 1.2


## Whose turn is it? With a single player always that player.
func is_turn_of(dragon: MeadowDragon) -> bool:
	if players.size() < 2:
		return true
	return players[turn % players.size()] == dragon


func kick(direction: Vector3, strength: float) -> void:
	velocity = direction.normalized() * strength + Vector3(0, 5.5, 0)
	turn += 1
	Sfx.play("flap", -10.0, 1.6)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	velocity.y -= 18.0 * dt
	position += velocity * dt
	var ground := world.height_at(position.x, position.z) + RADIUS
	if position.y < ground:
		position.y = ground
		if velocity.y < -2.5:
			velocity.y = -velocity.y * 0.5
		else:
			velocity.y = 0.0
		# Rolling friction
		var flat := Vector3(velocity.x, 0, velocity.z)
		flat = flat.move_toward(Vector3.ZERO, (2.0 + flat.length() * 0.5) * dt)
		velocity.x = flat.x
		velocity.z = flat.z
	# Bounce off obstacles and the edge of the playing field
	for b in world.blocks():
		_bounce(Vector2(b.x, b.z), b.y + RADIUS, false)
	_bounce(Vector2(CENTRE.x, CENTRE.z), FIELD, true)
	# Roll visibly
	var flat_speed := Vector3(velocity.x, 0, velocity.z)
	if flat_speed.length() > 0.05:
		var axis := Vector3.UP.cross(flat_speed.normalized())
		_mesh.rotate(axis.normalized(), flat_speed.length() * dt / RADIUS)


func _bounce(centre: Vector2, radius: float, inside: bool) -> void:
	var p := Vector2(position.x, position.z) - centre
	var d := p.length()
	if d < 0.01 or (inside and d <= radius) or (not inside and d >= radius):
		return
	var n := p / d
	var target := centre + n * radius
	position.x = target.x
	position.z = target.y
	var v := Vector2(velocity.x, velocity.z)
	var along := v.dot(n)
	# Only deflect when the ball rolls into the obstacle or out of the field.
	if (inside and along > 0.0) or (not inside and along < 0.0):
		v -= n * along * 1.6
		velocity.x = v.x
		velocity.z = v.y
