class_name SaturnWorld
extends WorldBase
## World 10 - Saturnringe: a race inside the ring of Saturn, at the border of day and night.
## The huge planet, half lit, and the plane of the rings running into the depth are the sky
## (shaders/saturn_sky.gdshader). Around the track float the pieces of the ring; the track winds
## around large asteroids. Small asteroids fly across the track: one that hits a dragon slows it
## down - they take the place of the headwind of the other tracks.

## Direction to the planet (in the ring plane) and to the sun: the sun stands to the side of
## the planet, so one half of it is bright and one dark.
const PLANET_DIR := Vector3(0.25, 0.0, -0.97)
const SUN_DIR := Vector3(0.93, 0.24, 0.27)
## Large asteroids: [share of the lap, side (1 right, -1 left), radius, metres above the track].
## Each lies beside the track, GAP metres from its middle to the surface of the asteroid.
const BOULDERS := [
	[0.04, 1.0, 46.0, -10.0], [0.13, -1.0, 62.0, 8.0], [0.22, 1.0, 54.0, 0.0], [0.30, -1.0, 40.0, -14.0],
	[0.39, 1.0, 70.0, 6.0], [0.47, -1.0, 48.0, 0.0], [0.56, 1.0, 58.0, -8.0], [0.64, -1.0, 66.0, 10.0],
	[0.73, 1.0, 44.0, 0.0], [0.81, -1.0, 56.0, -6.0], [0.89, 1.0, 50.0, 8.0], [0.96, -1.0, 42.0, 0.0],
]
const GAP := 36.0
## Flying rocks: radius in m of the three sizes, the share of its speed a dragon keeps when it
## is hit, and the hints.
const ROCK_RADIUS := [1.3, 2.3, 3.6]
const ROCK_KEEP := [0.75, 0.5, 0.25]
const ROCK_TEXT := ["Kleiner Asteroid! Autsch!", "Asteroid! Tempo weg!", "Großer Asteroid! Voll erwischt!"]
## Half the length of the way of a flying rock, and how near it must come to hit / to be heard.
const LANE_HALF := 85.0
const DRAGON_RADIUS := 3.2
const PASS_DISTANCE := 24.0

## The large asteroids: {"pos": Vector3, "radius": float}.
var boulders: Array[Dictionary] = []
## The flying rocks: {"from": Vector3, "dir": Vector3, "speed": m/s, "start": 0..1, "size": 0..2,
## "spin": Vector3, "gone": the pass during which the rock is broken (-1 = whole)}.
var rocks: Array[Dictionary] = []
var ring_pieces := 0
## Time of the world in seconds; it moves the flying rocks.
var flight_time := 0.0
## How many dragons were hit (for tests).
var hits := 0
var passes := 0

var _rock_mm: MultiMesh
var _heard: Dictionary = {}
var _crackle := 4.0


func build() -> void:
	rng.seed = 1610
	wind_color = Color(1.0, 0.85, 0.6)
	# Next ring: golden running light
	highlight_a = Color(1.0, 0.82, 0.4)
	highlight_b = Color(1.0, 0.97, 0.85)
	highlight_style = 4
	floor_margin = 7.0
	ceiling = 330.0

	var we := SkyKit.apply(self, {
		"sky": {"top_color": Color(0, 0, 0), "horizon_color": Color(0, 0, 0), "ground_color": Color(0, 0, 0), "cloud_cover": 0.0},
		"sun_dir": SUN_DIR, "sun_color": Color(1.0, 0.95, 0.86), "sun_energy": 1.8,
		"ambient": 0.75, "ambient_color": Color(0.5, 0.45, 0.4), "fog_color": Color(0.05, 0.045, 0.04),
		"fog_density": 0.00008, "aerial": 0.0, "volumetric": 0.0, "glow": 0.8, "exposure": 1.0, "shadow_distance": 900.0,
	})
	we.environment.sky.sky_material = Mat.shader("saturn_sky", {"planet_dir": PLANET_DIR})
	_boulders()
	_ring_pieces()
	_flying_rocks()
	_life()


## There is no ground: far below the ring only space.
func height_at(_x: float, _z: float) -> float:
	return -260.0


# ---------------------------------------------------------------- Asteroids

## A lumpy rock of radius 1 as a mesh (the same shape for the same seed).
static func rock_mesh(seed_value: int, rings: int, material: Material) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.9
	noise.fractal_octaves = 3
	var segs := rings * 2
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for j in rings + 1:
		var lat := PI * float(j) / rings
		for i in segs + 1:
			var lon := TAU * float(i % segs) / segs
			var dir := Vector3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon))
			# Lumps and dents; a few flat sides where pieces have broken off
			var r := 1.0 + 0.3 * noise.get_noise_3dv(dir * 1.3) + 0.1 * noise.get_noise_3dv(dir * 4.0)
			r = minf(r, 1.12 - 0.25 * maxf(dir.dot(Vector3(0.6, 0.5, -0.62)), 0.0))
			verts.append(dir * r)
			uvs.append(Vector2(float(i) / segs * 4.0, float(j) / rings * 2.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := segs + 1
	for j in rings:
		for i in segs:
			for corner: int in [j * row + i, j * row + i + 1, (j + 1) * row + i + 1, j * row + i, (j + 1) * row + i + 1, (j + 1) * row + i]:
				st.set_uv(uvs[corner])
				st.add_vertex(verts[corner])
	st.generate_normals()
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, material)
	return mesh


func _stone() -> Material:
	return Mat.surface(4, Color(0.42, 0.38, 0.33), Color(0.2, 0.18, 0.17), 0.12, 0.95, &"rock", 6.0)


## The large asteroids the track winds around. They are obstacles.
func _boulders() -> void:
	if path == null:
		return
	var stone := _stone()
	for n in BOULDERS.size():
		var b: Array = BOULDERS[n]
		var s: float = float(b[0]) * path.length
		var radius: float = b[2]
		var frame := path.frame_at(s)
		var pos := path.pos_at(s) + frame.x * float(b[1]) * (radius + GAP) + Vector3(0, b[3], 0)
		boulders.append({"pos": pos, "radius": radius})
		var node := MeshInstance3D.new()
		node.mesh = rock_mesh(100 + n, 14, stone)
		node.transform = Transform3D(Basis.from_euler(Vector3(n * 0.7, n * 1.3, n * 0.4)).scaled(Vector3(radius, radius * 0.9, radius)), pos)
		add_child(node)
		add_obstacle(Vector2(pos.x, pos.z), Vector2(radius, radius) * 0.72, pos.y - radius * 0.72, pos.y + radius * 0.72)


## The pieces of the ring: thousands of rocks in a flat layer around and below the track.
func _ring_pieces() -> void:
	var stone := _stone()
	var ice := Mat.surface(4, Color(0.78, 0.76, 0.72), Color(0.5, 0.48, 0.46), 0.2, 0.7, &"rock", 3.0)
	for kind in 3:
		var list: Array[Transform3D] = []
		for i in 900:
			var x := rng.randf_range(-1100.0, 1100.0)
			var z := rng.randf_range(-1100.0, 1100.0)
			# Dense in the middle layer of the ring, thinner above and below
			var y := rng.randfn(0.0, 26.0) + 10.0
			var size := rng.randf_range(0.8, 3.5) * (1.0 if rng.randf() < 0.9 else 4.0)
			if path != null:
				var near := path.clearance(x, z)
				if near.x < 34.0 + size and absf(y - near.y) < 40.0 + size:
					continue
			if _inside_boulder(Vector3(x, y, z), size):
				continue
			list.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3(size, size * rng.randf_range(0.6, 1.0), size * rng.randf_range(0.7, 1.2))), Vector3(x, y, z)))
		ring_pieces += list.size()
		scatter(rock_mesh(7 + kind, 5, ice if kind == 2 else stone), list, [], false)


func _inside_boulder(pos: Vector3, margin: float) -> bool:
	for b in boulders:
		if pos.distance_to(b["pos"]) < float(b["radius"]) + margin:
			return true
	return false


# ---------------------------------------------------------------- Flying rocks

## Small asteroids on straight ways across the track. Each crosses the flight tube of the
## dragons, flies on, and comes again from the beginning.
func _flying_rocks() -> void:
	var count := def.rocks if def != null else 0
	if count <= 0 or path == null:
		return
	for i in count:
		# Spread along the lap, not in the first metres after the start
		var s := path.length * (0.04 + 0.94 * (float(i) + rng.randf_range(0.2, 0.8)) / count)
		var frame := path.frame_at(s)
		# Across the track, mostly level, a little up or down and a little along the track
		var across := (frame.x * (1.0 if rng.randf() < 0.5 else -1.0) + frame.y * rng.randf_range(-0.45, 0.45) - frame.z * rng.randf_range(-0.3, 0.3)).normalized()
		var through := path.point(s, Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-7.0, 7.0)))
		var size := 0 if i % 3 == 0 else (1 if i % 3 == 1 else 2)
		if i % 6 == 5:
			size = 0
		rocks.append({
			"from": through - across * LANE_HALF, "dir": across, "speed": rng.randf_range(16.0, 30.0) * (1.0 - 0.18 * size),
			"start": rng.randf(), "size": size, "gone": -1,
			"spin": Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0)),
		})
	# They glow a little, as if the sun caught them: so they can be seen coming in the dark.
	var hot := Mat.std(Color(0.6, 0.5, 0.42), 0.8, 0.0)
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.55, 0.25)
	hot.emission_energy_multiplier = 0.3
	_rock_mm = MultiMesh.new()
	_rock_mm.transform_format = MultiMesh.TRANSFORM_3D
	_rock_mm.mesh = rock_mesh(55, 6, hot)
	_rock_mm.instance_count = rocks.size()
	var node := MultiMeshInstance3D.new()
	node.name = "FlyingRocks"
	node.multimesh = _rock_mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-1500, -400, -1500), Vector3(3000, 800, 3000))
	add_child(node)
	_place_rocks()


## Which pass of its way a rock is on at a time (it counts up every time the rock begins again).
func rock_pass(index: int, time: float) -> int:
	var r: Dictionary = rocks[index]
	return int(floor(time * float(r["speed"]) / (LANE_HALF * 2.0) + float(r["start"])))


## Where a flying rock is at a time.
func rock_position(index: int, time: float) -> Vector3:
	var r: Dictionary = rocks[index]
	var along := fposmod(time * float(r["speed"]) / (LANE_HALF * 2.0) + float(r["start"]), 1.0)
	var from: Vector3 = r["from"]
	var dir: Vector3 = r["dir"]
	return from + dir * (along * LANE_HALF * 2.0)


## Is the rock whole at the moment (not broken by a hit during this pass)?
func rock_whole(index: int) -> bool:
	return int(rocks[index]["gone"]) != rock_pass(index, flight_time)


func _place_rocks() -> void:
	if _rock_mm == null:
		return
	for i in rocks.size():
		var r: Dictionary = rocks[i]
		var size: float = ROCK_RADIUS[int(r["size"])] if rock_whole(i) else 0.001
		var spin: Vector3 = r["spin"]
		_rock_mm.set_instance_transform(i, Transform3D(Basis.from_euler(spin * flight_time).scaled(Vector3.ONE * size), rock_position(i, flight_time)))


func tick(racers: Array[Racer], delta: float) -> void:
	flight_time += delta
	_place_rocks()
	var player_flies := false
	for racer in racers:
		if not is_instance_valid(racer) or not racer.active:
			continue
		player_flies = player_flies or racer.player >= 0
		for i in rocks.size():
			if not rock_whole(i):
				continue
			var size := int(rocks[i]["size"])
			var dist := rock_position(i, flight_time).distance_to(racer.position)
			if dist < float(ROCK_RADIUS[size]) + DRAGON_RADIUS:
				rocks[i]["gone"] = rock_pass(i, flight_time)
				hits += 1
				racer.hit_by_rock(float(ROCK_KEEP[size]), ROCK_TEXT[size])
				if racer.player >= 0:
					Sfx.play("rock_hit", -2.0 + size * 2.0, 1.25 - size * 0.25)
			elif racer.player >= 0 and dist < PASS_DISTANCE:
				# A rock rushes past: heard once per pass
				var key := "%d/%d" % [racer.get_instance_id(), i]
				var lap := rock_pass(i, flight_time)
				if int(_heard.get(key, -1)) != lap:
					_heard[key] = lap
					passes += 1
					Sfx.play("rock_pass", lerpf(-3.0, -14.0, dist / PASS_DISTANCE), 1.3 - size * 0.2)
	if player_flies:
		Sfx.set_ambience("space_hum", -17.0)
		# Now and then two pieces of the ring knock together somewhere: a distant zap
		_crackle -= delta
		if _crackle <= 0.0:
			_crackle = rng.randf_range(3.5, 8.0)
			Sfx.play("zap", rng.randf_range(-20.0, -12.0), rng.randf_range(0.7, 1.3))


# ---------------------------------------------------------------- Life

## Small moons circle around the large asteroids; probes of the race watch from above.
func _life() -> void:
	begin_life()
	var moon := {"size": Vector2(0.8, 2.2), "tints": [Color(0.55, 0.5, 0.45), Color(0.75, 0.72, 0.68), Color(0.4, 0.36, 0.33)], "spread": 0.25}
	for b in boulders:
		var radius: float = b["radius"]
		var options := moon.duplicate()
		options["height"] = radius * 0.5
		life.circle(&"rock", b["pos"], radius * 1.25, 9, 7.0, options)
	var probe := {"size": Vector2(1.6, 2.4), "tints": [Color(0.8, 0.82, 0.86), Color(0.9, 0.75, 0.4)], "glow": 0.2, "height": 30.0}
	life.circle(&"drone", Vector3(0, 190, 0), 260.0, 8, 12.0, probe)
	life.circle(&"drone", Vector3(-150, 210, -120), 180.0, 6, 12.0, probe)
	life.commit()


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(1.0, 0.8, 0.45), 4.5, 27.0, 0.6, -3.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# A ring of pale gold metal with warm lights
		_gate_proto = ring_gate(radius, Mat.std(Color(0.75, 0.62, 0.38), 0.3, 0.8), Mat.glow(Color(1.0, 0.85, 0.5), 5.0, true), Vector2(1.4, 1.7), 14)
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(1.0, 0.88, 0.6))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# A crystal of ice from the ring that shines from within
		_treat_proto = Node3D.new()
		var k := MeshKit.new()
		k.spike(Vector3(0, -2.6, 0), Vector3(0, 0, 0), Vector3(0, 2.6, 0), Vector2(1.5, 1.5), 6, Vector3.BACK)
		k.spike(Vector3(-2.0, -0.4, 0), Vector3(0, 0, 0), Vector3(2.0, 0.4, 0), Vector2(0.9, 0.9), 5, Vector3.UP)
		k.attach(_treat_proto, Mat.glow(Color(0.65, 0.95, 1.0), 2.4), false)
		var halo := MeshKit.new()
		halo.sphere(Vector3.ZERO, Vector3.ONE * 4.6, 8, 14)
		halo.attach(_treat_proto, Mat.halo(Color(0.6, 0.9, 1.0, 0.2), 1.0), false)
	return _treat_proto.duplicate()
