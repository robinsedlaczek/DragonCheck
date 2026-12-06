class_name Life
extends Node3D
## Moving background life of a world: people, vehicles, animals, flying things. It is scenery -
## nothing of it is an obstacle or counts in a race.
##
## A world describes what moves where with lane() and circle() and calls commit() at the end.
## All copies of one kind are drawn together (MultiMesh), their movement is computed on the
## graphics card (shaders/mover.gdshader, shaders/circler.gdshader). They cast no shadows.
## position_of() computes the same movement in script - for the tests.

## Switched off with --no-life (to measure what the life costs).
static var enabled := true

const LANE := 0
const CIRCLE := 1

## How the kinds move: step = bobbing of walkers (m), flap = beat of the wings, body = half the
## width that does not beat, bank = lean into the turn, wave = rise and sink on a circle.
const KINDS := {
	&"person": {"step": 0.09, "step_rate": 9.0},
	&"lantern": {"step": 0.09, "step_rate": 9.0},
	&"guard": {"step": 0.07, "step_rate": 7.0},
	&"sheep": {"step": 0.05, "step_rate": 6.0},
	&"polar_bear": {"step": 0.04, "step_rate": 4.0},
	&"penguin": {"step": 0.07, "step_rate": 11.0},
	&"cart": {"step": 0.03, "step_rate": 6.0},
	&"rider": {"step": 0.12, "step_rate": 8.0},
	&"sleigh": {"step": 0.03, "step_rate": 7.0},
	&"droid": {},
	&"rock": {"bank": 0.0},
	&"car": {},
	&"bus": {},
	&"boat": {"step": 0.05, "step_rate": 1.2},
	&"sailboat": {"step": 0.08, "step_rate": 1.0},
	&"hovercar": {},
	&"transport": {},
	&"shuttle": {"bank": 0.25},
	&"fighter": {"bank": 0.7},
	&"airship": {"bank": 0.0},
	&"drone": {"bank": 0.15, "wave": 0.03},
	&"bird": {"flap": 0.55, "flap_rate": 9.0, "wave": 0.05},
	&"bat": {"flap": 0.8, "flap_rate": 15.0, "wave": 0.08},
	&"phoenix": {"flap": 0.5, "flap_rate": 5.0, "wave": 0.05},
	&"pterosaur": {"flap": 0.28, "flap_rate": 2.6, "body": 0.5, "wave": 0.04, "bank": 0.45},
	&"unicorn": {"flap": 0.4, "flap_rate": 4.5, "body": 0.4, "wave": 0.04, "bank": 0.2},
}

## Everything that moves: {"kind", "way", "from", "to", "centre", "radius", "speed", "start",
## "size", "tint", "rise"}. speed: laps per second on a lane, radians per second on a circle.
var things: Array[Dictionary] = []
var committed := false
## Light of everything at night (0 = lit by the sun only).
var night := 0.0
var rng := RandomNumberGenerator.new()

static var _meshes := {}


func _init() -> void:
	rng.seed = 2020


## Things of one kind travel from `from` to `to` and begin again. speed in m/s.
## Options: "spread" sideways scatter in m, "side" distance to the right of the lane (so that
## oncoming traffic passes on the other side), "back" also in the opposite direction,
## "size" Vector2(smallest, largest), "tints" Array of colors, "glow" share of light 0..1,
## "ground" a Callable(x, z) giving the height of the terrain and "lift" metres above it.
func lane(kind: StringName, from: Vector3, to: Vector3, count: int, speed: float, options: Dictionary = {}) -> void:
	if not enabled or count <= 0 or from.distance_to(to) < 1.0:
		return
	if options.get("back", false):
		var once := options.duplicate()
		once["back"] = false
		lane(kind, from, to, (count + 1) / 2, speed, once)
		lane(kind, to, from, count / 2, speed, once)
		return
	var dir := (to - from).normalized()
	var right := dir.cross(Vector3.UP)
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	var length := from.distance_to(to)
	var spread: float = options.get("spread", 0.0)
	for i in count:
		var off := right * (float(options.get("side", 0.0)) + rng.randf_range(-spread, spread))
		var v := speed * rng.randf_range(0.8, 1.2)
		var a := from + off
		var b := to + off
		if options.has("ground"):
			# On the ground: also the things beside the lane stand on the terrain.
			var ground: Callable = options["ground"]
			a.y = float(ground.call(a.x, a.z)) + float(options.get("lift", 0.0))
			b.y = float(ground.call(b.x, b.z)) + float(options.get("lift", 0.0))
		things.append({
			"kind": kind, "way": LANE, "from": a, "to": b,
			"speed": v / length, "start": (i + rng.randf()) / count,
			"size": _size(options), "tint": _tint(options), "rise": 0.0,
		})


## Things of one kind circle around `centre`. speed in m/s along the circle.
## Options: "spread" share by which the radii differ (0.3 = 30 %), "height" the heights differ by
## this many metres, "dir" 1 or -1 (default: both), "size", "tints", "glow" as for lane().
func circle(kind: StringName, centre: Vector3, radius: float, count: int, speed: float, options: Dictionary = {}) -> void:
	if not enabled or count <= 0:
		return
	var spread: float = options.get("spread", 0.3)
	var height: float = options.get("height", radius * 0.3)
	var rise: float = KINDS.get(kind, {}).get("wave", 0.0)
	for i in count:
		var r := radius * rng.randf_range(1.0 - spread, 1.0 + spread)
		var dir: float = options.get("dir", 1.0 if rng.randf() < 0.5 else -1.0)
		things.append({
			"kind": kind, "way": CIRCLE, "centre": centre + Vector3(0, rng.randf_range(-0.5, 0.5) * height, 0),
			"radius": r, "speed": dir * speed * rng.randf_range(0.8, 1.2) / r, "start": rng.randf(),
			"size": _size(options), "tint": _tint(options), "rise": rise,
		})


func _size(options: Dictionary) -> float:
	var range: Vector2 = options.get("size", Vector2.ONE)
	return rng.randf_range(range.x, range.y)


func _tint(options: Dictionary) -> Color:
	var tints: Array = options.get("tints", [Color.WHITE])
	var c: Color = tints[rng.randi() % tints.size()]
	c.a = 1.0 - float(options.get("glow", 0.0))
	return c


## Where a thing is at a time (the same computation as in the shaders).
func position_of(index: int, time: float) -> Vector3:
	var t: Dictionary = things[index]
	if t["way"] == LANE:
		var from: Vector3 = t["from"]
		return from.lerp(t["to"], fposmod(time * float(t["speed"]) + float(t["start"]), 1.0))
	var a := time * float(t["speed"]) + float(t["start"]) * TAU
	var radius: float = t["radius"]
	var centre: Vector3 = t["centre"]
	return centre + Vector3(cos(a), 0.0, sin(a)) * radius + Vector3(0, sin(a * 2.0 + float(t["start"]) * 20.0) * radius * float(t["rise"]), 0)


func count(kind: StringName = &"") -> int:
	if kind == &"":
		return things.size()
	var n := 0
	for t in things:
		if t["kind"] == kind:
			n += 1
	return n


## The kinds that live here.
func kinds() -> Array[StringName]:
	var list: Array[StringName] = []
	for t in things:
		if not list.has(t["kind"]):
			list.append(t["kind"])
	return list


## Builds the groups of copies: one per kind and way of moving.
func commit() -> void:
	if committed:
		return
	committed = true
	var groups := {}
	for i in things.size():
		var key := "%s/%d" % [things[i]["kind"], things[i]["way"]]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	for key: String in groups:
		var list: Array = groups[key]
		var first: Dictionary = things[list[0]]
		var kind: StringName = first["kind"]
		var spec: Dictionary = KINDS.get(kind, {})
		var material: ShaderMaterial
		if first["way"] == LANE:
			material = Mat.shader("mover", {"step_rate": spec.get("step_rate", 9.0), "self_glow": night})
		else:
			material = Mat.shader("circler", {
				"flap": spec.get("flap", 0.0), "flap_rate": spec.get("flap_rate", 9.0),
				"body": spec.get("body", 0.0), "bank": spec.get("bank", 0.35), "self_glow": night,
			})
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh(kind)
		mm.instance_count = list.size()
		var box := AABB()
		for n in list.size():
			var t: Dictionary = things[list[n]]
			var size: float = t["size"]
			var tint: Color = t["tint"]
			if t["way"] == LANE:
				var from: Vector3 = t["from"]
				var to: Vector3 = t["to"]
				var dir := (to - from).normalized()
				var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.BACK
				var basis := Basis.looking_at(dir, up).scaled(Vector3.ONE * size)
				mm.set_instance_transform(n, Transform3D(basis, (from + to) * 0.5))
				mm.set_instance_custom_data(n, data_of(list[n]))
				box = _grow(box, from, n == 0)
				box = _grow(box, to, false)
			else:
				var centre: Vector3 = t["centre"]
				var radius: float = t["radius"]
				mm.set_instance_transform(n, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), centre))
				mm.set_instance_custom_data(n, data_of(list[n]))
				box = _grow(box, centre - Vector3(radius, radius * 0.2, radius), n == 0)
				box = _grow(box, centre + Vector3(radius, radius * 0.2, radius), false)
			mm.set_instance_color(n, tint)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = key.replace("/", "_")
		mmi.multimesh = mm
		mmi.material_override = material
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = box.grow(30.0)
		add_child(mmi)


## What the shader gets for a thing (INSTANCE_CUSTOM, see the shaders): lengths are in units of
## the model, so they are divided by the size of the copy.
func data_of(index: int) -> Color:
	var t: Dictionary = things[index]
	var size: float = t["size"]
	if t["way"] == LANE:
		var from: Vector3 = t["from"]
		return Color(from.distance_to(t["to"]) / size, t["speed"], t["start"], float(KINDS.get(t["kind"], {}).get("step", 0.0)))
	return Color(float(t["radius"]) / size, t["speed"], t["start"], t["rise"])


static func _grow(box: AABB, p: Vector3, first: bool) -> AABB:
	return AABB(p, Vector3.ZERO) if first else box.expand(p)


# ---------------------------------------------------------------- Shapes
# All shapes face -z and stand on y = 0 (walkers, vehicles) or are centred (flyers).
# White parts take the color of the copy; an alpha below 1 marks a lamp.

static func mesh(kind: StringName) -> ArrayMesh:
	if not _meshes.has(kind):
		var k := MeshKit.new()
		k.color = Color.WHITE
		match kind:
			&"person": _person(k)
			&"lantern": _lantern(k)
			&"guard": _guard(k)
			&"sheep": _sheep(k)
			&"polar_bear": _polar_bear(k)
			&"penguin": _penguin(k)
			&"cart": _cart(k)
			&"rider": _rider(k)
			&"sleigh": _sleigh(k)
			&"droid": _droid(k)
			&"rock": _rock(k)
			&"car": _car(k)
			&"bus": _bus(k)
			&"boat": _boat(k)
			&"sailboat": _sailboat(k)
			&"hovercar": _hovercar(k)
			&"transport": _transport(k)
			&"shuttle": _shuttle(k)
			&"fighter": _fighter(k)
			&"airship": _airship(k)
			&"drone": _drone(k)
			&"bat": _bat(k)
			&"phoenix": _phoenix(k)
			&"pterosaur": _pterosaur(k)
			&"unicorn": _unicorn(k)
			_: _bird(k)
		_meshes[kind] = k.commit()
	return _meshes[kind]


const SKIN := Color(1.0, 0.82, 0.7)
const DARK := Color(0.16, 0.15, 0.16)
const GLASS := Color(0.12, 0.15, 0.2)
const WOOD := Color(0.48, 0.34, 0.2)
const HORSE := Color(0.42, 0.28, 0.17)
const LAMP := Color(1.0, 0.92, 0.7, 0.0)
const RED_LAMP := Color(1.0, 0.12, 0.08, 0.0)


static func _person(k: MeshKit, at: Vector3 = Vector3.ZERO) -> void:
	k.color = Color(0.3, 0.3, 0.36)
	for s: float in [-1.0, 1.0]:
		k.box(at + Vector3(s * 0.12, 0.45, 0), Vector3(0.19, 0.9, 0.22))
	k.color = Color.WHITE
	k.box(at + Vector3(0, 1.2, 0), Vector3(0.52, 0.66, 0.3))
	k.color = SKIN
	k.sphere(at + Vector3(0, 1.7, 0), Vector3.ONE * 0.15, 4, 6)


static func _lantern(k: MeshKit) -> void:
	_person(k)
	k.color = DARK
	k.box(Vector3(0.36, 1.25, -0.25), Vector3(0.04, 0.04, 0.5))
	k.color = Color(1.0, 0.75, 0.35, 0.0)
	k.sphere(Vector3(0.36, 1.05, -0.5), Vector3.ONE * 0.17, 4, 6)


static func _guard(k: MeshKit) -> void:
	_person(k)
	k.color = Color(0.62, 0.64, 0.68)
	k.sphere(Vector3(0, 1.78, 0), Vector3(0.18, 0.14, 0.18), 3, 6)
	k.color = WOOD
	k.box(Vector3(0.34, 1.4, 0), Vector3(0.05, 2.8, 0.05))
	k.color = Color(0.75, 0.77, 0.8)
	k.cylinder(Vector3(0.34, 2.8, 0), Vector3(0.34, 3.2, 0), 0.09, 0.0, 4)


static func _sheep(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3(0, 0.62, 0), Vector3(0.34, 0.32, 0.56), 5, 8)
	k.color = DARK
	k.sphere(Vector3(0, 0.74, -0.62), Vector3(0.13, 0.14, 0.2), 4, 6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(sx * 0.18, 0.18, sz * 0.32), Vector3(0.08, 0.36, 0.08))


## A lump of rock (a small moon of an asteroid). It takes the color of the copy.
static func _rock(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3.ZERO, Vector3(0.5, 0.38, 0.44), 4, 7)
	k.sphere(Vector3(0.28, 0.12, -0.1), Vector3(0.3, 0.26, 0.3), 3, 6)
	k.color = Color(0.7, 0.7, 0.7)
	k.sphere(Vector3(-0.25, -0.1, 0.18), Vector3(0.32, 0.24, 0.28), 3, 6)


## A polar bear on all fours: heavy body, long neck, small head. The fur takes the color of the copy.
static func _polar_bear(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3(0, 0.78, 0.1), Vector3(0.44, 0.42, 0.85), 5, 8)
	k.sphere(Vector3(0, 0.86, 0.62), Vector3(0.4, 0.4, 0.42), 4, 8)
	k.cylinder(Vector3(0, 0.82, -0.55), Vector3(0, 0.74, -1.05), 0.3, 0.2, 7)
	k.sphere(Vector3(0, 0.72, -1.2), Vector3(0.19, 0.17, 0.26), 4, 6)
	for sx: float in [-1.0, 1.0]:
		k.sphere(Vector3(sx * 0.13, 0.9, -1.12), Vector3.ONE * 0.06, 3, 5)
		for sz: float in [-1.0, 1.0]:
			k.cylinder(Vector3(sx * 0.27, 0.6, 0.05 + sz * 0.55), Vector3(sx * 0.27, 0.0, 0.05 + sz * 0.55), 0.17, 0.15, 6)
	k.color = DARK
	k.sphere(Vector3(0, 0.7, -1.44), Vector3(0.06, 0.05, 0.05), 3, 5)


## A penguin: black back, white belly (takes the color of the copy), orange beak and feet.
static func _penguin(k: MeshKit) -> void:
	k.color = DARK
	k.sphere(Vector3(0, 0.42, 0.02), Vector3(0.2, 0.42, 0.2), 5, 8)
	k.sphere(Vector3(0, 0.84, 0.0), Vector3(0.13, 0.14, 0.14), 4, 6)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(sx * 0.22, 0.45, 0.02), Vector3(0.05, 0.4, 0.16), Basis(Vector3.BACK, sx * 0.2))
	k.color = Color.WHITE
	k.sphere(Vector3(0, 0.4, -0.06), Vector3(0.16, 0.34, 0.17), 5, 8)
	k.color = Color(1.0, 0.6, 0.15)
	k.cylinder(Vector3(0, 0.83, -0.12), Vector3(0, 0.8, -0.27), 0.04, 0.01, 4)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(sx * 0.09, 0.02, -0.08), Vector3(0.1, 0.04, 0.2))


static func _horse(k: MeshKit, z: float, coat: Color) -> void:
	k.color = coat
	k.sphere(Vector3(0, 1.25, z), Vector3(0.34, 0.4, 0.95), 5, 8)
	k.cylinder(Vector3(0, 1.4, z - 0.75), Vector3(0, 2.0, z - 1.25), 0.24, 0.16, 6)
	k.sphere(Vector3(0, 2.05, z - 1.45), Vector3(0.15, 0.17, 0.34), 4, 6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(sx * 0.2, 0.45, z + sz * 0.65), Vector3(0.12, 0.9, 0.12))
	k.color = coat.darkened(0.5)
	k.cylinder(Vector3(0, 1.45, z + 0.9), Vector3(0, 0.7, z + 1.15), 0.09, 0.03, 4)
	k.box(Vector3(0, 1.85, z - 0.95), Vector3(0.06, 0.5, 0.5))


static func _cart(k: MeshKit) -> void:
	_horse(k, -2.4, HORSE)
	k.color = WOOD
	k.box(Vector3(0, 0.95, 0.9), Vector3(1.5, 0.5, 2.6))
	k.box(Vector3(0, 0.95, -0.9), Vector3(0.08, 0.08, 1.4))
	for s: float in [-1.0, 1.0]:
		k.cylinder(Vector3(s * 0.8, 0.6, 0.9), Vector3(s * 0.92, 0.6, 0.9), 0.6, 0.6, 10)
	# The load takes the color of the copy: hay, sacks, barrels
	k.color = Color.WHITE
	k.sphere(Vector3(0, 1.55, 0.9), Vector3(0.7, 0.55, 1.2), 4, 8)
	_person(k, Vector3(0, 0.75, -0.35))


static func _rider(k: MeshKit) -> void:
	_horse(k, 0.0, Color(0.3, 0.22, 0.16))
	_person(k, Vector3(0, 0.95, 0.05))


static func _sleigh(k: MeshKit) -> void:
	_horse(k, -2.6, Color(0.5, 0.36, 0.24))
	k.color = Color.WHITE
	k.box(Vector3(0, 0.75, 0.8), Vector3(1.4, 0.7, 2.6))
	k.box(Vector3(0, 1.3, 1.9), Vector3(1.4, 0.9, 0.3))
	k.color = WOOD
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.65, 0.12, 0.6), Vector3(0.1, 0.12, 3.6))
	k.color = Color(1.0, 0.75, 0.35, 0.0)
	k.sphere(Vector3(0.7, 1.5, -0.4), Vector3.ONE * 0.2, 4, 6)
	_person(k, Vector3(0, 0.6, 0.6))


static func _droid(k: MeshKit) -> void:
	# A service droid: a box on a low base with a dome and a lamp
	k.color = DARK
	k.box(Vector3(0, 0.2, 0), Vector3(1.3, 0.4, 1.8))
	k.color = Color.WHITE
	k.box(Vector3(0, 0.95, 0.1), Vector3(1.1, 1.1, 1.4))
	k.sphere(Vector3(0, 1.5, -0.1), Vector3(0.5, 0.4, 0.5), 4, 8)
	k.color = Color(1, 1, 1, 0.0)
	k.box(Vector3(0, 1.5, -0.56), Vector3(0.5, 0.14, 0.08))
	k.sphere(Vector3(0, 2.0, 0.3), Vector3.ONE * 0.13, 3, 6)


static func _wheels(k: MeshKit, half_width: float, radius: float, zs: Array) -> void:
	k.color = DARK
	for z: float in zs:
		for s: float in [-1.0, 1.0]:
			k.cylinder(Vector3(s * (half_width - 0.25), radius, z), Vector3(s * (half_width + 0.02), radius, z), radius, radius, 8)


static func _lights(k: MeshKit, half_width: float, y: float, front: float, back: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.color = LAMP
		k.box(Vector3(s * half_width * 0.7, y, front), Vector3(0.35, 0.22, 0.08))
		k.color = RED_LAMP
		k.box(Vector3(s * half_width * 0.7, y, back), Vector3(0.35, 0.2, 0.08))


static func _car(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.box(Vector3(0, 0.7, 0), Vector3(1.8, 0.7, 4.4))
	k.box(Vector3(0, 1.3, 0.25), Vector3(1.66, 0.12, 2.3))
	k.color = GLASS
	k.box(Vector3(0, 1.1, 0.25), Vector3(1.6, 0.5, 2.5))
	_wheels(k, 0.9, 0.36, [-1.35, 1.35])
	_lights(k, 0.9, 0.75, -2.22, 2.22)


static func _bus(k: MeshKit) -> void:
	# A double-decker
	k.color = Color.WHITE
	k.box(Vector3(0, 2.4, 0), Vector3(2.6, 4.0, 11.0))
	k.color = GLASS
	k.box(Vector3(0, 1.75, -0.1), Vector3(2.66, 0.95, 10.4))
	k.box(Vector3(0, 3.5, -0.1), Vector3(2.66, 0.85, 10.6))
	_wheels(k, 1.3, 0.5, [-3.6, 3.4])
	_lights(k, 1.3, 0.8, -5.52, 5.52)


static func _boat(k: MeshKit) -> void:
	# An excursion boat: long white hull, a glazed deck, a flat roof in the color of the copy
	k.color = Color(0.92, 0.92, 0.9)
	k.loft(PackedVector3Array([Vector3(0, 0.4, -11), Vector3(0, 0.5, -7), Vector3(0, 0.5, 8), Vector3(0, 0.5, 10.5)]),
			PackedVector2Array([Vector2(0.3, 0.7), Vector2(2.6, 0.9), Vector2(2.6, 0.9), Vector2(2.0, 0.8)]), 8, Vector3.UP, true)
	k.color = GLASS
	k.box(Vector3(0, 1.9, 0.5), Vector3(4.2, 1.5, 13.0))
	k.color = Color.WHITE
	k.box(Vector3(0, 2.75, 0.5), Vector3(4.6, 0.25, 13.6))


static func _sailboat(k: MeshKit) -> void:
	k.color = WOOD
	k.loft(PackedVector3Array([Vector3(0, 0.5, -5), Vector3(0, 0.5, -2.5), Vector3(0, 0.5, 3), Vector3(0, 0.6, 4.2)]),
			PackedVector2Array([Vector2(0.2, 0.6), Vector2(1.5, 0.9), Vector2(1.5, 0.9), Vector2(1.0, 0.7)]), 8, Vector3.UP, true)
	k.box(Vector3(0, 5.0, -0.5), Vector3(0.16, 9.0, 0.16))
	k.color = Color.WHITE
	k.tri(Vector3(0.1, 1.6, -0.3), Vector3(0.1, 9.2, -0.4), Vector3(0.5, 1.6, 4.0))
	k.tri(Vector3(0.1, 1.8, -0.7), Vector3(0.1, 8.0, -0.6), Vector3(-0.3, 1.5, -4.6))


static func _hovercar(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3.ZERO, Vector3(1.15, 0.5, 2.7), 5, 10)
	k.box(Vector3(0, -0.05, 0.9), Vector3(3.0, 0.14, 1.2))
	k.color = GLASS
	k.sphere(Vector3(0, 0.34, -0.45), Vector3(0.75, 0.42, 1.2), 4, 8)
	# Light band below, lights at the front and back
	k.color = Color(1, 1, 1, 0.0)
	k.box(Vector3(0, -0.45, 0), Vector3(1.2, 0.1, 3.6))
	_lights(k, 1.0, 0.0, -2.6, 2.62)


static func _transport(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.box(Vector3(0, 0, 0), Vector3(3.6, 3.0, 13.0))
	k.sphere(Vector3(0, 0, -6.5), Vector3(1.8, 1.5, 2.2), 5, 8)
	k.color = GLASS
	k.box(Vector3(0, 0.5, -0.4), Vector3(3.68, 0.9, 10.5))
	k.sphere(Vector3(0, 0.45, -7.4), Vector3(1.3, 0.75, 1.3), 4, 8)
	k.color = Color(1, 1, 1, 0.0)
	k.box(Vector3(0, -1.55, 0), Vector3(2.6, 0.12, 11.0))
	for s: float in [-1.0, 1.0]:
		k.color = DARK
		k.cylinder(Vector3(s * 2.3, -0.6, 3.0), Vector3(s * 2.3, -0.6, 6.4), 0.7, 0.8, 8)
		k.color = Color(0.4, 0.8, 1.0, 0.0)
		k.sphere(Vector3(s * 2.3, -0.6, 6.5), Vector3.ONE * 0.6, 3, 6)


static func _shuttle(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.box(Vector3(0, 0, 0.5), Vector3(3.0, 2.4, 7.0))
	k.loft(PackedVector3Array([Vector3(0, 0, -3), Vector3(0, -0.2, -5.5)]),
			PackedVector2Array([Vector2(1.5, 1.2), Vector2(0.5, 0.4)]), 6, Vector3.UP, true)
	k.color = GLASS
	k.box(Vector3(0, 0.6, -3.4), Vector3(1.8, 0.6, 1.4))
	k.color = Color(0.7, 0.7, 0.72)
	for s: float in [-1.0, 1.0]:
		k.tri(Vector3(s * 1.5, -0.6, -1.0), Vector3(s * 5.5, -1.4, 3.2), Vector3(s * 1.5, -0.6, 3.6))
	k.tri(Vector3(0, 1.2, 0.5), Vector3(0, 4.6, 4.0), Vector3(0, 1.2, 4.0))
	k.color = Color(0.5, 0.75, 1.0, 0.0)
	for s: float in [-1.0, 1.0]:
		k.sphere(Vector3(s * 0.8, 0, 4.1), Vector3(0.5, 0.5, 0.3), 3, 6)


static func _fighter(k: MeshKit) -> void:
	# A dart: slim wedge of a body, two swept wings bent down, two fins, one engine
	k.color = Color.WHITE
	k.loft(PackedVector3Array([Vector3(0, 0, -5.0), Vector3(0, 0.1, -1.5), Vector3(0, 0.1, 2.6), Vector3(0, 0, 3.4)]),
			PackedVector2Array([Vector2(0.1, 0.1), Vector2(0.9, 0.6), Vector2(1.0, 0.7), Vector2(0.6, 0.5)]), 6, Vector3.UP, true)
	k.color = GLASS
	k.sphere(Vector3(0, 0.55, -1.6), Vector3(0.45, 0.35, 1.1), 4, 6)
	k.color = Color(0.55, 0.56, 0.6)
	for s: float in [-1.0, 1.0]:
		k.tri(Vector3(s * 0.8, 0, -1.6), Vector3(s * 4.4, -0.9, 3.2), Vector3(s * 0.9, 0, 3.0))
		k.tri(Vector3(s * 0.7, 0.4, 1.2), Vector3(s * 1.5, 2.0, 3.4), Vector3(s * 0.8, 0.4, 3.2))
	k.color = Color(1.0, 0.25, 0.15, 0.0)
	k.sphere(Vector3(0, 0.05, 3.5), Vector3(0.5, 0.42, 0.3), 3, 6)


static func _airship(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3(0, 0, 0), Vector3(3.6, 3.6, 11.0), 7, 12)
	k.color = Color(0.75, 0.75, 0.78)
	for a in 4:
		var b := Basis(Vector3.BACK, a * PI * 0.5)
		k.tri(b * Vector3(0, 2.0, 6.5), b * Vector3(0, 5.2, 11.0), b * Vector3(0, 1.0, 10.5))
	k.color = WOOD
	k.box(Vector3(0, -4.1, -1.0), Vector3(1.6, 1.3, 5.0))
	k.color = LAMP
	k.box(Vector3(0, -4.0, -1.0), Vector3(1.66, 0.4, 3.6))


static func _drone(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3.ZERO, Vector3(0.55, 0.32, 0.7), 4, 8)
	k.color = DARK
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(sx * 0.55, 0.05, sz * 0.55), Vector3(0.9, 0.06, 0.1), Basis(Vector3.UP, sx * sz * PI * 0.25))
			k.cylinder(Vector3(sx * 0.9, 0.12, sz * 0.9), Vector3(sx * 0.9, 0.16, sz * 0.9), 0.5, 0.5, 8)
	k.color = Color(1, 1, 1, 0.0)
	k.sphere(Vector3(0, -0.3, -0.3), Vector3.ONE * 0.16, 3, 6)


static func _bird(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3.ZERO, Vector3(0.17, 0.15, 0.42), 5, 8)
	k.color = Color(0.75, 0.75, 0.75)
	k.sphere(Vector3(0, 0.07, -0.45), Vector3(0.1, 0.1, 0.13), 4, 6)
	k.color = Color(0.6, 0.6, 0.6)
	k.tri(Vector3(-0.14, 0, 0.36), Vector3(0.14, 0, 0.36), Vector3(0, 0, 0.75))
	for s: float in [-1.0, 1.0]:
		var light := Color(0.95, 0.95, 0.95)
		var band := Color(0.7, 0.7, 0.7)
		var tip := Color(0.4, 0.4, 0.4)
		k.ctri(Vector3(0, 0, -0.22), Vector3(s * 0.7, 0, -0.12), Vector3(0, 0, 0.26), light, light, light)
		k.ctri(Vector3(s * 0.7, 0, -0.12), Vector3(s * 0.75, 0, 0.2), Vector3(0, 0, 0.26), light, band, light)
		k.ctri(Vector3(s * 0.7, 0, -0.12), Vector3(s * 1.3, 0, 0.12), Vector3(s * 0.75, 0, 0.2), band, tip, band)


static func _bat(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3.ZERO, Vector3(0.12, 0.12, 0.26), 4, 6)
	for s: float in [-1.0, 1.0]:
		k.tri(Vector3(s * 0.05, 0.1, -0.24), Vector3(s * 0.12, 0.28, -0.2), Vector3(s * 0.12, 0.08, -0.14))
		k.color = Color(0.8, 0.8, 0.8)
		k.tri(Vector3(0, 0, -0.16), Vector3(s * 0.6, 0, -0.2), Vector3(s * 0.45, 0, 0.16))
		k.tri(Vector3(0, 0, -0.16), Vector3(s * 0.45, 0, 0.16), Vector3(0, 0, 0.22))
		k.tri(Vector3(s * 0.6, 0, -0.2), Vector3(s * 1.05, 0, 0.0), Vector3(s * 0.78, 0, 0.3))
		k.tri(Vector3(s * 0.6, 0, -0.2), Vector3(s * 0.78, 0, 0.3), Vector3(s * 0.45, 0, 0.16))
		k.color = Color.WHITE


static func _phoenix(k: MeshKit) -> void:
	_bird(k)
	# Long tail feathers and a crest
	var feather := Color(1.0, 0.8, 0.5)
	var tip := Color(1.0, 0.45, 0.2)
	for f: float in [-1.0, 0.0, 1.0]:
		k.ctri(Vector3(-0.08 + f * 0.1, 0, 0.5), Vector3(0.08 + f * 0.1, 0, 0.5), Vector3(f * 0.45, 0.05, 2.0), feather, feather, tip)
	k.ctri(Vector3(0, 0.12, -0.5), Vector3(0, 0.4, -0.3), Vector3(0, 0.12, -0.3), feather, tip, feather)


static func _pterosaur(k: MeshKit) -> void:
	k.color = Color.WHITE
	k.sphere(Vector3.ZERO, Vector3(0.42, 0.4, 1.1), 5, 8)
	k.cylinder(Vector3(0, 0.1, -0.9), Vector3(0, 0.45, -1.7), 0.2, 0.14, 6)
	# Long beak and a crest at the back of the head
	k.loft(PackedVector3Array([Vector3(0, 0.5, -1.6), Vector3(0, 0.42, -3.2)]),
			PackedVector2Array([Vector2(0.2, 0.2), Vector2(0.02, 0.03)]), 5, Vector3.UP, true)
	k.color = Color(1.0, 0.6, 0.4)
	k.tri(Vector3(0, 0.6, -1.7), Vector3(0, 1.0, -0.6), Vector3(0, 0.45, -1.2))
	for s: float in [-1.0, 1.0]:
		var skin := Color(0.85, 0.8, 0.75)
		var edge := Color(0.6, 0.5, 0.45)
		k.ctri(Vector3(s * 0.3, 0.1, -0.7), Vector3(s * 2.6, 0.1, -1.1), Vector3(s * 0.3, 0, 0.9), skin, skin, skin)
		k.ctri(Vector3(s * 2.6, 0.1, -1.1), Vector3(s * 5.2, 0.1, 0.3), Vector3(s * 0.3, 0, 0.9), skin, edge, skin)
		k.ctri(Vector3(s * 2.6, 0.1, -1.1), Vector3(s * 4.4, 0.1, -1.0), Vector3(s * 5.2, 0.1, 0.3), skin, edge, edge)
	k.color = Color(0.8, 0.75, 0.7)
	k.tri(Vector3(-0.12, 0, 1.0), Vector3(0.12, 0, 1.0), Vector3(0, 0, 2.2))


static func _unicorn(k: MeshKit) -> void:
	# A winged unicorn in gallop: white coat (takes the color of the copy), colorful mane and tail
	k.color = Color.WHITE
	k.sphere(Vector3.ZERO, Vector3(0.36, 0.42, 1.0), 5, 8)
	k.cylinder(Vector3(0, 0.15, -0.75), Vector3(0, 0.85, -1.3), 0.26, 0.17, 6)
	k.sphere(Vector3(0, 0.92, -1.52), Vector3(0.16, 0.18, 0.36), 4, 6)
	for s: float in [-1.0, 1.0]:
		k.cylinder(Vector3(s * 0.2, -0.2, -0.7), Vector3(s * 0.2, -0.75, -1.25), 0.1, 0.07, 5)
		k.cylinder(Vector3(s * 0.2, -0.75, -1.25), Vector3(s * 0.2, -1.1, -0.95), 0.07, 0.06, 5)
		k.cylinder(Vector3(s * 0.2, -0.2, 0.7), Vector3(s * 0.2, -0.7, 1.3), 0.11, 0.07, 5)
		k.cylinder(Vector3(s * 0.2, -0.7, 1.3), Vector3(s * 0.2, -1.2, 1.5), 0.07, 0.06, 5)
		# Wings: white feathers with pale blue tips
		var white := Color(1, 1, 1)
		var pale := Color(0.75, 0.88, 1.0)
		k.ctri(Vector3(s * 0.3, 0.3, -0.6), Vector3(s * 1.7, 0.4, -0.9), Vector3(s * 0.3, 0.3, 0.5), white, white, white)
		k.ctri(Vector3(s * 1.7, 0.4, -0.9), Vector3(s * 3.3, 0.4, 0.1), Vector3(s * 0.3, 0.3, 0.5), white, pale, white)
		k.ctri(Vector3(s * 1.7, 0.4, -0.9), Vector3(s * 3.0, 0.4, -0.8), Vector3(s * 3.3, 0.4, 0.1), white, pale, pale)
		k.ctri(Vector3(s * 3.3, 0.4, 0.1), Vector3(s * 2.2, 0.35, 0.9), Vector3(s * 0.3, 0.3, 0.5), pale, pale, white)
	# Golden horn (glows a little), mane and tail
	k.color = Color(1.0, 0.85, 0.35, 0.5)
	k.cylinder(Vector3(0, 1.05, -1.6), Vector3(0, 1.75, -2.0), 0.07, 0.0, 5)
	k.color = Color(1.0, 0.5, 0.8)
	k.box(Vector3(0, 0.75, -0.95), Vector3(0.08, 0.6, 0.6), Basis(Vector3.RIGHT, -0.7))
	k.color = Color(0.6, 0.55, 1.0)
	k.loft(PackedVector3Array([Vector3(0, 0.25, 0.95), Vector3(0, 0.3, 1.6), Vector3(0, -0.2, 2.2)]),
			PackedVector2Array([Vector2(0.1, 0.1), Vector2(0.16, 0.2), Vector2(0.03, 0.05)]), 5, Vector3.UP, true)
