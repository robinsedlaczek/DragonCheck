extends WorldBase
## World 1 - Middle Ages: castle on the mountain, village, forest, lake, mountains and floating rock islands.
## Everything is generated from noise and simple building blocks.

const CASTLE_Y := 58.0
## Ring in the XY plane (for gates).
const RING := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)

var _hills := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _stone: ShaderMaterial
var _roof: ShaderMaterial
var _slate: ShaderMaterial
var _wood: ShaderMaterial
var _plaster: ShaderMaterial
var _rock: ShaderMaterial
var _grass: ShaderMaterial
var _flags: Array[Transform3D] = []
var _trees: Array[Transform3D] = []
var _mill: Node3D


func build() -> void:
	rng.seed = 1201
	wind_color = Color(0.85, 0.94, 1.0)
	# Next ring: torchlight
	highlight_a = Color(1.0, 0.8, 0.3)
	highlight_b = Color(1.0, 0.35, 0.05)
	highlight_style = 1
	_hills.seed = 7
	_hills.frequency = 0.0021
	_hills.fractal_octaves = 4
	_ridge.seed = 21
	_ridge.frequency = 0.0011
	_ridge.fractal_octaves = 4

	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.15, 0.3, 0.62), "horizon_color": Color(0.98, 0.72, 0.5),
			"ground_color": Color(0.32, 0.28, 0.26), "sun_color": Color(1.0, 0.72, 0.42),
			"cloud_cover": 0.52, "cloud_color": Color(1.0, 0.88, 0.76), "cloud_shade": Color(0.5, 0.42, 0.52),
			"sun_glow": 1.6,
		},
		"sun_dir": Vector3(-0.55, 0.38, -0.6), "sun_color": Color(1.0, 0.86, 0.7), "sun_energy": 1.8,
		"ambient": 1.0, "fog_color": Color(0.95, 0.78, 0.66), "fog_density": 0.00022, "aerial": 0.5,
		"volumetric": 0.00045, "glow": 0.45, "shadow_distance": 800.0,
	})

	_stone = Mat.surface(1, Color(0.56, 0.53, 0.48), Color(0.4, 0.38, 0.35), 0.45, 0.85, &"masonry", 2.0)
	_roof = Mat.surface(3, Color(0.5, 0.16, 0.1), Color(0.34, 0.1, 0.08), 0.7, 0.85, &"roof", 2.2)
	_slate = Mat.surface(3, Color(0.2, 0.25, 0.36), Color(0.13, 0.16, 0.24), 0.7, 0.85, &"roof", 2.2)
	_wood = Mat.surface(2, Color(0.42, 0.27, 0.14), Color(0.24, 0.15, 0.08), 0.6, 0.85, &"planks", 1.5)
	_plaster = Mat.surface(5, Color(0.85, 0.8, 0.68), Color(0.2, 0.13, 0.08), 0.9, 0.85, &"plaster", 2.0)
	_rock = Mat.surface(4, Color(0.42, 0.39, 0.36), Color(0.25, 0.23, 0.22), 0.12, 0.85, &"rock", 4.0)
	_grass = Mat.surface(0, Color(0.2, 0.36, 0.1), Color(0.34, 0.44, 0.14), 0.08, 0.95, &"grass", 2.0)

	build_terrain(4400.0, 220, Mat.terrain({"snow_height": 270.0}, true))
	var water := MeshKit.new()
	water.face(Vector3.ZERO, Vector3(2200, 0, 0), Vector3(0, 0, -2200))
	water.attach(self, Mat.shader("water"), false)

	_castle()
	_village()
	_islands()
	_forest()
	_place_flags()


func height_at(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var h := 14.0 + _hills.get_noise_2d(x, z) * 26.0
	# Mountains at the edge of the world
	var m := smoothstep(520.0, 1300.0, r)
	h += m * (110.0 + (1.0 - absf(_ridge.get_noise_2d(x, z))) * 340.0 * m)
	# Lake in the south-east
	var lake := Vector2(x - 400.0, z - 340.0).length()
	h -= 48.0 * smoothstep(310.0, 70.0, lake)
	# Castle hill in the middle with a flat top
	h = lerpf(h, CASTLE_Y, smoothstep(155.0, 50.0, r))
	return h


func _process(delta: float) -> void:
	if _mill != null:
		_mill.rotate_object_local(Vector3.BACK, delta * 0.7)


# ---------------------------------------------------------------- Castle

func _tower(ks: MeshKit, kr: MeshKit, base: Vector3, r: float, h: float, roof_h: float) -> void:
	var top := base + Vector3(0, h, 0)
	ks.cylinder(base, top, r * 1.1, r, 18)
	# projecting wall walk
	ks.cylinder(top - Vector3(0, 3.0, 0), top + Vector3(0, 1.6, 0), r * 1.22, r * 1.22, 18)
	for i in 8:
		var a := TAU * i / 8.0
		ks.box(top + Vector3(cos(a) * r * 1.16, 2.5, sin(a) * r * 1.16), Vector3(r * 0.5, 1.9, 0.9), Basis(Vector3.UP, -a + PI * 0.5))
	kr.cylinder(top + Vector3(0, 1.2, 0), top + Vector3(0, 1.2 + roof_h, 0), r * 1.3, 0.12, 18)
	_flags.append(Transform3D(Basis(Vector3.UP, 0.6), top + Vector3(0, 1.2 + roof_h, 0)))


func _castle() -> void:
	var y0 := CASTLE_Y
	var ks := MeshKit.new()
	var kr := MeshKit.new()
	var kb := MeshKit.new()
	var kw := MeshKit.new()
	var half := 44.0
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		var c := b * Vector3(0, 0, half)
		c.y = y0
		# Curtain wall with battlements
		ks.box(c + Vector3(0, 4.0, 0), Vector3(half * 2.0, 18.0, 4.4), b, 1.0)
		for m in 15:
			var off := -half + 2.0 + m * 6.0
			ks.box(c + Vector3(0, 14.1, 0) + b.x * off + b.z * 1.5, Vector3(3.2, 2.2, 1.3), b, 1.0)
		var corner := b * Vector3(half, 0, half)
		_tower(ks, kr, Vector3(corner.x, y0 - 6.0, corner.z), 7.5, 34.0, 13.0)
	# Gatehouse on the south wall
	ks.box(Vector3(0, y0 + 9.0, half), Vector3(18, 24, 10))
	kw.box(Vector3(0, y0 + 4.5, half + 5.05), Vector3(8, 11, 0.4))
	kr.gable(Vector3(0, y0 + 21.0, half), Vector3(18, 8, 10), Basis(Vector3.UP, PI * 0.5), 1.2)
	# Keep with four corner towers and the big tower
	ks.box(Vector3(0, y0 + 17.0, 0), Vector3(32, 38, 32), Basis.IDENTITY, 1.0)
	for m in 6:
		for side in 4:
			var b := Basis(Vector3.UP, side * PI * 0.5)
			ks.box(Vector3(0, y0 + 37.2, 0) + b.x * (-13.5 + m * 5.4) + b.z * 15.3, Vector3(2.8, 2.4, 1.3), b, 1.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_tower(ks, kr, Vector3(16.0 * sx, y0, 16.0 * sz), 5.5, 52.0, 12.0)
	_tower(ks, kb, Vector3(0, y0 + 30.0, 0), 8.5, 46.0, 24.0)
	# Great hall and chapel in the courtyard
	ks.box(Vector3(-26, y0 + 7.0, 20), Vector3(16, 16, 30), Basis.IDENTITY, 1.0)
	kr.gable(Vector3(-26, y0 + 15.0, 20), Vector3(16, 9, 30), Basis.IDENTITY, 1.2)
	ks.box(Vector3(27, y0 + 6.0, -22), Vector3(14, 14, 22), Basis.IDENTITY, 1.0)
	kb.gable(Vector3(27, y0 + 13.0, -22), Vector3(14, 10, 22), Basis.IDENTITY, 1.0)
	ks.attach(self, _stone)
	kr.attach(self, _roof)
	kb.attach(self, _slate)
	kw.attach(self, _wood)
	add_obstacle(Vector2.ZERO, Vector2(48, 48), 0.0, y0 + 30.0)
	add_obstacle(Vector2.ZERO, Vector2(22, 22), 0.0, y0 + 66.0)
	add_obstacle(Vector2.ZERO, Vector2(10, 10), 0.0, y0 + 100.0)


func _place_flags() -> void:
	# Flagpole and waving flag as one mesh, distributed across all tower tops.
	var pole := MeshKit.new()
	pole.cylinder(Vector3.ZERO, Vector3(0, 9, 0), 0.14, 0.1, 6)
	var mesh := pole.commit(Mat.std(Color(0.25, 0.18, 0.1), 0.7))
	var flag := MeshKit.new()
	var n := 8
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		flag.quad(Vector3(u0 * 7.0, 5.4, 0), Vector3(u0 * 7.0, 8.8, 0), Vector3(u1 * 7.0, 8.8, 0), Vector3(u1 * 7.0, 5.4, 0),
				Vector2(u0, 0), Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0))
	flag.commit_into(mesh, Mat.shader("flag", {"wave": 0.55}))
	scatter(mesh, _flags)


# ---------------------------------------------------------------- Village

func _village() -> void:
	var kp := MeshKit.new()
	var kr := MeshKit.new()
	var ks := MeshKit.new()
	var kw := MeshKit.new()
	for i in 38:
		var ang := deg_to_rad(rng.randf_range(194.0, 264.0))
		var rad := rng.randf_range(300.0, 470.0)
		var x := cos(ang) * rad
		var z := -sin(ang) * rad
		var y := height_at(x, z)
		if y < 3.0:
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		var w := rng.randf_range(7.0, 11.0)
		var d := rng.randf_range(9.0, 15.0)
		var h := rng.randf_range(4.5, 8.0)
		kp.box(Vector3(x, y + h * 0.5 - 1.5, z), Vector3(w, h + 3.0, d), b, 1.0)
		kr.gable(Vector3(x, y + h, z), Vector3(w, w * 0.6, d), b, 0.9)
		ks.box(Vector3(x, y + h + w * 0.45, z) + b.z * d * 0.25 + b.x * w * 0.2, Vector3(1.2, 3.4, 1.2), b, 1.0)
	# Village church
	var ca := deg_to_rad(230.0)
	var cp := Vector3(cos(ca) * 372.0, 0, -sin(ca) * 372.0)
	cp.y = height_at(cp.x, cp.z)
	ks.box(cp + Vector3(0, 6, 0), Vector3(13, 16, 26), Basis.IDENTITY, 1.0)
	kr.gable(cp + Vector3(0, 14, 0), Vector3(13, 9, 26), Basis.IDENTITY, 0.8)
	ks.box(cp + Vector3(0, 16, -16), Vector3(9, 36, 9), Basis.IDENTITY, 1.0)
	kr.cylinder(cp + Vector3(0, 34, -16), cp + Vector3(0, 56, -16), 7.2, 0.1, 4)
	# Windmill on a hill in the north
	var ma := deg_to_rad(96.0)
	var mp := Vector3(cos(ma) * 340.0, 0, -sin(ma) * 340.0)
	mp.y = height_at(mp.x, mp.z)
	ks.cylinder(mp + Vector3(0, -2, 0), mp + Vector3(0, 19, 0), 5.6, 3.9, 14)
	kr.cylinder(mp + Vector3(0, 19, 0), mp + Vector3(0, 26, 0), 4.8, 0.1, 14)
	kp.attach(self, _plaster)
	kr.attach(self, _roof)
	ks.attach(self, _stone)
	_mill = Node3D.new()
	add_child(_mill)
	_mill.position = mp + Vector3(0, 19.5, 4.6)
	for i in 4:
		var b := Basis(Vector3.BACK, i * PI * 0.5)
		kw.box(b * Vector3(0, 7.5, 0), Vector3(0.5, 15.0, 0.4), b)
		kw.box(b * Vector3(1.6, 8.5, 0.1), Vector3(3.0, 11.0, 0.12), b, 1.0)
	kw.attach(_mill, _wood)


# ---------------------------------------------------------------- Floating rock islands

func _islands() -> void:
	# [angle in degrees, distance to the center, height, size]
	var spots := [
		[20, 400, 150, 46], [75, 365, 122, 38], [128, 405, 138, 52], [165, 118, 182, 28],
		[205, 372, 162, 44], [250, 400, 112, 36], [292, 116, 196, 27], [318, 374, 144, 48],
		[48, 110, 208, 25], [350, 470, 200, 60], [105, 500, 220, 55], [225, 520, 240, 62],
	]
	var kg := MeshKit.new()
	var krk := MeshKit.new()
	var ks := MeshKit.new()
	for i in spots.size():
		var sp: Array = spots[i]
		var a := deg_to_rad(sp[0])
		var c := Vector3(cos(a) * sp[1], sp[2], -sin(a) * sp[1])
		var size: float = sp[3]
		kg.sphere(c, Vector3(size, size * 0.15, size), 6, 20)
		var pts := PackedVector3Array()
		var rr := PackedVector2Array()
		var drift := Vector3.ZERO
		for j in 8:
			var t := float(j) / 7.0
			drift += Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)) * size * 0.05
			var rad := size * 0.985 * pow(1.0 - t, 0.7) * rng.randf_range(0.86, 1.1) + 0.4
			pts.append(c + drift * t + Vector3(0, -t * size * 1.3 + 0.5, 0))
			rr.append(Vector2(rad, rad * rng.randf_range(0.85, 1.1)))
		krk.loft(pts, rr, 14, Vector3.BACK, true)
		add_obstacle(Vector2(c.x, c.z), Vector2(size * 0.72, size * 0.72), c.y - size * 0.8, c.y + size * 0.16)
		for j in int(size / 7.0):
			var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf() * size * 0.7
			var s := rng.randf_range(0.9, 1.5)
			_trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)),
					c + Vector3(p.x, size * 0.12, p.y)))
		if i % 3 == 0:
			# Waterfall from the island's edge down to the ground
			var edge := c + Vector3(size * 0.82, 0, size * 0.2)
			add_beam(edge, Vector3(edge.x, maxf(height_at(edge.x, edge.z), 0.0), edge.z), 2.4, Color(0.8, 0.92, 1.0), 0.9)
		if i % 3 == 1:
			# Ruined tower
			var base := c + Vector3(-size * 0.25, size * 0.1, 0)
			ks.cylinder(base, base + Vector3(0, size * 0.55, 0), size * 0.13, size * 0.11, 12)
			for m in 5:
				var ma := TAU * m / 7.0
				ks.box(base + Vector3(cos(ma), 0, sin(ma)) * size * 0.11 + Vector3(0, size * 0.6, 0), Vector3(1.6, 3.0 + m, 1.2), Basis(Vector3.UP, -ma))
	kg.attach(self, _grass)
	krk.attach(self, _rock)
	ks.attach(self, _stone)


# ---------------------------------------------------------------- Forest

func _forest() -> void:
	var trunk := MeshKit.new()
	trunk.cylinder(Vector3(0, -1.0, 0), Vector3(0, 3.4, 0), 0.5, 0.32, 6, false)
	var bark: Material = Mat.std(Color(0.2, 0.13, 0.08), 0.9)
	if Mat.uses_photo(&"bark"):
		bark = Mat.photographed(&"bark", Color(0.24, 0.16, 0.1), Color(0.16, 0.1, 0.06))
	var mesh := trunk.commit(bark)
	var crown := MeshKit.new()
	if Gfx.has(Gfx.PHOTO):
		_fine_fir(crown)
	else:
		for c in 3:
			crown.cylinder(Vector3(0, 2.2 + c * 2.7, 0), Vector3(0, 7.0 + c * 2.7, 0), 3.0 - c * 0.75, 0.05, 8, true)
	crown.commit_into(mesh, Mat.surface(0, Color(0.07, 0.2, 0.08), Color(0.16, 0.3, 0.1), 0.6, 0.9))
	for i in 5200:
		var x := rng.randf_range(-1500.0, 1500.0)
		var z := rng.randf_range(-1500.0, 1500.0)
		var r := sqrt(x * x + z * z)
		if r < 66.0:
			continue
		if _hills.get_noise_2d(x * 2.6 + 900.0, z * 2.6) < -0.08:
			continue
		var h := height_at(x, z)
		if h < 2.5 or h > 240.0:
			continue
		if absf(height_at(x + 6.0, z) - h) + absf(height_at(x, z + 6.0) - h) > 7.0:
			continue
		var s := rng.randf_range(0.9, 2.0)
		_trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)),
				Vector3(x, h, z)))
	scatter(mesh, _trees)


## The crown of a fir in finer shape (from the graphics level "Hoch" on): six skirts of branches
## whose tips hang down and stand out unevenly, instead of three smooth cones. Same height and width.
func _fine_fir(crown: MeshKit) -> void:
	var shape := RandomNumberGenerator.new()
	shape.seed = 4711
	var tiers := 6
	var points := 14
	for t in tiers:
		var k := float(t) / float(tiers - 1)
		var base_y := lerpf(2.2, 10.2, k)
		var top := Vector3(0, base_y + lerpf(4.6, 2.6, k), 0)
		var radius := lerpf(3.1, 0.9, k)
		var turn := shape.randf() * TAU
		var rim := PackedVector3Array()
		for i in points:
			var ang := turn + TAU * float(i) / float(points)
			var tip := i % 2 == 0
			var r := radius * (shape.randf_range(0.92, 1.08) if tip else shape.randf_range(0.6, 0.72))
			var y := base_y - (radius * shape.randf_range(0.2, 0.34) if tip else 0.0)
			rim.append(Vector3(cos(ang) * r, y, sin(ang) * r))
		var under := Vector3(0, base_y + 0.5, 0)
		for i in points:
			var p0 := rim[i]
			var p1 := rim[(i + 1) % points]
			crown.tri_out(top, p0, p1, (p0 + p1) * 0.5 + Vector3(0, 1.0, 0))
			crown.tri_out(under, p1, p0, Vector3(0, -1.0, 0))


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(1.0, 0.68, 0.3), 5.0, 27.0, 0.55, -3.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		_gate_proto = Node3D.new()
		var ks := MeshKit.new()
		ks.torus(Vector3.ZERO, RING, radius + 1.8, Vector2(1.5, 1.9), 44, 8)
		ks.attach(_gate_proto, _stone)
		# Glowing rune stones all around the ring
		var kg := MeshKit.new()
		for i in 12:
			var a := TAU * i / 12.0 + 0.26
			var p := Vector3(cos(a), sin(a), 0) * (radius + 1.8)
			for z: float in [-1.75, 1.75]:
				kg.box(p + Vector3(0, 0, z), Vector3(2.3, 0.9, 0.5), Basis(Vector3.BACK, a + PI * 0.5))
		kg.attach(_gate_proto, Mat.glow(Color(0.3, 1.0, 0.75), 3.0), false)
		# Fire bowls left and right
		var kf := MeshKit.new()
		var kw := MeshKit.new()
		for sx: float in [-1.0, 1.0]:
			var p := Vector3(sx * (radius + 4.6), 0.5, 0)
			kw.cylinder(p + Vector3(0, -1.2, 0), p, 0.5, 1.3, 8)
			kf.spike(p, p + Vector3(0.3 * sx, 1.6, 0), p + Vector3(0, 3.6, 0), Vector2(1.0, 1.0), 6)
		kw.attach(_gate_proto, Mat.std(Color(0.12, 0.1, 0.09), 0.5, 0.6))
		kf.attach(_gate_proto, Mat.glow(Color(1.0, 0.5, 0.1), 6.0, true), false)
		# Two banners at the bottom of the ring
		var kb := MeshKit.new()
		for sx: float in [-1.0, 1.0]:
			var top := Vector3(sx * (radius + 1.8) * 0.72, -(radius + 1.8) * 0.72, 0)
			var n := 6
			for j in n:
				var v0 := float(j) / n
				var v1 := float(j + 1) / n
				kb.quad(top + Vector3(-2.2, -v0 * 11.0, 0), top + Vector3(-2.2, -v1 * 11.0, 0),
						top + Vector3(2.2, -v1 * 11.0, 0), top + Vector3(2.2, -v0 * 11.0, 0),
						Vector2(v0, 0), Vector2(v1, 0), Vector2(v1, 1), Vector2(v0, 1))
		kb.attach(_gate_proto, Mat.shader("flag", {"wave": 0.35}), false)
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		# Finish banner in a checkerboard pattern across the top of the gate
		var kc := MeshKit.new()
		var n := 10
		var w := radius * 1.5
		for j in n:
			var u0 := float(j) / n
			var u1 := float(j + 1) / n
			kc.quad(Vector3(-w + u0 * 2.0 * w, radius + 4.0, 0), Vector3(-w + u0 * 2.0 * w, radius + 10.0, 0),
					Vector3(-w + u1 * 2.0 * w, radius + 10.0, 0), Vector3(-w + u1 * 2.0 * w, radius + 4.0, 0),
					Vector2(u0, 0), Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0))
		kc.attach(gate, Mat.shader("flag", {
			"wave": 0.25, "stripes": 2.0, "color_a": Color(0.05, 0.05, 0.05), "color_b": Color(0.95, 0.95, 0.95),
		}), false)
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Roast drumstick with a golden glow
		_treat_proto = Node3D.new()
		var tilt := Node3D.new()
		tilt.rotation = Vector3(0, 0, 0.45)
		_treat_proto.add_child(tilt)
		var kb := MeshKit.new()
		kb.cylinder(Vector3(0, -2.6, 0), Vector3(0, 0.2, 0), 0.26, 0.32, 8)
		kb.sphere(Vector3(0.24, -2.7, 0), Vector3.ONE * 0.4, 6, 8)
		kb.sphere(Vector3(-0.24, -2.7, 0), Vector3.ONE * 0.4, 6, 8)
		kb.attach(tilt, Mat.glow(Color(0.95, 0.9, 0.78), 0.5), false)
		var km := MeshKit.new()
		km.sphere(Vector3(0, 1.3, 0), Vector3(1.5, 2.0, 1.5), 8, 14)
		var meat := Mat.glow(Color(0.72, 0.34, 0.1), 0.6)
		meat.roughness = 0.35
		km.attach(tilt, meat, false)
		var kh := MeshKit.new()
		kh.sphere(Vector3(0, 0.3, 0), Vector3.ONE * 4.6, 8, 14)
		kh.attach(_treat_proto, Mat.halo(Color(1.0, 0.72, 0.2, 0.2), 1.0), false)
	return _treat_proto.duplicate()
