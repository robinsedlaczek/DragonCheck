class_name WorldBase
extends Node3D
## Common base of all worlds: terrain height, obstacles, building blocks for the track.
## A new world inherits from this and overrides build(), height_at(), make_gate(), make_treat().

const CELL := 120.0

var path: TrackPath
var def: TrackDefinition
## Minimum distance of the dragons to the ground and maximum flight altitude.
var floor_margin := 7.0
var ceiling := 520.0
## Color of the headwind in this world.
var wind_color := Color(0.85, 0.93, 1.0)
var rng := RandomNumberGenerator.new()
## Highlight of the next ring, matching the world: two colors and a style
## (0 pulse, 1 flames, 2 rainbow, 3 sparkle, 4 running light).
var highlight_a := Color(1.0, 0.85, 0.3)
var highlight_b := Color(1.0, 0.45, 0.1)
var highlight_style := 0

## Moving background life (people, vehicles, animals), see Life. Null until begin_life().
var life: Life

## The hunt for points of a free flight (null in a race). A world gives it the points for
## whatever of its own a dragon shoots down.
var hunt: Hunt
## Everything scattered over the world as copies of one mesh (trees, houses, rocks ...).
var scattered: Array[MultiMeshInstance3D] = []
var _obstacles: Dictionary = {}
var _gate_proto: Node3D
var _treat_proto: Node3D


func build() -> void:
	pass


## Does a thundercloud wash the dragons at the victory ceremony after a race here?
func washes_at_ceremony() -> bool:
	return false


## Called by the race every frame: what the world does with the dragons flying in it.
func tick(_racers: Array[Racer], _delta: float) -> void:
	pass


func _exit_tree() -> void:
	# Prototypes are not in the scene tree and must be freed by hand.
	if _gate_proto != null:
		_gate_proto.free()
	if _treat_proto != null:
		_treat_proto.free()


func height_at(_x: float, _z: float) -> float:
	return 0.0


## Gate with its ring in the local XY plane (flown through along -Z).
func make_gate(_radius: float, _is_start: bool) -> Node3D:
	return Node3D.new()


func make_treat() -> Node3D:
	return Node3D.new()


## Glowing ring that highlights a player's next ring: a tube of light around the
## frame and a faint veil inside the ring whose waves run towards the center. Lies, like the
## gate, in the local XY plane.
func make_highlight(radius: float) -> Node3D:
	var basis_xy := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
	var node := Node3D.new()
	var params := {"color_a": highlight_a, "color_b": highlight_b, "style": highlight_style, "radius": radius}
	var tube := MeshKit.new()
	tube.torus(Vector3.ZERO, basis_xy, radius + 1.8, Vector2(2.5, 2.5), 56, 8)
	tube.attach(node, Mat.shader("gate_glow", params), false)
	var film := MeshKit.new()
	var n := 48
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		film.tri(Vector3.ZERO, Vector3(cos(a0), sin(a0), 0) * radius, Vector3(cos(a1), sin(a1), 0) * radius)
	var film_params := params.duplicate()
	film_params["film"] = true
	film.attach(node, Mat.shader("gate_glow", film_params), false)
	return node


## Decoration along the track (lanterns, light trails ...).
func decorate_track() -> void:
	pass


# ---------------------------------------------------------------- Life

## Starts the description of what moves in this world. night: how much everything glows by
## itself (for worlds in the dark). The world calls life.commit() when it is done.
func begin_life(night: float = 0.0) -> Life:
	life = Life.new()
	life.name = "Life"
	life.night = night
	add_child(life)
	return life


## A lane on the ground from a to b (x, z): it follows the terrain in straight pieces, `lift`
## metres above it. count is the number of things on the whole way.
func ground_lane(kind: StringName, a: Vector2, b: Vector2, count: int, speed: float, options: Dictionary = {}, lift: float = 0.15, depth: int = 0) -> void:
	var mid := (a + b) * 0.5
	var ya := height_at(a.x, a.y)
	var yb := height_at(b.x, b.y)
	if depth < 4 and a.distance_to(b) > 24.0 and absf(height_at(mid.x, mid.y) - (ya + yb) * 0.5) > 0.5:
		ground_lane(kind, a, mid, (count + 1) / 2, speed, options, lift, depth + 1)
		ground_lane(kind, mid, b, count / 2, speed, options, lift, depth + 1)
		return
	var on_ground := options.duplicate()
	on_ground["ground"] = height_at
	on_ground["lift"] = lift
	life.lane(kind, Vector3(a.x, ya + lift, a.y), Vector3(b.x, yb + lift, b.y), count, speed, on_ground)


# ---------------------------------------------------------------- Obstacles

## Box-shaped obstacle (axis-aligned) from bottom to top.
func add_obstacle(center: Vector2, half: Vector2, bottom: float, top: float) -> void:
	var box := [center.x - half.x, center.x + half.x, center.y - half.y, center.y + half.y, bottom, top]
	for cx in range(int(floor(box[0] / CELL)), int(floor(box[1] / CELL)) + 1):
		for cz in range(int(floor(box[2] / CELL)), int(floor(box[3] / CELL)) + 1):
			var key := Vector2i(cx, cz)
			if not _obstacles.has(key):
				_obstacles[key] = []
			_obstacles[key].append(box)


## Pushes a sphere out of all obstacles and returns the new position.
func push_out(pos: Vector3, radius: float) -> Vector3:
	var key := Vector2i(int(floor(pos.x / CELL)), int(floor(pos.z / CELL)))
	if not _obstacles.has(key):
		return pos
	for box: Array in _obstacles[key]:
		if pos.y > box[5] + radius or pos.y < box[4] - radius:
			continue
		var dx0: float = pos.x - (box[0] - radius)
		var dx1: float = (box[1] + radius) - pos.x
		var dz0: float = pos.z - (box[2] - radius)
		var dz1: float = (box[3] + radius) - pos.z
		if dx0 <= 0.0 or dx1 <= 0.0 or dz0 <= 0.0 or dz1 <= 0.0:
			continue
		var dy: float = (box[5] + radius) - pos.y
		var m := minf(minf(dx0, dx1), minf(minf(dz0, dz1), dy))
		if m == dy:
			pos.y += dy
		elif m == dx0:
			pos.x -= dx0
		elif m == dx1:
			pos.x += dx1
		elif m == dz0:
			pos.z -= dz0
		else:
			pos.z += dz1
	return pos


# ---------------------------------------------------------------- Building blocks

## Terrain as a grid built from height_at(). Normals are computed from the heights.
func build_terrain(size: float, cells: int, material: Material) -> MeshInstance3D:
	var n := cells + 1
	var step := size / cells
	var half := size * 0.5
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var verts := PackedVector3Array()
	verts.resize(n * n)
	for j in n:
		for i in n:
			var x := -half + i * step
			var z := -half + j * step
			var h := height_at(x, z)
			hs[j * n + i] = h
			verts[j * n + i] = Vector3(x, h, z)
	var norms := PackedVector3Array()
	norms.resize(n * n)
	for j in n:
		for i in n:
			var l := hs[j * n + maxi(i - 1, 0)]
			var r := hs[j * n + mini(i + 1, cells)]
			var u := hs[maxi(j - 1, 0) * n + i]
			var d := hs[mini(j + 1, cells) * n + i]
			norms[j * n + i] = Vector3(l - r, 2.0 * step, u - d).normalized()
	var idx := PackedInt32Array()
	idx.resize(cells * cells * 6)
	var k := 0
	for j in cells:
		for i in cells:
			var a := j * n + i
			var b := a + 1
			var c := a + n
			var d := c + 1
			idx[k] = a
			idx[k + 1] = b
			idx[k + 2] = d
			idx[k + 3] = a
			idx[k + 4] = d
			idx[k + 5] = c
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	return mi


## Many copies of one mesh (trees, high-rises, lanterns) as a single draw call.
func scatter(mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color] = [], shadows: bool = true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# Where the copies stand is kept here too: without a graphics card (tests) a MultiMesh
	# does not give its transforms back.
	mmi.set_meta(&"transforms", transforms)
	scattered.append(mmi)
	return mmi


## Glowing dots to the left and right of the track.
func edge_lights(color: Color, energy: float, spacing: float, size: float, drop: float) -> void:
	var k := MeshKit.new()
	k.sphere(Vector3.ZERO, Vector3.ONE * size, 5, 8)
	var mesh := k.commit(Mat.glow(color, energy))
	var list: Array[Transform3D] = []
	var s := 0.0
	while s < path.length:
		for side: float in [-1.0, 1.0]:
			list.append(Transform3D(Basis.IDENTITY, path.point(s, Vector2(side * (def.gate_radius + 5.0), drop))))
		s += spacing
	scatter(mesh, list, [], false)


## Waterfall / pillar of light: vertical tube with a moving pattern.
func add_beam(top: Vector3, bottom: Vector3, radius: float, color: Color, strength: float) -> void:
	var k := MeshKit.new()
	k.loft(PackedVector3Array([top, bottom]), PackedVector2Array([Vector2(radius, radius), Vector2(radius * 1.6, radius * 1.6)]), 10, Vector3.BACK, false)
	var mat := Mat.shader("wind", {"tint": color, "strength": strength, "speed": 0.9, "tube_length": top.distance_to(bottom), "direction": -1.0})
	k.attach(self, mat, false)


## Builds a gate/treat only once and copies it afterwards (the meshes are shared).
func _clone(proto: Node3D) -> Node3D:
	return proto.duplicate()


## Flat ground surface around the origin.
func flat_ground(half: float, material: Material, y: float = 0.0) -> void:
	var k := MeshKit.new()
	k.face(Vector3(0, y, 0), Vector3(half, 0, 0), Vector3(0, 0, -half))
	k.attach(self, material, false)


## Flat ribbon along a sequence of points (river, road, lava flow).
func ribbon(points: Array[Vector3], width: float, material: Material) -> void:
	var k := MeshKit.new()
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in points.size():
		var dir := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var side := Vector3(dir.z, 0, -dir.x).normalized() * width * 0.5
		left.append(points[i] - side)
		right.append(points[i] + side)
	var along := 0.0
	for i in points.size() - 1:
		var step := points[i].distance_to(points[i + 1])
		k.quad_out(left[i], left[i + 1], right[i + 1], right[i], Vector3.UP)
		along += step
	k.attach(self, material, false)


## Conifer for MultiMesh (trunk + three cones).
func pine_mesh(dark: Color = Color(0.07, 0.2, 0.08), light: Color = Color(0.16, 0.3, 0.1)) -> ArrayMesh:
	var trunk := MeshKit.new()
	trunk.cylinder(Vector3(0, -1.0, 0), Vector3(0, 3.4, 0), 0.5, 0.32, 6, false)
	var mesh := trunk.commit(Mat.std_photo(Color(0.2, 0.13, 0.08), 0.9, &"bark", 1.5))
	var crown := MeshKit.new()
	for c in 3:
		crown.cylinder(Vector3(0, 2.2 + c * 2.7, 0), Vector3(0, 7.0 + c * 2.7, 0), 3.0 - c * 0.75, 0.05, 8, true)
	crown.commit_into(mesh, Mat.surface(0, dark, light, 0.6, 0.9))
	return mesh


## Deciduous tree for MultiMesh (trunk + round crown), about 9 m tall.
func round_tree_mesh(dark: Color = Color(0.1, 0.26, 0.07), light: Color = Color(0.25, 0.4, 0.12)) -> ArrayMesh:
	var trunk := MeshKit.new()
	trunk.cylinder(Vector3(0, -1.0, 0), Vector3(0, 4.5, 0), 0.55, 0.38, 6, false)
	var mesh := trunk.commit(Mat.std_photo(Color(0.22, 0.15, 0.09), 0.9, &"bark", 1.5))
	var crown := MeshKit.new()
	crown.sphere(Vector3(0, 6.6, 0), Vector3(3.6, 3.0, 3.6), 5, 8)
	crown.sphere(Vector3(1.4, 5.6, 0.8), Vector3(2.4, 2.0, 2.4), 4, 7)
	crown.sphere(Vector3(-1.3, 5.9, -0.9), Vector3(2.5, 2.1, 2.5), 4, 7)
	crown.commit_into(mesh, Mat.surface(0, dark, light, 0.5, 0.9))
	return mesh


## Floating island: flat and green on top, a rock spike underneath. Also becomes an obstacle.
func add_island(center: Vector3, size: float, top_kit: MeshKit, rock_kit: MeshKit) -> void:
	top_kit.sphere(center, Vector3(size, size * 0.15, size), 6, 20)
	var pts := PackedVector3Array()
	var rr := PackedVector2Array()
	var drift := Vector3.ZERO
	for j in 8:
		var t := float(j) / 7.0
		drift += Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)) * size * 0.05
		var rad := size * 0.985 * pow(1.0 - t, 0.7) * rng.randf_range(0.86, 1.1) + 0.4
		pts.append(center + drift * t + Vector3(0, -t * size * 1.3 + 0.5, 0))
		rr.append(Vector2(rad, rad * rng.randf_range(0.85, 1.1)))
	rock_kit.loft(pts, rr, 14, Vector3.BACK, true)
	add_obstacle(Vector2(center.x, center.z), Vector2(size * 0.72, size * 0.72), center.y - size * 0.8, center.y + size * 0.16)


## Ring gate made of three layers: frame, light pieces, optionally lettering at the start.
## Returns the node; the gate lies in the local XY plane.
func ring_gate(radius: float, frame: Material, light: Material, tube: Vector2 = Vector2(1.3, 1.5), lights: int = 12) -> Node3D:
	var basis_xy := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
	var node := Node3D.new()
	var k := MeshKit.new()
	k.torus(Vector3.ZERO, basis_xy, radius + 1.8, tube, 44, 8)
	k.attach(node, frame)
	var kl := MeshKit.new()
	for i in lights:
		var a := TAU * i / float(lights) + 0.26
		var p := Vector3(cos(a), sin(a), 0) * (radius + 1.8)
		for z: float in [-tube.x - 0.15, tube.x + 0.15]:
			kl.box(p + Vector3(0, 0, z), Vector3(2.4, 0.9, 0.45), Basis(Vector3.BACK, a + PI * 0.5))
	kl.attach(node, light, false)
	return node


## Lettering above the start gate (readable from both sides).
func start_label(gate: Node3D, radius: float, color: Color) -> void:
	for z: float in [-0.5, 0.5]:
		var label := Label3D.new()
		label.text = "START  ·  ZIEL"
		label.font = UiKit.font(true)
		label.font_size = 160
		label.pixel_size = 0.035
		label.modulate = color
		label.outline_size = 24
		label.outline_modulate = Color(0, 0, 0, 0.7)
		label.shaded = false
		label.double_sided = false
		label.position = Vector3(0, radius + 9.0, z)
		if z > 0.0:
			label.rotation.y = PI
		gate.add_child(label)
