class_name PigeonWorld
extends WorldBase
## World 8 - Taubenstadt: a big city in the afternoon. In the middle lies the market square with
## a large fountain and many market stalls; flocks of pigeons circle everywhere.
## The track crosses itself above the fountain at two heights.

const GRID := 70.0
const PLAZA_RADIUS := 150.0
const FOUNTAIN_RADIUS := 34.0
const TOWN_HALL := Vector3(40.0, 0.0, -212.0)
const CATHEDRAL := Vector3(-310.0, 0.0, -70.0)
## Park: min x, min z, max x, max z
const PARK := Vector4(250.0, 40.0, 430.0, 220.0)

## How many pigeons are flying or sitting (for tests and display).
var flying_pigeons := 0
var sitting_pigeons := 0
var stalls := 0
## Flocks: x, y, z = center of the circular path, w = path radius.
var flocks: Array[Vector4] = []

## A dragon counts as flying below a flock up to this many metres under it.
const UNDER := 45.0
## Seconds a dropping falls, the height it starts at above the dragon, and how much dirtier one makes it.
const FALL_SECONDS := 0.45
const FALL_HEIGHT := 14.0
const SOIL_PER_HIT := 0.125
const HIT_TEXT := "Platsch! Taubendreck!"

## How often pigeons have cooed at a player and how many droppings have hit dragons.
var coos := 0
var hits := 0
## The droppings in the air: {node, racer, time}.
var droppings: Array[Dictionary] = []

## The clock of the flocks in seconds: the shader and pigeon_position() both follow it.
var flight_time := 0.0
## Pigeons that fell out of the sky as roast chickens (fire) or frozen packs (ice).
var roasted := 0
var frozen := 0
## What is falling right now: {"node", "velocity", "spin", "time"}.
var falling: Array[Dictionary] = []

const ROAST_TEXT := "Brathähnchen!"
const FROZEN_TEXT := "Tiefkühltaube!"
const PACK_TEXT := "TAUBE\ntiefgekühlt"
const FALL_GRAVITY := 22.0
const FALL_LIMIT := 8.0
## How much larger than a pigeon the falling things are (to be seen from a dragon).
const FALL_SIZE := 2.4

# Every flying pigeon, in the order of the MultiMesh.
var _fly_centre := PackedVector3Array()
var _fly_size := PackedFloat32Array()
var _fly_radius := PackedFloat32Array()
var _fly_speed := PackedFloat32Array()
var _fly_start := PackedFloat32Array()
var _fly_gone := PackedByteArray()
## First pigeon of each flock (one more entry than flocks: the end of the last one).
var _flock_first := PackedInt32Array()
var _pigeon_mm: MultiMesh
var _pigeon_material: ShaderMaterial
var _roast_mesh: Mesh
var _pack_mesh: Mesh

var _coo_wait: Dictionary = {}
var _drop_wait: Dictionary = {}
var _dropping_mesh: Mesh

var _stone: ShaderMaterial
var _sand: ShaderMaterial


func build() -> void:
	rng.seed = 4711
	wind_color = Color(1.0, 0.97, 0.9)
	# Next ring: sky-blue pulse
	highlight_a = Color(0.45, 0.8, 1.0)
	highlight_b = Color(1.0, 1.0, 1.0)
	highlight_style = 0
	floor_margin = 9.0
	ceiling = 420.0
	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.16, 0.38, 0.74), "horizon_color": Color(0.94, 0.8, 0.62),
			"ground_color": Color(0.42, 0.4, 0.38), "sun_color": Color(1.0, 0.86, 0.62),
			"sun_glow": 1.3, "cloud_cover": 0.38, "cloud_color": Color(1.0, 0.95, 0.88),
			"cloud_shade": Color(0.66, 0.6, 0.66),
		},
		"sun_dir": Vector3(0.55, 0.42, 0.45), "sun_color": Color(1.0, 0.88, 0.7), "sun_energy": 2.0,
		"ambient": 1.0, "fog_color": Color(0.92, 0.8, 0.66), "fog_density": 0.00032, "aerial": 0.6,
		"volumetric": 0.0003, "glow": 0.4, "shadow_distance": 800.0,
	})
	_stone = Mat.surface(1, Color(0.74, 0.7, 0.62), Color(0.6, 0.57, 0.5), 0.35, 0.85, &"ashlar", 1.5)
	_sand = Mat.surface(1, Color(0.84, 0.74, 0.56), Color(0.72, 0.62, 0.46), 0.35, 0.85, &"ashlar", 1.5)

	flat_ground(4200.0, Mat.detail(Mat.shader("city_ground", {"grid": GRID, "park": PARK, "avenue": Vector3(1, 0, 0)}), &"asphalt", 2.0))
	_plaza()
	_fountain()
	_market()
	_town_hall()
	_cathedral()
	_blocks()
	_skyline()
	_trees()
	_pigeons()
	_life()


# ---------------------------------------------------------------- Market square and fountain

func _plaza() -> void:
	# Paved round square
	var k := MeshKit.new()
	var n := 64
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		k.tri_out(Vector3(0, 0.08, 0), Vector3(cos(a1), 0, sin(a1)) * PLAZA_RADIUS + Vector3(0, 0.08, 0),
				Vector3(cos(a0), 0, sin(a0)) * PLAZA_RADIUS + Vector3(0, 0.08, 0), Vector3.UP)
	k.attach(self, Mat.surface(1, Color(0.7, 0.66, 0.58), Color(0.56, 0.52, 0.46), 0.5, 0.85, &"ashlar", 1.0), false)
	# Houses around the square: closed front with four access roads
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(Mat.detail(Mat.shader("block"), &"plaster", 3.0))
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var palette := [Color(0.9, 0.78, 0.56), Color(0.86, 0.66, 0.5), Color(0.92, 0.88, 0.76), Color(0.8, 0.6, 0.46), Color(0.88, 0.82, 0.62)]
	var count := 30
	for i in count:
		var a := TAU * i / count
		# Leave the access roads in the four cardinal directions clear
		if absf(wrapf(a, -PI * 0.25, PI * 0.25)) < 0.16:
			continue
		var r := PLAZA_RADIUS + 22.0
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var cl := path.clearance(p.x, p.z)
		var h := minf(rng.randf_range(20.0, 28.0), cl.y - 30.0) if cl.x < 50.0 else rng.randf_range(20.0, 28.0)
		if h < 12.0:
			continue
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		var col: Color = palette[rng.randi() % palette.size()].darkened(0.2)
		col.a = rng.randf()
		xfs.append(Transform3D(b.scaled(Vector3(34.0, h, 26.0)), p))
		cols.append(col)
		add_obstacle(Vector2(p.x, p.z), Vector2(20.0, 20.0), 0.0, h)
	scatter(mesh, xfs, cols)


func _fountain() -> void:
	var k := MeshKit.new()
	# Basin, pedestal and two bowls
	k.torus(Vector3(0, 0.9, 0), Basis.IDENTITY, FOUNTAIN_RADIUS, Vector2(1.8, 1.5), 48, 8)
	for i in 3:
		k.cylinder(Vector3(0, 0.1 + i * 0.35, 0), Vector3(0, 0.45 + i * 0.35, 0), FOUNTAIN_RADIUS + 5.0 - i * 1.6, FOUNTAIN_RADIUS + 5.0 - i * 1.6, 48)
	k.cylinder(Vector3(0, 0.5, 0), Vector3(0, 9.0, 0), 5.0, 3.2, 16)
	k.cylinder(Vector3(0, 9.0, 0), Vector3(0, 10.2, 0), 3.2, 14.0, 24)
	k.torus(Vector3(0, 10.4, 0), Basis.IDENTITY, 14.0, Vector2(0.8, 0.7), 36, 6)
	k.cylinder(Vector3(0, 10.2, 0), Vector3(0, 16.0, 0), 2.4, 1.6, 12)
	k.cylinder(Vector3(0, 16.0, 0), Vector3(0, 16.9, 0), 1.6, 7.0, 20)
	k.torus(Vector3(0, 17.0, 0), Basis.IDENTITY, 7.0, Vector2(0.5, 0.45), 28, 6)
	k.cylinder(Vector3(0, 16.9, 0), Vector3(0, 20.0, 0), 1.2, 0.7, 10)
	# Eight water spouts at the rim of the basin
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a), 0, sin(a)) * (FOUNTAIN_RADIUS - 5.0)
		k.cylinder(p + Vector3(0, 0.5, 0), p + Vector3(0, 2.6, 0), 1.3, 0.8, 8)
	k.attach(self, _stone)
	# Water surfaces
	var water := MeshKit.new()
	water.cylinder(Vector3(0, 1.3, 0), Vector3(0, 1.5, 0), FOUNTAIN_RADIUS - 1.0, FOUNTAIN_RADIUS - 1.0, 48)
	water.cylinder(Vector3(0, 10.5, 0), Vector3(0, 10.7, 0), 13.4, 13.4, 28)
	water.cylinder(Vector3(0, 17.0, 0), Vector3(0, 17.15, 0), 6.6, 6.6, 20)
	water.attach(self, Mat.shader("water", {"wave_scale": 0.6, "wave_strength": 0.2,
			"deep_color": Color(0.06, 0.26, 0.36), "shallow_color": Color(0.3, 0.62, 0.7)}), false)
	# Fountain jets: tall jet in the middle, ring of smaller ones, curtains of water from the bowls
	var spray := Color(0.85, 0.95, 1.0)
	add_beam(Vector3(0, 27.0, 0), Vector3(0, 20.0, 0), 1.1, spray, 1.3)
	add_beam(Vector3(0, 17.0, 0), Vector3(0, 10.6, 0), 6.9, spray, 0.55)
	add_beam(Vector3(0, 10.4, 0), Vector3(0, 1.4, 0), 13.9, spray, 0.5)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a), 0, sin(a)) * (FOUNTAIN_RADIUS - 5.0)
		add_beam(p + Vector3(0, 9.5, 0), p + Vector3(0, 2.6, 0), 0.5, spray, 1.1)
	add_obstacle(Vector2.ZERO, Vector2(14.0, 14.0), 0.0, 21.0)


## Market stalls in three rings around the fountain; the lanes in the four cardinal directions stay clear.
func _market() -> void:
	var wood := MeshKit.new()
	var white := MeshKit.new()
	var cloth: Array[MeshKit] = [MeshKit.new(), MeshKit.new(), MeshKit.new(), MeshKit.new()]
	var goods: Array[MeshKit] = [MeshKit.new(), MeshKit.new(), MeshKit.new(), MeshKit.new()]
	for ring in 3:
		var r := 58.0 + ring * 27.0
		var count := 14 + ring * 6
		for i in count:
			var a := TAU * (i + 0.5) / count
			if absf(wrapf(a, -PI * 0.25, PI * 0.25)) < 9.0 / r + 0.06:
				continue
			var p := Vector3(cos(a) * r, 0.08, sin(a) * r)
			# The stall faces the fountain.
			var b := Basis(Vector3.UP, -a + PI * 0.5).scaled(Vector3.ONE * 1.7)
			_stall(p, b, wood, white, cloth[rng.randi() % 4], goods)
			stalls += 1
	wood.attach(self, Mat.surface(2, Color(0.5, 0.34, 0.2), Color(0.34, 0.22, 0.12), 0.7, 0.85, &"planks", 1.0))
	white.attach(self, Mat.std(Color(0.95, 0.93, 0.88), 0.9))
	var cloth_colors := [Color(0.78, 0.14, 0.12), Color(0.15, 0.45, 0.2), Color(0.95, 0.7, 0.12), Color(0.16, 0.36, 0.7)]
	var good_colors := [Color(0.9, 0.2, 0.1), Color(0.95, 0.6, 0.1), Color(0.4, 0.7, 0.15), Color(0.95, 0.85, 0.3)]
	for i in 4:
		cloth[i].attach(self, Mat.std(cloth_colors[i], 0.9))
		goods[i].attach(self, Mat.std(good_colors[i], 0.6), false)


## A market stall: table, four posts, striped roof, crates of fruit and vegetables.
## Local: width along x (6 m), depth along z (4 m), open towards -z.
func _stall(pos: Vector3, b: Basis, wood: MeshKit, white: MeshKit, cloth: MeshKit, goods: Array[MeshKit]) -> void:
	var up := b.y
	wood.box(pos + up * 1.0 - b.z * 0.6, Vector3(6.0, 0.16, 2.0), b, 1.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			wood.box(pos + up * 1.7 + b.x * sx * 2.9 + b.z * sz * 1.9, Vector3(0.16, 3.4, 0.16), b)
		wood.box(pos + up * 0.5 + b.x * sx * 2.6 - b.z * 0.6, Vector3(0.14, 1.0, 1.8), b)
	# Striped roof: six strips, alternating white and colored
	for i in 6:
		var kit := white if i % 2 == 0 else cloth
		var x := -2.75 + i * 1.1
		kit.gable(pos + up * 3.4 + b.x * x, Vector3(4.6, 1.0, 1.1), Basis(b.z, b.y, -b.x), 0.0)
	# Crates with goods
	for i in 4:
		var c := pos + up * 1.25 + b.x * (-2.1 + i * 1.4) - b.z * 0.6
		wood.box(c, Vector3(1.1, 0.34, 1.3), b, 1.0)
		var kind: MeshKit = goods[rng.randi() % 4]
		for j in 6:
			kind.sphere(c + up * 0.28 + b.x * rng.randf_range(-0.35, 0.35) + b.z * rng.randf_range(-0.45, 0.45), Vector3.ONE * 0.34, 4, 6)


# ---------------------------------------------------------------- Landmarks

func _town_hall() -> void:
	var c := TOWN_HALL
	var k := MeshKit.new()
	var roof := MeshKit.new()
	k.box(c + Vector3(0, 15, 0), Vector3(96, 30, 40), Basis.IDENTITY, 0.3)
	roof.gable(c + Vector3(0, 30, 0), Vector3(40, 14, 96), Basis(Vector3.UP, PI * 0.5), 1.5)
	# Arcades on the square side
	for i in 11:
		k.cylinder(c + Vector3(-45 + i * 9.0, 0, 23), c + Vector3(-45 + i * 9.0, 9, 23), 1.2, 1.0, 10)
	k.box(c + Vector3(0, 10, 23), Vector3(96, 2, 5), Basis.IDENTITY, 0.3)
	# Clock tower
	var t := c + Vector3(0, 0, -6)
	k.box(t + Vector3(0, 45, 0), Vector3(16, 90, 16), Basis.IDENTITY, 0.3)
	k.box(t + Vector3(0, 91, 0), Vector3(19, 2, 19), Basis.IDENTITY, 0.3)
	roof.xf = Transform3D(Basis(Vector3.UP, PI * 0.25), t + Vector3(0, 92, 0))
	roof.cylinder(Vector3.ZERO, Vector3(0, 26, 0), 12.5, 0.1, 4)
	roof.xf = Transform3D.IDENTITY
	var face := MeshKit.new()
	var gold := MeshKit.new()
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var cross := Vector3(side.z, 0, -side.x)
		face.cylinder(t + Vector3(0, 76, 0) + side * 8.02, t + Vector3(0, 76, 0) + side * 8.2, 5.2, 5.2, 24)
		gold.box(t + Vector3(0, 77.8, 0) + side * 8.3, Vector3(0.4, 4.0, 0.4))
		gold.box(t + Vector3(0, 76, 0) + side * 8.3 + cross * 1.4, Vector3(0.36, 0.36, 0.36) + cross.abs() * 2.8)
	gold.sphere(t + Vector3(0, 119, 0), Vector3.ONE * 1.4, 6, 10)
	k.attach(self, _sand)
	roof.attach(self, Mat.surface(3, Color(0.5, 0.2, 0.13), Color(0.34, 0.13, 0.09), 0.3, 0.85, &"roof", 2.2))
	face.attach(self, Mat.std(Color(0.96, 0.95, 0.9), 0.5))
	gold.attach(self, Mat.std(Color(1.0, 0.8, 0.3), 0.3, 1.0))
	add_obstacle(Vector2(c.x, c.z), Vector2(48, 20), 0.0, 44.0)
	add_obstacle(Vector2(t.x, t.z), Vector2(9.5, 9.5), 0.0, 120.0)


func _cathedral() -> void:
	var c := CATHEDRAL
	var k := MeshKit.new()
	var dome := MeshKit.new()
	k.box(c + Vector3(0, 17, 0), Vector3(54, 34, 96), Basis.IDENTITY, 0.3)
	k.box(c + Vector3(0, 17, 6), Vector3(100, 34, 40), Basis.IDENTITY, 0.3)
	k.cylinder(c + Vector3(0, 34, 6), c + Vector3(0, 50, 6), 24, 24, 24)
	dome.sphere(c + Vector3(0, 50, 6), Vector3(24, 22, 24), 10, 24)
	dome.cylinder(c + Vector3(0, 70, 6), c + Vector3(0, 78, 6), 3.0, 2.2, 10)
	dome.sphere(c + Vector3(0, 79.5, 6), Vector3.ONE * 2.6, 6, 10)
	for sx: float in [-1.0, 1.0]:
		k.box(c + Vector3(sx * 20, 31, -44), Vector3(14, 62, 14), Basis.IDENTITY, 0.3)
		dome.sphere(c + Vector3(sx * 20, 62, -44), Vector3(7.5, 9, 7.5), 8, 14)
	k.attach(self, _stone)
	dome.attach(self, Mat.std(Color(0.3, 0.6, 0.52), 0.5, 0.35))
	add_obstacle(Vector2(c.x, c.z), Vector2(50, 48), 0.0, 36.0)
	add_obstacle(Vector2(c.x, c.z + 6.0), Vector2(22, 22), 0.0, 82.0)
	for sx: float in [-1.0, 1.0]:
		add_obstacle(Vector2(c.x + sx * 20.0, c.z - 44.0), Vector2(7.5, 7.5), 0.0, 72.0)


# ---------------------------------------------------------------- City

func _free_for_block(x: float, z: float) -> bool:
	if Vector2(x, z).length() < PLAZA_RADIUS + 78.0:
		return false
	if x > PARK.x - 34.0 and x < PARK.z + 34.0 and z > PARK.y - 34.0 and z < PARK.w + 34.0:
		return false
	if Vector2(x - TOWN_HALL.x, z - TOWN_HALL.z).length() < 96.0:
		return false
	return Vector2(x - CATHEDRAL.x, z - CATHEDRAL.z).length() >= 104.0


## City blocks in the street grid. Below the track the houses stay low.
func _blocks() -> void:
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(Mat.detail(Mat.shader("block"), &"plaster", 3.0))
	var palette := [Color(0.9, 0.78, 0.58), Color(0.84, 0.66, 0.5), Color(0.9, 0.86, 0.76), Color(0.78, 0.58, 0.46),
			Color(0.86, 0.8, 0.62), Color(0.74, 0.7, 0.66), Color(0.86, 0.6, 0.44)]
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	for gx in range(-17, 18):
		for gz in range(-17, 18):
			var x := (gx + 0.5) * GRID
			var z := (gz + 0.5) * GRID
			if not _free_for_block(x, z) or rng.randf() < 0.05:
				continue
			var h := rng.randf_range(18.0, 34.0)
			var cl := path.clearance(x, z)
			if cl.x < 62.0:
				h = minf(h, cl.y - 32.0)
			if h < 11.0:
				continue
			var col: Color = palette[rng.randi() % palette.size()].darkened(0.22)
			# Perimeter block development: four wings around a courtyard
			for side in 4:
				var b := Basis(Vector3.UP, side * PI * 0.5)
				var c := col
				c.a = rng.randf()
				var hh := h + rng.randf_range(-2.5, 2.5)
				xfs.append(Transform3D(b.scaled(Vector3(52.0, hh, 13.0)), Vector3(x, 0, z) + b.z * 19.5))
				cols.append(c)
			add_obstacle(Vector2(x, z), Vector2(26.0, 26.0), 0.0, h + 2.5)
	scatter(mesh, xfs, cols)


## High-rises in the distance - it is a big city.
func _skyline() -> void:
	var box := MeshKit.new()
	box.color = Color.WHITE
	box.box(Vector3(0, 0.5, 0), Vector3.ONE)
	var mesh := box.commit(Mat.detail(Mat.shader("block", {"glassiness": 1.0, "window_size": Vector2(3.0, 3.4)}), &"concrete", 2.0))
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	for i in 70:
		var a := rng.randf() * TAU
		var r := rng.randf_range(520.0, 1150.0)
		var x := (floorf(cos(a) * r / GRID) + 0.5) * GRID
		var z := (floorf(sin(a) * r / GRID) + 0.5) * GRID
		if path.clearance(x, z).x < 130.0:
			continue
		var w := rng.randf_range(26.0, 40.0)
		var h := rng.randf_range(70.0, 210.0)
		var col := Color(0.5, 0.56, 0.62).lerp(Color(0.62, 0.56, 0.5), rng.randf())
		col.a = rng.randf()
		xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(w, h, w)), Vector3(x, 0, z)))
		cols.append(col)
		add_obstacle(Vector2(x, z), Vector2(w, w) * 0.5, 0.0, h)
	scatter(mesh, xfs, cols)


func _trees() -> void:
	var list: Array[Transform3D] = []
	# Ring of trees at the edge of the square
	for i in 40:
		var a := TAU * i / 40.0
		if absf(wrapf(a, -PI * 0.25, PI * 0.25)) < 0.1:
			continue
		list.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.1), Vector3(cos(a), 0, sin(a)) * (PLAZA_RADIUS - 6.0)))
	# Park
	for i in 150:
		var x := rng.randf_range(PARK.x + 6.0, PARK.z - 6.0)
		var z := rng.randf_range(PARK.y + 6.0, PARK.w - 6.0)
		var s := rng.randf_range(1.0, 1.8)
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(x, 0, z)))
	scatter(round_tree_mesh(), list)


# ---------------------------------------------------------------- Pigeons

func _pigeon_mesh() -> ArrayMesh:
	var k := MeshKit.new()
	# Body light, head darker, wings with dark bars and tips; facing -z
	k.color = Color(1, 1, 1)
	k.sphere(Vector3.ZERO, Vector3(0.17, 0.15, 0.42), 5, 8)
	k.color = Color(0.6, 0.62, 0.66)
	k.sphere(Vector3(0, 0.07, -0.45), Vector3(0.1, 0.1, 0.13), 4, 6)
	k.color = Color(0.5, 0.5, 0.52)
	k.tri(Vector3(-0.14, 0, 0.36), Vector3(0.14, 0, 0.36), Vector3(0, 0, 0.7))
	for s: float in [-1.0, 1.0]:
		var light := Color(0.95, 0.95, 0.95)
		var band := Color(0.42, 0.42, 0.46)
		var tip := Color(0.2, 0.2, 0.23)
		k.ctri(Vector3(0, 0, -0.22), Vector3(s * 0.7, 0, -0.12), Vector3(0, 0, 0.26), light, light, light)
		k.ctri(Vector3(s * 0.7, 0, -0.12), Vector3(s * 0.75, 0, 0.2), Vector3(0, 0, 0.26), light, band, light)
		k.ctri(Vector3(s * 0.7, 0, -0.12), Vector3(s * 1.3, 0, 0.12), Vector3(s * 0.75, 0, 0.2), band, tip, band)
	_pigeon_material = Mat.shader("pigeon")
	return k.commit(_pigeon_material)


## Many flocks of pigeons: above the square, above the rooftops and along the track.
## Plus pigeons sitting on the square and at the fountain.
func _pigeons() -> void:
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var data: Array[Color] = []
	var feather := [Color(0.62, 0.64, 0.7), Color(0.5, 0.52, 0.58), Color(0.74, 0.74, 0.78), Color(0.92, 0.92, 0.92),
			Color(0.56, 0.46, 0.4), Color(0.4, 0.42, 0.48)]
	# Centers of the flocks: x, height, z, path radius
	for i in 9:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 110.0)
		flocks.append(Vector4(cos(a) * r, rng.randf_range(14.0, 80.0), sin(a) * r, rng.randf_range(26.0, 90.0)))
	var s := 0.0
	while s < path.length:
		var p := path.point(s, Vector2(rng.randf_range(-34.0, 34.0), rng.randf_range(-12.0, 14.0)))
		flocks.append(Vector4(p.x, maxf(p.y, 16.0), p.z, rng.randf_range(22.0, 48.0)))
		s += path.length / 30.0
	for i in 10:
		var a := rng.randf() * TAU
		var r := rng.randf_range(200.0, 560.0)
		flocks.append(Vector4(cos(a) * r, rng.randf_range(40.0, 90.0), sin(a) * r, rng.randf_range(40.0, 110.0)))
	for f in flocks:
		var radius := f.w
		# About 13 m/s, sometimes counterclockwise, sometimes clockwise
		var speed := rng.randf_range(11.0, 15.0) / radius * (1.0 if rng.randf() < 0.5 else -1.0)
		var start := rng.randf()
		_flock_first.append(xfs.size())
		for k in rng.randi_range(26, 44):
			var size := rng.randf_range(1.1, 1.5)
			var centre := Vector3(f.x + rng.randf_range(-5.0, 5.0), f.y + rng.randf_range(-3.5, 3.5), f.z + rng.randf_range(-5.0, 5.0))
			xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), centre))
			cols.append(feather[rng.randi() % feather.size()])
			# The path radius is scaled by the size in the shader, hence divided here.
			data.append(Color((radius + rng.randf_range(-7.0, 7.0)) / size, speed, fposmod(start + rng.randf_range(-0.03, 0.03), 1.0), 1.0))
			_fly_centre.append(centre)
			_fly_size.append(size)
			_fly_radius.append(data[-1].r)
			_fly_speed.append(speed)
			_fly_start.append(data[-1].b)
			_fly_gone.append(0)
			flying_pigeons += 1
	_flock_first.append(xfs.size())
	# Sitting pigeons on the square, at the rim of the basin and on the bowls of the fountain
	for i in 320:
		var a := rng.randf() * TAU
		var r := rng.randf_range(FOUNTAIN_RADIUS + 6.0, PLAZA_RADIUS - 12.0)
		var pos := Vector3(cos(a) * r, 0.2, sin(a) * r)
		if i % 6 == 0:
			pos = Vector3(cos(a) * FOUNTAIN_RADIUS, 2.5, sin(a) * FOUNTAIN_RADIUS)
		elif i % 17 == 0:
			pos = Vector3(cos(a) * 14.0, 11.2, sin(a) * 14.0)
		var size := rng.randf_range(1.0, 1.3)
		# Wings folded: compressed in width
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size * 0.3, size, size)), pos))
		cols.append(feather[rng.randi() % feather.size()])
		data.append(Color(0.0, 0.0, 0.0, 0.0))
		sitting_pigeons += 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _pigeon_mesh()
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i])
		mm.set_instance_custom_data(i, data[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Pigeons"
	mmi.multimesh = mm
	_pigeon_mm = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-900, 0, -900), Vector3(1800, 260, 1800))
	add_child(mmi)


## The height of the lowest flock this place lies below (inside its circle and at most UNDER
## metres under it), or -1 if there is none.
func flock_above(pos: Vector3) -> float:
	var best := -1.0
	for f in flocks:
		var above := f.y - pos.y
		if above <= 0.0 or above > UNDER:
			continue
		if Vector2(pos.x - f.x, pos.z - f.z).length() > f.w + 6.0:
			continue
		if best < 0.0 or f.y < best:
			best = f.y
	return best


## Pigeons coo at dragons flying below them and drop their droppings on them.
## The pigeons dirty the dragons, so a thundercloud washes them at the ceremony.
func washes_at_ceremony() -> bool:
	return true


func _ready() -> void:
	if Game.opts.has("pigeon-things"):
		var v: PackedFloat64Array = String(Game.opts["pigeon-things"]).split_floats(",")
		show_things(Vector3(v[0], v[1], v[2]))


func _process(delta: float) -> void:
	advance_flight(delta)


## Test helper --pigeon-things=x,y,z: a roast chicken and a frozen pack hang at this place, to be
## looked at (with --cam).
func show_things(at: Vector3) -> void:
	var roast := MeshInstance3D.new()
	roast.mesh = roast_mesh()
	var pack := frozen_pack()
	for node: Node3D in [roast, pack]:
		add_child(node)
		node.scale = Vector3.ONE * FALL_SIZE
	roast.position = at + Vector3(-1.6, 0.0, 0.0)
	roast.rotation = Vector3(0.5, 2.4, 0.2)
	pack.position = at + Vector3(1.6, 0.0, 0.0)
	pack.rotation = Vector3(0.15, -0.35, 0.2)


## Moves the flocks on by delta seconds.
func advance_flight(delta: float) -> void:
	flight_time += delta
	if _pigeon_material != null:
		_pigeon_material.set_shader_parameter("clock", flight_time)


## Where a flying pigeon is right now (the same computation as in the shader).
func pigeon_position(index: int) -> Vector3:
	var a := flight_time * _fly_speed[index] + _fly_start[index] * TAU
	var r := _fly_radius[index] * _fly_size[index]
	return _fly_centre[index] + Vector3(cos(a) * r, sin(a * 2.0 + _fly_start[index] * 20.0) * r * 0.05, sin(a) * r)


func flying_count() -> int:
	return _fly_centre.size()


## Is this pigeon still in the sky (not roasted, not frozen)?
func pigeon_flies(index: int) -> bool:
	return _fly_gone[index] == 0


## The pigeons of a flock: first index and one past the last.
func flock_pigeons(flock: int) -> Vector2i:
	return Vector2i(_flock_first[flock], _flock_first[flock + 1])


## The pigeons in the breath of a dragon fall out of the sky: roasted by fire, frozen by ice.
func _breathe_on_pigeons(racer: Racer) -> void:
	var origin := racer.mouth()
	var direction := racer.forward()
	var fire := racer.def.breath == DragonDefinition.BreathKind.FIRE
	var hit := 0
	var last_hit := Vector3.INF
	for flock in flocks.size():
		var f := flocks[flock]
		# A flock too far from the stream is not looked at pigeon by pigeon.
		if Vector3(f.x, f.y, f.z).distance_to(origin) > Breath.RANGE + f.w + 20.0:
			continue
		for index in range(_flock_first[flock], _flock_first[flock + 1]):
			if _fly_gone[index] != 0:
				continue
			var at := pigeon_position(index)
			if not Breath.hits(origin, direction, at):
				continue
			_fly_gone[index] = 1
			_pigeon_mm.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), _fly_centre[index]))
			_let_fall(at, fire, direction * racer.speed * 0.35)
			hit += 1
			last_hit = at
	if hit > 0 and hunt != null:
		hunt.shot(racer, Hunt.PIGEON_POINTS * hit, "Taube" if hit == 1 else "%d Tauben" % hit, false, hit, last_hit + Vector3(0, 3.0, 0))
	if hit > 0 and racer.player >= 0:
		Sfx.play("flap", -6.0, 0.7 if fire else 1.4)
		if fire:
			racer.message.emit(ROAST_TEXT, 1.0, Color(1.0, 0.72, 0.3))
		else:
			racer.message.emit(FROZEN_TEXT, 1.0, Color(0.7, 0.9, 1.0))


## A roast chicken: golden brown body, two drumsticks with white bone ends.
func roast_mesh() -> Mesh:
	if _roast_mesh == null:
		var k := MeshKit.new()
		var brown := Color(0.42, 0.19, 0.04)
		k.color = brown
		k.sphere(Vector3.ZERO, Vector3(0.3, 0.24, 0.42), 6, 10)
		k.color = Color(0.52, 0.26, 0.06)
		k.sphere(Vector3(0, 0.1, -0.08), Vector3(0.24, 0.2, 0.3), 5, 8)
		for s: float in [-1.0, 1.0]:
			k.color = brown
			k.sphere(Vector3(s * 0.24, -0.02, 0.3), Vector3(0.13, 0.13, 0.2), 5, 8)
			k.cylinder(Vector3(s * 0.26, 0.0, 0.42), Vector3(s * 0.34, 0.14, 0.66), 0.07, 0.04, 6)
			k.color = Color(0.96, 0.94, 0.88)
			k.sphere(Vector3(s * 0.35, 0.16, 0.69), Vector3(0.06, 0.06, 0.06), 4, 6)
			# Stubs of the wings
			k.color = brown
			k.sphere(Vector3(s * 0.3, 0.04, -0.14), Vector3(0.08, 0.07, 0.17), 4, 6)
		var paint := Mat.std(Color.WHITE, 0.45)
		paint.vertex_color_use_as_albedo = true
		_roast_mesh = k.commit(paint)
	return _roast_mesh


## A frozen pack from the freezer shelf: a pale blue frosted box with its label.
func frozen_pack() -> Node3D:
	if _pack_mesh == null:
		var k := MeshKit.new()
		k.color = Color(0.62, 0.82, 0.98)
		k.box(Vector3.ZERO, Vector3(0.9, 0.62, 0.26))
		# Frost on the edges
		k.color = Color(0.95, 0.98, 1.0)
		k.box(Vector3(0, 0.3, 0), Vector3(0.94, 0.07, 0.3))
		k.box(Vector3(0, -0.3, 0), Vector3(0.94, 0.07, 0.3))
		var paint := Mat.std(Color.WHITE, 0.3)
		paint.vertex_color_use_as_albedo = true
		_pack_mesh = k.commit(paint)
	var pack := Node3D.new()
	var box := MeshInstance3D.new()
	box.mesh = _pack_mesh
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pack.add_child(box)
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.name = "Label" if side > 0.0 else "LabelBack"
		label.text = PACK_TEXT
		label.font_size = 48
		label.pixel_size = 0.0036
		label.modulate = Color(0.1, 0.25, 0.55)
		label.outline_size = 0
		label.position = Vector3(0, 0, side * 0.135)
		label.rotation.y = 0.0 if side > 0.0 else PI
		pack.add_child(label)
	return pack


func _let_fall(at: Vector3, fire: bool, push: Vector3) -> void:
	var node: Node3D
	if fire:
		roasted += 1
		var roast := MeshInstance3D.new()
		roast.mesh = roast_mesh()
		roast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node = roast
	else:
		frozen += 1
		node = frozen_pack()
	node.name = "Roast" if fire else "FrozenPack"
	add_child(node)
	node.position = at
	node.scale = Vector3.ONE * FALL_SIZE
	node.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0)
	var spin := Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0), rng.randf_range(-4.0, 4.0))
	falling.append({"node": node, "velocity": push + Vector3(0.0, 4.0, 0.0), "spin": spin, "time": 0.0, "fire": fire})


## Lets roast chickens and frozen packs fall until they reach the ground.
func _fall_things(delta: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var thing: Dictionary = falling[i]
		var node: Node3D = thing["node"]
		var velocity: Vector3 = thing["velocity"]
		velocity.y -= FALL_GRAVITY * delta
		# The air slows the sideways flight.
		velocity.x *= 1.0 - minf(delta * 0.8, 1.0)
		velocity.z *= 1.0 - minf(delta * 0.8, 1.0)
		thing["velocity"] = velocity
		thing["time"] = float(thing["time"]) + delta
		node.position += velocity * delta
		node.rotation += (thing["spin"] as Vector3) * delta
		if node.position.y <= height_at(node.position.x, node.position.z) + 0.3 or float(thing["time"]) > FALL_LIMIT:
			node.queue_free()
			falling.remove_at(i)


func tick(racers: Array[Racer], delta: float) -> void:
	_fall(delta)
	_fall_things(delta)
	for racer in racers:
		if racer.active and racer.breathing:
			_breathe_on_pigeons(racer)
	for racer in racers:
		if not racer.active:
			continue
		var key := racer.get_instance_id()
		var height := flock_above(racer.position)
		if height < 0.0:
			# Away from the flocks the next call and the next dropping come quickly on return.
			_coo_wait[key] = minf(float(_coo_wait.get(key, 0.0)), 0.3)
			_drop_wait[key] = maxf(float(_drop_wait.get(key, 0.6)) - delta * 0.2, 0.4)
			continue
		if racer.player >= 0:
			_coo_wait[key] = float(_coo_wait.get(key, 0.0)) - delta
			if _coo_wait[key] <= 0.0:
				_coo_wait[key] = rng.randf_range(1.2, 2.6)
				coos += 1
				var near := 1.0 - clampf((height - racer.position.y) / UNDER, 0.0, 1.0)
				Sfx.play("coo", lerpf(-14.0, -3.0, near), rng.randf_range(0.9, 1.15))
		_drop_wait[key] = float(_drop_wait.get(key, 0.6)) - delta
		if _drop_wait[key] <= 0.0:
			_drop_wait[key] = rng.randf_range(1.0, 2.0)
			_drop(racer)


func _drop(racer: Racer) -> void:
	if _dropping_mesh == null:
		var k := MeshKit.new()
		k.color = Color(1, 1, 1)
		k.sphere(Vector3.ZERO, Vector3(0.22, 0.5, 0.22), 4, 6)
		_dropping_mesh = k.commit(Mat.glow(Color(0.93, 0.93, 0.88), 0.35))
	var node := MeshInstance3D.new()
	node.mesh = _dropping_mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.position = racer.position + Vector3(rng.randf_range(-1.5, 1.5), FALL_HEIGHT, rng.randf_range(-1.5, 1.5))
	droppings.append({"node": node, "racer": racer, "time": FALL_SECONDS, "from": node.position})


## Lets the droppings fall. They follow their dragon, so every one arrives.
func _fall(delta: float) -> void:
	for i in range(droppings.size() - 1, -1, -1):
		var d: Dictionary = droppings[i]
		var racer: Racer = d["racer"]
		var node: MeshInstance3D = d["node"]
		d["time"] = float(d["time"]) - delta
		if not is_instance_valid(racer):
			node.queue_free()
			droppings.remove_at(i)
			continue
		if d["time"] > 0.0:
			var k := 1.0 - float(d["time"]) / FALL_SECONDS
			var target := racer.position + Vector3(0.0, 1.0, 0.0)
			node.position = Vector3(lerpf(d["from"].x, target.x, k), lerpf(target.y + FALL_HEIGHT, target.y, k * k), lerpf(d["from"].z, target.z, k))
			continue
		node.queue_free()
		droppings.remove_at(i)
		hits += 1
		racer.add_soil(SOIL_PER_HIT)
		if racer.player >= 0:
			Sfx.play("splat", -5.0, rng.randf_range(0.85, 1.2))
			racer.message.emit(HIT_TEXT, 1.2, Color(0.95, 0.95, 0.88))


# ---------------------------------------------------------------- Track

func decorate_track() -> void:
	edge_lights(Color(1.0, 0.92, 0.7), 2.0, 40.0, 0.4, -9.0)


func make_gate(radius: float, is_start: bool) -> Node3D:
	if _gate_proto == null:
		# Light stone ring with turquoise panels (like the copper roofs of the city)
		_gate_proto = ring_gate(radius, Mat.std(Color(0.88, 0.84, 0.76), 0.5, 0.1), Mat.glow(Color(0.25, 0.85, 0.75), 3.0))
	var gate: Node3D = _gate_proto.duplicate()
	if is_start:
		start_label(gate, radius, Color(1.0, 0.95, 0.8))
	return gate


func make_treat() -> Node3D:
	if _treat_proto == null:
		# Pretzel from the market, with salt
		_treat_proto = Node3D.new()
		var upright := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
		var dough := MeshKit.new()
		dough.torus(Vector3.ZERO, upright, 2.3, Vector2(0.42, 0.42), 28, 8)
		for s: float in [-1.0, 1.0]:
			dough.torus(Vector3(s * 0.85, 0.35, 0), upright, 1.05, Vector2(0.34, 0.34), 20, 7)
			dough.cylinder(Vector3(s * 0.4, -0.5, 0), Vector3(-s * 1.3, -2.0, 0), 0.32, 0.36, 8)
		var m := Mat.glow(Color(0.62, 0.34, 0.12), 0.45)
		m.roughness = 0.45
		dough.attach(_treat_proto, m, false)
		var salt := MeshKit.new()
		for i in 22:
			var a := TAU * i / 22.0
			salt.sphere(Vector3(cos(a) * 2.3, sin(a) * 2.3, 0.4), Vector3.ONE * 0.11, 3, 5)
		salt.attach(_treat_proto, Mat.glow(Color(1.0, 1.0, 0.95), 1.2), false)
		var halo := MeshKit.new()
		halo.sphere(Vector3.ZERO, Vector3.ONE * 4.6, 8, 14)
		halo.attach(_treat_proto, Mat.halo(Color(1.0, 0.8, 0.4, 0.16), 1.0), false)
	return _treat_proto.duplicate()


# ---------------------------------------------------------------- Life

const PAINT := [Color(0.85, 0.85, 0.88), Color(0.15, 0.15, 0.18), Color(0.6, 0.62, 0.66), Color(0.7, 0.1, 0.1),
		Color(0.15, 0.3, 0.6), Color(0.9, 0.85, 0.6), Color(0.2, 0.45, 0.4)]
const COATS := [Color(0.25, 0.3, 0.45), Color(0.65, 0.2, 0.2), Color(0.85, 0.8, 0.7), Color(0.3, 0.5, 0.35),
		Color(0.9, 0.55, 0.2), Color(0.8, 0.45, 0.6), Color(0.4, 0.6, 0.8), Color(0.95, 0.9, 0.5)]


## Besides the pigeons: cars and buses in the streets around the square, people in the four
## lanes of the market, around the fountain and on the pavements.
func _life() -> void:
	begin_life()
	var car := {"back": true, "side": 2.6, "spread": 0.8, "size": Vector2(1.5, 1.7), "tints": PAINT}
	var bus := {"back": true, "side": 2.8, "size": Vector2(1.2, 1.3), "tints": [Color(0.8, 0.15, 0.12), Color(0.95, 0.78, 0.1)]}
	var folk := {"back": true, "spread": 3.5, "size": Vector2(1.7, 2.0), "tints": COATS}
	var walk := {"back": true, "side": 7.2, "spread": 0.8, "size": Vector2(1.7, 2.0), "tints": COATS}
	# Streets of the grid (their middles lie between the blocks), clear of park, town hall and cathedral
	for g: float in [-7.0, -6.0, -3.0, 3.0, 7.0, 8.0]:
		var s := g * GRID
		life.lane(&"car", Vector3(s, 0.1, -760), Vector3(s, 0.1, 760), 22, 11.0, car)
		life.lane(&"person", Vector3(s, 0.1, -600), Vector3(s, 0.1, 600), 30, 1.4, walk)
	for g: float in [-8.0, -6.0, -5.0, 4.0, 5.0, 7.0]:
		var s := g * GRID
		life.lane(&"car", Vector3(-760, 0.1, s), Vector3(760, 0.1, s), 22, 11.0, car)
		life.lane(&"person", Vector3(-600, 0.1, s), Vector3(600, 0.1, s), 30, 1.4, walk)
	life.lane(&"bus", Vector3(3.0 * GRID, 0.1, -760), Vector3(3.0 * GRID, 0.1, 760), 4, 9.0, bus)
	life.lane(&"bus", Vector3(-760, 0.1, -5.0 * GRID), Vector3(760, 0.1, -5.0 * GRID), 4, 9.0, bus)
	life.lane(&"bus", Vector3(-760, 0.1, 4.0 * GRID), Vector3(760, 0.1, 4.0 * GRID), 4, 9.0, bus)
	# The market: the four clear lanes from the fountain to the edge of the square
	for i in 4:
		var dir := Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5))
		life.lane(&"person", dir * (FOUNTAIN_RADIUS + 6.0) + Vector3(0, 0.1, 0), dir * (PLAZA_RADIUS + 20.0) + Vector3(0, 0.1, 0), 22, 1.2, folk)
	# Strollers around the fountain and between the rings of stalls, as the sides of a polygon
	for r: float in [FOUNTAIN_RADIUS + 9.0, 71.5, 98.5, 136.0]:
		var corners := 8 if r < 60.0 else 16
		for i in corners:
			var a0 := TAU * i / corners
			var a1 := TAU * (i + 1) / corners
			var stroll := {"spread": 1.6, "size": Vector2(1.7, 2.0), "tints": COATS, "back": true}
			life.lane(&"person", Vector3(cos(a0) * r, 0.1, sin(a0) * r), Vector3(cos(a1) * r, 0.1, sin(a1) * r), 3 if r < 60.0 else 4, 1.1, stroll)
	life.commit()
