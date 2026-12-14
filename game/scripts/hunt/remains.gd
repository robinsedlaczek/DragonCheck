class_name Remains
extends Node3D
## What a flying object turns into when a dragon shoots it down: by fire something burnt,
## roasted or exploding, by ice something frozen – each fitting its world, as the pigeons of
## Taubenstadt turn into roast chickens and frozen packs. Most remains fall to the ground;
## some are only a burst (confetti, fireworks, drops of water, sparks).

const GRAVITY := 22.0
## Seconds after which remains are gone even if they have not reached the ground.
const LIMIT := 4.0

## Remains that are only a burst of particles.
const BURSTS: Array[StringName] = [&"scraps", &"confetti", &"fireworks", &"sparks", &"drops"]
## Remains that fall, made from the object itself: charred and burning, in a block of ice,
## turned to ice.
const FROM_OBJECT: Array[StringName] = [&"charred", &"block", &"iced"]
## Remains that fall with a shape of their own.
const SHAPES: Array[StringName] = [&"roast", &"pack", &"cone", &"snowman", &"egg", &"stone", &"snowflake", &"iceball", &"star"]

const ICE := Color(0.72, 0.9, 1.0)

var world: WorldBase
var fx: HuntFx
## What is falling right now: {"node", "velocity", "spin", "time", "what", "hang"}.
var falling: Array[Dictionary] = []
## How many remains of each sort were made (for tests).
var made: Dictionary = {}
var last := &""
var rng := RandomNumberGenerator.new()

static var _meshes: Dictionary = {}
static var _ice_block: Mesh


## Every sort of remains there is.
static func all() -> Array[StringName]:
	return BURSTS + FROM_OBJECT + SHAPES


## What an object of this kind becomes by fire or by ice.
static func of(kind: Dictionary, fire: bool) -> StringName:
	return kind.get("fire" if fire else "ice", &"charred" if fire else &"block")


## Turns a shot object into its remains at this place. mesh = the mesh of the object, size =
## its radius, push = the speed the remains start with. hang: they stay where they are (to look
## at them). Returns the sort of the remains.
func drop(kind: Dictionary, mesh: Mesh, size: float, at: Vector3, fire: bool, push: Vector3, hang: bool = false) -> StringName:
	var what := of(kind, fire)
	made[what] = int(made.get(what, 0)) + 1
	last = what
	if BURSTS.has(what):
		_burst(what, at, size, kind)
		return what
	var node := _build(what, mesh, size)
	node.name = String(what).capitalize()
	add_child(node)
	node.position = at
	node.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
	var spin := Vector3(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0), rng.randf_range(-3.0, 3.0))
	if hang:
		spin = Vector3(0, 0.6, 0)
		push = Vector3.ZERO
	falling.append({"node": node, "velocity": push + Vector3(0, 5.0, 0), "spin": spin, "time": 0.0, "what": what, "hang": hang})
	# A puff at the moment of the change
	if fx != null:
		fx.sparks(at, [Color(1.0, 0.8, 0.3), Color(1.0, 0.45, 0.1)] if fire else [Color(1, 1, 1), ICE], 16, 10.0, 6.0, size * 0.3)
	return what


func _burst(what: StringName, at: Vector3, size: float, kind: Dictionary) -> void:
	if fx == null:
		return
	match what:
		&"scraps":
			# Burning scraps of paper float down.
			fx.sparks(at, [Color(1.0, 0.6, 0.1), Color(0.15, 0.1, 0.08), Color(1.0, 0.85, 0.3), kind["color"]], 34, 9.0, 5.0, size * 0.28)
		&"confetti":
			fx.sparks(at, [Color(1.0, 0.25, 0.3), Color(1.0, 0.85, 0.2), Color(0.3, 0.8, 0.4), Color(0.3, 0.55, 1.0), Color(0.9, 0.4, 0.9), kind["color"]], 46, 12.0, 6.0, size * 0.2)
		&"fireworks":
			fx.sparks(at, [Color(1.0, 0.9, 0.5), Color(1.0, 0.3, 0.3), Color(0.4, 1.0, 0.5), Color(0.5, 0.7, 1.0), kind["color"]], 70, 26.0, 7.0, size * 0.32)
			fx.sparks(at, [Color(1.0, 1.0, 0.9)], 20, 9.0, 2.0, size * 0.5)
			Sfx.play("bang", -5.0, 1.3)
		&"sparks":
			fx.sparks(at, [Color(1.0, 0.85, 0.3), Color(1.0, 0.45, 0.05), kind["accent"]], 44, 18.0, 14.0, size * 0.3)
		&"drops":
			fx.sparks(at, [Color(0.55, 0.8, 1.0), Color(0.8, 0.93, 1.0)], 36, 7.0, 24.0, size * 0.22)


func _build(what: StringName, mesh: Mesh, size: float) -> Node3D:
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match what:
		&"charred":
			node.mesh = mesh
			node.material_override = Mat.std(Color(0.07, 0.06, 0.055), 0.95)
			var fire := HuntFx.flames(size * 0.45, size * 1.8, 16)
			fire.local_coords = false
			node.add_child(fire)
		&"block":
			node.mesh = mesh
			node.scale = Vector3.ONE * 0.85
			var shell := MeshInstance3D.new()
			shell.mesh = ice_block()
			shell.scale = Vector3.ONE * size * 2.3
			shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(shell)
		&"iced":
			node.mesh = mesh
			var frost := Mat.glow(ICE, 0.35)
			frost.roughness = 0.15
			node.material_override = frost
		_:
			node.mesh = shape(what)
			node.scale = Vector3.ONE * size
			if what == &"star":
				var tail := HuntFx.flames(0.35, 3.0, 14)
				tail.local_coords = false
				node.add_child(tail)
	return node


## Lets the remains fall until they reach the ground.
func tick(delta: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var thing := falling[i]
		var node: Node3D = thing["node"]
		node.rotation += (thing["spin"] as Vector3) * delta
		if thing["hang"]:
			continue
		var velocity: Vector3 = thing["velocity"]
		velocity.y -= GRAVITY * delta
		velocity.x *= 1.0 - minf(delta * 0.8, 1.0)
		velocity.z *= 1.0 - minf(delta * 0.8, 1.0)
		thing["velocity"] = velocity
		thing["time"] = float(thing["time"]) + delta
		node.position += velocity * delta
		var ground := world.height_at(node.position.x, node.position.z) if world != null else -1e9
		if node.position.y <= ground + 0.5 or float(thing["time"]) > LIMIT:
			node.queue_free()
			falling.remove_at(i)


# ---------------------------------------------------------------- Meshes

## A cube of clear ice, one meter wide.
static func ice_block() -> Mesh:
	if _ice_block == null:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.7, 0.9, 1.0, 0.45)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.08
		mat.metallic = 0.2
		mat.emission_enabled = true
		mat.emission = Color(0.5, 0.8, 1.0)
		mat.emission_energy_multiplier = 0.25
		box.material = mat
		_ice_block = box
	return _ice_block


## The mesh of remains with a shape of their own, about one meter in radius.
static func shape(what: StringName) -> ArrayMesh:
	if _meshes.has(what):
		return _meshes[what]
	var k := MeshKit.new()
	var glow := Color.BLACK
	var energy := 0.0
	match what:
		&"roast":
			_roast(k)
		&"pack":
			_pack(k)
		&"cone":
			_cone(k)
		&"snowman":
			_snowman(k)
		&"egg":
			k.color = Color(1.0, 0.82, 0.25)
			k.sphere(Vector3.ZERO, Vector3(0.62, 0.85, 0.62), 8, 12)
			k.color = Color(1.0, 0.55, 0.1)
			for i in 5:
				k.sphere(Vector3(cos(i * 1.26) * 0.5, -0.1 + 0.25 * sin(i * 2.0), sin(i * 1.26) * 0.5), Vector3.ONE * 0.14, 4, 6)
			glow = Color(1.0, 0.7, 0.2)
			energy = 0.5
		&"stone":
			k.color = Color(0.13, 0.12, 0.13)
			k.sphere(Vector3.ZERO, Vector3(0.8, 0.66, 0.74), 5, 8)
			k.color = Color(0.2, 0.19, 0.2)
			k.sphere(Vector3(0.34, 0.25, 0.1), Vector3(0.46, 0.4, 0.5), 4, 7)
			k.sphere(Vector3(-0.34, -0.2, 0.22), Vector3(0.5, 0.4, 0.44), 4, 7)
		&"snowflake":
			_snowflake(k)
			glow = ICE
			energy = 0.5
		&"iceball":
			k.color = ICE
			k.sphere(Vector3.ZERO, Vector3.ONE * 0.8, 6, 10)
			k.color = Color(1, 1, 1)
			for i in 6:
				var a := i * 1.05
				k.cylinder(Vector3(cos(a), 0.2 * sin(i * 2.0), sin(a)) * 0.6, Vector3(cos(a), 0.3 * sin(i * 2.0), sin(a)) * 1.1, 0.16, 0.0, 5)
			glow = ICE
			energy = 0.3
		&"star":
			k.color = Color(1.0, 0.95, 0.6)
			k.sphere(Vector3.ZERO, Vector3.ONE * 0.45, 5, 8)
			for i in 5:
				var a := TAU * i / 5.0
				k.cylinder(Vector3(cos(a), sin(a), 0) * 0.3, Vector3(cos(a), sin(a), 0) * 1.0, 0.22, 0.0, 5)
			glow = Color(1.0, 0.85, 0.4)
			energy = 1.2
	var paint := Mat.std(Color.WHITE, 0.5)
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	if energy > 0.0:
		paint.emission_enabled = true
		paint.emission = glow
		paint.emission_energy_multiplier = energy
	_meshes[what] = k.commit(paint)
	return _meshes[what]


## A roast chicken: golden brown body, two drumsticks with white bone ends.
static func _roast(k: MeshKit) -> void:
	var brown := Color(0.5, 0.24, 0.05)
	k.color = brown
	k.sphere(Vector3.ZERO, Vector3(0.6, 0.48, 0.84), 6, 10)
	k.color = Color(0.6, 0.31, 0.08)
	k.sphere(Vector3(0, 0.2, -0.16), Vector3(0.48, 0.4, 0.6), 5, 8)
	for s: float in [-1.0, 1.0]:
		k.color = brown
		k.sphere(Vector3(s * 0.48, -0.04, 0.6), Vector3(0.26, 0.26, 0.4), 5, 8)
		k.cylinder(Vector3(s * 0.52, 0.0, 0.84), Vector3(s * 0.68, 0.28, 1.3), 0.14, 0.08, 6)
		k.color = Color(0.96, 0.94, 0.88)
		k.sphere(Vector3(s * 0.7, 0.32, 1.36), Vector3.ONE * 0.12, 4, 6)
		k.color = brown
		k.sphere(Vector3(s * 0.6, 0.08, -0.28), Vector3(0.16, 0.14, 0.34), 4, 6)


## A frozen pack from the freezer shelf: a pale blue frosted box with a label.
static func _pack(k: MeshKit) -> void:
	k.color = Color(0.62, 0.82, 0.98)
	k.box(Vector3.ZERO, Vector3(1.6, 1.1, 0.5))
	k.color = Color(0.95, 0.98, 1.0)
	k.box(Vector3(0, 0.52, 0), Vector3(1.66, 0.14, 0.56))
	k.box(Vector3(0, -0.52, 0), Vector3(1.66, 0.1, 0.56))
	k.color = Color(0.2, 0.4, 0.8)
	k.box(Vector3(0, 0.0, 0.26), Vector3(0.9, 0.5, 0.04))
	k.box(Vector3(0, 0.0, -0.26), Vector3(0.9, 0.5, 0.04))
	k.color = Color(1.0, 0.85, 0.3)
	k.sphere(Vector3(0, 0.0, 0.29), Vector3(0.2, 0.16, 0.03), 4, 8)


## Ice cream in a cone: two scoops.
static func _cone(k: MeshKit) -> void:
	k.color = Color(0.82, 0.6, 0.3)
	k.cylinder(Vector3(0, 0.1, 0), Vector3(0, -1.1, 0), 0.5, 0.0, 10)
	k.color = Color(0.7, 0.48, 0.22)
	k.torus(Vector3(0, 0.1, 0), Basis.IDENTITY, 0.5, Vector2(0.05, 0.05), 12, 5)
	k.color = Color(1.0, 0.6, 0.72)
	k.sphere(Vector3(0, 0.38, 0), Vector3.ONE * 0.5, 6, 10)
	k.color = Color(0.98, 0.96, 0.88)
	k.sphere(Vector3(0.05, 0.95, 0), Vector3.ONE * 0.42, 6, 10)
	k.color = Color(0.8, 0.1, 0.15)
	k.sphere(Vector3(0.08, 1.4, 0), Vector3.ONE * 0.13, 4, 6)


## A snowman with a carrot nose and a hat.
static func _snowman(k: MeshKit) -> void:
	k.color = Color(0.97, 0.98, 1.0)
	k.sphere(Vector3(0, -0.55, 0), Vector3.ONE * 0.62, 6, 10)
	k.sphere(Vector3(0, 0.25, 0), Vector3.ONE * 0.46, 6, 10)
	k.sphere(Vector3(0, 0.88, 0), Vector3.ONE * 0.33, 6, 10)
	k.color = Color(1.0, 0.5, 0.1)
	k.cylinder(Vector3(0, 0.88, -0.3), Vector3(0, 0.86, -0.75), 0.08, 0.0, 6)
	k.color = Color(0.08, 0.08, 0.09)
	for s: float in [-1.0, 1.0]:
		k.sphere(Vector3(s * 0.13, 0.98, -0.29), Vector3.ONE * 0.05, 3, 5)
	for i in 3:
		k.sphere(Vector3(0, 0.05 + i * 0.2, -0.45), Vector3.ONE * 0.05, 3, 5)
	k.cylinder(Vector3(0, 1.14, 0), Vector3(0, 1.18, 0), 0.42, 0.42, 10)
	k.cylinder(Vector3(0, 1.18, 0), Vector3(0, 1.6, 0), 0.27, 0.27, 10)
	k.color = Color(0.45, 0.3, 0.15)
	for s: float in [-1.0, 1.0]:
		k.cylinder(Vector3(s * 0.4, 0.3, 0), Vector3(s * 1.0, 0.65, 0), 0.03, 0.02, 4)


## A snowflake: six arms with side twigs.
static func _snowflake(k: MeshKit) -> void:
	k.color = Color(0.92, 0.97, 1.0)
	for i in 6:
		var turn := Basis(Vector3.FORWARD, TAU * i / 6.0)
		k.box(turn * Vector3(0, 0.55, 0), Vector3(0.1, 1.1, 0.1), turn)
		for s: float in [-1.0, 1.0]:
			for h: float in [0.5, 0.8]:
				var twig := turn * Basis(Vector3.FORWARD, s * 0.9)
				k.box(turn * Vector3(0, h, 0) + twig * Vector3(0, 0.14, 0), Vector3(0.07, 0.3, 0.07), twig)
	k.color = Color(0.75, 0.92, 1.0)
	k.sphere(Vector3.ZERO, Vector3(0.2, 0.2, 0.1), 4, 6)
