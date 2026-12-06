extends WorldBase
## World 3 - Berlin: rebuilt scaled down and simplified. From west to east lie
## Siegessaeule, Tiergarten, Brandenburger Tor, Reichstag, Unter den Linden, Spree,
## Berliner Dom and Fernsehturm. North is -z, east +x.

const GRID := 70.0
const TOR := Vector3(0, 0, 0)
const SAEULE := Vector3(-820, 0, 0)
const REICHSTAG := Vector3(60, 0, -170)
const DOM := Vector3(720, 0, -20)
const TURM := Vector3(980, 0, -40)
const RATHAUS := Vector3(905, 0, 95)
## Tiergarten: min x, min z, max x, max z
const PARK := Vector4(-1150, -330, -70, 330)

var _sandstone: ShaderMaterial
var _stone: ShaderMaterial
var _copper: StandardMaterial3D
var _gold: StandardMaterial3D
var _river: Array[Vector3] = []


func build() -> void:
	rng.seed = 1237
	wind_color = Color(0.9, 0.95, 1.0)
	# Next ring: golden pulse
	highlight_a = Color(1.0, 0.86, 0.2)
	highlight_b = Color(1.0, 1.0, 0.85)
	highlight_style = 0
	floor_margin = 9.0
	ceiling = 480.0
	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.14, 0.36, 0.78), "horizon_color": Color(0.72, 0.83, 0.94),
			"ground_color": Color(0.4, 0.42, 0.44), "sun_color": Color(1.0, 0.95, 0.85),
			"cloud_cover": 0.42, "cloud_shade": Color(0.6, 0.66, 0.76),
		},
		"sun_dir": Vector3(-0.35, 0.7, 0.55), "sun_color": Color(1.0, 0.96, 0.88), "sun_energy": 1.9,
		"ambient": 1.0, "fog_color": Color(0.76, 0.84, 0.93), "fog_density": 0.00028, "aerial": 0.6,
		"volumetric": 0.0003, "glow": 0.35, "shadow_distance": 900.0,
	})
	_sandstone = Mat.surface(1, Color(0.78, 0.7, 0.55), Color(0.66, 0.58, 0.45), 0.35, 0.85, &"ashlar", 1.5)
	_stone = Mat.surface(1, Color(0.62, 0.6, 0.56), Color(0.5, 0.48, 0.45), 0.3, 0.85, &"ashlar", 1.5)
	_copper = Mat.std(Color(0.32, 0.62, 0.52), 0.55, 0.3)
	_gold = Mat.std(Color(1.0, 0.78, 0.25), 0.25, 1.0)
	_gold.emission_enabled = true
	_gold.emission = Color(1.0, 0.7, 0.2)
	_gold.emission_energy_multiplier = 0.35

	flat_ground(4200.0, Mat.detail(Mat.shader("city_ground", {"grid": GRID, "park": PARK}), &"asphalt", 2.0))
	_spree()
	_brandenburger_tor()
	_siegessaeule()
	_reichstag()
	_dom()
	_fernsehturm()
	_rathaus_und_hochhaeuser()
	_blocks()
	_trees()
	_life()


func _near_river(x: float, z: float, margin: float) -> bool:
	var p := Vector2(x, z)
	for i in _river.size() - 1:
		var a := Vector2(_river[i].x, _river[i].z)
		var b := Vector2(_river[i + 1].x, _river[i + 1].z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a + (b - a) * t) < margin:
			return true
	return false


func _spree() -> void:
	var ctrl := [[-1500, -420], [-900, -350], [-500, -330], [-150, -300], [150, -290], [380, -210],
			[590, -120], [760, -75], [900, 0], [1010, 150], [1200, 260], [1700, 330]]
	for i in ctrl.size() - 1:
		for k in 6:
			var a := Vector2(ctrl[i][0], ctrl[i][1])
			var b := Vector2(ctrl[i + 1][0], ctrl[i + 1][1])
			var p := a.lerp(b, k / 6.0)
			_river.append(Vector3(p.x, 0.5, p.y))
	ribbon(_river, 48.0, Mat.shader("water", {"wave_scale": 0.25, "wave_strength": 0.25,
			"deep_color": Color(0.05, 0.14, 0.16), "shallow_color": Color(0.14, 0.32, 0.3)}))
	# Bridges
	var k := MeshKit.new()
	for i in [9, 20, 31, 40, 50]:
		var p := _river[i]
		var dir := (_river[i + 1] - _river[i - 1]).normalized()
		var b := Basis.looking_at(Vector3(dir.z, 0, -dir.x), Vector3.UP)
		k.box(p + Vector3(0, 3.0, 0), Vector3(16, 2.0, 62), b, 0.3)
		for s: float in [-1.0, 1.0]:
			k.box(p + Vector3(0, 0.5, 0) + b.z * s * 12.0, Vector3(14, 6, 4), b, 0.3)
	k.attach(self, _stone)


# ---------------------------------------------------------------- Landmarks

func _brandenburger_tor() -> void:
	# Six rows of columns, on top the attic with the Quadriga. The passages face east/west.
	var k := MeshKit.new()
	var width := 104.0
	var depth := 18.0
	for i in 6:
		var z := -width * 0.5 + 6.0 + i * (width - 12.0) / 5.0
		for sx: float in [-1.0, 1.0]:
			k.cylinder(Vector3(sx * depth * 0.32, 0, z), Vector3(sx * depth * 0.32, 27, z), 2.6, 2.3, 12)
		k.box(Vector3(0, 13.5, z), Vector3(depth * 0.5, 27, 3.0))
	k.box(Vector3(0, 29.5, 0), Vector3(depth + 2.0, 5.0, width + 2.0), Basis.IDENTITY, 0.3)
	k.box(Vector3(0, 35.5, 0), Vector3(depth - 3.0, 7.0, width * 0.42), Basis.IDENTITY, 0.3)
	# Gatehouses left and right
	for sz: float in [-1.0, 1.0]:
		k.box(Vector3(0, 9.0, sz * (width * 0.5 + 16.0)), Vector3(22, 18, 26), Basis.IDENTITY, 0.3)
		k.gable(Vector3(0, 18.0, sz * (width * 0.5 + 16.0)), Vector3(26, 5, 22), Basis(Vector3.UP, PI * 0.5), 1.0)
	k.attach(self, _sandstone)
	# Quadriga: chariot, four horses, goddess of victory with staff (green bronze), facing east
	var q := MeshKit.new()
	q.box(Vector3(-2.0, 40.5, 0), Vector3(5, 3, 6))
	for i in 4:
		var z := -6.0 + i * 4.0
		q.sphere(Vector3(4.0, 42.0, z), Vector3(3.4, 1.9, 1.3), 5, 8)
		q.cylinder(Vector3(6.4, 42.5, z), Vector3(7.6, 45.4, z), 0.9, 0.6, 6)
		q.sphere(Vector3(8.2, 45.6, z), Vector3(1.3, 0.8, 0.7), 4, 6)
		for lx: float in [2.0, 6.0]:
			q.cylinder(Vector3(lx, 39.0, z), Vector3(lx, 41.4, z), 0.35, 0.4, 5)
	q.cylinder(Vector3(-2.0, 42.0, 0), Vector3(-2.0, 48.0, 0), 1.3, 0.8, 8)
	q.sphere(Vector3(-2.0, 49.0, 0), Vector3.ONE * 1.1, 5, 8)
	q.cylinder(Vector3(-0.6, 44.0, 1.6), Vector3(-0.6, 54.0, 1.6), 0.18, 0.18, 5)
	q.sphere(Vector3(-0.6, 54.6, 1.6), Vector3(1.4, 1.4, 0.3), 4, 8)
	q.attach(self, _copper)
	add_obstacle(Vector2(0, 0), Vector2(11, 56), 0.0, 44.0)


func _siegessaeule() -> void:
	var c := SAEULE
	var k := MeshKit.new()
	var red := MeshKit.new()
	# Roundabout "Grosser Stern"
	var road := MeshKit.new()
	road.cylinder(c + Vector3(0, 0.2, 0), c + Vector3(0, 0.6, 0), 70.0, 70.0, 40)
	road.attach(self, Mat.std_photo(Color(0.14, 0.14, 0.15), 0.9, &"asphalt", 2.0), false)
	red.cylinder(c + Vector3(0, 0.6, 0), c + Vector3(0, 7.5, 0), 24.0, 22.0, 24)
	for i in 16:
		var a := TAU * i / 16.0
		k.cylinder(c + Vector3(cos(a) * 15.0, 7.5, sin(a) * 15.0), c + Vector3(cos(a) * 15.0, 17.0, sin(a) * 15.0), 1.0, 0.9, 8)
	k.cylinder(c + Vector3(0, 17.0, 0), c + Vector3(0, 19.5, 0), 17.5, 17.5, 24)
	red.cylinder(c + Vector3(0, 7.5, 0), c + Vector3(0, 17.0, 0), 9.0, 9.0, 16)
	# Column shaft in four drums with golden rings
	var gold := MeshKit.new()
	for i in 4:
		var y0 := 19.5 + i * 12.5
		k.cylinder(c + Vector3(0, y0, 0), c + Vector3(0, y0 + 12.5, 0), 5.2 - i * 0.35, 4.9 - i * 0.35, 16)
		gold.torus(c + Vector3(0, y0 + 0.6, 0), Basis.IDENTITY, 5.4 - i * 0.35, Vector2(0.5, 0.8), 20, 6)
	k.cylinder(c + Vector3(0, 69.5, 0), c + Vector3(0, 71.5, 0), 7.0, 7.0, 16)
	# Viktoria ("Goldelse") with wings, wreath and staff
	var top := c + Vector3(0, 71.5, 0)
	gold.spike(top, top + Vector3(0, 5.0, 0), top + Vector3(0, 10.5, 0), Vector2(2.6, 2.6), 8)
	gold.sphere(top + Vector3(0, 11.2, 0), Vector3.ONE * 1.3, 5, 8)
	for sz: float in [-1.0, 1.0]:
		gold.spike(top + Vector3(-0.6, 8.0, sz * 0.8), top + Vector3(-3.5, 10.5, sz * 3.2), top + Vector3(-5.0, 14.5, sz * 5.6), Vector2(0.4, 2.2), 6)
	gold.cylinder(top + Vector3(1.0, 8.5, 1.2), top + Vector3(3.4, 13.5, 1.6), 0.3, 0.3, 5)
	gold.torus(top + Vector3(3.8, 14.6, 1.6), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP), 1.3, Vector2(0.25, 0.25), 12, 5)
	k.attach(self, _stone)
	red.attach(self, Mat.surface(1, Color(0.55, 0.3, 0.24), Color(0.45, 0.24, 0.2), 0.3, 0.85, &"brick", 3.0))
	gold.attach(self, _gold)
	add_obstacle(Vector2(c.x, c.z), Vector2(9, 9), 0.0, 88.0)


func _reichstag() -> void:
	var c := REICHSTAG
	var k := MeshKit.new()
	k.box(c + Vector3(0, 15, 0), Vector3(150, 30, 104), Basis.IDENTITY, 0.25)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(c + Vector3(sx * 64, 21, sz * 41), Vector3(24, 42, 24), Basis.IDENTITY, 0.25)
			k.box(c + Vector3(sx * 64, 43.5, sz * 41), Vector3(27, 3, 27), Basis.IDENTITY, 0.25)
	# Portico with columns and pediment on the west side
	for i in 6:
		k.cylinder(c + Vector3(-82, 2, -20 + i * 8.0), c + Vector3(-82, 26, -20 + i * 8.0), 1.9, 1.7, 10)
	k.box(c + Vector3(-80, 28, 0), Vector3(12, 4, 50), Basis.IDENTITY, 0.25)
	k.gable(c + Vector3(-80, 30, 0), Vector3(50, 9, 12), Basis(Vector3.UP, PI * 0.5), 0.0)
	k.attach(self, _stone)
	# Glass dome with ribs
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 0.9, 0.42)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.6
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var kd := MeshKit.new()
	var pts := PackedVector3Array()
	var rr := PackedVector2Array()
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		pts.append(c + Vector3(0, 30 + sin(a) * 23.0, 0))
		rr.append(Vector2(maxf(cos(a) * 20.0, 2.5), maxf(cos(a) * 20.0, 2.5)))
	kd.loft(pts, rr, 24, Vector3.BACK, false)
	kd.attach(self, glass, false)
	var kr := MeshKit.new()
	for i in 6:
		var a := PI * 0.5 * i / 6.0
		kr.torus(c + Vector3(0, 30 + sin(a) * 23.0, 0), Basis.IDENTITY, cos(a) * 20.0 + 0.2, Vector2(0.35, 0.35), 24, 4)
	kr.cylinder(c + Vector3(0, 30, 0), c + Vector3(0, 50, 0), 3.0, 1.2, 10)
	kr.attach(self, Mat.std(Color(0.82, 0.85, 0.88), 0.25, 0.9))
	add_obstacle(Vector2(c.x, c.z), Vector2(77, 54), 0.0, 32.0)
	add_obstacle(Vector2(c.x, c.z), Vector2(20, 20), 32.0, 54.0)


func _dom() -> void:
	var c := DOM
	var k := MeshKit.new()
	var green := MeshKit.new()
	var gold := MeshKit.new()
	k.box(c + Vector3(0, 16, 0), Vector3(76, 32, 92), Basis.IDENTITY, 0.25)
	k.cylinder(c + Vector3(0, 32, 0), c + Vector3(0, 50, 0), 25.0, 24.0, 24)
	# Main dome with lantern and cross
	green.sphere(c + Vector3(0, 50, 0), Vector3(25, 27, 25), 8, 24)
	k.cylinder(c + Vector3(0, 76, 0), c + Vector3(0, 84, 0), 3.6, 3.0, 10)
	green.sphere(c + Vector3(0, 85, 0), Vector3(3.6, 3.6, 3.6), 5, 10)
	gold.cylinder(c + Vector3(0, 88, 0), c + Vector3(0, 97, 0), 0.4, 0.4, 5)
	gold.box(c + Vector3(0, 94.5, 0), Vector3(0.6, 0.6, 4.0))
	# Four corner towers with small domes
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var t := c + Vector3(sx * 34, 0, sz * 40)
			k.cylinder(t, t + Vector3(0, 48, 0), 8.0, 7.2, 12)
			green.sphere(t + Vector3(0, 48, 0), Vector3(7.6, 9.0, 7.6), 6, 12)
			gold.cylinder(t + Vector3(0, 56, 0), t + Vector3(0, 61, 0), 0.3, 0.3, 5)
	k.attach(self, _stone)
	green.attach(self, _copper)
	gold.attach(self, _gold)
	add_obstacle(Vector2(c.x, c.z), Vector2(42, 50), 0.0, 60.0)
	add_obstacle(Vector2(c.x, c.z), Vector2(20, 20), 60.0, 96.0)
	# Museumsinsel: Altes Museum with colonnade
	var m := MeshKit.new()
	m.box(c + Vector3(-10, 10, -110), Vector3(86, 20, 54), Basis.IDENTITY, 0.25)
	for i in 14:
		m.cylinder(c + Vector3(-50 + i * 6.2, 1, -80), c + Vector3(-50 + i * 6.2, 17, -80), 1.2, 1.1, 8)
	m.box(c + Vector3(-10, 19, -80), Vector3(88, 4, 8), Basis.IDENTITY, 0.25)
	m.attach(self, _sandstone)


func _fernsehturm() -> void:
	var c := TURM
	var concrete := MeshKit.new()
	concrete.cylinder(c, c + Vector3(0, 6, 0), 34.0, 34.0, 6)
	var sm := MeshKit.smooth_path(
			PackedVector3Array([c + Vector3(0, 6, 0), c + Vector3(0, 60, 0), c + Vector3(0, 195, 0)]),
			PackedVector2Array([Vector2(13, 13), Vector2(8.5, 8.5), Vector2(5.0, 5.0)]), 6)
	concrete.loft(sm[0], sm[1], 20, Vector3.BACK, true)
	concrete.cylinder(c + Vector3(0, 222, 0), c + Vector3(0, 236, 0), 4.5, 3.2, 12)
	concrete.attach(self, Mat.std_photo(Color(0.74, 0.74, 0.72), 0.7, &"concrete", 2.0))
	# Stainless steel sphere with a dark band of windows
	var ball := MeshKit.new()
	ball.smooth = false
	ball.sphere(c + Vector3(0, 208, 0), Vector3(17, 17, 17), 12, 28)
	ball.attach(self, Mat.std(Color(0.8, 0.82, 0.86), 0.22, 0.95))
	var band := MeshKit.new()
	band.cylinder(c + Vector3(0, 204.5, 0), c + Vector3(0, 208.0, 0), 17.25, 17.25, 28, false)
	band.attach(self, Mat.std(Color(0.05, 0.07, 0.1), 0.1, 0.8))
	# Red-and-white striped antenna
	var red := MeshKit.new()
	var white := MeshKit.new()
	for i in 8:
		var kit := red if i % 2 == 0 else white
		var y0 := 236.0 + i * 9.5
		kit.cylinder(c + Vector3(0, y0, 0), c + Vector3(0, y0 + 9.5, 0), 2.4 - i * 0.24, 2.2 - i * 0.24, 8, false)
	red.attach(self, Mat.std(Color(0.85, 0.12, 0.1), 0.5))
	white.attach(self, Mat.std(Color(0.95, 0.95, 0.95), 0.5))
	var lamp := MeshKit.new()
	lamp.sphere(c + Vector3(0, 313, 0), Vector3.ONE * 1.6, 5, 8)
	lamp.attach(self, Mat.glow(Color(1.0, 0.15, 0.1), 6.0, true), false)
	add_obstacle(Vector2(c.x, c.z), Vector2(12, 12), 0.0, 190.0)
	add_obstacle(Vector2(c.x, c.z), Vector2(17, 17), 190.0, 226.0)
	add_obstacle(Vector2(c.x, c.z), Vector2(4, 4), 226.0, 312.0)


func _rathaus_und_hochhaeuser() -> void:
	# Rotes Rathaus
	var c := RATHAUS
	var brick := MeshKit.new()
	brick.box(c + Vector3(0, 13, 0), Vector3(96, 26, 84), Basis.IDENTITY, 0.25)
	brick.box(c + Vector3(0, 40, -30), Vector3(18, 54, 18), Basis.IDENTITY, 0.25)
	brick.box(c + Vector3(0, 70, -30), Vector3(13, 10, 13), Basis.IDENTITY, 0.25)
	brick.attach(self, Mat.surface(1, Color(0.62, 0.22, 0.16), Color(0.5, 0.17, 0.13), 0.5, 0.85, &"brick", 3.0))
	add_obstacle(Vector2(c.x, c.z - 30), Vector2(10, 10), 0.0, 76.0)
	# High-rises at Alexanderplatz and at Potsdamer Platz
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(Mat.detail(Mat.shader("block", {"window_size": Vector2(3.2, 3.4), "glassiness": 0.8}), &"concrete", 2.0))
	var towers := [
		[1110, -190, 44, 124, 44, Color(0.72, 0.78, 0.84)], [1180, -60, 60, 60, 36, Color(0.7, 0.72, 0.74)],
		[60, 430, 34, 104, 40, Color(0.5, 0.26, 0.2)], [130, 470, 36, 100, 36, Color(0.62, 0.75, 0.85)],
		[10, 500, 40, 92, 44, Color(0.8, 0.82, 0.84)], [170, 400, 30, 70, 30, Color(0.75, 0.7, 0.62)],
		[-230, -260, 70, 36, 46, Color(0.92, 0.92, 0.9)],
	]
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	for t: Array in towers:
		xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(t[2], t[3], t[4])), Vector3(t[0], 0, t[1])))
		var col: Color = t[5]
		col.a = rng.randf()
		cols.append(col)
		add_obstacle(Vector2(t[0], t[1]), Vector2(t[2], t[4]) * 0.5, 0.0, t[3])
	scatter(mesh, xfs, cols)


# ---------------------------------------------------------------- City and park

func _free_for_block(x: float, z: float) -> bool:
	if x > PARK.x - 30.0 and x < PARK.z + 30.0 and z > PARK.y - 30.0 and z < PARK.w + 30.0:
		return false
	if _near_river(x, z, 62.0):
		return false
	# Unter den Linden and Pariser Platz stay clear
	if absf(z) < 46.0 and x > -80.0 and x < 780.0:
		return false
	for c: Vector3 in [TOR, REICHSTAG, DOM, TURM, RATHAUS]:
		if Vector2(x - c.x, z - c.z).length() < 120.0:
			return false
	for t: Array in [[1110, -190], [1180, -60], [80, 450], [-230, -260]]:
		if Vector2(x - t[0], z - t[1]).length() < 85.0:
			return false
	return true


func _blocks() -> void:
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(Mat.detail(Mat.shader("block"), &"plaster", 3.0))
	var palette := [Color(0.86, 0.8, 0.66), Color(0.78, 0.76, 0.72), Color(0.82, 0.7, 0.56), Color(0.72, 0.6, 0.52),
			Color(0.9, 0.88, 0.82), Color(0.68, 0.72, 0.74), Color(0.8, 0.62, 0.5)]
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	for gx in range(-26, 28):
		for gz in range(-17, 18):
			var x := gx * GRID
			var z := gz * GRID
			if not _free_for_block(x, z) or rng.randf() < 0.06:
				continue
			var h := rng.randf_range(17.0, 27.0)
			# Closed perimeter block development: four wings around a courtyard
			var col: Color = palette[rng.randi() % palette.size()].darkened(0.28)
			for side in 4:
				var b := Basis(Vector3.UP, side * PI * 0.5)
				var c := col
				c.a = rng.randf()
				var hh := h + rng.randf_range(-2.0, 2.0)
				xfs.append(Transform3D(b.scaled(Vector3(52.0, hh, 13.0)), Vector3(x, 0, z) + b.z * 19.5))
				cols.append(c)
	scatter(mesh, xfs, cols)


func _trees() -> void:
	var list: Array[Transform3D] = []
	# Tiergarten
	for i in 2600:
		var x := rng.randf_range(PARK.x, PARK.z)
		var z := rng.randf_range(PARK.y, PARK.w)
		if absf(z) < 26.0 or Vector2(x - SAEULE.x, z - SAEULE.z).length() < 78.0:
			continue
		var s := rng.randf_range(1.0, 1.9)
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)), Vector3(x, 0, z)))
	# Linden trees along the avenue
	var x := -60.0
	while x < 700.0:
		for sz: float in [-1.0, 1.0]:
			if absf(x) > 70.0:
				list.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, 1.2, 1.2)), Vector3(x, 0, sz * 24.0)))
		x += 22.0
	scatter(round_tree_mesh(), list)


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(1.0, 0.85, 0.2), 4.0, 30.0, 0.6, -3.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# Steel ring with yellow light panels (Berlin traffic yellow)
		_gate_proto = ring_gate(radius, Mat.std(Color(0.3, 0.32, 0.36), 0.35, 0.85), Mat.glow(Color(1.0, 0.82, 0.1), 3.5))
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(1.0, 0.9, 0.3))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Berlin doughnut (Pfannkuchen) with icing
		_treat_proto = Node3D.new()
		var dough := MeshKit.new()
		dough.sphere(Vector3.ZERO, Vector3(2.4, 1.6, 2.4), 8, 16)
		var m := Mat.glow(Color(0.82, 0.5, 0.16), 0.5)
		m.roughness = 0.5
		dough.attach(_treat_proto, m, false)
		var band := MeshKit.new()
		band.cylinder(Vector3(0, -0.22, 0), Vector3(0, 0.22, 0), 2.43, 2.43, 16, false)
		band.attach(_treat_proto, Mat.glow(Color(0.98, 0.84, 0.5), 0.5), false)
		var sugar := MeshKit.new()
		sugar.sphere(Vector3(0, 0.75, 0), Vector3(1.75, 0.95, 1.75), 6, 14)
		sugar.attach(_treat_proto, Mat.glow(Color(1.0, 1.0, 1.0), 0.7), false)
		var halo := MeshKit.new()
		halo.sphere(Vector3.ZERO, Vector3.ONE * 4.6, 8, 14)
		halo.attach(_treat_proto, Mat.halo(Color(1.0, 0.8, 0.3, 0.18), 1.0), false)
	return _treat_proto.duplicate()


# ---------------------------------------------------------------- Life

const PAINT := [Color(0.85, 0.85, 0.88), Color(0.15, 0.15, 0.18), Color(0.6, 0.62, 0.66), Color(0.7, 0.1, 0.1),
		Color(0.15, 0.3, 0.6), Color(0.9, 0.9, 0.85), Color(0.2, 0.4, 0.3)]
const COATS := [Color(0.25, 0.3, 0.45), Color(0.6, 0.2, 0.2), Color(0.85, 0.8, 0.7), Color(0.3, 0.45, 0.35),
		Color(0.15, 0.15, 0.18), Color(0.8, 0.6, 0.25), Color(0.5, 0.35, 0.55)]


## Cars and yellow double-deckers on the avenue and in the streets, people on Pariser Platz, on
## Unter den Linden and in the Tiergarten, excursion boats on the Spree, birds over the park.
func _life() -> void:
	begin_life()
	var car := {"back": true, "side": 4.5, "spread": 1.2, "size": Vector2(1.5, 1.7), "tints": PAINT}
	var bus := {"back": true, "side": 9.5, "size": Vector2(1.3, 1.4), "tints": [Color(0.95, 0.78, 0.1)]}
	var folk := {"back": true, "spread": 2.0, "size": Vector2(1.7, 2.0), "tints": COATS}
	# The avenue: Strasse des 17. Juni west of the gate, Unter den Linden east of it
	life.lane(&"car", Vector3(-1120, 0.1, 0), Vector3(-880, 0.1, 0), 8, 13.0, car)
	life.lane(&"car", Vector3(-760, 0.1, 0), Vector3(-60, 0.1, 0), 26, 13.0, car)
	life.lane(&"car", Vector3(70, 0.1, 0), Vector3(770, 0.1, 0), 26, 12.0, car)
	life.lane(&"bus", Vector3(-760, 0.1, 0), Vector3(-60, 0.1, 0), 4, 10.0, bus)
	life.lane(&"bus", Vector3(70, 0.1, 0), Vector3(770, 0.1, 0), 5, 10.0, bus)
	# Streets between the blocks south of the avenue
	car["side"] = 2.6
	for g: float in [1.5, 3.5, 5.5]:
		life.lane(&"car", Vector3(-40, 0.1, g * GRID), Vector3(840, 0.1, g * GRID), 16, 11.0, car)
	for g: float in [1.5, 3.5, 5.5, 7.5, 9.5]:
		life.lane(&"car", Vector3(g * GRID, 0.1, 60), Vector3(g * GRID, 0.1, 620), 10, 11.0, car)
	# People: Pariser Platz, both sides of Unter den Linden, the paths of the Tiergarten
	life.lane(&"person", Vector3(18, 0.1, -34), Vector3(18, 0.1, 34), 10, 1.4, folk)
	life.lane(&"person", Vector3(52, 0.1, -36), Vector3(52, 0.1, 36), 10, 1.4, folk)
	for sz: float in [-1.0, 1.0]:
		life.lane(&"person", Vector3(70, 0.1, sz * 33.0), Vector3(700, 0.1, sz * 33.0), 44, 1.4, folk)
		life.lane(&"person", Vector3(-760, 0.1, sz * 21.0), Vector3(-70, 0.1, sz * 21.0), 30, 1.4, folk)
	for z: float in [-190.0, -90.0, 110.0, 210.0]:
		life.lane(&"person", Vector3(-1050, 0.1, z), Vector3(-120, 0.1, z), 22, 1.4, folk)
	life.lane(&"person", Vector3(-800, 0.1, 60), Vector3(-880, 0.1, 0), 4, 1.4, folk)
	# Excursion boats on the Spree, from bend to bend
	var boat := {"size": Vector2(1.0, 1.2), "tints": [Color(0.2, 0.4, 0.7), Color(0.8, 0.2, 0.2), Color(0.9, 0.9, 0.9)]}
	var bends := [[-1500, -420], [-900, -350], [-500, -330], [-150, -300], [150, -290], [380, -210], [590, -120], [760, -75], [900, 0]]
	for i in bends.size() - 1:
		var a := Vector3(bends[i][0], 0.3, bends[i][1])
		var b := Vector3(bends[i + 1][0], 0.3, bends[i + 1][1])
		boat["side"] = 9.0
		if i % 2 == 0:
			life.lane(&"boat", a, b, 1, 4.0, boat)
		else:
			life.lane(&"boat", b, a, 1, 4.0, boat)
	# Birds: flocks over the Tiergarten, gulls over the river, pigeons at the gate
	var bird := {"size": Vector2(1.8, 2.4), "tints": [Color(0.2, 0.2, 0.22), Color(0.45, 0.45, 0.5), Color(0.9, 0.9, 0.9)], "height": 20.0}
	for c: Vector3 in [Vector3(-420, 55, -170), Vector3(-640, 70, 150), Vector3(-260, 60, 180), Vector3(-900, 65, -120),
			Vector3(0, 48, 0), Vector3(300, 50, -280), Vector3(700, 60, -70)]:
		life.circle(&"bird", c, 55.0, 12, 10.0, bird)
	life.commit()
