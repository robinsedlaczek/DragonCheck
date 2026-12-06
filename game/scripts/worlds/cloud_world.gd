extends WorldBase
## World 6 - cloud realm: islands float high above a sea of clouds, in the middle stands a
## crystal castle. Rainbows span the track, balloons drift past.

var _noise := FastNoiseLite.new()
var _puffs := FastNoiseLite.new()


func build() -> void:
	rng.seed = 2468
	wind_color = Color(1.0, 1.0, 1.0)
	# Next ring: rainbow
	highlight_a = Color(1.0, 1.0, 1.0)
	highlight_b = Color(1.0, 0.7, 0.9)
	highlight_style = 2
	floor_margin = 10.0
	ceiling = 520.0
	_noise.seed = 5
	_noise.frequency = 0.0028
	_noise.fractal_octaves = 3
	_puffs.seed = 9
	_puffs.frequency = 0.0045

	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.08, 0.3, 0.9), "horizon_color": Color(0.8, 0.86, 1.0),
			"ground_color": Color(0.88, 0.9, 0.97), "sun_color": Color(1.0, 0.95, 0.85),
			"cloud_cover": 0.3, "cloud_shade": Color(0.62, 0.64, 0.88),
		},
		# A clear day above the clouds: hardly any fog, no haze, a strong sun and little light
		# from all sides, so that islands, castle and rings stand out (version 1.18).
		"sun_dir": Vector3(0.35, 0.75, -0.4), "sun_color": Color(1.0, 0.96, 0.9), "sun_energy": 2.3,
		"ambient": 0.85, "fog_color": Color(0.84, 0.9, 1.0), "fog_density": 0.00008, "aerial": 0.15,
		"volumetric": 0.0, "glow": 0.3, "shadow_distance": 900.0,
	})
	build_terrain(5200.0, 190, Mat.shader("cloudsea"))
	_islands_and_castle()
	_rainbows()
	_balloons()
	_life()


func height_at(x: float, z: float) -> float:
	var puff := maxf(_puffs.get_noise_2d(x, z), 0.0)
	return minf(24.0 + _noise.get_noise_2d(x, z) * 20.0 + puff * puff * 150.0, 88.0)


func _islands_and_castle() -> void:
	var grass := MeshKit.new()
	var rock := MeshKit.new()
	var crystal := MeshKit.new()
	var trees: Array[Transform3D] = []
	# Castle island in the middle of the cloverleaf
	var centre := Vector3(0, 118, 0)
	add_island(centre, 34.0, grass, rock)
	var white := MeshKit.new()
	var roofs := MeshKit.new()
	var spots := [[0, 0, 7.0, 56.0], [14, 8, 4.5, 34.0], [-13, 10, 4.5, 30.0], [10, -14, 4.0, 38.0], [-11, -12, 4.0, 26.0]]
	for t: Array in spots:
		var base := centre + Vector3(t[0], 4.0, t[1])
		var r: float = t[2]
		var h: float = t[3]
		white.cylinder(base, base + Vector3(0, h, 0), r * 1.08, r, 14)
		white.cylinder(base + Vector3(0, h - 2.5, 0), base + Vector3(0, h + 1.0, 0), r * 1.25, r * 1.25, 14)
		roofs.cylinder(base + Vector3(0, h + 1.0, 0), base + Vector3(0, h + 1.0 + r * 2.6, 0), r * 1.35, 0.1, 14)
		crystal.spike(base + Vector3(0, h + r * 2.4, 0), base + Vector3(0, h + r * 3.6, 0), base + Vector3(0, h + r * 5.0, 0), Vector2(0.7, 0.7), 5)
	white.box(centre + Vector3(0, 9, 0), Vector3(34, 10, 30))
	white.attach(self, Mat.surface(1, Color(0.97, 0.96, 0.98), Color(0.86, 0.86, 0.94), 0.5, 0.6, &"ashlar", 1.5))
	roofs.attach(self, Mat.std(Color(0.95, 0.45, 0.7), 0.4, 0.2))
	add_obstacle(Vector2(0, 0), Vector2(12, 12), centre.y, centre.y + 86.0)

	# Floating islands all around
	var placed := 0
	var attempts := 0
	while placed < 15 and attempts < 200:
		attempts += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(130.0, 560.0)
		var size := rng.randf_range(24.0, 56.0)
		var c := Vector3(cos(a) * d, rng.randf_range(105.0, 270.0), sin(a) * d)
		var cl := path.clearance(c.x, c.z)
		if cl.x < size + 55.0:
			continue
		placed += 1
		add_island(c, size, grass, rock)
		for j in int(size / 7.0):
			var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf() * size * 0.7
			var s := rng.randf_range(0.9, 1.5)
			trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), c + Vector3(p.x, size * 0.12, p.y)))
		if placed % 3 == 0:
			var edge := c + Vector3(size * 0.82, 0, size * 0.2)
			add_beam(edge, Vector3(edge.x, 30.0, edge.z), 2.6, Color(0.85, 0.95, 1.0), 0.9)
		if placed % 2 == 0:
			# Glowing crystals
			for j in 3:
				var p := c + Vector3(rng.randf_range(-0.4, 0.4) * size, size * 0.1, rng.randf_range(-0.4, 0.4) * size)
				var hgt := rng.randf_range(6.0, 14.0)
				crystal.spike(p, p + Vector3(rng.randf_range(-1, 1), hgt * 0.5, rng.randf_range(-1, 1)), p + Vector3(0, hgt, 0), Vector2(1.6, 1.6), 5)
	grass.attach(self, Mat.surface(0, Color(0.3, 0.62, 0.22), Color(0.5, 0.75, 0.3), 0.08, 0.9, &"grass", 2.0))
	rock.attach(self, Mat.surface(4, Color(0.72, 0.68, 0.76), Color(0.5, 0.46, 0.58), 0.12, 0.85, &"rock", 4.0))
	crystal.attach(self, Mat.glow(Color(0.45, 0.95, 1.0), 2.6), false)
	scatter(round_tree_mesh(Color(0.2, 0.5, 0.2), Color(0.95, 0.6, 0.75)), trees)


## Rainbow as a flat ribbon in a vertical plane.
func _rainbow(center: Vector3, yaw: float, radius: float, width: float) -> void:
	var k := MeshKit.new()
	var b := Basis(Vector3.UP, yaw)
	var n := 40
	for i in n:
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		var d0 := b.x * cos(a0) + Vector3.UP * sin(a0)
		var d1 := b.x * cos(a1) + Vector3.UP * sin(a1)
		k.quad(center + d0 * (radius - width * 0.5), center + d0 * (radius + width * 0.5),
				center + d1 * (radius + width * 0.5), center + d1 * (radius - width * 0.5),
				Vector2(0, float(i) / n), Vector2(1, float(i) / n), Vector2(1, float(i + 1) / n), Vector2(0, float(i + 1) / n))
	k.attach(self, Mat.shader("rainbow"), false)


func _rainbows() -> void:
	_rainbow(Vector3(0, 30, 0), 0.4, 330.0, 34.0)
	_rainbow(Vector3(180, 30, -260), 1.9, 190.0, 24.0)
	_rainbow(Vector3(-300, 30, 120), -0.6, 210.0, 26.0)
	_rainbow(Vector3(120, 30, 330), 2.6, 170.0, 22.0)
	_rainbow(Vector3(-520, 30, -420), 0.9, 260.0, 30.0)


func _balloons() -> void:
	var palettes := [
		[Color(0.95, 0.2, 0.25), Color(1.0, 0.9, 0.3), Color(0.2, 0.5, 0.95)],
		[Color(0.2, 0.75, 0.4), Color(1.0, 1.0, 1.0), Color(0.95, 0.5, 0.15)],
		[Color(0.7, 0.3, 0.9), Color(1.0, 0.7, 0.85), Color(0.3, 0.85, 0.95)],
	]
	var baskets := MeshKit.new()
	var placed := 0
	var attempts := 0
	while placed < 7 and attempts < 100:
		attempts += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(150.0, 520.0)
		var c := Vector3(cos(a) * d, rng.randf_range(130.0, 280.0), sin(a) * d)
		if path.clearance(c.x, c.z).x < 60.0:
			continue
		var colors: Array = palettes[placed % palettes.size()]
		placed += 1
		var k := MeshKit.new()
		k.sphere(c, Vector3(10, 12, 10), 10, 18)
		k.cylinder(c + Vector3(0, -15, 0), c + Vector3(0, -9, 0), 2.2, 6.5, 12, false)
		k.attach(self, Mat.shader("ball", {"color_a": colors[0], "color_b": colors[1], "color_c": colors[2], "stripes": 12.0}))
		baskets.box(c + Vector3(0, -19, 0), Vector3(3.2, 2.6, 3.2))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				baskets.cylinder(c + Vector3(sx * 1.5, -17.8, sz * 1.5), c + Vector3(sx * 2.0, -14.5, sz * 2.0), 0.07, 0.07, 4)
		add_obstacle(Vector2(c.x, c.z), Vector2(9, 9), c.y - 20.0, c.y + 12.0)
	baskets.attach(self, Mat.surface(2, Color(0.5, 0.34, 0.18), Color(0.34, 0.22, 0.12), 2.0, 0.85, &"planks", 1.0))


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(1.0, 0.75, 0.9), 3.5, 28.0, 0.6, -3.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# Pink ring with yellow lights and a turquoise outer ring - stands out well against the white of the clouds
		_gate_proto = ring_gate(radius, Mat.std(Color(0.95, 0.3, 0.6), 0.35, 0.2), Mat.glow(Color(1.0, 0.95, 0.5), 3.5), Vector2(1.3, 1.6), 12)
		var k := MeshKit.new()
		k.torus(Vector3.ZERO, Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP), radius + 4.4, Vector2(0.3, 0.3), 44, 5)
		k.attach(_gate_proto, Mat.glow(Color(0.45, 0.95, 1.0), 3.0, true), false)
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(1.0, 0.6, 0.85))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Cotton candy on a stick
		_treat_proto = Node3D.new()
		var fluff := MeshKit.new()
		fluff.sphere(Vector3(0, 1.0, 0), Vector3(1.9, 2.1, 1.9), 7, 12)
		fluff.sphere(Vector3(0.9, 1.9, 0.3), Vector3(1.2, 1.2, 1.2), 5, 9)
		fluff.sphere(Vector3(-0.8, 0.4, -0.5), Vector3(1.3, 1.2, 1.3), 5, 9)
		fluff.attach(_treat_proto, Mat.glow(Color(1.0, 0.55, 0.8), 1.3), false)
		var stick := MeshKit.new()
		stick.cylinder(Vector3(0, -3.2, 0), Vector3(0, 0.2, 0), 0.14, 0.14, 6)
		stick.attach(_treat_proto, Mat.glow(Color(1.0, 0.98, 0.9), 0.6), false)
		var halo := MeshKit.new()
		halo.sphere(Vector3(0, 0.5, 0), Vector3.ONE * 4.6, 8, 14)
		halo.attach(_treat_proto, Mat.halo(Color(1.0, 0.6, 0.85, 0.18), 1.0), false)
	return _treat_proto.duplicate()


# ---------------------------------------------------------------- Life

## Winged unicorns around the crystal castle and the islands, flocks of white birds and small
## airships that cross the realm.
func _life() -> void:
	begin_life()
	var coat := [Color(1.0, 1.0, 1.0), Color(1.0, 0.9, 0.95), Color(0.9, 0.95, 1.0), Color(1.0, 0.97, 0.85)]
	var unicorn := {"size": Vector2(3.0, 4.0), "tints": coat, "height": 30.0, "spread": 0.2}
	life.circle(&"unicorn", Vector3(0, 205, 0), 62.0, 7, 13.0, unicorn)
	life.circle(&"unicorn", Vector3(0, 150, 0), 330.0, 10, 14.0, unicorn)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		life.circle(&"unicorn", Vector3(cos(a) * 190.0, 170, sin(a) * 190.0), 55.0, 5, 13.0, unicorn)
	# White birds in flocks, cranes high above
	var white := {"size": Vector2(1.8, 2.4), "tints": [Color(1, 1, 1), Color(0.92, 0.95, 1.0)], "height": 16.0}
	for i in 7:
		var a := TAU * i / 7.0
		var r := 150.0 + (i % 3) * 90.0
		life.circle(&"bird", Vector3(cos(a) * r, 120.0 + (i % 4) * 28.0, sin(a) * r), 45.0, 14, 11.0, white)
	life.circle(&"bird", Vector3(0, 290, 0), 240.0, 18, 14.0, {"size": Vector2(3.4, 4.2), "tints": [Color(0.95, 0.95, 0.98)], "spread": 0.06, "height": 6.0, "dir": 1.0})
	# Airships cross the realm on long ways
	var ship := {"size": Vector2(1.5, 2.0), "tints": [Color(0.95, 0.5, 0.45), Color(0.5, 0.75, 0.95), Color(0.98, 0.85, 0.45), Color(0.7, 0.55, 0.9)]}
	life.lane(&"airship", Vector3(-900, 235, -420), Vector3(900, 250, -300), 3, 9.0, ship)
	life.lane(&"airship", Vector3(820, 95, 460), Vector3(-860, 110, 380), 3, 9.0, ship)
	life.lane(&"airship", Vector3(-480, 260, 900), Vector3(-380, 240, -900), 2, 9.0, ship)
	life.lane(&"airship", Vector3(520, 80, -900), Vector3(430, 100, 900), 2, 9.0, ship)
	life.commit()
