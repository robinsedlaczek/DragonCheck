extends WorldBase
## World 2 - science fiction: future city at night with glowing windows, neon gates,
## central tower, flying traffic and planets in the sky.

const RING := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
const GRID := 85.0
const CYAN := Color(0.15, 0.9, 1.0)
const MAGENTA := Color(1.0, 0.25, 0.8)

var _metal: StandardMaterial3D


func build() -> void:
	rng.seed = 2077
	wind_color = Color(1.0, 0.5, 0.95)
	# Next ring: neon running light
	highlight_a = Color(0.7, 1.0, 0.4)
	highlight_b = Color(1.0, 1.0, 1.0)
	highlight_style = 4
	floor_margin = 10.0
	ceiling = 560.0
	_metal = Mat.std(Color(0.06, 0.07, 0.1), 0.3, 0.85)

	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.01, 0.012, 0.05), "horizon_color": Color(0.2, 0.08, 0.32),
			"ground_color": Color(0.02, 0.02, 0.05), "sun_color": Color(0.8, 0.85, 1.0),
			"sun_size": 0.018, "sun_glow": 0.5, "cloud_cover": 0.0, "star_amount": 1.0,
			"nebula_amount": 0.5, "planet_amount": 1.0,
			"planet_dir": Vector3(0.55, 0.36, -0.75), "moon_dir": Vector3(-0.7, 0.5, 0.3),
		},
		"sun_dir": Vector3(-0.35, 0.6, 0.45), "sun_color": Color(0.7, 0.78, 1.0), "sun_energy": 1.7,
		"ambient": 3.0, "fog_color": Color(0.3, 0.12, 0.45), "fog_density": 0.0007, "aerial": 0.15,
		"volumetric": 0.002, "glow": 1.0, "exposure": 1.1, "shadow_distance": 600.0,
	})

	var ground := MeshKit.new()
	ground.face(Vector3.ZERO, Vector3(3600, 0, 0), Vector3(0, 0, -3600))
	ground.attach(self, Mat.detail(Mat.shader("scifi_ground", {"grid": GRID}), &"asphalt", 2.0, 0.6), false)

	_city()
	_central_tower()
	_stations()
	_traffic()
	_life()


# ---------------------------------------------------------------- City

func _city() -> void:
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(Mat.shader("city"))
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var beacons: Array[Transform3D] = []
	var palette := [CYAN, MAGENTA, Color(1.0, 0.7, 0.25), Color(0.5, 0.45, 1.0), Color(0.3, 1.0, 0.6)]
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.0017
	for gx in range(-18, 19):
		for gz in range(-18, 19):
			var x := gx * GRID + rng.randf_range(-6.0, 6.0)
			var z := gz * GRID + rng.randf_range(-6.0, 6.0)
			var r := sqrt(x * x + z * z)
			if r < 110.0 or rng.randf() < 0.14:
				continue
			var w := rng.randf_range(34.0, 58.0)
			var d := rng.randf_range(34.0, 58.0)
			var n01 := noise.get_noise_2d(x, z) * 0.5 + 0.5
			var h := 40.0 + 420.0 * pow(n01, 1.5) * smoothstep(1700.0, 450.0, r) + rng.randf_range(0.0, 70.0)
			# Buildings along the track stay low so that the airspace is clear.
			var cl := path.clearance(x, z)
			var reach := maxf(w, d) * 0.72 + def.gate_radius + 24.0
			var near_track := cl.x < reach
			if near_track:
				h = minf(h, cl.y - 58.0)
			if h < 24.0:
				continue
			var col: Color = palette[rng.randi() % palette.size()]
			col.a = rng.randf()
			xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(w, h, d)), Vector3(x, 0, z)))
			cols.append(col)
			add_obstacle(Vector2(x, z), Vector2(w, d) * 0.5, 0.0, h)
			if h > 170.0 and not near_track and rng.randf() < 0.65:
				# narrow top section with a signal light
				var h2 := h * rng.randf_range(0.2, 0.4)
				xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(w * 0.55, h2, d * 0.55)), Vector3(x, h, z)))
				cols.append(col)
				add_obstacle(Vector2(x, z), Vector2(w, d) * 0.28, h, h + h2)
				beacons.append(Transform3D(Basis.IDENTITY, Vector3(x, h + h2 + 3.0, z)))
	scatter(mesh, xfs, cols)
	var bk := MeshKit.new()
	bk.sphere(Vector3.ZERO, Vector3.ONE * 2.2, 5, 8)
	scatter(bk.commit(Mat.glow(Color(1.0, 0.15, 0.1), 8.0, true)), beacons, [], false)


func _central_tower() -> void:
	var k := MeshKit.new()
	k.color = Color(0.3, 0.9, 1.0, 0.37)
	var pts := PackedVector3Array()
	var rr := PackedVector2Array()
	var profile := [[0, 78], [40, 62], [120, 50], [300, 40], [460, 34], [560, 22], [640, 6], [700, 1]]
	for p: Array in profile:
		pts.append(Vector3(0, p[0], 0))
		rr.append(Vector2(p[1], p[1]))
	var sm := MeshKit.smooth_path(pts, rr, 4)
	k.loft(sm[0], sm[1], 28, Vector3.BACK, true)
	k.attach(self, Mat.shader("city", {"window_size": 5.0, "brightness": 1.0}))
	# Glowing rings around the tower
	var kr := MeshKit.new()
	var kr2 := MeshKit.new()
	for i in 6:
		var y := 90.0 + i * 95.0
		var radius := lerpf(72.0, 36.0, float(i) / 5.0)
		if i % 2 == 0:
			kr.torus(Vector3(0, y, 0), Basis.IDENTITY, radius, Vector2(1.6, 1.6), 56, 6)
		else:
			kr2.torus(Vector3(0, y, 0), Basis.IDENTITY, radius, Vector2(1.6, 1.6), 56, 6)
	kr.attach(self, Mat.glow(CYAN, 5.0, true), false)
	kr2.attach(self, Mat.glow(MAGENTA, 5.0, true), false)
	add_beam(Vector3(0, 1500, 0), Vector3(0, 690, 0), 5.0, CYAN, 1.2)
	add_obstacle(Vector2.ZERO, Vector2(58, 58), 0.0, 320.0)
	add_obstacle(Vector2.ZERO, Vector2(36, 36), 320.0, 620.0)


## Floating ring stations in the distance.
func _stations() -> void:
	var k := MeshKit.new()
	var kl := MeshKit.new()
	var spots := [[35, 760, 330, 110], [150, 820, 400, 140], [265, 700, 300, 95]]
	for sp: Array in spots:
		var a := deg_to_rad(sp[0])
		var c := Vector3(cos(a) * sp[1], sp[2], -sin(a) * sp[1])
		var b := Basis(Vector3(1, 0, 0.3).normalized(), rng.randf_range(0.2, 0.5))
		var radius: float = sp[3]
		k.torus(c, b, radius, Vector2(9.0, 5.0), 64, 8)
		kl.torus(c, b, radius + 9.5, Vector2(0.9, 0.9), 64, 5)
		k.sphere(c, Vector3(radius * 0.22, radius * 0.1, radius * 0.22), 8, 16)
		for i in 4:
			var dir := b * Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5))
			k.cylinder(c + dir * radius * 0.2, c + dir * (radius - 6.0), 2.2, 2.2, 6)
	k.attach(self, _metal)
	kl.attach(self, Mat.glow(Color(1.0, 0.75, 0.3), 5.0, true), false)


## Streams of flying vehicles below and above the track.
func _traffic() -> void:
	var k := MeshKit.new()
	k.color = Color.WHITE
	k.box(Vector3.ZERO, Vector3(1.6, 1.0, 9.0))
	var mesh := k.commit(Mat.shader("traffic", {"lane_length": 3200.0}))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	var lanes := 22
	var per_lane := 34
	mm.instance_count = lanes * per_lane
	var idx := 0
	for lane in lanes:
		var along_x := lane % 2 == 0
		var street := (rng.randi_range(-12, 12) + 0.5) * GRID
		var height := rng.randf_range(22.0, 60.0) if lane % 5 != 0 else rng.randf_range(300.0, 380.0)
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		var lane_basis := Basis(Vector3.UP, (PI * 0.5 if along_x else 0.0) + (PI if dir < 0.0 else 0.0))
		var pos := Vector3(0, height, street) if along_x else Vector3(street, height, 0)
		var speed := rng.randf_range(0.012, 0.03)
		var col := Color(1.0, 0.95, 0.85) if dir > 0.0 else Color(1.0, 0.2, 0.15)
		for i in per_lane:
			var side := Vector3(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0), 0)
			mm.set_instance_transform(idx, Transform3D(lane_basis, pos + lane_basis * side))
			mm.set_instance_color(idx, col)
			mm.set_instance_custom_data(idx, Color(speed, rng.randf(), 0, 0))
			idx += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-3000, 0, -3000), Vector3(6000, 600, 6000))
	add_child(mmi)


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	# Two neon rails left and right below the track
	for side: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rr := PackedVector2Array()
		var s := 0.0
		while s < path.length:
			pts.append(path.point(s, Vector2(side * (def.gate_radius + 5.0), -6.0)))
			rr.append(Vector2(0.3, 0.3))
			s += 8.0
		pts.append(pts[0])
		rr.append(rr[0])
		var k := MeshKit.new()
		k.loft(pts, rr, 6, Vector3.UP, false, true)
		k.attach(self, Mat.glow(CYAN if side < 0.0 else MAGENTA, 2.5, true), false)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		_gate_proto = Node3D.new()
		var k1 := MeshKit.new()
		k1.torus(Vector3.ZERO, RING, radius + 1.2, Vector2(0.7, 0.7), 56, 6)
		k1.attach(_gate_proto, Mat.glow(CYAN, 5.0, true), false)
		var k2 := MeshKit.new()
		k2.torus(Vector3.ZERO, RING, radius + 4.2, Vector2(0.3, 0.3), 56, 5)
		k2.attach(_gate_proto, Mat.glow(MAGENTA, 5.0, true), false)
		var km := MeshKit.new()
		for i in 6:
			var a := TAU * i / 6.0 + PI / 6.0
			var p := Vector3(cos(a), sin(a), 0) * (radius + 2.7)
			km.box(p, Vector3(5.0, 3.2, 3.6), Basis(Vector3.BACK, a + PI * 0.5))
		km.attach(_gate_proto, _metal)
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		var k := MeshKit.new()
		k.torus(Vector3.ZERO, RING, radius + 7.5, Vector2(0.5, 0.5), 56, 5)
		k.attach(gate, Mat.glow(Color(1.0, 1.0, 1.0), 4.0, true), false)
		for z: float in [-0.4, 0.4]:
			var label := Label3D.new()
			label.text = "START  ·  ZIEL"
			label.font_size = 160
			label.pixel_size = 0.035
			label.modulate = Color(0.6, 1.0, 1.0)
			label.outline_size = 0
			label.shaded = false
			label.double_sided = false
			label.position = Vector3(0, radius + 13.0, z)
			if z > 0.0:
				label.rotation.y = PI
			gate.add_child(label)
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Energy fruit: luminous crystal with a glow
		_treat_proto = Node3D.new()
		var k := MeshKit.new()
		k.smooth = false
		k.cylinder(Vector3(0, 0, 0), Vector3(0, 2.6, 0), 1.7, 0.02, 6, false)
		k.cylinder(Vector3(0, 0, 0), Vector3(0, -2.6, 0), 1.7, 0.02, 6, false)
		k.attach(_treat_proto, Mat.glow(Color(0.35, 1.0, 0.55), 3.5), false)
		var kr := MeshKit.new()
		kr.torus(Vector3.ZERO, Basis.IDENTITY, 2.9, Vector2(0.14, 0.14), 24, 5)
		kr.attach(_treat_proto, Mat.glow(Color(1.0, 0.9, 0.3), 4.0, true), false)
		var kh := MeshKit.new()
		kh.sphere(Vector3.ZERO, Vector3.ONE * 4.6, 8, 14)
		kh.attach(_treat_proto, Mat.halo(Color(0.3, 1.0, 0.6, 0.18), 1.0), false)
	return _treat_proto.duplicate()


# ---------------------------------------------------------------- Life

const NEON := [Color(0.15, 0.9, 1.0), Color(1.0, 0.25, 0.8), Color(1.0, 0.7, 0.25), Color(0.5, 0.45, 1.0),
		Color(0.3, 1.0, 0.6), Color(0.9, 0.9, 1.0)]


## Flying cars and transports on traffic lanes in the air - the lanes follow the streets between
## the towers, on several levels - and drones around the central tower.
func _life() -> void:
	begin_life(0.12)
	var car := {"back": true, "side": 3.6, "spread": 1.0, "size": Vector2(1.6, 2.0), "tints": NEON}
	var heavy := {"back": true, "side": 3.0, "size": Vector2(1.2, 1.4), "tints": NEON}
	var far := 1150.0
	var level := 0
	for g: float in [-4.5, -2.5, -1.5, 1.5, 2.5, 4.5]:
		var street := g * GRID
		for along_x: bool in [true, false]:
			# Three levels per street, each a little different in height from street to street
			for storey in 3:
				var y := 70.0 + storey * 62.0 + (level % 3) * 14.0
				var from := Vector3(-far, y, street) if along_x else Vector3(street, y, -far)
				var to := Vector3(far, y, street) if along_x else Vector3(street, y, far)
				life.lane(&"hovercar", from, to, 16, 38.0 + storey * 8.0, car)
				if storey == 1:
					life.lane(&"transport", from + Vector3(0, 14, 0), to + Vector3(0, 14, 0), 4, 22.0, heavy)
			level += 1
	# Drones circle the central tower at several heights
	var drone := {"size": Vector2(2.2, 3.0), "tints": NEON, "height": 30.0, "spread": 0.12}
	for y: float in [120.0, 220.0, 340.0, 470.0]:
		life.circle(&"drone", Vector3(0, y, 0), 100.0 - y * 0.08, 10, 16.0, drone)
	life.commit()
