class_name DeathStarWorld
extends WorldBase
## World 7 - Death Star (loosely based on Star Wars): you fly over the surface of a huge,
## gloomy space station. The surface is a spherical cap - at the horizon it visibly drops away.
## Visible are the wide equatorial trench, a narrow trench with the exhaust port
## and the superlaser dish.

## Radius of the sphere. The highest point of the cap is at the origin.
const R := 3000.0
## Equatorial trench: runs along the x axis at z = EQUATOR_Z.
const EQUATOR_Z := 380.0
const EQUATOR_HALF := 70.0
const EQUATOR_DEPTH := 90.0
## Narrow trench: runs along the z axis at x = TRENCH_X, from the equatorial trench northwards.
const TRENCH_X := 300.0
const TRENCH_HALF := 34.0
const TRENCH_DEPTH := 60.0
const TRENCH_END := -640.0
## Exhaust port in the floor of the narrow trench
const PORT := Vector3(300.0, 0.0, -400.0)
const PORT_RADIUS := 22.0
const PORT_HALF_Z := 28.0
## Superlaser: round dish
const DISH := Vector3(-520.0, 0.0, -180.0)
const DISH_RADIUS := 330.0
const DISH_DEPTH := 105.0
const EXTENT := 2200.0
const GRID_CELL := 44.0

var _metal: ShaderMaterial


## Height of the smooth sphere (without trenches and dish) at a position.
static func sphere_y(x: float, z: float) -> float:
	return sqrt(maxf(R * R - x * x - z * z, 0.0)) - R


## Direction "up" on the sphere.
static func normal_at(x: float, z: float) -> Vector3:
	return Vector3(x, sqrt(maxf(R * R - x * x - z * z, 1.0)), z).normalized()


static func in_equator(z: float) -> bool:
	return absf(z - EQUATOR_Z) < EQUATOR_HALF


static func in_trench(x: float, z: float) -> bool:
	return absf(x - TRENCH_X) < TRENCH_HALF and z > TRENCH_END and z <= EQUATOR_Z - EQUATOR_HALF


static func in_dish(x: float, z: float, margin: float = 0.0) -> bool:
	return Vector2(x - DISH.x, z - DISH.z).length() < DISH_RADIUS + margin


func height_at(x: float, z: float) -> float:
	var h := sphere_y(x, z)
	if in_equator(z):
		return h - EQUATOR_DEPTH
	if in_trench(x, z):
		return h - TRENCH_DEPTH
	var d := Vector2(x - DISH.x, z - DISH.z).length() / DISH_RADIUS
	if d < 1.0:
		h -= DISH_DEPTH * (1.0 - d * d)
	return h


func build() -> void:
	rng.seed = 1977
	wind_color = Color(0.6, 1.0, 0.75)
	# Next ring: green running light like the superlaser
	highlight_a = Color(0.3, 1.0, 0.35)
	highlight_b = Color(0.85, 1.0, 0.8)
	highlight_style = 4
	floor_margin = 7.0
	ceiling = 170.0
	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.0, 0.0, 0.01), "horizon_color": Color(0.01, 0.012, 0.025),
			"ground_color": Color(0.0, 0.0, 0.0), "sun_color": Color(1.0, 0.97, 0.9),
			"sun_size": 0.012, "sun_glow": 0.25, "cloud_cover": 0.0, "star_amount": 1.4,
			"nebula_amount": 0.12, "planet_amount": 1.0, "planet_radius": 0.3,
			"planet_dir": Vector3(-0.5, 0.42, -0.76),
			"planet_color_a": Color(0.75, 0.42, 0.2), "planet_color_b": Color(0.45, 0.2, 0.12),
			"moon_dir": Vector3(0.7, 0.35, 0.6), "moon_radius": 0.035,
		},
		# Hard, low sun: long shadows across the superstructures, otherwise almost dark.
		"sun_dir": Vector3(0.62, 0.34, 0.5), "sun_color": Color(0.95, 0.96, 1.0), "sun_energy": 1.5,
		"ambient": 0.6, "ambient_color": Color(0.34, 0.38, 0.48), "fog_color": Color(0.04, 0.05, 0.07), "fog_density": 0.00012, "aerial": 0.0,
		"volumetric": 0.0, "glow": 0.8, "exposure": 1.0, "shadow_distance": 900.0,
	})
	_metal = Mat.detail(Mat.shader("deathstar", {"dish": Vector3(DISH.x, DISH_RADIUS, DISH.z)}), &"metal", 4.0, 0.8)
	_surface()
	_exhaust_port()
	_superlaser()
	_superstructure()
	_trench_details()
	_life()


# ---------------------------------------------------------------- Surface

## Builds the spherical cap as a grid. The grid lines lie exactly on the trench edges; at
## height jumps between two cells, vertical walls are created.
func _surface() -> void:
	var xs := _lines([TRENCH_X - TRENCH_HALF, TRENCH_X + TRENCH_HALF])
	var zs := _lines([EQUATOR_Z - EQUATOR_HALF, EQUATOR_Z + EQUATOR_HALF, TRENCH_END,
			PORT.z - PORT_HALF_Z, PORT.z + PORT_HALF_Z])
	var top := MeshKit.new()
	var walls := MeshKit.new()
	var nx := xs.size() - 1
	var nz := zs.size() - 1
	# Corner heights of each cell: measured at positions moved slightly inwards so that every
	# cell lies unambiguously on top or in the trench.
	var corner := func(x0: float, x1: float, z0: float, z1: float, cx: int, cz: int) -> Vector3:
		var x := x0 if cx == 0 else x1
		var z := z0 if cz == 0 else z1
		var xi := lerpf(x, (x0 + x1) * 0.5, 0.02)
		var zi := lerpf(z, (z0 + z1) * 0.5, 0.02)
		return Vector3(x, height_at(xi, zi), z)
	for i in nx:
		for j in nz:
			var x0 := xs[i]
			var x1 := xs[i + 1]
			var z0 := zs[j]
			var z1 := zs[j + 1]
			var mx := (x0 + x1) * 0.5
			var mz := (z0 + z1) * 0.5
			if mx * mx + mz * mz > EXTENT * EXTENT:
				continue
			var a: Vector3 = corner.call(x0, x1, z0, z1, 0, 0)
			var b: Vector3 = corner.call(x0, x1, z0, z1, 1, 0)
			var c: Vector3 = corner.call(x0, x1, z0, z1, 1, 1)
			var d: Vector3 = corner.call(x0, x1, z0, z1, 0, 1)
			# A hole remains in the trench floor for the exhaust port.
			if not _in_port_cell(mx, mz):
				top.quad_out(a, b, c, d, Vector3.UP, 1.0, 0)
			# Walls to the neighboring cell in +x and +z
			if i + 1 < nx:
				var nb: Vector3 = corner.call(x1, xs[i + 2], z0, z1, 0, 0)
				var nc: Vector3 = corner.call(x1, xs[i + 2], z0, z1, 0, 1)
				if absf(nb.y - b.y) > 1.0 or absf(nc.y - c.y) > 1.0:
					walls.quad_out(b, c, nc, nb, Vector3(1.0 if b.y > nb.y else -1.0, 0, 0))
			if j + 1 < nz:
				var nd: Vector3 = corner.call(x0, x1, z1, zs[j + 2], 0, 0)
				var nc2: Vector3 = corner.call(x0, x1, z1, zs[j + 2], 1, 0)
				if absf(nd.y - d.y) > 1.0 or absf(nc2.y - c.y) > 1.0:
					walls.quad_out(d, c, nc2, nd, Vector3(0, 0, 1.0 if d.y > nd.y else -1.0))
	top.attach(self, _metal)
	walls.attach(self, _metal)


## Evenly spaced grid lines plus the given fixed lines, sorted.
func _lines(extra: Array) -> PackedFloat32Array:
	var list: Array[float] = []
	var v := -EXTENT
	while v <= EXTENT + 0.1:
		var near_extra := false
		for e: float in extra:
			if absf(v - e) < 6.0:
				near_extra = true
		if not near_extra:
			list.append(v)
		v += GRID_CELL
	for e: float in extra:
		list.append(e)
	list.sort()
	return PackedFloat32Array(list)


func _in_port_cell(x: float, z: float) -> bool:
	return absf(x - PORT.x) < TRENCH_HALF and absf(z - PORT.z) < PORT_HALF_Z


# ---------------------------------------------------------------- Exhaust port

## Round shaft in the floor of the narrow trench: floor plate with a hole, collar, deep shaft
## with glowing rings and embers at the bottom.
func _exhaust_port() -> void:
	var floor_y := func(x: float, z: float) -> float: return sphere_y(x, z) - TRENCH_DEPTH
	var plate := MeshKit.new()
	var shaft := MeshKit.new()
	# Angles all the way around; the four corners of the rectangle are included so that the plate fits exactly.
	var angles: Array[float] = []
	for i in 48:
		angles.append(TAU * i / 48.0)
	var corner_angle := atan2(PORT_HALF_Z, TRENCH_HALF)
	for a: float in [corner_angle, PI - corner_angle, PI + corner_angle, TAU - corner_angle]:
		angles.append(a)
	angles.sort()
	var depth := 170.0
	for i in angles.size():
		var a0 := angles[i]
		var a1 := angles[(i + 1) % angles.size()]
		if a1 < a0:
			a1 += TAU
		var ring: Array[Vector3] = []
		var edge: Array[Vector3] = []
		for a: float in [a0, a1]:
			var dir := Vector3(cos(a), 0, sin(a))
			var t := minf(TRENCH_HALF / maxf(absf(dir.x), 0.0001), PORT_HALF_Z / maxf(absf(dir.z), 0.0001))
			var pr := PORT + dir * PORT_RADIUS
			var pe := PORT + dir * t
			ring.append(Vector3(pr.x, floor_y.call(pr.x, pr.z), pr.z))
			edge.append(Vector3(pe.x, floor_y.call(pe.x, pe.z), pe.z))
		plate.quad_out(ring[0], ring[1], edge[1], edge[0], Vector3.UP)
		# Shaft wall (seen from the inside)
		var mid := (a0 + a1) * 0.5
		shaft.quad_out(ring[0], ring[1], ring[1] + Vector3(0, -depth, 0), ring[0] + Vector3(0, -depth, 0),
				Vector3(-cos(mid), 0, -sin(mid)))
	plate.attach(self, _metal)
	shaft.attach(self, Mat.detail(Mat.shader("deathstar", {"base": Color(0.2, 0.2, 0.22), "lights": 0.4}), &"metal", 4.0, 0.8), false)

	var base := Vector3(PORT.x, floor_y.call(PORT.x, PORT.z), PORT.z)
	# Collar around the opening and four supports
	var collar := MeshKit.new()
	collar.torus(base + Vector3(0, 0.6, 0), Basis.IDENTITY, PORT_RADIUS + 1.6, Vector2(2.4, 1.6), 40, 8)
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8.0
		collar.box(base + Vector3(cos(a) * (PORT_RADIUS + 5.0), 1.0, sin(a) * (PORT_RADIUS + 5.0)), Vector3(3.0, 2.4, 5.0), Basis(Vector3.UP, -a + PI * 0.5))
	collar.attach(self, _metal)
	# Glowing rings in the shaft and embers at the bottom
	var rings := MeshKit.new()
	for y: float in [-6.0, -22.0, -44.0, -72.0, -108.0, -150.0]:
		rings.torus(base + Vector3(0, y, 0), Basis.IDENTITY, PORT_RADIUS - 0.5, Vector2(0.7, 0.7), 40, 5)
	rings.attach(self, Mat.glow(Color(1.0, 0.45, 0.12), 5.0, true), false)
	var ember := MeshKit.new()
	ember.cylinder(base + Vector3(0, -depth, 0), base + Vector3(0, -depth + 1.0, 0), PORT_RADIUS, PORT_RADIUS, 32)
	ember.attach(self, Mat.glow(Color(1.0, 0.3, 0.08), 7.0, true), false)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.15)
	glow.light_energy = 14.0
	glow.omni_range = 110.0
	glow.position = base + Vector3(0, 6.0, 0)
	add_child(glow)
	# Pillar of light: warm exhaust air rises from the shaft
	add_beam(base + Vector3(0, 46.0, 0), base + Vector3(0, -30.0, 0), PORT_RADIUS * 0.55, Color(1.0, 0.5, 0.2), 0.28)


# ---------------------------------------------------------------- Superlaser

func _superlaser() -> void:
	var bottom := Vector3(DISH.x, height_at(DISH.x, DISH.z), DISH.z)
	var k := MeshKit.new()
	# Emitter in the middle of the dish
	k.cylinder(bottom + Vector3(0, -2, 0), bottom + Vector3(0, 12, 0), 26.0, 18.0, 16)
	k.cylinder(bottom + Vector3(0, 12, 0), bottom + Vector3(0, 30, 0), 12.0, 5.0, 12)
	for i in 8:
		var a := TAU * i / 8.0
		var dir := Vector3(cos(a), 0, sin(a))
		k.box(bottom + dir * 44.0 + Vector3(0, 3.0, 0), Vector3(40.0, 5.0, 6.0), Basis(Vector3.UP, -a))
	k.attach(self, _metal)
	var lens := MeshKit.new()
	lens.sphere(bottom + Vector3(0, 33.0, 0), Vector3.ONE * 5.5, 8, 14)
	lens.attach(self, Mat.glow(Color(0.35, 1.0, 0.4), 6.0, true), false)
	var halo := MeshKit.new()
	halo.sphere(bottom + Vector3(0, 33.0, 0), Vector3.ONE * 14.0, 8, 14)
	halo.attach(self, Mat.halo(Color(0.3, 1.0, 0.4, 0.2), 1.0), false)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.4, 1.0, 0.45)
	glow.light_energy = 20.0
	glow.omni_range = 260.0
	glow.position = bottom + Vector3(0, 40.0, 0)
	add_child(glow)
	# Eight beam nozzles at the rim of the dish
	var jets := MeshKit.new()
	var tips := MeshKit.new()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := DISH + Vector3(cos(a), 0, sin(a)) * (DISH_RADIUS * 0.78)
		p.y = height_at(p.x, p.z)
		jets.cylinder(p + Vector3(0, -1, 0), p + Vector3(0, 9, 0), 8.0, 4.0, 10)
		tips.sphere(p + Vector3(0, 10.5, 0), Vector3.ONE * 2.2, 5, 8)
	jets.attach(self, _metal)
	tips.attach(self, Mat.glow(Color(0.35, 1.0, 0.4), 4.0, true), false)


# ---------------------------------------------------------------- Superstructures

## Is the position free for superstructures (not in the trench, in the dish or at the track)?
func _free(x: float, z: float, margin: float) -> bool:
	if absf(z - EQUATOR_Z) < EQUATOR_HALF + margin:
		return false
	if absf(x - TRENCH_X) < TRENCH_HALF + margin and z > TRENCH_END - margin and z < EQUATOR_Z:
		return false
	return not in_dish(x, z, margin)


## Boxes, blocks and towers on the surface - standing perpendicular to the sphere.
func _superstructure() -> void:
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(_metal)
	var xfs: Array[Transform3D] = []
	for i in 2600:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 1750.0
		var x := cos(a) * r
		var z := sin(a) * r
		var w := rng.randf_range(14.0, 70.0)
		var d := rng.randf_range(14.0, 70.0)
		if not _free(x, z, maxf(w, d) * 0.75):
			continue
		var cl := path.clearance(x, z)
		var h := rng.randf_range(3.0, 15.0)
		# Away from the track there are tall towers too.
		var tower := cl.x > 150.0 and rng.randf() < 0.12
		if tower:
			w = rng.randf_range(12.0, 24.0)
			d = rng.randf_range(12.0, 24.0)
			h = rng.randf_range(34.0, 80.0)
		var n := normal_at(x, z)
		var right := n.cross(Vector3.BACK).normalized()
		var fwd := right.cross(n).normalized()
		var yaw := Basis(n, rng.randi() % 4 * PI * 0.5 + rng.randf_range(-0.04, 0.04))
		var b := yaw * Basis(right, n, fwd)
		var pos := Vector3(x, sphere_y(x, z) - 1.0, z)
		xfs.append(Transform3D(Basis(b.x * w, b.y * (h + 1.0), b.z * d), pos))
		if tower:
			add_obstacle(Vector2(x, z), Vector2(w, d) * 0.5, pos.y, pos.y + h)
	scatter(mesh, xfs)

	# Gun turrets on both sides of the narrow trench
	var k := MeshKit.new()
	var z := EQUATOR_Z - EQUATOR_HALF - 90.0
	var side := 1.0
	while z > TRENCH_END + 40.0:
		var x := TRENCH_X + side * (TRENCH_HALF + 26.0)
		var base := Vector3(x, sphere_y(x, z), z)
		k.box(base + Vector3(0, 6.0, 0), Vector3(20.0, 12.0, 20.0))
		k.box(base + Vector3(0, 15.0, 0), Vector3(12.0, 6.0, 12.0))
		k.box(base + Vector3(0, 20.0, 0), Vector3(8.0, 4.0, 9.0))
		for s: float in [-1.0, 1.0]:
			k.box(base + Vector3(-side * 6.0, 20.5, s * 2.2), Vector3(13.0, 1.0, 1.0), Basis(Vector3.BACK, side * 0.22))
		z -= 150.0
		side = -side
	k.attach(self, _metal)


## Fittings in the trenches: flat boxes and pipes on the floor, plates on the walls.
## In the narrow trench everything stays low - that is where the dragons fly.
func _trench_details() -> void:
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(_metal)
	var xfs: Array[Transform3D] = []
	# Equatorial trench: wide blocks on the floor, ledges on the walls
	var x := -1500.0
	while x < 1500.0:
		var floor_y := sphere_y(x, EQUATOR_Z) - EQUATOR_DEPTH
		for k in 2:
			var w := rng.randf_range(20.0, 60.0)
			var d := rng.randf_range(16.0, 44.0)
			var z := EQUATOR_Z + rng.randf_range(-EQUATOR_HALF + d * 0.5 + 2.0, EQUATOR_HALF - d * 0.5 - 2.0)
			xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(w, rng.randf_range(4.0, 26.0), d)), Vector3(x + rng.randf_range(-20.0, 20.0), floor_y, z)))
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				var hh := rng.randf_range(8.0, 30.0)
				xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(rng.randf_range(30.0, 70.0), hh, 9.0)),
						Vector3(x, floor_y + rng.randf_range(10.0, EQUATOR_DEPTH - hh - 6.0), EQUATOR_Z + s * (EQUATOR_HALF - 4.5))))
		x += 62.0
	# Narrow trench: low boxes on the floor, flat plates on the walls
	var z := EQUATOR_Z - EQUATOR_HALF - 20.0
	while z > TRENCH_END + 10.0:
		var floor_y := sphere_y(TRENCH_X, z) - TRENCH_DEPTH
		if absf(z - PORT.z) > PORT_HALF_Z + 16.0:
			var w := rng.randf_range(8.0, 22.0)
			xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(w, rng.randf_range(1.0, 2.6), rng.randf_range(10.0, 26.0))),
					Vector3(TRENCH_X + rng.randf_range(-TRENCH_HALF + w * 0.5 + 1.0, TRENCH_HALF - w * 0.5 - 1.0), floor_y, z)))
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.7:
				var hh := rng.randf_range(6.0, 22.0)
				xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, hh, rng.randf_range(12.0, 30.0))),
						Vector3(TRENCH_X + s * (TRENCH_HALF - 1.2), floor_y + rng.randf_range(3.0, TRENCH_DEPTH - hh - 3.0), z)))
		z -= 30.0
	scatter(mesh, xfs)
	# Two pipes lengthwise through the narrow trench
	var pipes := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rr := PackedVector2Array()
		var pz := EQUATOR_Z - EQUATOR_HALF
		while pz >= TRENCH_END:
			pts.append(Vector3(TRENCH_X + s * (TRENCH_HALF - 5.0), sphere_y(TRENCH_X, pz) - TRENCH_DEPTH + 1.2, pz))
			rr.append(Vector2(1.1, 1.1))
			pz -= 40.0
		pipes.loft(pts, rr, 8, Vector3.UP, false)
	pipes.attach(self, Mat.std(Color(0.16, 0.16, 0.18), 0.4, 0.8))


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(0.6, 0.85, 1.0), 4.0, 40.0, 0.45, -9.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# Dark steel ring with red signal panels
		_gate_proto = ring_gate(radius, Mat.std(Color(0.12, 0.12, 0.14), 0.35, 0.9), Mat.glow(Color(1.0, 0.16, 0.1), 5.0))
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(0.75, 1.0, 0.8))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Star cookie: glowing five-pointed star
		_treat_proto = Node3D.new()
		var star := MeshKit.new()
		star.sphere(Vector3.ZERO, Vector3(1.4, 1.4, 0.7), 6, 10)
		for i in 5:
			var a := TAU * i / 5.0 + PI * 0.5
			var dir := Vector3(cos(a), sin(a), 0)
			star.spike(dir * 0.8, dir * 1.9, dir * 3.1, Vector2(0.95, 0.45), 6, Vector3.BACK)
		star.attach(_treat_proto, Mat.glow(Color(0.55, 0.85, 1.0), 3.0), false)
		var halo := MeshKit.new()
		halo.sphere(Vector3.ZERO, Vector3.ONE * 4.6, 8, 14)
		halo.attach(_treat_proto, Mat.halo(Color(0.5, 0.8, 1.0, 0.18), 1.0), false)
	return _treat_proto.duplicate()


# ---------------------------------------------------------------- Life

## A point `lift` metres above the surface (trenches and dish included).
func _above(x: float, z: float, lift: float) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)


## Fighter squadrons on patrol, shuttles on their lanes, service droids on the surface and in
## the trenches.
func _life() -> void:
	begin_life(0.12)
	var grey := [Color(0.62, 0.64, 0.68), Color(0.5, 0.52, 0.56), Color(0.72, 0.72, 0.74)]
	# Squadrons: each a tight group on one circle
	var squad := {"size": Vector2(1.5, 1.7), "tints": grey, "spread": 0.025, "height": 5.0}
	var patrols := [[0, 260, 0, 330], [-520, 170, -180, 300], [300, 190, -300, 260], [200, 300, 500, 420], [-300, 380, 300, 520]]
	for i in patrols.size():
		var p: Array = patrols[i]
		squad["dir"] = 1.0 if i % 2 == 0 else -1.0
		for wing in 3:
			# Three groups of four, spread around the circle
			var before := life.things.size()
			life.circle(&"fighter", Vector3(p[0], p[1], p[2]), p[3], 4, 55.0, squad)
			for n in range(before, life.things.size()):
				var t: Dictionary = life.things[n]
				t["start"] = wing / 3.0 + (n - before) * 0.006 + i * 0.07
				t["speed"] = float(squad["dir"]) * 55.0 / float(p[3])
	# Fighters race through the equatorial trench, shuttles fly above it
	var chase := {"size": Vector2(1.4, 1.6), "tints": grey, "spread": 14.0, "back": true, "side": 22.0}
	for x: float in [-1100.0, -500.0, 100.0, 700.0]:
		life.lane(&"fighter", _above(x, EQUATOR_Z, 34.0), _above(x + 600.0, EQUATOR_Z, 34.0), 4, 70.0, chase)
	var shuttle := {"size": Vector2(1.6, 2.0), "tints": [Color(0.85, 0.85, 0.88), Color(0.7, 0.72, 0.76)], "back": true, "side": 16.0}
	life.lane(&"shuttle", Vector3(-1300, 150, EQUATOR_Z + 170.0), Vector3(1300, 150, EQUATOR_Z + 170.0), 8, 26.0, shuttle)
	life.lane(&"shuttle", Vector3(-700, 240, -1300), Vector3(-640, 240, 1300), 6, 26.0, shuttle)
	life.lane(&"shuttle", Vector3(-1300, 330, -520), Vector3(1300, 330, -460), 6, 26.0, shuttle)
	# Service droids: on the floor of the equatorial trench and on the surface near the track
	var droid := {"size": Vector2(2.2, 3.0), "tints": [Color(0.75, 0.75, 0.78), Color(0.85, 0.6, 0.2), Color(0.5, 0.6, 0.75)], "back": true, "side": 3.0, "spread": 2.0}
	var x := -960.0
	while x < 960.0:
		for dz: float in [-40.0, 0.0, 40.0]:
			ground_lane(&"droid", Vector2(x, EQUATOR_Z + dz), Vector2(x + 115.0, EQUATOR_Z + dz), 4, 5.0, droid, 0.3)
		x += 120.0
	for i in 60:
		var p := Vector2(rng.randf_range(-900.0, 900.0), rng.randf_range(-800.0, 250.0))
		var d := Vector2.from_angle(rng.randi() % 4 * PI * 0.5) * 55.0
		if not _free(p.x, p.y, 20.0) or not _free(p.x + d.x, p.y + d.y, 20.0) or not _free(p.x + d.x * 2.0, p.y + d.y * 2.0, 20.0):
			continue
		ground_lane(&"droid", p, p + d * 2.0, 4, 5.0, droid, 0.3)
	life.commit()
