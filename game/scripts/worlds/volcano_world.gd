extends WorldBase
## World 5 - volcano island: an island in the sea with an active volcano. The track leads around
## the mountain and once straight through the crater above the lava lake.

## All horizontal dimensions are compressed by S (matching the track in tracks.gd).
const S := 0.8
const CRATER := 120.0 * S
const LAVA_Y := 224.0

var _noise := FastNoiseLite.new()
var _lava: ShaderMaterial


func build() -> void:
	rng.seed = 808
	wind_color = Color(1.0, 0.72, 0.5)
	# Next ring: lava glow
	highlight_a = Color(1.0, 0.9, 0.4)
	highlight_b = Color(1.0, 0.25, 0.03)
	highlight_style = 1
	floor_margin = 9.0
	ceiling = 520.0
	_noise.seed = 12
	_noise.frequency = 0.006
	_noise.fractal_octaves = 4

	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.1, 0.07, 0.22), "horizon_color": Color(1.0, 0.45, 0.2),
			"ground_color": Color(0.12, 0.1, 0.14), "sun_color": Color(1.0, 0.55, 0.25),
			"sun_size": 0.05, "sun_glow": 1.8, "cloud_cover": 0.45,
			"cloud_color": Color(1.0, 0.6, 0.4), "cloud_shade": Color(0.25, 0.16, 0.25), "star_amount": 0.5,
		},
		"sun_dir": Vector3(0.75, 0.2, 0.55), "sun_color": Color(1.0, 0.62, 0.38), "sun_energy": 1.9,
		"ambient": 1.5, "fog_color": Color(0.62, 0.36, 0.3), "fog_density": 0.0003, "aerial": 0.3,
		"volumetric": 0.0004, "glow": 0.9, "shadow_distance": 800.0,
	})
	_lava = Mat.shader("lava")

	build_terrain(3600.0, 220, Mat.terrain({
		"grass_a": Color(0.08, 0.24, 0.07), "grass_b": Color(0.2, 0.36, 0.1),
		"rock_a": Color(0.16, 0.14, 0.14), "rock_b": Color(0.07, 0.06, 0.07),
		"sand": Color(0.12, 0.11, 0.11), "snow_height": 9000.0, "rock_height": 105.0, "rock_bias": 0.03,
	}, true))
	flat_ground(4200.0, Mat.shader("water", {"deep_color": Color(0.02, 0.07, 0.14), "shallow_color": Color(0.25, 0.3, 0.38)}))
	_lava_lake_and_rivers()
	_plants()
	_sea_stacks()
	_life()


func height_at(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var n := _noise.get_noise_2d(x, z)
	var h: float
	if r < CRATER:
		# Crater basin: flat floor, steep inner wall
		h = lerpf(212.0, 300.0, smoothstep(CRATER * 0.55, CRATER, r))
	else:
		h = 300.0 * exp(-(r - CRATER) / (140.0 * S)) + 6.0
	h += n * (3.0 + h * 0.07)
	# Coast: slope down towards the sea
	h -= smoothstep(520.0 * S, 760.0 * S, r) * 70.0
	return h


func _lava_lake_and_rivers() -> void:
	var lake := MeshKit.new()
	lake.cylinder(Vector3(0, LAVA_Y - 1.0, 0), Vector3(0, LAVA_Y, 0), CRATER * 0.72, CRATER * 0.72, 32)
	lake.attach(self, _lava, false)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.42, 0.12)
	glow.light_energy = 30.0
	glow.omni_range = 380.0
	glow.position = Vector3(0, LAVA_Y + 30.0, 0)
	add_child(glow)
	# Column of smoke and embers above the crater
	add_beam(Vector3(0, 900, 0), Vector3(0, LAVA_Y, 0), 34.0, Color(1.0, 0.4, 0.15), 0.35)
	# Three lava flows down the slope into the sea
	for start_angle: float in [3.5, 5.6, 1.4]:
		var pts: Array[Vector3] = []
		var a := start_angle
		var r := CRATER + 4.0
		while r < 640.0 * S:
			a += rng.randf_range(-0.07, 0.07)
			var x := cos(a) * r
			var z := sin(a) * r
			pts.append(Vector3(x, maxf(height_at(x, z), 0.0) + 1.4, z))
			r += 16.0
		ribbon(pts, 15.0, _lava)
		# Firelight along the flow
		for i in range(4, pts.size(), 9):
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.4, 0.1)
			lamp.light_energy = 8.0
			lamp.omni_range = 70.0
			lamp.position = pts[i] + Vector3(0, 10, 0)
			add_child(lamp)


func _palm_mesh() -> ArrayMesh:
	var trunk := MeshKit.new()
	var sm := MeshKit.smooth_path(
			PackedVector3Array([Vector3(0, -1, 0), Vector3(0.5, 3.5, 0), Vector3(1.4, 7.5, 0)]),
			PackedVector2Array([Vector2(0.42, 0.42), Vector2(0.3, 0.3), Vector2(0.24, 0.24)]), 4)
	trunk.loft(sm[0], sm[1], 6, Vector3.BACK)
	var mesh := trunk.commit(Mat.std_photo(Color(0.3, 0.22, 0.14), 0.9, &"bark", 1.5))
	var leaves := MeshKit.new()
	var top := Vector3(1.4, 7.5, 0)
	for i in 8:
		var a := TAU * i / 8.0
		var dir := Vector3(cos(a), 0, sin(a))
		leaves.spike(top, top + dir * 2.4 + Vector3(0, 0.7, 0), top + dir * 4.8 + Vector3(0, -1.6, 0), Vector2(0.7, 0.08), 5, Vector3.UP)
	leaves.commit_into(mesh, Mat.surface(0, Color(0.08, 0.3, 0.07), Color(0.2, 0.44, 0.1), 0.8, 0.8))
	return mesh


func _plants() -> void:
	var palms: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	for i in 5200:
		var a := rng.randf() * TAU
		var r := rng.randf_range(250.0, 700.0) * S
		var x := cos(a) * r
		var z := sin(a) * r
		var h := height_at(x, z)
		if h < 2.5 or h > 95.0:
			continue
		var s := rng.randf_range(0.9, 1.7)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)), Vector3(x, h, z))
		if h < 22.0:
			palms.append(xf)
		elif _noise.get_noise_2d(x * 2.0 + 300.0, z * 2.0) > -0.15:
			trees.append(xf)
	scatter(_palm_mesh(), palms)
	scatter(round_tree_mesh(Color(0.05, 0.2, 0.06), Color(0.14, 0.34, 0.1)), trees)


## Rock needles in the sea around the island.
func _sea_stacks() -> void:
	var k := MeshKit.new()
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(760.0, 900.0) * S
		var base := Vector3(cos(a) * r, -6, sin(a) * r)
		var h := rng.randf_range(40.0, 95.0)
		var w := rng.randf_range(14.0, 26.0)
		var sm := MeshKit.smooth_path(
				PackedVector3Array([base, base + Vector3(rng.randf_range(-6, 6), h * 0.5, rng.randf_range(-6, 6)), base + Vector3(0, h, 0)]),
				PackedVector2Array([Vector2(w, w * 0.8), Vector2(w * 0.7, w * 0.6), Vector2(w * 0.25, w * 0.3)]), 4)
		k.loft(sm[0], sm[1], 9, Vector3.BACK)
		add_obstacle(Vector2(base.x, base.z), Vector2(w * 0.6, w * 0.6), 0.0, h)
	k.attach(self, Mat.surface(4, Color(0.17, 0.15, 0.15), Color(0.08, 0.07, 0.08), 0.1, 0.85, &"rock", 4.0))


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(1.0, 0.45, 0.12), 5.0, 27.0, 0.6, -3.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# Ring of black volcanic glass with glowing veins
		_gate_proto = ring_gate(radius, Mat.std(Color(0.05, 0.045, 0.05), 0.15, 0.4), Mat.glow(Color(1.0, 0.4, 0.08), 5.0, true), Vector2(1.5, 1.8), 14)
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(1.0, 0.7, 0.3))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Fire fruit: glowing red pod with a green stem
		_treat_proto = Node3D.new()
		var k := MeshKit.new()
		var sm := MeshKit.smooth_path(
				PackedVector3Array([Vector3(0, 1.8, 0), Vector3(0.3, 0.2, 0), Vector3(0.9, -1.6, 0), Vector3(1.6, -2.8, 0)]),
				PackedVector2Array([Vector2(1.0, 1.0), Vector2(1.3, 1.3), Vector2(0.9, 0.9), Vector2(0.1, 0.1)]), 5)
		k.loft(sm[0], sm[1], 12, Vector3.BACK)
		k.attach(_treat_proto, Mat.glow(Color(1.0, 0.16, 0.06), 2.2), false)
		var stem := MeshKit.new()
		stem.cylinder(Vector3(0, 1.7, 0), Vector3(-0.3, 2.9, 0), 0.3, 0.16, 6)
		stem.sphere(Vector3(0, 1.85, 0), Vector3(1.05, 0.3, 1.05), 4, 8)
		stem.attach(_treat_proto, Mat.glow(Color(0.2, 0.7, 0.15), 0.6), false)
		var halo := MeshKit.new()
		halo.sphere(Vector3.ZERO, Vector3.ONE * 4.6, 8, 14)
		halo.attach(_treat_proto, Mat.halo(Color(1.0, 0.45, 0.15, 0.2), 1.0), false)
	return _treat_proto.duplicate()


# ---------------------------------------------------------------- Life

## Pterosaurs around the crater, fire birds over the lava, gulls at the coast, sailing boats and
## fishing boats on the sea.
func _life() -> void:
	begin_life()
	var saur := {"size": Vector2(1.6, 2.4), "tints": [Color(0.5, 0.38, 0.3), Color(0.4, 0.45, 0.35), Color(0.6, 0.45, 0.3)], "height": 50.0, "spread": 0.2}
	life.circle(&"pterosaur", Vector3(0, 372, 0), CRATER * 1.5, 9, 16.0, saur)
	life.circle(&"pterosaur", Vector3(0, 300, 0), CRATER * 3.0, 8, 16.0, saur)
	life.circle(&"pterosaur", Vector3(0, 190, 0), CRATER * 5.0, 8, 16.0, saur)
	# Fire birds rise from the lava lake - they glow
	var fire := {"size": Vector2(2.6, 3.6), "tints": [Color(1.0, 0.5, 0.12), Color(1.0, 0.75, 0.2), Color(1.0, 0.3, 0.1)], "glow": 0.75, "height": 26.0}
	life.circle(&"phoenix", Vector3(0, LAVA_Y + 30.0, 0), CRATER * 0.5, 14, 12.0, fire)
	life.circle(&"phoenix", Vector3(0, LAVA_Y + 110.0, 0), CRATER * 1.1, 8, 12.0, fire)
	# Gulls along the coast
	var gull := {"size": Vector2(2.0, 2.6), "tints": [Color(0.95, 0.95, 0.95), Color(0.8, 0.82, 0.85)], "height": 24.0}
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		life.circle(&"bird", Vector3(cos(a) * 520.0 * S, 46.0, sin(a) * 520.0 * S), 60.0, 9, 10.0, gull)
	# Boats sail around the island, outside the rock needles
	var sails := {"size": Vector2(1.6, 2.2), "tints": [Color(0.95, 0.93, 0.85), Color(0.9, 0.5, 0.3), Color(0.85, 0.8, 0.5)]}
	var corners := 7
	for ring in 2:
		var r := (960.0 + ring * 170.0) * S
		for i in corners:
			var a0 := TAU * i / corners + ring * 0.4
			var a1 := TAU * (i + 1) / corners + ring * 0.4
			var p0 := Vector3(cos(a0) * r, 0.2, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, 0.2, sin(a1) * r)
			if ring == 0:
				life.lane(&"sailboat", p0, p1, 2, 5.0, sails)
			else:
				life.lane(&"sailboat", p1, p0, 2, 5.0, sails)
	life.commit()
