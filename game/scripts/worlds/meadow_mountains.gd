class_name MeadowMountains
extends Node3D
## Huge snow-capped mountains far behind the village of the dragon meadow.
##
## One mesh on a polar grid: a wide arc behind the church, open towards the menu camera. The height
## comes from a ridge envelope, a few defined peaks (one dominant fang-shaped peak) and jagged ridge
## noise. The lower slopes fade into haze, which makes the mountains look even larger. A band of dark
## clouds drifts around the highest peak: a little frightening, but not too frightening.

## Distance from the middle of the meadow at which the foothills start, where the main ridge runs
## and where the mesh ends (the far side is never seen).
const INNER := 1100.0
const RIDGE := 3400.0
const OUTER := 4400.0
## Direction of the middle of the arc (0 = towards -Z, i.e. straight ahead for the menu camera;
## negative = towards -X, where the church stands) and half its width, in radians.
const CENTRE := -0.3
const HALF_ARC := 2.2
## The peaks: angle relative to CENTRE, distance, height above the meadow, half width in meters,
## sharpness (higher = more pointed). The first one is the fang.
const PEAKS := [
	[-0.12, 3300.0, 1750.0, 1150.0, 2.7],
	[-0.55, 3500.0, 1300.0, 1250.0, 1.8],
	[-0.98, 3400.0, 1200.0, 1200.0, 1.7],
	[-1.47, 3550.0, 1050.0, 1150.0, 1.6],
	[0.38, 3450.0, 1280.0, 1250.0, 1.8],
	[0.84, 3600.0, 1150.0, 1200.0, 1.7],
	[1.33, 3500.0, 1050.0, 1150.0, 1.6],
	[1.78, 3600.0, 900.0, 1100.0, 1.5],
]
const ANGLE_CELLS := 260
const RADIAL_CELLS := 44

static var _ridged: FastNoiseLite
static var _soft: FastNoiseLite

var mesh_instance: MeshInstance3D
var clouds: Node3D


## Direction on the ground for an angle (0 = -Z, positive towards +X).
static func direction(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, -cos(angle))


## Position of the summit of peak i (0 = the fang).
static func peak_position(i: int) -> Vector3:
	var p: Array = PEAKS[i]
	var pos := direction(CENTRE + float(p[0])) * float(p[1])
	pos.y = height_at(pos.x, pos.z)
	return pos


## Height of the mountains above the meadow at a point on the ground (0 outside the arc).
static func height_at(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	if r <= INNER or r >= OUTER:
		return 0.0
	var a := wrapf(atan2(x, -z) - CENTRE, -PI, PI)
	var arc := smoothstep(HALF_ARC, HALF_ARC - 0.45, absf(a))
	if arc <= 0.0:
		return 0.0
	_init_noise()
	# Ridge envelope: rises slowly at first, then steeply, and falls off behind the ridge.
	var env := pow(smoothstep(INNER, RIDGE, r), 1.5) * (1.0 - smoothstep(RIDGE + 200.0, OUTER, r))
	var soft := _soft.get_noise_2d(x, z) * 0.5 + 0.5
	var ridged := _ridged.get_noise_2d(x, z) * 0.5 + 0.5
	var h := env * (400.0 + 260.0 * soft)
	for p: Array in PEAKS:
		var da := wrapf(a - float(p[0]), -PI, PI) * float(p[1])
		var dr := r - float(p[1])
		var d := sqrt(da * da + dr * dr) / float(p[3])
		if d < 1.0:
			h += float(p[2]) * pow(1.0 - d, float(p[4])) * (0.86 + 0.28 * ridged)
	# Jagged ridges and gullies, stronger the higher the mountain already is.
	h += (ridged - 0.35) * 250.0 * env * clampf(h / 700.0, 0.25, 1.0)
	return maxf(h * arc, 0.0)


static func _init_noise() -> void:
	if _ridged != null:
		return
	_ridged = FastNoiseLite.new()
	_ridged.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridged.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridged.fractal_octaves = 4
	_ridged.frequency = 0.0016
	_ridged.seed = 71
	_soft = FastNoiseLite.new()
	_soft.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_soft.fractal_octaves = 3
	_soft.frequency = 0.0006
	_soft.seed = 12


## Highest point of the mountains.
static func highest() -> float:
	var best := 0.0
	for i in PEAKS.size():
		best = maxf(best, peak_position(i).y)
	return best


func build() -> void:
	name = "Mountains"
	var na := ANGLE_CELLS + 1
	var nr := RADIAL_CELLS + 1
	var verts := PackedVector3Array()
	verts.resize(na * nr)
	for j in nr:
		# Denser rows around the ridge, where the peaks are.
		var t := float(j) / RADIAL_CELLS
		var r := lerpf(INNER, OUTER, t)
		for i in na:
			var angle := CENTRE + lerpf(-HALF_ARC, HALF_ARC, float(i) / ANGLE_CELLS)
			var p := direction(angle) * r
			p.y = height_at(p.x, p.z)
			verts[j * na + i] = p
	var norms := PackedVector3Array()
	norms.resize(na * nr)
	for j in nr:
		for i in na:
			var left := verts[j * na + maxi(i - 1, 0)]
			var right := verts[j * na + mini(i + 1, ANGLE_CELLS)]
			var near := verts[maxi(j - 1, 0) * na + i]
			var far := verts[mini(j + 1, RADIAL_CELLS) * na + i]
			var n := (far - near).cross(right - left).normalized()
			norms[j * na + i] = n if n.y >= 0.0 else -n
	var idx := PackedInt32Array()
	idx.resize(ANGLE_CELLS * RADIAL_CELLS * 6)
	var k := 0
	for j in RADIAL_CELLS:
		for i in ANGLE_CELLS:
			var a := j * na + i
			var b := a + 1
			var c := a + na
			var d := c + 1
			idx[k] = a
			idx[k + 1] = d
			idx[k + 2] = b
			idx[k + 3] = a
			idx[k + 4] = c
			idx[k + 5] = d
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Mat.shader("mountain", {"snow_line": snow_line()}))
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "Rock"
	mesh_instance.mesh = mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
	_clouds()


## Height above which snow lies (on average; the shader varies it with the terrain).
static func snow_line() -> float:
	return 950.0


## A band of dark clouds around the fang.
func _clouds() -> void:
	var peak := peak_position(0)
	clouds = Node3D.new()
	clouds.name = "Clouds"
	clouds.position = Vector3(peak.x, 0.0, peak.z)
	add_child(clouds)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kit := MeshKit.new()
	for i in 13:
		var angle := TAU * float(i) / 13.0 + rng.randf_range(-0.2, 0.2)
		var dist := rng.randf_range(520.0, 850.0)
		var centre := Vector3(cos(angle) * dist, peak.y * rng.randf_range(0.6, 0.74), sin(angle) * dist)
		for puff in 3:
			var offset := Vector3(rng.randf_range(-190.0, 190.0), rng.randf_range(-36.0, 36.0), rng.randf_range(-190.0, 190.0))
			var size := Vector3(rng.randf_range(200.0, 350.0), rng.randf_range(80.0, 130.0), rng.randf_range(170.0, 290.0))
			kit.sphere(centre + offset, size, 12, 20)
	var mi := kit.attach(clouds, Mat.shader("storm_cloud"), false)
	mi.name = "CloudBand"


func _process(delta: float) -> void:
	if clouds != null:
		# The cloud band slowly circles the peak.
		clouds.rotate_y(delta * 0.012)
