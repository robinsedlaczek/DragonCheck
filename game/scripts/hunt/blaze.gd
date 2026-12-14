class_name Blaze
extends Node3D
## Free flight: the breath of the dragons leaves its mark on the world. Trees and other
## scattered things and the buildings and rocks of a world start to burn in a stream of fire
## and are iced over in a stream of ice. It only shows; after a while the fire goes out and the
## ice melts.

## Seconds a fire burns or ice stays, and how long it takes to vanish at the end.
const LIFETIME := 20.0
const FADE := 1.5
## How many fires and patches of ice there may be at a time; the oldest go first.
const LIMIT := 40
## Scattered things smaller or larger than this (longest side, meters) are left alone: pebbles
## and flowers do not burn, and buildings are covered by their obstacle boxes.
const MIN_SIZE := 1.5
const MAX_SIZE := 25.0
## A MultiMesh with more copies than this is not looked at (grass, the pieces of a ring).
const MAX_COPIES := 4000
const CELL := 60.0
## Radius of the fire or ice on the wall of a building.
const PATCH := 6.0
## How many new fires or patches of ice one stream starts per frame (the nearest things first).
const PER_FRAME := 3


## Something that can burn or be iced.
class Spot:
	var centre := Vector3.ZERO
	var radius := 1.0
	var height := 1.0
	## For a building: [x0, x1, z0, z1, bottom, top]; empty for a scattered thing.
	var box: Array = []
	var mark: Mark


## A fire or a patch of ice.
class Mark:
	var fire := true
	var node: Node3D
	var time := 0.0
	var spot: Spot
	var full := Vector3.ONE


var spots: Array[Spot] = []
var marks: Array[Mark] = []
## How many things were set on fire and iced so far (for tests).
var lit := 0
var iced := 0

var _grid: Dictionary = {}
static var _crystal: ArrayMesh


## Collects everything of the world that can burn.
func setup(world: WorldBase) -> void:
	name = "Blaze"
	for mmi in world.scattered:
		if not is_instance_valid(mmi) or mmi.multimesh == null or mmi.multimesh.mesh == null:
			continue
		var mm := mmi.multimesh
		if mm.instance_count > MAX_COPIES:
			continue
		var box := mm.mesh.get_aabb()
		var places: Array = mmi.get_meta(&"transforms", [])
		for place: Transform3D in places:
			var t := mmi.transform * place
			var size := box.size * t.basis.get_scale()
			var longest := maxf(size.x, maxf(size.y, size.z))
			if longest < MIN_SIZE or longest > MAX_SIZE:
				continue
			var spot := Spot.new()
			spot.centre = t * box.get_center()
			spot.radius = maxf(size.x, size.z) * 0.5
			spot.height = size.y
			_add(spot, spot.centre.x - spot.radius, spot.centre.x + spot.radius, spot.centre.z - spot.radius, spot.centre.z + spot.radius)
	var seen := {}
	for cell: Array in world._obstacles.values():
		for box: Array in cell:
			if seen.has(box):
				continue
			seen[box] = true
			var spot := Spot.new()
			spot.box = box
			spot.centre = Vector3((box[0] + box[1]) * 0.5, (box[4] + box[5]) * 0.5, (box[2] + box[3]) * 0.5)
			spot.radius = maxf(box[1] - box[0], box[3] - box[2]) * 0.5
			spot.height = box[5] - box[4]
			_add(spot, box[0], box[1], box[2], box[3])


func _add(spot: Spot, x0: float, x1: float, z0: float, z1: float) -> void:
	spots.append(spot)
	for cx in range(int(floor(x0 / CELL)), int(floor(x1 / CELL)) + 1):
		for cz in range(int(floor(z0 / CELL)), int(floor(z1 / CELL)) + 1):
			var key := Vector2i(cx, cz)
			if not _grid.has(key):
				_grid[key] = []
			_grid[key].append(spot)


## The spots near a point.
func spots_near(p: Vector3) -> Array:
	return _grid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL))), [])


## Where the stream of a dragon would touch this spot: its centre, or for a building the point
## of the building nearest to the middle of the stream.
static func touch_point(spot: Spot, origin: Vector3, direction: Vector3) -> Vector3:
	if spot.box.is_empty():
		return spot.centre
	var b := spot.box
	var best := Vector3.ZERO
	var best_d := 1e12
	for along: float in [6.0, 16.0, 28.0, 40.0]:
		var p := origin + direction * along
		var q := Vector3(clampf(p.x, b[0], b[1]), clampf(p.y, b[4], b[5]), clampf(p.z, b[2], b[3]))
		var d := p.distance_squared_to(q)
		if d < best_d:
			best_d = d
			best = q
	return best


func tick(racers: Array[Racer], delta: float) -> void:
	for i in range(marks.size() - 1, -1, -1):
		var mark := marks[i]
		mark.time += delta
		if mark.time >= LIFETIME:
			_remove(mark)
			continue
		# At the end the fire dies down and the ice melts away.
		var left := LIFETIME - mark.time
		if left < FADE and not mark.fire:
			mark.node.scale = mark.full * maxf(left / FADE, 0.01)
		elif left < FADE and mark.node is GPUParticles3D:
			(mark.node as GPUParticles3D).emitting = false
	for racer in racers:
		if racer.breathing and racer.active:
			breathe(racer.mouth(), racer.forward(), racer.def.breath == DragonDefinition.BreathKind.FIRE)


## A stream of fire or ice from origin along direction: what it touches is marked, the nearest
## things first and a few per frame.
func breathe(origin: Vector3, direction: Vector3, fire: bool) -> void:
	var looked := {}
	var found: Array = []
	for along: float in [0.0, 15.0, 30.0, 45.0]:
		var p := origin + direction * along
		for dx: float in [-12.0, 12.0]:
			for dz: float in [-12.0, 12.0]:
				var key := Vector2i(int(floor((p.x + dx) / CELL)), int(floor((p.z + dz) / CELL)))
				if looked.has(key):
					continue
				looked[key] = true
				for spot: Spot in _grid.get(key, []):
					var at := touch_point(spot, origin, direction)
					var reach := 2.0 if not spot.box.is_empty() else minf(spot.radius, 6.0)
					if not Breath.hits(origin, direction, at, reach):
						continue
					if spot.mark != null and spot.mark.fire == fire:
						# It burns or is iced already: the stream keeps it so.
						spot.mark.time = 0.0
					else:
						found.append([at.distance_squared_to(origin), spot, at])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(found.size(), PER_FRAME):
		mark(found[i][1], fire, found[i][2])


## Sets a spot on fire or ices it at this point. The other breath replaces the mark; the same
## one keeps it alive.
func mark(spot: Spot, fire: bool, at: Vector3) -> Mark:
	if spot.mark != null:
		if spot.mark.fire == fire:
			spot.mark.time = minf(spot.mark.time, 0.0)
			return spot.mark
		_remove(spot.mark)
	var m := Mark.new()
	m.fire = fire
	m.spot = spot
	var building := not spot.box.is_empty()
	var radius := PATCH if building else spot.radius
	var height := PATCH * 1.6 if building else spot.height
	if fire:
		var flames := HuntFx.flames(radius * 0.9, height * 0.8 + 3.0, 40)
		add_child(flames)
		flames.position = at if building else spot.centre
		m.node = flames
		lit += 1
	else:
		var shell := MeshInstance3D.new()
		shell.mesh = crystal()
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shell)
		shell.position = at if building else spot.centre
		m.full = Vector3(radius * 1.15, PATCH * 0.9 if building else height * 0.62, radius * 1.15)
		shell.scale = m.full
		m.node = shell
		iced += 1
	spot.mark = m
	marks.append(m)
	while marks.size() > LIMIT:
		_remove(marks[0])
	return m


func _remove(m: Mark) -> void:
	marks.erase(m)
	if m.spot != null and m.spot.mark == m:
		m.spot.mark = null
	if is_instance_valid(m.node):
		m.node.queue_free()


## How many fires (true) or patches of ice (false) there are right now.
func count(fire: bool) -> int:
	var n := 0
	for m in marks:
		if m.fire == fire:
			n += 1
	return n


## A lump of ice with spikes, one meter in radius: the shell around something iced.
static func crystal() -> ArrayMesh:
	if _crystal == null:
		var k := MeshKit.new()
		k.smooth = false
		k.color = Color(0.55, 0.82, 1.0)
		k.sphere(Vector3.ZERO, Vector3.ONE, 5, 8)
		k.color = Color(0.8, 0.95, 1.0)
		for i in 9:
			var a := i * 2.4
			var b := -0.9 + i * 0.25
			var out := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
			k.cylinder(out * 0.8, out * 1.35, 0.26, 0.0, 5)
		# Icicles hanging from the rim
		for i in 7:
			var a := i * 0.9
			var from := Vector3(cos(a) * 0.85, -0.35, sin(a) * 0.85)
			k.cylinder(from, from + Vector3(0, -0.6, 0), 0.12, 0.0, 5)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(1, 1, 1, 0.5)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.12
		mat.metallic = 0.15
		mat.emission_enabled = true
		mat.emission = Color(0.55, 0.8, 1.0)
		mat.emission_energy_multiplier = 0.3
		_crystal = k.commit(mat)
	return _crystal
