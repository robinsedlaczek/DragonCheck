class_name MeadowWorld
extends WorldBase
## Dragon meadow: where the dragons stay between races, and the backdrop of the main menu.
## Stable, feeding place, pond and resting place are set up as stations (see Station).

const POND := Vector3(-30.0, 0.0, 6.0)
## Radius of the lake's water surface and height of the water level.
const POND_RADIUS := 21.0
const WATER_Y := -0.55
## Swimming dragons sink at most this deep into the water (the lake is deeper in the middle).
const SWIM_FLOOR := -2.4
## The village around the meadow: church and village square.
const CHURCH := Vector3(-86.0, 0.0, -112.0)
const STABLE := Vector3(0.0, 0.0, -34.0)
const TROUGH := Vector3(15.0, 0.0, 1.0)
const NEST := Vector3(34.0, 0.0, -15.0)
const STABLE_SIZE := Vector3(34.0, 12.0, 24.0)
const TREE_SPOTS: Array[Vector3] = [
	Vector3(40, 0, -22), Vector3(-44, 0, -20), Vector3(-50, 0, 30), Vector3(52, 0, 26),
	Vector3(-12, 0, 52), Vector3(24, 0, -62), Vector3(-30, 0, -58),
]

## Height of the roof ridge above the ground.
const ROOF_Y := 23.0
## House of the riders: on the meadow, to the left of the dragon stable (seen from the menu camera).
## Size: depth, height of the walls, length. A little larger than the village houses.
const RIDERS_HOUSE := Vector3(-30.0, 0.0, -36.0)
const RIDERS_HOUSE_SIZE := Vector3(12.5, 5.6, 17.0)
## The door side faces the meadow (towards +z, where the menu camera stands).
const RIDERS_HOUSE_YAW := -PI * 0.5
const FENCE_RADIUS := 78.0

var stations: Array[Station] = []
var dragons: Array[MeadowDragon] = []
var ball: MeadowBall
var birds: MeadowBirds
var fish: Array[MeadowFish] = []
var monster: MeadowMonster
## Buildings of the village: x, z = centre, y = radius (no trees grow there).
var buildings: Array[Vector3] = []

var _noise := FastNoiseLite.new()
## The riders in front of their house (dragon id -> figure) and the king, if he is visiting.
var riders: Dictionary = {}
var king: RiderVisual
## What each rider is doing: talking at the door or visiting her dragon.
var rider_lives: Array[MeadowRider] = []
## Snow-capped mountains far behind the village.
var mountains: MeadowMountains

var _wood: ShaderMaterial
var _wood_dark: ShaderMaterial
var _stone: ShaderMaterial
var _straw: ShaderMaterial
var _roof: ShaderMaterial
## Obstacles for pathfinding: x, z = centre, y = radius
var _blocks: Array[Vector3] = []


func build() -> void:
	rng.seed = 33
	_noise.seed = 3
	_noise.frequency = 0.006
	_noise.fractal_octaves = 4

	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.13, 0.33, 0.72), "horizon_color": Color(0.7, 0.82, 0.94),
			"ground_color": Color(0.3, 0.36, 0.3), "sun_color": Color(1.0, 0.93, 0.8),
			"cloud_cover": 0.5, "cloud_color": Color(1.0, 1.0, 1.0), "cloud_shade": Color(0.55, 0.62, 0.74),
		},
		"sun_dir": Vector3(0.45, 0.62, 0.5), "sun_color": Color(1.0, 0.95, 0.86), "sun_energy": 1.9,
		"ambient": 1.0, "fog_color": Color(0.72, 0.82, 0.93), "fog_density": 0.0009, "aerial": 0.7,
		"volumetric": 0.0, "glow": 0.3, "shadow_distance": 160.0,
	})

	_wood = Mat.surface(2, Color(0.5, 0.33, 0.18), Color(0.3, 0.19, 0.1), 0.6, 0.85, &"planks", 2.0)
	_wood_dark = Mat.surface(2, Color(0.28, 0.18, 0.1), Color(0.16, 0.1, 0.06), 0.6, 0.85, &"planks", 2.0)
	_stone = Mat.surface(1, Color(0.55, 0.53, 0.5), Color(0.4, 0.39, 0.37), 0.8, 0.85, &"masonry", 1.5)
	_straw = Mat.surface(6, Color(0.86, 0.72, 0.36), Color(0.6, 0.46, 0.2), 0.5, 0.85, &"thatch", 3.0)
	_roof = Mat.surface(3, Color(0.4, 0.22, 0.14), Color(0.27, 0.14, 0.1), 0.45, 0.85, &"roof", 1.6)

	build_terrain(1100.0, 130, Mat.terrain({
		"grass_a": Color(0.14, 0.33, 0.07), "grass_b": Color(0.3, 0.46, 0.12),
		"snow_height": 5000.0, "water_level": -40.0, "rock_bias": -0.12,
	}, true))
	_pond()
	_stable()
	_trough()
	_nest()
	_fence()
	_riders_house()
	_village()
	mountains = MeadowMountains.new()
	add_child(mountains)
	mountains.build()
	_trees()
	_grass()
	_spawn_dragons()
	_spawn_riders()


func height_at(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var n := _noise.get_noise_2d(x, z)
	var h := n * 2.2 * smoothstep(45.0, 140.0, r)
	h += smoothstep(170.0, 480.0, r) * (26.0 + n * 46.0)
	var pond := Vector2(x - POND.x, z - POND.z).length()
	h -= 5.2 * smoothstep(POND_RADIUS + 0.5, POND_RADIUS * 0.35, pond)
	return h


func _spawn_dragons() -> void:
	_blocks = [
		Vector3(POND.x, POND_RADIUS + 3.5, POND.z), Vector3(TROUGH.x, 5.5, TROUGH.z),
		Vector3(NEST.x, 8.5, NEST.z), Vector3(STABLE.x, 23.0, STABLE.z),
	]
	for t in TREE_SPOTS:
		_blocks.append(Vector3(t.x, 3.5, t.z))
	# The riders' house, including the place in front of the door where the riders stand
	_blocks.append(Vector3(RIDERS_HOUSE.x, 12.0, RIDERS_HOUSE.z))
	# Ball, flock of birds and fish
	var chance := RandomNumberGenerator.new()
	if Game.opts.has("meadow-seed"):
		chance.seed = int(Game.opts["meadow-seed"])
	else:
		chance.randomize()
	ball = MeadowBall.new()
	add_child(ball)
	ball.setup(self, Vector3(chance.randf_range(6.0, 28.0), 0, chance.randf_range(14.0, 30.0)))
	birds = MeadowBirds.new()
	add_child(birds)
	birds.setup(chance.randf() * TAU)
	var koi := [Color(1.0, 0.5, 0.1), Color(0.95, 0.95, 0.9), Color(1.0, 0.25, 0.15), Color(1.0, 0.8, 0.2), Color(0.9, 0.9, 0.95),
			Color(1.0, 0.45, 0.2), Color(0.95, 0.6, 0.15), Color(0.85, 0.2, 0.12), Color(1.0, 0.95, 0.8)]
	for i in koi.size():
		var f := MeadowFish.new()
		add_child(f)
		f.setup(POND, 3.5 + i * 1.8, koi[i], chance)
		fish.append(f)
	monster = MeadowMonster.new()
	add_child(monster)
	monster.setup(self, chance.randi())
	_station(Station.Kind.ROOF, "Stalldach", roof_point(0.0), roof_point(0.0) + Vector3(0, 0, 10))

	# The dragons start at different places each time, with a random activity.
	var defs := DragonRegistry.all()
	for i in defs.size():
		var d := MeadowDragon.new()
		add_child(d)
		d.setup(defs[i], self, i)
		dragons.append(d)
	for d in dragons:
		d.start_free(random_spot(chance))


## Radius of the water surface.
func pond_radius() -> float:
	return POND_RADIUS


## Obstacles for pathfinding and ball: x, z = centre, y = radius.
func blocks() -> Array[Vector3]:
	return _blocks


## Point on the ridge of the stable roof; along = offset along the ridge.
func roof_point(along: float) -> Vector3:
	return STABLE + Vector3(along, ROOF_Y, 0)


## Nearest fish that can currently be caught (or null).
func nearest_fish(pos: Vector3) -> MeadowFish:
	var best: MeadowFish = null
	var best_d := 1e9
	for f in fish:
		if f.is_catchable():
			var d := pos.distance_squared_to(f.position)
			if d < best_d:
				best_d = d
				best = f
	return best


func station_of(kind: int) -> Station:
	for st in stations:
		if st.kind == kind:
			return st
	return null


## Point in front of the stable gate.
func stable_door() -> Vector3:
	return STABLE + Vector3(0, 0, STABLE_SIZE.z * 0.5 + 5.0)


## Height at which a dragon stands at this spot (terrain, stable floor, hay nest).
func ground_at(x: float, z: float) -> float:
	if absf(x - STABLE.x) < STABLE_SIZE.x * 0.5 - 0.5 and absf(z - STABLE.z) < STABLE_SIZE.z * 0.5:
		return 0.3
	if Vector2(x - NEST.x, z - NEST.z).length() < 5.0:
		return 0.3
	# In the lake the dragon swims: it does not sink down to the deep bottom.
	return maxf(height_at(x, z), SWIM_FLOOR)


## Random free spot on the meadow in front of the stable.
func random_spot(r: RandomNumberGenerator) -> Vector3:
	for attempt in 30:
		var p := Vector3(r.randf_range(-42.0, 46.0), 0.0, r.randf_range(-10.0, 42.0))
		var free := true
		for b in _blocks:
			if Vector2(p.x - b.x, p.z - b.z).length() < b.y + 3.5:
				free = false
		for d in dragons:
			if Vector2(p.x - d.position.x, p.z - d.position.z).length() < 9.0:
				free = false
		if free:
			return p
	return Vector3(8.0, 0.0, 22.0)


## Path from from to to as a sequence of waypoints. If an obstacle (pond, trough, nest,
## stable, tree) lies on the straight line, a detour point is inserted next to it.
func route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var result: Array[Vector3] = []
	# A dragon standing right at an obstacle (e.g. at the drinking trough by the pond) that wants
	# to reach the other side first steps back from the obstacle. Otherwise it would go straight through.
	for blk in _blocks:
		var c := Vector2(blk.x, blk.z)
		if a.distance_to(c) < blk.y and b.distance_to(c) >= blk.y and (b - a).dot(c - a) > 0.0:
			var out := (a - c).normalized() if a.distance_to(c) > 0.1 else Vector2.RIGHT
			a = c + out * (blk.y + 0.5)
			result.append(Vector3(a.x, 0.0, a.y))
			break
	var ab := b - a
	var detours: Array[Vector2] = []
	if ab.length() > 1.0:
		for blk in _blocks:
			var c := Vector2(blk.x, blk.z)
			var radius := blk.y
			# Start or destination at the obstacle itself (e.g. drinking spot at the pond): no detour.
			if a.distance_to(c) < radius or b.distance_to(c) < radius:
				continue
			var t := clampf((c - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var off := a + ab * t - c
			if off.length() < radius:
				var dir := off.normalized() if off.length() > 0.2 else ab.orthogonal().normalized()
				detours.append(c + dir * (radius + 3.0))
	detours.sort_custom(func(p: Vector2, q: Vector2) -> bool: return (p - a).dot(ab) < (q - a).dot(ab))
	for p in detours:
		result.append(Vector3(p.x, 0.0, p.y))
	result.append(to)
	return result


func _station(kind: Station.Kind, title: String, stand: Vector3, look: Vector3) -> void:
	var st := Station.new()
	add_child(st)
	st.setup(kind, title, stand, look)
	stations.append(st)


# ---------------------------------------------------------------- Stations

func _trough() -> void:
	# Wooden feeding trough, filled with pieces of roast meat
	var k := MeshKit.new()
	var c := TROUGH
	var b := Basis(Vector3.UP, 0.35)
	k.box(c + Vector3(0, 0.45, 0), Vector3(6.0, 0.25, 2.2), b, 1.0)
	for sz: float in [-1.0, 1.0]:
		k.box(c + Vector3(0, 0.85, 0) + b.z * sz * 1.1, Vector3(6.2, 1.0, 0.22), b, 1.0)
	for sx: float in [-1.0, 1.0]:
		k.box(c + Vector3(0, 0.85, 0) + b.x * sx * 3.0, Vector3(0.22, 1.0, 2.4), b, 1.0)
		k.box(c + Vector3(0, 0.3, 0) + b.x * sx * 2.4, Vector3(0.4, 0.6, 2.6), b, 1.0)
	k.attach(self, _wood)
	var km := MeshKit.new()
	var kb := MeshKit.new()
	for i in 9:
		var p := c + b.x * rng.randf_range(-2.5, 2.5) + b.z * rng.randf_range(-0.7, 0.7) + Vector3(0, rng.randf_range(0.85, 1.25), 0)
		km.sphere(p, Vector3(0.5, 0.42, 0.6) * rng.randf_range(0.8, 1.2), 5, 8)
		if i % 3 == 0:
			kb.cylinder(p, p + Vector3(rng.randf_range(-0.6, 0.6), 0.7, rng.randf_range(-0.6, 0.6)), 0.08, 0.1, 6)
	var meat := Mat.std(Color(0.55, 0.2, 0.1), 0.45)
	km.attach(self, meat)
	kb.attach(self, Mat.std(Color(0.9, 0.87, 0.78), 0.5))
	var stand := c + b.z * 5.4 + b.x * 0.4
	_station(Station.Kind.FEED, "Futterplatz", Vector3(stand.x, 0, stand.z), c)


func _pond() -> void:
	var k := MeshKit.new()
	var n := 44
	var surface := Vector3(0, WATER_Y, 0)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		k.tri(POND + surface, POND + Vector3(cos(a0), 0, sin(a0)) * POND_RADIUS + surface,
				POND + Vector3(cos(a1), 0, sin(a1)) * POND_RADIUS + surface)
	k.attach(self, Mat.shader("water", {"wave_scale": 0.9, "wave_strength": 0.12,
			"deep_color": Color(0.03, 0.14, 0.2), "shallow_color": Color(0.1, 0.36, 0.4)}), false)
	# Stones on the shore
	var kr := MeshKit.new()
	for i in 40:
		var a := rng.randf() * TAU
		var d := rng.randf_range(POND_RADIUS - 2.4, POND_RADIUS - 0.2)
		var s := rng.randf_range(0.5, 1.4)
		var p := POND + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = height_at(p.x, p.z) + 0.1
		kr.sphere(p, Vector3(s, s * 0.6, s * rng.randf_range(0.7, 1.2)), 5, 8)
	kr.attach(self, Mat.surface(4, Color(0.5, 0.48, 0.45), Color(0.33, 0.32, 0.3), 0.8, 0.85, &"rock", 2.0))
	var dir := Vector3(0.83, 0, -0.56)
	_station(Station.Kind.DRINK, "Tränke", POND + dir * (POND_RADIUS + 2.4), POND + dir * (POND_RADIUS - 3.0) + Vector3(0, -0.5, 0))
	# Reeds on the shore
	var reed := MeshKit.new()
	var heads := MeshKit.new()
	for i in 70:
		var a := rng.randf() * TAU
		# At the drinking trough the shore stays clear.
		if absf(wrapf(a - atan2(dir.z, dir.x), -PI, PI)) < 0.45:
			continue
		var d := rng.randf_range(POND_RADIUS - 1.6, POND_RADIUS + 0.6)
		var p := POND + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = maxf(height_at(p.x, p.z), WATER_Y) - 0.1
		var tall := rng.randf_range(1.3, 2.3)
		var lean := Vector3(rng.randf_range(-0.2, 0.2), tall, rng.randf_range(-0.2, 0.2))
		reed.cylinder(p, p + lean, 0.035, 0.02, 4, false)
		if i % 3 == 0:
			heads.cylinder(p + lean * 0.82, p + lean * 1.02, 0.07, 0.06, 6)
	reed.attach(self, Mat.std(Color(0.3, 0.42, 0.14), 0.8), false)
	heads.attach(self, Mat.std(Color(0.3, 0.18, 0.09), 0.9), false)


func _nest() -> void:
	var k := MeshKit.new()
	# Flat hay nest under the big tree
	k.torus(NEST + Vector3(0, 0.15, 0), Basis.IDENTITY, 6.2, Vector2(1.5, 0.45), 28, 8)
	k.sphere(NEST + Vector3(0, 0.0, 0), Vector3(6.0, 0.3, 6.0), 5, 18)
	k.attach(self, _straw)
	_station(Station.Kind.REST, "Ruheplatz", NEST, NEST + Vector3(-6, 0, 5))


func _stable() -> void:
	var c := STABLE
	var w := STABLE_SIZE.x
	var d := STABLE_SIZE.z
	var h := STABLE_SIZE.y
	var kw := MeshKit.new()
	var kd := MeshKit.new()
	var ks := MeshKit.new()
	var kr := MeshKit.new()
	var kh := MeshKit.new()
	# Stone base and wooden walls (open at the front for the dragons)
	# The base only runs along under the walls; the floor is at ground level so that the
	# dragons can walk in through the gate.
	ks.box(c + Vector3(0, 0.4, -d * 0.5), Vector3(w + 1.2, 1.6, 1.4), Basis.IDENTITY, 1.0)
	for sx: float in [-1.0, 1.0]:
		ks.box(c + Vector3(sx * w * 0.5, 0.4, 0), Vector3(1.4, 1.6, d + 1.2), Basis.IDENTITY, 1.0)
		ks.box(c + Vector3(sx * (w * 0.5 - 3.5), 0.4, d * 0.5), Vector3(7.6, 1.6, 1.4), Basis.IDENTITY, 1.0)
	kw.box(c + Vector3(0, h * 0.5 + 1.0, -d * 0.5), Vector3(w, h, 0.5), Basis.IDENTITY, 1.0)
	for sx: float in [-1.0, 1.0]:
		kw.box(c + Vector3(sx * w * 0.5, h * 0.5 + 1.0, 0), Vector3(0.5, h, d), Basis.IDENTITY, 1.0)
		kw.box(c + Vector3(sx * (w * 0.5 - 3.5), h * 0.5 + 1.0, d * 0.5), Vector3(7.0, h, 0.5), Basis.IDENTITY, 1.0)
	kw.box(c + Vector3(0, h + 0.2, d * 0.5), Vector3(w, 1.8, 0.5), Basis.IDENTITY, 1.0)
	# Gable walls on the narrow sides
	for sx: float in [-1.0, 1.0]:
		kw.tri_out(c + Vector3(sx * w * 0.5, h + 1.0, -d * 0.5), c + Vector3(sx * w * 0.5, ROOF_Y, 0),
				c + Vector3(sx * w * 0.5, h + 1.0, d * 0.5), Vector3(sx, 0, 0))
	# Half-timbering: dark beams
	for i in 7:
		var x := -w * 0.5 + i * w / 6.0
		kd.box(c + Vector3(x, h * 0.5 + 1.0, -d * 0.5 - 0.3), Vector3(0.7, h, 0.5))
		if i == 0 or i == 1 or i == 5 or i == 6:
			kd.box(c + Vector3(x, h * 0.5 + 1.0, d * 0.5 + 0.3), Vector3(0.8, h, 0.6))
	for i in 5:
		var z := -d * 0.5 + i * d / 4.0
		for sx: float in [-1.0, 1.0]:
			kd.box(c + Vector3(sx * (w * 0.5 + 0.3), h * 0.5 + 1.0, z), Vector3(0.5, h, 0.7))
	kd.box(c + Vector3(0, h + 1.0, d * 0.5 + 0.3), Vector3(w + 1.0, 0.9, 0.7))
	# Roof
	# Ridge across the viewing direction (along x): the dragons can land on it.
	kr.gable(c + Vector3(0, h + 1.0, 0), Vector3(d, ROOF_Y - h - 1.0, w), Basis(Vector3.UP, PI * 0.5), 2.2)
	# Hay: floor, bales and a heap
	kh.box(c + Vector3(0, 0.15, 0), Vector3(w - 1.4, 0.3, d - 1.0), Basis.IDENTITY, 1.0)
	for i in 6:
		var p := c + Vector3(-13.0 + (i % 3) * 2.7, 1.45 + (i / 3) * 2.3, -8.5)
		kh.cylinder(p + Vector3(-1.2, 0, 0), p + Vector3(1.2, 0, 0), 1.15, 1.15, 12)
	kh.sphere(c + Vector3(11.5, 0.5, -7.5), Vector3(4.0, 2.4, 3.4), 6, 12)
	ks.attach(self, _stone)
	kw.attach(self, _wood)
	kd.attach(self, _wood_dark)
	kr.attach(self, _roof)
	kh.attach(self, _straw)
	# Lanterns at the gate
	var kl := MeshKit.new()
	for sx: float in [-1.0, 1.0]:
		kl.sphere(c + Vector3(sx * 9.6, h - 1.0, d * 0.5 + 1.0), Vector3.ONE * 0.45, 6, 8)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.72, 0.4)
		lamp.light_energy = 3.0
		lamp.omni_range = 16.0
		lamp.position = c + Vector3(sx * 9.6, h - 1.2, d * 0.5 + 1.6)
		add_child(lamp)
	kl.attach(self, Mat.glow(Color(1.0, 0.7, 0.35), 5.0), false)
	_station(Station.Kind.STABLE, "Stall", c + Vector3(2.0, 0, -1.0), stable_door())
	_stable_sign(c + Vector3(0, h - 0.1, d * 0.5 + 0.85))


## Stable sign: old-fashioned iron letters with rust on a wooden board with iron bands.
func _stable_sign(centre: Vector3) -> void:
	var width := 16.5
	var height := 3.3
	var board := MeshKit.new()
	board.box(centre, Vector3(width, height, 0.3), Basis.IDENTITY, 1.0)
	board.attach(self, Mat.surface(2, Color(0.62, 0.5, 0.34), Color(0.45, 0.34, 0.22), 0.5, 0.85, &"planks", 1.0))
	var rust := Mat.shader("rust")
	var iron := MeshKit.new()
	# Iron frame, bands and rivets
	for sy: float in [-1.0, 1.0]:
		iron.box(centre + Vector3(0, sy * (height * 0.5 - 0.12), 0.17), Vector3(width + 0.2, 0.24, 0.1))
	for sx: float in [-1.0, 1.0]:
		iron.box(centre + Vector3(sx * (width * 0.5 - 0.12), 0, 0.17), Vector3(0.24, height, 0.1))
		iron.box(centre + Vector3(sx * (width * 0.5 - 1.0), 0, 0.17), Vector3(0.3, height - 0.3, 0.08))
		for sy: float in [-1.0, 0.0, 1.0]:
			iron.sphere(centre + Vector3(sx * (width * 0.5 - 1.0), sy * 1.1, 0.24), Vector3.ONE * 0.13, 4, 8)
		# Chains to the gate beam
		for link in 2:
			iron.torus(centre + Vector3(sx * (width * 0.5 - 2.2), height * 0.5 + 0.2 + link * 0.34, 0.0),
					Basis(Vector3.UP, PI * 0.5 * (link % 2)) * Basis(Vector3.RIGHT, PI * 0.5), 0.2, Vector2(0.05, 0.05), 10, 5)
	iron.attach(self, rust)
	# Lettering as real 3D letters
	var text := TextMesh.new()
	text.text = "Drachenstall"
	text.font = old_font()
	text.font_size = 128
	text.pixel_size = 0.0185
	text.depth = 0.24
	text.curve_step = 1.5
	var letters := MeshInstance3D.new()
	letters.name = "StableSign"
	letters.mesh = text
	letters.material_override = Mat.shader("rust", {"amount": 0.5, "scale": 2.2})
	letters.position = centre + Vector3(0, -0.12, 0.26)
	add_child(letters)


## Old-fashioned font (blackletter); if it is not available on the computer, another old font.
static func old_font() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Old English Text MT", "Blackadder ITC", "Algerian", "Castellar",
			"Goudy Old Style", "Palatino Linotype", "Book Antiqua", "Georgia", "serif"])
	f.allow_system_fallback = true
	return f


func _fence() -> void:
	var k := MeshKit.new()
	var n := 110
	var radius := FENCE_RADIUS
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		p0.y = height_at(p0.x, p0.z)
		p1.y = height_at(p1.x, p1.z)
		k.box(p0 + Vector3(0, 0.9, 0), Vector3(0.35, 2.2, 0.35), Basis(Vector3.UP, -a0))
		var mid := (p0 + p1) * 0.5
		var dir := p1 - p0
		var b := Basis.looking_at(dir.normalized(), Vector3.UP)
		for hgt: float in [0.8, 1.6]:
			k.box(mid + Vector3(0, hgt, 0), Vector3(0.14, 0.26, dir.length()), b)
	k.attach(self, _wood)


func _trees() -> void:
	# Large deciduous trees on the meadow
	var kt := MeshKit.new()
	var kc := MeshKit.new()
	for sp: Vector3 in TREE_SPOTS:
		var base := Vector3(sp.x, height_at(sp.x, sp.z) - 0.5, sp.z)
		var s := rng.randf_range(0.9, 1.3)
		var lean := Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0))
		var sm := MeshKit.smooth_path(
				PackedVector3Array([base, base + Vector3(0, 4, 0) * s + lean * 0.4, base + Vector3(0, 9, 0) * s + lean]),
				PackedVector2Array([Vector2(1.5, 1.5) * s, Vector2(0.95, 0.95) * s, Vector2(0.6, 0.6) * s]), 4)
		kt.loft(sm[0], sm[1], 10, Vector3.BACK)
		var top := base + Vector3(0, 11, 0) * s + lean
		for j in 7:
			var off := Vector3(rng.randf_range(-4.5, 4.5), rng.randf_range(-1.5, 3.5), rng.randf_range(-4.5, 4.5)) * s
			var r := rng.randf_range(3.2, 5.0) * s
			kc.sphere(top + off, Vector3(r, r * 0.8, r), 6, 10)
	kt.attach(self, Mat.surface(4, Color(0.3, 0.2, 0.12), Color(0.18, 0.12, 0.07), 0.9, 0.85, &"bark", 1.5))
	kc.attach(self, Mat.surface(0, Color(0.12, 0.3, 0.07), Color(0.28, 0.44, 0.12), 0.7, 0.9))
	# Conifer forest on the surrounding hills
	var trunk := MeshKit.new()
	trunk.cylinder(Vector3(0, -1.0, 0), Vector3(0, 3.4, 0), 0.5, 0.32, 6, false)
	var mesh := trunk.commit(Mat.std_photo(Color(0.2, 0.13, 0.08), 0.9, &"bark", 1.5))
	var crown := MeshKit.new()
	for c in 3:
		crown.cylinder(Vector3(0, 2.2 + c * 2.7, 0), Vector3(0, 7.0 + c * 2.7, 0), 3.0 - c * 0.75, 0.05, 8, true)
	crown.commit_into(mesh, Mat.surface(0, Color(0.07, 0.22, 0.08), Color(0.16, 0.32, 0.1), 0.6, 0.9))
	var list: Array[Transform3D] = []
	for i in 1500:
		var a := rng.randf() * TAU
		var d := rng.randf_range(105.0, 500.0)
		var x := cos(a) * d
		var z := sin(a) * d
		if _noise.get_noise_2d(x * 3.0 + 300.0, z * 3.0) < -0.1:
			continue
		if in_village(x, z, 5.0):
			continue
		var s := rng.randf_range(1.0, 2.2)
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)),
				Vector3(x, height_at(x, z), z)))
	scatter(mesh, list)


func _grass() -> void:
	var mobile := RenderingServer.get_current_rendering_method() != "forward_plus"
	# Blade: narrow ribbon tapering towards the top
	var k := MeshKit.new()
	k.color = Color.WHITE
	var segs := 3
	for i in segs:
		var v0 := float(i) / segs
		var v1 := float(i + 1) / segs
		var w0 := 0.045 * (1.0 - v0 * 0.85)
		var w1 := 0.045 * (1.0 - v1 * 0.85)
		k.quad(Vector3(-w0, v0, 0), Vector3(-w1, v1, 0), Vector3(w1, v1, 0), Vector3(w0, v0, 0),
				Vector2(0, v0), Vector2(0, v1), Vector2(1, v1), Vector2(1, v0))
	var mesh := k.commit(Mat.shader("grass"))
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var count := 16000 if mobile else 110000
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 74.0
		var x := cos(a) * d
		var z := sin(a) * d + 6.0
		if Vector2(x - POND.x, z - POND.z).length() < POND_RADIUS:
			continue
		if absf(x - STABLE.x) < 18.0 and absf(z - STABLE.z) < 13.5:
			continue
		var s := rng.randf_range(0.3, 0.72)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.6, s, 1.0)), Vector3(x, height_at(x, z) - 0.03, z)))
		var tone := rng.randf_range(0.75, 1.15)
		cols.append(Color(tone, tone * rng.randf_range(0.95, 1.1), tone * 0.9))
	scatter(mesh, xfs, cols, false)
	# Flowers
	var stalk := MeshKit.new()
	stalk.color = Color.WHITE
	stalk.sphere(Vector3(0, 0.42, 0), Vector3(0.13, 0.07, 0.13), 4, 7)
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.roughness = 0.6
	var fmesh := stalk.commit(fmat)
	var fx: Array[Transform3D] = []
	var fc: Array[Color] = []
	var flower_colors := [Color(1.0, 0.9, 0.2), Color(1.0, 1.0, 1.0), Color(0.95, 0.35, 0.4), Color(0.6, 0.45, 1.0), Color(1.0, 0.6, 0.15)]
	for i in (500 if mobile else 2600):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 74.0
		var x := cos(a) * d
		var z := sin(a) * d + 6.0
		if Vector2(x - POND.x, z - POND.z).length() < POND_RADIUS + 0.5 or (absf(x - STABLE.x) < 18.0 and absf(z - STABLE.z) < 13.5):
			continue
		var s := rng.randf_range(0.8, 1.5)
		fx.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), Vector3(x, height_at(x, z), z)))
		fc.append(flower_colors[rng.randi() % flower_colors.size()])
	scatter(fmesh, fx, fc, false)


# ---------------------------------------------------------------- House of the riders

## Door side of the house: local +x.
static func riders_house_basis() -> Basis:
	return Basis(Vector3.UP, RIDERS_HOUSE_YAW)


## Middle of the door at ground level.
func riders_door() -> Vector3:
	var b := riders_house_basis()
	var p := RIDERS_HOUSE + b.x * (RIDERS_HOUSE_SIZE.x * 0.5)
	p.y = height_at(p.x, p.z)
	return p


## Where a rider stands in front of the house: side -1 = left of the door, +1 = right of it
## (seen from the meadow).
func riders_spot(side: float) -> Vector3:
	var b := riders_house_basis()
	var p := riders_door() + b.x * 2.4 - b.z * side * 2.3
	p.y = height_at(p.x, p.z)
	return p


## White house with a blue roof, a brown wooden door with a window on each side, and the
## names of the riders above the door in flowing, slightly rusty letters.
func _riders_house() -> void:
	var size := RIDERS_HOUSE_SIZE
	var b := riders_house_basis()
	var pos := Vector3(RIDERS_HOUSE.x, height_at(RIDERS_HOUSE.x, RIDERS_HOUSE.z) - 0.5, RIDERS_HOUSE.z)
	var walls := MeshKit.new()
	var roof := MeshKit.new()
	var wood := MeshKit.new()
	var glass := MeshKit.new()
	# The base is white like the walls; the chimney is built separately (see below).
	_house(pos, b, size.x, size.z, size.y, walls, roof, walls, wood, glass, MeshKit.new())
	walls.attach(self, Mat.std_photo(Color(0.95, 0.95, 0.93), 0.9, &"plaster", 2.0)).name = "RidersHouseWalls"
	roof.attach(self, Mat.surface(3, Color(0.2, 0.38, 0.75), Color(0.11, 0.22, 0.52), 0.6, 0.85, &"roof", 1.6)).name = "RidersHouseRoof"
	wood.attach(self, Mat.surface(2, Color(0.46, 0.29, 0.15), Color(0.3, 0.18, 0.09), 0.6, 0.85, &"planks", 1.0)).name = "RidersHouseDoor"
	glass.attach(self, Mat.std(Color(0.1, 0.14, 0.2), 0.12, 0.35)).name = "RidersHouseWindows"
	_chimney()

	# Lettering above the door as real 3D letters, fitted to the width of the wall
	var text := TextMesh.new()
	text.text = "Berenike und Antonia"
	text.font = script_font()
	text.font_size = 96
	text.pixel_size = 0.012
	text.depth = 0.16
	text.curve_step = 1.5
	var letters := MeshInstance3D.new()
	letters.name = "RidersHouseSign"
	letters.mesh = text
	letters.material_override = Mat.shader("rust", {"amount": 0.4, "scale": 3.0})
	var want := size.z * 0.8
	var fit := want / maxf(text.get_aabb().size.x, 0.01)
	# The letters face away from the wall: their front (+z) points along the door side (+x).
	letters.basis = b * Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(fit, fit, 1.0))
	letters.position = pos + Vector3.UP * (1.1 + size.y - 1.35) + b.x * (size.x * 0.5 + 0.08)
	add_child(letters)


## Where the chimney stands on the roof (its foot in the roof) and where its top is.
func chimney_top() -> Vector3:
	var size := RIDERS_HOUSE_SIZE
	var b := riders_house_basis()
	var eave := Vector3(RIDERS_HOUSE.x, height_at(RIDERS_HOUSE.x, RIDERS_HOUSE.z) - 0.5 + 1.1 + size.y, RIDERS_HOUSE.z)
	var roof_h := size.x * 0.62
	return eave + Vector3.UP * (roof_h + 1.7) + b.z * (size.z * 0.24) + b.x * (size.x * 0.12)


## Chimney of gray stone with a cap, like those of the village houses, and smoke rising from it.
func _chimney() -> void:
	var b := riders_house_basis()
	var top := chimney_top()
	var roof_h := RIDERS_HOUSE_SIZE.x * 0.62
	var stone := MeshKit.new()
	var shaft_h := roof_h * 0.55 + 1.7
	stone.box(top - Vector3.UP * (shaft_h * 0.5), Vector3(1.5, shaft_h, 1.5), b, 1.0)
	# Projecting rim and cap on four little posts
	stone.box(top - Vector3.UP * 0.25, Vector3(1.9, 0.3, 1.9), b, 1.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			stone.box(top + Vector3.UP * 0.2 + b.x * sx * 0.6 + b.z * sz * 0.6, Vector3(0.22, 0.5, 0.22), b)
	stone.box(top + Vector3.UP * 0.55, Vector3(2.0, 0.22, 2.0), b, 1.0)
	stone.attach(self, _stone).name = "RidersHouseChimney"

	# Smoke: soft gray puffs that rise, grow, drift with the wind and dissolve
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0, 1, 0)
	process.spread = 14.0
	process.initial_velocity_min = 1.3
	process.initial_velocity_max = 2.0
	# A light wind carries the smoke to the side.
	process.gravity = Vector3(0.45, 0.25, 0.2)
	process.damping_min = 0.15
	process.damping_max = 0.3
	process.scale_min = 0.7
	process.scale_max = 1.2
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.35
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(0.4, 0.7))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	process.scale_curve = grow_tex
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	ramp.colors = PackedColorArray([Color(0.5, 0.5, 0.52, 0.0), Color(0.6, 0.6, 0.62, 0.55), Color(0.78, 0.78, 0.8, 0.3), Color(0.9, 0.9, 0.92, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	process.color_ramp = ramp_tex
	var puff := Gradient.new()
	puff.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	puff.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var puff_tex := GradientTexture2D.new()
	puff_tex.gradient = puff
	puff_tex.fill = GradientTexture2D.FILL_RADIAL
	puff_tex.fill_from = Vector2(0.5, 0.5)
	puff_tex.fill_to = Vector2(0.5, 0.0)
	puff_tex.width = 64
	puff_tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = puff_tex
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(3.4, 3.4)
	quad.material = mat
	var smoke := GPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.amount = 46
	smoke.lifetime = 7.0
	smoke.preprocess = 7.0
	smoke.local_coords = false
	smoke.process_material = process
	smoke.draw_pass_1 = quad
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(30, 26, 26))
	smoke.position = top + Vector3.UP * 0.4
	add_child(smoke)


## Flowing handwriting; if it is not available on the computer, another script font.
static func script_font() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe Script", "Lucida Handwriting", "Brush Script MT", "Monotype Corsiva",
			"Gabriola", "Ink Free", "Comic Sans MS", "cursive"])
	f.font_italic = true
	f.font_weight = 700
	f.allow_system_fallback = true
	return f


## The two riders stand to the left and right of their door and talk; on some visits the king
## stands with them.
func _spawn_riders() -> void:
	var chance := RandomNumberGenerator.new()
	if Game.opts.has("meadow-seed"):
		chance.seed = int(Game.opts["meadow-seed"]) + 977
	else:
		chance.randomize()
	var b := riders_house_basis()
	var side := -1.0
	for def in DragonRegistry.all():
		var rider_def := Riders.for_dragon(def.id)
		if rider_def == null:
			continue
		var figure := RiderVisual.new()
		add_child(figure)
		figure.setup(rider_def)
		figure.position = riders_spot(side)
		# Half turned to the meadow, half to each other.
		var facing := (b.x + b.z * side * 0.9).normalized()
		figure.rotation.y = atan2(-facing.x, -facing.z)
		figure.look = side * 0.8
		figure.set_pose(RiderVisual.Pose.TALK, true)
		riders[def.id] = figure
		for d in dragons:
			if d.visual.def.id == def.id:
				var life := MeadowRider.new()
				add_child(life)
				life.setup(self, figure, d, chance.randi())
				rider_lives.append(life)
		side = -side
	var visiting := chance.randf() < 0.45
	if Game.opts.has("king"):
		# Test helper: --king=1 or --king=0
		visiting = String(Game.opts["king"]) != "0"
	if visiting:
		show_king()


## The riders stop their own comings and goings (a sequence takes over).
func stop_rider_lives() -> void:
	for life in rider_lives:
		life.stop()


## Where the king stands when he visits: a few steps in front of the door.
func king_spot() -> Vector3:
	var b := riders_house_basis()
	var p := riders_door() + b.x * 6.5 + b.z * 4.5
	p.y = height_at(p.x, p.z)
	return p


## Lets the king appear near the riders' house (if he is not there already).
func show_king() -> RiderVisual:
	if king != null:
		return king
	king = RiderVisual.new()
	add_child(king)
	king.setup(Riders.king())
	king.position = king_spot()
	# He faces the house and the riders.
	var to_house := riders_door() - king.position
	king.rotation.y = atan2(-to_house.x, -to_house.z)
	king.set_pose(RiderVisual.Pose.STAND, true)
	return king


# ---------------------------------------------------------------- Village

## Does the point lie inside a building of the village (with distance margin)?
func in_village(x: float, z: float, margin: float) -> bool:
	for b in buildings:
		if Vector2(x - b.x, z - b.z).length() < b.y + margin:
			return true
	return false


## The village around the dragon meadow: half-timbered houses in two rows, church, well, road.
## At the front, where the camera stands in the menu, the view stays clear.
func _village() -> void:
	var plaster: Array[MeshKit] = [MeshKit.new(), MeshKit.new(), MeshKit.new()]
	var roofs: Array[MeshKit] = [MeshKit.new(), MeshKit.new()]
	var stone := MeshKit.new()
	var wood := MeshKit.new()
	var glass := MeshKit.new()
	_church(stone, wood, glass)
	for row in 2:
		var radius := 104.0 + row * 36.0
		var count := 15 + row * 6
		for i in count:
			var a := TAU * (i + 0.5 * row) / count + rng.randf_range(-0.04, 0.04)
			var r := radius + rng.randf_range(-4.0, 8.0)
			var x := cos(a) * r
			var z := sin(a) * r
			if z > 28.0 and absf(x) < 125.0:
				continue
			if in_village(x, z, 9.0):
				continue
			var w := rng.randf_range(8.0, 11.0)
			var d := rng.randf_range(10.0, 15.0)
			var wall_h := 4.4 if rng.randf() < 0.45 else 7.4
			var pos := Vector3(x, height_at(x, z) - 0.5, z)
			# The door faces the meadow.
			var b := Basis(Vector3.UP, PI - a + rng.randf_range(-0.12, 0.12))
			_house(pos, b, w, d, wall_h, plaster[rng.randi() % 3], roofs[rng.randi() % 2], stone, wood, glass)
			buildings.append(Vector3(x, maxf(w, d) * 0.72, z))
	plaster[0].attach(self, Mat.surface(5, Color(0.88, 0.84, 0.72), Color(0.22, 0.14, 0.08), 0.9, 0.85, &"plaster", 2.0))
	plaster[1].attach(self, Mat.surface(5, Color(0.93, 0.92, 0.88), Color(0.16, 0.1, 0.07), 0.9, 0.85, &"plaster", 2.0))
	plaster[2].attach(self, Mat.surface(5, Color(0.8, 0.66, 0.44), Color(0.24, 0.15, 0.09), 0.9, 0.85, &"plaster", 2.0))
	roofs[0].attach(self, Mat.surface(3, Color(0.52, 0.2, 0.12), Color(0.36, 0.12, 0.08), 0.6, 0.85, &"roof", 2.0))
	roofs[1].attach(self, Mat.surface(3, Color(0.36, 0.2, 0.14), Color(0.24, 0.13, 0.1), 0.6, 0.85, &"roof", 2.0))
	stone.attach(self, _stone)
	wood.attach(self, _wood_dark)
	glass.attach(self, Mat.std(Color(0.1, 0.14, 0.2), 0.12, 0.35))

	# Village road in an arc behind the meadow and spur road to the church
	var gravel := Mat.surface(0, Color(0.6, 0.53, 0.4), Color(0.48, 0.42, 0.32), 0.5, 0.85, &"gravel", 1.0)
	var road: Array[Vector3] = []
	var a := deg_to_rad(18.0)
	while a > deg_to_rad(-198.0):
		var p := Vector3(cos(a) * 121.0, 0, sin(a) * 121.0)
		p.y = height_at(p.x, p.z) + 0.16
		road.append(p)
		a -= deg_to_rad(2.0)
	ribbon(road, 5.5, gravel)

	# Village well on the square in front of the church
	var well := CHURCH + Vector3(26.0, 0.0, 30.0)
	well.y = height_at(well.x, well.z)
	var ws := MeshKit.new()
	ws.torus(well + Vector3(0, 0.7, 0), Basis.IDENTITY, 2.0, Vector2(0.45, 0.8), 18, 6)
	ws.attach(self, _stone)
	var ww := MeshKit.new()
	for sx: float in [-1.0, 1.0]:
		ww.box(well + Vector3(sx * 2.0, 2.2, 0), Vector3(0.3, 4.2, 0.3))
	ww.box(well + Vector3(0, 3.6, 0), Vector3(4.4, 0.25, 0.25))
	ww.attach(self, _wood)
	var wr := MeshKit.new()
	wr.gable(well + Vector3(0, 4.2, 0), Vector3(3.2, 1.6, 5.0), Basis(Vector3.UP, PI * 0.5), 0.3)
	wr.attach(self, _roof)
	buildings.append(Vector3(well.x, 3.5, well.z))

	# Deciduous trees between the houses
	var trees: Array[Transform3D] = []
	for i in 60:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(90.0, 170.0)
		var x := cos(ang) * r
		var z := sin(ang) * r
		if (z > 28.0 and absf(x) < 125.0) or in_village(x, z, 4.0) or absf(r - 121.0) < 5.0:
			continue
		var s := rng.randf_range(0.9, 1.5)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(x, height_at(x, z), z)))
		buildings.append(Vector3(x, 2.5, z))
	scatter(round_tree_mesh(), trees)


## Half-timbered house: stone base, plastered walls, gable roof, chimney, door and windows.
## The door is on the local +x side, the ridge runs along the local z axis.
func _house(pos: Vector3, b: Basis, w: float, d: float, wall_h: float, plaster: MeshKit, roof: MeshKit,
		stone: MeshKit, wood: MeshKit, glass: MeshKit, chimney: MeshKit = null) -> void:
	var up := Vector3.UP
	stone.box(pos + up * 0.3, Vector3(w + 0.5, 1.6, d + 0.5), b, 1.0)
	plaster.box(pos + up * (1.1 + wall_h * 0.5), Vector3(w, wall_h, d), b, 1.0)
	var eave := pos + up * (1.1 + wall_h)
	var roof_h := w * 0.62
	roof.gable(eave, Vector3(w, roof_h, d), b, 0.8)
	for s: float in [-1.0, 1.0]:
		# Plastered gable wall, just in front of the roof gable
		var end := eave + b.z * s * (d * 0.5 + 0.82)
		plaster.tri_out(end - b.x * w * 0.5, end + up * roof_h * 0.94, end + b.x * w * 0.5, b.z * s)
	(chimney if chimney != null else stone).box(eave + up * (roof_h * 0.72) + b.z * (d * 0.24) + b.x * (w * 0.16), Vector3(1.1, roof_h * 0.9, 1.1), b, 1.0)
	wood.box(pos + up * 2.2 + b.x * (w * 0.5 + 0.06), Vector3(0.16, 2.6, 1.5), b)
	var floors := 2 if wall_h > 6.0 else 1
	for f in floors:
		var y := 3.0 + f * 3.1
		for sx: float in [-1.0, 1.0]:
			for off: float in [-0.3, 0.3]:
				if f == 0 and sx > 0.0 and absf(off) < 0.2:
					continue
				glass.box(pos + up * y + b.x * (sx * (w * 0.5 + 0.05)) + b.z * (off * d), Vector3(0.12, 1.3, 1.1), b)
				wood.box(pos + up * (y - 0.75) + b.x * (sx * (w * 0.5 + 0.08)) + b.z * (off * d), Vector3(0.2, 0.14, 1.4), b)


## Village church: nave from west to east, tower with a pointed spire in the west, choir in the east.
func _church(stone: MeshKit, wood: MeshKit, glass: MeshKit) -> void:
	var c := Vector3(CHURCH.x, height_at(CHURCH.x, CHURCH.z) - 0.5, CHURCH.z)
	var white := MeshKit.new()
	var slate := MeshKit.new()
	var gold := MeshKit.new()
	var face := MeshKit.new()
	var along := Basis(Vector3.UP, PI * 0.5)
	# Base, nave, roof
	stone.box(c + Vector3(4, 0.4, 0), Vector3(31, 1.8, 14), Basis.IDENTITY, 1.0)
	white.box(c + Vector3(4, 7.6, 0), Vector3(30, 13, 13), Basis.IDENTITY, 1.0)
	slate.gable(c + Vector3(4, 14.1, 0), Vector3(13, 9, 30), along, 0.7)
	for sx: float in [-1.0, 1.0]:
		white.tri_out(c + Vector3(4 + sx * 15.72, 14.1, -6.5), c + Vector3(4 + sx * 15.72, 22.6, 0),
				c + Vector3(4 + sx * 15.72, 14.1, 6.5), Vector3(sx, 0, 0))
	# Choir: semicircular extension in the east with a conical roof
	white.cylinder(c + Vector3(19, 1.0, 0), c + Vector3(19, 11.0, 0), 5.6, 5.6, 14)
	slate.cylinder(c + Vector3(19, 11.0, 0), c + Vector3(19, 17.0, 0), 6.1, 0.1, 14)
	# Tower
	var t := c + Vector3(-15.0, 0, 0)
	stone.box(t + Vector3(0, 0.4, 0), Vector3(10.6, 1.8, 10.6), Basis.IDENTITY, 1.0)
	white.box(t + Vector3(0, 16.0, 0), Vector3(9.6, 30, 9.6), Basis.IDENTITY, 1.0)
	stone.box(t + Vector3(0, 31.2, 0), Vector3(10.4, 0.8, 10.4), Basis.IDENTITY, 1.0)
	# Pointed spire: four-sided pyramid, aligned with the tower edges
	slate.xf = Transform3D(Basis(Vector3.UP, PI * 0.25), t + Vector3(0, 31.6, 0))
	slate.cylinder(Vector3.ZERO, Vector3(0, 19.0, 0), 7.3, 0.08, 4)
	slate.xf = Transform3D.IDENTITY
	gold.sphere(t + Vector3(0, 50.8, 0), Vector3.ONE * 0.6, 6, 10)
	gold.box(t + Vector3(0, 52.6, 0), Vector3(0.22, 3.0, 0.22))
	gold.box(t + Vector3(0, 53.0, 0), Vector3(0.22, 0.22, 1.7))
	# Belfry openings, clocks and portal
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var cross := Vector3(side.z, 0, -side.x)
		for off: float in [-1.5, 1.5]:
			glass.box(t + Vector3(0, 26.0, 0) + side * 4.82 + cross * off, Vector3(1.4, 4.0, 1.4) - side.abs() * 1.3)
		face.cylinder(t + Vector3(0, 19.5, 0) + side * 4.82, t + Vector3(0, 19.5, 0) + side * 4.95, 1.9, 1.9, 20)
		gold.box(t + Vector3(0, 20.1, 0) + side * 5.0, Vector3(0.16, 1.4, 0.16) + cross.abs() * 0.0)
		gold.box(t + Vector3(0, 19.5, 0) + side * 5.0 + cross * 0.5, Vector3(0.14, 0.14, 0.14) + cross.abs() * 1.0)
	wood.box(t + Vector3(-4.86, 2.9, 0), Vector3(0.2, 4.4, 2.8))
	# Tall windows on the nave
	for sz: float in [-1.0, 1.0]:
		for i in 5:
			var x := -6.0 + i * 5.2
			glass.box(c + Vector3(x, 7.6, sz * 6.55), Vector3(1.5, 5.6, 0.14))
			glass.cylinder(c + Vector3(x, 10.4, sz * 6.5), c + Vector3(x, 10.4, sz * 6.62), 0.75, 0.75, 10)
			stone.box(c + Vector3(x, 4.6, sz * 6.6), Vector3(2.0, 0.3, 0.3))
	# Churchyard wall and gravestones
	for sz: float in [-1.0, 1.0]:
		stone.box(c + Vector3(3, 0.9, sz * 19.0), Vector3(56, 1.6, 0.8), Basis.IDENTITY, 1.0)
	for sx: float in [-1.0, 1.0]:
		stone.box(c + Vector3(3 + sx * 28.0, 0.9, -8.0), Vector3(0.8, 1.6, 22.0), Basis.IDENTITY, 1.0)
	for i in 14:
		var g := c + Vector3(rng.randf_range(-6.0, 24.0), 0.9, rng.randf_range(-17.0, -9.5))
		stone.box(g, Vector3(0.9, rng.randf_range(1.2, 1.9), 0.25), Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)))
	white.attach(self, Mat.surface(1, Color(0.86, 0.84, 0.78), Color(0.76, 0.74, 0.68), 0.45, 0.85, &"ashlar", 1.5))
	slate.attach(self, Mat.surface(3, Color(0.22, 0.26, 0.33), Color(0.14, 0.17, 0.23), 0.55, 0.85, &"roof", 2.0))
	var gold_mat := Mat.std(Color(1.0, 0.8, 0.3), 0.3, 1.0)
	gold.attach(self, gold_mat)
	face.attach(self, Mat.std(Color(0.95, 0.94, 0.88), 0.6))
	buildings.append(Vector3(c.x + 3.0, 31.0, c.z))
