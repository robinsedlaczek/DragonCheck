extends WorldBase
## World 4 - New Year's Eve: clear starry night over wintry fields. Colorful fireworks
## rise everywhere. In the east lies a farm with a pasture full of cows, in the
## west a village with lit windows.

const PASTURE := Vector3(300, 0, 0)
const VILLAGE := Vector3(-300, 0, 0)

var _noise := FastNoiseLite.new()
var _window: StandardMaterial3D


func build() -> void:
	rng.seed = 3112
	wind_color = Color(0.75, 0.88, 1.0)
	# Next ring: sparkler sparkle
	highlight_a = Color(1.0, 0.9, 0.5)
	highlight_b = Color(1.0, 0.4, 0.8)
	highlight_style = 3
	floor_margin = 9.0
	ceiling = 420.0
	_noise.seed = 31
	_noise.frequency = 0.0016
	_noise.fractal_octaves = 3

	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.005, 0.01, 0.04), "horizon_color": Color(0.05, 0.08, 0.17),
			"ground_color": Color(0.02, 0.03, 0.05), "sun_color": Color(0.9, 0.93, 1.0),
			"sun_size": 0.035, "sun_glow": 0.35, "cloud_cover": 0.0, "star_amount": 2.4,
			"nebula_amount": 0.12, "nebula_a": Color(0.15, 0.2, 0.5), "nebula_b": Color(0.1, 0.25, 0.4),
		},
		# The "sun" here is the full moon.
		"sun_dir": Vector3(0.45, 0.55, -0.5), "sun_color": Color(0.62, 0.72, 1.0), "sun_energy": 1.25,
		"ambient": 5.0, "fog_color": Color(0.06, 0.09, 0.2), "fog_density": 0.00035, "aerial": 0.1,
		"volumetric": 0.0, "glow": 1.1, "exposure": 1.15, "shadow_distance": 500.0,
	})
	_window = Mat.glow(Color(1.0, 0.78, 0.4), 3.0, true)

	build_terrain(4600.0, 150, Mat.detail(Mat.shader("fields", {"brightness": 0.9}), &"grass", 3.0, 0.8))
	_village()
	_farm_and_pasture()
	_woods()
	_fireworks()
	_life()


func height_at(x: float, z: float) -> float:
	var h := 10.0 + _noise.get_noise_2d(x, z) * 13.0
	# Village and pasture lie on flat areas
	for c: Vector3 in [PASTURE, VILLAGE]:
		h = lerpf(h, 9.0, smoothstep(190.0, 110.0, Vector2(x - c.x, z - c.z).length()))
	return h


# ---------------------------------------------------------------- Village

func _house(walls: MeshKit, roofs: MeshKit, lights: MeshKit, pos: Vector3, b: Basis, w: float, h: float, d: float) -> void:
	walls.box(pos + Vector3(0, h * 0.5 - 0.5, 0), Vector3(w, h + 1.0, d), b, 1.0)
	roofs.gable(pos + Vector3(0, h, 0), Vector3(w, w * 0.6, d), b, 0.7)
	# Lit windows on the long sides
	for s: float in [-1.0, 1.0]:
		for i in int(d / 3.5):
			if rng.randf() < 0.3:
				continue
			var off := -d * 0.5 + 2.0 + i * 3.5
			lights.box(pos + Vector3(0, h * 0.5, 0) + b.x * (s * (w * 0.5 + 0.05)) + b.z * off, Vector3(0.12, 1.5, 1.3), b)


func _village() -> void:
	var walls := MeshKit.new()
	var roofs := MeshKit.new()
	var lights := MeshKit.new()
	var stone := MeshKit.new()
	for i in 34:
		var a := rng.randf() * TAU
		var r := rng.randf_range(28.0, 115.0)
		var p := VILLAGE + Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = height_at(p.x, p.z)
		_house(walls, roofs, lights, p, Basis(Vector3.UP, rng.randf() * TAU),
				rng.randf_range(7.0, 10.0), rng.randf_range(4.5, 7.0), rng.randf_range(9.0, 14.0))
	# Church with tower and glowing clock
	var c := VILLAGE + Vector3(0, height_at(VILLAGE.x, VILLAGE.z), 0)
	stone.box(c + Vector3(0, 6, 8), Vector3(12, 14, 24), Basis.IDENTITY, 1.0)
	roofs.gable(c + Vector3(0, 13, 8), Vector3(12, 8, 24), Basis.IDENTITY, 0.6)
	stone.box(c + Vector3(0, 15, -8), Vector3(8, 32, 8), Basis.IDENTITY, 1.0)
	roofs.cylinder(c + Vector3(0, 31, -8), c + Vector3(0, 47, -8), 6.2, 0.1, 4)
	for s: float in [-1.0, 1.0]:
		lights.cylinder(c + Vector3(s * 4.02, 25, -8), c + Vector3(s * 4.12, 25, -8), 1.5, 1.5, 12)
		lights.cylinder(c + Vector3(0, 25, -8 + s * 4.02), c + Vector3(0, 25, -8 + s * 4.12), 1.5, 1.5, 12)
	add_obstacle(Vector2(c.x, c.z - 8), Vector2(5, 5), 0.0, 48.0)
	walls.attach(self, Mat.surface(5, Color(0.5, 0.48, 0.44), Color(0.12, 0.08, 0.06), 0.9, 0.85, &"plaster", 2.0))
	roofs.attach(self, Mat.surface(3, Color(0.25, 0.1, 0.08), Color(0.16, 0.07, 0.06), 0.7, 0.85, &"roof", 2.2))
	stone.attach(self, Mat.surface(1, Color(0.4, 0.4, 0.42), Color(0.28, 0.28, 0.3), 0.5, 0.85, &"masonry", 2.0))
	lights.attach(self, _window, false)
	# Decorated tree on the village square
	var tree := MeshInstance3D.new()
	tree.mesh = pine_mesh()
	tree.position = c + Vector3(22, 0, 26)
	tree.scale = Vector3.ONE * 2.6
	add_child(tree)
	var balls := MeshKit.new()
	for i in 46:
		var t := rng.randf()
		var a := rng.randf() * TAU
		var rad := (1.0 - t) * 7.4 + 0.3
		balls.sphere(tree.position + Vector3(cos(a) * rad, 6.0 + t * 24.0, sin(a) * rad), Vector3.ONE * 0.5, 4, 6)
	balls.attach(self, Mat.glow(Color(1.0, 0.85, 0.4), 5.0, true), false)
	# Street lamps
	var lamps := MeshKit.new()
	var posts := MeshKit.new()
	for i in 16:
		var a := TAU * i / 16.0
		var p := VILLAGE + Vector3(cos(a) * 70.0, 0, sin(a) * 70.0)
		p.y = height_at(p.x, p.z)
		posts.cylinder(p, p + Vector3(0, 5.5, 0), 0.15, 0.12, 5)
		lamps.sphere(p + Vector3(0, 5.8, 0), Vector3.ONE * 0.55, 4, 6)
	posts.attach(self, Mat.std(Color(0.1, 0.1, 0.11), 0.6))
	lamps.attach(self, Mat.glow(Color(1.0, 0.75, 0.45), 6.0, true), false)


# ---------------------------------------------------------------- Farm and pasture

func _farm_and_pasture() -> void:
	var ground := height_at(PASTURE.x, PASTURE.z)
	var walls := MeshKit.new()
	var roofs := MeshKit.new()
	var lights := MeshKit.new()
	var wood := MeshKit.new()
	var farm := PASTURE + Vector3(-95, ground, -70)
	_house(walls, roofs, lights, farm, Basis(Vector3.UP, 0.3), 10.0, 6.0, 16.0)
	# Barn
	wood.box(farm + Vector3(34, 5.0, 6), Vector3(16, 11, 28), Basis(Vector3.UP, -0.2), 1.0)
	roofs.gable(farm + Vector3(34, 10.5, 6), Vector3(16, 8, 28), Basis(Vector3.UP, -0.2), 1.0)
	# Pasture fence with lanterns
	var half := Vector2(78, 58)
	var lamps := MeshKit.new()
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for side in 4:
		var a: Vector2 = corners[side] * half
		var b: Vector2 = corners[(side + 1) % 4] * half
		var n := int(a.distance_to(b) / 6.0)
		for i in n:
			var p2 := a.lerp(b, float(i) / n)
			var q2 := a.lerp(b, float(i + 1) / n)
			var p := PASTURE + Vector3(p2.x, ground, p2.y)
			var q := PASTURE + Vector3(q2.x, ground, q2.y)
			wood.box(p + Vector3(0, 1.0, 0), Vector3(0.35, 2.4, 0.35))
			var dir := q - p
			var bb := Basis.looking_at(dir.normalized(), Vector3.UP)
			for hgt: float in [0.9, 1.7]:
				wood.box((p + q) * 0.5 + Vector3(0, hgt, 0), Vector3(0.16, 0.28, dir.length()), bb)
			if i % 4 == 0:
				lamps.sphere(p + Vector3(0, 2.8, 0), Vector3.ONE * 0.5, 4, 6)
	# Hay rack and water trough
	wood.box(PASTURE + Vector3(20, ground + 1.0, -30), Vector3(7, 0.4, 2.6))
	for s: float in [-1.0, 1.0]:
		wood.box(PASTURE + Vector3(20 + s * 3.2, ground + 0.5, -30), Vector3(0.4, 1.0, 2.6))
	var hay := MeshKit.new()
	hay.sphere(PASTURE + Vector3(20, ground + 1.6, -30), Vector3(3.2, 1.0, 1.1), 5, 10)
	for i in 4:
		var hp := PASTURE + Vector3(-50 + i * 4.2, ground + 1.5, 40)
		hay.cylinder(hp + Vector3(0, 0, -1.6), hp + Vector3(0, 0, 1.6), 1.6, 1.6, 12)
	hay.attach(self, Mat.surface(6, Color(0.7, 0.58, 0.28), Color(0.5, 0.38, 0.16), 0.5, 0.85, &"thatch", 3.0))
	walls.attach(self, Mat.surface(5, Color(0.52, 0.5, 0.46), Color(0.12, 0.08, 0.06), 0.9, 0.85, &"plaster", 2.0))
	roofs.attach(self, Mat.surface(3, Color(0.25, 0.1, 0.08), Color(0.16, 0.07, 0.06), 0.7, 0.85, &"roof", 2.2))
	wood.attach(self, Mat.surface(2, Color(0.4, 0.27, 0.16), Color(0.25, 0.16, 0.09), 0.6, 0.85, &"planks", 1.5))
	lights.attach(self, _window, false)
	lamps.attach(self, Mat.glow(Color(1.0, 0.8, 0.5), 6.0, true), false)
	# A few real light sources so that the cows are easy to see
	for p2: Vector2 in [Vector2(-40, -25), Vector2(40, -25), Vector2(-40, 25), Vector2(40, 25), Vector2(0, 0)]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.82, 0.55)
		lamp.light_energy = 6.0
		lamp.omni_range = 60.0
		lamp.position = PASTURE + Vector3(p2.x, ground + 14.0, p2.y)
		add_child(lamp)

	# Various cows: black pied, brown and white, light, Highland cattle, black
	var breeds := [
		{"a": Color(0.95, 0.94, 0.9), "b": Color(0.05, 0.05, 0.05), "patches": 0.5, "horns": 0.5, "shaggy": false},
		{"a": Color(0.95, 0.92, 0.86), "b": Color(0.5, 0.25, 0.1), "patches": 0.62, "horns": 0.6, "shaggy": false},
		{"a": Color(0.9, 0.86, 0.76), "b": Color(0.82, 0.76, 0.64), "patches": 0.5, "horns": 0.0, "shaggy": false},
		{"a": Color(0.72, 0.4, 0.14), "b": Color(0.6, 0.3, 0.1), "patches": 0.5, "horns": 2.0, "shaggy": true},
		{"a": Color(0.07, 0.06, 0.06), "b": Color(0.12, 0.1, 0.09), "patches": 0.5, "horns": 0.0, "shaggy": false},
	]
	for i in 16:
		var p := PASTURE + Vector3(rng.randf_range(-68, 68), ground, rng.randf_range(-50, 50))
		_cow(p, rng.randf() * TAU, breeds[i % breeds.size()], rng.randf_range(1.5, 2.0), rng.randf() < 0.45, float(i))


## Builds a cow. grazing: head at the ground.
func _cow(pos: Vector3, yaw: float, breed: Dictionary, size: float, grazing: bool, seed_value: float) -> void:
	var node := Node3D.new()
	node.position = pos
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	add_child(node)
	var k := MeshKit.new()
	var shag := 1.18 if breed["shaggy"] else 1.0
	# Body (facing -z)
	k.sphere(Vector3(0, 1.3, 0), Vector3(0.58 * shag, 0.6 * shag, 1.2), 7, 12)
	k.sphere(Vector3(0, 1.42, -0.75), Vector3(0.46 * shag, 0.5 * shag, 0.55), 6, 10)
	# Neck and head
	var head := Vector3(0, 0.45, -1.75) if grazing else Vector3(0, 1.75, -1.7)
	var neck := MeshKit.smooth_path(
			PackedVector3Array([Vector3(0, 1.45, -0.95), (Vector3(0, 1.45, -0.95) + head) * 0.5 + Vector3(0, 0.1, -0.15), head]),
			PackedVector2Array([Vector2(0.3, 0.36), Vector2(0.24, 0.28), Vector2(0.2, 0.22)]), 4)
	k.loft(neck[0], neck[1], 8, Vector3.BACK)
	var snout := head + (Vector3(0, -0.28, -0.3) if grazing else Vector3(0, -0.2, -0.45))
	k.sphere((head + snout) * 0.5, Vector3(0.24 * shag, 0.26, 0.42), 6, 8)
	for s: float in [-1.0, 1.0]:
		k.sphere(head + Vector3(s * 0.3, 0.12, 0.05), Vector3(0.16, 0.08, 0.1), 4, 6)
		# Legs
		for z: float in [-0.75, 0.8]:
			k.cylinder(Vector3(s * 0.32, 1.0, z), Vector3(s * 0.32, 0.0, z), 0.15, 0.1, 6)
	k.cylinder(Vector3(0, 1.6, 1.15), Vector3(0, 0.55, 1.35), 0.05, 0.04, 5)
	var mi := k.attach(node, Mat.shader("cow", {
		"color_a": breed["a"], "color_b": breed["b"], "patches": breed["patches"], "seed": seed_value,
	}))
	mi.name = "Fell"
	var extra := MeshKit.new()
	extra.sphere(snout + Vector3(0, 0, -0.2), Vector3(0.2, 0.17, 0.16), 4, 6)
	extra.sphere(Vector3(0, 0.82, 0.5), Vector3(0.26, 0.2, 0.3), 4, 6)
	extra.attach(node, Mat.glow(Color(0.86, 0.6, 0.58), 0.15))
	var horn: float = breed["horns"]
	if horn > 0.0:
		var hk := MeshKit.new()
		for s: float in [-1.0, 1.0]:
			hk.spike(head + Vector3(s * 0.18, 0.2, 0.05), head + Vector3(s * (0.3 + 0.35 * horn), 0.3, 0.0),
					head + Vector3(s * (0.36 + 0.5 * horn), 0.5 + 0.2 * horn, -0.12), Vector2(0.07, 0.07), 5)
		hk.attach(node, Mat.glow(Color(0.9, 0.86, 0.75), 0.15))


func _woods() -> void:
	var list: Array[Transform3D] = []
	for i in 2600:
		var x := rng.randf_range(-1700.0, 1700.0)
		var z := rng.randf_range(-1400.0, 1400.0)
		# Forest only in contiguous patches, not in the village and not on the pasture
		if _noise.get_noise_2d(x * 3.0 + 500.0, z * 3.0) < 0.18:
			continue
		if Vector2(x - PASTURE.x, z - PASTURE.z).length() < 150.0 or Vector2(x - VILLAGE.x, z - VILLAGE.z).length() < 150.0:
			continue
		var s := rng.randf_range(1.0, 2.0)
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)),
				Vector3(x, height_at(x, z), z)))
	scatter(pine_mesh(Color(0.03, 0.1, 0.05), Color(0.08, 0.17, 0.08)), list)


# ---------------------------------------------------------------- Fireworks

func _fireworks() -> void:
	var quad := MeshKit.new()
	quad.color = Color.WHITE
	quad.face(Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(0, 0.5, 0))
	var mesh := quad.commit(Mat.shader("fireworks"))
	var colors := [Color(1.0, 0.2, 0.2), Color(0.3, 1.0, 0.35), Color(0.35, 0.55, 1.0), Color(1.0, 0.85, 0.25),
			Color(1.0, 0.35, 0.9), Color(0.3, 1.0, 1.0), Color(1.0, 0.55, 0.15), Color(0.85, 0.85, 1.0)]
	var bursts := 80
	var sparks := 84
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = bursts * sparks
	var idx := 0
	for b in bursts:
		# Most rockets rise above village and farm, the rest above the fields.
		var centre: Vector3
		var pick := rng.randf()
		if pick < 0.3:
			centre = VILLAGE + Vector3(rng.randf_range(-170, 170), 0, rng.randf_range(-170, 170))
		elif pick < 0.5:
			centre = PASTURE + Vector3(rng.randf_range(-220, 220), 0, rng.randf_range(-220, 220))
		else:
			centre = Vector3(rng.randf_range(-900, 900), 0, rng.randf_range(-600, 600))
		centre.y = height_at(centre.x, centre.z) + rng.randf_range(70.0, 190.0)
		var col: Color = colors[rng.randi() % colors.size()]
		var second: Color = colors[rng.randi() % colors.size()]
		var period := rng.randf_range(3.0, 6.5) / 8.0
		var phase := rng.randf()
		var strength := rng.randf_range(0.7, 1.3)
		for s in sparks:
			# direction distributed evenly on a sphere
			var z := rng.randf_range(-1.0, 1.0)
			var a := rng.randf() * TAU
			var r := sqrt(1.0 - z * z)
			var dir := Vector3(r * cos(a), z, r * sin(a)) * strength * rng.randf_range(0.82, 1.0)
			mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, centre))
			var c := col if s % 3 != 0 else second
			mm.set_instance_color(idx, Color(c.r, c.g, c.b, period))
			mm.set_instance_custom_data(idx, Color(dir.x, dir.y, dir.z, phase))
			idx += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-2500, -100, -2500), Vector3(5000, 800, 5000))
	add_child(mmi)


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(1.0, 0.8, 0.45), 5.0, 26.0, 0.5, -3.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# Dark ring with a string of lights
		_gate_proto = ring_gate(radius, Mat.std(Color(0.1, 0.09, 0.09), 0.6, 0.3), Mat.glow(Color(1.0, 0.8, 0.4), 5.0, true), Vector2(1.0, 1.2), 20)
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(1.0, 0.85, 0.45))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Cinnamon star: golden star with a glow
		_treat_proto = Node3D.new()
		var k := MeshKit.new()
		k.smooth = false
		var pts: Array[Vector3] = []
		for i in 10:
			var a := TAU * i / 10.0 + PI * 0.5
			var r := 2.6 if i % 2 == 0 else 1.15
			pts.append(Vector3(cos(a) * r, sin(a) * r, 0))
		for i in 10:
			var p := pts[i]
			var q := pts[(i + 1) % 10]
			for z: float in [-0.45, 0.45]:
				k.tri_out(Vector3(0, 0, z * 1.6), p + Vector3(0, 0, z), q + Vector3(0, 0, z), Vector3(0, 0, z))
			k.quad_out(p + Vector3(0, 0, -0.45), p + Vector3(0, 0, 0.45), q + Vector3(0, 0, 0.45), q + Vector3(0, 0, -0.45), (p + q))
		k.attach(_treat_proto, Mat.glow(Color(1.0, 0.8, 0.3), 2.6), false)
		var halo := MeshKit.new()
		halo.sphere(Vector3.ZERO, Vector3.ONE * 4.6, 8, 14)
		halo.attach(_treat_proto, Mat.halo(Color(1.0, 0.85, 0.4, 0.16), 1.0), false)
	return _treat_proto.duplicate()


# ---------------------------------------------------------------- Life

## Villagers with lanterns, a horse sleigh and cars with their headlights on the country road,
## people at the farm, owls around the church tower and bats over the pasture.
func _life() -> void:
	begin_life(0.3)
	var coats := [Color(0.5, 0.2, 0.2), Color(0.25, 0.35, 0.55), Color(0.6, 0.55, 0.45), Color(0.3, 0.45, 0.3), Color(0.55, 0.4, 0.6)]
	var folk := {"back": true, "side": 1.0, "spread": 1.2, "size": Vector2(1.6, 1.9), "tints": coats}
	var ground := height_at(VILLAGE.x, VILLAGE.z) + 0.15
	# From the church to the ring of street lamps, in all directions
	for i in 8:
		var dir := Vector3(cos(i * TAU / 8.0 + 0.2), 0, sin(i * TAU / 8.0 + 0.2))
		var from := VILLAGE + dir * 12.0
		var to := VILLAGE + dir * 96.0
		life.lane(&"lantern", Vector3(from.x, ground, from.z), Vector3(to.x, ground, to.z), 7, 1.3, folk)
	# The country road from the village to the farm
	var a := Vector2(VILLAGE.x + 100.0, VILLAGE.z)
	var b := Vector2(PASTURE.x - 100.0, PASTURE.z)
	ground_lane(&"lantern", a, b, 16, 1.3, folk, 0.2)
	ground_lane(&"sleigh", a, b, 4, 4.5, {"back": true, "side": 3.0, "size": Vector2(1.4, 1.6),
			"tints": [Color(0.7, 0.12, 0.1), Color(0.15, 0.4, 0.2)]}, 0.2)
	ground_lane(&"car", a, b, 6, 9.0, {"back": true, "side": 6.5, "size": Vector2(1.4, 1.6),
			"tints": [Color(0.5, 0.5, 0.55), Color(0.45, 0.1, 0.1), Color(0.15, 0.2, 0.4)]}, 0.2)
	# People who watch the fireworks from the edge of the pasture
	var farm := height_at(PASTURE.x, PASTURE.z) + 0.15
	for z: float in [-95.0, 95.0]:
		life.lane(&"lantern", Vector3(PASTURE.x - 90.0, farm, PASTURE.z + z), Vector3(PASTURE.x + 90.0, farm, PASTURE.z + z), 9, 1.1, folk)
	# Owls and bats
	life.circle(&"bird", VILLAGE + Vector3(0, 52, -8), 26.0, 5, 7.0, {"size": Vector2(2.6, 3.2), "tints": [Color(0.6, 0.5, 0.38), Color(0.8, 0.78, 0.7)]})
	var bat := {"size": Vector2(2.0, 2.8), "tints": [Color(0.2, 0.18, 0.22)], "height": 16.0}
	life.circle(&"bat", PASTURE + Vector3(0, 34, 0), 60.0, 22, 11.0, bat)
	life.circle(&"bat", VILLAGE + Vector3(40, 30, 50), 45.0, 14, 11.0, bat)
	life.circle(&"bat", Vector3(0, 40, 0), 70.0, 16, 11.0, bat)
	life.commit()
