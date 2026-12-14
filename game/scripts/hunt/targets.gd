class_name Targets
extends Node3D
## The flying objects of a free flight. Every world has two kinds of its own: a common one and a
## rare one that is worth more. Each object circles a point near the track and carries a pulsing
## ring of light, so that it is seen from afar as something that gives points. One that gets
## into the breath of a dragon, or that a dragon touches, is gone and comes back elsewhere a
## little later.

## Seconds until a burst object is back.
const RESPAWN := 7.0
## The objects are this much larger than the sizes in the table say.
const BIGGER := 1.35
## The ring of light around an object: its radius relative to the object, and how it pulses.
const HALO := 1.75
const HALO_PULSE := 0.14
## A dragon this close to the edge of an object has touched it.
const TOUCH := 4.0
## How far beside the track, below and above it the objects fly.
const SIDE := 110.0
const BELOW := 8.0
const ABOVE := 45.0
## Lowest height above the ground and distance kept from the ceiling of the world.
const GROUND_CLEARANCE := 12.0
const CEILING_CLEARANCE := 12.0

const GOLD := Color(1.0, 0.8, 0.2)

## The two kinds of every world: [common, rare]. name = what the player reads when one is hit,
## fire / ice = what it turns into when it is shot down (see Remains), shape = which mesh,
## size = its radius in meters (times BIGGER), speed in m/s.
const KINDS := {
	&"medieval": [
		{"name": "Papierdrache", "fire": &"scraps", "ice": &"block", "points": 10, "shape": &"kite", "color": Color(0.9, 0.2, 0.2), "accent": Color(1.0, 0.85, 0.2), "size": 2.6, "speed": 7.0},
		{"name": "Goldener Wetterhahn", "fire": &"roast", "ice": &"pack", "points": 30, "shape": &"cock", "color": GOLD, "accent": Color(1.0, 0.55, 0.1), "size": 2.4, "speed": 12.0, "glow": 0.35},
	],
	&"scifi": [
		{"name": "Lieferdrohne", "fire": &"charred", "ice": &"block", "points": 10, "shape": &"drone", "color": Color(0.75, 0.8, 0.88), "accent": Color(0.2, 0.9, 1.0), "size": 2.4, "speed": 9.0},
		{"name": "Leuchtkugel", "fire": &"sparks", "ice": &"iceball", "points": 30, "shape": &"orb", "color": Color(1.0, 0.3, 0.9), "accent": Color(0.3, 1.0, 0.9), "size": 2.2, "speed": 14.0, "glow": 1.6},
	],
	&"berlin": [
		{"name": "Luftballon", "fire": &"confetti", "ice": &"cone", "points": 10, "shape": &"balloon", "color": Color(0.95, 0.15, 0.2), "accent": Color(0.95, 0.95, 0.95), "size": 2.4, "speed": 5.0},
		{"name": "Goldener Berliner", "fire": &"charred", "ice": &"cone", "points": 30, "shape": &"doughnut", "color": GOLD, "accent": Color(1.0, 0.97, 0.9), "size": 2.4, "speed": 11.0, "glow": 0.7},
	],
	&"silvester": [
		{"name": "Rakete", "fire": &"fireworks", "ice": &"block", "points": 10, "shape": &"rocket", "color": Color(0.9, 0.15, 0.2), "accent": Color(0.95, 0.95, 1.0), "size": 2.4, "speed": 13.0, "glow": 0.5},
		{"name": "Goldrakete", "fire": &"fireworks", "ice": &"block", "points": 30, "shape": &"rocket", "color": GOLD, "accent": Color(1.0, 0.5, 0.1), "size": 2.8, "speed": 18.0, "glow": 1.4},
	],
	&"volcano": [
		{"name": "Lavabrocken", "fire": &"sparks", "ice": &"stone", "points": 10, "shape": &"lump", "color": Color(0.22, 0.1, 0.07), "accent": Color(1.0, 0.4, 0.05), "size": 2.5, "speed": 8.0, "glow": 0.9},
		{"name": "Feuervogel", "fire": &"egg", "ice": &"iced", "points": 30, "shape": &"bird", "color": Color(1.0, 0.45, 0.05), "accent": Color(1.0, 0.9, 0.3), "size": 2.6, "speed": 15.0, "glow": 1.5},
	],
	&"clouds": [
		{"name": "Luftballon", "fire": &"confetti", "ice": &"cone", "points": 10, "shape": &"balloon", "color": Color(0.2, 0.55, 1.0), "accent": Color(1.0, 1.0, 1.0), "size": 2.4, "speed": 5.0},
		{"name": "Regenbogenballon", "fire": &"confetti", "ice": &"cone", "points": 30, "shape": &"rainbow", "color": Color(1.0, 0.3, 0.3), "accent": Color(0.4, 0.3, 1.0), "size": 2.8, "speed": 9.0, "glow": 0.6},
	],
	&"deathstar": [
		{"name": "Spähsonde", "fire": &"charred", "ice": &"block", "points": 10, "shape": &"probe", "color": Color(0.32, 0.34, 0.38), "accent": Color(1.0, 0.15, 0.1), "size": 2.3, "speed": 9.0},
		{"name": "Kommandosonde", "fire": &"charred", "ice": &"block", "points": 30, "shape": &"probe", "color": Color(0.85, 0.7, 0.25), "accent": Color(0.3, 1.0, 0.4), "size": 2.8, "speed": 14.0, "glow": 0.8},
	],
	&"pigeons": [
		{"name": "Brieftaube", "fire": &"roast", "ice": &"pack", "points": 10, "shape": &"bird", "color": Color(0.86, 0.87, 0.9), "accent": Color(1.0, 1.0, 1.0), "size": 2.3, "speed": 11.0},
		{"name": "Goldtaube", "fire": &"roast", "ice": &"pack", "points": 30, "shape": &"bird", "color": GOLD, "accent": Color(1.0, 0.95, 0.6), "size": 2.5, "speed": 15.0, "glow": 0.9},
	],
	&"ice": [
		{"name": "Schneeball", "fire": &"drops", "ice": &"snowman", "points": 10, "shape": &"snowball", "color": Color(0.97, 0.98, 1.0), "accent": Color(0.8, 0.9, 1.0), "size": 2.3, "speed": 8.0, "glow": 0.15},
		{"name": "Eiskristall", "fire": &"drops", "ice": &"snowflake", "points": 30, "shape": &"crystal", "color": Color(0.55, 0.85, 1.0), "accent": Color(0.9, 0.98, 1.0), "size": 2.6, "speed": 12.0, "glow": 1.3},
	],
	&"saturn": [
		{"name": "Komet", "fire": &"star", "ice": &"iceball", "points": 10, "shape": &"comet", "color": Color(0.75, 0.9, 1.0), "accent": Color(0.3, 0.6, 1.0), "size": 2.4, "speed": 14.0, "glow": 1.2},
		{"name": "Satellit", "fire": &"charred", "ice": &"block", "points": 30, "shape": &"satellite", "color": Color(0.85, 0.75, 0.35), "accent": Color(0.15, 0.3, 0.8), "size": 2.8, "speed": 10.0, "glow": 0.4},
	],
}
## The kinds of a world that has none of its own.
const FALLBACK: StringName = &"clouds"


## One flying object.
class Thing:
	## 0 = common, 1 = rare.
	var kind := 0
	var node: MeshInstance3D
	var centre := Vector3.ZERO
	var orbit := 20.0
	var angle := 0.0
	## Radians per second; the sign is the direction of the circle.
	var turn := 0.3
	var bob := 0.0
	var size := 2.5
	## Seconds until it is back (0 = it is there).
	var rest := 0.0
	var grow := 1.0
	## Set when it is hit: by the breath (true) or by touch (false).
	var by_breath := false
	var halo: MeshInstance3D

	func position() -> Vector3:
		return centre + Vector3(cos(angle) * orbit, sin(bob) * 3.0, sin(angle) * orbit)

	func there() -> bool:
		return rest <= 0.0


var world: WorldBase
var path: TrackPath
var track_id: StringName = FALLBACK
var things: Array[Thing] = []
var rng := RandomNumberGenerator.new()
var _meshes: Array[ArrayMesh] = []
var _time := 0.0

static var _halo_mesh: QuadMesh
static var _halo_materials: Array[StandardMaterial3D] = []


## The two kinds of a track: [common, rare].
static func kinds_of(track: StringName) -> Array:
	return KINDS.get(track, KINDS[FALLBACK])


## How many objects of each kind fly over a track of this length: [common, rare].
static func counts_for(length: float) -> Vector2i:
	var common := clampi(int(length / 55.0), 26, 48)
	return Vector2i(common, maxi(common / 6, 4))


func setup(world_node: WorldBase, track: TrackPath, id: StringName) -> void:
	name = "Targets"
	world = world_node
	path = track
	track_id = id
	rng.seed = hash(String(id)) + 23
	var kinds := kinds_of(id)
	for kind: Dictionary in kinds:
		_meshes.append(mesh_for(kind))
	var counts := counts_for(path.length)
	for k in 2:
		for i in counts[k]:
			var thing := Thing.new()
			thing.kind = k
			thing.size = size_of(kinds[k])
			thing.node = MeshInstance3D.new()
			thing.node.mesh = _meshes[k]
			thing.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(thing.node)
			thing.halo = MeshInstance3D.new()
			thing.halo.mesh = halo_mesh()
			thing.halo.material_override = halo_material(k)
			thing.halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			thing.node.add_child(thing.halo)
			things.append(thing)
			_place(thing)
	_show(0.0)


## Radius of an object of this kind in meters.
static func size_of(kind: Dictionary) -> float:
	return float(kind["size"]) * BIGGER


## A square that carries the ring of light.
static func halo_mesh() -> QuadMesh:
	if _halo_mesh == null:
		_halo_mesh = QuadMesh.new()
		_halo_mesh.size = Vector2(2.0, 2.0)
	return _halo_mesh


## The ring of light of the common (0, white) and the rare kind (1, gold): it always faces the
## camera and glows through fog and dusk.
static func halo_material(kind: int) -> StandardMaterial3D:
	if _halo_materials.is_empty():
		var ring := Gradient.new()
		ring.offsets = PackedFloat32Array([0.0, 0.55, 0.8, 0.9, 1.0])
		ring.colors = PackedColorArray([Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.16), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = ring
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 128
		tex.height = 128
		for color: Color in [Color(0.85, 0.97, 1.0), GOLD]:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.albedo_color = color
			mat.albedo_texture = tex
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.disable_fog = true
			_halo_materials.append(mat)
	return _halo_materials[kind]


func kind_of(thing: Thing) -> Dictionary:
	return kinds_of(track_id)[thing.kind]


## How many objects are there right now (rare = only the rare ones, -1 = all).
func count(kind: int = -1) -> int:
	var n := 0
	for thing in things:
		if thing.there() and (kind < 0 or thing.kind == kind):
			n += 1
	return n


## Gives an object a new place: near the track, above the ground, below the ceiling and outside
## of everything that stands in the world.
func _place(thing: Thing) -> void:
	var speed := float(kind_of(thing)["speed"]) * rng.randf_range(0.8, 1.2)
	for attempt in 10:
		thing.orbit = rng.randf_range(12.0, 34.0)
		var s := rng.randf() * path.length
		var centre := path.point(s, Vector2(rng.randf_range(-SIDE, SIDE), rng.randf_range(-BELOW, ABOVE)))
		var low := world.height_at(centre.x, centre.z) + world.floor_margin + GROUND_CLEARANCE
		var high := world.ceiling - CEILING_CLEARANCE
		centre.y = clampf(centre.y, minf(low, high), high)
		thing.centre = centre
		if world.push_out(centre, thing.orbit * 0.5 + 6.0).distance_to(centre) < 0.05:
			break
	thing.angle = rng.randf() * TAU
	thing.bob = rng.randf() * TAU
	thing.turn = speed / thing.orbit * (1.0 if rng.randf() < 0.5 else -1.0)
	thing.rest = 0.0
	thing.grow = 0.0


## Moves the objects and brings burst ones back.
func tick(delta: float) -> void:
	_time += delta
	for thing in things:
		if thing.rest > 0.0:
			thing.rest -= delta
			if thing.rest <= 0.0:
				_place(thing)
		thing.angle += thing.turn * delta
		thing.bob += delta * 1.3
		thing.grow = minf(thing.grow + delta * 3.0, 1.0)
	_show(delta)


func _show(_delta: float) -> void:
	for thing in things:
		var node := thing.node
		if thing.rest > 0.0:
			node.visible = false
			continue
		node.visible = true
		var size := thing.grow
		thing.halo.scale = Vector3.ONE * thing.size * HALO * (1.0 + HALO_PULSE * sin(_time * 4.0 + thing.bob))
		# The nose (-z) points along the circle.
		var ahead := Vector3(-sin(thing.angle), 0.0, cos(thing.angle)) * signf(thing.turn)
		node.transform = Transform3D(Basis.looking_at(ahead, Vector3.UP).scaled(Vector3.ONE * maxf(size, 0.01)), thing.position())


## Takes an object away: it was shot down or touched. What is seen in its place is up to the
## caller (see Hunt).
func burst(thing: Thing) -> void:
	thing.rest = RESPAWN
	thing.node.visible = false


## The objects this dragon shoots down or touches right now. They burst; the caller gives the
## points.
func hits_of(racer: Racer) -> Array[Thing]:
	var found: Array[Thing] = []
	var at := racer.global_position
	var origin := racer.mouth()
	var direction := racer.forward()
	var far := Breath.RANGE + 12.0
	for thing in things:
		if not thing.there():
			continue
		var p := thing.position()
		var d2 := p.distance_squared_to(at)
		if d2 > far * far:
			continue
		var touch := TOUCH + thing.size
		var touched := d2 <= touch * touch
		if touched or (racer.breathing and Breath.hits(origin, direction, p, thing.size)):
			thing.by_breath = not touched
			burst(thing)
			found.append(thing)
	return found


## Dots for the track miniature: the objects that are there.
func marks() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for thing in things:
		if thing.there():
			list.append({"pos": thing.position(), "color": GOLD if thing.kind == 1 else Color(1, 1, 1, 0.85), "radius": 3.0 if thing.kind == 1 else 1.8, "plain": true})
	return list


# ---------------------------------------------------------------- Meshes

## The mesh of a kind, about `size` meters in radius, nose towards -z.
static func mesh_for(kind: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var color: Color = kind["color"]
	var accent: Color = kind["accent"]
	var r := size_of(kind)
	k.color = color
	match kind["shape"]:
		&"kite":
			_kite(k, r, color, accent)
		&"cock":
			_cock(k, r, color, accent)
		&"drone":
			_drone(k, r, color, accent)
		&"orb":
			_orb(k, r, color, accent)
		&"balloon":
			_balloon(k, r, [color], accent)
		&"rainbow":
			_balloon(k, r, [Color(0.95, 0.2, 0.2), Color(1.0, 0.6, 0.1), Color(1.0, 0.9, 0.2), Color(0.3, 0.8, 0.3), Color(0.25, 0.5, 1.0), Color(0.6, 0.3, 0.9)], Color(1, 1, 1))
		&"doughnut":
			_doughnut(k, r, color, accent)
		&"rocket":
			_rocket(k, r, color, accent)
		&"lump":
			_lump(k, r, color, accent)
		&"bird":
			_bird(k, r, color, accent)
		&"probe":
			_probe(k, r, color, accent)
		&"snowball":
			_snowball(k, r, color, accent)
		&"crystal":
			_crystal(k, r, color, accent)
		&"comet":
			_comet(k, r, color, accent)
		&"satellite":
			_satellite(k, r, color, accent)
		_:
			k.sphere(Vector3.ZERO, Vector3.ONE * r, 6, 10)
	var paint := Mat.std(Color.WHITE, 0.55)
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow := float(kind.get("glow", 0.0))
	if glow > 0.0:
		paint.emission_enabled = true
		paint.emission = color.lerp(accent, 0.3)
		# A gentle glow: the shape and its colors must stay readable.
		paint.emission_energy_multiplier = glow * 0.4
	return k.commit(paint)


## A flat diamond of paper on a cross of sticks, with a tail of bows.
static func _kite(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	var top := Vector3(0, r, 0)
	var bottom := Vector3(0, -r * 1.1, 0)
	var left := Vector3(-r * 0.8, r * 0.25, 0)
	var right := Vector3(r * 0.8, r * 0.25, 0)
	var middle := Vector3(0, r * 0.25, -r * 0.45)
	k.color = color
	k.tri(top, right, middle)
	k.tri(left, top, middle)
	k.color = accent
	k.tri(right, bottom, middle)
	k.tri(bottom, left, middle)
	k.color = Color(0.35, 0.22, 0.1)
	k.cylinder(top, bottom, 0.06, 0.06, 5)
	k.cylinder(left, right, 0.06, 0.06, 5)
	for i in 4:
		var at := bottom + Vector3(sin(i * 1.3) * 0.3, -0.7 - i * 0.75, 0.25 + i * 0.35)
		k.color = accent if i % 2 == 0 else color
		k.box(at, Vector3(0.7, 0.28, 0.06))


## The golden cock of a weather vane, on its arrow.
static func _cock(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.sphere(Vector3(0, 0.1 * r, 0), Vector3(0.32, 0.45, 0.7) * r, 6, 10)
	k.sphere(Vector3(0, 0.62 * r, -0.55 * r), Vector3(0.2, 0.26, 0.24) * r, 5, 8)
	k.cylinder(Vector3(0, 0.6 * r, -0.72 * r), Vector3(0, 0.55 * r, -1.0 * r), 0.07 * r, 0.0, 6)
	# Tail feathers, fanned out
	for i in 5:
		var a := -0.5 + i * 0.3
		k.box(Vector3(0, (0.45 + 0.28 * cos(a)) * r, (0.75 + 0.2 * i * 0.2) * r), Vector3(0.06, 0.7, 0.2) * r, Basis(Vector3.RIGHT, a + 0.6))
	k.color = accent
	k.box(Vector3(0, 0.92 * r, -0.55 * r), Vector3(0.05, 0.2, 0.3) * r)
	k.box(Vector3(0, 0.42 * r, -0.66 * r), Vector3(0.05, 0.16, 0.1) * r)
	# The arrow below
	k.color = color.darkened(0.25)
	k.cylinder(Vector3(0, -0.5 * r, -1.0 * r), Vector3(0, -0.5 * r, 1.0 * r), 0.05 * r, 0.05 * r, 6)
	k.cylinder(Vector3(0, -0.5 * r, -1.0 * r), Vector3(0, -0.5 * r, -1.35 * r), 0.2 * r, 0.0, 6)
	k.cylinder(Vector3(0, -0.5 * r, 0), Vector3(0, -0.2 * r, 0), 0.05 * r, 0.05 * r, 6)


## A small drone with four rotors that carries a parcel.
static func _drone(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.box(Vector3.ZERO, Vector3(0.7, 0.28, 0.9) * r)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var arm := Vector3(x * 0.75, 0.1, z * 0.75) * r
			k.color = color.darkened(0.4)
			k.cylinder(Vector3(x * 0.2, 0.05, z * 0.3) * r, arm, 0.05 * r, 0.05 * r, 5)
			k.color = accent
			k.cylinder(arm + Vector3(0, 0.05 * r, 0), arm + Vector3(0, 0.1 * r, 0), 0.36 * r, 0.36 * r, 10)
	k.color = Color(0.72, 0.52, 0.3)
	k.box(Vector3(0, -0.42 * r, 0), Vector3(0.5, 0.42, 0.5) * r)
	k.color = accent
	k.box(Vector3(0, 0.0, -0.46 * r), Vector3(0.3, 0.1, 0.06) * r)


## A glowing ball of light with a ring around it.
static func _orb(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.sphere(Vector3.ZERO, Vector3.ONE * 0.62 * r, 8, 12)
	k.color = accent
	k.torus(Vector3.ZERO, Basis(Vector3.RIGHT, 0.5), 0.92 * r, Vector2(0.07, 0.07) * r, 20, 6)
	k.torus(Vector3.ZERO, Basis(Vector3.FORWARD, 0.9), 0.92 * r, Vector2(0.05, 0.05) * r, 20, 6)


## A toy balloon on its string; several colors make stripes from top to bottom.
static func _balloon(k: MeshKit, r: float, colors: Array, accent: Color) -> void:
	var bands := colors.size()
	if bands == 1:
		k.color = colors[0]
		k.sphere(Vector3(0, 0.15 * r, 0), Vector3(0.72, 0.9, 0.72) * r, 8, 12)
	else:
		# Slices of a sphere, one color each
		for i in bands:
			var from := -PI * 0.5 + PI * float(i) / bands
			var to := -PI * 0.5 + PI * float(i + 1) / bands
			k.color = colors[bands - 1 - i]
			k.cylinder(Vector3(0, (0.15 + sin(from) * 0.9) * r, 0), Vector3(0, (0.15 + sin(to) * 0.9) * r, 0),
				maxf(cos(from), 0.02) * 0.72 * r, maxf(cos(to), 0.02) * 0.72 * r, 12, false)
	k.color = accent
	k.sphere(Vector3(-0.25, 0.55, -0.3) * r, Vector3(0.12, 0.2, 0.08) * r, 4, 6)
	k.color = Color(colors[0]).darkened(0.3)
	k.cylinder(Vector3(0, -0.72 * r, 0), Vector3(0, -0.88 * r, 0), 0.02 * r, 0.12 * r, 6)
	k.color = Color(0.92, 0.92, 0.92)
	k.cylinder(Vector3(0, -0.88 * r, 0), Vector3(0.1 * r, -2.1 * r, 0.1 * r), 0.025, 0.025, 4)


## A doughnut with icing, as large as a cartwheel.
static func _doughnut(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	var tilt := Basis(Vector3.RIGHT, 1.1)
	k.color = color
	k.torus(Vector3.ZERO, tilt, 0.62 * r, Vector2(0.34, 0.3) * r, 20, 8)
	k.color = accent
	k.torus(tilt.y * 0.1 * r, tilt, 0.62 * r, Vector2(0.3, 0.24) * r, 20, 8)


## A fireworks rocket on its stick.
static func _rocket(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.cylinder(Vector3(0, 0, 0.5 * r), Vector3(0, 0, -0.5 * r), 0.24 * r, 0.24 * r, 10)
	k.color = accent
	k.cylinder(Vector3(0, 0, -0.5 * r), Vector3(0, 0, -1.0 * r), 0.3 * r, 0.0, 10)
	k.cylinder(Vector3(0, 0, 0.15 * r), Vector3(0, 0, 0.0), 0.25 * r, 0.25 * r, 10, false)
	k.color = Color(0.55, 0.4, 0.2)
	k.cylinder(Vector3(0, -0.26 * r, -0.3 * r), Vector3(0, -0.26 * r, 1.6 * r), 0.03 * r, 0.03 * r, 4)
	# The flame behind
	k.color = Color(1.0, 0.85, 0.3)
	k.cylinder(Vector3(0, 0, 0.5 * r), Vector3(0, 0, 1.2 * r), 0.2 * r, 0.0, 8)


## A lump of lava: dark crust, glowing cracks.
static func _lump(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.sphere(Vector3.ZERO, Vector3(0.8, 0.68, 0.74) * r, 6, 9)
	k.sphere(Vector3(0.36, 0.26, 0.1) * r, Vector3(0.48, 0.42, 0.5) * r, 5, 8)
	k.sphere(Vector3(-0.34, -0.2, 0.22) * r, Vector3(0.5, 0.4, 0.44) * r, 5, 8)
	k.color = accent
	k.sphere(Vector3(0.1, -0.1, -0.4) * r, Vector3(0.5, 0.44, 0.42) * r, 5, 8)
	k.sphere(Vector3(-0.2, 0.42, -0.05) * r, Vector3(0.34, 0.3, 0.36) * r, 5, 8)


## A bird with its wings spread.
static func _bird(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.sphere(Vector3.ZERO, Vector3(0.26, 0.24, 0.6) * r, 6, 10)
	k.sphere(Vector3(0, 0.16, -0.58) * r, Vector3(0.17, 0.17, 0.2) * r, 5, 8)
	k.color = Color(1.0, 0.7, 0.2)
	k.cylinder(Vector3(0, 0.14, -0.74) * r, Vector3(0, 0.1, -0.98) * r, 0.06 * r, 0.0, 6)
	for s: float in [-1.0, 1.0]:
		k.color = color
		k.tri(Vector3(s * 0.2, 0.1, -0.35) * r, Vector3(s * 1.15, 0.38, 0.0) * r, Vector3(s * 0.2, 0.08, 0.3) * r)
		k.color = accent
		k.tri(Vector3(s * 1.15, 0.38, 0.0) * r, Vector3(s * 0.95, 0.3, 0.5) * r, Vector3(s * 0.2, 0.08, 0.3) * r)
	# Tail
	k.color = accent
	k.tri(Vector3(-0.16, 0.02, 0.5) * r, Vector3(0.16, 0.02, 0.5) * r, Vector3(-0.3, 0.1, 1.05) * r)
	k.tri(Vector3(0.16, 0.02, 0.5) * r, Vector3(0.3, 0.1, 1.05) * r, Vector3(-0.3, 0.1, 1.05) * r)


## A round probe with one eye and feelers.
static func _probe(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.sphere(Vector3.ZERO, Vector3.ONE * 0.6 * r, 7, 12)
	k.color = color.darkened(0.35)
	k.torus(Vector3.ZERO, Basis.IDENTITY, 0.62 * r, Vector2(0.08, 0.1) * r, 18, 6)
	k.color = accent
	k.sphere(Vector3(0, 0.05, -0.52) * r, Vector3.ONE * 0.2 * r, 5, 8)
	k.color = color.darkened(0.2)
	for i in 4:
		var a := TAU * i / 4.0 + 0.6
		var from := Vector3(cos(a) * 0.3, -0.5, sin(a) * 0.3) * r
		k.cylinder(from, from + Vector3(cos(a) * 0.25, -0.6, sin(a) * 0.25) * r, 0.04 * r, 0.015 * r, 4)
	k.cylinder(Vector3(0, 0.55 * r, 0), Vector3(0.1 * r, 1.15 * r, 0), 0.03 * r, 0.01 * r, 4)


## A large ball of snow.
static func _snowball(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.sphere(Vector3.ZERO, Vector3.ONE * 0.8 * r, 7, 12)
	k.color = accent
	for i in 7:
		var a := i * 2.4
		var b := i * 1.1 - 1.2
		var at := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b)) * 0.72 * r
		k.sphere(at, Vector3.ONE * (0.16 + 0.05 * (i % 3)) * r, 4, 6)


## A crystal of ice: a long double point with smaller ones around it.
static func _crystal(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.cylinder(Vector3.ZERO, Vector3(0, r, 0), 0.34 * r, 0.0, 6)
	k.cylinder(Vector3.ZERO, Vector3(0, -r, 0), 0.34 * r, 0.0, 6)
	k.color = accent
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a), 0.25 if i % 2 == 0 else -0.25, sin(a))
		k.cylinder(out * 0.15 * r, out * 0.85 * r, 0.14 * r, 0.0, 5)


## A comet: a bright head and a tail behind it.
static func _comet(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.sphere(Vector3(0, 0, -0.4 * r), Vector3.ONE * 0.5 * r, 6, 10)
	k.color = accent
	k.cylinder(Vector3(0, 0, -0.3 * r), Vector3(0, 0.1 * r, 2.2 * r), 0.42 * r, 0.0, 10, false)
	k.color = color.lerp(accent, 0.5)
	k.cylinder(Vector3(0, 0, -0.3 * r), Vector3(0.25 * r, -0.1 * r, 1.5 * r), 0.3 * r, 0.0, 8, false)


## A satellite: a box of gold foil, two wings of solar cells, a dish.
static func _satellite(k: MeshKit, r: float, color: Color, accent: Color) -> void:
	k.color = color
	k.box(Vector3.ZERO, Vector3(0.5, 0.5, 0.7) * r)
	k.color = accent
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.95, 0, 0) * r, Vector3(1.0, 0.04, 0.5) * r)
	k.color = Color(0.85, 0.87, 0.9)
	k.cylinder(Vector3(-0.25, 0, 0) * r, Vector3(-0.45, 0, 0) * r, 0.03 * r, 0.03 * r, 4)
	k.cylinder(Vector3(0.25, 0, 0) * r, Vector3(0.45, 0, 0) * r, 0.03 * r, 0.03 * r, 4)
	k.cylinder(Vector3(0, 0.25, -0.1) * r, Vector3(0, 0.5, -0.3) * r, 0.03 * r, 0.3 * r, 10, false)
	k.cylinder(Vector3(0, 0, 0.35) * r, Vector3(0, 0.1, 0.9) * r, 0.02 * r, 0.02 * r, 4)
