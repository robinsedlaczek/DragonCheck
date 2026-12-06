class_name IceWorld
extends WorldBase
## World 9 - Gletscherland: a barren land of ice at sunset. Glaciers and large snowdrifts, no
## trees; edges of rock stick out of the snow. The track runs low through the land: it cuts
## through glaciers and drifts as a narrow gorge and leads through a hole in a snowdrift.
## Polar bears and penguins walk around and can be heard, the wind howls, a little snow falls.

## The gorge of the track: this far below the track lies its floor, and up to this distance
## from the track the floor is flat; further out the walls rise by WALL_RISE metres per metre.
const FLOOR_BELOW := 24.0
const GORGE_HALF := 27.0
const WALL_RISE := 3.0
## The grid that stores how high the land may be near the track.
const FIELD_CELL := 6.0
const FIELD_HALF := 720.0
const FIELD_REACH := 110.0
## Glaciers: [x, z, radius, height]. Table mountains of ice with steep sides.
const GLACIERS := [
	[0.0, 0.0, 185.0, 150.0], [392.0, -20.0, 130.0, 135.0], [70.0, -300.0, 120.0, 120.0],
	[-420.0, -240.0, 170.0, 170.0], [520.0, 330.0, 190.0, 140.0], [-80.0, -640.0, 260.0, 210.0],
	[640.0, -420.0, 240.0, 190.0], [-700.0, 120.0, 220.0, 180.0],
]
## Snowdrifts: [x, z, radius along, radius across, height, direction in degrees].
const DRIFTS := [
	[-300.0, 40.0, 95.0, 70.0, 96.0, 0.0], [-195.0, -205.0, 110.0, 55.0, 58.0, 40.0],
	[295.0, 250.0, 120.0, 60.0, 64.0, -35.0], [150.0, 318.0, 90.0, 50.0, 50.0, 10.0],
	[-170.0, 258.0, 100.0, 55.0, 60.0, 25.0], [250.0, -230.0, 90.0, 50.0, 70.0, -50.0],
	[-520.0, 380.0, 150.0, 80.0, 60.0, 15.0], [40.0, 560.0, 160.0, 70.0, 45.0, -10.0],
]
## The hole in the snowdrift: the track leads through it along the z axis.
const ARCH := Vector3(-300.0, 42.0, 40.0)
const ARCH_HALF_LENGTH := 22.0
const ARCH_RADIUS := 25.0
## How near a dragon must be to hear an animal, and the hints of the world.
const HEAR := 190.0

var glacier_count := 0
var rock_count := 0
var flakes := 0
## Where polar bears and penguins live (for the sounds): the middle of each group.
var bear_spots: Array[Vector3] = []
var penguin_spots: Array[Vector3] = []
## How often an animal was heard (for tests).
var growls := 0
var calls := 0

var _noise := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _field := PackedFloat32Array()
var _field_n := 0
var _wait: Dictionary = {}
var _drift_cos := PackedFloat32Array()
var _drift_sin := PackedFloat32Array()
var _drift_reach := PackedFloat32Array()


func build() -> void:
	rng.seed = 909
	wind_color = Color(0.9, 0.96, 1.0)
	# Next ring: cold sparkle
	highlight_a = Color(0.7, 0.95, 1.0)
	highlight_b = Color(1.0, 0.75, 0.9)
	highlight_style = 3
	floor_margin = 7.0
	ceiling = 330.0
	_noise.seed = 31
	_noise.frequency = 0.004
	_noise.fractal_octaves = 4
	_fine.seed = 77
	_fine.frequency = 0.02
	_fine.fractal_octaves = 3
	_prepare_drifts()
	_stamp_gorge()

	# Sunset: the sun stands low in the south-west. Behind the sky is still blue; towards the
	# sun it turns lilac, pink and yellow.
	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.13, 0.3, 0.66), "horizon_color": Color(0.5, 0.68, 0.92),
			"ground_color": Color(0.55, 0.6, 0.7), "sun_color": Color(1.0, 0.78, 0.45),
			"sun_size": 0.045, "sun_glow": 1.6, "cloud_cover": 0.34,
			"cloud_color": Color(1.0, 0.85, 0.88), "cloud_shade": Color(0.5, 0.45, 0.66),
			"dusk": 1.0, "dusk_near": Color(1.0, 0.82, 0.4), "dusk_mid": Color(1.0, 0.52, 0.6),
			"dusk_far": Color(0.62, 0.48, 0.86),
		},
		"sun_dir": Vector3(-0.72, 0.2, 0.66), "sun_color": Color(1.0, 0.8, 0.62), "sun_energy": 1.7,
		"ambient": 1.25, "fog_color": Color(0.74, 0.76, 0.9), "fog_density": 0.00035, "aerial": 0.5,
		"volumetric": 0.0, "glow": 0.7, "shadow_distance": 700.0,
	})

	build_terrain(3000.0, 330, Mat.terrain({
		"grass_a": Color(0.86, 0.9, 0.96), "grass_b": Color(0.94, 0.95, 0.98),
		"rock_a": Color(0.5, 0.74, 0.9), "rock_b": Color(0.3, 0.56, 0.8),
		"sand": Color(0.8, 0.88, 0.96), "snow": Color(0.97, 0.98, 1.0),
		"snow_height": 60.0, "rock_bias": -0.08, "water_level": -30.0,
	}))
	# The frozen sea around the land
	flat_ground(5200.0, Mat.std(Color(0.72, 0.84, 0.94), 0.25, 0.0), 0.4)
	glacier_count = GLACIERS.size()
	_snow_bridge()
	_ice_blocks()
	_rocks()
	_icebergs()
	_snowfall()
	_life()


# ---------------------------------------------------------------- Terrain

## The land without the gorge of the track: rolling snow, drifts, glaciers, far mountains.
func raw_height(x: float, z: float) -> float:
	if _drift_reach.is_empty():
		_prepare_drifts()
	var r := sqrt(x * x + z * z)
	var h := 9.0 + _noise.get_noise_2d(x, z) * 13.0 + _fine.get_noise_2d(x, z) * 1.6
	for n in DRIFTS.size():
		var d: Array = DRIFTS[n]
		var dx: float = x - d[0]
		var dz: float = z - d[1]
		# Far from the drift nothing of it is left (it ends at twice its radii).
		if absf(dx) > _drift_reach[n] or absf(dz) > _drift_reach[n]:
			continue
		var along := dx * _drift_cos[n] + dz * _drift_sin[n]
		var across := -dx * _drift_sin[n] + dz * _drift_cos[n]
		# A drift: gentle on the side the wind comes from, steep behind its crest.
		var q := pow(along / d[2], 2.0) + pow(across / d[3], 2.0)
		if q < 4.0:
			h += d[4] * exp(-q * 1.6) * (1.0 + 0.12 * _fine.get_noise_2d(x * 0.5, z * 0.5))
	for g: Array in GLACIERS:
		var gx: float = x - g[0]
		var gz: float = z - g[1]
		var reach: float = g[2] * 1.45
		if absf(gx) > reach or absf(gz) > reach:
			continue
		var dist := sqrt(gx * gx + gz * gz)
		if dist > reach:
			continue
		var edge: float = g[2] * (1.0 + 0.16 * _noise.get_noise_2d(x * 1.7 + 90.0, z * 1.7))
		if dist < edge * 1.25:
			# Table of ice: steep sides, the top furrowed by crevasses
			var top: float = g[3] * (0.86 + 0.14 * _noise.get_noise_2d(x * 2.4, z * 2.4 + 40.0))
			top -= absf(_fine.get_noise_2d(x * 1.5, z * 0.4)) * 14.0
			h = maxf(h, lerpf(h, top, smoothstep(edge * 1.22, edge * 0.9, dist)))
	# Far away: mountains of ice in the north, the frozen sea in the south
	if r > 600.0:
		var north := smoothstep(200.0, -500.0, z)
		if r > 820.0 and north > 0.0:
			h += smoothstep(820.0, 1350.0, r) * north * (190.0 + 150.0 * _noise.get_noise_2d(x * 0.8, z * 0.8 + 500.0))
		h -= smoothstep(600.0, 900.0, r) * (1.0 - north) * 60.0
	return h


func height_at(x: float, z: float) -> float:
	return minf(raw_height(x, z), gorge_limit(x, z))


func _prepare_drifts() -> void:
	_drift_cos.clear()
	_drift_sin.clear()
	_drift_reach.clear()
	for d: Array in DRIFTS:
		_drift_cos.append(cos(deg_to_rad(d[5])))
		_drift_sin.append(sin(deg_to_rad(d[5])))
		_drift_reach.append(maxf(d[2], d[3]) * 2.0)


## How high the land may be at a place so that the track stays free: far above everything away
## from the track, FLOOR_BELOW under the track near it, steep walls in between.
func gorge_limit(x: float, z: float) -> float:
	var fx := (x + FIELD_HALF) / FIELD_CELL
	var fz := (z + FIELD_HALF) / FIELD_CELL
	if _field_n == 0 or fx < 0.0 or fz < 0.0 or fx >= _field_n - 1 or fz >= _field_n - 1:
		return 1e6
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var a := _field[j * _field_n + i]
	var b := _field[j * _field_n + i + 1]
	var c := _field[(j + 1) * _field_n + i]
	var d := _field[(j + 1) * _field_n + i + 1]
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)


func _stamp_gorge() -> void:
	_field_n = int(FIELD_HALF * 2.0 / FIELD_CELL) + 1
	_field.resize(_field_n * _field_n)
	_field.fill(1e6)
	if path == null:
		return
	var reach := int(FIELD_REACH / FIELD_CELL) + 1
	for k in range(0, path.pts.size(), 2):
		var p := path.pts[k]
		var ci := int((p.x + FIELD_HALF) / FIELD_CELL)
		var cj := int((p.z + FIELD_HALF) / FIELD_CELL)
		for j in range(maxi(cj - reach, 0), mini(cj + reach + 1, _field_n)):
			var z := j * FIELD_CELL - FIELD_HALF
			for i in range(maxi(ci - reach, 0), mini(ci + reach + 1, _field_n)):
				var x := i * FIELD_CELL - FIELD_HALF
				var dist := sqrt((x - p.x) * (x - p.x) + (z - p.z) * (z - p.z))
				var limit := p.y - FLOOR_BELOW + maxf(dist - GORGE_HALF, 0.0) * WALL_RISE
				var at := j * _field_n + i
				if limit < _field[at]:
					_field[at] = limit


## How far the walls of ice and snow are from a place on the track, to the left and right
## (metres from the middle of the track to where the land reaches the height of the track).
func wall_distance(s: float) -> Vector2:
	var p := path.pos_at(s)
	var right := path.frame_at(s).x
	var result := Vector2(1e6, 1e6)
	for side in 2:
		var dir := right * (1.0 if side == 1 else -1.0)
		var d := 10.0
		while d < 120.0:
			var q := p + dir * d
			if height_at(q.x, q.z) >= p.y:
				result[side] = d
				break
			d += 1.0
	return result


# ---------------------------------------------------------------- Scenery

## The hole in the snowdrift: the drift closes above the gorge of the track.
func _snow_bridge() -> void:
	var k := MeshKit.new()
	var steps := 18
	var inner: Array[Vector2] = []
	var outer: Array[Vector2] = []
	var floor_y := -FLOOR_BELOW - 2.0
	for i in steps + 1:
		var a := PI * float(i) / steps
		# Inside: a round vault on straight sides. Outside: the back of the drift.
		inner.append(Vector2(cos(a) * ARCH_RADIUS, sin(a) * ARCH_RADIUS))
		outer.append(Vector2(cos(a) * 78.0, sin(a) * (52.0 + 5.0 * sin(a * 5.0))))
	for end: float in [-1.0, 1.0]:
		var z0 := ARCH.z + end * ARCH_HALF_LENGTH
		for i in steps:
			# The faces of the drift around the hole
			var a := ARCH + Vector3(inner[i].x, inner[i].y, 0)
			var b := ARCH + Vector3(inner[i + 1].x, inner[i + 1].y, 0)
			var c := ARCH + Vector3(outer[i + 1].x, outer[i + 1].y, 0)
			var d := ARCH + Vector3(outer[i].x, outer[i].y, 0)
			a.z = z0
			b.z = z0
			c.z = z0 - end * 14.0
			d.z = z0 - end * 14.0
			k.quad_out(a, b, c, d, Vector3(0, 0.3, end))
		for side: float in [-1.0, 1.0]:
			# Straight sides below the vault, down into the floor of the gorge
			var top := Vector3(ARCH.x + side * ARCH_RADIUS, ARCH.y, z0)
			var foot := Vector3(ARCH.x + side * ARCH_RADIUS, ARCH.y + floor_y, z0)
			var top_out := Vector3(ARCH.x + side * 78.0, ARCH.y, z0 - end * 14.0)
			var foot_out := Vector3(ARCH.x + side * 78.0, ARCH.y + floor_y, z0 - end * 14.0)
			k.quad_out(top, foot, foot_out, top_out, Vector3(0, 0, end))
	for i in steps:
		# The vault inside and the back of the drift on top
		var z0 := ARCH.z - ARCH_HALF_LENGTH
		var z1 := ARCH.z + ARCH_HALF_LENGTH
		var a := ARCH + Vector3(inner[i].x, inner[i].y, 0)
		var b := ARCH + Vector3(inner[i + 1].x, inner[i + 1].y, 0)
		k.quad_out(Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1), Vector3(-inner[i].x, -inner[i].y, 0))
		var c := ARCH + Vector3(outer[i].x, outer[i].y, 0)
		var d := ARCH + Vector3(outer[i + 1].x, outer[i + 1].y, 0)
		k.quad_out(Vector3(c.x, c.y, z0 + 14.0), Vector3(d.x, d.y, z0 + 14.0), Vector3(d.x, d.y, z1 - 14.0), Vector3(c.x, c.y, z1 - 14.0), Vector3(outer[i].x, outer[i].y, 0))
	for side: float in [-1.0, 1.0]:
		var x := ARCH.x + side * ARCH_RADIUS
		k.quad_out(Vector3(x, ARCH.y, ARCH.z - ARCH_HALF_LENGTH), Vector3(x, ARCH.y + floor_y, ARCH.z - ARCH_HALF_LENGTH),
				Vector3(x, ARCH.y + floor_y, ARCH.z + ARCH_HALF_LENGTH), Vector3(x, ARCH.y, ARCH.z + ARCH_HALF_LENGTH), Vector3(-side, 0, 0))
	k.attach(self, Mat.surface(0, Color(0.93, 0.95, 0.99), Color(0.8, 0.86, 0.96), 0.4, 0.9))


## Is a place inside the hole of the snowdrift? (There the snow closes above the dragons.)
func under_arch(pos: Vector3) -> bool:
	return absf(pos.z - ARCH.z) < ARCH_HALF_LENGTH and absf(pos.x - ARCH.x) < ARCH_RADIUS + 4.0


## Height of the vault above a place inside the hole.
func arch_roof(pos: Vector3) -> float:
	var dx := clampf(absf(pos.x - ARCH.x), 0.0, ARCH_RADIUS)
	return ARCH.y + sqrt(ARCH_RADIUS * ARCH_RADIUS - dx * dx)


## Blocks of ice that have broken off the glaciers lie at their feet.
func _ice_blocks() -> void:
	var k := MeshKit.new()
	k.box(Vector3(0, 0.3, 0), Vector3(1.0, 1.0, 1.0), Basis.from_euler(Vector3(0.2, 0.4, 0.15)))
	k.box(Vector3(0.5, 0.0, 0.3), Vector3(0.7, 0.6, 0.8), Basis.from_euler(Vector3(-0.3, 1.1, 0.1)))
	var ice := Mat.std(Color(0.62, 0.84, 0.96), 0.12, 0.0)
	ice.emission_enabled = true
	ice.emission = Color(0.2, 0.42, 0.6)
	ice.emission_energy_multiplier = 0.25
	var mesh := k.commit(ice)
	var list: Array[Transform3D] = []
	for g: Array in GLACIERS:
		for i in 26:
			var a := rng.randf() * TAU
			var r: float = g[2] * rng.randf_range(1.05, 1.35)
			var x: float = g[0] + cos(a) * r
			var z: float = g[1] + sin(a) * r
			if path != null and path.clearance(x, z).x < GORGE_HALF + 16.0:
				continue
			var s := rng.randf_range(3.0, 11.0)
			list.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3(s, s * rng.randf_range(0.6, 1.4), s)), Vector3(x, height_at(x, z), z)))
	scatter(mesh, list)


## Edges and pieces of rock stick out of the snow: the rock lies buried under it.
func _rocks() -> void:
	var k := MeshKit.new()
	# A slanted slab with a broken edge and two splinters beside it
	k.box(Vector3(0, 0.25, 0), Vector3(1.6, 1.0, 0.7), Basis.from_euler(Vector3(0.0, 0.2, 0.5)))
	k.box(Vector3(0.7, 0.1, 0.4), Vector3(0.8, 0.7, 0.5), Basis.from_euler(Vector3(0.3, -0.5, 0.35)))
	k.box(Vector3(-0.8, 0.0, -0.3), Vector3(0.6, 0.5, 0.4), Basis.from_euler(Vector3(-0.2, 0.9, 0.6)))
	var mesh := k.commit(Mat.surface(4, Color(0.2, 0.2, 0.23), Color(0.1, 0.1, 0.12), 0.25, 0.9, &"rock", 3.0))
	var list: Array[Transform3D] = []
	for i in 900:
		var x := rng.randf_range(-900.0, 900.0)
		var z := rng.randf_range(-900.0, 900.0)
		var h := height_at(x, z)
		if h < 3.0 or h > 60.0:
			continue
		# Rock shows where the wind has blown the snow away: in patches
		if _noise.get_noise_2d(x * 3.0 + 700.0, z * 3.0) < 0.12:
			continue
		var near := path.clearance(x, z).x if path != null else 1e6
		var s := rng.randf_range(1.2, 4.0)
		if near > 70.0 and rng.randf() < 0.18:
			# A large edge of rock: an obstacle
			s = rng.randf_range(7.0, 12.0)
			add_obstacle(Vector2(x, z), Vector2(s * 0.7, s * 0.5), h - 2.0, h + s * 0.7)
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), Vector3(x, h - s * 0.2, z)))
	rock_count = list.size()
	scatter(mesh, list)


## Icebergs frozen into the sea in the south.
func _icebergs() -> void:
	var k := MeshKit.new()
	for i in 16:
		var a := rng.randf_range(0.15, PI - 0.15)
		var r := rng.randf_range(1000.0, 1900.0)
		var base := Vector3(cos(a) * r, -4.0, sin(a) * r)
		var h := rng.randf_range(30.0, 90.0)
		var w := rng.randf_range(40.0, 110.0)
		var sm := MeshKit.smooth_path(
				PackedVector3Array([base, base + Vector3(rng.randf_range(-12, 12), h * 0.6, rng.randf_range(-12, 12)), base + Vector3(0, h, 0)]),
				PackedVector2Array([Vector2(w, w * 0.7), Vector2(w * 0.75, w * 0.5), Vector2(w * 0.2, w * 0.25)]), 3)
		k.loft(sm[0], sm[1], 7, Vector3.BACK)
	k.attach(self, Mat.std(Color(0.8, 0.9, 0.97), 0.3, 0.0))


## A very little snow: a few flakes around every camera (the shader keeps them around it).
func _snowfall() -> void:
	flakes = 700
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var material := Mat.shader("snow", {"extent": 110.0})
	quad.material = material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = flakes
	for i in flakes:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf(), rng.randf(), rng.randf()) * 110.0))
	var node := MultiMeshInstance3D.new()
	node.name = "Snowfall"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	add_child(node)


# ---------------------------------------------------------------- Life

## Polar bears wander over the snow, penguins waddle in rows and stand together in colonies.
func _life() -> void:
	begin_life()
	var bear := {"size": Vector2(1.5, 2.1), "tints": [Color(0.98, 0.97, 0.92), Color(0.94, 0.92, 0.85)], "spread": 6.0}
	var bird := {"size": Vector2(1.3, 1.9), "tints": [Color(1.0, 1.0, 1.0)], "spread": 3.0}
	# Polar bears: ways beside the track, far enough from its gorge
	for way: Array in [[-80, 430, 120, 470], [470, 60, 500, -170], [-430, -40, -470, 190], [-250, -330, -60, -400], [200, 120, 260, 30], [-120, 170, 40, 210]]:
		var a := Vector2(way[0], way[1])
		var b := Vector2(way[2], way[3])
		ground_lane(&"polar_bear", a, b, 4, 1.3, bear, 0.0)
		var mid := (a + b) * 0.5
		bear_spots.append(Vector3(mid.x, height_at(mid.x, mid.y), mid.y))
	# Penguins: rows that waddle to the sea and back, and colonies that stand together
	var standing: Array[Transform3D] = []
	for colony: Array in [[60, 470], [-330, 330], [420, 200], [-140, -120], [330, -330], [-470, -110]]:
		var c := Vector2(colony[0], colony[1])
		penguin_spots.append(Vector3(c.x, height_at(c.x, c.y), c.y))
		for i in 34:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 26.0
			var x := c.x + cos(a) * r
			var z := c.y + sin(a) * r
			if path != null and path.clearance(x, z).x < GORGE_HALF + 4.0:
				continue
			var s := rng.randf_range(1.3, 1.9)
			standing.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, height_at(x, z), z)))
		# A row of penguins on a way that does not cross the gorge of the track
		var dir := Vector2.from_angle(rng.randf() * TAU) * 70.0
		for attempt in 12:
			var free := true
			for k in 9:
				var q := c - dir + dir * (k / 4.0)
				if path != null and path.clearance(q.x, q.y).x < GORGE_HALF + 8.0:
					free = false
			if free:
				break
			dir = dir.rotated(TAU / 12.0)
		ground_lane(&"penguin", c - dir, c + dir, 12, 0.7, bird, 0.0)
	# The shape carries its colors in its corners (black back, white belly, orange beak).
	var colored := StandardMaterial3D.new()
	colored.vertex_color_use_as_albedo = true
	colored.roughness = 0.7
	scatter(Life.mesh(&"penguin"), standing).material_override = colored
	# Skuas circle over the colonies
	var skua := {"size": Vector2(1.8, 2.6), "tints": [Color(0.5, 0.42, 0.36), Color(0.85, 0.85, 0.88)], "height": 20.0}
	for spot in penguin_spots:
		life.circle(&"bird", spot + Vector3(0, 60, 0), 50.0, 5, 9.0, skua)
	life.commit()


# ---------------------------------------------------------------- Race

func tick(racers: Array[Racer], delta: float) -> void:
	var heard := false
	for racer in racers:
		if not is_instance_valid(racer):
			continue
		# Inside the hole the snow closes above the dragons.
		if under_arch(racer.position):
			var roof := arch_roof(racer.position) - 3.0
			if racer.position.y > roof and racer.position.y < roof + 30.0:
				racer.position.y = roof
		if racer.player < 0 or not racer.active:
			continue
		heard = true
		_voices(racer, bear_spots, "bear", delta)
		_voices(racer, penguin_spots, "penguin", delta)
	if heard:
		Sfx.set_ambience("howl", -13.0)


## The animals nearest to a player's dragon call from time to time, louder the nearer they are.
func _voices(racer: Racer, spots: Array[Vector3], sound: String, delta: float) -> void:
	var nearest := 1e9
	for spot in spots:
		nearest = minf(nearest, spot.distance_to(racer.position))
	var key := "%s%d" % [sound, racer.get_instance_id()]
	if nearest > HEAR:
		_wait[key] = minf(float(_wait.get(key, 0.5)), 0.5)
		return
	_wait[key] = float(_wait.get(key, 0.5)) - delta
	if _wait[key] > 0.0:
		return
	_wait[key] = rng.randf_range(2.5, 5.0) if sound == "bear" else rng.randf_range(1.2, 2.8)
	if sound == "bear":
		growls += 1
	else:
		calls += 1
	Sfx.play(sound, lerpf(-4.0, -20.0, nearest / HEAR), rng.randf_range(0.92, 1.1))


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(0.7, 0.92, 1.0), 4.0, 27.0, 0.6, -3.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# A ring of clear blue ice with lights of frost
		var ice := Mat.std(Color(0.55, 0.8, 0.95), 0.08, 0.1)
		ice.emission_enabled = true
		ice.emission = Color(0.25, 0.5, 0.7)
		ice.emission_energy_multiplier = 0.5
		_gate_proto = ring_gate(radius, ice, Mat.glow(Color(0.85, 0.97, 1.0), 4.0, true), Vector2(1.5, 1.8), 14)
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(0.8, 0.95, 1.0))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# A fish frozen in a ball of ice
		_treat_proto = Node3D.new()
		var k := MeshKit.new()
		k.sphere(Vector3.ZERO, Vector3(2.0, 0.8, 0.5), 5, 10)
		k.spike(Vector3(1.6, 0, 0), Vector3(2.4, 0, 0), Vector3(3.2, 0.9, 0), Vector2(0.5, 0.12), 4, Vector3.BACK)
		k.spike(Vector3(1.6, 0, 0), Vector3(2.4, 0, 0), Vector3(3.2, -0.9, 0), Vector2(0.5, 0.12), 4, Vector3.BACK)
		k.attach(_treat_proto, Mat.glow(Color(1.0, 0.6, 0.3), 1.8), false)
		var ball := MeshKit.new()
		ball.sphere(Vector3(0.4, 0, 0), Vector3.ONE * 4.4, 8, 14)
		ball.attach(_treat_proto, Mat.halo(Color(0.6, 0.9, 1.0, 0.25), 1.0), false)
	return _treat_proto.duplicate()
